extends MultiMeshInstance3D
## Bullet marks and scorches, all in one draw call. A mark on something that moves
## (a falling or sliding target) is carried along with it, and goes if it is freed.

const RING := 96
const SCORCHES := 8
const COUNT := RING + SCORCHES
const HIDDEN := Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), Vector3.ZERO)

var material: ShaderMaterial

var _head: int = 0
var _scorch_head: int = 0
var _used: int = 0
## Per slot: the instance id of what it sits on (0 for nothing), the mark relative
## to that, and where that was when the mark was last placed.
var _owner := PackedInt64Array()
var _local: Array[Transform3D] = []
var _seen: Array[Transform3D] = []
var _shown := PackedByteArray()


func setup(shader: Shader, atlas: Texture2D, normals: Texture2D) -> void:
	material = ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter(&"atlas", atlas)
	material.set_shader_parameter(&"normals", normals)
	material.set_shader_parameter(&"ring", RING)
	material.render_priority = -1
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	multimesh.mesh = quad
	multimesh.instance_count = COUNT
	multimesh.custom_aabb = AABB(Vector3.ONE * -4000.0, Vector3.ONE * 8000.0)
	material_override = material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_owner.resize(COUNT)
	_local.resize(COUNT)
	_seen.resize(COUNT)
	_shown.resize(COUNT)
	clear()


## across is the mark's sideways direction, size its width and height in metres.
func add(at: Vector3, normal: Vector3, across: Vector3, size: float, tile: int,
		collider: Object) -> void:
	_put(_head, at, normal, across, size, tile, collider)
	_head = (_head + 1) % RING
	material.set_shader_parameter(&"head", _head)


func add_scorch(at: Vector3, normal: Vector3, across: Vector3, size: float, tile: int,
		collider: Object) -> void:
	_put(RING + _scorch_head, at, normal, across, size, tile, collider)
	_scorch_head = (_scorch_head + 1) % SCORCHES


## Carry marks along with whatever they are on. Call once a frame.
func follow() -> void:
	# Neighbouring marks are usually on the same thing, so it is only asked once.
	var last := 0
	var shown := 0
	var now := Transform3D.IDENTITY
	for slot in _used:
		var id := _owner[slot]
		if id == 0:
			continue
		if id != last:
			if not is_instance_id_valid(id):
				_owner[slot] = 0
				multimesh.set_instance_transform(slot, HIDDEN)
				continue
			var body := instance_from_id(id) as Node3D
			shown = int(body.is_visible_in_tree())
			now = body.global_transform
			last = id
		if shown != _shown[slot] or now != _seen[slot]:
			_shown[slot] = shown
			_seen[slot] = now
			multimesh.set_instance_transform(slot, now * _local[slot] if shown == 1 else HIDDEN)


func clear() -> void:
	_head = 0
	_scorch_head = 0
	_used = 0
	_owner.fill(0)
	for slot in COUNT:
		multimesh.set_instance_transform(slot, HIDDEN)
	material.set_shader_parameter(&"head", 0)
	visible = false


func _put(slot: int, at: Vector3, normal: Vector3, across: Vector3, size: float, tile: int,
		collider: Object) -> void:
	var side := (across - normal * across.dot(normal)).normalized()
	var xf := Transform3D(Basis(side * size, normal.cross(side) * size, normal), at + normal * 0.002)
	multimesh.set_instance_transform(slot, xf)
	multimesh.set_instance_custom_data(slot, Color(tile, 0.0, 0.0, 0.0))
	_owner[slot] = 0
	var body := collider as Node3D
	if body != null and body.is_inside_tree():
		var on := body.global_transform
		if not is_zero_approx(on.basis.determinant()):
			_owner[slot] = body.get_instance_id()
			_local[slot] = on.affine_inverse() * xf
			_seen[slot] = on
			_shown[slot] = 1
	_used = maxi(_used, slot + 1)
	visible = true
