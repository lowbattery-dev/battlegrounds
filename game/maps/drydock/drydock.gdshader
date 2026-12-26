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
#include "res://sky/cloud_shade.gdshaderinc"

// Where oil has soaked in: x, z and how far across.
const vec3 stains[9] = vec3[](vec3(-20.2, -15.9, 1.3), vec3(-2.4, -11.4, 1.1), vec3(4.4, -18.9, 0.9), vec3(-25.2, 15.4, 1.8),
		vec3(22.0, -18.6, 1.4), vec3(9.2, 9.0, 0.8), vec3(17.2, 13.6, 0.9), vec3(-11.0, 18.8, 1.0), vec3(-2.6, 8.6, 0.7));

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

	// Baked light: the share of sky seen here, and the lamps. Sampled a little way off the face.
	vec4 baked = texture(light_volume, (spot + facing * 0.32 - light_from) / light_span);
	// Rain only streaks what it can reach.
	float open = smoothstep(0.2, 0.7, baked.a);
	float upright = 1.0 - abs(facing.y);
	float below = max(info.y - spot.y, 0.0);
	float run = smoothstep(0.52, 0.8, streak.g) * (1.0 - smoothstep(0.05, 1.7, below)) * upright;
	// A thin dark line right under every top edge.
	run = max(run, (1.0 - smoothstep(0.0, 0.09, below)) * upright * 0.45 * patches.b);
	col = mix(col, col * vec3(0.66, 0.6, 0.52), run * 0.55 * mix(0.25, 1.0, open));

	float height = max(spot.y - info.z, 0.0);
	float foot = (1.0 - smoothstep(0.02, 0.55, height + (streak.a - 0.5) * 0.5)) * upright;
	col = mix(col, vec3(0.45, 0.4, 0.31) * tone, foot * 0.45);

	float up = smoothstep(0.75, 0.98, facing.y);
	col = mix(col, vec3(0.6, 0.53, 0.4) * tone, up * smoothstep(0.4, 0.72, patches.b) * 0.45);

	float metal = metal_of[kind];
	float rough = near.a;
	if (metal > 0.1) {
		float rust = smoothstep(0.71, 0.82, patches.a * 0.55 + streak.b * 0.45 + foot * 0.22 + run * 0.08);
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

	// Concrete is poured in slabs: joints every four metres, and oil where things stood.
	float up_flat = smoothstep(0.9, 0.99, facing.y) * step(info.w, 0.5);
	float paved = up_flat * step(abs(info.x - 0.5), 1.6) * (1.0 - step(0.2, abs(spot.y - floor(spot.y * 0.625 + 0.5) * 1.6)));
	if (paved > 0.0) {
		vec2 cell = abs(fract(spot.xz / 4.0 + 0.5) - 0.5) * 4.0;
		float joint = 1.0 - smoothstep(0.008, 0.022, min(cell.x, cell.y));
		// Oil where the winch, the crane bogies, the truck and the benches have stood.
		float ragged = (texture(noise_map, spot.xz * 0.31).g - 0.5) * 0.9;
		float oil = 0.0;
		for (int i = 0; i < 9; i++) {
			oil = max(oil, 1.0 - smoothstep(0.45, 1.0, length(spot.xz - stains[i].xy) / stains[i].z + ragged));
		}
		// Each slab came out of the mixer its own shade.
		vec2 slab = floor(spot.xz / 4.0 + 0.5);
		col *= 0.95 + 0.1 * fract(sin(dot(slab, vec2(12.9898, 78.233))) * 43758.5453);
		col = mix(col, col * vec3(0.5, 0.47, 0.45), oil * 0.6);
		col *= 1.0 - 0.26 * joint;
		rough = mix(rough, 0.45, oil * 0.7);
	}

	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = clamp(rough, 0.25, 1.0);
	METALLIC = metal;
	SPECULAR = 0.3;
	// Rain has left the flat ground damp in broad soft patches; standing water is drawn by
	// drydock_water.gd.
	float damp = up_flat * open * smoothstep(0.34, 0.72, texture(noise_map, spot.xz * 0.027 + vec2(0.3)).b);
	ALBEDO *= 1.0 - damp * 0.2;
	ROUGHNESS = mix(ROUGHNESS, 0.42, damp);
	// The open sky lights the shade; under a roof a warm bounce keeps men and walls readable.
	float indoors = 1.0 - smoothstep(0.08, 0.65, baked.a);
	// Out of doors the shade takes the cold blue of the sky behind the dawn.
	vec3 fill = mix(vec3(0.55, 0.72, 1.12), vec3(0.46, 0.45, 0.45), indoors);
	EMISSION = ALBEDO * (baked.rgb * 2.0 * 3.9 + fill);
	// Steel under a roof has no sky to mirror.
	METALLIC *= mix(0.25, 1.0, open);
	ROUGHNESS = max(ROUGHNESS, 0.6 * (1.0 - open));
	ALBEDO *= cloud_light(spot);
	AO = bump.b * mix(0.5, 1.0, smoothstep(0.0, 0.75, baked.a));
	AO_LIGHT_AFFECT = 0.5;
	NORMAL_MAP = vec3(bump.a, bump.g, 1.0);
	NORMAL_MAP_DEPTH = 0.8;
}
