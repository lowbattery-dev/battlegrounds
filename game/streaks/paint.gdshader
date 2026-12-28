// Worn service paint. The corner colour is the paint with its baked shade and dirt; its alpha says how
// matte it is (1 matte paint or rubber, 0.3 bare worn metal). Grime comes from one noise, laid on from
// three sides so nothing needs unwrapping.
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D grime : filter_linear_mipmap_anisotropic, repeat_enable;

varying vec3 spot;
varying vec3 side;

void vertex() {
	spot = VERTEX;
	side = abs(NORMAL);
}

float blotch(vec3 p, vec3 w) {
	return texture(grime, p.yz).r * w.x + texture(grime, p.xz).r * w.y + texture(grime, p.xy).r * w.z;
}

void fragment() {
	vec3 w = side / (side.x + side.y + side.z);
	float wide = blotch(spot * 0.23, w);
	float fine = blotch(spot * 1.9 + 0.37, w);
	float matte = COLOR.a;
	// The baked shade is deep: lifted here so olive drab reads as paint and not as a black hole.
	vec3 colour = COLOR.rgb * 1.6 * (0.72 + 0.56 * wide) * (0.86 + 0.28 * fine);
	// Chips down to dull metal, only here and there.
	float chip = smoothstep(0.71, 0.76, blotch(spot * 0.9 + 0.11, w) * 0.6 + fine * 0.4) * step(0.55, matte);
	colour = mix(colour, vec3(0.16, 0.15, 0.135), chip * 0.7);
	ALBEDO = colour;
	METALLIC = mix(0.75, 0.05, smoothstep(0.3, 0.8, matte)) + chip * 0.4;
	ROUGHNESS = clamp(mix(0.34, 0.74, matte) + (fine - 0.5) * 0.5, 0.2, 1.0);
	SPECULAR = 0.45;
	// Light thrown back up from the yard: without it a belly against the sky goes black.
	EMISSION = colour * 0.22 * (0.35 + 0.65 * clamp(-(INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y * 0.5 + 0.6, 0.0, 1.0));
}
