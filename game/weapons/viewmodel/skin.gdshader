shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx, ambient_light_disabled, fog_disabled;
// Everything held in the hands that has photo textures: guns, gloves and sleeves.
// The sun and lamps come from the game as usual. Light from all round, and what the metal mirrors,
// comes from one small picture of the map's surroundings (see art/guns/surroundings.py).

#include "res://weapons/viewmodel/view.gdshaderinc"
#include "res://weapons/viewmodel/surroundings.gdshaderinc"

uniform sampler2D colour_map : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
// The flash of a shot: where it is, seen from the eye, and how bright right now.
global uniform vec3 muzzle_at;
global uniform float muzzle_glow;
// Looking through a short scope, the gun itself must not show inside the glass: nothing of it further
// than "y" metres is drawn within "x" screen heights of the middle. Set by attachments/gadgets.gd.
uniform vec2 scope_hole = vec2(0.0);
// Red: how open to the light. Green: roughness. Blue: metal.
uniform sampler2D orm_map : filter_linear_mipmap_anisotropic, repeat_disable;

// How much of the sun gets through the clouds to where the player stands.
global uniform float cloud_sun;

void vertex() {
	#include "res://weapons/viewmodel/view_vertex.gdshaderinc"
}

void fragment() {
	if (scope_hole.x > 0.0 && -VERTEX.z > scope_hole.y && length(FRAGCOORD.xy - VIEWPORT_SIZE * 0.5) < scope_hole.x * VIEWPORT_SIZE.y) {
		discard;
	}
	vec3 colour = texture(colour_map, UV).rgb;
	vec3 orm = texture(orm_map, UV).rgb;
	vec2 tilt = texture(normal_map, UV).rg * 2.0 - 1.0;
	NORMAL = normalize(TANGENT * tilt.x + BINORMAL * tilt.y + NORMAL * sqrt(max(1.0 - dot(tilt, tilt), 0.0)));
	ALBEDO = colour;
	ALBEDO *= mix(vec3(0.66, 0.69, 0.76), vec3(1.0), cloud_sun);
	// The top of a receiver seen nearly edge on, as when aiming along it, would shine like chrome:
	// parkerised steel scatters there, so it is made rougher and less of a mirror.
	float up = dot(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	float along = smoothstep(0.15, 0.75, 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0)) * smoothstep(0.15, 0.7, up) * orm.b;
	vec3 surface = vec3(orm.r, mix(orm.g, max(orm.g, 0.85), along), orm.b * (1.0 - along * 0.7));
	ALBEDO *= 1.0 - along * 0.5;
	SPECULAR = 0.5 * (1.0 - along * 0.85);
	ROUGHNESS = surface.g;
	METALLIC = surface.b;
	EMISSION = surroundings_light(NORMAL, VIEW, INV_VIEW_MATRIX, colour, surface) * (1.0 - along * 0.6);
	if (muzzle_glow > 0.0) {
		// It catches the edges that face it and dies away within a hand's breadth or two.
		vec3 to = muzzle_at - VERTEX;
		float far = length(to);
		to /= max(far, 0.001);
		float near = 1.0 / (1.0 + far * far * 38.0);
		float face = max(dot(NORMAL, to), 0.0);
		float glint = pow(max(dot(NORMAL, normalize(to + VIEW)), 0.0), mix(60.0, 8.0, orm.g));
		EMISSION += vec3(1.0, 0.6, 0.28) * muzzle_glow * near * orm.r * (colour * face * 2.2 + glint * mix(0.12, 0.7, orm.b) * (1.0 - orm.g * 0.6));
	}
}
