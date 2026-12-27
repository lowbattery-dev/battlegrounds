// The glass of a sight. The mark is drawn where the eye looks along the sight's own axis, as if it lay
// far off: move the eye or the gun and it stays on what the gun points at.
shader_type spatial;
render_mode unshaded, cull_disabled, blend_premul_alpha, depth_draw_never, fog_disabled, shadows_disabled;

#include "res://weapons/viewmodel/view.gdshaderinc"

// 0 red dot, 1 holographic ring, 2 reflex chevron, 3 the 2x horseshoe, 4 the 3x cross.
uniform int mark = 0;
uniform bool round_window = false;

varying vec3 forward;

void vertex() {
	forward = mat3(MODELVIEW_MATRIX) * vec3(0.0, 0.0, -1.0);
	#include "res://weapons/viewmodel/view_vertex.gdshaderinc"
}

// How lit this point is by a line from a to b, "half" wide. All in radians round the axis.
float stroke(vec2 at, vec2 a, vec2 b, float half_width, float soft) {
	vec2 along = b - a;
	float t = clamp(dot(at - a, along) / dot(along, along), 0.0, 1.0);
	return 1.0 - smoothstep(half_width - soft, half_width + soft, length(at - a - along * t));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float edge = round_window ? length(p) : max(abs(p.x), abs(p.y));
	if (edge > 1.0) {
		discard;
	}
	// Where this line of sight points, in radians right and up of the sight's axis.
	vec2 at = (normalize(VERTEX) - normalize(forward)).xy;
	float off = length(cross(normalize(VERTEX), normalize(forward)));
	float soft = max(fwidth(off) * 0.7, 0.0002);
	float dot_size = mark == 0 ? 0.0036 : (mark == 1 ? 0.0017 : 0.0022);
	float lit = 0.0;
	float black = 0.0;
	vec3 glow = vec3(1.0, 0.05, 0.02);
	if (mark == 0) {
		lit = 1.0 - smoothstep(dot_size - soft, dot_size + soft, off);
		lit = max(lit, 0.3 * exp(-off * off / 0.00009));
	} else if (mark == 1) {
		lit = 1.0 - smoothstep(dot_size - soft, dot_size + soft, off);
		lit = max(lit, 1.0 - smoothstep(0.0009, 0.0009 + soft * 1.6, abs(off - 0.0190)));
		// Four short ticks across the ring.
		for (int i = 0; i < 4; i++) {
			vec2 way = i < 2 ? vec2(float(i * 2 - 1), 0.0) : vec2(0.0, float(i * 2 - 5));
			lit = max(lit, stroke(at, way * 0.0165, way * 0.0245, 0.0008, soft));
		}
	} else if (mark == 2) {
		// An orange arrow head whose tip is the point of aim.
		glow = vec3(1.0, 0.13, 0.01);
		lit = stroke(at, vec2(0.0), vec2(-0.0095, -0.0105), 0.0022, soft);
		lit = max(lit, stroke(at, vec2(0.0), vec2(0.0095, -0.0105), 0.0022, soft));
	} else if (mark == 3) {
		lit = 1.0 - smoothstep(dot_size - soft, dot_size + soft, off);
		// A ring open at the bottom, and a post for the drop of the bullet.
		float ring = 1.0 - smoothstep(0.0013, 0.0013 + soft * 1.5, abs(off - 0.0230));
		lit = max(lit, ring * step(-0.013, at.y));
		black = stroke(at, vec2(0.0, -0.028), vec2(0.0, -0.085), 0.0009, soft);
		for (int i = 1; i < 4; i++) {
			float y = -0.028 - 0.016 * float(i);
			black = max(black, stroke(at, vec2(-0.008 + 0.0014 * float(i), y), vec2(0.008 - 0.0014 * float(i), y), 0.0007, soft));
		}
	} else {
		lit = stroke(at, vec2(0.0), vec2(-0.0075, -0.0090), 0.0012, soft);
		lit = max(lit, stroke(at, vec2(0.0), vec2(0.0075, -0.0090), 0.0012, soft));
		// Fine lines out from the middle, thick bars at the sides and below.
		black = stroke(at, vec2(-0.085, 0.0), vec2(-0.016, 0.0), 0.0007, soft);
		black = max(black, stroke(at, vec2(0.016, 0.0), vec2(0.085, 0.0), 0.0007, soft));
		black = max(black, stroke(at, vec2(0.0, -0.016), vec2(0.0, -0.085), 0.0007, soft));
		black = max(black, stroke(at, vec2(-0.20, 0.0), vec2(-0.085, 0.0), 0.0028, soft));
		black = max(black, stroke(at, vec2(0.085, 0.0), vec2(0.20, 0.0), 0.0028, soft));
		black = max(black, stroke(at, vec2(0.0, -0.085), vec2(0.0, -0.20), 0.0028, soft));
		for (int i = 1; i < 4; i++) {
			float y = -0.016 * float(i) - 0.012;
			black = max(black, stroke(at, vec2(-0.006, y), vec2(0.006, y), 0.0006, soft));
		}
	}
	// Coated glass: a faint blue-green cast, brighter at the rim, and the sky caught across its top.
	float rim = smoothstep(0.7, 1.0, edge);
	vec2 glare = p - vec2(-0.45, 0.5);
	float shine = exp(-dot(glare, glare) * 5.0) * 0.07;
	float sky = smoothstep(0.35, 0.95, p.y + 0.18 * p.x * p.x) * (1.0 - smoothstep(0.82, 1.0, edge)) * 0.055;
	float cover = 0.035 + rim * 0.13 + shine + sky;
	vec3 tint = mix(vec3(0.10, 0.22, 0.24), vec3(0.62, 0.74, 0.86), shine * 8.0 + rim * 0.2 + sky * 12.0);
	vec3 colour = tint * cover;
	if (mark >= 3) {
		// The shadow round the edge of a magnifying tube.
		float shade = smoothstep(0.6, 0.97, edge);
		colour *= 1.0 - shade;
		cover = max(cover, shade * 0.97);
	}
	colour = colour * (1.0 - black) + vec3(0.008) * black;
	cover = max(cover, black * 0.95);
	ALBEDO = colour * (1.0 - min(lit, 1.0)) + glow * lit * 2.2;
	ALPHA = max(cover, lit);
}
