// Made by art/relay/make_shader.mjs from maps/common/lit.gdshader; change it there.
// Relay's walls with winter on them: snow lies on whatever faces the open sky, is splashed up the
// foot of walls, and frost greys the rest.
shader_type spatial;
render_mode diffuse_lambert;

uniform sampler2DArray albedo_maps : filter_linear_mipmap, repeat_enable;
uniform sampler2DArray normal_maps : filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_map : filter_linear_mipmap, repeat_enable;
uniform float metal_of[38];
// Drydock's own surfaces (drydock_surf.gd): layers from 26 on.
uniform sampler2DArray yard_albedo : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray yard_normal : filter_linear_mipmap, repeat_enable;
uniform float yard_scale[12];
const int GLASS = 36;
const int PAPER = 37;
// Doors and door posts that hands have rubbed (x, z and the height of the floor there).
uniform vec3 doors[24];
uniform int door_count = 0;
// The ways people walk, worn smooth: from and to.
uniform vec4 paths[12];
uniform int path_count = 0;
// Where oil has soaked in: x, z and how far across.
uniform vec3 stains[24];
uniform int stain_count = 0;
// Where feet find concrete slabs with joints (x, z, to x, to z); nowhere when empty.
uniform vec4 slabs = vec4(0.0);
#include "res://sky/cloud_shade.gdshaderinc"
#include "res://maps/relay/relay_snow.gdshaderinc"
// The kit's number for plain snow (relay_light.gd).
const int SNOW = 38;


uniform sampler3D light_volume : filter_linear, repeat_disable;
uniform vec3 light_from;
uniform vec3 light_span;
// The light of the shade out of doors and under a roof, and how strong the baked lamps are.
uniform vec3 fill_open = vec3(0.3, 0.38, 0.6);
uniform vec3 fill_in = vec3(0.62, 0.52, 0.45);
uniform float lamp_power = 2.6;
uniform float frost = 0.0;
// How damp the flat ground has been left, in broad patches.
uniform float wet = 1.0;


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
	bool plain_snow = kind == SNOW;
	if (plain_snow) {
		kind = 24;
		layer = 24.0;
	}
	bool ours = kind >= 26;
	vec4 near, broad, bump;
	if (ours) {
		// Sheets of paper are cut from one picture by their own corners, so they keep them.
		vec3 at = vec3(UV * yard_scale[kind - 26], float(kind - 26));
		near = texture(yard_albedo, at);
		bump = texture(yard_normal, at);
		// A second, larger laying would ghost the courses and ridges: none.
		broad = vec4(0.5);
	} else {
		near = texture(albedo_maps, vec3(UV, layer));
		broad = texture(albedo_maps, vec3(UV * 0.21 + vec2(0.37, 0.13), layer));
		bump = texture(normal_maps, vec3(UV, layer));
	}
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
	// Roughness wanders: smears, wiped places and damp.
	rough *= 0.8 + patches.g * 0.45;
	if (metal > 0.1 && kind != GLASS) {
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
	float paved = up_flat * step(abs(info.x - 0.5), 1.6) * step(slabs.x, spot.x) * step(spot.x, slabs.z) * step(slabs.y, spot.z) * step(spot.z, slabs.w);
	if (paved > 0.0) {
		vec2 cell = abs(fract(spot.xz / 4.0 + 0.5) - 0.5) * 4.0;
		float joint = 1.0 - smoothstep(0.008, 0.022, min(cell.x, cell.y));
		// Oil where the winch, the crane bogies, the truck and the benches have stood.
		float ragged = (texture(noise_map, spot.xz * 0.31).g - 0.5) * 0.9;
		float oil = 0.0;
		for (int i = 0; i < stain_count; i++) {
			oil = max(oil, 1.0 - smoothstep(0.45, 1.0, length(spot.xz - stains[i].xy) / stains[i].z + ragged));
		}
		// Each slab came out of the mixer its own shade.
		vec2 slab = floor(spot.xz / 4.0 + 0.5);
		col *= 0.95 + 0.1 * fract(sin(dot(slab, vec2(12.9898, 78.233))) * 43758.5453);
		col = mix(col, col * vec3(0.5, 0.47, 0.45), oil * 0.6);
		col *= 1.0 - 0.26 * joint;
		rough = mix(rough, 0.45, oil * 0.7);
	}

	// Doors and their posts are rubbed bright and smooth at the height of a hand.
	if (upright > 0.5 && door_count > 0) {
		float near_door = 100.0;
		for (int i = 0; i < door_count; i++) {
			near_door = min(near_door, length(spot.xz - doors[i].xy) + abs(spot.y - doors[i].z - 1.15) * 1.6);
		}
		float rubbed = (1.0 - smoothstep(0.85, 1.6, near_door)) * smoothstep(0.35, 0.7, streak.r);
		rough = mix(rough, 0.3, rubbed);
		col *= 1.0 - rubbed * 0.12;
	}
	// Hoar frost lies on level things that the sun has not reached yet.
	if (frost > 0.0) {
		float hoar = frost * up * smoothstep(0.35, 0.75, patches.g * 0.6 + patches.a * 0.5) * smoothstep(0.2, 0.7, baked.a);
		col = mix(col, vec3(0.72, 0.76, 0.82) * (0.7 + 0.4 * tone), hoar);
		rough = mix(rough, 0.55, hoar);
	}
	// The ways people walk are trodden pale and polished; the low sun slides over them.
	if (up_flat > 0.5) {
		float way = 100.0;
		for (int i = 0; i < path_count; i++) {
			vec2 a = paths[i].xy;
			vec2 run_of = paths[i].zw - a;
			float t = clamp(dot(spot.xz - a, run_of) / dot(run_of, run_of), 0.0, 1.0);
			way = min(way, length(spot.xz - a - run_of * t));
		}
		float trodden = 1.0 - smoothstep(0.35, 1.3, way + (patches.a - 0.5) * 1.4);
		col *= 1.0 + trodden * 0.09;
		rough = mix(rough, 0.48, trodden * smoothstep(0.3, 0.75, streak.b));
	}

	// Winter. Level things under the open sky are capped; the foot of walls catches the splash.
	float skyward = smoothstep(0.3, 0.65, baked.a);
	float lying = smoothstep(0.5, 0.78, facing.y + (patches.a - 0.5) * 0.55) * skyward;
	float splashed = foot * upright * skyward * smoothstep(0.35, 0.6, patches.g);
	float rime = upright * skyward * smoothstep(0.55, 0.85, streak.b * 0.6 + patches.b * 0.5) * 0.22;
	float white = plain_snow ? 1.0 : clamp(max(lying, max(splashed * 0.75, rime)), 0.0, 1.0);
	if (white > 0.0) {
		vec4 snow = snow_at(spot.xz + spot.y * vec2(0.7, 0.45));
		col = mix(col, SNOW_WHITE * snow.x, white);
		rough = mix(rough, 0.85, white);
		metal *= 1.0 - white;
		bump.ag = mix(bump.ag, snow.yz, white);
		bump.b = mix(bump.b, 1.0, white);
	}
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = clamp(rough, 0.25, 1.0);
	METALLIC = metal;
	SPECULAR = 0.3;
	// Rain has left the flat ground damp in broad soft patches; standing water is drawn by
	// drydock_water.gd.
	float damp = 0.0 * wet * up_flat * open * smoothstep(0.34, 0.72, texture(noise_map, spot.xz * 0.027 + vec2(0.3)).b);
	ALBEDO *= 1.0 - damp * 0.2;
	ROUGHNESS = mix(ROUGHNESS, 0.42, damp);
	// The open sky lights the shade; under a roof a warm bounce keeps men and walls readable.
	float indoors = 1.0 - smoothstep(0.08, 0.65, baked.a);
	// Out of doors the shade takes the cold blue of the sky.
	vec3 fill = mix(fill_open, fill_in, indoors);
	EMISSION = ALBEDO * (baked.rgb * 2.0 * lamp_power + fill);
	// Steel under a roof has no sky to mirror.
	METALLIC *= mix(0.25, 1.0, open);
	ROUGHNESS = max(ROUGHNESS, 0.6 * (1.0 - open));
	ALBEDO *= cloud_light(spot);
	AO = bump.b * mix(0.5, 1.0, smoothstep(0.0, 0.75, baked.a));
	AO_LIGHT_AFFECT = 0.5;
	NORMAL_MAP = vec3(bump.a, bump.g, 1.0);
	NORMAL_MAP_DEPTH = ours ? 1.5 : 1.15;
	EMISSION += vec3(0.9, 0.95, 1.1) * snow_glint(spot, normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz)) * white * skyward * (1.0 - smoothstep(4.0, 12.0, length(VERTEX))) * 0.6;
}
