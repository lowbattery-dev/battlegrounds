// What the small bits look like, shared by bit.gdshader (sparks, moved by bits.gd) and
// air.gdshader (embers, ash and drops, moved by the shader itself).
// Sparks are short streaks along their flight, cooling from white through orange and red to
// grey; embers flicker; ash is flakes; drops are streaks of pale water.

varying vec3 colour;
varying float cover;
varying float solid;
varying float kind;

// A cooling piece of metal or wood: its light, then its grey remains.
vec3 heat(float age) {
	vec3 c = mix(vec3(4.5, 4.0, 3.0), vec3(2.6, 1.05, 0.16), smoothstep(0.05, 0.32, age));
	c = mix(c, vec3(1.1, 0.2, 0.025), smoothstep(0.25, 0.6, age));
	return mix(c, vec3(0.12, 0.11, 0.1), smoothstep(0.62, 0.82, age));
}

// The card, in view space, with its colour and cover. kind is what it is, flight the velocity
// seen from the eye, age 0 to 1. (Varyings may only be written in vertex() itself.)
vec3 bit_card(float what, vec3 centre, vec2 flight, float age, float size, float seed, vec2 corner,
		out vec3 tint, out float there, out float body) {
	float depth = max(-centre.z, 0.05);
	float width = max(size, depth * 0.0014);
	float len = width;
	vec2 along = vec2(0.0, 1.0);
	there = 1.0;
	body = 0.35;
	if (what < 0.5 || what > 2.5) {
		float speed = length(flight);
		along = speed > 0.01 ? flight / speed : vec2(0.0, 1.0);
		len = max(width, speed * (what < 0.5 ? 0.009 + 0.018 * seed : 0.018));
	} else {
		float turn = seed * 40.0 + age * (seed - 0.5) * 30.0;
		along = vec2(cos(turn), sin(turn));
		len = width * (what > 1.5 ? 0.6 : 1.0);
	}
	if (what < 0.5) {
		tint = heat(age);
		body = mix(0.35, 0.9, smoothstep(0.62, 0.82, age));
		there = 1.0 - smoothstep(0.82, 1.0, age);
	} else if (what < 1.5) {
		tint = heat(age * 0.85 + 0.08) * (0.7 + 0.3 * sin(age * 60.0 + seed * 30.0));
		body = 0.7;
		there = 1.0 - smoothstep(0.8, 1.0, age);
	} else if (what < 2.5) {
		tint = mix(vec3(0.05, 0.045, 0.04), vec3(0.22, 0.21, 0.2), seed);
		body = 1.0;
		there = 0.9 * (1.0 - smoothstep(0.7, 1.0, age)) * smoothstep(0.0, 0.08, age);
	} else {
		tint = vec3(0.6, 0.68, 0.76);
		body = 1.0;
		there = 0.5 * (1.0 - smoothstep(0.8, 1.0, age));
	}
	there *= smoothstep(0.1, 0.5, depth);
	return centre + vec3(along * corner.y * len + vec2(along.y, -along.x) * corner.x * width, 0.0);
}

void fragment() {
	vec2 c = UV * 2.0 - 1.0;
	float shape = max(1.0 - dot(c, c), 0.0);
	if (kind > 1.5 && kind < 2.5) {
		shape = step(abs(c.x) + abs(c.y) * 0.7, 0.85);
	}
	float a = min(shape * 1.6, 1.0) * cover;
	if (a < 0.01) {
		discard;
	}
	ALBEDO = colour * a;
	ALPHA = a * solid;
}
