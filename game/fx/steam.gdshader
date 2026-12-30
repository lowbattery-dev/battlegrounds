// Steam from a pipe, a grating or a hissing valve: two crossfading cards of simulated rising
// smoke along the way it blows, and puffs that leave the mouth and swell. Soft where it meets
// anything solid. Set up by steam.gd.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, skip_vertex_transform,
		fog_disabled, shadows_disabled;

uniform sampler2D column : filter_linear_mipmap, repeat_disable;
uniform sampler2D puffs : filter_linear_mipmap, repeat_disable;
uniform sampler2D solid : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec3 way = vec3(0.0, 1.0, 0.0);
uniform vec3 wind = vec3(0.2, 0.0, 0.1);
uniform float reach = 1.5;
uniform float wide = 0.5;
uniform float thick = 1.0;
// Times a second a puff makes the trip, and pictures a second of the column.
uniform float rate = 0.5;
uniform float fps = 14.0;
uniform float jet = 0.0;
uniform vec3 light = vec3(0.7);

#include "res://fx/outline.gdshaderinc"

varying float fade;
varying vec2 uv_a;
varying vec2 uv_b;
varying float blend;
varying float card;

vec2 cell(float index, vec2 uv, vec2 count) {
	return (vec2(mod(index, count.x), floor(index / count.x)) + uv) / count;
}

// custom: x = 0 a card of the column, 1 a puff; y = phase; z = chance.
void vertex() {
	vec3 base = MODEL_MATRIX[3].xyz;
	float phase = INSTANCE_CUSTOM.y;
	float chance = INSTANCE_CUSTOM.z;
	vec3 eye = INV_VIEW_MATRIX[3].xyz;
	vec3 at;
	if (INSTANCE_CUSTOM.x < 0.5) {
		card = 1.0;
		float run = TIME * fps + phase * 64.0;
		float frame = mod(floor(run), 64.0);
		blend = fract(run);
		vec2 on = outline_corner(int(VERTEX.x), 256 + int(frame), 256 + int(mod(frame + 1.0, 64.0)), false, 0.75);
		float high = 0.5 - on.y;
		vec3 side = cross(way, eye - base);
		side = dot(side, side) > 0.0001 ? normalize(side) : vec3(1.0, 0.0, 0.0);
		at = base + way * high * reach * 1.15 + side * on.x * wide * (1.0 + high * 0.6) + wind * high * high * reach;
		// Each card is gone at the moment its pictures start again, the other one covers for it.
		float turn = sin(PI * fract(run / 64.0));
		fade = turn * turn * (1.0 - jet * 0.6);
		uv_a = cell(64.0 + frame, on + 0.5, vec2(16.0, 8.0));
		uv_b = cell(64.0 + mod(frame + 1.0, 64.0), on + 0.5, vec2(16.0, 8.0));
		at = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	} else {
		card = 0.0;
		float p = fract(TIME * rate + phase);
		float go = 1.0 - (1.0 - p) * (1.0 - p);
		vec3 spot = base + way * reach * mix(p, go, jet) + wind * p * p * reach * 1.5
				+ vec3(sin(chance * 40.0 + p * 3.0), sin(chance * 23.0) * 0.4, cos(chance * 31.0 + p * 2.0)) * wide * 0.3 * p;
		float size = mix(0.12, 1.3, p) * wide;
		float turn = chance * TAU + p * (chance - 0.5) * 2.0;
		int own = 46 + int(floor(chance * 8.0));
		vec2 on = outline_corner(int(VERTEX.x), 128 + own, 128 + own, false, 0.75);
		at = (VIEW_MATRIX * vec4(spot, 1.0)).xyz
				+ vec3(mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * vec2(on.x, -on.y) * size, 0.0);
		fade = smoothstep(0.0, 0.1, p) * pow(1.0 - p, 1.4) * (0.45 + jet * 0.55);
		uv_a = cell(float(own), on + 0.5, vec2(8.0, 8.0));
		uv_b = uv_a;
		blend = 0.0;
	}
	fade *= smoothstep(0.2, 1.2, -at.z);
	VERTEX = at;
}

void fragment() {
	vec4 tex = card > 0.5 ? mix(texture(column, uv_a), texture(column, uv_b), blend) : texture(puffs, uv_a);
	float cover = clamp(tex.a * fade * thick * (card > 0.5 ? 1.5 : 0.8), 0.0, 0.85);
	if (cover < 0.006) {
		discard;
	}
	vec4 behind = INV_PROJECTION_MATRIX * vec4(vec3(SCREEN_UV, textureLod(solid, SCREEN_UV, 0.0).r) * 2.0 - 1.0, 1.0);
	cover *= clamp((VERTEX.z - behind.z / behind.w) / 0.3, 0.0, 1.0);
	ALBEDO = light * (0.75 + 0.35 * tex.r) * cover;
	ALPHA = cover;
}
