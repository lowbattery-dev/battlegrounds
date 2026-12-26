shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx, ambient_light_disabled, fog_disabled;
// Everything held in the hands that has photo textures: guns, gloves and sleeves.
// The sun and lamps come from the game as usual. Light from all round, and what the metal mirrors,
// comes from one small picture of the map's surroundings (see art/guns/surroundings.py).

#include "res://weapons/viewmodel/view.gdshaderinc"
#include "res://weapons/viewmodel/surroundings.gdshaderinc"

uniform sampler2D colour_map : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
// Red: how open to the light. Green: roughness. Blue: metal.
uniform sampler2D orm_map : filter_linear_mipmap_anisotropic, repeat_disable;

void vertex() {
	#include "res://weapons/viewmodel/view_vertex.gdshaderinc"
}

void fragment() {
	vec3 colour = texture(colour_map, UV).rgb;
	vec3 orm = texture(orm_map, UV).rgb;
	vec2 tilt = texture(normal_map, UV).rg * 2.0 - 1.0;
	NORMAL = normalize(TANGENT * tilt.x + BINORMAL * tilt.y + NORMAL * sqrt(max(1.0 - dot(tilt, tilt), 0.0)));
	ALBEDO = colour;
	ROUGHNESS = orm.g;
	METALLIC = orm.b;
	EMISSION = surroundings_light(NORMAL, VIEW, INV_VIEW_MATRIX, colour, orm);
}
