shader_type canvas_item;
render_mode blend_premul_alpha;
// The soldier or the gun laid over the hall, with the colour grade of the hall's picture (picture.gdshader).

varying float shown;

void vertex() {
	shown = COLOR.a;
}

vec3 to_light(vec3 c) {
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
}

vec3 to_screen(vec3 c) {
	return mix(1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055, c * 12.92, lessThan(c, vec3(0.0031308)));
}

void fragment() {
	vec4 seen = texture(TEXTURE, UV);
	if (seen.a < 0.004) {
		discard;
	}
	vec3 colour = to_light(clamp(seen.rgb / seen.a, 0.0, 1.0));
	float bright = dot(colour, vec3(0.2126, 0.7152, 0.0722));
	colour *= mix(vec3(0.95, 1.0, 1.06), vec3(1.03, 1.0, 0.95), smoothstep(0.0, 0.35, bright));
	colour = mix(vec3(bright), colour, 0.84);
	colour += vec3(0.0034, 0.0048, 0.0084) * (1.0 - clamp(colour, 0.0, 1.0));
	colour *= 1.0 - 0.28 * smoothstep(0.55, 1.45, length(UV * 2.0 - 1.0));
	COLOR = vec4(to_screen(clamp(colour, 0.0, 1.0)) * seen.a, seen.a) * shown;
}
