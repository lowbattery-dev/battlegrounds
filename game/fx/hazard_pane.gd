extends "res://fx/hazard.gd"
## A pane of dirty glass. The first bullet leaves a hole with cracks; the second, or a body, a blade
## or a blast, brings it down in splinters that lie on the floor and crunch under boots. Bullets and
## eyes go through it: only the hitbox layer knows it is there, so it stops nobody.

const Glass := preload("res://fx/glass.gdshader")
## Splinters across and up, about this far apart.
const CELL := 0.16
const HITBOXES := 4
const FIGHTERS := 2

var size := Vector2.ONE

var holed_at: float = -1.0
var broke_at: float = -1.0
var _area := Area3D.new()
var _shape := CollisionShape3D.new()
var _view := MeshInstance3D.new()
var _look := ShaderMaterial.new()
var _shards: MultiMeshInstance3D
## Each splinter: its three corners, how it starts, how fast, and how it turns.
var _at: Array[Vector3] = []
var _edge_a: Array[Vector3] = []
var _edge_b: Array[Vector3] = []
var _velocity: Array[Vector3] = []
var _spin: Array[Vector3] = []
var _lands: PackedFloat32Array = []
var _lie: Array[Basis] = []
var _floor: float = 0.0
var _push := Vector3.ZERO
var _crunched_at: float = -1.0


func _ready() -> void:
	super()
	add_to_group(&"glass")
	var quad := QuadMesh.new()
	quad.size = size
	_view.mesh = quad
	_look.shader = Glass
	_look.set_shader_parameter(&"size", size)
	_look.set_shader_parameter(&"hole", Vector3.ZERO)
	_look.set_shader_parameter(&"seed", rng.randf() * 40.0)
	_view.material_override = _look
	_view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_view.visibility_range_end = 90.0
	add_child(_view)
	var box := BoxShape3D.new()
	box.size = Vector3(size.x, size.y, 0.04)
	_shape.shape = box
	_area.add_child(_shape)
	_area.collision_layer = HITBOXES
	_area.collision_mask = FIGHTERS
	_area.set_meta(&"surface", &"glass")
	_area.set_meta(&"glass", self)
	_area.set_script(preload("res://fx/hazard_glass_area.gd"))
	_area.set(&"thing", self)
	_area.body_entered.connect(_walked_into)
	add_child(_area)


## Whole and in splinters at once, for the loading screen to draw.
func ghost() -> void:
	_cut()
	_pose(0.1)


func shot(hit: HitInfo) -> void:
	if broke_at >= 0.0:
		return
	if holed_at < 0.0:
		holed_at = Fx.now
		var on := global_transform.affine_inverse() * hit.position
		_look.set_shader_parameter(&"hole", Vector3(on.x, on.y, 1.0))
		sound("glass_hole", hit.position, -2.0)
		_chips(hit.position, hit.direction, 7)
	else:
		shatter(hit.direction * 2.4)


func blast(at: Vector3, radius: float, _shooter: Node) -> void:
	var off := global_position - at
	if broke_at < 0.0 and off.length() < radius * 1.5:
		shatter(off.normalized() * clampf(radius * 1.4 - off.length(), 1.0, 5.0))


func slash(eye: Vector3, ahead: Vector3) -> void:
	if broke_at >= 0.0:
		return
	var off := global_position - eye
	var reach := 1.9 + maxf(size.x, size.y) * 0.35
	if off.length() < reach and ahead.dot(off.normalized()) > 0.55:
		shatter(ahead * 1.8)


func _walked_into(body_: Node3D) -> void:
	if broke_at < 0.0:
		var through: Vector3 = (body_ as CharacterBody3D).velocity if body_ is CharacterBody3D else Vector3.ZERO
		shatter(through * 0.7)
	elif Fx.now - _crunched_at > 0.3 and Fx.now - broke_at > 0.6:
		_crunched_at = Fx.now
		sound("glass_crunch_%d" % (1 + rng.randi() % 3), body_.global_position, -5.0)


func shatter(push: Vector3) -> void:
	broke_at = Fx.now
	_push = push
	_cut()
	_view.visible = false
	sound("glass_break_%d" % (1 + rng.randi() % 2), global_position, 1.0)
	_chips(global_position, push.normalized(), 18)
	_pose(0.0)
	set_physics_process(true)
	# Out of the way of bullets; what is left is underfoot.
	_area.set_deferred(&"collision_layer", 0)
	_lay_area.call_deferred()


## The watch on feet moves from the frame to the floor, where the splinters are.
func _lay_area() -> void:
	if broke_at < 0.0:
		return
	var out := global_basis.z
	var way := signf(out.dot(_push)) if _push.dot(out) != 0.0 else 1.0
	var box := BoxShape3D.new()
	box.size = Vector3(size.x + 0.5, 0.3, 1.5)
	_shape.shape = box
	var flat := Vector3(out.x, 0.0, out.z).normalized() * way
	var across := Vector3.UP.cross(flat).normalized() if flat.length() > 0.1 else global_basis.x
	_area.global_transform = Transform3D(Basis(across, Vector3.UP, across.cross(Vector3.UP)),
			Vector3(global_position.x, _floor + 0.15, global_position.z) + flat * 0.45)


func _chips(at: Vector3, way: Vector3, count: int) -> void:
	for i in count:
		var speed := way * rng.randf_range(0.6, 2.8) + Vector3(rng.randf_range(-0.8, 0.8), rng.randf_range(-0.3, 1.0), rng.randf_range(-0.8, 0.8))
		Fx.chips.emit(Fx.now, at, speed, rng.randf_range(0.6, 1.0), 9.8, 0.8, 0.012, 0.012, Color(0.55, 0.66, 0.66),
				Color(1.0, rng.randf_range(-18.0, 18.0), 0.0, maxf(at.y - _floor, 0.0)))


## Cut the pane into splinters, a jittered net of triangles, and decide where each will go.
func _cut() -> void:
	var across := maxi(int(ceil(size.x / CELL)), 2)
	var up := maxi(int(ceil(size.y / CELL)), 2)
	var corners: Array[Vector3] = []
	for y in up + 1:
		for x in across + 1:
			var p := Vector2(x / float(across), y / float(up))
			if x > 0 and x < across:
				p.x += rng.randf_range(-0.38, 0.38) / across
			if y > 0 and y < up:
				p.y += rng.randf_range(-0.38, 0.38) / up
			corners.append(Vector3((p.x - 0.5) * size.x, (p.y - 0.5) * size.y, 0.0))
	_at.clear()
	_edge_a.clear()
	_edge_b.clear()
	_velocity.clear()
	_spin.clear()
	_lands.clear()
	_lie.clear()
	var down := solid(global_position, global_position + Vector3.DOWN * 12.0)
	_floor = down.position.y if not down.is_empty() else global_position.y - size.y * 0.5
	var hit_at: Vector3 = _look.get_shader_parameter(&"hole") if holed_at >= 0.0 else Vector3.ZERO
	var at := global_transform
	for y in up:
		for x in across:
			var a := corners[y * (across + 1) + x]
			var b := corners[y * (across + 1) + x + 1]
			var c := corners[(y + 1) * (across + 1) + x]
			var d := corners[(y + 1) * (across + 1) + x + 1]
			var pairs := [[a, b, c], [d, c, b]] if rng.randf() < 0.5 else [[b, d, a], [c, a, d]]
			# Some break again into three small ones: no two heaps of glass alike.
			for big: Array in pairs.duplicate():
				if rng.randf() < 0.45:
					var q := rng.randf_range(0.2, 0.6)
					var w := rng.randf_range(0.15, 0.8 - q)
					var p_: Vector3 = big[0] * q + big[1] * w + big[2] * (1.0 - q - w)
					pairs.erase(big)
					for k in 3:
						pairs.append([big[k], big[(k + 1) % 3], p_])
			for tri: Array in pairs:
				# A few teeth stay standing in the frame.
				var rim: bool = (x == 0 or x == across - 1 or y == up - 1) and rng.randf() < 0.07
				var middle: Vector3 = (tri[0] + tri[1] + tri[2]) / 3.0
				_at.append(at * middle)
				_edge_a.append(at.basis * (tri[1] - tri[0]))
				_edge_b.append(at.basis * (tri[2] - tri[0]))
				if rim:
					_velocity.append(Vector3.ZERO)
					_spin.append(Vector3.ZERO)
					_lands.append(0.0)
					_lie.append(Basis.IDENTITY)
					continue
				var near := 1.0 - clampf(Vector2(middle.x - hit_at.x, middle.y - hit_at.y).length() / 0.9, 0.0, 1.0)
				var speed := _push * (0.25 + near * 0.9) * rng.randf_range(0.5, 1.3) + Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.3, 0.7), rng.randf_range(-0.5, 0.5))
				_velocity.append(speed)
				_spin.append(Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)).normalized() * rng.randf_range(2.0, 11.0))
				var high := maxf(at.origin.y + (at.basis * middle).y - _floor - 0.008, 0.0)
				_lands.append((speed.y + sqrt(speed.y * speed.y + 19.6 * high)) / 9.8)
				# Flat on the floor, any way round.
				var normal := at.basis.z.normalized()
				_lie.append(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Quaternion(normal, Vector3.UP)))
	if _shards == null:
		_shards = MultiMeshInstance3D.new()
		_shards.top_level = true
		_shards.multimesh = MultiMesh.new()
		_shards.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		_shards.multimesh.mesh = _splinter()
		_shards.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_shards.visibility_range_end = 45.0
		add_child(_shards)
		_shards.global_transform = Transform3D.IDENTITY
	_shards.multimesh.instance_count = _at.size()
	var far := Vector3(5.0, 8.0, 5.0)
	_shards.custom_aabb = AABB(global_position - far, far * 2.0)


## One triangle with corners 0, x and y, round its own middle; each splinter bends it into its own shape.
static func _splinter() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var corners: Array[Vector3] = [Vector3(-1.0 / 3.0, -1.0 / 3.0, 0.0), Vector3(2.0 / 3.0, -1.0 / 3.0, 0.0), Vector3(-1.0 / 3.0, 2.0 / 3.0, 0.0)]
	for i in 3:
		tool.set_normal(Vector3.BACK)
		# A bright rim where the light catches the broken edge.
		tool.set_color(Color(0.62, 0.78, 0.76, 0.62) if i == 1 else Color(0.2, 0.3, 0.29, 0.34))
		tool.add_vertex(corners[i])
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.roughness = 0.06
	material.metallic = 0.35
	material.metallic_specular = 0.9
	tool.set_material(material)
	return tool.commit()


## Every splinter so many seconds after the break.
func _pose(since: float) -> void:
	var many := _shards.multimesh
	for i in _at.size():
		var lands := _lands[i]
		var t := minf(since, lands)
		var at := _at[i] + _velocity[i] * t + Vector3.DOWN * 4.9 * t * t
		var a := _edge_a[i]
		var b := _edge_b[i]
		if since > 0.0 and lands > 0.0:
			var turn := Basis(_spin[i].normalized(), _spin[i].length() * t)
			if since >= lands:
				turn = _lie[i]
				# Never under the floor.
				at.y = _floor + 0.008
			a = turn * a
			b = turn * b
		many.set_instance_transform(i, Transform3D(Basis(a, b, a.cross(b).normalized() * 0.01), at))


func _physics_process(_delta: float) -> void:
	var since := Fx.now - broke_at
	_pose(since)
	if since > 3.0:
		set_physics_process(false)


func reset() -> void:
	set_physics_process(false)
	holed_at = -1.0
	broke_at = -1.0
	_crunched_at = -1.0
	_view.visible = true
	_look.set_shader_parameter(&"hole", Vector3.ZERO)
	if _shards:
		_shards.queue_free()
		_shards = null
	var box := BoxShape3D.new()
	box.size = Vector3(size.x, size.y, 0.04)
	_shape.shape = box
	_area.transform = Transform3D.IDENTITY
	# Deferred, to come after what a break in this same moment put off.
	_area.set_deferred(&"collision_layer", HITBOXES)
	hush()


func show_at(when: float, _step: float) -> void:
	var broken := broke_at >= 0.0 and when >= broke_at
	_view.visible = not broken
	var hole: Vector3 = _look.get_shader_parameter(&"hole")
	_look.set_shader_parameter(&"hole", Vector3(hole.x, hole.y, 1.0 if holed_at >= 0.0 and when >= holed_at else 0.0))
	if _shards:
		_shards.visible = broken
		if broken:
			_pose(when - broke_at)


func show_live() -> void:
	_view.visible = broke_at < 0.0
	var hole: Vector3 = _look.get_shader_parameter(&"hole")
	_look.set_shader_parameter(&"hole", Vector3(hole.x, hole.y, 1.0 if holed_at >= 0.0 else 0.0))
	if _shards:
		_shards.visible = true
		_pose(Fx.now - broke_at)
