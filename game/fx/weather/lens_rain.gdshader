// Rain on the front glass of a telescopic sight: beads that sit, and a few that run down,
// each showing the view behind it upside down and pinched.
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform float amount = 0.0;
uniform float now = 0.0;
uniform float aspect = 1.7778;
// The glass, as a share of the screen's height (ui/scope.gdshader).
uniform float glass = 0.42;

vec2 hash2(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.103, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.xx + q.yz) * q.zy);
}

// A drop in each cell of a grid: xy the bend towards its middle, z how much of it is here.
vec3 beads(vec2 p, float scale, float share, float run) {
	vec2 q = p * scale;
	float column = floor(q.x);
	q.y -= now * run * (0.4 + hash2(vec2(column, 3.0)).x) * scale;
	vec2 cell = floor(q);
	vec2 h = hash2(cell);
	if (h.x > share) {
		return vec3(0.0);
	}
	vec2 d = fract(q) - 0.3 - 0.4 * hash2(cell + 7.0);
	float r = (0.12 + 0.16 * h.y) * (run > 0.0 ? 0.9 : 1.0);
	d.y *= run > 0.0 ? 0.6 : 1.0;
	float inside = 1.0 - smoothstep(r * 0.7, r, length(d));
	return vec3(d / r, inside);
}

void fragment() {
	vec2 p = (SCREEN_UV - 0.5) * vec2(aspect, 1.0);
	if (length(p) > glass || amount <= 0.0) {
		discard;
	}
	vec3 drop = beads(p, 22.0, amount * 0.22, 0.0);
	if (drop.z <= 0.0) {
		drop = beads(p + 0.37, 11.0, amount * 0.16, 0.0);
	}
	if (drop.z <= 0.0) {
		drop = beads(p + 0.11, 13.0, amount * 0.09, 0.14);
	}
	if (drop.z <= 0.01) {
		discard;
	}
	vec2 uv = SCREEN_UV - drop.xy * vec2(0.022 / aspect, 0.022);
	vec3 seen = textureLod(screen, uv, 0.0).rgb;
	float rim = smoothstep(0.55, 1.0, length(drop.xy));
	seen = seen * (1.0 - rim * 0.45) + vec3(0.08) * smoothstep(0.5, 0.0, length(drop.xy - vec2(-0.3, -0.4)));
	COLOR = vec4(seen, drop.z * 0.95);
}
