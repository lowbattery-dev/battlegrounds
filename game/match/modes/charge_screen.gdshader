// The charge's little display: four seven-segment figures and a colon, lit green on dark glass.
shader_type spatial;
render_mode unshaded, cull_back, fog_disabled;

#include "res://weapons/viewmodel/view.gdshaderinc"

// Drawn with the weapon's field of view, for the one held before your own eyes.
uniform bool held = false;
// Each figure 0 to 9, or -1 for a dash.
uniform ivec4 figures = ivec4(-1);
uniform vec3 lit : source_color = vec3(0.4, 1.0, 0.45);

void vertex() {
	if (held) {
		#include "res://weapons/viewmodel/view_vertex.gdshaderinc"
	}
}

float bar(vec2 p, vec2 a, vec2 b) {
	vec2 way = b - a;
	float along = clamp(dot(p - a, way) / dot(way, way), 0.0, 1.0);
	return 1.0 - smoothstep(0.07, 0.1, length(p - a - way * along));
}

// p runs -0.5..0.5 across and -1..1 down.
float figure(vec2 p, int n) {
	// Which segments each figure lights: top, upper right, lower right, bottom, lower left, upper left, middle.
	const int SHAPES[10] = int[](63, 6, 91, 79, 102, 109, 125, 7, 127, 111);
	int on = n < 0 ? 64 : SHAPES[n];
	vec2 tl = vec2(-0.28, -0.78), tr = vec2(0.28, -0.78), ml = vec2(-0.28, 0.0), mr = vec2(0.28, 0.0), bl = vec2(-0.28, 0.78), br = vec2(0.28, 0.78);
	vec2 ends[14] = vec2[](tl, tr, tr, mr, mr, br, bl, br, ml, bl, tl, ml, ml, mr);
	float glow = 0.0;
	for (int i = 0; i < 7; i++) {
		// Unlit segments show faintly, as on a real one.
		float weight = (on & (1 << i)) != 0 ? 1.0 : 0.07;
		glow = max(glow, weight * bar(p, ends[i * 2], ends[i * 2 + 1]));
	}
	return glow;
}

void fragment() {
	float x = UV.x * 4.7;
	float y = (UV.y - 0.5) * 2.4;
	float glow = 0.0;
	int values[4] = int[](figures.x, figures.y, figures.z, figures.w);
	float starts[4] = float[](0.55, 1.55, 3.15, 4.15);
	for (int i = 0; i < 4; i++) {
		glow = max(glow, figure(vec2(x - starts[i], y), values[i]));
	}
	for (float dot_y = -0.35; dot_y < 0.4; dot_y += 0.7) {
		glow = max(glow, 1.0 - smoothstep(0.07, 0.11, length(vec2(x - 2.35, y - dot_y))));
	}
	ALBEDO = mix(vec3(0.004, 0.012, 0.006), lit, glow);
}
