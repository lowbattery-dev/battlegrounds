// The map's plan picture, dark where it runs out, a little see-through.
shader_type canvas_item;

void fragment() {
	vec4 ground = texture(TEXTURE, UV);
	bool outside = UV.x < 0.0 || UV.y < 0.0 || UV.x > 1.0 || UV.y > 1.0;
	COLOR = outside ? vec4(0.03, 0.035, 0.04, 0.6) : vec4(ground.rgb * 0.9, 0.86);
}
