shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// A person from the library: one picture for colour and normal, one for how shut in (red), how rough
// (green) and where there is woven cloth (blue). Close up a fine weave is laid over the cloth.

uniform sampler2D colour_map : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D orm_map : filter_linear_mipmap_anisotropic;
uniform sampler2D weave_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float weave = 0.0;
uniform float weave_tiles = 48.0;
// A thin light round the edges lifts a soldier off a dark wall.
uniform float rim = 0.1;
// Below 1 he is coming or going, in a fine grain.
uniform float present = 1.0;

void fragment() {
	if (present < 1.0 && fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) >= present) {
		discard;
	}
	vec3 orm = texture(orm_map, UV).rgb;
	vec4 painted = texture(colour_map, UV);
	// The gaps between hairs.
	if (painted.a < 0.4) {
		discard;
	}
	vec3 base = painted.rgb;
	vec3 flat_normal = texture(normal_map, UV).rgb;
	if (weave > 0.0) {
		vec3 fine = texture(weave_map, UV * weave_tiles).rgb;
		float much = orm.b * weave;
		flat_normal.xy = clamp(flat_normal.xy + (fine.xy - 0.5) * much, 0.0, 1.0);
		base *= 1.0 + (fine.x + fine.y - 1.0) * much * 0.5;
	}
	ALBEDO = base;
	NORMAL_MAP = flat_normal;
	AO = orm.r;
	AO_LIGHT_AFFECT = 0.35;
	ROUGHNESS = orm.g;
	SPECULAR = 0.45;
	RIM = rim * orm.r;
	RIM_TINT = 0.55;
}
