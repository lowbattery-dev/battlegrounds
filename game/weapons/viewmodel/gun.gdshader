shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// The one material of the rifle and hands: colour from the vertices, metallic and roughness from UV.

#include "res://weapons/viewmodel/view.gdshaderinc"

// Where the soft lamp that makes metal glint sits, seen from the eye.
const vec3 GLINT_FROM = vec3(-0.5, 0.75, 0.43);

void vertex() {
	#include "res://weapons/viewmodel/view_vertex.gdshaderinc"
}

void fragment() {
	vec3 colour = mix(pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), COLOR.rgb / 12.92, lessThan(COLOR.rgb, vec3(0.04045)));
	ALBEDO = colour;
	METALLIC = UV.x;
	ROUGHNESS = UV.y;
	// A little light of its own, so chamfers and steel still read in shade.
	float facing = max(dot(NORMAL, normalize(GLINT_FROM)), 0.0);
	float glint = pow(facing, 10.0) * UV.x;
	float graze = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	EMISSION = colour * (0.09 + 0.3 * facing) + vec3(0.07, 0.078, 0.09) * glint + vec3(0.014, 0.018, 0.024) * graze;
}
