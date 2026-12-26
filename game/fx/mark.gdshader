// Bullet holes and scorches: lit like the wall they sit on, with their own shape in the
// normals, drawn just in front of it.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, skip_vertex_transform, specular_schlick_ggx;

uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
// Red and green: the normal. Blue: bare metal.
uniform sampler2D normals : filter_linear_mipmap_anisotropic, repeat_disable;
// The ring of bullet marks: how many there are and which one is written next.
uniform int ring = 96;
uniform int head = 0;

varying float fade;

// custom: x = which picture; 64 and up are the big scorches.
void vertex() {
	// The oldest marks fade just before their place is taken.
	fade = INSTANCE_ID < ring ? clamp(float((INSTANCE_ID - head + ring) % ring + 1) / 14.0, 0.0, 1.0) : 1.0;
	float tile = INSTANCE_CUSTOM.x;
	if (tile >= 64.0) {
		UV = vec2((tile - 64.0 + UV.x) * 0.25, 0.5 + UV.y * 0.25);
	} else {
		UV = (vec2(mod(tile, 8.0), floor(tile / 8.0)) + UV) / 8.0;
	}
	vec3 at = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Moving along the line of sight keeps the mark in place on screen and stops z-fighting,
	// with more margin far away where the depth buffer is coarse.
	float depth = length(at);
	float margin = max(0.004, depth * depth * 0.000006);
	VERTEX = at * (1.0 - margin / max(depth, 0.05));
	NORMAL = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	TANGENT = normalize((MODELVIEW_MATRIX * vec4(TANGENT, 0.0)).xyz);
	BINORMAL = normalize((MODELVIEW_MATRIX * vec4(BINORMAL, 0.0)).xyz);
}

void fragment() {
	vec4 tex = texture(atlas, UV);
	vec3 data = texture(normals, UV).rgb;
	ALBEDO = tex.rgb;
	ALPHA = tex.a * fade;
	NORMAL_MAP = vec3(data.rg, 1.0);
	NORMAL_MAP_DEPTH = 1.6;
	ROUGHNESS = mix(0.95, 0.38, data.b);
	METALLIC = data.b * 0.45;
}
