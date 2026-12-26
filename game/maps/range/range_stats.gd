class_name RangeStats
extends Node
## The numbers the screen display shows on the range. Found by the group "range_stats".

signal changed

var shots: int = 0
var hits: int = 0
var headshots: int = 0
var kills: int = 0
## Seconds from the first hit on the last target killed to the kill.
var last_kill_time: float = 0.0
var course_time: float = 0.0
var course_running: bool = false
var course_hits: int = 0
var course_total: int = 0


func _ready() -> void:
	add_to_group(&"range_stats")
	Events.player_hit.connect(_on_player_hit)


func follow(player: Player) -> void:
	player.fired.connect(_on_fired)


func clear() -> void:
	shots = 0
	hits = 0
	headshots = 0
	kills = 0
	last_kill_time = 0.0
	course_time = 0.0
	course_running = false
	course_hits = 0
	changed.emit()


func on_killed(_target: RangeTarget, _hit: HitInfo, seconds: float) -> void:
	kills += 1
	last_kill_time = seconds
	changed.emit()


func _on_fired(_shot: int, _end_point: Vector3) -> void:
	shots += 1
	changed.emit()


func _on_player_hit(_result: int, hit: HitInfo) -> void:
	hits += 1
	headshots += int(hit.zone == &"head" and not (hit.weapon and hit.weapon.is_explosive()))
	changed.emit()
