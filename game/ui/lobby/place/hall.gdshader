shader_type spatial;
render_mode unshaded, cull_back;
// Walls, steel, timber, the boat and every object in the boathouse.

#include "res://ui/lobby/place/lit.gdshaderinc"

// The stone walls wear a lifeboat house's paint: whitewash over a dark blue dado with a red line.
uniform bool painted = false;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 colour = texture(albedo_map, UV).rgb * tint;
	vec3 orm = texture(orm_map, UV).rgb;
	float rough = clamp(orm.g * texture(rough_map, UV).r * rough_scale, 0.05, 1.0);
	float mtl = clamp(orm.b * metal, 0.0, 1.0);
	float open = mix(1.0, orm.r, 0.8);
	if (painted) {
		// Worn through to the stone where the wall has been knocked.
		float wear = smoothstep(0.62, 0.78, texture(noise_map, (world.xy + world.zz * vec2(1.0, 0.0)) * 0.21).r);
		float line = step(1.2, world.y) * step(world.y, 1.27);
		vec3 paint = world.y < 1.2 ? vec3(0.035, 0.095, 0.19) : vec3(0.55, 0.54, 0.5);
		paint = mix(paint, vec3(0.3, 0.02, 0.015), line);
		// The joints of the stone still show through the paint.
		float joints = clamp(dot(colour, vec3(3.2)), 0.55, 1.15);
		colour = mix(paint * joints, colour, wear);
		rough = mix(rough * 0.6, rough, wear);
	}
	vec3 stored = from_picture ? texture(light_map, UV2).rgb : COLOR.rgb;
	vec3 light = stored * stored * light_range;
	vec3 eye = CAMERA_POSITION_WORLD;
	vec3 flat_n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 n = bumped(normalize(NORMAL), TANGENT, BINORMAL, UV, INV_VIEW_MATRIX);
	vec3 seen = shade(world, flat_n, n, eye, colour, rough, mtl, open, light);
	seen += dancing(world, flat_n) * (colour * 2.0 + 0.04);
	if (emit > 0.0) {
		seen += texture(glow_map, UV).rgb * tint * emit;
	}
	ALBEDO = film(hazed(seen, world, eye));
}
