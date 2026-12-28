// The wagons. Each corner carries its paint; the wagon's own weathering picture says where rust has
// run (red), where the track has thrown dirt (green) and where paint has faded, been chalked or
// lettered (blue); photographs of paint, rust and planks give the grain. Light from the baked block,
// as everything on the map takes it.
shader_type spatial;
render_mode diffuse_lambert, cull_back;

uniform sampler2D wear : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D paint_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rust_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wood_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint : source_color = vec3(0.4, 0.2, 0.15);
uniform sampler3D light_volume : filter_linear, repeat_disable;
uniform vec3 light_from;
uniform vec3 light_span;
uniform vec3 fill_open = vec3(0.52, 0.68, 1.02);
uniform vec3 fill_in = vec3(0.46, 0.45, 0.45);
#include "res://sky/cloud_shade.gdshaderinc"

varying vec3 spot;
varying vec3 facing;

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	int kind = int(floor(UV2.x / 100.0 + 0.5));
	vec2 m = vec2(UV2.x - float(kind) * 100.0, UV2.y);
	vec3 w = texture(wear, UV).rgb;
	vec3 flakes = texture(rust_tex, m * 0.55).rgb;
	// How orange and pitted this spot of the rust photograph is.
	float pit = clamp((flakes.r - flakes.b) * 1.5, 0.0, 1.0);
	vec3 fine = texture(rust_tex, m * 2.3 + vec2(0.3, 0.6)).rgb;
	vec3 rust = mix(vec3(0.045, 0.022, 0.013), vec3(0.27, 0.105, 0.03), clamp(pit * 0.9 + (fine.r - fine.b) - 0.15, 0.0, 1.0));

	vec3 col = COLOR.rgb;
	float rough = 0.6;
	float metal = 0.1;
	float spec = 0.35;
	if (kind == 0) {
		vec3 grain = texture(paint_tex, m * 0.42).rgb;
		col *= tint * clamp(mix(1.0, dot(grain, vec3(0.3, 0.6, 0.1)) * 3.1, 0.6), 0.6, 1.45);
		// Paint bleeds brown round the rust before it breaks.
		col = mix(col, col * vec3(1.05, 0.72, 0.5), smoothstep(0.05, 0.5, w.r));
		// Chalk and faded patches, then stencilled white.
		col = mix(col, col * 1.3 + vec3(0.025), clamp(w.b / 0.3, 0.0, 1.0) * 0.6);
		col = mix(col, vec3(0.45, 0.44, 0.4), smoothstep(0.38, 0.6, w.b) * 0.55);
		col = mix(col, vec3(0.55, 0.53, 0.47), smoothstep(0.75, 0.92, w.b) * (0.75 + 0.25 * fine.g));
		float broken = smoothstep(0.42, 0.62, w.r + (pit - 0.45) * 0.5);
		col = mix(col, rust, broken);
		rough = mix(0.58, 0.9, broken);
	} else if (kind == 1) {
		col *= clamp(0.55 + fine.g * 0.9, 0.6, 1.4);
		float broken = smoothstep(0.45, 0.85, pit * 0.75 + w.r * 0.5);
		col = mix(col, rust * 0.8, broken);
		rough = mix(0.62, 0.9, broken);
		metal = mix(0.35, 0.05, broken);
	} else if (kind == 2) {
		vec3 grain = texture(wood_tex, m * vec2(0.45, 0.9)).rgb;
		col *= clamp(dot(grain, vec3(0.3, 0.6, 0.1)) * 2.3, 0.45, 1.5);
		rough = 0.85;
		metal = 0.0;
		spec = 0.15;
	} else {
		col *= 0.7 + fine.g * 0.5;
		rough = 0.12 + w.g * 0.4;
		metal = 0.0;
		spec = 0.6;
	}
	// Grey-brown road dirt, thickest low down.
	float dirt = clamp(w.g * (0.45 + flakes.g * 0.55), 0.0, 0.75);
	col = mix(col, vec3(0.085, 0.066, 0.046), dirt);
	rough = mix(rough, 0.92, dirt);

	vec4 baked = texture(light_volume, (spot + facing * 0.3 - light_from) / light_span);
	float open = smoothstep(0.2, 0.7, baked.a);
	float indoors = 1.0 - smoothstep(0.08, 0.65, baked.a);
	ALBEDO = col;
	EMISSION = ALBEDO * (baked.rgb * 2.0 * 3.9 + mix(fill_open, fill_in, indoors) * 0.85);
	ROUGHNESS = max(rough, 0.6 * (1.0 - open));
	METALLIC = metal * mix(0.25, 1.0, open);
	SPECULAR = spec;
	ALBEDO *= cloud_light(spot);
	AO = mix(0.45, 1.0, smoothstep(0.0, 0.7, baked.a));
	AO_LIGHT_AFFECT = 0.4;
}
