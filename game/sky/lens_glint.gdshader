// One piece of what the lens does to a bright light, drawn added on top of the picture on a
// rectangle just big enough to hold it:
//   the streak: a long thin blue-white horizontal line with a small oval core, or
//   a ghost: a soft upright oval with a brighter rim, a reflection between the glasses.
shader_type canvas_item;
render_mode unshaded, blend_add;

uniform bool ghost = false;
uniform vec3 tint = vec3(1.0, 0.86, 0.66);
uniform float strength = 0.0;
// The rectangle's size, and how far the streak reaches, in screen heights.
uniform vec2 size = vec2(1.0, 0.16);
uniform float reach = 0.3;

const vec3 STREAK_BLUE = vec3(0.34, 0.56, 1.0);

void fragment() {
	vec2 from = (UV - 0.5) * size;
	vec3 light;
	if (ghost) {
		float d = length((UV - 0.5) * 2.0);
		light = tint * smoothstep(1.0, 0.8, d) * (0.45 + 0.55 * smoothstep(0.35, 0.92, d));
	} else {
		float across = abs(from.y);
		float along = abs(from.x);
		float line = exp(-across * 330.0) * exp(-along / reach) + exp(-across * 80.0) * exp(-along / (reach * 0.35)) * 0.22;
		float core = exp(-length(from * vec2(1.6, 1.0)) * 34.0);
		light = STREAK_BLUE * line + tint * core * 0.3;
		// Down to nothing before the rectangle ends.
		light *= (1.0 - smoothstep(0.35, 0.5, abs(UV.y - 0.5))) * (1.0 - smoothstep(0.3, 0.5, abs(UV.x - 0.5)));
	}
	COLOR = vec4(light * strength, 1.0);
}
