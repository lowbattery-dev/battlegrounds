class_name Thrown
extends Projectile
## A grenade or an axe out of someone's hand. It bounces, sticks or bites, and when its time is up does
## what it was made for.

const AXE_SPIN := 17.0
const PICK_UP := 1.3
## An axe in a wall can be pulled out from this far below it.
const STRETCH := 2.8
## It shows this long after leaving the hand: until then the hand on the screen still holds it.
const LEAVES := 0.05
const AXE_LIES := 40.0

var id: StringName = &"frag"
## Set on the axe once it has stopped and can be taken back.
var lies: bool = false
var _view: MeshInstance3D


func arm(of: StringName, by: CollisionObject3D, from: Vector3, way: Vector3, ignore: Array[RID]) -> void:
	id = of
	setup(Gear.data(of), by, from, way, ignore)
	_spin = Vector3(9.0, 3.0, 5.0) if of != &"axe" else Vector3.ZERO


## Seconds since it left the hand.
func flying_for() -> float:
	return _age


func _show() -> void:
	_view = MeshInstance3D.new()
	_view.mesh = Gear.whole(id)
	_view.material_override = Gear.model(id).world_skin()
	add_child(_view)


func _physics_process(delta: float) -> void:
	_age += delta
	_view.visible = lies or _age > LEAVES
	if lies:
		_wait_to_be_taken()
		return
	if _spent:
		return
	# The sticky one and the frag count from the hand, the sticky one again once it holds.
	if fuse > 0.0:
		fuse -= delta
		if fuse <= 0.0:
			_go_off()
			return
	if _stuck_to or _resting:
		if _stuck_to:
			_stay(delta)
		if id == &"sticky":
			_beep -= delta
			if _beep <= 0.0:
				_beep = maxf(fuse * 0.22, 0.09)
				GearSound.at(&"sticky_beep", global_position)
		return
	if _age > LIFE:
		queue_free()
		return
	velocity.y -= GRAVITY * data.shot_drop * delta
	if id == &"axe":
		_face(velocity)
		_view.rotate_object_local(Vector3.RIGHT, -AXE_SPIN * _age)
	else:
		rotate_object_local(_spin.normalized(), _spin.length() * delta)
	_go(delta)


func _go(delta: float) -> void:
	var step := velocity * delta
	var query := PhysicsRayQueryParameters3D.create(global_position, global_position + step, MASK)
	query.collide_with_areas = true
	query.exclude = _ignore
	var found := get_world_3d().direct_space_state.intersect_ray(query)
	if found.is_empty():
		global_position += step
		_flown += step.length()
		return
	# Through a pane, which does not survive it.
	if found.collider.has_meta(&"glass"):
		(found.collider.get_meta(&"glass") as Node).call(&"shatter", velocity * 0.25)
		global_position += step
		return
	global_position = found.position + found.normal * 0.03
	match id:
		&"sticky":
			_hold_on(found)
			fuse = Gear.THROWN.sticky.fuse
		&"axe":
			_bite(found)
		_:
			_bounce(found)


func _hold_on(found: Dictionary) -> void:
	_resting = true
	_stick(found)
	GearSound.at(&"sticky_hit", global_position)


## Into whoever or whatever it meets, and there to be taken back.
func _bite(found: Dictionary) -> void:
	_view.rotation = Vector3(-0.5, 0.0, 0.0)
	var box := found.collider as Hitbox
	if box:
		_strike(found).tell(shooter)
		GearSound.at(&"axe_body", global_position)
		# It drops beside the body.
		var floor_under := get_world_3d().direct_space_state.intersect_ray(
				PhysicsRayQueryParameters3D.create(global_position, global_position + Vector3.DOWN * 3.0, 1))
		global_position = floor_under.get("position", global_position) + Vector3.UP * 0.05
		_view.rotation = Vector3(0.0, 0.0, PI * 0.5)
	else:
		GearSound.at(&"axe_wood" if Surface.of(found.collider) == &"wood" else &"axe_stone", global_position)
		Fx.impact(found.position, found.normal, Surface.of(found.collider), velocity.normalized(), found.collider)
	velocity = Vector3.ZERO
	lies = true
	_age = 0.0


func _wait_to_be_taken() -> void:
	if _age > AXE_LIES:
		queue_free()
		return
	if _age < 0.4:
		return
	for who: Fighter in get_tree().get_nodes_in_group(&"fighters"):
		var off := global_position - who.global_position
		var beside := Vector2(off.x, off.z).length() < PICK_UP and off.y > -0.6 and off.y < STRETCH
		if beside and not who.down and who.gear.take_axe():
			GearSound.at(&"pick_up", global_position)
			queue_free()
			return


func _go_off() -> void:
	var at := global_position
	var by := shooter as Fighter if is_instance_valid(shooter) else null
	match id:
		&"frag", &"sticky":
			_explode(at, null)
			return
		&"flash", &"stun":
			_burst(at, by)
		&"smoke", &"gas":
			GearCloud.make(get_parent(), at, id, by)
		&"decoy":
			Decoy.make(get_parent(), at, by)
	queue_free()


## A flash or a stun: everyone near with nothing solid between, except the thrower's own side.
func _burst(at: Vector3, by: Fighter) -> void:
	var reach := 15.0 if id == &"flash" else 9.0
	GearSound.at(&"flash_bang" if id == &"flash" else &"stun_bang", at, 4.0, 14.0)
	Fx.explosion(at, 1.1, id)
	# The white heart of it, gone in a blink.
	var wide := 4.5 if id == &"flash" else 2.6
	Fx.puffs.emit(Fx.now, at + Vector3.UP * 0.2, Vector3.ZERO, 0.14, 0.0, 0.05, wide * 0.6, wide, Color(1.0, 0.95, 0.85, 1.0), Color(preload("res://fx/textures.gd").GLOW, 0.0, 0.0, 1.5))
	var space := get_world_3d().direct_space_state
	for who: Fighter in get_tree().get_nodes_in_group(&"fighters"):
		if who.down or (who != by and Teams.friends(who, by)):
			continue
		var eye := who.eyes()
		var far := eye.distance_to(at)
		if far > reach or not space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.1, eye, 1)).is_empty():
			continue
		var near := clampf(1.3 - far / reach, 0.3, 1.0)
		if id == &"stun":
			who.gear.effects.stun(near)
		else:
			var facing := (-who.view().basis.z).dot((at - eye).normalized())
			# Turned away in time, it only dazzles.
			who.gear.effects.flash(near * (1.0 if facing > 0.5 else (0.42 if facing > -0.1 else 0.15)))
		if who != by:
			who.gear.marked_by(by)
