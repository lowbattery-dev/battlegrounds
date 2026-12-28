// The one surface of everything built of solids on the three maps: photograph, bumps, wear, baked
// light and wet ground. What would need a loop over places (how near oil, trodden ways and doors
// are, and damp) is worked out once, when the map is baked, and comes with each corner
// (maps/common/surface_shade.gd). Each pixel reads the colour picture, two spots of one noise
// picture and the baked light, and within 16 m the bumps.
//
// CUSTOM0: layer, height of the top of the thing, height of its foot, what the face is (0 flat,
//          1 bevelled edge, 2 paint on a surface).
// CUSTOM1: distances to oil, ways and doors, and the damp noise.

uniform sampler2DArray albedo_maps : filter_linear_mipmap, repeat_enable;
uniform sampler2DArray normal_maps : filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_map : filter_linear_mipmap, repeat_enable;
uniform float metal_of[38];
// Drydock's own surfaces (drydock_surf.gd): layers from 26 on.
uniform sampler2DArray yard_albedo : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray yard_normal : filter_linear_mipmap, repeat_enable;
uniform float yard_scale[12];
const int GLASS = 36;

// Baked light: the share of sky seen at a spot, and the lamps (DrydockLight, MapLight).
uniform sampler3D light_volume : filter_linear, repeat_disable;
uniform vec3 light_from;
uniform vec3 light_span;
#ifndef FILL_OPEN
#define FILL_OPEN vec3(0.55, 0.72, 1.12)
#define FILL_IN vec3(0.46, 0.45, 0.45)
#define LAMP_POWER 3.9
#endif
// The light of the shade out of doors and under a roof, and how strong the baked lamps are.
uniform vec3 fill_open = FILL_OPEN;
uniform vec3 fill_in = FILL_IN;
uniform float lamp_power = LAMP_POWER;
uniform float frost = 0.0;
// How damp the flat ground has been left, in broad patches.
uniform float wet = 1.0;
// Where feet find concrete slabs with joints (x, z, to x, to z); nowhere when empty.
uniform vec4 slabs = vec4(0.0);
// Floors lie at whole multiples of this height; 0: any height.
uniform float slab_levels = 0.0;
// A tube on its way out: where, and how strong (0: none).
uniform vec4 tube = vec4(0.0);

#include "res://sky/cloud_shade.gdshaderinc"
#ifdef WINTER
#include "res://maps/relay/relay_snow.gdshaderinc"
// The kit's number for plain snow (relay_light.gd).
const int SNOW = 38;
#endif

varying flat vec4 info;
varying vec3 spot;
varying vec3 facing;
// Metres to the nearest oil (in shares of its width), way and door, and the damp noise.
varying vec4 ground;
varying vec3 cloud;

// Mostly on, with fits of stutter. The tube's own glass uses the same figure.
float flicker() {
	float tick = floor(TIME * 17.0);
	float chance = fract(sin(tick * 91.7) * 43758.5);
	float fit = step(0.78, fract(sin(floor(TIME * 0.7) * 12.9) * 4375.8));
	return 1.0 - fit * step(0.45, chance) * 0.85;
}

void vertex() {
	info = CUSTOM0;
	spot = VERTEX;
	facing = NORMAL;
	ground = CUSTOM1 * vec4(2.55, 2.55, 2.55, 1.0);
	cloud = cloud_light(VERTEX);
}

void fragment() {
	int kind = int(info.x + 0.5);
	float layer = info.x;
#ifdef WINTER
	bool plain_snow = kind == SNOW;
	if (plain_snow) {
		kind = 24;
		layer = 24.0;
	}
#endif
	bool ours = kind >= 26;
	float away = length(VERTEX);
	// Bumps fade out by 16 m: further off they are smaller than a dot.
	float bumpy = 1.0 - smoothstep(12.0, 16.0, away);
	vec4 near;
	// Bumps in g and a, shade in the holes in b.
	vec4 bump = vec4(0.5, 0.5, 1.0, 0.5);
	if (ours) {
		// Sheets of paper are cut from one picture by their own corners, so they keep them.
		vec3 at = vec3(UV * yard_scale[kind - 26], float(kind - 26));
		near = texture(yard_albedo, at);
		if (bumpy > 0.0) {
			bump = texture(yard_normal, at);
		}
	} else {
		near = texture(albedo_maps, vec3(UV, layer));
		if (bumpy > 0.0) {
			bump = texture(normal_maps, vec3(UV, layer));
		}
	}
	// Large patches, so that tiling never shows, and streaks that run down.
	vec4 patches = texture(noise_map, spot.xz * 0.041 + spot.y * vec2(0.029, 0.047));
	vec4 streak = texture(noise_map, vec2(UV.x * 0.9, UV.y * 0.07 + UV.x * 0.003));

	vec3 detail = near.rgb * 2.0;
	float tone = dot(detail, vec3(0.3, 0.59, 0.11));
	vec3 col = COLOR.rgb * detail * (0.86 + patches.r * 0.3) * mix(vec3(1.025, 1.0, 0.965), vec3(0.965, 1.0, 1.03), patches.g);

	// Sampled a little way off the face.
	vec4 baked = textureLod(light_volume, (spot + facing * 0.32 - light_from) / light_span, 0.0);
	// Rain only streaks what it can reach.
	float open = smoothstep(0.2, 0.7, baked.a);
	float upright = 1.0 - abs(facing.y);
	float below = max(info.y - spot.y, 0.0);
	// A thin dark line runs right under every top edge.
	float run = smoothstep(0.52, 0.8, streak.g) * (1.0 - smoothstep(0.05, 1.7, below));
	run = max(run, (1.0 - smoothstep(0.0, 0.09, below)) * 0.45 * patches.b) * upright;
	col = mix(col, col * vec3(0.66, 0.6, 0.52), run * 0.55 * mix(0.25, 1.0, open));

	float height = max(spot.y - info.z, 0.0);
	float foot = (1.0 - smoothstep(0.02, 0.55, height + (streak.a - 0.5) * 0.5)) * upright;
	col = mix(col, vec3(0.45, 0.4, 0.31) * tone, foot * 0.45);

	float up = smoothstep(0.75, 0.98, facing.y);
	col = mix(col, vec3(0.6, 0.53, 0.4) * tone, up * smoothstep(0.4, 0.72, patches.b) * 0.45);

	float metal = metal_of[kind];
	// Roughness wanders: smears, wiped places and damp.
	float rough = near.a * (0.8 + patches.g * 0.45);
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
	float up_flat = facing.y > 0.94 && info.w < 0.5 ? 1.0 : 0.0;
	if (up_flat > 0.5 && info.x < 2.1 && spot.x > slabs.x && spot.x < slabs.z && spot.z > slabs.y && spot.z < slabs.w
			&& (slab_levels <= 0.0 || abs(spot.y - floor(spot.y / slab_levels + 0.5) * slab_levels) < 0.2)) {
		vec2 cell = abs(fract(spot.xz * 0.25 + 0.5) - 0.5) * 4.0;
		float joint = 1.0 - smoothstep(0.008, 0.022, min(cell.x, cell.y));
		float oil = 1.0 - smoothstep(0.45, 1.0, ground.x + (streak.r - 0.5) * 0.25);
		// Each slab came out of the mixer its own shade.
		vec2 slab = floor(spot.xz * 0.25 + 0.5);
		col *= 0.95 + 0.1 * fract(sin(dot(slab, vec2(12.9898, 78.233))) * 43758.5453);
		col = mix(col, col * vec3(0.5, 0.47, 0.45), oil * 0.6);
		col *= 1.0 - 0.26 * joint;
		rough = mix(rough, 0.45, oil * 0.7);
	}

	// Doors and their posts are rubbed bright and smooth at the height of a hand.
	if (upright > 0.5 && ground.z < 1.6) {
		float rubbed = (1.0 - smoothstep(0.85, 1.6, ground.z)) * smoothstep(0.35, 0.7, streak.r);
		rough = mix(rough, 0.3, rubbed);
		col *= 1.0 - rubbed * 0.12;
	}
	// Hoar frost lies on level things that the sun has not reached yet.
	if (frost > 0.0) {
		float hoar = frost * up * smoothstep(0.35, 0.75, patches.g * 0.6 + patches.a * 0.5) * open;
		col = mix(col, vec3(0.72, 0.76, 0.82) * (0.7 + 0.4 * tone), hoar);
		rough = mix(rough, 0.55, hoar);
	}
	// The ways people walk are trodden pale and polished; the low sun slides over them.
	if (up_flat > 0.5) {
		float trodden = 1.0 - smoothstep(0.35, 1.3, ground.y);
		col *= 1.0 + trodden * 0.09;
		rough = mix(rough, 0.48, trodden * smoothstep(0.3, 0.75, streak.b));
	}

#ifdef WINTER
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
#endif
	// Into linear light: very nearly pow(col, 2.2), without the pow.
	col = max(col, vec3(0.0));
	vec3 lit = col * col * (col * 0.2 + 0.8);
	// Rain has left the flat ground damp in broad soft patches; standing water is drawn by
	// drydock_water.gd.
	float damp = wet * up_flat * open * smoothstep(0.34, 0.72, ground.w);
	lit *= 1.0 - damp * 0.2;
	ROUGHNESS = max(mix(clamp(rough, 0.25, 1.0), 0.42, damp), 0.6 * (1.0 - open));
	// Steel under a roof has no sky to mirror.
	METALLIC = metal * mix(0.25, 1.0, open);
	SPECULAR = 0.3;
	// Out of doors the shade takes the cold blue of the sky; under a roof a warm bounce keeps men
	// and walls readable.
	vec3 fill = mix(fill_open, fill_in, 1.0 - smoothstep(0.08, 0.65, baked.a));
	EMISSION = lit * (baked.rgb * 2.0 * lamp_power + fill);
	// One tube in the paint shed is on its way out (drydock_fittings.gd).
	if (tube.w > 0.0 && spot.x > -19.8 && spot.x < -14.1 && spot.z > 10.2 && spot.z < 14.5 && spot.y < 3.3) {
		float fall = max(1.0 - length(spot - tube.xyz) / 4.0, 0.0);
		EMISSION += lit * vec3(0.75, 0.86, 1.0) * fall * fall * tube.w * flicker();
	}
	ALBEDO = lit * cloud;
	AO = bump.b * mix(0.5, 1.0, smoothstep(0.0, 0.75, baked.a));
	AO_LIGHT_AFFECT = 0.5;
	NORMAL_MAP = vec3(bump.a, bump.g, 1.0);
	NORMAL_MAP_DEPTH = (ours ? 1.5 : 1.15) * bumpy;
#ifdef WINTER
	if (white > 0.0 && away < 12.0) {
		EMISSION += vec3(0.9, 0.95, 1.1) * snow_glint(spot, normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz)) * white * skyward * (1.0 - smoothstep(4.0, 12.0, away)) * 0.6;
	}
#endif
}
