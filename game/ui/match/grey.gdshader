// The picture drained of colour while the match has not begun.
shader_type canvas_item;

uniform sampler2D screen : hint_screen_texture, filter_nearest;
uniform float amount = 1.0;

void fragment() {
	vec3 seen = texture(screen, SCREEN_UV).rgb;
	float light = dot(seen, vec3(0.299, 0.587, 0.114));
	COLOR = vec4(mix(seen, vec3(light) * 0.92, amount), 1.0);
}
