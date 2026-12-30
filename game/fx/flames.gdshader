// A fire that stays: tongues of simulated flame, black smoke right above them and glowing bits
// that rise, all in one draw call. Set up by flames.gd.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, skip_vertex_transform,
		fog_disabled, shadows_disabled;

#include "res://fx/hot_gas.gdshaderinc"
#include "res://fx/outline.gdshaderinc"

uniform sampler2D loops : filter_linear_mipmap, repeat_disable;
uniform float size = 1.0;
// Seconds since it was lit, for a fire that catches piece by piece.
uniform float age = 1000.0;
uniform vec3 wind = vec3(0.2, 0.0, 0.1);
uniform vec3 smoke_light = vec3(0.5);

varying vec2 uv_a;
varying vec2 uv_b;
varying float blend;
varying float card;
varying float fade;
// How high up its card a point is: the smoke thickens from nothing at its foot to all of it at its top.
varying float rise;

vec2 cell(float index, vec2 uv) {
	return (vec2(mod(index, 16.0), floor(index / 16.0)) + uv) / vec2(16.0, 8.0);
}

// custom: x = 0 a tongue of flame, 1 smoke, 2 a glowing bit; y = phase; z = chance; w = when it
// catches. Each stands where its instance does, as large as its instance is scaled.
void vertex() {
	vec3 base = MODEL_MATRIX[3].xyz;
	// Not yet alight it has no size at all.
	float own = size * length(MODEL_MATRIX[0].xyz) * smoothstep(INSTANCE_CUSTOM.w, INSTANCE_CUSTOM.w + 0.25, age);
	float kind = INSTANCE_CUSTOM.x;
	float phase = INSTANCE_CUSTOM.y;
	float chance = INSTANCE_CUSTOM.z;
	card = kind;
	vec3 eye = INV_VIEW_MATRIX[3].xyz;
	vec3 side = cross(vec3(0.0, 1.0, 0.0), eye - base);
	side = dot(side, side) > 0.0001 ? normalize(side) : vec3(1.0, 0.0, 0.0);
	int which = int(VERTEX.x);
	// Half of them turned about, so that no two look alike.
	bool mirrored = chance > 0.5;
	rise = 1.0;
	vec2 on;
	float high;
	vec2 uv;
	vec3 at;
	if (kind < 0.5) {
		// Spread across the fire, each with its own height.
		// Narrow licking tongues, some twice the height of others.
		float tall = own * (0.6 + chance * chance * 1.5);
		float run = TIME * (24.0 + chance * 9.0) + phase * 97.0;
		float first = chance > 0.35 ? 32.0 : 0.0;
		float frame = mod(floor(run), 32.0);
		blend = fract(run);
		float following = mod(frame + 1.0, 32.0);
		on = outline_corner(which, 192 + int(first + frame), 192 + int(first + following), mirrored, 0.75);
		high = 0.5 - on.y;
		uv = vec2(mirrored ? 0.5 - on.x : on.x + 0.5, on.y + 0.5);
		at = base + side * ((phase - 0.5) * own * 0.85 + on.x * own * 0.42) + vec3(0.0, high * tall - tall * 0.07, 0.0)
				+ wind * high * high * own * 0.6 + normalize(eye - base) * (chance - 0.5) * own * 0.5;
		uv_a = cell(first + frame, uv);
		uv_b = cell(first + following, uv);
		fade = 1.0;
		at = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	} else if (kind < 1.5) {
		float tall = own * 4.2;
		float run = TIME * 9.0 + phase * 64.0;
		float frame = mod(floor(run), 64.0);
		blend = fract(run);
		on = outline_corner(which, 256 + int(frame), 256 + int(mod(frame + 1.0, 64.0)), mirrored, 0.75);
		high = 0.5 - on.y;
		uv = vec2(mirrored ? 0.5 - on.x : on.x + 0.5, on.y + 0.5);
		at = base + vec3(0.0, own * 0.12 + high * tall, 0.0) + side * on.x * own * (1.0 + high * 1.7)
				+ wind * high * high * tall * 0.9;
		float turn = sin(PI * fract(run / 64.0));
		fade = turn * turn;
		rise = high;
		uv_a = cell(64.0 + frame, uv);
		uv_b = cell(64.0 + mod(frame + 1.0, 64.0), uv);
		at = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	} else {
		float p = fract(TIME * (0.45 + chance * 0.4) + phase);
		vec3 spot = base + vec3(sin(chance * 50.0 + p * 7.0) * 0.45, p * (1.5 + chance * 1.8), cos(chance * 31.0 + p * 6.0) * 0.45) * own
				+ wind * p * p * own * 2.0;
		at = (VIEW_MATRIX * vec4(spot, 1.0)).xyz;
		float wide = max(0.018, -at.z * 0.0017);
		// A round dot needs no texture: eight corners round it.
		float turn = (float(which) + 0.5) * 0.78539816;
		on = vec2(cos(turn), sin(turn)) * 0.5412;
		at.xy += vec2(on.x, -on.y) * wide;
		fade = (1.0 - p) * smoothstep(0.0, 0.05, p);
		uv_a = on * 2.0;
		uv_b = uv_a;
		blend = 0.0;
	}
	VERTEX = at;
}

void fragment() {
	if (card > 1.5) {
		float dot_ = clamp(1.0 - length(uv_a), 0.0, 1.0) * fade;
		ALBEDO = vec3(3.5, 1.1, 0.1) * dot_;
		ALPHA = dot_ * 0.3;
	} else {
		vec4 tex = mix(texture(loops, uv_a), texture(loops, uv_b), blend);
		float cover = tex.a * fade * rise;
		if (cover < 0.005) {
			discard;
		}
		if (card < 0.5) {
			// Orange to red with yellow at the root; it lights more than it covers.
			// Deep orange with red at the torn tops; yellow only at the very root.
			ALBEDO = (hot_gas(tex.b * (0.66 + 0.14 * smoothstep(0.6, 0.95, UV.y)))) * cover;
			ALPHA = cover * 0.65;
		} else {
			// Black smoke, lit orange from below.
			float below = smoothstep(0.55, 1.0, UV.y);
			cover = clamp(cover * 2.1, 0.0, 0.92);
			ALBEDO = (smoke_light * (0.25 + 0.55 * tex.r) * 0.16 + vec3(0.5, 0.11, 0.015) * below * 0.5) * cover;
			ALPHA = cover;
		}
	}
}
