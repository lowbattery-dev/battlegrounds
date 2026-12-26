// The grown hills: colour and fine relief come from pictures baked by art/land/terrain.py,
// the sun is the engine's own (so weather and cloud shade agree), the hills' own shadows are
// baked, and a little photo grain near by keeps the slopes from looking washed.
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

uniform sampler2D albedo_picture : filter_linear_mipmap_anisotropic, repeat_disable;
// World-space normal in rgb, sunlight reaching the spot in alpha.
uniform sampler2D relief_picture : filter_linear_mipmap, repeat_disable;
uniform sampler2DArray albedo_maps : filter_linear_mipmap, repeat_enable;
uniform vec4 area;

#include "res://sky/cloud_shade.gdshaderinc"

varying vec3 spot;

void vertex() {
	spot = VERTEX;
}

void fragment() {
	vec2 uv = (spot.xz - area.xy) / (area.zw - area.xy);
	vec4 relief = texture(relief_picture, uv);
	vec3 n = normalize(relief.rgb * 2.0 - 1.0);
	// MapSurf.COAST: grain only, its colour stays out.
	float grain = dot(texture(albedo_maps, vec3(vec2(spot.x + spot.y * 0.7, spot.z - spot.y * 0.7) * 0.11, 20.0)).rgb, vec3(0.66));
	vec3 col = pow(texture(albedo_picture, uv).rgb, vec3(2.2)) * mix(1.0, grain, 0.45);
	ALBEDO = col * cloud_light(spot) * mix(0.5, 1.0, relief.a);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = 1.0;
}
