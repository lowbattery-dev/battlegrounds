// Camera-facing effect sprites: dust, smoke, sparks, flashes and fire, all in one draw call.
// Smoke takes the sun's and the sky's colour from the channels of its picture; glowing things
// are added to what is behind them (premultiplied blending does both). Explosions come from
// simulated sheets (art/fx/unity.py): their heat is turned into the colour of hot gas here,
// and motion pictures carry one frame into the next so that slow motion shows no steps.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, skip_vertex_transform,
		fog_disabled, shadows_disabled;

uniform float now;
uniform sampler2D atlas : filter_linear_mipmap, repeat_disable;
uniform sampler2D blast_atlas : filter_linear_mipmap, repeat_disable;
uniform sampler2D flow_atlas : filter_linear, repeat_disable;
uniform sampler2D loop_atlas : filter_linear_mipmap, repeat_disable;
// All in linear colour, set from the map's own light.
uniform vec3 sun_colour = vec3(1.2, 0.85, 0.55);
uniform vec3 sky_colour = vec3(0.3, 0.36, 0.45);
uniform vec3 fog_colour = vec3(0.4, 0.47, 0.55);
uniform float fog_density = 0.0015;
uniform vec3 wind = vec3(0.45, 0.0, 0.2);
uniform vec3 to_sun = vec3(0.4, 0.55, 0.73);

#include "res://fx/hot_gas.gdshaderinc"
#include "res://fx/outline.gdshaderinc"

varying vec4 tint;
varying vec2 uv_a;
varying vec2 uv_b;
varying float blend;
varying float glow;
varying float sheet;
varying float shade;
varying float heat_gain;
varying float height;
varying float soft;
varying float fog;
varying vec2 middle;

vec2 cell(float index, vec2 uv, vec2 count) {
	return (vec2(mod(index, count.x), floor(index / count.x)) + uv) / count;
}

// custom: for sprites x = first cell + 256 * frames, y = spin in rad/s, z = above 0 streak
// along the flight, -1 stands on its base along the start velocity, -2 lies low and wide,
// w = above 0 glows, else minus how deep in shade it is.
// For simulated sheets x = -1 - first cell (a burst) or -201 - first (a rising column),
// y = seconds the fire burns (0: smoke only) or pictures a second, z = the floor under it,
// w = 4 * shade (0 to 9) + how hot.
void vertex() {
	float t = now - MODEL_MATRIX[1].x;
	float life = MODEL_MATRIX[1].y;
	if (t < 0.0 || t >= life) {
		VERTEX = vec3(0.0);
	} else {
		float code = INSTANCE_CUSTOM.x;
		float age = t / life;
		bool simulated = code < 0.0;
		sheet = 0.0;
		if (simulated) {
			code = -code - 1.0;
			sheet = code >= 200.0 ? 2.0 : 1.0;
			code -= (sheet - 1.0) * 200.0;
		}
		float mode = simulated ? 0.0 : INSTANCE_CUSTOM.z;
		glow = simulated ? 0.0 : max(INSTANCE_CUSTOM.w, 0.0);
		shade = simulated ? floor(INSTANCE_CUSTOM.w / 4.0) / 9.0 : -min(INSTANCE_CUSTOM.w, 0.0);
		heat_gain = simulated ? mod(INSTANCE_CUSTOM.w, 4.0) : 0.0;

		vec3 start = MODEL_MATRIX[3].xyz;
		float drag = max(MODEL_MATRIX[2].x, 0.05);
		vec3 settle = vec3(0.0, -MODEL_MATRIX[1].z / drag, 0.0);
		vec3 extra = MODEL_MATRIX[0].xyz - settle;
		float fade = exp(-drag * t);
		vec3 at = start;
		if (mode > -0.5 || mode < -1.5) {
			at += settle * t + extra * (1.0 - fade) / drag;
			// Only what hangs in the air is carried off by the wind.
			if (glow == 0.0 && mode <= 0.0) {
				at += wind * (t - (1.0 - fade) / drag);
			}
		}

		float chance = fract(sin(dot(start, vec3(12.9898, 78.233, 37.719)) + MODEL_MATRIX[0].x * 91.7) * 43758.5453);
		float size = mix(MODEL_MATRIX[2].y, MODEL_MATRIX[2].z, 1.0 - (1.0 - age) * (1.0 - age));
		vec3 centre = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
		float depth = max(-centre.z, 0.05);
		int which = int(VERTEX.x);
		vec2 spot;
		vec2 corner;
		vec2 offset;
		tint = COLOR;
		height = 100.0;
		soft = 1.0;

		float frame = 0.0;
		float next = 0.0;
		vec2 count = vec2(16.0, 8.0);
		if (simulated) {
			float burn = INSTANCE_CUSTOM.y;
			float run;
			if (sheet < 1.5) {
				count = vec2(8.0, 8.0);
				// Fast through the fire, then slowly through what is left.
				float mid = code < 32.0 ? 24.5 : 19.0;
				if (burn > 0.0) {
					run = t < burn ? mid * pow(t / burn, 0.55) : mid + (31.0 - mid) * sqrt((t - burn) / max(life - burn, 0.01));
				} else {
					run = 13.0 + 18.0 * pow(age, 0.7);
					heat_gain = 0.0;
					tint.a *= min(t * 6.0, 1.0);
				}
				run = clamp(run, 0.0, 30.999);
				frame = floor(run);
				next = frame + 1.0;
				blend = run - frame;
				tint.a *= 1.0 - smoothstep(0.45, 1.0, age);
			} else {
				float run_ = t * INSTANCE_CUSTOM.y + chance * 64.0;
				frame = mod(floor(run_), 64.0);
				next = mod(frame + 1.0, 64.0);
				blend = fract(run_);
				count = vec2(16.0, 8.0);
				tint.a *= min(t * 1.5, 1.0) * (1.0 - smoothstep(0.5, 1.0, age));
				heat_gain = 0.0;
			}
			// The sheets are lit from the left: turned about when the sun stands on the right.
			bool mirrored = (VIEW_MATRIX * vec4(to_sun, 0.0)).x > 0.0;
			int base = int(code) + (sheet < 1.5 ? 128 : 192);
			// The round fade below takes what lies farther than half a cell from the middle.
			spot = outline_corner(which, base + int(frame), base + int(next), mirrored, sheet < 1.5 ? 0.5 : 0.75);
			corner = vec2(spot.x, -spot.y);
			if (sheet < 1.5) {
				// A burning ball has no up or down: turned any way, no two look alike.
				float turn = (chance - 0.5) * (code < 32.0 && burn > 0.0 ? TAU : 0.7);
				offset = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * corner * size;
				// Dust that runs along the ground is wider than it is high.
				if (burn < 0.0) {
					offset *= vec2(1.3, 0.55);
				}
				// The fireball burns sooty: its smoke is darker than a burst of earth.
				if (code < 32.0) {
					tint.rgb *= 0.6;
				}
			} else {
				// A column twice as high as wide, standing on its base.
				offset = vec2(corner.x * size, (corner.y + 0.46) * size * 2.0);
			}
			soft = max(size * 0.14, 0.05);
		} else {
			float frames = max(floor(code / 256.0), 1.0);
			code = mod(code, 256.0);
			if (glow > 0.0) {
				tint.a *= 1.0 - age * age;
				tint.g *= 1.0 - 0.45 * age;
				tint.b *= 1.0 - 0.75 * age;
			} else {
				tint.a *= min(t * 30.0, 1.0) * (1.0 - smoothstep(0.3, 1.0, age));
			}
			// Smoke develops quickly at first and then slowly.
			float run = (1.0 - pow(1.0 - age, 1.6)) * (frames - 1.0);
			frame = floor(run);
			next = min(frame + 1.0, frames - 1.0);
			blend = run - frame;
			spot = outline_corner(which, int(code + frame), int(code + next), false, 0.75);
			corner = vec2(spot.x, -spot.y);
			if (mode > 0.0) {
				vec2 flight = (VIEW_MATRIX * vec4(settle + extra * fade, 0.0)).xy;
				float speed = length(flight);
				vec2 along = speed > 0.001 ? flight / speed : vec2(0.0, 1.0);
				// Never thinner than about a pixel, or sparks vanish far away.
				float width = max(size, depth * 0.0016);
				float len = width + min(speed * mode, speed * t + width);
				offset = along * corner.y * len + vec2(along.y, -along.x) * corner.x * width;
			} else if (mode < -0.5 && mode > -1.5) {
				vec2 way = (VIEW_MATRIX * vec4(MODEL_MATRIX[0].xyz, 0.0)).xy;
				float seen = length(way) / max(length(MODEL_MATRIX[0].xyz), 0.001);
				vec2 along = seen > 0.05 ? normalize(way) : vec2(0.0, 1.0);
				// Pointing at the eye it looks shorter.
				offset = along * (corner.y + 0.43) * size * mix(0.65, 1.0, seen) + vec2(along.y, -along.x) * corner.x * size;
			} else if (mode < -1.5) {
				offset = corner * size * vec2(1.25, 0.6) + vec2(0.0, size * 0.12);
			} else {
				float turn = (chance - 0.5) * (frames > 1.0 ? 1.6 : TAU) + INSTANCE_CUSTOM.y * t;
				offset = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * corner * size;
			}
			frame += code;
			next += code;
			code = 0.0;
		}
		frame += code;
		next += code;
		// Where this corner lies on the cell; a turned-about sheet is read the other way round.
		vec2 uv = spot + 0.5;
		middle = spot;
		if (simulated && (VIEW_MATRIX * vec4(to_sun, 0.0)).x > 0.0) {
			uv.x = 1.0 - uv.x;
		}
		uv_a = cell(frame, uv, count);
		uv_b = cell(next, uv, count);
		if (simulated) {
			height = (INV_VIEW_MATRIX * vec4(centre + vec3(offset, 0.0), 1.0)).y - INSTANCE_CUSTOM.z;
		}
		// Right in front of the eye it thins out instead of filling the screen.
		tint.a *= glow > 0.0 ? 1.0 : smoothstep(0.15, 0.9, depth);
		if (sheet > 0.5 && sheet < 1.5) {
			// A burst close by must not wall off the view: its nearest clouds stay thin.
			tint.a *= mix(0.3, 1.0, smoothstep(size * 0.35, size * 1.6, depth));
		}
		fog = 1.0 - exp(-fog_density * depth);
		// Pull the sprite towards the eye without changing how it looks, so walls do not slice it.
		float pull = min(min(size * 0.4, 0.9), depth * 0.4);
		VERTEX = (centre + vec3(offset, 0.0)) * (1.0 - pull / depth);
		// What could hardly be seen is not painted at all.
		if (tint.a < 0.012) {
			VERTEX = vec3(0.0);
		}
	}
}

void fragment() {
	vec4 tex;
	if (sheet > 1.5) {
		tex = mix(texture(loop_atlas, uv_a), texture(loop_atlas, uv_b), blend);
	} else if (sheet > 0.5) {
		// Where this spot moves to by the next frame, in parts of a cell.
		vec2 move = (texture(flow_atlas, uv_a).rg - 0.5) / 64.0;
		tex = mix(texture(blast_atlas, uv_a - move * blend), texture(blast_atlas, uv_b + move * (1.0 - blend)), blend);
	} else {
		tex = mix(texture(atlas, uv_a), texture(atlas, uv_b), blend);
	}
	float cover = tex.a * tint.a;
	if (sheet > 0.5 && sheet < 1.5) {
		// Thin smoke reaches the sides of its cell: faded round, so no straight edge ever shows.
		cover *= smoothstep(0.5, 0.36, length(middle));
	}
	if (sheet > 0.5) {
		// The ground takes the lower part.
		cover *= smoothstep(-soft * 0.4, soft, height);
	}
	if (cover < 0.004) {
		discard;
	}
	if (glow > 0.0) {
		// White-hot heart, coloured skirt; partly covering so it shows against pale walls.
		vec3 hot = tint.rgb * tex.r * (1.0 + glow * 2.0) + vec3(0.8, 0.6, 0.35) * pow(tex.a, 3.0);
		ALBEDO = hot * cover;
		ALPHA = cover * 0.45;
	} else {
		// The simulated smoke is lit fully from one side, so it takes less of the sun than a sprite.
		float lit = sheet > 0.5 ? 0.5 : 1.15;
		vec3 colour = tint.rgb * (sun_colour * tex.r * (1.0 - shade) * lit + sky_colour * (0.35 + tex.g * (sheet > 0.5 ? 0.6 : 0.9)));
		if (sheet > 0.5) {
			float h = clamp(tex.b * heat_gain, 0.0, 1.0);
			// Fire inside lights the smoke round it from within.
			float near = sheet < 1.5 ? textureLod(blast_atlas, uv_a, 4.5).b * heat_gain : 0.0;
			colour += vec3(1.3, 0.34, 0.05) * near * near * 0.7;
			colour = mix(colour, fog_colour, fog) * (1.0 - smoothstep(0.2, 0.6, h)) + hot_gas(h);
		} else {
			colour = mix(colour, fog_colour, fog);
		}
		ALBEDO = colour * cover;
		ALPHA = cover;
	}
}
