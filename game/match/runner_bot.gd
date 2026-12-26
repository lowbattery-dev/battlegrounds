class_name RunnerBot
extends Fighter
## A stand-in for the real bots (game/bots): a fighter with a body, steered by a RunnerBrain.

var brain: RunnerBrain
var body := SoldierBody.new()
var _guns: Array[WeaponData] = []


static func make(for_team: int, called: String, guns: Array[WeaponData], mind: RunnerBrain) -> RunnerBot:
	var bot := RunnerBot.new()
	bot.team = for_team
	bot.display_name = called
	bot.brain = mind
	bot._guns = guns
	bot.scripted = true
	var shape := CollisionShape3D.new()
	shape.name = "Shape"
	bot.add_child(shape)
	var health := Health.new()
	health.name = "Health"
	health.regenerates = true
	bot.add_child(health)
	for label: String in ["Weapon", "Weapon2"]:
		var weapon := Weapon.new()
		weapon.name = label
		bot.add_child(weapon)
	return bot


func _ready() -> void:
	super()
	body.setup(team, health)
	add_child(body)
	spare_own_boxes()
	give(1, _guns[1])
	give(0, _guns[0])


func _think(delta: float) -> void:
	if not frozen:
		brain.think(self, delta)


## Bullets go from the eyes to where the body is looking.
func _on_fired(shot: int, end_point: Vector3) -> void:
	super(shot, end_point)
	if shot % 3 == 0:
		Fx.tracer(body.muzzle(), end_point)


func _process(delta: float) -> void:
	body.show_state(state, delta)
