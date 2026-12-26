extends CanvasLayer
## What the player sees over the game. Placeholder: ammo only, to be replaced.

var player: Player
var _label := Label.new()


func _ready() -> void:
	add_child(_label)
	Events.player_spawned.connect(func(p: Player) -> void: player = p)


func _process(_delta: float) -> void:
	if player:
		_label.text = "%d / %d" % [player.weapon.ammo, player.weapon.reserve]
