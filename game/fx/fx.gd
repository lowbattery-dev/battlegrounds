extends Node
## Short-lived visual effects: bullet impacts and marks, tracers, spent brass, smoke and
## explosions. Everything comes from pools built at start, so playing creates nothing.

const Particles := preload("res://fx/particles.gd")
const Marks := preload("res://fx/marks.gd")
const Casings := preload("res://fx/casings.gd")
const Textures := preload("res://fx/textures.gd")
const Impacts := preload("res://fx/impacts.gd")

const PUFFS := 1536
const CHIPS := 640
const TRACERS := 48
const TRACER_SPEED := 300.0
const TRACER_LENGTH := 7.0
const TRACER_MIN_DISTANCE := 8.0
## Frames with a camera during which every material is drawn once, too small to see,
## so the first real shot does not stall while shaders compile.
const WARM_UP_FRAMES := 4

var puffs: Particles
var chips: Particles
var tracers: Particles
var marks: Marks
var casings: Casings
## Seconds of game time: stands still when paused and slows with the game.
var now: float = 0.0

var _impacts: Impacts
var _flash: OmniLight3D
var _flash_left: float = 0.0
var _warm: int = WARM_UP_FRAMES


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	# After whatever fires this frame, so new effects are drawn at once.
	process_priority = 100
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	puffs = _pool(quad, preload("res://fx/puff.gdshader"), PUFFS)
	puffs.material.set_shader_parameter(&"atlas", Textures.sprites())
	puffs.material.render_priority = 1
	chips = _pool(_chip_mesh(), preload("res://fx/chip.gdshader"), CHIPS)
	tracers = _pool(quad, preload("res://fx/tracer.gdshader"), TRACERS)
	tracers.material.render_priority = 2
	marks = Marks.new()
	marks.setup(preload("res://fx/mark.gdshader"), Textures.marks())
	add_child(marks)
	casings = Casings.new()
	casings.setup()
	add_child(casings)
	_flash = OmniLight3D.new()
	_flash.light_color = Color(1.0, 0.68, 0.32)
	_flash.visible = false
	add_child(_flash)
	_impacts = Impacts.new(self)


func _process(delta: float) -> void:
	now += delta
	if _warm > 0:
		_warm_up()
	var warming := _warm > 0
	puffs.advance(now, warming)
	chips.advance(now, warming)
	tracers.advance(now, warming)
	marks.follow()
	casings.advance(delta)
	if _flash_left > 0.0:
		_flash_left -= delta
		_flash.light_energy = 6.0 * maxf(_flash_left / 0.3, 0.0)
		_flash.visible = _flash_left > 0.0


## A bullet hit: a burst to suit the surface and a mark that stays.
func impact(at: Vector3, normal: Vector3, surface: StringName, direction: Vector3, collider: Object) -> void:
	_impacts.hit(at, normal.normalized(), surface, direction.normalized(), collider)


## A bright streak from the muzzle. Skipped for short shots, where it would only flicker.
func tracer(from: Vector3, to: Vector3) -> void:
	var distance := from.distance_to(to)
	if distance < TRACER_MIN_DISTANCE:
		return
	_streak(from, (to - from) / distance, distance, TRACER_LENGTH, 0.035)


## Throw an empty case out of a gun. The case's long axis is from's Z.
func casing(from: Transform3D, velocity: Vector3) -> void:
	casings.eject(from, velocity)


## Soft smoke drifting along direction. size is its final width in metres.
func puff(at: Vector3, direction: Vector3, size: float, colour: Color) -> void:
	_impacts.smoke(at, direction, size, colour)


## A bullet passing close by: its sound, and a glimpse of it if the direction is known.
func near_miss(at: Vector3, direction: Vector3 = Vector3.ZERO) -> void:
	Sfx.play_at(&"near_miss", at)
	if direction != Vector3.ZERO:
		var way := direction.normalized()
		_streak(at - way * 6.0, way, 14.0, 4.0, 0.012)


## A grenade going off: flash, fireball, smoke, flying debris and a burnt patch.
func explosion(at: Vector3, radius: float) -> void:
	_impacts.explosion(at, radius)
	_flash.position = at + Vector3.UP * 0.5
	_flash.omni_range = radius * 2.5
	_flash_left = 0.3


## Remove marks, cases and puffs.
func clear() -> void:
	puffs.clear()
	chips.clear()
	tracers.clear()
	marks.clear()
	casings.clear()
	_flash_left = 0.0
	_flash.visible = false


func _streak(from: Vector3, way: Vector3, distance: float, length: float, width: float) -> void:
	# The streak's own storage: gravity holds the distance, drag the length, size the width.
	tracers.emit(now, from, way * TRACER_SPEED, (distance + length) / TRACER_SPEED, distance,
			length, width, width, Color.WHITE, Color.BLACK)


func _pool(mesh: Mesh, shader: Shader, count: int) -> Particles:
	var pool := Particles.new()
	pool.setup(mesh, shader, count)
	add_child(pool)
	return pool


## A lopsided lump with flat faces, about one unit across.
func _chip_mesh() -> ArrayMesh:
	var points: Array[Vector3] = [Vector3(0.6, -0.1, -0.2), Vector3(-0.5, -0.25, -0.35),
		Vector3(-0.15, -0.2, 0.55), Vector3(0.05, 0.42, -0.02)]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for face: Vector3i in [Vector3i(0, 1, 2), Vector3i(0, 3, 1), Vector3i(1, 3, 2), Vector3i(2, 3, 0)]:
		var a := points[face.x]
		var b := points[face.y]
		var c := points[face.z]
		var normal := (c - a).cross(b - a).normalized()
		for point: Vector3 in [a, b, c]:
			tool.set_normal(normal)
			tool.add_vertex(point)
	return tool.commit()


## Draw one of everything, a fraction of a millimetre wide, right in front of the camera.
func _warm_up() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	_warm -= 1
	var view := camera.global_transform
	var at := view.origin - view.basis.z
	if _warm > 0:
		puffs.emit(now, at, Vector3.ZERO, 0.1, 0.0, 0.0, 0.0001, 0.0001, Color.WHITE, Color(0, 0, 0, 0))
		chips.emit(now, at, Vector3.ZERO, 0.1, 0.0, 0.0, 0.0001, 0.0001, Color.WHITE, Color(1, 0, 0, 10))
		tracers.emit(now, at, view.basis.x, 0.1, 0.001, 0.001, 0.0001, 0.0001, Color.WHITE, Color.BLACK)
		marks.add(at, view.basis.z, view.basis.x, 0.0001, 0, 0.0, null)
		casings.multimesh.set_instance_transform(0, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), at))
		casings.visible = true
		# A lamp that reaches everything in sight, so lit variants are built too.
		_flash.position = view.origin
		_flash.omni_range = 200.0
		_flash.light_energy = 0.001
		_flash.visible = true
	else:
		marks.clear()
		casings.clear()
		_flash.visible = false
