extends MapKit
## MapKit for things far off, drawn in as few pieces as can be: one north of the yard, one south of
## it and one to each side, so that what is behind the eye is still left out. Cutting it any finer
## would cost more draws than it saves.


func _batch(group: Group, at: Vector3) -> Batch:
	var part := 0 if at.z < -30.0 else 1 if at.z > 20.0 else 2 if at.x < 0.0 else 3
	chunk = 100000.0
	return super(group, Vector3(part * chunk + 1.0, 0.0, CHUNK_SHIFT + 1.0))
