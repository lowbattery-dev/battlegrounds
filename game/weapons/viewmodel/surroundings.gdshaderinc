// Light from all round the map and reflections of it, from one blurred-by-roughness picture.
global uniform sampler2D surroundings : filter_linear_mipmap, repeat_enable;
// How much of it reaches the player here: 1 out in the open, less under a roof.
global uniform float surroundings_level;
// How bright this map's picture is meant to be, to sit right among the map's own light.
global uniform float surroundings_strength;
// How far the map's sky is turned, in radians.
global uniform float surroundings_turn;

vec3 _around(vec3 way, float level) {
	vec2 at = vec2((atan(way.x, -way.z) + surroundings_turn) / TAU, acos(clamp(way.y, -1.0, 1.0)) / PI);
	float edge = exp2(level) / 512.0;
	at.y = clamp(at.y, edge, 1.0 - edge);
	return textureLod(surroundings, at, level).rgb;
}

vec3 surroundings_light(vec3 normal, vec3 view, mat4 to_world, vec3 colour, vec3 orm) {
	vec3 up = mat3(to_world) * normal;
	vec3 mirrored = mat3(to_world) * reflect(-view, normal);
	float facing = clamp(dot(normal, view), 0.0, 1.0);
	// How much a surface mirrors at this angle (Karis' cheap fit to the real measurements).
	vec4 r = orm.g * vec4(-1.0, -0.0275, -0.572, 0.022) + vec4(1.0, 0.0425, 1.04, -0.04);
	float a = min(r.x * r.x, exp2(-9.28 * facing)) * r.x + r.y;
	vec2 fit = vec2(-1.04, 1.04) * a + r.zw;
	vec3 base = mix(vec3(0.04), colour, orm.b);
	// Deep corners mirror almost nothing.
	float open = clamp(pow(facing + orm.r, exp2(-16.0 * orm.g - 1.0)) - 1.0 + orm.r, 0.0, 1.0);
	vec3 soft = colour * (1.0 - orm.b) * _around(up, 5.0) * orm.r;
	vec3 shine = _around(mirrored, orm.g * 5.0) * (base * fit.x + fit.y) * open;
	return (soft + shine) * surroundings_level * surroundings_strength;
}
