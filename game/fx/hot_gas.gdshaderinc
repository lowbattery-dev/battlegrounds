// The colour of hot gas by how hot it is (0 to 1): deep red, orange, yellow, white, and far
// above white at its hottest so that it burns out the eye.
vec3 hot_gas(float h) {
	vec3 c = mix(vec3(0.0), vec3(0.16, 0.008, 0.0), smoothstep(0.08, 0.3, h));
	c = mix(c, vec3(0.9, 0.11, 0.004), smoothstep(0.3, 0.52, h));
	c = mix(c, vec3(2.3, 0.55, 0.025), smoothstep(0.5, 0.7, h));
	c = mix(c, vec3(3.7, 1.3, 0.11), smoothstep(0.7, 0.86, h));
	return mix(c, vec3(8.0, 5.0, 2.2), smoothstep(0.86, 1.0, h));
}
