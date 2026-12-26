// Shadows of the clouds on the land. A shader that includes this multiplies its ALBEDO by
// cloud_light(world position). One read of a small picture; nothing when clouds are off.
// The globals are set every frame by sky_dome.gd.

global uniform sampler2D cloud_map : filter_linear_mipmap, repeat_enable;
// xy: how far the pattern has blown, in map widths. z: map widths per metre. w: strength.
global uniform vec4 cloud_shade_at;
// xy: metres towards the sun for each metre up. z: cloud height. w: where cloud begins on the map.
global uniform vec4 cloud_shade_sun;

vec3 cloud_light(vec3 world) {
	if (cloud_shade_at.w <= 0.0) {
		return vec3(1.0);
	}
	// Follow the ray to the sun up to the clouds and see what is there.
	vec2 up_there = world.xz + cloud_shade_sun.xy * (cloud_shade_sun.z - world.y);
	float there = textureLod(cloud_map, up_there * cloud_shade_at.z - cloud_shade_at.xy, 0.0).r;
	float shade = smoothstep(cloud_shade_sun.w - 0.02, cloud_shade_sun.w + 0.2, there) * cloud_shade_at.w;
	// Under a cloud the light is weaker and bluer: only the sky is left.
	return vec3(1.0) - shade * vec3(1.08, 0.98, 0.8);
}
