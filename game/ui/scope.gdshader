// The view through a telescopic sight, worked out in real screen pixels so it stays sharp at any
// size: the tube, the glass with its bend and shading at the rim, and one of four fine reticles.
shader_type canvas_item;
render_mode unshaded;

uniform int reticle = 0;
// The variable sight turned to its stronger magnification.
uniform float close = 0.0;
// Where the eye's shadow sits, in glass radiuses. It lags behind as the rifle swings.
uniform vec2 eye = vec2(0.0);
uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;

// Coverage of a straight stroke from a to b with half width w, all in pixels.
float seg(vec2 p, vec2 a, vec2 b, float w) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float t = clamp(dot(pa, ba) / max(dot(ba, ba), 0.001), 0.0, 1.0);
	return clamp(w + 0.5 - length(pa - ba * t), 0.0, 1.0);
}

float dot_at(vec2 p, vec2 c, float r) {
	return clamp(r + 0.5 - length(p - c), 0.0, 1.0);
}

float ring(vec2 p, float r, float w) {
	return clamp(w + 0.5 - abs(length(p) - r), 0.0, 1.0);
}

// p is in pixels from the middle, x right and y down. R is the glass radius, u one fine line.
// Returns coverage of the black parts.
float marks(vec2 p, float R, float u) {
	// The reticles are alike left and right.
	vec2 q = vec2(abs(p.x), p.y);
	float fine = u * 0.42;
	float m = 0.0;
	if (reticle == 0) {
		// Egret: a tall chevron to aim with, three smaller below for long shots, side bars
		// with ticks, and a height ladder to judge distance.
		float s = R * 0.028;
		m = max(m, seg(q, vec2(0.0, 0.0), vec2(s, s * 1.5), u * 0.6));
		for (int i = 1; i <= 3; i++) {
			vec2 tip = vec2(0.0, R * (0.02 + 0.075 * float(i)));
			m = max(m, seg(q, tip, tip + vec2(s * 0.55, s * 0.75), fine));
		}
		for (int i = 1; i <= 5; i++) {
			float x = R * 0.07 * float(i);
			m = max(m, seg(q, vec2(x, 0.0), vec2(x, R * (i == 5 ? 0.035 : 0.018)), fine));
		}
		m = max(m, seg(q, vec2(R * 0.07, 0.0), vec2(R * 0.45, 0.0), fine));
		m = max(m, seg(q, vec2(R * 0.45, 0.0), vec2(R, 0.0), u * 2.6));
		// The ladder only on the left.
		vec2 base = vec2(-R * 0.42, R * 0.3);
		m = max(m, seg(p, base, base + vec2(R * 0.28, 0.0), fine));
		for (int i = 0; i < 5; i++) {
			float x = R * 0.07 * float(i);
			float h = R * 0.14 / (1.0 + 0.55 * float(i));
			m = max(m, seg(p, base + vec2(x, -h), base + vec2(x + R * 0.035, -h - R * 0.004), fine));
			m = max(m, seg(p, base + vec2(x, 0.0), base + vec2(x, -R * 0.012), fine));
		}
	} else if (reticle == 1) {
		// Ibis: a hair-fine cross strung with dots, thickening only near the edge.
		m = max(m, seg(p, vec2(-R, 0.0), vec2(R, 0.0), fine));
		m = max(m, seg(p, vec2(0.0, -R), vec2(0.0, R), fine));
		for (int i = 1; i <= 4; i++) {
			float d = R * 0.11 * float(i);
			m = max(m, dot_at(q, vec2(d, 0.0), u * 1.9));
			m = max(m, dot_at(q, vec2(0.0, d), u * 1.9));
			m = max(m, dot_at(p, vec2(0.0, -d), u * 1.9));
			m = max(m, dot_at(q, vec2(d - R * 0.055, 0.0), u * 0.9));
			m = max(m, dot_at(q, vec2(0.0, d - R * 0.055), u * 0.9));
		}
		m = max(m, seg(q, vec2(R * 0.6, 0.0), vec2(R, 0.0), u * 2.2));
		m = max(m, seg(p, vec2(0.0, R * 0.6), vec2(0.0, R), u * 2.2));
		m = max(m, seg(p, vec2(0.0, -R), vec2(0.0, -R * 0.6), u * 2.2));
	} else if (reticle == 2) {
		// Heron: three tapered posts pointing in, a hair-fine cross between them.
		float out_x = smoothstep(R * 0.3, R * 0.42, q.x);
		m = max(m, seg(q, vec2(R * 0.3, 0.0), vec2(R, 0.0), u * (0.4 + 3.0 * out_x)));
		float out_y = smoothstep(R * 0.3, R * 0.42, p.y);
		m = max(m, seg(p, vec2(0.0, R * 0.3), vec2(0.0, R), u * (0.4 + 3.0 * out_y)));
		m = max(m, seg(q, vec2(u * 6.0, 0.0), vec2(R * 0.3, 0.0), fine));
		m = max(m, seg(p, vec2(0.0, u * 6.0), vec2(0.0, R * 0.3), fine));
		m = max(m, seg(p, vec2(0.0, -R), vec2(0.0, -u * 6.0), fine));
	} else if (reticle == 4) {
		// The four-times prism: a chevron with a drop stem, range bars under it, and side posts.
		float s = R * 0.040;
		m = max(m, seg(q, vec2(0.0, 0.0), vec2(s, s * 1.1), u * 1.2));
		m = max(m, seg(p, vec2(0.0, s * 1.3), vec2(0.0, R * 0.40), fine));
		for (int i = 1; i <= 4; i++) {
			float y = R * (0.05 + 0.08 * float(i));
			m = max(m, seg(q, vec2(0.0, y), vec2(R * (0.070 - 0.012 * float(i)), y), fine));
		}
		m = max(m, seg(q, vec2(R * 0.22, 0.0), vec2(R, 0.0), u * (0.5 + 2.6 * step(R * 0.55, q.x))));
		m = max(m, seg(p, vec2(0.0, R * 0.55), vec2(0.0, R), u * 3.0));
	} else if (reticle == 5) {
		// The variable sight: a cross with mil dots, which spread as the ring is turned in.
		float spread = 0.075 + 0.075 * close;
		m = max(m, seg(q, vec2(u * 2.0, 0.0), vec2(R, 0.0), fine));
		m = max(m, seg(p, vec2(0.0, u * 2.0), vec2(0.0, R), fine));
		m = max(m, seg(p, vec2(0.0, -R), vec2(0.0, -u * 2.0), fine));
		for (int i = 1; i <= 4; i++) {
			float d = R * spread * float(i);
			m = max(m, dot_at(q, vec2(d, 0.0), u * 1.6));
			m = max(m, dot_at(q, vec2(0.0, d), u * 1.6));
		}
		float thick = R * (0.55 + 0.1 * close);
		m = max(m, seg(q, vec2(thick, 0.0), vec2(R, 0.0), u * 2.8));
		m = max(m, seg(p, vec2(0.0, thick), vec2(0.0, R), u * 2.8));
	} else if (reticle == 6) {
		m = 0.0;
	} else {
		// Crane: a circle round the middle, hash marks along the level and a drop scale.
		m = max(m, ring(p, R * 0.085, fine));
		m = max(m, seg(q, vec2(R * 0.085, 0.0), vec2(R, 0.0), fine));
		m = max(m, seg(p, vec2(0.0, R * 0.085), vec2(0.0, R), fine));
		m = max(m, seg(q, vec2(u * 3.0, 0.0), vec2(R * 0.05, 0.0), fine));
		m = max(m, seg(p, vec2(0.0, u * 3.0), vec2(0.0, R * 0.05), fine));
		for (int i = 2; i <= 9; i++) {
			float x = R * 0.065 * float(i);
			float h = R * (i % 2 == 0 ? 0.026 : 0.013);
			m = max(m, seg(q, vec2(x, -h), vec2(x, h), fine));
		}
		for (int i = 1; i <= 4; i++) {
			float y = R * (0.085 + 0.085 * float(i));
			float w = R * (0.02 + 0.012 * float(i));
			m = max(m, seg(q, vec2(0.0, y), vec2(w, y), fine));
		}
		m = max(m, seg(q, vec2(R * 0.68, 0.0), vec2(R, 0.0), u * 2.2));
	}
	return m;
}

// What the heat sight makes of the world: a cold dim picture, and anything warm burning white.
vec3 thermal(vec3 seen, vec2 p, float u, float R) {
	// The bodies are painted magenta, which nothing else in the world is.
	float warm = smoothstep(0.12, 0.35, min(seen.r, seen.b) - seen.g);
	float grey = dot(seen, vec3(0.3, 0.55, 0.15));
	vec3 cold = mix(vec3(0.03, 0.055, 0.075), vec3(0.52, 0.66, 0.68), smoothstep(0.05, 0.95, grey));
	vec3 hot = mix(vec3(0.95, 0.55, 0.15), vec3(1.0, 0.98, 0.86), smoothstep(0.25, 0.85, max(seen.r, seen.b)));
	vec3 colour = mix(cold, hot, warm);
	// A sensor's picture: coarse grain that crawls, and faint lines.
	float grain = fract(sin(dot(floor(p / (u * 2.0)) + floor(TIME * 24.0), vec2(12.9898, 78.233))) * 43758.5453) - 0.5;
	colour *= 1.0 + grain * 0.12;
	colour *= 0.94 + 0.06 * step(0.5, fract(p.y / (u * 3.0)));
	// An open cross and corner brackets, drawn in pale green.
	vec2 q = abs(p);
	float m = max(seg(q, vec2(R * 0.03, 0.0), vec2(R * 0.16, 0.0), u * 0.6), seg(q, vec2(0.0, R * 0.03), vec2(0.0, R * 0.16), u * 0.6));
	m = max(m, max(seg(q, vec2(R * 0.34, R * 0.26), vec2(R * 0.34, R * 0.18), u * 0.6), seg(q, vec2(R * 0.34, R * 0.26), vec2(R * 0.26, R * 0.26), u * 0.6)));
	m = max(m, dot_at(p, vec2(0.0), u));
	return mix(colour, vec3(0.55, 1.0, 0.65), m * 0.9);
}

// The lit point in the middle, which shows against dark things.
float lit(vec2 p, float u, float R) {
	if (reticle == 0 || reticle >= 5) {
		return reticle == 5 ? dot_at(p, vec2(0.0), u * 1.3) : 0.0;
	}
	if (reticle == 4) {
		float s = R * 0.040;
		vec2 q = vec2(abs(p.x), p.y);
		return seg(q, vec2(0.0, 0.0), vec2(s, s * 1.1), u * 0.7);
	}
	return dot_at(p, vec2(0.0), reticle == 2 ? u * 1.7 : u * 1.2);
}

void fragment() {
	vec2 whole = 1.0 / SCREEN_PIXEL_SIZE;
	vec2 p = FRAGCOORD.xy - floor(whole * 0.5);
	float R = whole.y * 0.465;
	// One fine line: a pixel at 720p, growing with the screen.
	float u = max(whole.y / 720.0, 1.0);
	float r = length(p) / R;

	// The glass bends the picture near its edge, splits its colours a little and softens it.
	float bend = pow(smoothstep(0.66, 1.03, r), 2.0);
	vec2 to_middle = vec2(0.5) - SCREEN_UV;
	vec2 at = SCREEN_UV + to_middle * bend * 0.075;
	vec2 split = to_middle * bend * 0.008;
	vec2 soft = SCREEN_PIXEL_SIZE * bend * 2.5 * u;
	vec3 colour = vec3(texture(screen, at + split).r, texture(screen, at).g, texture(screen, at - split).b);
	colour = mix(colour, (texture(screen, at + soft).rgb + texture(screen, at - soft).rgb
			+ texture(screen, at + soft * vec2(1.0, -1.0)).rgb + texture(screen, at - soft * vec2(1.0, -1.0)).rgb) * 0.25, bend);
	// Coated lenses lean cool, and lose light towards the rim.
	colour *= vec3(0.95, 0.99, 1.02);
	if (reticle == 6) {
		// A screen is square-shouldered: the sensor's blocks show.
		vec2 block = SCREEN_PIXEL_SIZE * 2.0 * u;
		colour = thermal(texture(screen, (floor(at / block) + 0.5) * block).rgb, p, u, R);
	}
	colour *= 1.0 - 0.55 * pow(smoothstep(0.55, 1.0, r), 2.0);
	// The shadow of the eyepiece, which slides as the rifle swings.
	float shadow = smoothstep(0.8, 1.04, length(p / R - eye));
	colour *= 1.0 - shadow * 0.93;
	// A broad faint glare high on the left, the sign of real glass.
	vec2 g = p / R - vec2(-0.34, -0.44);
	colour += vec3(0.5, 0.62, 0.75) * 0.045 * exp(-dot(g, g) * 7.0);

	// Marks, with a faint pale edge so they read over dark ground.
	float black = marks(p, R, u);
	float halo = max(black, max(max(marks(p + vec2(u, 0.0), R, u), marks(p - vec2(u, 0.0), R, u)),
			max(marks(p + vec2(0.0, u), R, u), marks(p - vec2(0.0, u), R, u))));
	colour = mix(colour, vec3(0.72, 0.76, 0.78), (halo - black) * 0.26);
	colour = mix(colour, vec3(0.012), black * 0.96);
	colour = mix(colour, vec3(1.0, 0.24, 0.14), lit(p, u, R));

	// The tube: a soft inner edge, the thick wall catching light on its bevel, then dark.
	float wall = smoothstep(0.975, 1.012, r);
	vec2 way = p / max(length(p), 1.0);
	float lamp = 0.4 + 0.6 * clamp(dot(way, normalize(vec2(-0.45, -0.9))) * 0.5 + 0.5, 0.0, 1.0);
	float bevel = exp(-pow((r - 1.035) / 0.012, 2.0)) * 0.13 + exp(-pow((r - 1.16) / 0.02, 2.0)) * 0.07;
	float body = 0.032 * (1.0 - smoothstep(1.02, 1.3, r));
	float grain = fract(sin(dot(floor(p / u), vec2(12.9898, 78.233))) * 43758.5453) - 0.5;
	vec3 metal = vec3(body + bevel * lamp) * vec3(0.93, 0.98, 1.05) * (1.0 + grain * 0.14);
	colour = mix(colour, metal, wall);
	COLOR = vec4(colour, COLOR.a);
}
