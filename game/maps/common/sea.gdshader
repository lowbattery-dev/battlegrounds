// Cold open water: dark close in, paler towards the horizon, with drifting swell and glints.
shader_type spatial;
render_mode unshaded;

uniform sampler2D ripples : repeat_enable, filter_linear_mipmap;
uniform vec3 deep : source_color;
uniform vec3 far_water : source_color;
uniform vec3 glint : source_color;

varying vec3 spot;

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = spot.xz;
	float swell = texture(ripples, p * vec2(0.006, 0.019) + vec2(TIME * 0.004, TIME * 0.009)).r;
	float chop = texture(ripples, p * vec2(0.031, 0.052) - vec2(TIME * 0.011, TIME * 0.006)).r;
	float away = smoothstep(40.0, 340.0, length(VERTEX));
	vec3 colour = mix(deep, far_water, away);
	colour *= 0.82 + swell * 0.36;
	colour = mix(colour, glint, smoothstep(0.66, 0.8, chop * 0.6 + swell * 0.4) * (0.6 - away * 0.3));
	ALBEDO = colour;
}
