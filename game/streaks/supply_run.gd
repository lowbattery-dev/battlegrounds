class_name SupplyRun
extends Helicopter
## The helicopter on an errand: it flies straight over the smoke, lets the crate go, and leaves.

var over := Vector3.ZERO
var dropped := false


func _init(of: Streaks, caller: Fighter, mark: Vector3) -> void:
	super(of, caller)
	over = mark


## From far out on a straight line over the mark.
func _start() -> void:
	var angle := randf() * TAU
	var ahead := Vector3(cos(angle), 0.0, sin(angle))
	var from := over - ahead * 110.0 + Vector3.UP * 24.0
	from.y = HEIGHT + 4.0
	velocity = ahead * RUSH
	at = Transform3D(Basis.looking_at(ahead), from)


func _step(delta: float) -> void:
	if flight == Flight.COMING:
		var to := Vector3(over.x - at.origin.x, 0.0, over.z - at.origin.z)
		var far := to.length()
		var ahead := Vector3(velocity.x, 0.0, velocity.z).normalized()
		if not dropped and (far < 1.5 or far < 9.0 and to.dot(ahead) < 0.0):
			dropped = true
			keeper.add(&"crate", SupplyCrate.new(keeper, by, at.origin + Vector3.DOWN * 0.5, over))
			flight = Flight.LEAVING
		else:
			_fly(delta, Vector3(over.x, HEIGHT - 2.0, over.z), clampf(far * 0.45, 4.0, RUSH))
		_hull.global_transform = at
		extra = 1.0 - health.current / health.maximum
		return
	super(delta)


func threatens() -> bool:
	return false
