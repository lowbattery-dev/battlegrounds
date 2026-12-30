shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled;
// A plume of steam: a filmed column (Unity Labs, CC0), standing on its source and turned to the
// camera, bright at its edges where the lamp behind shines through.

uniform sampler2D film_of : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 colour : source_color = vec3(0.72, 0.68, 0.64);
uniform float strength = 0.6;
uniform float lean = 0.0;
uniform float phase = 0.0;
uniform float pace = 17.0;

varying vec2 cell;

void vertex() {
	cell = UV;
	float high = 1.0 - UV.y;
	// Leans and wavers as it climbs.
	float over = lean * high * high + sin(TIME * 1.3 + phase * 7.0 + high * 3.0) * 0.05 * high;
	vec3 right = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
	vec3 foot = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 at = foot + right * (VERTEX.x + over) + vec3(0.0, VERTEX.y, 0.0);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at, 1.0);
}

float frame(float number, vec2 at) {
	float n = mod(number, 64.0);
	vec2 from = vec2(mod(n, 16.0), floor(n / 16.0));
	return texture(film_of, (from + at) / vec2(16.0, 4.0)).a;
}

void fragment() {
	float t = TIME * pace + phase * 64.0;
	float thick = mix(frame(floor(t), cell), frame(floor(t) + 1.0, cell), fract(t));
	// Born out of the pipe, lost at the top and at the sides.
	thick *= smoothstep(1.0, 0.86, cell.y) * smoothstep(0.0, 0.25, cell.y) * smoothstep(0.0, 0.2, cell.x) * smoothstep(1.0, 0.8, cell.x);
	ALBEDO = colour * (0.55 + 0.75 * (1.0 - thick));
	ALPHA = thick * strength;
}
