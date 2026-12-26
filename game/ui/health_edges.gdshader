// The hurt picture over the screen. hurt is 0 at full health and 1 at death; beat is the heart.
shader_type canvas_item;
render_mode unshaded;

// Soft red drops and corner shade, clear in the middle.
uniform sampler2D drops : filter_linear_mipmap, repeat_disable;
uniform float hurt = 0.0;
uniform float beat = 0.0;

void fragment() {
	// A light wound shows only the outermost drops: the picture starts too big and closes in.
	float zoom = mix(1.3, 1.0, smoothstep(0.0, 0.75, hurt)) - beat * 0.035;
	vec4 picture = texture(drops, (UV - 0.5) / zoom + 0.5);
	float alpha = picture.a * smoothstep(0.0, 0.8, hurt) * min(0.8 + 0.2 * hurt + 0.2 * beat, 1.0);
	// Near death the whole view takes on a red cast, thickest away from the middle.
	vec2 p = UV - 0.5;
	float wash = smoothstep(0.55, 1.0, hurt) * (0.1 + dot(p, p) * 0.75) * (1.0 + beat * 0.35);
	vec3 colour = mix(vec3(0.2, 0.0, 0.0), picture.rgb, alpha / max(alpha + wash * (1.0 - alpha), 0.001));
	COLOR = vec4(colour, alpha + wash * (1.0 - alpha));
}
