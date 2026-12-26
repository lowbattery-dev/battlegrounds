// The player's eyes: blur and doubling from a stun or gas, haze from inside a cloud, a red-grey rim in
// Last Word, and the flash with the picture burnt into it.
shader_type canvas_item;

uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D picture : source_color, filter_linear, hint_default_white;
uniform float white;
uniform float burnt;
uniform float blur;
uniform float gas;
uniform float stand;
uniform float clock;
uniform vec4 haze;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 rim = uv - 0.5;
	float edge = smoothstep(0.15, 0.72, length(rim));
	uv += vec2(sin(clock * 2.3 + uv.y * 7.0), cos(clock * 1.7 + uv.x * 5.0)) * 0.006 * blur;
	vec3 colour = texture(screen, uv).rgb;
	float spread = blur * (0.008 + 0.018 * edge);
	if (spread > 0.0005) {
		vec3 sum = colour;
		for (int i = 0; i < 12; i++) {
			float turn = float(i) * 2.4;
			float out_ = sqrt((float(i) + 0.5) / 12.0);
			sum += texture(screen, uv + vec2(cos(turn), sin(turn) * 1.78) * out_ * spread).rgb;
		}
		colour = sum / 13.0;
		// Seeing double.
		colour = mix(colour, texture(screen, uv + vec2(0.022 * sin(clock * 1.9), 0.006) * blur).rgb, 0.3 * blur);
		colour *= 1.0 - edge * 0.45 * blur;
	}
	colour = mix(colour, colour * vec3(0.82, 1.04, 0.55) + vec3(0.02, 0.03, 0.0), gas * 0.7);
	float drift = sin(uv.x * 9.0 + clock * 0.7 + sin(uv.y * 6.0 - clock * 0.4) * 2.0) * sin(uv.y * 11.0 - clock * 0.5 + sin(uv.x * 7.0) * 1.7);
	colour = mix(colour, haze.rgb * (1.0 + 0.16 * drift), clamp(haze.a * (0.82 + 0.18 * edge) + 0.06 * drift * haze.a, 0.0, 0.97));
	float grey = dot(colour, vec3(0.3, 0.59, 0.11));
	colour = mix(colour, vec3(grey), stand * 0.65);
	colour = mix(colour, vec3(0.28, 0.01, 0.0), stand * edge * 0.3);
	if (burnt > 0.0) {
		vec3 memory = texture(picture, SCREEN_UV).rgb;
		float light = dot(memory, vec3(0.3, 0.59, 0.11));
		// What was last seen, washed to a pale after-image with its shapes turned warm and cold.
		vec3 ghost = mix(vec3(0.34, 0.3, 0.42), vec3(1.0, 0.94, 0.8), smoothstep(0.12, 0.85, light));
		ghost = mix(ghost, memory * 1.2 + 0.2, 0.25);
		colour = mix(colour, ghost, burnt * 0.88);
	}
	colour = mix(colour, vec3(0.97, 0.97, 0.95), white);
	COLOR = vec4(colour, 1.0);
}
