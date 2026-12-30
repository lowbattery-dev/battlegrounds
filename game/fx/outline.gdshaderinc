// Each effect card is cut to what is drawn on the cell it shows: empty corners would be painted for
// nothing, and see-through paint over see-through paint is what makes smoke slow. The measures come
// from fx/outline.gd; the card (Outline.card) has eight corners, numbered in VERTEX.x.

uniform sampler2D outlines : filter_nearest, repeat_disable;

// How far cell a or cell b reaches in direction k (0 to 7, every eighth of a turn, x right, y down).
float card_reach(int k, int a, int b) {
	ivec2 spot = ivec2((k & 7) >> 2, 0);
	float found = max(texelFetch(outlines, ivec2(spot.x, a), 0)[k & 3], texelFetch(outlines, ivec2(spot.x, b), 0)[k & 3]);
	return found * 1.5 - 0.75;
}

// Where a corner of the card stands, -0.5 to 0.5 of the cell, y down. cells a and b are both shown
// (one fading into the next); mirrored shows them left to right; nothing is painted farther from
// the middle than "round_".
vec2 outline_corner(int corner, int a, int b, bool mirrored, float round_) {
	// One of the two sides meeting here is straight (even), the other slanting (odd).
	int odd = corner | 1;
	ivec3 at = ivec3(odd - 1, odd, odd + 1);
	ivec3 from = mirrored ? (ivec3(12) - at) & ivec3(7) : at & ivec3(7);
	vec3 h = vec3(card_reach(from.x, a, b), card_reach(from.y, a, b), card_reach(from.z, a, b));
	h.xz = min(h.xz, vec2(min(0.5, round_)));
	// A slanting side never passes outside the square's corner.
	h.y = min(h.y, min(round_, (h.x + h.z) * 0.70710678));
	float first = (corner & 1) == 0 ? h.x : h.y;
	float second = (corner & 1) == 0 ? h.y : h.z;
	float turn = float(corner) * 0.78539816;
	vec2 d = vec2(cos(turn), sin(turn));
	vec2 e = vec2(cos(turn + 0.78539816), sin(turn + 0.78539816));
	// Where the two sides cross.
	return vec2(first * e.y - d.y * second, d.x * second - first * e.x) * 1.41421356;
}
