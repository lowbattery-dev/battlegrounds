extends ColorRect
## Under everything else on the screen: grey in the countdown and over a Bomb round's card, coming back
## to colour as play begins.

var game: Match


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var drain := ShaderMaterial.new()
	drain.shader = preload("res://ui/match/grey.gdshader")
	drain.set_shader_parameter(&"amount", 0.0)
	material = drain


func _process(delta: float) -> void:
	var drain := material as ShaderMaterial
	var over := false
	if game is BombMode:
		var mode := game as BombMode
		over = mode.phase == Match.Phase.PLAYING and mode.round_state == BombMode.Round.OVER and not mode.cinematic() and not mode.fast
	var wanted := 1.0 if game.phase <= Match.Phase.COUNTDOWN or over else 0.0
	var now: float = move_toward(drain.get_shader_parameter(&"amount"), wanted, delta * 2.0)
	drain.set_shader_parameter(&"amount", now)
	visible = now > 0.0
