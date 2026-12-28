// The sky and everything far off: the photograph of an old rail terminal, birches, bushes and a
// track that runs away into them. It is mirrored, so that its sun stands in the south west and its
// track leaves to the west. The sharp band round the horizon is what is seen; the whole picture in
// floating point lights the shade and is mirrored by steel and ice.
shader_type sky;

uniform sampler2D band : source_color, filter_linear, repeat_enable;
uniform sampler2D whole : filter_linear, repeat_enable;
// Where the sun stands: as a share of the turn in the picture, and as a bearing on the map.
uniform float sun_u = 0.5994;
uniform float bearing = 3.927;
uniform float energy = 1.0;
// The band's top and height in the whole picture.
const float FROM = 0.25;
const float TALL = 0.29468;

void sky() {
	vec3 d = EYEDIR;
	vec2 at = vec2(fract(sun_u - (atan(d.x, -d.z) - bearing) / TAU), acos(clamp(d.y, -1.0, 1.0)) / PI);
	vec3 col = textureLod(whole, at, 0.0).rgb;
	if (!AT_CUBEMAP_PASS) {
		float v = (at.y - FROM) / TALL;
		if (v > 0.0 && v < 1.0) {
			col = mix(col, textureLod(band, vec2(at.x, v), 0.0).rgb, smoothstep(0.0, 0.08, v));
		}
	}
	// The disc itself and its glare, which the light map holds back.
	float near_sun = LIGHT0_ENABLED ? max(dot(d, LIGHT0_DIRECTION), 0.0) : 0.0;
	col += vec3(1.0, 0.9, 0.75) * (pow(near_sun, 2500.0) * 6.0 + pow(near_sun, 40.0) * 0.12);
	COLOR = col * energy;
}
