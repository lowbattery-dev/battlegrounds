extends Node3D
## The bomb itself: on a carrier's back, lying where it fell, or armed on a site with its lamp blinking,
## figures counting and a beep that quickens. It remembers where it has been, so a kill replay shows it.

enum State { NONE, CARRIED, DROPPED, PLANTED }

const MODEL := "res://match/modes/charge.res"
const SCREEN := preload("res://match/modes/charge_screen.gdshader")
const BEEP := preload("res://match/modes/beep.wav")
const BEEP_LAST := preload("res://match/modes/beep_last.wav")
## Where the lamp's dome and the display sit on the model.
const LAMP_AT := Vector3(0.118, 0.158, 0.092)
const DISPLAY_AT := Vector3(0.082, 0.147, -0.05)
const DISPLAY_SIZE := Vector2(0.088, 0.036)
## Heard from this far.
const HEARD := 30.0
## Seconds between beeps at the start of the fuse, and at its very end.
const SLOW := 1.2
const QUICK := 0.11
const LAMP_SECONDS := 0.09
const HISTORY := 32

var state: State = State.NONE
var carrier: Fighter
var planted: bool:
	get:
		return state == State.PLANTED
## 1 while the lamp is lit, falling away.
var lamp: float = 0.0
## Seconds left on the fuse, set by the mode.
var fuse: float = 0.0
## Somebody is setting it down or working on it: lie here, whoever carries it.
var set_at := Transform3D.IDENTITY
var being_set: bool = false

var _match: Match
var _model := Node3D.new()
var _dome := MeshInstance3D.new()
var _glow := OmniLight3D.new()
var _lamp_material := StandardMaterial3D.new()
var _figures: ShaderMaterial
var _sound := AudioStreamPlayer3D.new()
var _beep_in: float = 0.0
## What changed and when, on the recorder's clock: [time, state, carrier, place].
var _history: Array = []
var _seen := BodyState.new()


func _init(of: Match) -> void:
	_match = of
	process_priority = 70


func _ready() -> void:
	add_child(_model)
	_model.add_child(_case())
	var dome := SphereMesh.new()
	dome.radius = 0.0105
	dome.height = 0.019
	dome.radial_segments = 12
	dome.rings = 6
	_dome.mesh = dome
	_dome.position = LAMP_AT
	_lamp_material.albedo_color = Color(0.35, 0.02, 0.01)
	_lamp_material.roughness = 0.15
	_lamp_material.emission_enabled = true
	_lamp_material.emission = Color(1.0, 0.1, 0.04)
	_lamp_material.emission_energy_multiplier = 0.0
	_dome.material_override = _lamp_material
	_model.add_child(_dome)
	_glow.light_color = Color(1.0, 0.12, 0.05)
	_glow.omni_range = 1.6
	_glow.light_energy = 0.0
	_glow.position = LAMP_AT + Vector3.UP * 0.05
	_model.add_child(_glow)
	_figures = screen(_model, false)
	_sound.bus = &"World"
	_sound.max_distance = HEARD
	_sound.unit_size = 5.0
	_sound.attenuation_filter_cutoff_hz = 12000.0
	_model.add_child(_sound)
	visible = false


## The display on a model of the case. Returns its material, to set the figures on.
static func screen(on: Node3D, held: bool) -> ShaderMaterial:
	var glass := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = DISPLAY_SIZE
	glass.mesh = quad
	glass.position = DISPLAY_AT
	glass.rotation_degrees.x = -90.0
	var material := ShaderMaterial.new()
	material.shader = SCREEN
	material.set_shader_parameter(&"held", held)
	glass.material_override = material
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	on.add_child(glass)
	return material


## Minutes and seconds as the display wants them.
static func clock_figures(seconds: float) -> Vector4i:
	var left := ceili(maxf(seconds, 0.0))
	return Vector4i(left / 600, (left / 60) % 10, (left % 60) / 10, left % 10)


static func _case() -> MeshInstance3D:
	var out := MeshInstance3D.new()
	if ResourceLoader.exists(MODEL):
		var model := load(MODEL) as GunModel
		out.mesh = model.parts[&"body"]
		out.material_override = model.world_skin()
	else:
		var box := BoxMesh.new()
		box.size = Vector3(0.36, 0.14, 0.26)
		out.mesh = box
	return out


# ---------------------------------------------------------------- what happens to it

func carried_by(who: Fighter) -> void:
	_change(State.CARRIED, who, Transform3D.IDENTITY)


func drop(at: Vector3, yaw: float) -> void:
	_change(State.DROPPED, null, Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), at))


func plant(at: Vector3, yaw: float, seconds: float) -> void:
	fuse = seconds
	_beep_in = 0.4
	_change(State.PLANTED, null, Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), at))


func clear() -> void:
	being_set = false
	fuse = 0.0
	_change(State.NONE, null, Transform3D.IDENTITY)


## Where it is now.
func at() -> Vector3:
	if state == State.CARRIED and is_instance_valid(carrier):
		return carrier.global_position
	return position


func _change(to: State, who: Fighter, place: Transform3D) -> void:
	state = to
	carrier = who
	lamp = 0.0
	if to == State.DROPPED or to == State.PLANTED:
		transform = place
	var time: float = _match.recorder.clock if _match.recorder else 0.0
	_history.append([time, to, who, place])
	while _history.size() > HISTORY:
		_history.pop_front()


# ---------------------------------------------------------------- showing it

func _process(delta: float) -> void:
	var replaying := _match.replay.playing
	if replaying:
		_show_past(_match.replay.time)
	else:
		_show_now()
	_tick_lamp(delta, replaying)


func _show_now() -> void:
	if being_set:
		visible = _match.player.using == null
		global_transform = set_at
		return
	visible = state != State.NONE
	# Your own hands hold it in view while you defuse it (plant_hands.gd): not two of them.
	if state == State.PLANTED and _match.player.using != null and _match.player.using.kneel:
		visible = false
	if state == State.CARRIED:
		if not is_instance_valid(carrier) or carrier == _match.player:
			visible = false
			return
		var between := Engine.get_physics_interpolation_fraction()
		_on_back(carrier._prev_position.lerp(carrier.global_position, between), carrier.yaw, carrier.level)


func _show_past(time: float) -> void:
	var then: Array = []
	for entry: Array in _history:
		if entry[0] <= time:
			then = entry
	visible = not then.is_empty() and then[1] != State.NONE
	if not visible:
		return
	if then[1] != State.CARRIED:
		global_transform = then[3]
		return
	var card: MatchCard = _match.card(then[2]) if is_instance_valid(then[2]) else null
	if card == null or card.index == _match.replay.killer:
		visible = false
		return
	_match.recorder.sample(card.index, time, _seen)
	visible = not _seen.down
	_on_back(_seen.at, _seen.yaw, _seen.level)


## Strapped upright across the shoulders, lower as they crouch.
func _on_back(feet: Vector3, yaw: float, level: float) -> void:
	var facing := Basis(Vector3.UP, deg_to_rad(yaw))
	var low := clampf(level, 0.0, 1.0)
	var basis_ := facing * Basis(Vector3.RIGHT, deg_to_rad(80.0 - 25.0 * low))
	global_transform = Transform3D(basis_, feet + Vector3.UP * (1.24 - 0.46 * low) + facing.z * (0.17 + 0.1 * low))


func _tick_lamp(delta: float, replaying: bool) -> void:
	lamp = move_toward(lamp, 0.0, delta / LAMP_SECONDS)
	if state == State.PLANTED and fuse > 0.0 and not replaying:
		_beep_in -= delta
		if _beep_in <= 0.0:
			_beep_in = beep_gap(fuse)
			lamp = 1.0
			_sound.stream = BEEP_LAST if fuse < 10.0 else BEEP
			_sound.play()
	var shown := clock_figures(fuse) if state == State.PLANTED else (Vector4i(-1, -1, -1, -1) if not being_set else Vector4i(0, 0, 4, 5))
	_figures.set_shader_parameter(&"figures", shown)
	_lamp_material.emission_energy_multiplier = lamp * 5.0
	_glow.light_energy = lamp * 1.4
	_glow.visible = lamp > 0.0


## Slow at first, quickening all the way, and much quicker in the last ten seconds.
static func beep_gap(left: float) -> float:
	if left > 10.0:
		return lerpf(0.55, SLOW, clampf((left - 10.0) / 35.0, 0.0, 1.0))
	return lerpf(QUICK, 0.45, clampf(left / 10.0, 0.0, 1.0))
