// Camera-facing effect sprites: dust, smoke, sparks, flashes and fire, all in one draw call.
// Smoke takes the sun's and the sky's colour from the channels of its picture; glowing things
// are added to what is behind them (premultiplied blending does both).
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, skip_vertex_transform,
		fog_disabled, shadows_disabled;

uniform float now;
uniform sampler2D atlas : filter_linear_mipmap, repeat_disable;
uniform sampler2D fire_atlas : filter_linear_mipmap, repeat_disable;
// All in linear colour, set from the map's own light.
uniform vec3 sun_colour = vec3(1.2, 0.85, 0.55);
uniform vec3 sky_colour = vec3(0.3, 0.36, 0.45);
uniform vec3 fog_colour = vec3(0.4, 0.47, 0.55);
uniform float fog_density = 0.0015;
uniform vec3 wind = vec3(0.45, 0.0, 0.2);

varying vec4 tint;
varying vec2 uv_a;
varying vec2 uv_b;
varying float blend;
varying float glow;
varying float fiery;
varying float fog;

vec2 cell(float index, vec2 uv, bool fire) {
	vec2 count = fire ? vec2(8.0, 6.0) : vec2(16.0, 8.0);
	return (vec2(mod(index, count.x), floor(index / count.x)) + uv) / count;
}

// custom: x = first cell + 256 * frames (+ 65536 for the fire sheet), y = spin in rad/s,
// z = above 0 streak along the flight, -1 stands on its base along the start velocity,
// -2 lies low and wide. w = above 0 glows, else minus how deep in shade it is.
void vertex() {
	float t = now - MODEL_MATRIX[1].x;
	float life = MODEL_MATRIX[1].y;
	if (t < 0.0 || t >= life) {
		VERTEX = vec3(0.0);
	} else {
		float code = INSTANCE_CUSTOM.x;
		bool fire = code >= 65536.0;
		if (fire) {
			code -= 65536.0;
		}
		float frames = max(floor(code / 256.0), 1.0);
		float first = mod(code, 256.0);
		float age = t / life;
		float mode = INSTANCE_CUSTOM.z;
		glow = max(INSTANCE_CUSTOM.w, 0.0);
		float shade = 1.0 + min(INSTANCE_CUSTOM.w, 0.0);
		fiery = fire ? 1.0 : 0.0;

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

		tint = COLOR;
		if (glow > 0.0) {
			tint.a *= 1.0 - age * age;
			tint.g *= 1.0 - 0.45 * age;
			tint.b *= 1.0 - 0.75 * age;
		} else if (fire) {
			tint.a *= 1.0 - smoothstep(0.65, 1.0, age);
		} else {
			tint.a *= min(t * 30.0, 1.0) * (1.0 - smoothstep(0.3, 1.0, age));
		}

		// Smoke develops quickly at first and then slowly.
		float run = (fire ? age : 1.0 - pow(1.0 - age, 1.6)) * (frames - 1.0);
		float frame = floor(run);
		blend = run - frame;

		float size = mix(MODEL_MATRIX[2].y, MODEL_MATRIX[2].z, 1.0 - (1.0 - age) * (1.0 - age));
		vec3 centre = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
		float depth = max(-centre.z, 0.05);
		vec2 corner = VERTEX.xy;
		vec2 offset;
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
			float turn = 0.0;
			// The fireball and its column stay upright, or the light would come from anywhere.
			if (!fire) {
				turn = (fract(sin(dot(start, vec3(12.9898, 78.233, 37.719))
						+ MODEL_MATRIX[0].x * 91.7) * 43758.5453) - 0.5) * (frames > 1.0 ? 1.6 : TAU);
			}
			turn += INSTANCE_CUSTOM.y * t;
			offset = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * corner * size;
		}
		// Right in front of the eye it thins out instead of filling the screen.
		tint.a *= glow > 0.0 ? 1.0 : smoothstep(0.15, 0.9, depth);
		fog = 1.0 - exp(-fog_density * depth);
		// Pull the sprite towards the eye without changing how it looks, so walls do not slice it.
		float pull = min(size * 0.5, depth * 0.4);
		VERTEX = (centre + vec3(offset, 0.0)) * (1.0 - pull / depth);
		vec2 uv = UV;
		uv_a = cell(first + frame, uv, fire);
		uv_b = cell(first + min(frame + 1.0, frames - 1.0), uv, fire);
		// Shade takes the sun away; carried in the varying below.
		fiery = fire ? 1.0 + shade : -shade;
	}
}

void fragment() {
	bool fire = fiery > 0.5;
	vec4 tex = fire ? mix(texture(fire_atlas, uv_a), texture(fire_atlas, uv_b), blend)
			: mix(texture(atlas, uv_a), texture(atlas, uv_b), blend);
	float cover = tex.a * tint.a;
	if (cover < 0.004) {
		discard;
	}
	if (glow > 0.0) {
		// White-hot heart, coloured skirt; partly covering so it shows against pale walls.
		vec3 hot = tint.rgb * tex.r * (1.0 + glow) + vec3(0.8, 0.6, 0.35) * pow(tex.a, 3.0);
		ALBEDO = hot * cover;
		ALPHA = cover * 0.45;
	} else {
		float shade = fire ? fiery - 1.0 : -fiery;
		vec3 colour = tint.rgb * (sun_colour * tex.r * shade * 1.15 + sky_colour * (0.55 + tex.g * 0.9));
		if (fire) {
			float h = tex.b;
			vec3 flame = mix(vec3(0.45, 0.04, 0.003), vec3(1.0, 0.27, 0.02), smoothstep(0.08, 0.45, h));
			flame = mix(flame, vec3(1.0, 0.7, 0.24), smoothstep(0.55, 1.0, h));
			colour = mix(colour, flame * 1.12, smoothstep(0.04, 0.5, h));
		}
		ALBEDO = mix(colour, fog_colour, fog) * cover;
		ALPHA = cover;
	}
}
