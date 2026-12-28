// A house flag in the wind: dull red with a pale band, waves running out to the fly.
shader_type spatial;
render_mode cull_disabled, specular_disabled;

varying float slope;

void vertex() {
	float out_at = VERTEX.x / 2.6;
	float phase = VERTEX.x * 3.4 - TIME * 6.5;
	VERTEX.z += sin(phase) * 0.22 * out_at + sin(phase * 2.1 + VERTEX.y * 3.0) * 0.06 * out_at;
	VERTEX.y -= out_at * out_at * 0.22;
	slope = cos(phase) * out_at;
}

void fragment() {
	vec3 cloth = vec3(0.23, 0.045, 0.035);
	cloth = mix(cloth, vec3(0.55, 0.52, 0.44), step(abs(UV.y - 0.5), 0.14));
	ALBEDO = cloth * (1.0 + slope * 0.35);
	ROUGHNESS = 1.0;
}
