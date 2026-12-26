// Rain darkening and shining the ground and walls, and snow lying on what faces up, both kept
// off where a roof is overhead. Weather sets these from how long it has been raining or snowing.
global uniform float weather_wet;
global uniform float weather_snow;
global uniform sampler2D weather_heights : filter_nearest, repeat_disable;
global uniform vec4 weather_area;

float weather_value(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	// A hash without sines: those break into blocks on some graphics chips.
	vec4 q = fract((i.xyxy + vec4(0.0, 0.0, 1.0, 0.0)) * 0.1031);
	vec4 r = fract((i.xyxy + vec4(0.0, 1.0, 1.0, 1.0)) * 0.1031);
	vec4 x = vec4(q.x, q.z, r.x, r.z);
	vec4 y = vec4(q.y, q.w, r.y, r.w);
	vec4 d = x * (y + 33.33) + y * (x + 33.33) + x * (x + 33.33);
	x += d;
	y += d;
	vec4 h = fract((x + y) * (x + d));
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}

// at is the spot in the world, up how much the face looks up, noise any patchy 0 to 1.
void weather_surface(vec3 at, float up, float noise, inout vec3 albedo, inout float rough, inout float specular) {
	if (weather_wet + weather_snow <= 0.001) {
		return;
	}
	float roof = textureLod(weather_heights, (at.xz - weather_area.xy) / weather_area.zw, 0.0).r;
	float open = 1.0 - smoothstep(0.12, 0.4, roof - at.y);
	float top = smoothstep(0.55, 0.9, up);
	// Rain wets the hollows and the flats first; walls less.
	float wet = clamp(weather_wet * 1.5 - (noise - 0.35) * (1.0 - weather_wet), 0.0, 1.0) * open * mix(0.6, 1.0, top);
	albedo *= mix(1.0, 0.56, wet);
	rough = mix(rough, mix(0.7, 0.5, top), wet);
	specular = mix(specular, 0.28, wet);
	if (weather_snow > 0.001) {
		// Patchy at two sizes, thinner on whatever is light and stands proud, so that stones,
		// ruts and the grain of the ground still show through.
		float drift = weather_value(at.xz * 0.7) * 0.55
				+ weather_value(mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * at.xz * 3.4) * 0.45;
		float proud = dot(albedo, vec3(0.33));
		// Thinner on a slope, where it slides, so banks keep their earth.
		float snow = smoothstep(0.34, 0.86, weather_snow * 1.15 + (drift - 0.5) * 1.3 + (noise - 0.5) * 0.6
				- proud * 0.7 - (1.0 - clamp(up, 0.0, 1.0)) * 1.4) * open * top;
		vec3 white = vec3(0.4, 0.4, 0.405) * (0.62 + drift * 0.62 + proud * 0.9);
		albedo = mix(albedo, white, snow * 0.9);
		rough = mix(rough, 0.86, snow);
		specular = mix(specular, 0.15, snow);
	}
}
