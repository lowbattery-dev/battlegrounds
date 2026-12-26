// The window of a red dot or reflex sight. The mark is drawn where the eye looks along the sight's own
// axis, as if it lay far off: move the eye or the gun and it stays on what the gun points at.
shader_type spatial;
render_mode unshaded, cull_disabled, blend_premul_alpha, depth_draw_never, fog_disabled, shadows_disabled;

#include "res://weapons/viewmodel/view.gdshaderinc"

// 0 a dot, 1 a ring with a dot.
uniform int mark = 0;
uniform bool round_window = false;

varying vec3 forward;

void vertex() {
	forward = mat3(MODELVIEW_MATRIX) * vec3(0.0, 0.0, -1.0);
	#include "res://weapons/viewmodel/view_vertex.gdshaderinc"
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float edge = round_window ? length(p) : max(abs(p.x), abs(p.y));
	if (edge > 1.0) {
		discard;
	}
	// The angle between this line of sight and the sight's axis, in radians.
	float off = length(cross(normalize(VERTEX), normalize(forward)));
	float soft = fwidth(off) * 0.8;
	float lit;
	if (mark == 0) {
		lit = 1.0 - smoothstep(0.0038 - soft, 0.0038 + soft, off);
		lit = max(lit, 0.3 * exp(-off * off / 0.00009));
	} else {
		lit = 1.0 - smoothstep(0.0018 - soft, 0.0018 + soft, off);
		lit = max(lit, 1.0 - smoothstep(0.0009, 0.0009 + soft * 1.6, abs(off - 0.0190)));
		// Four short ticks outside the ring.
		vec3 way = normalize(VERTEX) - normalize(forward);
		if (min(abs(way.x), abs(way.y)) < 0.0009 && off > 0.019 && off < 0.026) {
			lit = 1.0;
		}
	}
	// Coated glass: a faint blue-green cast, brighter at the rim, with one soft glare.
	float rim = smoothstep(0.7, 1.0, edge);
	vec2 glare = p - vec2(-0.45, 0.5);
	float shine = exp(-dot(glare, glare) * 5.0) * 0.07;
	float cover = 0.045 + rim * 0.16 + shine;
	vec3 tint = mix(vec3(0.10, 0.22, 0.24), vec3(0.55, 0.72, 0.78), shine * 8.0 + rim * 0.2);
	ALBEDO = tint * cover + vec3(1.0, 0.05, 0.02) * lit * 2.2;
	ALPHA = max(cover, lit);
}
