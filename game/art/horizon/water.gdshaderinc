// The harbour water round Drydock: small waves that never repeat, the far shore and the sky
// standing in it upside down (or the sky's colour alone), the sun's glitter, weed and foam along
// the quay. With REFRACT one also sees into it at the edges: what stands under water bends with
// the waves, turns green and darker with depth and is soft where the surface cuts it.
uniform sampler2D ripples : filter_linear_mipmap, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform sampler2D mirror : source_color, filter_linear, repeat_disable;
uniform float mirrored = 0.0;
// The island: x and z of its north west corner and of its south east one.
uniform vec4 shore = vec4(-37.0, -23.0, 37.0, 30.0);
uniform vec3 to_sun = vec3(0.35, 0.28, -0.9);
uniform vec3 sun_colour : source_color = vec3(1.0, 0.88, 0.68);
uniform vec3 deep : source_color = vec3(0.09, 0.17, 0.19);
uniform vec3 sky_low : source_color = vec3(0.66, 0.71, 0.76);
uniform vec3 sky_high : source_color = vec3(0.36, 0.48, 0.64);

varying vec3 spot;

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// The slope of one set of waves, turned by "angle" so that no two sets line up.
vec2 waves(vec2 at, float angle, float size, vec2 speed) {
	float c = cos(angle);
	float s = sin(angle);
	vec2 turned = mat2(vec2(c, s), vec2(-s, c)) * at;
	vec2 slope = texture(ripples, turned / size + speed * TIME).rg * 2.0 - 1.0;
	return mat2(vec2(c, -s), vec2(s, c)) * slope;
}

void fragment() {
	vec3 from_eye = spot - CAMERA_POSITION_WORLD;
	float far = length(from_eye);
	vec3 eye = from_eye / far;
	// Patches of wind and of calm, many metres across.
	float breeze = 0.55 + 0.9 * texture(noise, spot.xz * 0.0071 + TIME * vec2(0.0021, -0.0013)).r;
	vec2 slope = waves(spot.xz, 0.3, 19.0, vec2(0.012, 0.007)) * 0.085;
	slope += waves(spot.xz, 2.2, 6.7, vec2(-0.028, 0.019)) * 0.07 / (1.0 + far / 120.0);
	slope += waves(spot.xz, 4.1, 2.3, vec2(0.05, -0.064)) * 0.055 / (1.0 + far / 32.0);
	slope *= breeze;
	vec3 up = normalize(vec3(-slope.x, 1.0, -slope.y));
	vec3 back = reflect(eye, up);
	back.y = abs(back.y);
	float facing = clamp(dot(-eye, up), 0.0, 1.0);
	float shine = 0.025 + 0.975 * pow(1.0 - facing, 4.0);
	shine = min(shine, 0.72);

	vec3 above = mix(sky_low, sky_high, pow(back.y, 0.45));
	if (mirrored > 0.5) {
		// The picture taken from under the water is upside down to the eye, which is what a
		// mirror shows. The waves drag it out up and down.
		vec3 lean = (VIEW_MATRIX * vec4(up - vec3(0.0, 1.0, 0.0), 0.0)).xyz;
		vec2 uv = vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y) + vec2(lean.x * 0.12, -abs(lean.y + lean.z) * 0.22 + slope.y * 0.05);
		above = textureLod(mirror, clamp(uv, vec2(0.002), vec2(0.998)), 0.0).rgb;
	}

	// How far out from the quay wall.
	vec2 middle = (shore.xy + shore.zw) * 0.5;
	float out_from = length(max(abs(spot.xz - middle) - (shore.zw - shore.xy) * 0.5, vec2(0.0)));

	vec3 body = deep * (0.85 + 0.3 * texture(noise, spot.xz * 0.019).g);
	float soft = 1.0;
#ifdef REFRACT
	float behind_depth = textureLod(depth_picture, SCREEN_UV, 0.0).r;
	vec4 behind = INV_PROJECTION_MATRIX * vec4(vec3(SCREEN_UV, behind_depth) * 2.0 - 1.0, 1.0);
	float thick = max(VERTEX.z - behind.z / behind.w, 0.0);
	if (thick < 7.0) {
		vec2 bend = SCREEN_UV + slope * 0.11 * min(thick, 0.8) / (1.0 + far * 0.2);
		float bent_depth = textureLod(depth_picture, bend, 0.0).r;
		vec4 bent = INV_PROJECTION_MATRIX * vec4(vec3(bend, bent_depth) * 2.0 - 1.0, 1.0);
		// Never drag into the water what stands in front of it.
		if (VERTEX.z - bent.z / bent.w <= 0.0) {
			bend = SCREEN_UV;
		} else {
			thick = max(VERTEX.z - bent.z / bent.w, 0.0);
		}
		vec3 under = textureLod(screen_picture, bend, 0.0).rgb;
		// The water takes the red first, then the blue.
		vec3 let_through = exp(-thick * vec3(1.5, 0.75, 0.9));
		body = mix(body, under * vec3(0.7, 0.92, 0.82), let_through * 0.9);
		soft = smoothstep(0.0, 0.14, thick);
	}
#endif
	vec3 col = mix(body, above, shine * soft);

	// The low sun: a path of light on the waves, broken into sparks.
	float toward = max(dot(back, to_sun), 0.0);
	float spark = texture(noise, spot.xz * 0.43 + slope * 2.0 + TIME * vec2(0.03, 0.02)).b;
	col += sun_colour * (pow(toward, 300.0) * 3.5 * smoothstep(0.35, 0.75, spark) + pow(toward, 30.0) * 0.12) * soft;

	// Weed and dark under the wall, and a thin broken line of foam against it.
	float grain = texture(noise, spot.xz * 0.61 + slope * 0.5 + TIME * vec2(0.012, -0.008)).r;
	float weed = smoothstep(0.9, 0.0, out_from + (grain - 0.5) * 0.9);
	col = mix(col, vec3(0.012, 0.022, 0.012), weed * 0.45);
	float foam = smoothstep(0.34, 0.02, out_from + (grain - 0.55) * 0.7) * smoothstep(0.42, 0.68, texture(noise, spot.xz * 1.7 - TIME * 0.03).g);
	col = mix(col, vec3(0.45, 0.48, 0.47), foam * 0.6);
	ALBEDO = col;
}
