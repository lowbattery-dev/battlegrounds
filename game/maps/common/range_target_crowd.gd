class_name RangeTargetCrowd
extends MultiMeshInstance3D
## Draws the figures of several targets that stand near one another in one go. The
## targets still move and take hits themselves; this only copies where their figures are.
## Add it after its targets, so that it follows them within the same tick.

var _figures: Array[Node3D] = []


func _init(targets: Array, shadows: bool = true) -> void:
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = RangeTarget.figure_mesh()
	multimesh.instance_count = targets.size()
	for target: RangeTarget in targets:
		_figures.append(target.hand_over())
	if not shadows:
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _ready() -> void:
	_follow()


func _physics_process(_delta: float) -> void:
	_follow()


func _follow() -> void:
	for i in _figures.size():
		var now := _figures[i].global_transform
		if not now.is_equal_approx(multimesh.get_instance_transform(i)):
			multimesh.set_instance_transform(i, now)
