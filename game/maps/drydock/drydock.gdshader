// Drydock: every solid of the yard, as world.gdshader draws it, plus baked light and wet ground.
// Every solid of a map. The layer comes with each vertex, the UVs are metres (1 = 2 m),
// the colour is the vertex colour and the photograph only says how it varies. On top of
// that: large patches so tiling never shows, grime running down from top edges, dirt at
// the foot of walls, dust on upward faces, chipped edges, rust and worn paint.
shader_type spatial;
render_mode diffuse_lambert;

uniform sampler2DArray albedo_maps : filter_linear_mipmap, repeat_enable;
uniform sampler2DArray normal_maps : filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_map : filter_linear_mipmap, repeat_enable;
uniform float metal_of[26];
uniform sampler3D light_volume : filter_linear, repeat_disable;
uniform vec3 light_from;
uniform vec3 light_span;


// Layer, height of the top of the thing, height of its foot, what the face is (0 flat,
// 1 bevelled edge, 2 paint on a surface).
varying flat vec4 info;
varying vec3 spot;
varying vec3 facing;

void vertex() {
	info = CUSTOM0;
	spot = VERTEX;
	facing = NORMAL;
}

void fragment() {
	float layer = info.x;
	int kind = int(info.x + 0.5);
	vec4 near = texture(albedo_maps, vec3(UV, layer));
	vec4 broad = texture(albedo_maps, vec3(UV * 0.21 + vec2(0.37, 0.13), layer));
	vec4 bump = texture(normal_maps, vec3(UV, layer));
	vec4 patches = texture(noise_map, spot.xz * 0.041 + spot.y * vec2(0.029, 0.047));
	vec4 streak = texture(noise_map, vec2(UV.x * 0.9, UV.y * 0.07 + UV.x * 0.003));

	vec3 detail = near.rgb * 2.0 * mix(vec3(1.0), broad.rgb * 2.0, 0.4);
	float tone = dot(detail, vec3(0.3, 0.59, 0.11));
	vec3 col = COLOR.rgb * detail;
	col *= 0.86 + patches.r * 0.3;
	col *= mix(vec3(1.025, 1.0, 0.965), vec3(0.965, 1.0, 1.03), patches.g);

	float upright = 1.0 - abs(facing.y);
	float below = max(info.y - spot.y, 0.0);
	float run = smoothstep(0.52, 0.8, streak.g) * (1.0 - smoothstep(0.05, 1.7, below)) * upright;
	// A thin dark line right under every top edge.
	run = max(run, (1.0 - smoothstep(0.0, 0.09, below)) * upright * 0.45 * patches.b);
	col = mix(col, col * vec3(0.66, 0.6, 0.52), run * 0.55);

	float height = max(spot.y - info.z, 0.0);
	float foot = (1.0 - smoothstep(0.02, 0.55, height + (streak.a - 0.5) * 0.5)) * upright;
	col = mix(col, vec3(0.45, 0.4, 0.31) * tone, foot * 0.45);

	float up = smoothstep(0.75, 0.98, facing.y);
	col = mix(col, vec3(0.6, 0.53, 0.4) * tone, up * smoothstep(0.4, 0.72, patches.b) * 0.45);

	float metal = metal_of[kind];
	float rough = near.a;
	if (metal > 0.1) {
		float rust = smoothstep(0.67, 0.77, patches.a * 0.55 + streak.b * 0.45 + foot * 0.22 + run * 0.08);
		col = mix(col, vec3(0.4, 0.21, 0.11) * (0.4 + tone * 0.6), rust * 0.85);
		metal *= 1.0 - rust;
		rough = mix(rough * 0.85, 0.9, rust);
	}
	if (info.w > 1.5) {
		// Paint on the floor or a wall, worn through where feet and weather reach.
		float worn = smoothstep(0.5, 0.68, streak.a * 0.5 + bump.a * 0.5 + patches.b * 0.25 - 0.1);
		col = mix(col, vec3(0.44, 0.42, 0.38) * tone, worn * 0.7);
	} else if (info.w > 0.5) {
		float chip = smoothstep(0.5, 0.62, streak.a * 0.6 + patches.a * 0.4);
		vec3 bare = metal_of[kind] > 0.1 ? vec3(0.5, 0.47, 0.43) : col * 1.45;
		col = mix(col, bare, chip * 0.8);
		rough = mix(rough, 0.45, chip * metal_of[kind]);
	}

	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = clamp(rough, 0.25, 1.0);
	METALLIC = metal;
	SPECULAR = 0.3;
	// Baked light: the share of sky seen here, and the lamps. Sampled a little way off the face.
	vec4 baked = texture(light_volume, (spot + facing * 0.32 - light_from) / light_span);
	// Rain has left the flat ground wet, and puddles mirror the sky.
	float pool = up * (1.0 - smoothstep(0.06, 0.16, abs(spot.y - floor(spot.y * 0.625 + 0.5) * 1.6))) * step(info.w, 0.5);
	float water = pool * smoothstep(0.62, 0.68, texture(noise_map, spot.xz * 0.033 + vec2(0.3)).b) * smoothstep(0.35, 0.7, baked.a);
	float damp = pool * smoothstep(0.38, 0.62, patches.r) * baked.a;
	ALBEDO *= 1.0 - damp * 0.16 - water * 0.3;
	ROUGHNESS = mix(mix(ROUGHNESS, 0.45, damp), 0.1, water);
	SPECULAR = mix(0.3, 0.6, water);
	METALLIC = mix(METALLIC, 0.0, water);
	// The open sky lights the shade; under a roof it is dim, never black.
	EMISSION = ALBEDO * baked.rgb * 2.0 * 3.2;
	AO = bump.b * mix(0.3, 1.0, smoothstep(0.0, 0.75, baked.a));
	AO_LIGHT_AFFECT = 0.5;
	NORMAL_MAP = vec3(bump.a, bump.g, 1.0);
	NORMAL_MAP_DEPTH = mix(0.8, 0.05, water);
}
