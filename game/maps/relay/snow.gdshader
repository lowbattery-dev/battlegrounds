// The snow on the ground: white only where the sky reaches, blue in the shade, warm under the lamps,
// packed to dirty ice where people walk. Baked light as the walls have it.
shader_type spatial;
render_mode diffuse_lambert;

#include "res://maps/relay/relay_snow.gdshaderinc"
#include "res://sky/cloud_shade.gdshaderinc"

uniform sampler3D light_volume : filter_linear, repeat_disable;
uniform vec3 light_from;
uniform vec3 light_span;
uniform vec3 fill_open = vec3(0.16, 0.23, 0.4);
uniform float lamp_power = 3.0;

varying vec3 spot;

void vertex() {
	spot = VERTEX;
}

void fragment() {
	vec4 snow = snow_at(spot.xz);
	float packed = COLOR.r;
	vec3 at = (spot + vec3(0.0, 0.3, 0.0) - light_from) / light_span;
	bool inside = all(greaterThan(at, vec3(0.0))) && all(lessThan(at, vec3(1.0)));
	vec4 baked = inside ? texture(light_volume, at) : vec4(0.0, 0.0, 0.0, 1.0);
	// Boots: ragged patches of packed snow and the odd print through to the ice.
	float ragged = texture(snow_diff, spot.xz / 3.7).g - 0.62;
	float trod = smoothstep(0.3, 0.75, packed + ragged * 1.6);
	vec3 col = SNOW_WHITE * snow.x;
	vec3 ice = vec3(0.36, 0.38, 0.43) * (0.75 + 0.5 * texture(snow_diff, spot.xz / 0.9).g);
	col = mix(col, ice, trod * 0.75);
	ALBEDO = col * col;
	ROUGHNESS = mix(0.86, 0.42, trod * smoothstep(0.55, 0.7, texture(snow_diff, spot.xz / 1.7).g));
	SPECULAR = 0.35;
	// The relief is handed over as a tilt of the flat ground.
	vec2 tilt = (snow.yz - 0.5) * mix(1.5, 2.6, trod);
	vec3 n = normalize(vec3(NORMAL.x, NORMAL.y, NORMAL.z));
	vec3 bent = normalize((VIEW_MATRIX * vec4(tilt.x, 0.0, -tilt.y, 0.0)).xyz + n);
	NORMAL = bent;
	float sky = mix(0.35, 1.0, smoothstep(0.0, 0.75, baked.a));
	EMISSION = ALBEDO * (baked.rgb * 2.0 * lamp_power + fill_open * sky);
	vec3 eye = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float near = 1.0 - smoothstep(4.0, 14.0, length(VERTEX));
	EMISSION += vec3(0.9, 0.95, 1.1) * snow_glint(spot, eye) * near * sky * (1.0 - trod) * 0.9;
	ALBEDO *= cloud_light(spot);
	AO = sky;
	AO_LIGHT_AFFECT = 0.3;
}
