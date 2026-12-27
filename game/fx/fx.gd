extends Node
## Short-lived visual effects: bullet impacts and marks, tracers, spent brass, smoke and
## explosions. Everything comes from pools built at start, so playing creates nothing.

const Particles := preload("res://fx/particles.gd")
const Marks := preload("res://fx/marks.gd")
const Casings := preload("res://fx/casings.gd")
const Textures := preload("res://fx/textures.gd")
const Impacts := preload("res://fx/impacts.gd")
const Blasts := preload("res://fx/blasts.gd")

const PUFFS := 1536
const CHIPS := 640
const TRACERS := 48
const TRACER_SPEED := 300.0
const TRACER_LENGTH := 7.0
const TRACER_MIN_DISTANCE := 8.0

## Asks for the view to be shaken: amount 0 to 1, over so many seconds. The player listens.
signal shake(amount: float, seconds: float)

var puffs: Particles
var chips: Particles
var tracers: Particles
var marks: Marks
var casings: Casings
## Seconds of game time: stands still when paused and slows with the game.
var now: float = 0.0
## Towards the map's sun, for shading smoke.
var to_sun := Vector3(0.4, 0.55, 0.73).normalized()

var _impacts: Impacts
var _blasts: Blasts
var _flash: OmniLight3D
var _flash_left: float = 0.0
var _sun: DirectionalLight3D
## When the map's light was last looked for.
var _looked: float = -10.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	# After whatever fires this frame, so new effects are drawn at once.
	process_priority = 100
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	puffs = _pool(quad, preload("res://fx/puff.gdshader"), PUFFS)
	puffs.material.set_shader_parameter(&"atlas", Textures.SPRITES)
	puffs.material.set_shader_parameter(&"fire_atlas", Textures.FIRE)
	puffs.material.render_priority = 1
	chips = _pool(_chip_mesh(), preload("res://fx/chip.gdshader"), CHIPS)
	tracers = _pool(quad, preload("res://fx/tracer.gdshader"), TRACERS)
	tracers.material.render_priority = 2
	marks = Marks.new()
	marks.setup(preload("res://fx/mark.gdshader"), Textures.MARKS, Textures.MARK_NORMALS)
	add_child(marks)
	casings = Casings.new()
	casings.setup()
	add_child(casings)
	_flash = OmniLight3D.new()
	_flash.light_color = Color(1.0, 0.68, 0.32)
	_flash.visible = false
	add_child(_flash)
	_impacts = Impacts.new(self)
	_blasts = Blasts.new(self)


func _process(delta: float) -> void:
	now += delta
	puffs.advance(now)
	chips.advance(now)
	tracers.advance(now)
	marks.follow()
	casings.advance(delta)
	if _flash_left > 0.0:
		_flash_left -= delta
		_flash.light_energy = 7.0 * maxf(_flash_left / 0.3, 0.0)
		_flash.visible = _flash_left > 0.0


## A bullet hit: a burst to suit the surface and a mark that stays.
func impact(at: Vector3, normal: Vector3, surface: StringName, direction: Vector3, collider: Object) -> void:
	_read_light()
	_impacts.hit(at, normal.normalized(), surface, direction.normalized(), collider)


## A bright streak from the muzzle. Skipped for short shots, where it would only flicker.
func tracer(from: Vector3, to: Vector3) -> void:
	var distance := from.distance_to(to)
	if distance < TRACER_MIN_DISTANCE:
		return
	_streak(from, (to - from) / distance, distance, TRACER_LENGTH, 0.028)


## Throw an empty case out of a gun. The case's long axis is from's Z.
func casing(from: Transform3D, velocity: Vector3) -> void:
	casings.eject(from, velocity)


## Soft smoke drifting along direction. size is its final width in metres.
func puff(at: Vector3, direction: Vector3, size: float, colour: Color) -> void:
	_read_light()
	_impacts.smoke(at, direction, size, colour)


## A bullet passing close by: its sound, and a glimpse of it if the direction is known.
func near_miss(at: Vector3, direction: Vector3 = Vector3.ZERO) -> void:
	Sfx.play_at(&"near_miss", at)
	if direction != Vector3.ZERO:
		var way := direction.normalized()
		_streak(at - way * 6.0, way, 14.0, 4.0, 0.012)


## A grenade going off: flash, fireball, smoke, flying debris and a burnt patch.
func explosion(at: Vector3, radius: float) -> void:
	_read_light()
	_blasts.explosion(at, radius)
	_flash.position = at + Vector3.UP * 0.5
	_flash.omni_range = radius * 2.5
	_flash_left = 0.3
	Lens.flash(at + Vector3.UP * 0.5, clampf(radius / 5.0, 0.5, 1.5))
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		var near := 1.0 - camera.global_position.distance_to(at) / (radius * 5.0)
		if near > 0.0:
			shake.emit(near * near, 0.35 + near * 0.35)


## The smoke and sparks out of the back of a rocket launcher, at its rear end, going direction.
func backblast(at: Vector3, direction: Vector3) -> void:
	_read_light()
	_blasts.backblast(at, direction.normalized())


## Play one of everything in front of the camera, for the loading cover. Call clear() after.
## Materials are prepared separately for plain light and for being lit by a flash: do both.
func rehearse(camera: Camera3D, lit: bool) -> void:
	_looked = -10.0
	_sun = null
	var view := camera.global_transform
	var ahead := view.origin - view.basis.z * 3.0
	for surface in Surface.ALL:
		impact(ahead, view.basis.z, surface, -view.basis.z, null)
	tracer(view.origin + view.basis.x * 0.3, ahead - view.basis.z * 40.0)
	casing(Transform3D(view.basis, ahead), Vector3.ZERO)
	_blasts.explosion(ahead, 5.0)
	_blasts.backblast(ahead, view.basis.x)
	if lit:
		_flash.position = view.origin
		# Far enough to touch everything in sight.
		_flash.omni_range = 200.0
		_flash_left = 0.3


## Remove marks, cases and puffs.
func clear() -> void:
	puffs.clear()
	chips.clear()
	tracers.clear()
	marks.clear()
	casings.clear()
	_impacts.clear()
	_blasts.clear()
	_flash_left = 0.0
	_flash.visible = false


## Take the colours of the smoke from the map: its sun, its ambient light and its haze.
func _read_light() -> void:
	if is_instance_valid(_sun) or now - _looked < 1.0:
		return
	_looked = now
	var root := get_tree().root
	var suns := root.find_children("*", "DirectionalLight3D", true, false)
	if not suns.is_empty():
		_sun = suns[0]
		to_sun = _sun.global_basis.z.normalized()
		_tone(&"sun_colour", _sun.light_color, _sun.light_energy)
	for node: Node in root.find_children("*", "WorldEnvironment", true, false):
		var environment := (node as WorldEnvironment).environment
		_tone(&"sky_colour", environment.ambient_light_color, environment.ambient_light_energy)
		_tone(&"fog_colour", environment.fog_light_color, 1.0)
		puffs.material.set_shader_parameter(&"fog_density", environment.fog_density if environment.fog_enabled else 0.0)


func _tone(name_in_shader: StringName, colour: Color, energy: float) -> void:
	var linear := colour.srgb_to_linear()
	puffs.material.set_shader_parameter(name_in_shader, Vector3(linear.r, linear.g, linear.b) * energy)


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
