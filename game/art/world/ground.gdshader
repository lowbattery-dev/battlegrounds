// The ground: dry grass, bare earth and gravel blended by weights in the vertices, with the
// stones standing through the earth first, damp dips and two wheel ruts along the road.
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

uniform sampler2DArray albedo_maps : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray normal_maps : filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_map : filter_linear_mipmap, repeat_enable;

// MapSurf.DIRT, GRAVEL, GRASS.
const float EARTH = 17.0;
const float STONES = 16.0;
const float TURF = 19.0;

#include "res://sky/cloud_shade.gdshaderinc"
#include "res://fx/weather/surfaces.gdshaderinc"

varying vec3 spot;
varying vec3 weights;
varying vec3 facing;

void vertex() {
	spot = VERTEX;
	weights = CUSTOM0.xyz;
	facing = NORMAL;
}

void fragment() {
	// Faces that stand nearly upright take the pictures from the side, or they smear into stripes.
	float upright = step(facing.y, 0.6);
	vec2 side = abs(facing.x) > abs(facing.z) ? spot.zy : spot.xy;
	vec2 p = mix(spot.xz, side, upright) * 0.5;
	vec3 turf = texture(albedo_maps, vec3(p * 1.13, TURF)).rgb * 2.0;
	vec3 earth = texture(albedo_maps, vec3(p * 0.71 + 0.3, EARTH)).rgb * 2.0;
	vec3 stones = texture(albedo_maps, vec3(p, STONES)).rgb * 2.0;
	vec4 patches = texture(noise_map, p * 0.038);
	vec3 height = vec3(dot(turf, vec3(0.33)), dot(earth, vec3(0.33)), dot(stones, vec3(0.33)));
	vec3 w = max(weights + (height - 1.0) * 0.7 * step(vec3(0.02), weights), vec3(0.0));
	float top = max(w.x, max(w.y, w.z));
	w = max(w - (top - 0.22), vec3(0.0));
	w /= max(w.x + w.y + w.z, 0.001);

	// The road from the gate, and the ruts trucks have worn down it.
	float road = abs(spot.x - 3.0 - sin(spot.z * 0.11) * 2.0);
	float rut = (1.0 - smoothstep(0.14, 0.34, abs(road - 1.05))) * smoothstep(13.0, 19.0, spot.z);
	float tread = 0.5 + 0.5 * step(0.5, fract(spot.z * 4.5 + road * 2.0));

	// Late afternoon: dry earth and stone, little colour of their own.
	turf = mix(vec3(dot(turf, vec3(0.33))), turf, 0.6);
	earth = mix(vec3(dot(earth, vec3(0.33))), earth, 0.35);
	stones = mix(vec3(1.0), stones, 0.72);
	stones = mix(vec3(dot(stones, vec3(0.33))), stones, 0.3);
	vec3 col = turf * vec3(0.56, 0.52, 0.4) * w.x + earth * vec3(0.57, 0.53, 0.47) * w.y
			+ stones * vec3(0.57, 0.55, 0.52) * w.z;
	col *= 0.78 + patches.r * 0.46;
	col = mix(col, col * vec3(1.08, 1.04, 0.95), smoothstep(0.5, 0.75, patches.g));
	col *= 1.0 - rut * (0.14 + 0.12 * tread);
	float damp = smoothstep(0.6, 0.8, patches.b + rut * 0.07) * (1.0 - w.x);
	col *= 1.0 - damp * 0.18;

	float layer = w.x >= w.y && w.x >= w.z ? TURF : (w.y >= w.z ? EARTH : STONES);
	float scale = layer == TURF ? 1.13 : (layer == EARTH ? 0.71 : 1.0);
	vec4 bump = texture(normal_maps, vec3(p * scale + (layer == EARTH ? 0.3 : 0.0), layer));

	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ALBEDO *= cloud_light(spot);
	ROUGHNESS = mix(0.95, 0.45, damp);
	SPECULAR = mix(0.12, 0.25, damp);
	NORMAL_MAP = vec3(bump.a, bump.g, 1.0);
	NORMAL_MAP_DEPTH = mix(0.9, 0.3, damp) * (1.0 - upright);
	AO = bump.b;
	AO_LIGHT_AFFECT = 0.4;
	vec3 albedo = ALBEDO;
	float rough = ROUGHNESS;
	float specular = SPECULAR;
	weather_surface(spot, 1.0, patches.b, albedo, rough, specular);
	ALBEDO = albedo;
	ROUGHNESS = rough;
	SPECULAR = specular;
}
