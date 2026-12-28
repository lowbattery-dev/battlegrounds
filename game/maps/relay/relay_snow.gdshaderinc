// What snow looks like here, for the ground and for whatever it lies on: the scanned grain of fresh
// snow, laid by the place in the world so that no two patches line up.
uniform sampler2D snow_diff : source_color, filter_linear_mipmap, repeat_enable;
const vec3 SNOW_WHITE = vec3(0.75, 0.76, 0.79);

// About 1 round its middle.
float snow_grain(vec2 place) {
	return 1.0 + (texture(snow_diff, place / 2.3).g - 0.62) * 0.8;
}
