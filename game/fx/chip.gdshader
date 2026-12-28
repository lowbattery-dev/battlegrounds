// Solid bits thrown by impacts: chips, splinters, clods. They tumble, fall and stay on the floor.
shader_type spatial;
render_mode skip_vertex_transform, cull_back, specular_disabled, shadows_disabled;

uniform float now;

varying vec4 tint;
// Where on the piece, for its grain.
varying vec3 grain;

// custom: x = length factor, y = spin in rad/s, w = drop from the start down to the floor.
void vertex() {
	float t = now - MODEL_MATRIX[1].x;
	float life = MODEL_MATRIX[1].y;
	if (t < 0.0 || t >= life) {
		VERTEX = vec3(0.0);
	} else {
		vec3 start = MODEL_MATRIX[3].xyz;
		float drag = max(MODEL_MATRIX[2].x, 0.05);
		vec3 settle = vec3(0.0, -MODEL_MATRIX[1].z / drag, 0.0);
		vec3 at = start + settle * t + (MODEL_MATRIX[0].xyz - settle) * (1.0 - exp(-drag * t)) / drag;
		float floor_y = start.y - INSTANCE_CUSTOM.w;
		bool landed = at.y <= floor_y;
		at.y = max(at.y, floor_y);

		vec3 seed_v = MODEL_MATRIX[0].xyz + start;
		vec3 axis = normalize(fract(sin(vec3(dot(seed_v, vec3(12.99, 78.23, 37.72)),
				dot(seed_v, vec3(39.35, 11.14, 83.16)), dot(seed_v, vec3(73.16, 52.24, 9.15)))) * 43758.5) - 0.5);
		float angle = landed ? axis.x * 9.0 : INSTANCE_CUSTOM.y * t;
		float c = cos(angle);
		float s = sin(angle);
		float size = MODEL_MATRIX[2].y * (1.0 - smoothstep(0.75, 1.0, t / life));
		// One that flies at the eye must not grow into a slab across the view: never larger on the
		// screen than a thumb nail at arm's length, and gone before it touches the eye.
		float depth = -(VIEW_MATRIX * vec4(at, 1.0)).z;
		size = min(size, max(depth, 0.0) * 0.022) * smoothstep(0.2, 0.7, depth);
		grain = VERTEX * vec3(3.0, 11.0, 11.0) + axis * 7.0;
		// No two the same shape.
		vec3 local = VERTEX * size * vec3(INSTANCE_CUSTOM.x, 1.0, 1.0) * (vec3(1.0) + axis.yzx * 0.45);
		// Drawn out along its flight while it is fast, as a camera would see it.
		vec3 flight = (MODEL_MATRIX[0].xyz - settle) * exp(-drag * t) + settle;
		float speed = length(flight);
		vec3 way = flight / max(speed, 0.001);
		local = local * c + cross(axis, local) * s + axis * dot(axis, local) * (1.0 - c);
		local += way * dot(local, way) * clamp(speed * 0.12 - 0.3, 0.0, 0.7) * float(!landed);
		vec3 n = NORMAL * c + cross(axis, NORMAL) * s + axis * dot(axis, NORMAL) * (1.0 - c);
		VERTEX = (VIEW_MATRIX * vec4(at + local, 1.0)).xyz;
		NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
		tint = COLOR;
	}
}

void fragment() {
	// Broken faces are never one flat colour.
	float fleck = fract(sin(dot(floor(grain), vec3(12.99, 78.23, 37.72))) * 43758.5453);
	ALBEDO = tint.rgb * (0.75 + 0.55 * fleck);
	// A little of its own light, or the shaded side of a small bit reads as a black dot.
	EMISSION = ALBEDO * 0.3;
	ROUGHNESS = 0.9;
}
