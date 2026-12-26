// Behind the pause screens: the game, softened and dimmed, darkest on the left where the words
// are. Without blur it only shades the left, so the view stays clear while settings are tried.
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
// 1 on the pause screens, 0 when the settings are opened over the running game.
uniform float softness = 1.0;
// How far across the dark side reaches, as a share of the width.
uniform float reach = 0.55;

void fragment() {
	vec2 step = SCREEN_PIXEL_SIZE * 6.0;
	vec3 soft = textureLod(screen, SCREEN_UV, 2.2).rgb * 0.36;
	soft += textureLod(screen, SCREEN_UV + step, 2.2).rgb * 0.16;
	soft += textureLod(screen, SCREEN_UV - step, 2.2).rgb * 0.16;
	soft += textureLod(screen, SCREEN_UV + step * vec2(1.0, -1.0), 2.2).rgb * 0.16;
	soft += textureLod(screen, SCREEN_UV - step * vec2(1.0, -1.0), 2.2).rgb * 0.16;
	soft = mix(soft, vec3(dot(soft, vec3(0.3, 0.6, 0.1))), 0.35);
	float side = 1.0 - smoothstep(reach * 0.45, reach * 1.35, UV.x);
	vec2 corner = UV - 0.5;
	vec3 ink = vec3(0.018, 0.022, 0.027);
	if (softness > 0.5) {
		float dim = clamp(0.38 + side * 0.48 + dot(corner, corner) * 0.5, 0.0, 0.94);
		COLOR = vec4(mix(soft, ink, dim), 1.0);
	} else {
		COLOR = vec4(ink, side * 0.9);
	}
}
