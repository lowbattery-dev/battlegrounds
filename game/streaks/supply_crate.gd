class_name SupplyCrate
extends StreakThing
## The crate under its parachute. It swings down on to the mark and waits to be opened by whoever gets
## there first: full ammunition, or a reward.

const FALL := 5.0
const WAITS := 45.0
## What may be inside, and how often. Anything else is ammunition.
const PRIZES := {&"sweep": 0.14, &"static": 0.1, &"sentry": 0.08, &"mortar": 0.08, &"firewall": 0.08, &"gunhawk": 0.05}

var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _age := 0.0
var _down := -1.0
var _chute: Node3D
var _use := Usable.new()
## Bots standing over it, and for how long.
var _near := {}
var _sent: Array[Fighter] = []


func _init(of: Streaks, caller: Fighter, from: Vector3, mark: Vector3) -> void:
	super(of, caller)
	_from = from
	_to = keeper.ground(mark)
	at.origin = from


func _build() -> void:
	body.add_child(StreakModels.make(&"crate"))
	_chute = StreakModels.make(&"chute")
	body.add_child(_chute)
	_use.words = "take the supplies"
	_use.doing = "Opening"
	_use.seconds = 1.2
	_use.reach = 2.4
	_use.enabled = false
	_use.used.connect(_take)
	add_child(_use)
	StreakSound.at(&"chute_open", _from, 0.0, 18.0)


func flying() -> bool:
	return false


func retire() -> void:
	_use.enabled = false
	super()


func _step(delta: float) -> void:
	_age += delta
	if _down < 0.0:
		var share := clampf(_age * FALL / maxf(_from.y - _to.y, 1.0), 0.0, 1.0)
		# It swings less the lower it comes, and drifts over the mark.
		var swing := (1.0 - share) * 0.22
		var here := _from.lerp(_to, smoothstep(0.0, 1.0, share))
		here.y = lerpf(_from.y, _to.y, share)
		at = Transform3D(Basis.from_euler(Vector3(sin(_age * 2.1) * swing, _age * 0.25, sin(_age * 1.6) * swing)), here)
		if share >= 1.0:
			_down = 0.0
			at = Transform3D(Basis(Vector3.UP, _age * 0.25), _to)
			StreakSound.at(&"crate_thud", _to, 0.0, 9.0)
			for i in 8:
				var out := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 8.0)
				Fx.puff(_to + out * 0.6 + Vector3.UP * 0.1, out + Vector3.UP * 0.2, 1.0, Color(0.45, 0.4, 0.32, 0.45))
			_use.position = _to + Vector3.UP * 0.55
			_use.enabled = true
		extra = 0.0
		return
	_down += delta
	extra = _down
	_call_bots(delta)
	if _down > WAITS:
		retire()


## One of the caller's bots goes for it; any bot standing over it takes it.
func _call_bots(delta: float) -> void:
	for who in keeper.game.fighters:
		var bot := who as Bot
		if bot == null or bot.down:
			continue
		var far := bot.global_position.distance_to(_to)
		if far < 1.9:
			_near[bot] = float(_near.get(bot, 0.0)) + delta
			if _near[bot] > 1.3 and _use.enabled:
				_take(bot)
				return
		elif bot.team == team and far < 30.0 and _sent.is_empty() and _down > 0.5:
			_sent.append(bot)
			var job := BotJob.new()
			job.kind = BotJob.Kind.HOLD
			job.at = _to
			job.hold = 2.5
			job.born = bot.world.time
			job.face = _to
			bot.brain.job = job
			bot.brain._job_step = 1


func _take(who: Fighter) -> void:
	_use.enabled = false
	var roll := randf()
	var prize := &""
	for id: StringName in PRIZES:
		roll -= PRIZES[id]
		if roll < 0.0:
			prize = id
			break
	if prize != &"" and not keeper.held(who).has(prize):
		keeper.give(who, prize)
	else:
		who.gear.refill()
		for gun in who.weapons:
			if gun.data:
				gun.ammo = gun.data.magazine
				gun.reserve = gun.data.reserve
		if who == keeper.game.player:
			keeper.game.told.emit("Full ammunition")
	GearSound.at(&"pick_up", _to)
	retire()


func _dress(_since: float, _delta: float, down: float) -> void:
	# Landed, the cloth folds over and is gone.
	_chute.visible = down < 1.6
	var fold := clampf(down / 1.4, 0.0, 1.0)
	_chute.scale = Vector3(1.0 + fold * 0.25, maxf(1.0 - fold * 0.93, 0.07), 1.0 + fold * 0.25)
	_chute.position = Vector3(fold * 1.3, 0.0, fold * 0.5)
