// Relay's walls and things, in winter: each surface's own photograph and relief, the baked light, and
// snow on whatever faces the open sky. Kept light: at most five texture reads for a pixel, no loops.
shader_type spatial;
render_mode diffuse_lambert;

#include "res://maps/relay/relay_snow.gdshaderinc"

// The kit's number for plain snow (relay_light.gd); layers from 26 on are Drydock's yard surfaces.
const int SNOW = 38;
const int GLASS = 36;

uniform sampler2DArray albedo_maps : filter_linear_mipmap, repeat_enable;
uniform sampler2DArray normal_maps : filter_linear_mipmap, repeat_enable;
uniform sampler2DArray yard_albedo : filter_linear_mipmap, repeat_enable;
uniform sampler2DArray yard_normal : filter_linear_mipmap, repeat_enable;
uniform float yard_scale[12];
uniform float metal_of[38];
uniform sampler2D noise_map : filter_linear_mipmap, repeat_enable;
uniform sampler3D light_volume : filter_linear, repeat_disable;
uniform vec3 light_from;
uniform vec3 light_span;
// The light of the shade out of doors and under a roof, and how strong the baked lamps are.
uniform vec3 fill_open = vec3(0.37, 0.42, 0.56);
uniform vec3 fill_in = vec3(0.62, 0.52, 0.45);
uniform float lamp_power = 2.6;

// Layer, height of the top of the thing, height of its foot, what the face is (1 bevelled edge).
varying flat vec4 info;
varying vec3 spot;
varying vec3 facing;

void vertex() {
	info = CUSTOM0;
	spot = VERTEX;
	facing = NORMAL;
}

void fragment() {
	int kind = int(info.x + 0.5);
	vec4 patches = texture(noise_map, spot.xz * 0.041 + spot.y * vec2(0.029, 0.047));
	vec4 baked = texture(light_volume, (spot + facing * 0.32 - light_from) / light_span);
	float skyward = smoothstep(0.3, 0.65, baked.a);
	float upright = 1.0 - abs(facing.y);
	float foot = (1.0 - smoothstep(0.02, 0.55, max(spot.y - info.z, 0.0) + (patches.a - 0.5) * 0.5)) * upright;
	// Snow caps what is level, is splashed up the foot of walls and rimes the windward faces.
	float white = max(smoothstep(0.5, 0.78, facing.y + (patches.a - 0.5) * 0.55),
			max(foot * smoothstep(0.35, 0.6, patches.g) * 0.75, upright * smoothstep(0.6, 0.85, patches.b) * 0.2)) * skyward;
	if (kind == SNOW) {
		white = 1.0;
	}

	vec3 col = vec3(0.6);
	float rough = 0.85;
	float metal = 0.0;
	vec4 bump = vec4(0.5, 0.5, 1.0, 0.5);
	if (white < 0.97) {
		vec4 near;
		if (kind >= 26) {
			vec3 at = vec3(UV * yard_scale[kind - 26], float(kind - 26));
			near = texture(yard_albedo, at);
			bump = texture(yard_normal, at);
		} else {
			near = texture(albedo_maps, vec3(UV, info.x));
			bump = texture(normal_maps, vec3(UV, info.x));
		}
		vec3 detail = near.rgb * 2.0;
		col = COLOR.rgb * detail * (0.84 + patches.r * 0.32);
		col *= mix(vec3(1.025, 1.0, 0.965), vec3(0.965, 1.0, 1.03), patches.g);
		// Grime running down from top edges, dirt at the foot.
		float below = max(info.y - spot.y, 0.0);
		col *= 1.0 - smoothstep(0.45, 0.8, patches.b) * (1.0 - smoothstep(0.02, 1.5, below)) * upright * 0.34;
		col = mix(col, vec3(0.34, 0.33, 0.33) * detail.g, foot * 0.4);
		rough = near.a * (0.8 + patches.g * 0.45);
		metal = metal_of[kind];
		if (metal > 0.1 && kind != GLASS) {
			float rust = smoothstep(0.6, 0.72, patches.a * 0.7 + foot * 0.25);
			col = mix(col, vec3(0.34, 0.19, 0.11) * (0.4 + detail.g * 0.6), rust * 0.8);
			metal *= 1.0 - rust;
			rough = mix(rough * 0.85, 0.9, rust);
		}
		if (info.w > 0.5) {
			col *= 1.0 + smoothstep(0.52, 0.64, patches.a) * 0.4;
		}
	}
	if (kind == 26 && white < 0.5) {
		// Snow driven into the joints of the brick.
		col = mix(col, SNOW_WHITE * 0.8, (1.0 - smoothstep(0.5, 0.92, bump.b)) * skyward * upright * smoothstep(0.3, 0.7, patches.a) * 0.7);
	}
	if (white > 0.02) {
		col = mix(col, SNOW_WHITE * snow_grain(spot.xz + spot.y * vec2(0.7, 0.45)), white);
		rough = mix(rough, 0.85, white);
		metal *= 1.0 - white;
		bump = mix(bump, vec4(0.5, 0.5, 1.0, 0.5), white * 0.8);
	}

	ALBEDO = col * col;
	ROUGHNESS = clamp(rough, 0.3, 1.0);
	SPECULAR = 0.3;
	float open = smoothstep(0.2, 0.7, baked.a);
	// No mirrored sky in this renderer's shade: metal that is too metallic turns black.
	METALLIC = metal * mix(0.2, 0.45, open);
	// The open sky lights the shade; under a roof a warm bounce keeps men and walls readable.
	vec3 fill = mix(fill_in, fill_open, smoothstep(0.08, 0.65, baked.a));
	EMISSION = ALBEDO * (baked.rgb * 2.0 * lamp_power + fill);
	AO = bump.b * mix(0.5, 1.0, smoothstep(0.0, 0.75, baked.a));
	AO_LIGHT_AFFECT = 0.5;
	NORMAL_MAP = vec3(bump.a, bump.g, 1.0);
	NORMAL_MAP_DEPTH = kind >= 26 ? 1.5 : 1.15;
}
