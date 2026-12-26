// The last pass over the picture, under the screen display: contrast with a gentle
// S-curve, warm lights against cool shade, a soft dark edge, fine moving grain, and while
// aiming a blur of the lower part and the outer edges, so the rear of the gun goes soft
// and the middle stays sharp. One read of the screen (five while aiming, in the blurred part).
shader_type canvas_item;
render_mode unshaded, blend_disabled;

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform float aim = 0.0;
uniform float contrast = 1.03;
uniform float curve = 0.1;
uniform float saturation = 0.93;
uniform vec3 shadow_tint = vec3(0.98, 1.0, 1.025);
uniform vec3 light_tint = vec3(1.008, 1.0, 0.988);
uniform float lift = 0.026;
uniform float vignette = 0.17;
uniform float grain = 0.018;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 from = (uv - 0.5) * vec2(1.0 / (SCREEN_PIXEL_SIZE.x / SCREEN_PIXEL_SIZE.y), 1.0);
	float blur = 0.0;
	if (aim > 0.01) {
		// Below the sights, and far out at the sides.
		float low = smoothstep(0.62, 0.86, uv.y);
		float out_far = smoothstep(0.5, 0.82, length(from));
		blur = aim * max(low, out_far * 0.8);
	}
	vec3 col;
	if (blur > 0.02) {
		// Four taps turned off the pixel grid; no mipmaps, which would cost a copy every frame.
		vec2 step = SCREEN_PIXEL_SIZE * blur * 3.6;
		col = (textureLod(screen, uv + step * vec2(1.0, 0.4), 0.0).rgb + textureLod(screen, uv + step * vec2(-0.4, 1.0), 0.0).rgb
				+ textureLod(screen, uv + step * vec2(-1.0, -0.4), 0.0).rgb + textureLod(screen, uv + step * vec2(0.4, -1.0), 0.0).rgb) * 0.25;
	} else {
		col = textureLod(screen, uv, 0.0).rgb;
	}

	col = (col - 0.45) * contrast + 0.45;
	col = clamp(col, 0.0, 1.0);
	col = mix(col, col * col * (3.0 - 2.0 * col), curve);
	float light = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(vec3(light), col, saturation);
	col *= mix(shadow_tint, light_tint, smoothstep(0.12, 0.72, light));
	col += lift * (1.0 - light);
	col *= 1.0 - vignette * smoothstep(0.35, 1.0, length(from));
	float noise = fract(sin(dot(FRAGCOORD.xy + fract(TIME * 7.13) * 311.0, vec2(12.9898, 78.233))) * 43758.5453);
	col += (noise - 0.5) * grain * (1.0 - light * 0.6);
	COLOR = vec4(col, 1.0);
}
