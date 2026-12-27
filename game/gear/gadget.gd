class_name Gadget
extends Node3D
## Something placed and left: a tripwire mine, a remote charge, a motion sensor or a spawn beacon. It can
## be shot, taken back by its owner by holding the use key, and disarmed by a Tinkerer on the other side.

const GROUP := &"gadgets"
const ARM_SECONDS := 1.2
const BEAM_LONG := 3.0
const BEAM_HEIGHT := 0.22
const BEAM_TURN := 22.0
const SENSE_REACH := 9.0
const SENSE_EVERY := 0.5
## How far ahead of the eyes one can be put.
const PLACE_REACH := 3.0
const STEP_AHEAD := 1.3

var kind: StringName = &"tripwire"
var by: Fighter
var team: int = 0
var health := Health.new()
var _age: float = 0.0
var _trip: float = -1.0
var _sense: float = 0.0
var _beams: Array[Vector3] = []
var _beam_look := StandardMaterial3D.new()
var _lamp := MeshInstance3D.new()
var _use := Usable.new()
## How it is lit for the one looking: 1 as the enemy's, 0 as their own side's, -1 not yet.
var _lit: int = -1


## Where the fighter would put one now: {"ok": fits, "at": Transform3D}.
static func spot(who: Fighter, of: StringName) -> Dictionary:
	var space := who.get_world_3d().direct_space_state
	var eye := who.view()
	var ahead := -eye.basis.z
	var flat := Basis(Vector3.UP, deg_to_rad(who.yaw))
	var found := space.intersect_ray(PhysicsRayQueryParameters3D.create(eye.origin, eye.origin + ahead * PLACE_REACH, 1))
	if found.is_empty() or (found.normal.y < 0.75 and of != &"charge"):
		# Looking out or at a wall: straight down, a step ahead.
		var from := who.global_position + Vector3.UP * 0.9 - flat.z * STEP_AHEAD
		if not space.intersect_ray(PhysicsRayQueryParameters3D.create(who.global_position + Vector3.UP * 0.9, from, 1)).is_empty():
			return {"ok": false, "at": Transform3D(flat, from)}
		found = space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 1.6, 1))
		if found.is_empty():
			return {"ok": false, "at": Transform3D(flat, from)}
	var up: Vector3 = found.normal
	var basis := flat
	if up.y < 0.99:
		var forward := (-flat.z).slide(up)
		forward = forward.normalized() if forward.length() > 0.1 else Vector3.UP.slide(up).normalized()
		basis = Basis(forward.cross(up), up, -forward).orthonormalized()
	var at := Transform3D(basis, found.position)
	var ok: bool = who.on_ground and (found.collider is StaticBody3D or found.collider is CSGShape3D)
	if of == &"tripwire":
		var start: Vector3 = found.position + Vector3.UP * BEAM_HEIGHT
		ok = ok and space.intersect_ray(PhysicsRayQueryParameters3D.create(start, start - flat.z * 1.0, 1)).is_empty()
	for other: Gadget in who.get_tree().get_nodes_in_group(GROUP):
		if other.global_position.distance_to(found.position) < 0.45:
			ok = false
	return {"ok": ok, "at": at}


static func place(who: Fighter, of: StringName, at: Transform3D) -> Gadget:
	var gadget := Gadget.new()
	gadget.kind = of
	gadget.by = who
	gadget.team = who.team
	gadget.transform = at
	who.get_parent().add_child(gadget)
	return gadget


## Those this fighter has out, oldest first.
static func of_owner(who: Fighter, of: StringName) -> Array[Gadget]:
	var found: Array[Gadget] = []
	for gadget: Gadget in who.get_tree().get_nodes_in_group(GROUP):
		if gadget.by == who and gadget.kind == of and not gadget.is_queued_for_deletion():
			found.append(gadget)
	return found


func is_enemy(who: Fighter) -> bool:
	return who != by and (team == Teams.NONE or who.team != team)


func _ready() -> void:
	add_to_group(GROUP)
	var view := MeshInstance3D.new()
	view.mesh = Gear.whole(kind)
	view.material_override = Gear.model(kind).world_skin()
	view.visibility_range_end = 60.0
	add_child(view)
	var box := view.mesh.get_aabb()
	_build_body(box)
	_build_use(box)
	_build_lamp(box)
	if kind == &"tripwire":
		_build_beams()
	GearSound.at(&"place", global_position)
	by.tree_exiting.connect(queue_free)


func _build_body(box: AABB) -> void:
	health.maximum = 20.0
	health.died.connect(_on_broken)
	add_child(health)
	var target := Hitbox.new()
	target.health = health
	target.surface = &"metal"
	var shape := CollisionShape3D.new()
	var form := BoxShape3D.new()
	form.size = box.size.max(Vector3.ONE * 0.12)
	shape.shape = form
	shape.position = box.get_center()
	target.add_child(shape)
	add_child(target)


func _build_use(box: AABB) -> void:
	_use.position = box.get_center()
	_use.words = "pick up"
	_use.seconds = 0.7
	_use.allowed = func(who: Fighter) -> bool: return who == by or (is_enemy(who) and who.has_perk(&"tinkerer"))
	_use.used.connect(_on_used)
	add_child(_use)


func _build_lamp(box: AABB) -> void:
	var bead := SphereMesh.new()
	bead.radius = 0.009
	bead.height = 0.018
	bead.radial_segments = 8
	bead.rings = 4
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_lamp.mesh = bead
	_lamp.material_override = glow
	_lamp.position = Vector3(box.get_center().x, box.end.y + 0.006, box.get_center().z)
	add_child(_lamp)


func _build_beams() -> void:
	_beam_look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_beam_look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var space := get_world_3d().direct_space_state
	var from := global_position + Vector3.UP * BEAM_HEIGHT
	for turn: float in [-BEAM_TURN, BEAM_TURN]:
		var way := (-global_basis.z).rotated(Vector3.UP, deg_to_rad(turn))
		var wall := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + way * BEAM_LONG, 1))
		var to: Vector3 = wall.get("position", from + way * BEAM_LONG)
		_beams.append(to)
		var line := MeshInstance3D.new()
		var thread := BoxMesh.new()
		thread.size = Vector3(0.009, 0.009, from.distance_to(to))
		line.mesh = thread
		line.material_override = _beam_look
		line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(line)
		line.global_transform = Transform3D(Basis.looking_at(way), (from + to) * 0.5)


func _process(_delta: float) -> void:
	var every := 0.5 if _trip >= 0.0 else 1.6
	_lamp.visible = _age > ARM_SECONDS and fmod(_age, every) < every * 0.4
	var viewer := get_viewport().get_camera_3d()
	if viewer == null:
		return
	var player := viewer.owner as Player
	if player == null:
		return
	_use.words = "disarm" if is_enemy(player) else "pick up"
	if _lit != int(is_enemy(player)):
		_lit = int(is_enemy(player))
		# The other side's are red and plain to see. One's own are blue, their beams only just there.
		(_lamp.material_override as StandardMaterial3D).albedo_color = Color(1.0, 0.2, 0.12) if _lit == 1 else Color(0.35, 0.72, 1.0)
		_beam_look.albedo_color = Color(1.0, 0.08, 0.04, 0.72) if _lit == 1 else Color(0.35, 0.72, 1.0, 0.22)


func _physics_process(delta: float) -> void:
	_age += delta
	if _trip >= 0.0:
		_trip -= delta
		if _trip < 0.0:
			explode()
		return
	if _age < ARM_SECONDS:
		return
	if kind == &"tripwire":
		_watch_beams()
	elif kind == &"sensor":
		_sense -= delta
		if _sense <= 0.0:
			_sense = SENSE_EVERY
			_ping()


func _watch_beams() -> void:
	var from := global_position + Vector3.UP * BEAM_HEIGHT
	for who: Fighter in get_tree().get_nodes_in_group(&"fighters"):
		if who.down or not is_enemy(who) or who.global_position.distance_to(global_position) > BEAM_LONG + 0.5:
			continue
		for to in _beams:
			var near := Geometry3D.get_closest_point_to_segment(who.global_position + Vector3.UP * BEAM_HEIGHT, from, to)
			var off := near - who.global_position
			if Vector2(off.x, off.z).length() < Fighter.RADIUS and off.y > -0.2 and off.y < 1.2:
				_trip = 0.28
				GearSound.at(&"trip", global_position, 3.0)
				return


## Who is moving near by goes on the owner's side's map, and into its bots' heads.
func _ping() -> void:
	var game := get_parent() as Match
	var heard := false
	for who: Fighter in get_tree().get_nodes_in_group(&"fighters"):
		if who.down or not is_enemy(who) or not Gear.shows_to_machines(who):
			continue
		if who.velocity.length() < 1.2 or who.global_position.distance_to(global_position) > SENSE_REACH:
			continue
		heard = true
		who.gear.sensed += 1
		if game and game.player.team == team:
			var card := game.card(who)
			card.heard_at = game.play_time
			card.heard_from = who.global_position
		for mate: Fighter in get_tree().get_nodes_in_group(&"fighters"):
			if mate is Bot and not is_enemy(mate):
				(mate as Bot).senses.told(who, who.global_position, 1.0)
	if heard:
		GearSound.at(&"sensor_ping", global_position, -6.0)


func explode() -> void:
	if is_queued_for_deletion():
		return
	queue_free()
	var owner_fighter: Fighter = by if is_instance_valid(by) else null
	Blast.go_off(global_position + global_basis.y * 0.25, Gear.data(kind), owner_fighter, get_world_3d())


func _on_broken(_hit: HitInfo) -> void:
	Fx.impact(global_position + Vector3.UP * 0.05, Vector3.UP, &"metal", Vector3.DOWN, null)
	GearSound.at(&"broken", global_position)
	queue_free()


func _on_used(who: Fighter) -> void:
	if who == by:
		who.gear.take_back(kind)
	GearSound.at(&"pick_up", global_position)
	queue_free()
