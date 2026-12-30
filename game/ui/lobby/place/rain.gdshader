shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;
// Rain before the open doors: thin falling streaks, each with its own place and pace.

const float TALL = 8.5;

varying float along;
varying float faint;

void vertex() {
	vec3 home = MODEL_MATRIX[3].xyz;
	float seed = fract(sin(dot(home.xz, vec2(12.9898, 78.233))) * 43758.5453);
	home.y = mod(home.y - TIME * (7.5 + seed * 2.5), TALL) - 0.25;
	vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), normalize(CAMERA_POSITION_WORLD - home)));
	// Falls a little aslant in the wind off the sea.
	vec3 at = home + right * VERTEX.x + vec3(VERTEX.y * 0.09, VERTEX.y, 0.0);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at, 1.0);
	along = UV.y;
	faint = 0.5 + seed * 0.5;
}

void fragment() {
	ALBEDO = vec3(0.45, 0.56, 0.72);
	ALPHA = sin(along * 3.14159) * faint * 0.2;
}
