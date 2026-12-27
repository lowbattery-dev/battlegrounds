shader_type spatial;
render_mode unshaded, cull_back;
// A gun or a part of one under the studio's soft boxes (softbox.gdshaderinc). The same maps as in
// the hands (weapons/viewmodel/skin.gdshader).

#include "res://ui/lobby/softbox.gdshaderinc"

uniform sampler2D colour_map : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D orm_map : filter_linear_mipmap_anisotropic, repeat_disable;
// Stand-ins have no maps: colour from the vertices, metal and roughness from UV.
uniform bool painted = false;
uniform float exposure = 1.35;

void fragment() {
	vec3 colour = COLOR.rgb;
	vec3 orm = vec3(1.0, UV.y, UV.x);
	vec3 normal = normalize(NORMAL);
	if (!painted) {
		colour = texture(colour_map, UV).rgb;
		orm = texture(orm_map, UV).rgb;
		vec2 tilt = texture(normal_map, UV).rg * 2.0 - 1.0;
		normal = normalize(TANGENT * tilt.x + BINORMAL * tilt.y + NORMAL * sqrt(max(1.0 - dot(tilt, tilt), 0.0)));
	}
	vec3 n = normalize(mat3(INV_VIEW_MATRIX) * normal);
	vec3 v = normalize(mat3(INV_VIEW_MATRIX) * VIEW);
	vec3 light = studio_light(colour, orm.b, orm.g, orm.r, n, v) * exposure;
	// The brightest glints roll off softly, like on film.
	ALBEDO = light * 1.1 / (1.0 + light * 0.45);
}
