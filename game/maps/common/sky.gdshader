// A cold morning sky: a gradient, a warm glow round the low sun and soft clouds.
shader_type sky;

uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;
uniform vec3 zenith : source_color;
uniform vec3 horizon : source_color;
uniform vec3 sun_tint : source_color;
uniform vec3 cloud_light : source_color;
uniform vec3 cloud_shade : source_color;

void sky() {
	float height = max(EYEDIR.y, 0.0);
	vec3 colour = mix(horizon, zenith, pow(height, 0.55));
	float sun = max(dot(EYEDIR, LIGHT0_DIRECTION), 0.0);
	colour += sun_tint * (pow(sun, 6.0) * 0.28 + pow(sun, 900.0) * 3.0);
	// Clouds lie on a flat ceiling, so they shrink towards the horizon.
	vec2 spot = EYEDIR.xz / (height + 0.14);
	float thick = texture(clouds, spot * vec2(0.11, 0.17)).r * 0.7
		+ texture(clouds, spot * 0.37 + 0.37).r * 0.3;
	float cover = smoothstep(0.46, 0.7, thick) * smoothstep(0.0, 0.16, EYEDIR.y);
	vec3 cloud = mix(cloud_light, cloud_shade, smoothstep(0.58, 0.82, thick));
	cloud += sun_tint * pow(sun, 3.0) * 0.25;
	COLOR = mix(colour, cloud, cover * 0.92);
}
