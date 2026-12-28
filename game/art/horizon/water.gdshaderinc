// The harbour water round Drydock: small waves that never repeat, the far shore and the sky
// standing in it upside down (or the sky's colour alone), the sun's glitter, weed and foam along
// the quay. With REFRACT one also sees into it at the edges: what stands under water bends with
// the waves, turns green and darker with depth and is soft where the surface cuts it.
uniform sampler2D ripples : filter_linear_mipmap, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform sampler2D mirror : source_color, filter_linear, repeat_disable;
uniform float mirrored = 0.0;
// From the world to the mirror picture, as it was when that was taken (it is older than the view).
uniform mat4 mirror_clip;
// The island: x and z of its north west corner and of its south east one.
uniform vec4 shore = vec4(-40.9, -22.0, 40.9, 31.9);
uniform vec3 to_sun = vec3(0.35, 0.28, -0.9);
uniform vec3 sun_colour : source_color = vec3(1.0, 0.88, 0.68);
uniform vec3 deep : source_color = vec3(0.09, 0.17, 0.19);
uniform vec3 sky_low : source_color = vec3(0.66, 0.71, 0.76);
uniform vec3 sky_high : source_color = vec3(0.36, 0.48, 0.64);

varying vec3 spot;

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// The slope of one set of waves, turned by "angle" so that no two sets line up.
vec2 waves(vec2 at, float angle, float size, vec2 speed) {
	float c = cos(angle);
	float s = sin(angle);
	vec2 turned = mat2(vec2(c, s), vec2(-s, c)) * at;
	vec2 slope = texture(ripples, turned / size + speed * TIME).rg * 2.0 - 1.0;
	return mat2(vec2(c, -s), vec2(s, c)) * slope;
}

void fragment() {
	vec3 from_eye = spot - CAMERA_POSITION_WORLD;
	float far = length(from_eye);
	vec3 eye = from_eye / far;
	// Patches of wind and of calm, many metres across.
	float breeze = 0.55 + 0.9 * texture(noise, spot.xz * 0.0071 + TIME * vec2(0.0021, -0.0013)).r;
	vec2 slope = waves(spot.xz, 0.3, 19.0, vec2(0.012, 0.007)) * 0.085;
	slope += waves(spot.xz, 2.2, 6.7, vec2(-0.028, 0.019)) * 0.07 / (1.0 + far / 120.0);
	slope += waves(spot.xz, 4.1, 2.3, vec2(0.05, -0.064)) * 0.055 / (1.0 + far / 32.0);
	slope *= breeze;
	vec3 up = normalize(vec3(-slope.x, 1.0, -slope.y));
	vec3 back = reflect(eye, up);
	back.y = abs(back.y);
	float facing = clamp(dot(-eye, up), 0.0, 1.0);
	float shine = 0.025 + 0.975 * pow(1.0 - facing, 4.0);
	shine = min(shine, 0.72);

	vec3 above = mix(sky_low, sky_high, pow(back.y, 0.45));
	if (mirrored > 0.5) {
		// The picture taken from under the water is upside down to the eye, which is what a
		// mirror shows. The waves drag it out up and down.
		vec3 lean = (VIEW_MATRIX * vec4(up - vec3(0.0, 1.0, 0.0), 0.0)).xyz;
		vec4 clip = mirror_clip * vec4(spot, 1.0);
		vec2 uv = vec2(0.5 + 0.5 * clip.x / clip.w, 0.5 - 0.5 * clip.y / clip.w);
		uv += vec2(lean.x * 0.085, -abs(lean.y + lean.z) * 0.12 + slope.y * 0.035);
		// Water gives back a little less than it gets, and a touch greener.
		above = textureLod(mirror, clamp(uv, vec2(0.002), vec2(0.998)), 0.0).rgb * vec3(0.8, 0.86, 0.87);
	}

	// How far out from the quay wall.
	vec2 middle = (shore.xy + shore.zw) * 0.5;
	float out_from = length(max(abs(spot.xz - middle) - (shore.zw - shore.xy) * 0.5, vec2(0.0)));

	vec3 body = deep * (0.85 + 0.3 * texture(noise, spot.xz * 0.019).g);
	float soft = 1.0;
#ifdef REFRACT
	float behind_depth = textureLod(depth_picture, SCREEN_UV, 0.0).r;
	vec4 behind = INV_PROJECTION_MATRIX * vec4(vec3(SCREEN_UV, behind_depth) * 2.0 - 1.0, 1.0);
	float thick = max(VERTEX.z - behind.z / behind.w, 0.0);
	if (thick < 7.0) {
		vec2 bend = SCREEN_UV + slope * 0.11 * min(thick, 0.8) / (1.0 + far * 0.2);
		float bent_depth = textureLod(depth_picture, bend, 0.0).r;
		vec4 bent = INV_PROJECTION_MATRIX * vec4(vec3(bend, bent_depth) * 2.0 - 1.0, 1.0);
		// Never drag into the water what stands in front of it, or what is above the surface.
		bent /= bent.w;
		if (VERTEX.z - bent.z <= 0.0 || (INV_VIEW_MATRIX * bent).y > spot.y) {
			bend = SCREEN_UV;
		} else {
			thick = max(VERTEX.z - bent.z, 0.0);
		}
		vec3 under = textureLod(screen_picture, bend, 0.0).rgb;
		vec4 seen = INV_PROJECTION_MATRIX * vec4(vec3(bend, textureLod(depth_picture, bend, 0.0).r) * 2.0 - 1.0, 1.0);
		float sunk = spot.y - (INV_VIEW_MATRIX * (seen / seen.w)).y;
		// The water takes the red first, then the blue.
		vec3 let_through = exp(-thick * vec3(1.5, 0.75, 0.9));
		// Gone into the murk before the foot of the wall, so that no edge of it shows.
		let_through *= 1.0 - smoothstep(0.15, 0.85, sunk);
		body = mix(body, under * vec3(0.7, 0.92, 0.82), let_through * 0.9);
		soft = smoothstep(0.0, 0.14, thick);
	}
#endif
	vec3 col = mix(body, above, shine * soft);

	// The low sun: a path of light on the waves, broken into sparks.
	float toward = max(dot(back, to_sun), 0.0);
	float spark = texture(noise, spot.xz * 0.43 + slope * 2.0 + TIME * vec2(0.03, 0.02)).b;
	col += sun_colour * (pow(toward, 300.0) * 3.5 * smoothstep(0.35, 0.75, spark) + pow(toward, 30.0) * 0.12) * soft;

	// The far quay has its wall too.
	out_from = min(out_from, max(abs(spot.z + 68.85), max(-67.0 - spot.x, spot.x - 83.0)));
	// Weed and dark under the walls; a thin broken line of foam where the water touches them, which
	// creeps up and back, and a few soft patches drifting close by.
	float grain = texture(noise, spot.xz * 0.21 + TIME * vec2(0.011, -0.006)).r;
	float weed = smoothstep(0.9, 0.0, out_from + (grain - 0.5) * 0.9);
	col = mix(col, vec3(0.012, 0.022, 0.012), weed * 0.45);
	float lap = sin(TIME * 1.4 + spot.x * 1.9 + spot.z * 1.9) * 0.014 + (texture(noise, spot.xz * 0.9 + TIME * 0.02).g - 0.5) * 0.09;
	float line = smoothstep(0.075, 0.015, abs(out_from - 0.05 - lap)) * smoothstep(0.38, 0.62, texture(noise, spot.xz * 0.33 - TIME * 0.009).b);
	float patches = smoothstep(0.62, 0.8, grain) * smoothstep(0.8, 0.1, out_from) * (0.4 + 0.6 * texture(noise, spot.xz * 1.3 + TIME * 0.015).g);
	col = mix(col, vec3(0.5, 0.53, 0.52), min(line * 0.75 + patches * 0.3, 0.8));
	// Haze lies on the far water, so that it goes over into the far shore without a line.
	col = mix(col, sky_low * 0.8, smoothstep(80.0, 260.0, far) * 0.4);
	ALBEDO = col;
}
