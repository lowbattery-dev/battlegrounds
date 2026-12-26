// Bullet holes and scorches: lit like the wall they sit on, drawn just in front of it.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, skip_vertex_transform, specular_schlick_ggx;

uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic;
// The ring of bullet marks: how many there are and which one is written next.
uniform int ring = 96;
uniform int head = 0;

varying float fade;
varying float shine;

// custom: x = atlas tile, y = how much it glints.
void vertex() {
	// The oldest marks fade just before their place is taken.
	fade = INSTANCE_ID < ring ? clamp(float((INSTANCE_ID - head + ring) % ring + 1) / 14.0, 0.0, 1.0) : 1.0;
	shine = INSTANCE_CUSTOM.y;
	float tile = INSTANCE_CUSTOM.x;
	UV = (vec2(mod(tile, 4.0), floor(tile / 4.0)) + UV) / vec2(4.0, 2.0);
	vec3 at = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Moving along the line of sight keeps the mark in place on screen and stops z-fighting,
	// with more margin far away where the depth buffer is coarse.
	float depth = length(at);
	float margin = max(0.004, depth * depth * 0.000006);
	VERTEX = at * (1.0 - margin / max(depth, 0.05));
	NORMAL = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec4 tex = texture(atlas, UV);
	ALBEDO = tex.rgb;
	ALPHA = tex.a * fade;
	ROUGHNESS = mix(0.95, 0.35, shine);
	METALLIC = shine * 0.3;
}
