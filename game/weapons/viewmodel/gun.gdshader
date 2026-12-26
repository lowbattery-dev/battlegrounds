shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// The one material of the rifle and hands: colour from the vertices, metallic and roughness from UV.

#include "res://weapons/viewmodel/view.gdshaderinc"

// The maps have no sky reflections (too slow for small graphics chips), and metal without
// anything to reflect is black. So the gun mirrors these three simple bands instead.
const vec3 SKY = vec3(0.42, 0.52, 0.64);
const vec3 HORIZON = vec3(0.95, 0.9, 0.8);
const vec3 GROUND = vec3(0.2, 0.17, 0.13);
// Where the soft lamp that picks out edges sits, seen from the eye.
const vec3 GLINT_FROM = vec3(-0.5, 0.75, 0.43);

// How much of the sun gets through the clouds to where the player stands.
global uniform float cloud_sun;

void vertex() {
	#include "res://weapons/viewmodel/view_vertex.gdshaderinc"
}

void fragment() {
	vec3 colour = mix(pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), COLOR.rgb / 12.92, lessThan(COLOR.rgb, vec3(0.04045)));
	// Lift near-black parts only, or the film-like tone curve swallows every panel line.
	float dark = 1.0 - smoothstep(0.03, 0.14, dot(colour, vec3(0.3, 0.6, 0.1)));
	colour += (colour * 0.6 + 0.01) * dark;
	ALBEDO = colour;
	ALBEDO *= mix(vec3(0.66, 0.69, 0.76), vec3(1.0), cloud_sun);
	METALLIC = UV.x;
	ROUGHNESS = UV.y;
	vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	float height = dot(reflect(-VIEW, NORMAL), up);
	vec3 mirrored = mix(GROUND, SKY, smoothstep(-0.3, 0.5, height));
	// Rough parts smear the bright horizon out; smooth ones show it as a crisp line.
	float width = mix(0.1, 0.5, UV.y);
	mirrored += HORIZON * exp(-pow((height - 0.1) / width, 2.0)) * mix(0.9, 0.25, UV.y);
	float graze = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 5.0);
	float shine = mix(0.045, 0.24, UV.x) * mix(1.0, 0.45, UV.y) + graze * 0.22 * (1.0 - UV.y * 0.7);
	float facing = max(dot(NORMAL, normalize(GLINT_FROM)), 0.0);
	EMISSION = colour * (0.1 + 0.25 * facing) + mirrored * shine;
}
