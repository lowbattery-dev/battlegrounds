class_name Sentry
extends StoryBot
## One of the other side. While quiet he only has what his eyes and ears give him: suspicion grows, he
## turns to look, and at full he raises the alarm (by radio after a moment, or by running to a bell). Kill
## him first and nothing is heard. Alarmed, he is an ordinary bot.

const SEE_FAR := 26.0
const HALF_VIEW := 62.0
const RADIO_SECONDS := 1.6

var alerted: bool = false
## 0 calm, past LOOK he looks, 1 he has seen enough.
var suspicion: float = 0.0
## Where the bell is, or INF for a radio.
var bell := Vector3.INF
var calling: float = -1.0
var _was_order: StringName = &""
var _was_face := Vector3.INF

const LOOK := 0.3


func decide(gap: float) -> void:
	if surrendered:
		return
	if alerted:
		super(gap)
		return
	brain.mode = BotBrain.Mode.ON_JOB
	if mission == null or mission.player == null:
		return
	var foe: Fighter = mission.player
	var rate := 0.0 if foe.down else _sees(foe)
	if rate <= 0.0:
		rate = _finds_body()
	if rate > 0.0:
		notice(rate * gap, foe.global_position)
	elif calling < 0.0:
		suspicion = maxf(suspicion - gap * 0.12, 0.0)
		if suspicion == 0.0 and _was_order != &"":
			order = _was_order
			face = _was_face
			_was_order = &""


func _physics_process(delta: float) -> void:
	super(delta)
	if down or surrendered or alerted or calling < 0.0:
		return
	if bell != Vector3.INF:
		if global_position.distance_to(bell) < 1.4:
			mission.raise_alarm(global_position)
		return
	calling -= delta
	if calling <= 0.0:
		mission.raise_alarm(global_position)


## Something worth a look, by "much" towards 1.
func notice(much: float, where: Vector3) -> void:
	if alerted or down or surrendered:
		return
	suspicion = minf(suspicion + much, 1.0)
	if suspicion < LOOK:
		return
	if _was_order == &"":
		_was_order = order
		_was_face = face
	order = &"stand"
	face = where + Vector3.UP * 1.2
	if suspicion >= 1.0 and calling < 0.0:
		calling = RADIO_SECONDS
		if bell != Vector3.INF:
			go(bell, true)


func alert(at_point: Vector3) -> void:
	if alerted or surrendered:
		return
	alerted = true
	tight = false
	calling = -1.0
	_was_order = &""
	if order == &"patrol" or order == &"stand" or order == &"go":
		if mission and mission.player:
			hunt(mission.player)
	senses.told(mission.player, at_point, 4.0)


## How fast the player is being noticed, per second.
func _sees(foe: Fighter) -> float:
	var to := foe.eyes() - eyes()
	var far := to.length()
	if far > SEE_FAR:
		return 0.0
	var ahead := -view().basis.z
	var off := rad_to_deg(Vector2(ahead.x, ahead.z).angle_to(Vector2(to.x, to.z)))
	if absf(off) > HALF_VIEW and far > 1.6:
		return 0.0
	if not world.clear(eyes(), foe.eyes()) and not world.clear(eyes(), foe.global_position + Vector3.UP * 0.9 * (1.0 - foe.prone)):
		return 0.0
	var rate := (1.0 - far / SEE_FAR) * 2.2 + 0.15
	if mission.screens.is_valid() and mission.screens.call(eyes(), foe.eyes()):
		rate *= 0.12
	rate *= lerpf(lerpf(1.0, 0.5, foe.crouch), 0.22, foe.prone)
	return rate * (1.6 if Vector2(foe.velocity.x, foe.velocity.z).length() > 5.5 else 1.0)


## A fallen mate in plain view.
func _finds_body() -> float:
	for other in world.fighters:
		if other == self or not other.down or other.team != team:
			continue
		var to := other.global_position - global_position
		if to.length() < 9.0 and (-view().basis.z).dot(to.normalized()) > 0.6 and world.clear(eyes(), other.global_position + Vector3.UP * 0.4):
			return 0.8
	return 0.0


func _on_hurt(hit: HitInfo) -> void:
	super(hit)
	if not health.dead:
		notice(1.0, (hit.shooter as Node3D).global_position if hit.shooter else global_position)
