// Shadows of the clouds on far land. A shader that includes this multiplies its ALBEDO by
// cloud_light(world position). Near the middle of a map nothing happens here: there the sun
// light itself is dimmed (map_atmosphere.gd), so that whatever is under a roof or already in
// shade is left alone. Cloud shadows are hundreds of metres across, so over a playing area
// one value is the truth anyway; it is the hills and the sea that show them moving.
// One read of a small picture, and none near the middle or with clouds off.
// The globals are set every frame by sky_dome.gd.

global uniform sampler2D cloud_map : filter_linear_mipmap, repeat_enable;
// xy: how far the pattern has blown, in map widths. z: map widths per metre. w: strength.
global uniform vec4 cloud_shade_at;
// xy: metres towards the sun for each metre up. z: cloud height. w: where cloud begins on the map.
global uniform vec4 cloud_shade_sun;

// From how far out from the middle of the map the land is shaded here (metres).
const float SHADE_FROM = 70.0;
const float SHADE_FULL = 150.0;

vec3 cloud_light(vec3 world) {
	float far = smoothstep(SHADE_FROM, SHADE_FULL, length(world.xz));
	if (cloud_shade_at.w <= 0.0 || far <= 0.0) {
		return vec3(1.0);
	}
	// Follow the ray to the sun up to the clouds and see what is there.
	vec2 up_there = world.xz + cloud_shade_sun.xy * (cloud_shade_sun.z - world.y);
	float there = textureLod(cloud_map, up_there * cloud_shade_at.z - cloud_shade_at.xy, 0.0).r;
	float shade = smoothstep(cloud_shade_sun.w - 0.02, cloud_shade_sun.w + 0.2, there) * cloud_shade_at.w * far;
	// Under a cloud the light is weaker and bluer: only the sky is left.
	return vec3(1.0) - shade * vec3(1.08, 0.98, 0.8);
}
