// Red, darkening screen edges with specks. hurt is 0 at full health and 1 at death.
shader_type canvas_item;
render_mode unshaded;

// Red channel: speck shape. Green channel: how hurt you must be before that speck shows.
uniform sampler2D specks : filter_linear, repeat_disable;
uniform float hurt = 0.0;
uniform float beat = 0.0;

void fragment() {
	vec2 p = (UV - 0.5) * vec2(1.7, 1.85);
	float edge = dot(p, p);
	float strength = min(hurt + beat * 0.12, 1.0);
	float shown = smoothstep(0.02, 0.2, hurt);
	float reach = mix(1.15, 0.2, strength);
	float ring = smoothstep(reach, reach + 1.0, edge);
	vec3 colour = mix(vec3(0.5, 0.02, 0.0), vec3(0.1, 0.0, 0.0), smoothstep(0.55, 1.4, edge * strength));
	// Near death the whole view turns red.
	float wash = smoothstep(0.6, 1.0, strength) * 0.16;
	float alpha = max(ring * mix(0.35, 0.92, strength), wash) * shown;
	vec2 speck = texture(specks, UV).rg;
	float dots = speck.r * smoothstep(speck.g, speck.g + 0.1, hurt) * 0.85;
	colour = mix(colour, vec3(0.33, 0.0, 0.0), dots);
	alpha = dots + alpha * (1.0 - dots);
	COLOR = vec4(colour, alpha);
}
