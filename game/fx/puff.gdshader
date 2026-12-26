// Camera-facing effect sprites: dust, smoke, sparks, flashes and fire, all in one draw call.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, skip_vertex_transform,
		fog_disabled, shadows_disabled;

uniform float now;
uniform sampler2D atlas : source_color, filter_linear_mipmap;

varying vec4 tint;
varying float glow;
varying float age;

// custom: x = atlas tile, y = spin in rad/s, z = stretch along the velocity, w = glow.
void vertex() {
	float t = now - MODEL_MATRIX[1].x;
	float life = MODEL_MATRIX[1].y;
	if (t < 0.0 || t >= life) {
		VERTEX = vec3(0.0);
	} else {
		vec3 start = MODEL_MATRIX[3].xyz;
		float drag = max(MODEL_MATRIX[2].x, 0.05);
		vec3 settle = vec3(0.0, -MODEL_MATRIX[1].z / drag, 0.0);
		vec3 extra = MODEL_MATRIX[0].xyz - settle;
		float fade = exp(-drag * t);
		vec3 at = start + settle * t + extra * (1.0 - fade) / drag;

		age = t / life;
		glow = INSTANCE_CUSTOM.w;
		tint = COLOR;
		// Smoke thins out over its life, glowing things stay bright and then go.
		tint.a *= glow > 0.0 ? 1.0 - age * age : min(t * 40.0, 1.0) * (1.0 - smoothstep(0.25, 1.0, age));
		if (glow > 0.0) {
			// Hot metal and fire cool from yellow to red.
			tint.g *= 1.0 - 0.55 * age;
			tint.b *= 1.0 - 0.85 * age;
		}

		float size = mix(MODEL_MATRIX[2].y, MODEL_MATRIX[2].z, 1.0 - (1.0 - age) * (1.0 - age));
		vec3 centre = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
		float depth = max(-centre.z, 0.05);
		vec2 corner = VERTEX.xy;
		vec2 offset;
		if (INSTANCE_CUSTOM.z > 0.0) {
			vec2 flight = (VIEW_MATRIX * vec4(settle + extra * fade, 0.0)).xy;
			float speed = length(flight);
			vec2 along = speed > 0.001 ? flight / speed : vec2(0.0, 1.0);
			// Never thinner than about a pixel, or sparks vanish far away.
			float width = max(size, depth * 0.0016);
			float len = width + min(speed * INSTANCE_CUSTOM.z, speed * t + width);
			offset = along * corner.y * len + vec2(along.y, -along.x) * corner.x * width;
		} else {
			float turn = fract(sin(dot(start, vec3(12.9898, 78.233, 37.719))
					+ MODEL_MATRIX[0].x * 91.7) * 43758.5453) * TAU + INSTANCE_CUSTOM.y * t;
			offset = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * corner * size;
		}
		// Pull the sprite towards the eye without changing how it looks, so walls do not slice it.
		float pull = min(size * 0.6, depth * 0.4);
		VERTEX = (centre + vec3(offset, 0.0)) * (1.0 - pull / depth);
		float tile = INSTANCE_CUSTOM.x;
		UV = (vec2(mod(tile, 4.0), floor(tile / 4.0)) + UV) / vec2(4.0, 2.0);
	}
}

void fragment() {
	vec4 tex = texture(atlas, UV);
	float cover = tex.a * tint.a;
	vec3 colour = tint.rgb * tex.r;
	if (glow > 0.0) {
		// Solid bright colour with a white-hot centre, so it shows against pale walls too.
		cover = min(cover * (1.0 + glow), 1.0);
		colour += vec3(0.6, 0.5, 0.35) * pow(tex.a, 3.0) * min(glow, 1.0) * (1.0 - age);
	}
	ALBEDO = colour;
	ALPHA = cover;
}
