// The far picture ring: painted with its own light and haze, so it takes none from the scene.
shader_type spatial;
render_mode unshaded, fog_disabled, depth_prepass_alpha, cull_disabled;

uniform sampler2D picture : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float exposure = 1.0;
uniform sampler2D clouds : filter_linear_mipmap, repeat_enable;
// Which quarter of the ring this is, so that the cloud shadows run on round it.
uniform float quarter = 0.0;
// Where the picture ends above the sea, in the world.
uniform float foot = -1.7;

varying float height;

void vertex() {
	height = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	vec4 seen = texture(picture, UV);
	// Shadows of the clouds, drifting slowly over the far shore.
	float over = texture(clouds, vec2((quarter + UV.x) * 1.25 + TIME * 0.0032, UV.y * 0.7 - TIME * 0.0009)).r;
	float shade = smoothstep(0.47, 0.66, over);
	ALBEDO = seen.rgb * exposure * mix(vec3(1.05, 1.03, 1.0), vec3(0.77, 0.8, 0.87), shade);
	// The lowest rows are the near shore of the photograph, pressed flat: they would draw a dark
	// ring round the harbour. They are cut off raggedly and the sea runs on behind, and just above
	// the cut the picture sinks into the haze over the water.
	float ragged = texture(clouds, vec2((quarter + UV.x) * 2.6, 0.37)).r - 0.5;
	float above = height - foot - ragged * 0.9;
	ALBEDO = mix(vec3(0.4, 0.46, 0.52), ALBEDO, 0.25 + 0.75 * smoothstep(0.0, 2.2, above));
	ALPHA = seen.a * smoothstep(-0.04, 0.04, above);
}
