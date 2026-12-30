class_name Blast
extends Object
## An explosion: the look, the sound, and damage to everyone near who is not behind a wall.

const MASK := 0b100


static func go_off(at: Vector3, data: WeaponData, shooter: Node, world: World3D, already: ShotReport = null) -> void:
	Fx.explosion(at, data.blast_radius, data.id)
	# Its size: nothing for a hand grenade, more for what reaches further.
	Sfx.play_at(&"explosion", at, (data.blast_radius - 6.5) * 2.5)
	var report := already if already else ShotReport.new()
	var ball := SphereShape3D.new()
	ball.radius = data.blast_radius
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = ball
	query.transform.origin = at
	query.collision_mask = MASK
	query.collide_with_areas = true
	query.collide_with_bodies = false
	# Everyone is hurt once, by whichever part of them is nearest and in the open.
	var nearest := {}
	for found: Dictionary in world.direct_space_state.intersect_shape(query, 64):
		var box := found.collider as Hitbox
		if box == null or box.health == null:
			continue
		var middle := box.middle()
		var distance := at.distance_to(middle)
		if nearest.has(box.health) and nearest[box.health][1] <= distance:
			continue
		if _open(at, middle, world):
			nearest[box.health] = [box, distance]
	for health: Health in nearest:
		var box: Hitbox = nearest[health][0]
		var hit := HitInfo.new()
		hit.distance = nearest[health][1]
		hit.damage = data.blast_at(hit.distance)
		hit.position = box.middle()
		hit.direction = (hit.position - at).normalized()
		hit.normal = -hit.direction
		hit.surface = box.surface
		hit.shooter = shooter
		hit.weapon = data
		hit.zone = box.zone
		report.add(health.apply(hit), hit)
	report.tell(shooter)
	# Drums, bottles and panes near it feel it too.
	Hazards.blasted(Fx.get_tree(), at, data.blast_radius, shooter)


static func _open(from: Vector3, to: Vector3, world: World3D) -> bool:
	return world.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1)).is_empty()
