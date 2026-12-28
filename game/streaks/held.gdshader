// The same paint on a thing held in the hand: drawn with the hands' own view, over the world.
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

#include "res://weapons/viewmodel/view.gdshaderinc"

uniform sampler2D grime : filter_linear_mipmap_anisotropic, repeat_enable;

varying vec3 spot;

void vertex() {
	spot = VERTEX;
	#include "res://weapons/viewmodel/view_vertex.gdshaderinc"
}

void fragment() {
	float wide = texture(grime, spot.xy * 2.3).r;
	float fine = texture(grime, spot.xz * 11.0 + 0.37).r;
	ALBEDO = COLOR.rgb * (0.7 + 0.6 * wide) * (0.85 + 0.3 * fine);
	METALLIC = mix(0.7, 0.03, smoothstep(0.3, 0.8, COLOR.a));
	ROUGHNESS = clamp(mix(0.34, 0.7, COLOR.a) + (fine - 0.5) * 0.4, 0.2, 1.0);
	// The screen of the tablet and the little lamps give their own light (alpha under 0.1).
	EMISSION = COLOR.rgb * step(COLOR.a, 0.1) * 0.4;
}
