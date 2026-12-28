class_name DrydockHouseFronts
extends Object
## Where things sit on the eight fronts in houses.png. Written by art/horizon/houses.py.

## Width and height in metres of each front.
const SIZES: Array[Vector2] = [Vector2(7.40, 6.30), Vector2(6.60, 5.50), Vector2(7.80, 5.90), Vector2(7.90, 6.70), Vector2(6.20, 4.90), Vector2(7.60, 6.10), Vector2(6.40, 5.80), Vector2(5.40, 5.20)]
## Every sill: left end, height, length.
const SILLS := [
	[Vector3(0.61, 0.86, 1.23), Vector3(5.46, 0.86, 1.23), Vector3(0.61, 3.67, 1.23), Vector3(3.06, 3.67, 1.23), Vector3(5.46, 3.67, 1.23)],
	[Vector3(0.51, 0.77, 1.68), Vector3(4.41, 0.77, 1.68), Vector3(0.71, 3.17, 1.38), Vector3(2.81, 3.17, 0.98), Vector3(4.51, 3.17, 1.38)],
	[Vector3(0.91, 0.86, 1.13), Vector3(5.61, 0.86, 1.13), Vector3(0.91, 3.46, 1.13), Vector3(3.36, 3.46, 1.13), Vector3(5.81, 3.46, 1.13)],
	[Vector3(0.46, 1.02, 1.08), Vector3(1.86, 1.02, 1.08), Vector3(0.46, 3.02, 1.08), Vector3(1.86, 3.02, 1.08), Vector3(6.36, 3.02, 1.08), Vector3(0.46, 4.92, 1.08), Vector3(1.86, 4.92, 1.08), Vector3(3.46, 4.92, 1.08), Vector3(4.96, 4.92, 1.08), Vector3(6.36, 4.92, 1.08)],
	[Vector3(0.51, 0.82, 1.78), Vector3(4.26, 0.82, 1.38), Vector3(0.81, 2.96, 1.18), Vector3(4.21, 2.96, 1.18)],
	[Vector3(0.71, 3.62, 1.18), Vector3(2.51, 3.62, 1.18), Vector3(4.31, 3.62, 1.18), Vector3(5.91, 3.62, 1.08)],
	[Vector3(0.61, 0.92, 1.23), Vector3(4.51, 0.92, 1.23), Vector3(0.61, 3.42, 1.23), Vector3(2.61, 3.42, 1.23), Vector3(4.51, 3.42, 1.23)],
	[Vector3(3.51, 3.21, 0.93)],
]
