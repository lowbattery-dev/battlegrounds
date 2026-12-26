// Cold open water: small moving waves that reflect the sky, glitter under the sun and
// break into foam along the shore of the island.
shader_type spatial;
render_mode specular_schlick_ggx;

uniform sampler2D ripples : repeat_enable, filter_linear_mipmap;
uniform vec3 deep : source_color;
uniform vec3 far_water : source_color;
// The land: west, north, east, south.
uniform vec4 shore;

varying vec3 spot;

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = spot.xz;
	float away = smoothstep(40.0, 320.0, length(VERTEX));
	vec2 a = p * 0.045 + TIME * vec2(0.011, 0.023);
	vec2 b = p * 0.13 - TIME * vec2(0.035, 0.019);
	const float STEP = 0.012;
	float h = texture(ripples, a).r + texture(ripples, b).r * 0.55;
	float hx = texture(ripples, a + vec2(STEP, 0.0)).r + texture(ripples, b + vec2(STEP, 0.0)).r * 0.55;
	float hz = texture(ripples, a + vec2(0.0, STEP)).r + texture(ripples, b + vec2(0.0, STEP)).r * 0.55;
	vec3 n = normalize(vec3((h - hx) * (3.6 - away * 3.0), 1.0, (h - hz) * (3.6 - away * 3.0)));
	vec2 off = max(vec2(shore.x - p.x, shore.y - p.y), p - shore.zw);
	float d = length(max(off, vec2(0.0)));
	float wash = sin(d * 1.6 - TIME * 1.4 + h * 6.0) * 0.5 + 0.5;
	float foam = (1.0 - smoothstep(2.0, 7.5, d + h * 2.0 - wash * 1.6)) * smoothstep(0.55, 0.85, h * 0.6 + wash * 0.35);
	vec3 colour = mix(deep, far_water, away) * (0.8 + h * 0.3);
	colour = mix(vec3(dot(colour, vec3(0.33))), colour, 0.8);
	ALBEDO = mix(colour, vec3(0.75, 0.78, 0.78), foam);
	ROUGHNESS = mix(mix(0.12, 0.34, away), 0.9, foam);
	SPECULAR = 0.5;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}
