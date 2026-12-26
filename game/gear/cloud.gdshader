// Smoke and gas: a few big camera-facing puffs from the effects atlas, lit by the map's sun and sky.
// Instance origin is the puff's place in the cloud; custom is (picture, chance, width, brightness).
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, skip_vertex_transform,
		fog_disabled, shadows_disabled;

uniform sampler2D atlas : filter_linear_mipmap, repeat_disable;
uniform vec4 tint;
uniform float age;
uniform float grow;
uniform float thin;
uniform vec3 sun_colour = vec3(1.2, 0.85, 0.55);
uniform vec3 sky_colour = vec3(0.3, 0.36, 0.45);

varying float shade;
varying float thick;
varying float high;

void vertex() {
	float chance = INSTANCE_CUSTOM.y;
	vec3 home = MODEL_MATRIX[3].xyz * grow + NODE_POSITION_WORLD * (1.0 - grow);
	// It churns slowly where it hangs.
	home += vec3(sin(age * 0.5 + chance * 30.0), sin(age * 0.37 + chance * 11.0) * 0.4, cos(age * 0.43 + chance * 19.0)) * 0.28;
	float size = INSTANCE_CUSTOM.z * (0.3 + 0.7 * grow) * (1.0 + thin * 0.35);
	vec3 centre = (VIEW_MATRIX * vec4(home, 1.0)).xyz;
	float depth = max(-centre.z, 0.05);
	float turn = chance * 6.28 + age * (chance - 0.5) * 0.22;
	vec2 offset = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * VERTEX.xy * size;
	// Puffs against the eye thin away: the screen haze takes over inside the cloud.
	thick = tint.a * smoothstep(0.3, 2.6, depth) * (1.0 - thin) * min(age * 3.0, 1.0);
	high = clamp(MODEL_MATRIX[3].y - NODE_POSITION_WORLD.y, 0.0, 2.0) * 0.5;
	shade = INSTANCE_CUSTOM.w;
	float pull = min(size * 0.3, depth * 0.3);
	VERTEX = (centre + vec3(offset, 0.0)) * (1.0 - pull / depth);
	float cell = INSTANCE_CUSTOM.x + 4.0;
	UV = (vec2(mod(cell, 16.0), floor(cell / 16.0)) + UV) / vec2(16.0, 8.0);
}

void fragment() {
	vec4 tex = texture(atlas, UV);
	float cover = clamp(tex.a * 1.7, 0.0, 1.0) * thick;
	if (cover < 0.01) {
		discard;
	}
	vec3 colour = tint.rgb * shade * (sun_colour * tex.r * (0.12 + 0.5 * high) + sky_colour * (0.35 + tex.g * 0.55) + 0.03);
	ALBEDO = colour * cover;
	ALPHA = cover;
}
