// Smoke and gas: a few big camera-facing puffs of simulated smoke, lit by the map's sun and sky.
// Instance origin is the puff's place in the cloud; custom is (picture, chance, width, brightness).
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, skip_vertex_transform,
		fog_disabled, shadows_disabled;

uniform sampler2D atlas : filter_linear_mipmap, repeat_disable;
// What is solid behind the puffs, so they fade where they touch it and show no straight cut.
uniform sampler2D solid : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec4 tint;
uniform float age;
uniform float grow;
uniform float thin;
uniform vec3 sun_colour = vec3(1.2, 0.85, 0.55);
uniform vec3 sky_colour = vec3(0.3, 0.36, 0.45);

#include "res://fx/outline.gdshaderinc"

varying float shade;
varying float thick;
varying float high;
varying vec2 on_card;

void vertex() {
	float chance = INSTANCE_CUSTOM.y;
	vec3 home = MODEL_MATRIX[3].xyz * grow + NODE_POSITION_WORLD * (1.0 - grow);
	// It churns slowly where it hangs.
	home += vec3(sin(age * 0.5 + chance * 30.0), sin(age * 0.37 + chance * 11.0) * 0.4, cos(age * 0.43 + chance * 19.0)) * 0.28;
	float size = INSTANCE_CUSTOM.z * (0.3 + 0.7 * grow) * (1.0 + thin * 0.35);
	vec3 centre = (VIEW_MATRIX * vec4(home, 1.0)).xyz;
	float depth = max(-centre.z, 0.05);
	float turn = chance * 6.28 + age * (chance - 0.5) * 0.22;
	// The well-formed lumps of the smoky burst (cells 44 to 53 of fx/tex/blast.png); the card is cut to
	// the lump's own shape, never wider than the round fade below.
	int own = int(INSTANCE_CUSTOM.x) + 44;
	vec2 spot = outline_corner(int(VERTEX.x), 128 + own, 128 + own, false, 0.5);
	vec2 offset = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * vec2(spot.x, -spot.y) * size;
	// Puffs against the eye thin away: the screen haze takes over inside the cloud.
	thick = tint.a * smoothstep(0.3, 2.6, depth) * (1.0 - thin) * min(age * 3.0, 1.0);
	high = clamp(MODEL_MATRIX[3].y - NODE_POSITION_WORLD.y, 0.0, 2.0) * 0.5;
	shade = INSTANCE_CUSTOM.w;
	float pull = min(size * 0.3, depth * 0.3);
	VERTEX = (centre + vec3(offset, 0.0)) * (1.0 - pull / depth);
	on_card = spot * 2.0;
	UV = (vec2(mod(float(own), 8.0), floor(float(own) / 8.0)) + spot + 0.5) / vec2(8.0, 8.0);
}

void fragment() {
	vec4 tex = texture(atlas, UV);
	// Round, so the corners of the card never show, and soft against walls and ground.
	float cover = clamp(tex.a * 1.7, 0.0, 1.0) * thick * smoothstep(1.0, 0.7, length(on_card));
	if (cover < 0.01) {
		discard;
	}
	vec4 behind = INV_PROJECTION_MATRIX * vec4(vec3(SCREEN_UV, textureLod(solid, SCREEN_UV, 0.0).r) * 2.0 - 1.0, 1.0);
	cover *= clamp((VERTEX.z - behind.z / behind.w) / 0.7, 0.0, 1.0);
	if (cover < 0.01) {
		discard;
	}
	vec3 colour = tint.rgb * shade * (sun_colour * tex.r * (0.06 + 0.3 * high) + sky_colour * (0.35 + tex.g * 0.55) + 0.03);
	ALBEDO = colour * cover;
	ALPHA = cover;
}
