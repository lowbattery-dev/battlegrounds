shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// Glove leather and sleeve cloth: photographed grain with painted wear, lit by the map's own sun and
// sky, drawn with the weapon's field of view like everything else in the hands.

#include "res://weapons/viewmodel/view.gdshaderinc"

uniform sampler2D albedo_map : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic;
// Shade in the corners, roughness, metal.
uniform sampler2D orm_map : filter_linear_mipmap_anisotropic;

// The maps have no sky reflections, so shiny parts mirror three simple bands, as the gun does.
const vec3 SKY = vec3(0.42, 0.52, 0.64);
const vec3 HORIZON = vec3(0.95, 0.9, 0.8);
const vec3 GROUND = vec3(0.2, 0.17, 0.13);
const vec3 GLINT_FROM = vec3(-0.5, 0.75, 0.43);

void vertex() {
	#include "res://weapons/viewmodel/view_vertex.gdshaderinc"
}

void fragment() {
	vec3 colour = texture(albedo_map, UV).rgb;
	vec3 orm = texture(orm_map, UV).rgb;
	float shade = mix(1.0, orm.r, 0.55);
	ALBEDO = colour * shade;
	ROUGHNESS = orm.g;
	METALLIC = orm.b;
	SPECULAR = 0.4;
	NORMAL_MAP = texture(normal_map, UV).rgb;
	AO = orm.r;
	vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	float height = dot(reflect(-VIEW, NORMAL), up);
	vec3 mirrored = mix(GROUND, SKY, smoothstep(-0.3, 0.5, height));
	float width = mix(0.1, 0.5, orm.g);
	mirrored += HORIZON * exp(-pow((height - 0.1) / width, 2.0)) * mix(0.9, 0.25, orm.g);
	float graze = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 5.0);
	float shine = orm.b * 0.3 + graze * 0.1 * (1.0 - orm.g * 0.6);
	float facing = max(dot(NORMAL, normalize(GLINT_FROM)), 0.0);
	// A little fill, so the shaded side of the hands never turns into a black hole.
	EMISSION = (colour * (0.05 + 0.1 * facing) + mirrored * shine) * shade;
}
