// The studio's lamps, worked out in the shader: one big soft box above and to the left, a long narrow
// one along the top that draws the bright edges, and a weak cool one behind. Polished metal shows
// their shapes as soft panels that glide over it as it turns; rough metal smears them out.

const vec3 KEY_FROM = vec3(-0.52, 0.56, 0.64);
const vec3 STRIP_FROM = vec3(0.06, 0.93, -0.36);
const vec3 BACK_FROM = vec3(0.72, 0.14, -0.68);
const vec3 KEY_LIGHT = vec3(1.0, 0.95, 0.88);
const vec3 STRIP_LIGHT = vec3(0.95, 0.97, 1.0);
const vec3 BACK_LIGHT = vec3(0.5, 0.66, 1.0);

// How much of one box is seen in the direction r: a soft rectangle, wider and dimmer the rougher.
float box_seen(vec3 r, vec3 from, vec2 half_size, float blur) {
	vec3 d = normalize(from);
	float ahead = dot(r, d);
	if (ahead <= 0.0) {
		return 0.0;
	}
	vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), d));
	vec3 up = cross(d, right);
	vec2 at = vec2(dot(r, right), dot(r, up)) / ahead;
	vec2 soft = vec2(blur) + half_size * 0.12;
	vec2 edge = 1.0 - smoothstep(half_size - soft, half_size + soft, abs(at));
	// The same light spread over a wider patch is weaker.
	vec2 spread = half_size / (half_size + vec2(blur) * 0.7);
	// A real box is brightest in its middle.
	float hot = 1.0 - 0.35 * clamp(dot(at / (half_size + soft), at / (half_size + soft)), 0.0, 1.0);
	return edge.x * edge.y * spread.x * spread.y * hot;
}

vec3 studio_around(vec3 r, float roughness) {
	float blur = roughness * roughness * 1.1 + 0.015;
	// A dim room: a little light above, almost none below.
	vec3 room = mix(vec3(0.012, 0.012, 0.014), vec3(0.11, 0.12, 0.135), smoothstep(-0.25, 0.75, r.y));
	// The faint line where wall meets floor, so even flat steel has something to show.
	room += vec3(0.05, 0.052, 0.058) * exp(-pow((r.y - 0.02) / (0.08 + roughness), 2.0));
	room += KEY_LIGHT * 3.1 * box_seen(r, KEY_FROM, vec2(0.52, 0.36), blur);
	room += STRIP_LIGHT * 4.6 * box_seen(r, STRIP_FROM, vec2(1.5, 0.09), blur);
	room += BACK_LIGHT * 1.7 * box_seen(r, BACK_FROM, vec2(0.2, 0.7), blur);
	return room;
}

// The light a surface sends to the eye. n and v are in the world.
vec3 studio_light(vec3 colour, float metal, float roughness, float open, vec3 n, vec3 v) {
	float facing = clamp(dot(n, v), 0.0, 1.0);
	vec3 matte = vec3(0.07, 0.072, 0.08) * (0.6 + 0.4 * n.y);
	matte += KEY_LIGHT * 1.25 * clamp((dot(n, normalize(KEY_FROM)) + 0.25) / 1.25, 0.0, 1.0);
	matte += STRIP_LIGHT * 0.5 * clamp(dot(n, normalize(STRIP_FROM)), 0.0, 1.0);
	matte += BACK_LIGHT * 0.35 * clamp(dot(n, normalize(BACK_FROM)), 0.0, 1.0);
	vec4 k = roughness * vec4(-1.0, -0.0275, -0.572, 0.022) + vec4(1.0, 0.0425, 1.04, -0.04);
	float a = min(k.x * k.x, exp2(-9.28 * facing)) * k.x + k.y;
	vec2 fit = vec2(-1.04, 1.04) * a + k.zw;
	// Dark steel still mirrors enough to show its shape.
	vec3 base = mix(vec3(0.045), colour * 0.8 + 0.05, metal);
	vec3 shine = studio_around(reflect(-v, n), roughness) * (base * fit.x + fit.y);
	// A thin cool edge against the dark, from the lamp behind.
	float rim = pow(1.0 - facing, 4.0) * (1.0 - roughness * 0.6);
	shine += BACK_LIGHT * rim * 0.16 * clamp(dot(n, normalize(BACK_FROM)) + 0.6, 0.0, 1.0);
	return (colour * (1.0 - metal * 0.85) * matte + shine) * mix(0.35, 1.0, open);
}
