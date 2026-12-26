// A bullet streak that flies from the muzzle to where it hit, thin at the back.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, skip_vertex_transform,
		fog_disabled, shadows_disabled;

uniform float now;

varying vec2 spot;

// Storage: x = velocity, z = (length of the streak, width, unused), y.z = distance to travel.
void vertex() {
	float t = now - MODEL_MATRIX[1].x;
	float speed = length(MODEL_MATRIX[0].xyz);
	float reach = MODEL_MATRIX[1].z;
	float len = MODEL_MATRIX[2].x;
	if (t < 0.0 || t >= MODEL_MATRIX[1].y) {
		VERTEX = vec3(0.0);
	} else {
		vec3 way = MODEL_MATRIX[0].xyz / speed;
		float head = min(t * speed, reach);
		float tail = clamp(t * speed - len, 0.0, reach);
		vec3 a = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz + way * tail, 1.0)).xyz;
		vec3 b = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz + way * head, 1.0)).xyz;
		float along = VERTEX.y + 0.5;
		vec3 at = mix(a, b, along);
		vec3 side = cross(b - a, at);
		side = length(side) > 0.00001 ? normalize(side) : vec3(1.0, 0.0, 0.0);
		float width = max(MODEL_MATRIX[2].y, -at.z * 0.003) * (0.2 + 0.8 * along);
		spot = vec2(VERTEX.x * 2.0, along);
		VERTEX = at + side * VERTEX.x * width;
	}
}

void fragment() {
	float across = 1.0 - abs(spot.x);
	float cover = across * smoothstep(0.0, 0.75, spot.y) * (1.0 - smoothstep(0.93, 1.0, spot.y));
	vec3 colour = mix(vec3(1.0, 0.42, 0.08), vec3(1.0, 0.95, 0.72), across * across * spot.y);
	ALBEDO = colour;
	ALPHA = cover;
}
