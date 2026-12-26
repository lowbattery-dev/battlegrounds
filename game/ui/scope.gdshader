// The view through a telescopic sight, worked out in real screen pixels so it stays sharp at
// any size: black surround, soft-edged glass filling the screen height, lens shading and one of
// four reticles.
shader_type canvas_item;
render_mode unshaded;

uniform int reticle = 0;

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
	float m = 0.0;
	if (reticle == 0) {
		// Egret: a tall chevron to aim with, three smaller below for long shots, side bars
		// with ticks, and a height ladder to judge distance.
		float s = R * 0.028;
		m = max(m, seg(q, vec2(0.0, 0.0), vec2(s, s * 1.5), u * 0.75));
		for (int i = 1; i <= 3; i++) {
			vec2 tip = vec2(0.0, R * (0.02 + 0.075 * float(i)));
			m = max(m, seg(q, tip, tip + vec2(s * 0.6, s * 0.8), u * 0.6));
		}
		for (int i = 1; i <= 5; i++) {
			float x = R * 0.07 * float(i);
			m = max(m, seg(q, vec2(x, 0.0), vec2(x, R * (i == 5 ? 0.035 : 0.018)), u * 0.6));
		}
		m = max(m, seg(q, vec2(R * 0.45, 0.0), vec2(R, 0.0), u * 3.0));
		// The ladder only on the left.
		vec2 base = vec2(-R * 0.42, R * 0.3);
		m = max(m, seg(p, base, base + vec2(R * 0.28, 0.0), u * 0.5));
		for (int i = 0; i < 5; i++) {
			float x = R * 0.07 * float(i);
			float h = R * 0.14 / (1.0 + 0.55 * float(i));
			m = max(m, seg(p, base + vec2(x, -h), base + vec2(x + R * 0.035, -h - R * 0.004), u * 0.6));
			m = max(m, seg(p, base + vec2(x, 0.0), base + vec2(x, -R * 0.012), u * 0.5));
		}
	} else if (reticle == 1) {
		// Ibis: a fine cross strung with dots, thickening only near the edge.
		m = max(m, seg(p, vec2(-R, 0.0), vec2(R, 0.0), u * 0.5));
		m = max(m, seg(p, vec2(0.0, -R), vec2(0.0, R), u * 0.5));
		for (int i = 1; i <= 4; i++) {
			float d = R * 0.11 * float(i);
			m = max(m, dot_at(q, vec2(d, 0.0), u * 2.3));
			m = max(m, dot_at(q, vec2(0.0, d), u * 2.3));
			m = max(m, dot_at(p, vec2(0.0, -d), u * 2.3));
		}
		m = max(m, seg(q, vec2(R * 0.6, 0.0), vec2(R, 0.0), u * 2.6));
		m = max(m, seg(p, vec2(0.0, R * 0.6), vec2(0.0, R), u * 2.6));
		m = max(m, seg(p, vec2(0.0, -R), vec2(0.0, -R * 0.6), u * 2.6));
	} else if (reticle == 2) {
		// Heron: three heavy posts pointing in, a thin cross between them.
		m = max(m, seg(q, vec2(R * 0.3, 0.0), vec2(R, 0.0), u * 3.8));
		m = max(m, seg(p, vec2(0.0, R * 0.3), vec2(0.0, R), u * 3.8));
		m = max(m, seg(q, vec2(u * 7.0, 0.0), vec2(R * 0.3, 0.0), u * 0.5));
		m = max(m, seg(p, vec2(0.0, u * 7.0), vec2(0.0, R * 0.3), u * 0.5));
		m = max(m, seg(p, vec2(0.0, -R), vec2(0.0, -u * 7.0), u * 0.5));
	} else {
		// Crane: a circle round the middle, hash marks along the level and a drop scale.
		m = max(m, ring(p, R * 0.085, u * 0.6));
		m = max(m, seg(q, vec2(R * 0.085, 0.0), vec2(R, 0.0), u * 0.6));
		m = max(m, seg(p, vec2(0.0, R * 0.085), vec2(0.0, R), u * 0.6));
		m = max(m, seg(q, vec2(u * 3.0, 0.0), vec2(R * 0.05, 0.0), u * 0.5));
		m = max(m, seg(p, vec2(0.0, u * 3.0), vec2(0.0, R * 0.05), u * 0.5));
		for (int i = 2; i <= 9; i++) {
			float x = R * 0.065 * float(i);
			float h = R * (i % 2 == 0 ? 0.028 : 0.014);
			m = max(m, seg(q, vec2(x, -h), vec2(x, h), u * 0.6));
		}
		for (int i = 1; i <= 4; i++) {
			float y = R * (0.085 + 0.085 * float(i));
			float w = R * (0.02 + 0.012 * float(i));
			m = max(m, seg(q, vec2(0.0, y), vec2(w, y), u * 0.6));
		}
		m = max(m, seg(q, vec2(R * 0.68, 0.0), vec2(R, 0.0), u * 2.8));
	}
	return m;
}

// The lit point in the middle, which shows against dark things.
float lit(vec2 p, float u) {
	if (reticle == 0) {
		return 0.0;
	}
	return dot_at(p, vec2(0.0), reticle == 2 ? u * 2.2 : u * 1.5);
}

void fragment() {
	vec2 screen = 1.0 / SCREEN_PIXEL_SIZE;
	vec2 p = FRAGCOORD.xy - floor(screen * 0.5);
	float R = screen.y * 0.495;
	// One fine line: a pixel at 720p, growing with the screen.
	float u = max(screen.y / 720.0, 1.0);
	float from_middle = length(p) / R;

	// A faint cool tint, darkening towards the rim.
	vec3 colour = vec3(0.02, 0.05, 0.07);
	float alpha = 0.035 + 0.6 * pow(smoothstep(0.55, 1.0, from_middle), 2.0);
	// A thin bright catch of light just inside the rim.
	float glint = exp(-pow((from_middle - 0.955) / 0.008, 2.0)) * 0.1;
	colour = mix(colour, vec3(0.55, 0.7, 0.85), glint / (alpha + glint));
	alpha += glint * (1.0 - alpha);

	// A pale edge round the marks keeps them readable over dark ground.
	float black = marks(p, R, u);
	float halo = max(black, max(max(marks(p + vec2(u, 0.0), R, u), marks(p - vec2(u, 0.0), R, u)),
			max(marks(p + vec2(0.0, u), R, u), marks(p - vec2(0.0, u), R, u))));
	float edge = (halo - black) * 0.22;
	colour = mix(colour, vec3(0.75, 0.8, 0.82), edge);
	alpha = max(alpha, edge);
	colour = mix(colour, vec3(0.006), black);
	alpha = max(alpha, black * 0.97);
	float red = lit(p, u);
	colour = mix(colour, vec3(1.0, 0.22, 0.14), red);
	alpha = max(alpha, red);

	// The rim of the tube, soft on the inside, and black beyond.
	float outside = smoothstep(0.945, 1.0, from_middle);
	colour = mix(colour, vec3(0.0), outside);
	alpha = mix(alpha, 1.0, outside);
	COLOR = vec4(colour, alpha * COLOR.a);
}
