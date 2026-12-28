// The snow on the ground: white where the sky reaches, blue in the shade, warm under the lamps,
// packed to dirty ice where people walk, with boot prints and the ruts of the snow vehicle. Baked
// light as the walls have it. Four texture reads for a pixel.
shader_type spatial;
render_mode diffuse_lambert;

#include "res://maps/relay/relay_snow.gdshaderinc"

uniform sampler2D snow_nor : filter_linear_mipmap, repeat_enable;
uniform sampler3D light_volume : filter_linear, repeat_disable;
uniform vec3 light_from;
uniform vec3 light_span;
uniform vec3 fill_open = vec3(0.27, 0.29, 0.35);
uniform float lamp_power = 3.0;

varying vec3 spot;

// Where the snow vehicle has driven: from and to.
const vec4 TRACKS[3] = vec4[](vec4(-1.6, -12.5, -12.0, -10.0), vec4(-12.0, -10.0, -20.0, -11.5), vec4(-20.0, -11.5, -32.0, -5.0));

// One boot print in a cell of ground, or none: how deep, and which way its sides lean.
vec3 boot(vec2 place) {
	vec2 cell = floor(place / 0.62);
	float n = fract(sin(dot(cell, vec2(127.1, 311.7))) * 43758.55);
	float m = fract(n * 91.73);
	if (m < 0.45) {
		return vec3(0.0);
	}
	vec2 off = place - (cell + 0.3 + 0.4 * vec2(n, m)) * 0.62;
	float a = n * 6.283;
	off = mat2(vec2(cos(a), -sin(a)), vec2(sin(a), cos(a))) * off;
	// Sole and heel.
	float d = min(length((off - vec2(0.0, 0.04)) / vec2(0.062, 0.095)), length((off + vec2(0.0, 0.1)) / vec2(0.052, 0.06)));
	return vec3(1.0 - smoothstep(0.75, 1.05, d), normalize(off + 0.0001) * smoothstep(0.55, 0.95, d) * (1.0 - smoothstep(0.95, 1.3, d)));
}

void vertex() {
	spot = VERTEX;
}

void fragment() {
	float fine = texture(snow_diff, spot.xz / 2.3).g;
	float broad = texture(snow_diff, spot.xz / 11.0 + vec2(0.37, 0.61)).g;
	float packed = COLOR.r;
	vec3 at = (spot + vec3(0.0, 0.3, 0.0) - light_from) / light_span;
	bool inside = all(greaterThan(at, vec3(0.0))) && all(lessThan(at, vec3(1.0)));
	vec4 baked = inside ? texture(light_volume, at) : vec4(0.0, 0.0, 0.0, 1.0);
	// Ragged patches of packed snow.
	float ragged = broad - 0.62;
	float trod = smoothstep(0.3, 0.75, packed + ragged * 1.8);
	vec3 col = SNOW_WHITE * (1.0 + (fine - 0.62) * 0.55 + ragged * 0.35);
	col = mix(col, vec3(0.36, 0.38, 0.43) * (0.4 + fine), trod * 0.75);
	vec2 tilt = (texture(snow_nor, spot.xz / 2.3).xy - 0.5) * mix(1.8, 2.8, trod);
	float near = 1.0 - smoothstep(10.0, 16.0, -VERTEX.z);
	if (near > 0.0) {
		vec3 print = boot(spot.xz) * smoothstep(0.02, 0.3, packed + ragged) * (1.0 - trod * 0.5) * near;
		col *= 1.0 - print.x * 0.09;
		tilt += print.yz * 1.9;
	}
	if (spot.z < -3.0 && spot.z > -14.5 && spot.x < 0.0) {
		float rut = 100.0;
		vec2 rut_way = vec2(1.0, 0.0);
		for (int i = 0; i < 3; i++) {
			vec2 from = TRACKS[i].xy;
			vec2 run = TRACKS[i].zw - from;
			float d = length(spot.xz - from - run * clamp(dot(spot.xz - from, run) / dot(run, run), 0.0, 1.0));
			if (d < rut) {
				rut = d;
				rut_way = normalize(vec2(-run.y, run.x));
			}
		}
		float groove = 1.0 - smoothstep(0.2, 0.27, abs(rut - 0.98));
		float pads = 0.65 + 0.35 * step(0.5, fract((spot.x * rut_way.y - spot.z * rut_way.x) * 5.5));
		col *= 1.0 - groove * 0.2 * pads;
		tilt += vec2(groove * (pads - 0.82) * 1.6);
	}
	ALBEDO = col * col;
	ROUGHNESS = mix(0.86, 0.45, trod * smoothstep(0.55, 0.7, fine));
	SPECULAR = 0.35;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(tilt.x, 0.0, -tilt.y, 0.0)).xyz);
	float sky = mix(0.35, 1.0, smoothstep(0.0, 0.75, baked.a));
	EMISSION = ALBEDO * (baked.rgb * 2.0 * lamp_power + fill_open * sky);
	// Single crystals catching the light close by: they come and go as the eye moves.
	if (near > 0.0) {
		vec3 cell = floor(spot * 55.0);
		float n = fract(sin(dot(cell, vec3(12.99, 78.23, 37.72))) * 43758.55);
		vec3 eye = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
		float turn = fract(n * 91.7 + dot(eye, vec3(3.1, 4.7, 2.3)) * 2.6);
		EMISSION += vec3(0.8, 0.85, 1.0) * step(0.986, n) * smoothstep(0.82, 1.0, turn) * near * sky * (1.0 - trod);
	}
	AO = sky;
	AO_LIGHT_AFFECT = 0.3;
}
