extends BotBrain
## A bot's head when the mode gives it somewhere it must be: it shoots whoever it meets, but does not let a
## fight or a noise lead it away from the zone, the charge or the plant. A mode's sense file says where.

## Hurt below this, it takes cover like anyone.
const SHAKEN := 55.0
## Nearer than this to the place it stops pushing and fights.
const THERE := 1.6

## The place that matters, or INF when the usual habits will do.
var push := Vector3.INF
## The place is a box it has already reached: stay in it rather than chase.
var stay: bool = false
## Get there whatever happens, as with the fuse running out.
var all_out: bool = false


func reset() -> void:
	super()
	push = Vector3.INF
	stay = false
	all_out = false


func think(gap: float) -> void:
	super(gap)
	if push == Vector3.INF:
		return
	if all_out and bot.using != null:
		fight.end()
		mode = Mode.ON_JOB
	if mode == Mode.HUNT or mode == Mode.WATCH:
		mode = Mode.ON_JOB
	elif mode == Mode.COVER and (all_out or bot.health.current > SHAKEN):
		fight.end()
		mode = Mode.FIGHT


## Fighting on the way there: walk on while shooting.
func act(delta: float) -> void:
	super(delta)
	if push == Vector3.INF or stay or mode != Mode.FIGHT or bot.global_position.distance_to(push) < THERE:
		return
	bot.mover.go_to(push)
	var way := bot.mover.direction(delta)
	if way != Vector3.ZERO:
		bot.wish = way if all_out else (way + bot.wish * 0.5).limit_length(1.0)
