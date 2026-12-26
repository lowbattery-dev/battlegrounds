class_name Usable
extends Node3D
## Something worked by holding the use key: a bomb site, a crate, a lever, a door, someone's ropes. Put one
## where it is, say what the player reads and how long it takes, and listen for "used". Bots use it the
## same way: stand near, look at it and hold the key.

signal started(by: Fighter)
## Let go too early, walked off or died. Whatever was done is lost.
signal stopped(by: Fighter)
signal used(by: Fighter)

const GROUP := &"usables"
## How squarely it must be looked at, as a cosine.
const LOOKING := 0.82

## Read after "Hold F to".
@export var words: String = "use this"
## Read while it is being done.
@export var doing: String = ""
@export var seconds: float = 0.6
## How far from the eyes it can be worked, in metres.
@export var reach: float = 2.0
## Anything but zero makes it a place instead of a thing: a box round this node to stand in, wherever the eyes look.
@export var area := Vector3.ZERO
## The body kneels and stays put while doing it, as when arming a bomb.
@export var kneel: bool = false
@export var enabled: bool = true
## Who may use it: a function taking the Fighter. Left empty, everyone may.
var allowed := Callable()
## Who is at it now, and how far they are, 0 to 1.
var user: Fighter
var progress: float = 0.0


func _init() -> void:
	add_to_group(GROUP)


func open_to(who: Fighter) -> bool:
	if not enabled or not is_visible_in_tree() or (user != null and user != who):
		return false
	return not allowed.is_valid() or allowed.call(who)


## How well it is placed for this fighter, more is better, or -1 when it is out of reach.
func suits(who: Fighter) -> float:
	if area != Vector3.ZERO:
		var off := global_transform.affine_inverse() * who.global_position
		var inside := absf(off.x) <= area.x * 0.5 and absf(off.z) <= area.z * 0.5 and off.y > -0.6 and off.y < area.y
		return 0.1 if inside else -1.0
	var way := global_position - who.eyes()
	var far := way.length()
	if far > reach:
		return -1.0
	var looking := 1.0 if far < 0.05 else (-who.view().basis.z).dot(way / far)
	return looking if looking > LOOKING else -1.0


## The one this fighter would use now, or null.
static func best_for(who: Fighter) -> Usable:
	var best: Usable = null
	var most := 0.0
	for node: Usable in who.get_tree().get_nodes_in_group(GROUP):
		var fit := node.suits(who)
		if fit > most and node.open_to(who):
			most = fit
			best = node
	return best


func begin(by: Fighter) -> void:
	user = by
	progress = 0.0
	started.emit(by)


## True once it is done.
func advance(delta: float) -> bool:
	progress = minf(progress + delta / maxf(seconds, 0.01), 1.0)
	return progress >= 1.0


func finish() -> void:
	var by := user
	user = null
	progress = 0.0
	used.emit(by)


func give_up() -> void:
	var by := user
	user = null
	progress = 0.0
	stopped.emit(by)
