class_name SupplyMarker
extends StreakThing
## The smoke marker thrown to say where the crate should come down. Once it lies still it smokes, and
## the helicopter is sent for.

const SPEED := 15.0
const SMOKES := 12.0
const COLOUR := Color(1.0, 0.42, 0.9, 0.8)

var _velocity := Vector3.ZERO
var _resting := false
var _age := 0.0
var _smoke_in := 0.0
var _sent := false


func _init(of: Streaks, caller: Fighter, way: Vector3) -> void:
	super(of, caller)
	var throw := (way + Vector3.UP * 0.22).normalized()
	_velocity = throw * SPEED
	at.origin = caller.eyes() + Vector3(way.x, 0.0, way.z).normalized() * 0.4


func _build() -> void:
	var view := MeshInstance3D.new()
	view.mesh = Gear.whole(&"smoke")
	view.material_override = Gear.model(&"smoke").world_skin()
	body.add_child(view)
	GearSound.at(&"place", at.origin)


func flying() -> bool:
	return false


func _step(delta: float) -> void:
	_age += delta
	if not _resting:
		_velocity.y -= 18.0 * delta
		var step := _velocity * delta
		var found := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at.origin, at.origin + step, 1))
		if found.is_empty():
			at = Transform3D(at.basis.rotated(Vector3.RIGHT, 8.0 * delta).orthonormalized(), at.origin + step)
		else:
			var normal: Vector3 = found.normal
			at.origin = (found.position as Vector3) + normal * 0.05
			_velocity = _velocity.bounce(normal) * 0.35
			Sfx.play_at(&"grenade_bounce", at.origin, -6.0)
			if normal.y > 0.7 and _velocity.length() < 2.0:
				_resting = true
				at.basis = Basis(Vector3.FORWARD, PI * 0.5)
				StreakSound.at(&"smoke_hiss", at.origin, -4.0, 8.0)
		if _age < 6.0 and at.origin.y > -8.0:
			return
		_resting = true
	if not _sent:
		_sent = true
		keeper.add(&"supply", SupplyRun.new(keeper, by, keeper.ground(at.origin)))
	_smoke_in -= delta
	if _smoke_in <= 0.0:
		_smoke_in = 0.09
		for i in 2:
			Fx.puff(at.origin + Vector3.UP * (0.1 + i * 0.7), Vector3(0.5, 2.2, 0.2), randf_range(1.6, 3.2), COLOUR)
	if _age > SMOKES:
		retire()
