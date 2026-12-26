class_name YardRun
extends Node
## The timed course in the yard. Stepping on the start pad raises the pop-up targets
## one after another; each waits to be shot, or folds away if ignored too long.

const PATIENCE := 7.0
const GAP := 0.25
const PAD_RADIUS := 0.8

var targets: Array[RangeTarget] = []
var pad := Vector3.ZERO
var stats: RangeStats
var player: Player

var _index: int = -1
var _waiting: float = 0.0
var _raised: bool = false
var _armed: bool = true
var _board: Array[Label3D] = []


func _ready() -> void:
	for target in targets:
		target.killed.connect(_on_killed)
	stats.course_total = targets.size()
	for spot: Transform3D in RangeYard.BOARDS:
		var label := Label3D.new()
		label.transform = spot
		label.font_size = 72
		label.pixel_size = 0.0032
		label.font = Type.number()
		label.outline_size = 0
		# Chalk on a board: lit like everything else, so it never glows.
		label.modulate = Color("d6d2c2")
		label.shaded = true
		label.double_sided = false
		add_child(label)
		_board.append(label)
	_show("STEP ON THE PAD\n%d TARGETS" % targets.size())


func cancel() -> void:
	_index = -1
	stats.course_running = false
	_armed = false
	_show("STEP ON THE PAD\n%d TARGETS" % targets.size())


func _physics_process(delta: float) -> void:
	if player == null:
		return
	var from_pad := player.global_position - pad
	var on_pad := Vector2(from_pad.x, from_pad.z).length() < PAD_RADIUS and absf(from_pad.y) < 0.4
	if not on_pad:
		_armed = true
	if _index < 0:
		if on_pad and _armed:
			_start()
		return
	stats.course_time += delta
	_waiting += delta
	if not _raised:
		# A short breath, then the next one comes up.
		if _waiting > GAP:
			targets[_index].rise()
			_raised = true
			_waiting = 0.0
	elif _waiting > PATIENCE:
		targets[_index].fold()
		_next()
	_show("%.1f s\n%d / %d" % [stats.course_time, stats.course_hits, targets.size()])
	stats.changed.emit()


func _start() -> void:
	_armed = false
	for target in targets:
		target.reset()
	stats.course_time = 0.0
	stats.course_hits = 0
	stats.course_running = true
	_index = 0
	_waiting = 0.0
	_raised = false
	Sfx.play(&"buzzer")


func _next() -> void:
	_index += 1
	_waiting = 0.0
	_raised = false
	if _index < targets.size():
		return
	_index = -1
	stats.course_running = false
	stats.changed.emit()
	Sfx.play(&"buzzer")
	_show("TIME %.1f s\nHIT %d / %d" % [stats.course_time, stats.course_hits, targets.size()])


func _on_killed(target: RangeTarget, _hit: HitInfo, _seconds: float) -> void:
	if _index >= 0 and targets[_index] == target:
		stats.course_hits += 1
		_next()


func _show(words: String) -> void:
	for label in _board:
		if label.text != words:
			label.text = words
