// The sky: a photograph of a low sun among small clouds, calmed down. Its own blue is
// taken back, its glare is rolled off so clouds keep their shape, and a band of pale warm
// haze lies on the horizon. The picture is turned so its sun stands where the light comes from.
shader_type sky;

uniform sampler2D picture : filter_linear, repeat_enable;
uniform float turn = 0.0;
uniform float energy = 1.0;
uniform vec3 haze : source_color = vec3(0.78, 0.8, 0.8);
uniform vec3 sun_glow : source_color = vec3(1.0, 0.86, 0.66);

void sky() {
	vec3 d = EYEDIR;
	// Looking below the sea's edge sees the horizon again, then dim ground.
	float up = max(d.y, 0.0);
	vec2 at = vec2((atan(d.x, -d.z) + turn) / TAU, acos(clamp(max(d.y, 0.005), -1.0, 1.0)) / PI);
	vec3 col = textureLod(picture, at, 0.0).rgb * energy;
	float light = dot(col, vec3(0.25, 0.6, 0.15));
	col = mix(col, vec3(light), 0.28);
	col = col / (1.0 + max(light - 0.6, 0.0) * 0.75);
	float near_sun = LIGHT0_ENABLED ? max(dot(d, LIGHT0_DIRECTION), 0.0) : 0.0;
	vec3 band = mix(haze, sun_glow, pow(near_sun, 3.0));
	col = mix(col, band, exp(-up * 9.0) * 0.78);
	col += sun_glow * pow(near_sun, 12.0) * 0.25;
	col = mix(col, vec3(0.22, 0.2, 0.17), smoothstep(0.0, -0.12, d.y));
	COLOR = col;
}
