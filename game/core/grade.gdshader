// The last pass over the picture, under the screen display. In order:
//   smooth edges: jagged steps are found by their brightness and blended along their length (FXAA),
//   which costs a small part of what drawing every edge twice (MSAA) costs; flat places get back a
//   little of the sharpness lost in scaling the picture up,
//   the lens: a slight bend and colour fringe towards the edges,
//   the colour grade: contrast with a gentle S-curve, warm lights against cool shade,
//   sunbeams: light smeared out from the sun through the gaps in whatever is in front of it,
//   a soft dark edge, grain, and the black bars of film moments.
// The lens streaks and ghosts are drawn after this as small added strips (sky/lens_glint.gdshader),
// so that they cost nothing across the rest of the screen.
// While aiming, the lower part and the outer edges are blurred (in upright ovals, as a wide
// cinema lens does), so the rear of the gun goes soft and the middle stays sharp.
// Every part is skipped by a uniform when it has nothing to do. Five reads of the screen where it
// is flat, nine on an edge; two more at the rim (fringe), four where blurred, four more for beams.
shader_type canvas_item;
render_mode unshaded, blend_disabled;

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform float aim = 0.0;
uniform bool graded = true;
uniform float contrast = 1.03;
uniform float curve = 0.1;
uniform float saturation = 0.93;
uniform vec3 shadow_tint = vec3(0.98, 1.0, 1.025);
uniform vec3 light_tint = vec3(1.008, 1.0, 0.988);
uniform float lift = 0.026;
uniform float vignette = 0.17;
uniform float grain = 0.018;
// Smooth edges, worked out here (the "quick" kind). Off when the chip does it itself (MSAA).
uniform bool smooth_edges = true;
// How far apart two dots of the 3D picture are, in dots of the screen (more than one when the
// picture is drawn smaller and scaled up).
uniform float stretch = 1.0;
// How much of the sharpness lost in scaling is put back.
uniform float sharpen = 0.22;
const vec3 LUMA = vec3(0.299, 0.587, 0.114);

// Set every frame by core/lens.gd.
uniform float lens = 0.0;
uniform float film = 0.0;
// xy: the sun on the screen (may be a little off it). z: strength of the beams.
uniform vec3 rays = vec3(0.0);
uniform vec3 rays_tint : source_color = vec3(1.0, 0.86, 0.62);
// The gun in hand, which air light must not veil. xy: its muzzle on the screen. z: 0 with no gun.
uniform vec3 gun = vec3(0.0);

// How far a point is outside a tapering bar from a to b (negative inside).
float outside_bar(vec2 p, vec2 a, vec2 b, float thin, float thick) {
	vec2 along = b - a;
	float h = clamp(dot(p - a, along) / max(dot(along, along), 0.0001), 0.0, 1.0);
	return length(p - a - along * h) - mix(thin, thick, h);
}

// The picture at a spot with its steps blended: nothing changes where neighbours are alike; across
// an edge it is read along the edge's own direction. Thin things (wires, rails) keep part of
// themselves, so that they do not fade away.
vec3 smoothed(sampler2D picture, vec2 uv, vec2 dot_size) {
	vec3 middle = textureLod(picture, uv, 0.0).rgb;
	// Each corner read lies between four dots of the 3D picture and so takes in all of them.
	vec2 half_dot = dot_size * 0.5;
	vec3 nw = textureLod(picture, uv - half_dot, 0.0).rgb;
	vec3 ne = textureLod(picture, uv + vec2(half_dot.x, -half_dot.y), 0.0).rgb;
	vec3 sw = textureLod(picture, uv + vec2(-half_dot.x, half_dot.y), 0.0).rgb;
	vec3 se = textureLod(picture, uv + half_dot, 0.0).rgb;
	float lm = dot(middle, LUMA);
	float lnw = dot(nw, LUMA);
	float lne = dot(ne, LUMA);
	float lsw = dot(sw, LUMA);
	float lse = dot(se, LUMA);
	float low = min(lm, min(min(lnw, lne), min(lsw, lse)));
	float high = max(lm, max(max(lnw, lne), max(lsw, lse)));
	if (high - low < max(0.045, high * 0.11)) {
		// Flat: sharpen a little, never past what is round about.
		vec3 crisp = middle + (middle - (nw + ne + sw + se) * 0.25) * sharpen;
		return clamp(crisp, vec3(0.0), vec3(1.0));
	}
	vec2 along = vec2((lsw + lse) - (lnw + lne), (lnw + lsw) - (lne + lse));
	float least = max((lnw + lne + lsw + lse) * 0.03, 0.0078);
	along = clamp(along / (min(abs(along.x), abs(along.y)) + least), vec2(-6.0), vec2(6.0)) * dot_size;
	vec3 close = (textureLod(picture, uv - along * 0.1667, 0.0).rgb + textureLod(picture, uv + along * 0.1667, 0.0).rgb) * 0.5;
	vec3 wide = close * 0.5 + (textureLod(picture, uv - along * 0.5, 0.0).rgb + textureLod(picture, uv + along * 0.5, 0.0).rgb) * 0.25;
	// The long reach is taken only if it has not strayed past the edge.
	float l = dot(wide, LUMA);
	vec3 result = (l < low || l > high) ? close : wide;
	return mix(middle, result, 0.85);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float aspect = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	vec2 wide = vec2(aspect, 1.0);
	vec2 centre = uv - 0.5;
	vec2 from = centre * wide;
	float edge = 0.0;
	if (lens > 0.0) {
		// The middle is left exactly as it was drawn.
		edge = smoothstep(0.42, 1.05, length(from)) * lens;
		uv = 0.5 + centre * (1.0 - 0.016 * edge * edge);
	}
	float blur = 0.0;
	if (aim > 0.01) {
		// Below the sights, and far out at the sides.
		float low = smoothstep(0.62, 0.86, uv.y);
		float out_far = smoothstep(0.5, 0.82, length(from));
		blur = aim * max(low, out_far * 0.8);
	}
	vec3 col;
	if (blur > 0.02) {
		// Four taps turned off the pixel grid; no mipmaps, which would cost a copy every frame.
		vec2 step = SCREEN_PIXEL_SIZE * blur * 3.6 * mix(vec2(1.0), vec2(0.62, 1.5), lens);
		col = (textureLod(screen, uv + step * vec2(1.0, 0.4), 0.0).rgb + textureLod(screen, uv + step * vec2(-0.4, 1.0), 0.0).rgb
				+ textureLod(screen, uv + step * vec2(-1.0, -0.4), 0.0).rgb + textureLod(screen, uv + step * vec2(0.4, -1.0), 0.0).rgb) * 0.25;
	} else {
		if (smooth_edges) {
			col = smoothed(screen, uv, SCREEN_PIXEL_SIZE * stretch);
		} else {
			col = textureLod(screen, uv, 0.0).rgb;
		}
		if (edge > 0.02) {
			// Red bends a hair more than blue: what differs a step to each side is added.
			vec2 apart = centre * edge * 0.0025;
			vec3 here = textureLod(screen, uv, 0.0).rgb;
			col.r = clamp(col.r + textureLod(screen, uv + apart, 0.0).r - here.r, 0.0, 1.0);
			col.b = clamp(col.b + textureLod(screen, uv - apart, 0.0).b - here.b, 0.0, 1.0);
		}
	}

	if (graded) {
		col = (col - 0.45) * contrast + 0.45;
		col = clamp(col, 0.0, 1.0);
		col = mix(col, col * col * (3.0 - 2.0 * col), curve);
		float tone = dot(col, vec3(0.299, 0.587, 0.114));
		col = mix(vec3(tone), col, saturation);
		col *= mix(shadow_tint, light_tint, smoothstep(0.12, 0.72, tone));
		col += lift * (1.0 - tone);
	}

	if (rays.z > 0.001) {
		float away = max(length((rays.xy - SCREEN_UV) * wide), 0.001);
		float reach = 1.0 - smoothstep(0.08, 0.55, away);
		// The gun and arms run from the muzzle down to the right and down to the left. The pass
		// cannot ask the picture how far away a pixel is, so their place is worked out instead.
		if (gun.z > 0.0 && reach > 0.0) {
			vec2 p = SCREEN_UV * wide;
			vec2 tip = gun.xy * wide;
			float clear_of = min(outside_bar(p, tip, vec2(0.83 * aspect, 1.05), 0.045, 0.24),
					outside_bar(p, tip, vec2((gun.x - 0.16) * aspect, 1.08), 0.045, 0.15));
			reach *= mix(1.0, smoothstep(-0.015, 0.05, clear_of), gun.z);
		}
		// Whether this is the left or the right pixel of a pair.
		float side = mod(floor(FRAGCOORD.x), 2.0);
		float row = mod(floor(FRAGCOORD.y), 2.0);
		float beam = 0.0;
		// Where the sky is already white there is nothing to add.
		if (reach > 0.0 && min(col.r, col.b) < 0.92) {
			// Walk towards the sun; what is bright near it (open sky) throws light this way, what
			// is dark (cloud, roof, crane) leaves a shaft of shade. Only the stretch near the sun
			// matters, so the steps are spent there. The chip can tell each pixel how its little
			// square of four differs across and down (only that: the same pair of differences for all
			// four). So three of them start their walks a third of a step apart and share what they
			// find, which makes twelve steps out of four; the last walks like the first. Each square
			// is also nudged a little (a fine scatter), so that no bright edge is stamped again and
			// again in rings.
			vec2 to = rays.xy - SCREEN_UV;
			float first = max(0.0, 1.0 - 0.3 / away);
			float scatter = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy * 0.5), vec2(0.06711056, 0.00583715))));
			float phase = (mod(side + 2.0 * row, 3.0) + scatter) / 3.0;
			for (int i = 0; i < 4; i++) {
				vec2 at = SCREEN_UV + to * mix(first, 1.0, (float(i) + phase) / 4.0);
				float inside = step(abs(at.x - 0.5), 0.5) * step(abs(at.y - 0.5), 0.5);
				vec3 c = textureLod(screen, at, 0.0).rgb;
				vec2 d = (rays.xy - at) * wide;
				beam += smoothstep(0.62, 1.0, dot(c, vec3(0.3, 0.59, 0.11))) * exp(-dot(d, d) * 18.0) * inside;
			}
			// The share of the whole way that was walked keeps the strength the same everywhere.
			beam *= reach * rays.z * 0.44 * min(away, 0.3) / min(away, 0.55);
		}
		float across = dFdx(beam);
		float down = dFdy(beam);
		beam += (across + down) / 3.0 - (side * (1.0 - row) * across + row * (1.0 - side) * down);
		col += rays_tint * clamp(beam, 0.0, 0.6) * (1.0 - col);
	}

	col *= 1.0 - vignette * smoothstep(0.35, 1.0, length(from));

	float light = dot(col, vec3(0.299, 0.587, 0.114));
	float noise = fract(sin(dot(FRAGCOORD.xy + fract(TIME * 7.13) * 311.0, vec2(12.9898, 78.233))) * 43758.5453);
	col += (noise - 0.5) * grain * (1.0 + film * 0.9) * (1.0 - light * 0.6);
	if (film > 0.0) {
		// Bars slide in from above and below: the wide frame of a film.
		float bar = film * 0.118;
		col *= step(bar, SCREEN_UV.y) * step(SCREEN_UV.y, 1.0 - bar);
	}
	COLOR = vec4(col, 1.0);
}
