class_name RangePlates
extends MultiMeshInstance3D
## Small hanging steel plates that ring, flash and swing when hit, then settle by
## themselves. All of them, and the little signal lamps of those hidden behind
## walls, are drawn together. Add every plate, then call finish() once.

## The hinge is this far above the middle, as a share of the plate's width.
const HINGE := 0.75
const SWING_PULL := 40.0
const SWING_DRAG := 1.6
const SWING_KICK := 2.6
const FLASH_SECONDS := 0.22
const LAMP_SECONDS := 1.2
const LAMP_SIZE := 0.13
const PLATE_REST := Color(1, 1, 1)
const PLATE_LIT := Color(2.6, 2.2, 1.0)
const LAMP_REST := Color(0.3, 0.12, 0.1)
const LAMP_LIT := Color(2.8, 1.9, 0.3)
## Further than this the ring is too faint where it happens, so it is played at the ear.
const FAR := 90.0
const SOUND_SPEED := 343.0


class Gong extends Hitbox:
	var at := Vector3.ZERO
	var size: float = 0.4
	var turn: float = 0.0
	var lamp := Vector3.INF
	var angle: float = 0.0
	var speed: float = 0.0
	var flash: float = 0.0
	var lit: float = 0.0
	var echo: float = -1.0
	var rung: Callable

	## Any hit rings it, however little is left of the bullet's strength.
	func take_hit(hit: HitInfo) -> Health.Result:
		hit.zone = zone
		if hit.damage <= 0.0:
			return Health.Result.NONE
		rung.call(self, hit)
		return Health.Result.HIT


var gongs: Array[Gong] = []


## The middle of the plate, its width, the way it faces, and how high above it a lamp stands.
func add(at: Vector3, size: float, turn: float = 0.0, lamp_height: float = 0.0) -> Gong:
	var gong := Gong.new()
	gong.at = at
	gong.size = size
	gong.turn = turn
	if lamp_height > 0.0:
		gong.lamp = at + Vector3.UP * lamp_height
	gong.surface = &"metal"
	gong.rung = _ring
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(size, size, 0.07)
	shape.shape = box
	gong.add_child(shape)
	add_child(gong)
	gongs.append(gong)
	return gong


func finish() -> void:
	var lamps := 0
	for gong in gongs:
		lamps += int(gong.lamp != Vector3.INF)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = _plate_mesh()
	multimesh.instance_count = gongs.size() + lamps
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	reset()


## Still and dark.
func reset() -> void:
	for gong in gongs:
		gong.angle = 0.0
		gong.speed = 0.0
		gong.flash = 0.0
		gong.lit = 0.0
		gong.echo = -1.0
	_draw_all()


func _ring(gong: Gong, hit: HitInfo) -> void:
	var front := Basis(Vector3.UP, gong.turn).z
	gong.speed += SWING_KICK if hit.direction.dot(front) <= 0.0 else -SWING_KICK
	gong.flash = FLASH_SECONDS
	gong.lit = LAMP_SECONDS
	var camera := get_viewport().get_camera_3d()
	var distance := gong.at.distance_to(camera.global_position) if camera else 0.0
	if distance > FAR:
		gong.echo = distance / SOUND_SPEED
	else:
		Sfx.play_at(&"ping_steel", gong.at)
	_draw_all()


func _physics_process(delta: float) -> void:
	var busy := false
	for gong in gongs:
		if gong.echo >= 0.0:
			gong.echo -= delta
			if gong.echo < 0.0:
				Sfx.play(&"ping_steel", -11.0)
			busy = true
		if gong.lit <= 0.0 and absf(gong.angle) < 0.002 and absf(gong.speed) < 0.01:
			continue
		busy = true
		gong.speed -= (gong.angle * SWING_PULL + gong.speed * SWING_DRAG) * delta
		gong.angle += gong.speed * delta
		gong.flash -= delta
		gong.lit -= delta
	if busy:
		_draw_all()


func _draw_all() -> void:
	var lamp := gongs.size()
	for i in gongs.size():
		var gong := gongs[i]
		var arm := Vector3.UP * gong.size * HINGE
		var basis := Basis(Vector3.UP, gong.turn) * Basis(Vector3.RIGHT, gong.angle)
		var place := Transform3D(basis, gong.at + arm - basis * arm)
		gong.transform = place
		multimesh.set_instance_transform(i, Transform3D(basis.scaled_local(Vector3.ONE * gong.size), place.origin))
		multimesh.set_instance_color(i, PLATE_LIT if gong.flash > 0.0 else PLATE_REST)
		if gong.lamp != Vector3.INF:
			multimesh.set_instance_transform(lamp, Transform3D(Basis(Vector3.UP, gong.turn).scaled_local(Vector3.ONE * LAMP_SIZE), gong.lamp))
			multimesh.set_instance_color(lamp, LAMP_LIT if gong.lit > 0.0 else LAMP_REST)
			lamp += 1


## One metre wide, to be scaled: an eight-sided plate with a painted ring and two straps.
static func _plate_mesh() -> ArrayMesh:
	var kit := MapKit.new()
	var outline := PackedVector2Array()
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		outline.append(Vector2(cos(a), sin(a)) * 0.54)
	kit.extrude(Transform3D.IDENTITY, outline, 0.09, Color("d3cdb8"))
	for ring: Array in [[0.3, MapProps.ORANGE, 0.047], [0.17, Color("d3cdb8"), 0.048], [0.08, MapProps.ORANGE, 0.049]]:
		var circle := PackedVector3Array()
		for i in 10:
			circle.append(Vector3(cos(TAU * i / 10.0) * ring[0], sin(TAU * i / 10.0) * ring[0], ring[2]))
		kit.polygon(circle, Vector3.ZERO, ring[1], MapMaterials.Kind.MATTE)
	for x: float in [-0.24, 0.24]:
		kit.box(Vector3(x, 0.6, 0), Vector3(0.07, 0.3, 0.05), MapProps.STEEL, &"", 0.0, 0.0)
	var mesh := kit.take_mesh()
	kit.free()
	return mesh
