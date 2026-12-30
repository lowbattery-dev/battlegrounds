extends Node
## Short-lived visual effects: bullet impacts and marks, tracers, spent brass, smoke and
## explosions. Everything comes from pools built at start, so playing creates nothing.

const Particles := preload("res://fx/particles.gd")
const Marks := preload("res://fx/marks.gd")
const Casings := preload("res://fx/casings.gd")
const Textures := preload("res://fx/textures.gd")
const Impacts := preload("res://fx/impacts.gd")
const Blasts := preload("res://fx/blasts.gd")
const Outline := preload("res://fx/outline.gd")

const PUFFS := 1536
const CHIPS := 640
const TRACERS := 48
const TRACER_SPEED := 300.0
const TRACER_LENGTH := 7.0
const TRACER_MIN_DISTANCE := 8.0
const FLASH_SECONDS := 0.3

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
var _flash_full: float = 8.0
## What went off where, so that a replay which only knows the radius plays the same blast.
var _kinds := {}
## The steam and fire shown once while loading.
var _trials: Array[Node] = []
var _sun: DirectionalLight3D
## When the map's light was last looked for.
var _looked: float = -10.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	# After whatever fires this frame, so new effects are drawn at once.
	process_priority = 100
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	puffs = _pool(Outline.card(), preload("res://fx/puff.gdshader"), PUFFS)
	puffs.material.set_shader_parameter(&"outlines", Outline.texture())
	puffs.material.set_shader_parameter(&"atlas", Textures.SPRITES)
	puffs.material.set_shader_parameter(&"blast_atlas", Textures.BLAST)
	puffs.material.set_shader_parameter(&"flow_atlas", Textures.BLAST_FLOW)
	puffs.material.set_shader_parameter(&"loop_atlas", Textures.LOOPS)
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
		# White at first, then the orange of the fire, dying fast but never with a pop.
		var left := maxf(_flash_left / FLASH_SECONDS, 0.0)
		_flash.light_energy = _flash_full * left * left
		_flash.light_color = Color(1.0, 0.52, 0.18).lerp(Color(1.0, 0.93, 0.8), left * left)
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


## Something going off: the look only, no sound and no harm. kind is the weapon or gadget (&"frag",
## &"rpg7", &"sticky", &"flash"...) or one of the large ones; without one, a hand grenade.
##   &"strike"  a big bomb, 8 to 12 m (also &"bomb")
##   &"mortar"  a shell: a tall narrow column of black earth, no fire (also &"shell")
##   &"bottle"  burning petrol: one rolling fireball with black smoke (also &"napalm", &"drum")
##   &"crash"   a helicopter or plane coming down: petrol, glowing bits, a great deal of black smoke
## A burning strip on the ground is Flames.strip(). For drums and panes near a blast that did not
## come from a weapon, call Hazards.blasted(get_tree(), at, radius, who) as well.
func explosion(at: Vector3, radius: float, kind: StringName = &"") -> void:
	_read_light()
	var spot := Vector3i(at.round())
	if kind == &"":
		kind = _kinds.get(spot, &"")
	else:
		_kinds[spot] = kind
	_blasts.explosion(at, radius, kind)
	_flash.position = at + Vector3.UP * 0.7
	_flash.omni_range = maxf(radius * 3.0, 6.0)
	_flash_full = clampf(radius * 1.6, 5.0, 18.0)
	_flash_left = FLASH_SECONDS
	Lens.flash(at + Vector3.UP * 0.5, clampf(radius / 5.0, 0.5, 1.5))
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		var near := 1.0 - camera.global_position.distance_to(at) / (radius * 5.0)
		if near > 0.0:
			shake.emit(near * near, 0.35 + near * 0.35)
		if near > 0.55:
			_shower(camera, near)


## After a near one: crumbs rain down round the player and dust drifts past.
func _shower(camera: Camera3D, near: float) -> void:
	var eye := camera.global_position
	var ahead := -camera.global_basis.z
	ahead.y = 0.0
	ahead = ahead.normalized()
	for i in int(near * 30.0):
		var at := eye + ahead * randf_range(0.7, 3.5) + Vector3(randf_range(-2.0, 2.0), randf_range(0.6, 1.8), randf_range(-2.0, 2.0))
		var shade := randf_range(0.06, 0.2)
		chips.emit(now + randf_range(0.15, 0.8), at, Vector3(randf_range(-0.4, 0.4), randf_range(-1.0, 0.0), randf_range(-0.4, 0.4)),
				1.4, 9.8, 0.8, 0.016, 0.016, Color(shade, shade * 0.9, shade * 0.75), Color(1.0, randf_range(-12.0, 12.0), 0.0, at.y - eye.y + 1.6))
	for i in 5:
		var at := eye + ahead * randf_range(1.6, 4.0) + camera.global_basis.x * randf_range(-2.5, 2.5) + Vector3.UP * randf_range(-1.0, 0.4)
		_impacts.smoke(at, Vector3(randf_range(-1.0, 1.0), 0.1, randf_range(-1.0, 1.0)), randf_range(0.8, 1.6), Color(0.45, 0.4, 0.33, 0.16))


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
	_blasts.explosion(ahead, 5.0, &"frag")
	_blasts.backblast(ahead, view.basis.x)
	# Added, not replaced: a rehearsal may come twice before the clean-up, and a forgotten fire burns on in the match.
	_trials.append(Steam.make(self, ahead + view.basis.x))
	_trials.append(Flames.make(self, ahead - view.basis.x))
	_trials.append_array(Hazards.trials(self, ahead))
	if lit:
		_flash.position = view.origin
		# Far enough to touch everything in sight.
		_flash.omni_range = 200.0
		_flash_left = FLASH_SECONDS


## Remove marks, cases and puffs.
func clear() -> void:
	puffs.clear()
	chips.clear()
	tracers.clear()
	marks.clear()
	casings.clear()
	_impacts.clear()
	_blasts.clear()
	_kinds.clear()
	for node: Node in _trials:
		if is_instance_valid(node):
			node.queue_free()
	_trials.clear()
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
		puffs.material.set_shader_parameter(&"to_sun", to_sun)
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


## A rough little rock: the twenty faces of a ball, every corner pushed in or out, about one unit
## across. Flat faces that each take the light their own way.
func _chip_mesh() -> ArrayMesh:
	var g := (1.0 + sqrt(5.0)) * 0.5
	var points: Array[Vector3] = [Vector3(-1, g, 0), Vector3(1, g, 0), Vector3(-1, -g, 0), Vector3(1, -g, 0),
		Vector3(0, -1, g), Vector3(0, 1, g), Vector3(0, -1, -g), Vector3(0, 1, -g),
		Vector3(g, 0, -1), Vector3(g, 0, 1), Vector3(-g, 0, -1), Vector3(-g, 0, 1)]
	var reach: Array[float] = [1.15, 0.7, 0.95, 1.25, 0.65, 1.05, 1.2, 0.75, 0.9, 1.1, 0.8, 1.0]
	for i in points.size():
		# Flatter than it is wide, as broken stone is.
		points[i] = points[i].normalized() * reach[i] * Vector3(0.6, 0.42, 0.52)
	var faces := PackedInt32Array([0, 11, 5, 0, 5, 1, 0, 1, 7, 0, 7, 10, 0, 10, 11, 1, 5, 9, 5, 11, 4, 11, 10, 2,
			10, 7, 6, 7, 1, 8, 3, 9, 4, 3, 4, 2, 3, 2, 6, 3, 6, 8, 3, 8, 9, 4, 9, 5, 2, 4, 11, 6, 2, 10, 8, 6, 7, 9, 8, 1])
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for f in range(0, faces.size(), 3):
		var a := points[faces[f]]
		var b := points[faces[f + 1]]
		var c := points[faces[f + 2]]
		var normal := (c - a).cross(b - a).normalized()
		for point: Vector3 in [a, c, b] if normal.dot(a) < 0.0 else [a, b, c]:
			tool.set_normal(-normal if normal.dot(a) < 0.0 else normal)
			tool.add_vertex(point)
	return tool.commit()
