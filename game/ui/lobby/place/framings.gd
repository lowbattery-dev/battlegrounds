extends Object
## Where the camera stands in the boathouse for every page, how soft the hall goes behind, and which
## parts of the picture lie under dark glass so that words stay readable.

## The soldier's place is the middle of the floor; he looks toward the camera (+z), his eyes 1.62 up.
## "shift" moves him right of the middle, as a share of the width. "glass" is up to three panels as
## left, top, width and height of the picture; "shade" darkens the left, right, top and bottom edges.
const PLACES := {
	&"main": {"eye": Vector3(0.0, 1.3, 4.7), "look": Vector3(0.0, 0.98, 0.0), "fov": 30.0, "shift": 0.13,
			"sharp": 0.45, "falloff": 7.0, "blur": 0.0075, "soldier": true, "shade": Vector4(0.8, 0.4, 0.0, 0.25)},
	&"play": {"eye": Vector3(0.0, 1.32, 5.0), "look": Vector3(0.0, 0.95, 0.0), "fov": 30.0, "shift": -0.015,
			"sharp": 0.45, "falloff": 6.0, "blur": 0.0075, "soldier": true, "shade": Vector4(0.45, 0.45, 0.1, 0.5),
			"glass_a": Vector4(0.026, 0.168, 0.247, 0.545), "glass_b": Vector4(0.703, 0.025, 0.278, 0.835)},
	&"kit": {"eye": Vector3(0.0, 1.3, 5.2), "look": Vector3(0.0, 1.02, 0.0), "fov": 28.0, "shift": -0.055,
			"sharp": 0.45, "falloff": 4.0, "blur": 0.0095, "soldier": true, "shade": Vector4(0.6, 0.55, 0.85, 0.3),
			"glass_a": Vector4(0.02, 0.138, 0.249, 0.84), "glass_b": Vector4(0.695, 0.33, 0.285, 0.65)},
	&"settings": {"eye": Vector3(0.6, 1.45, 5.3), "look": Vector3(-0.25, 0.98, 0.0), "fov": 32.0, "shift": 0.24,
			"sharp": 0.45, "falloff": 5.0, "blur": 0.0095, "soldier": true, "shade": Vector4(0.85, 0.2, 0.1, 0.2)},
	&"story": {"eye": Vector3(-6.0, 2.25, 2.75), "look": Vector3(-6.22, 0.86, 1.25), "fov": 40.0, "shift": 0.0,
			"sharp": 0.3, "falloff": 1.4, "blur": 0.007, "soldier": false, "shade": Vector4(0.3, 0.3, 0.3, 0.3)},
	&"rewards": {"eye": Vector3(3.75, 1.75, -2.5), "look": Vector3(4.45, 1.4, -6.45), "fov": 40.0, "shift": 0.0,
			"sharp": 0.9, "falloff": 3.0, "blur": 0.006, "soldier": false, "shade": Vector4(0.6, 0.5, 0.2, 0.3)},
}
