extends TestDriver
## Pictures, films and timings of the wet work: puddles, the sea, sparks, rain and snow.
## Run: godot --fixed-fps 60 --position 4000,4000 --resolution 1280x720 --path game -- --test=wet
## --out=C:/folder [--part=views|rain|snow|sparks|sea|measure] [--before] [--only=name]

## Where to stand and look: name, at, facing (0 is -Z, 90 is -X), pitch.
const PLACES := [
	["line", Vector3(2.4, 0.0, -1.5), 4.0, -13.0],
	["shed", Vector3(9.8, 0.0, -2.0), -38.0, -12.0],
	["yard_north", Vector3(11.0, 0.05, 6.6), -122.0, -17.0],
	["yard_south", Vector3(20.6, 0.05, 14.2), -140.0, -17.0],
	["sea_west", Vector3(-32.4, 0.0, -36.0), 68.0, -11.0],
	["apron", Vector3(-5.0, 0.0, 6.0), -148.0, -12.0],
]

var part := "views"
var only := ""
var before := false
var wet_set: Node


func _run() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--part="):
			part = argument.trim_prefix("--part=")
		elif argument.begins_with("--only="):
			only = argument.trim_prefix("--only=")
		elif argument == "--before":
			before = true
	Settings.put(&"render_scale", 1.0)
	wet_set = main.map.get_node_or_null("RangeWet")
	if wet_set == null:
		for node: Node in main.map.get_children():
			if node.get_script() != null and (node.get_script() as Script).resource_path.ends_with("range_set.gd"):
				wet_set = node
	if before:
		_undo()
	await call("_" + part)


## Put the range back as it was: the flat sea, no water, nothing extra.
func _undo() -> void:
	Settings.put(&"reflections", false)
	Settings.put(&"weather_detail", false)
	wet_set.puddles.visible = false
	if wet_set._old_sea != null:
		wet_set._old_sea.visible = true
		wet_set.sea.visible = false
		var was := (wet_set._old_sea.mesh as PlaneMesh).material as ShaderMaterial
		was.shader = _flat_sea()


## The sea as it was before, for the "before" pictures and timings.
func _flat_sea() -> Shader:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode specular_schlick_ggx;

uniform sampler2D ripples : repeat_enable, filter_linear_mipmap;
uniform vec3 deep : source_color;
uniform vec3 far_water : source_color;
uniform vec4 shore;

varying vec3 spot;

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = spot.xz;
	float away = smoothstep(40.0, 320.0, length(VERTEX));
	vec2 a = p * 0.045 + TIME * vec2(0.011, 0.023);
	vec2 b = p * 0.13 - TIME * vec2(0.035, 0.019);
	const float STEP = 0.012;
	float h = texture(ripples, a).r + texture(ripples, b).r * 0.55;
	float hx = texture(ripples, a + vec2(STEP, 0.0)).r + texture(ripples, b + vec2(STEP, 0.0)).r * 0.55;
	float hz = texture(ripples, a + vec2(0.0, STEP)).r + texture(ripples, b + vec2(0.0, STEP)).r * 0.55;
	vec3 n = normalize(vec3((h - hx) * (3.6 - away * 3.0), 1.0, (h - hz) * (3.6 - away * 3.0)));
	vec2 off = max(vec2(shore.x - p.x, shore.y - p.y), p - shore.zw);
	float d = length(max(off, vec2(0.0)));
	float wash = sin(d * 1.6 - TIME * 1.4 + h * 6.0) * 0.5 + 0.5;
	float foam = (1.0 - smoothstep(2.0, 7.5, d + h * 2.0 - wash * 1.6)) * smoothstep(0.55, 0.85, h * 0.6 + wash * 0.35);
	vec3 colour = mix(deep, far_water, away) * (0.8 + h * 0.3);
	colour = mix(vec3(dot(colour, vec3(0.33))), colour, 0.8);
	ALBEDO = mix(colour, vec3(0.75, 0.78, 0.78), foam);
	ROUGHNESS = mix(mix(0.12, 0.34, away), 0.9, foam);
	SPECULAR = 0.5;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}
"""
	return shader


func _go(place: Array) -> void:
	await place_at(place[1], place[2], place[3])


func _views() -> void:
	for place: Array in PLACES:
		if only != "" and place[0] != only:
			continue
		await _go(place)
		await ticks(20)
		await snap(("before_" if before else "after_") + place[0])


func _weather() -> Weather:
	return wet_set.weather


func _height() -> void:
	await ticks(30)
	var height := _weather().height
	for spot: Array in [["spawn (under roof)", Vector2(0, 2)], ["down range", Vector2(1, -8)], ["yard open", Vector2(22, 17)],
			["yard roofed", Vector2(23.4, 7.6)], ["yard sw roofed", Vector2(14, 20)], ["off the island", Vector2(-48, -36)],
			["hut roof", Vector2(20, -13)]]:
		print("%s: %.2f" % [spot[0], height.at(spot[1].x, spot[1].y)])


## Frames of a moving thing, to be laid out as a film sheet.
func _film(name_: String, frames: int, step: int) -> void:
	for i in frames:
		await ticks(step)
		await snap("%s_%02d" % [name_, i])


func _rain() -> void:
	var weather := _weather()
	weather.change_seconds = 0.1
	for strength: Array in [["light", 0.33], ["medium", 0.66], ["heavy", 1.0]]:
		if only != "" and only != strength[0]:
			continue
		weather.rain = strength[1]
		weather.settle()
		await _go(PLACES[2])
		await ticks(60)
		await snap("rain_%s_yard" % strength[0])
	if only == "" or only == "film":
		weather.rain = 1.0
		weather.settle()
		await _go(PLACES[0])
		await ticks(40)
		await _film("rainfilm", 12, 3)
		await _go(PLACES[1])
		await ticks(30)
		await snap("rain_shed")
		await _go(["shelter", Vector3(0.0, 0.0, 2.0), 0.0, -4.0])
		await ticks(30)
		await snap("rain_under_roof")
	if only == "scope":
		weather.rain = 0.9
		weather.settle()
		player.give(0, load("res://weapons/data/l96a1.tres") if ResourceLoader.exists("res://weapons/data/l96a1.tres") else player.weapon.data)
		await _go(PLACES[0])
		await ticks(60)
		hold([&"aim"])
		await ticks(90)
		await snap("rain_scope")


func _snow() -> void:
	var weather := _weather()
	weather.change_seconds = 0.1
	weather.snow = 0.8
	weather.settle()
	for place: Array in [PLACES[2], PLACES[0], PLACES[1]]:
		await _go(place)
		await ticks(90)
		await snap("snow_" + place[0])
	await _film("snowfilm", 6, 8)


func _sea() -> void:
	if only == "spray":
		var weather := _weather()
		await _go(["spray", Vector3(-32.9, 0.0, -66.0), 88.0, -12.0])
		for i in 3:
			var waited := 0
			while weather.sea.height(Vector3(-55.8, 0.0, -69.5)) > 0.0 and waited < 900:
				await ticks(1)
				waited += 1
			while weather.sea.height(Vector3(-55.8, 0.0, -69.5)) <= 0.11 and waited < 1800:
				await ticks(1)
				waited += 1
			await ticks(16)
			await snap("spray_%d" % i)
		return
	await _go(["sea", Vector3(-32.9, 0.0, -62.0), 80.0, -13.0])
	await _film("seafilm", 8, 9)
	await _go(PLACES[4])
	await _film("seawest", 8, 30)


func _sparks() -> void:
	await _go(["sparks", Vector3(-4.6, 0.0, -1.3), 62.0, -22.0])
	hold([&"fire"])
	await _film("sparkfilm", 4, 4)
	hold([])
	await _go(["blast", Vector3(1.0, 0.0, -3.0), 0.0, -6.0])
	var at := Vector3(0.6, 0.1, -12.0)
	Fx.explosion(at, 5.0)
	await _film("blastfilm", 12, 9)
	await _go(["metal", Vector3(14.0, 0.05, 9.0), 0.0, -12.0])
	var wall := Vector3(14.0, 1.2, 4.6)
	for i in 8:
		Fx.impact(wall + Vector3(i * 0.05 - 0.2, 0.0, 0.0), Vector3.BACK, &"metal", Vector3.FORWARD, null)
		await ticks(2)
	await _film("metalfilm", 6, 6)


var _gpu := 0.0
var _script := 0.0


## Average GPU and script time of the next frames, in milliseconds.
func _sample(frames: int = 60) -> void:
	var rid := get_viewport().get_viewport_rid()
	var weather := _weather()
	await ticks(8)
	_gpu = 0.0
	_script = 0.0
	for i in frames:
		await RenderingServer.frame_post_draw
		_gpu += RenderingServer.viewport_get_measured_render_time_gpu(rid) / frames
		var bits_cost: int = weather.bits.cost if weather.bits != null else 0
		_script += (weather.cost + bits_cost + weather.litter.cost) / 1000.0 / frames


## Turn something on and off several times over and report the middle difference.
func _compare(label: String, on: Callable, off: Callable, rounds: int = 7) -> void:
	var costs: Array[float] = []
	var scripts: Array[float] = []
	var base: Array[float] = []
	var with_: Array[float] = []
	for i in rounds:
		off.call()
		await _sample()
		var gpu_off := _gpu
		var script_off := _script
		on.call()
		await _sample()
		costs.append(_gpu - gpu_off)
		scripts.append(_script - script_off)
		base.append(gpu_off)
		with_.append(_gpu)
	for list: Array[float] in [costs, scripts, base, with_]:
		list.sort()
	# Other programs share this laptop and only ever add time, so the fastest round of each side
	# is the fairest comparison when the rounds spread widely.
	print("COST best %-34s gpu %+5.2f ms" % [label, with_[0] - base[0]])
	var mid := rounds / 2
	print("COST %-34s off %5.2f on %5.2f  gpu %+5.2f ms (%+.2f..%+.2f)  script on %.2f off %.2f" % [label, base[mid], with_[mid],
			costs[mid], costs[0], costs[-1], scripts[mid], 0.0])


## Water as it was before this work against water as it is now.
func _water(on: bool) -> void:
	wet_set.puddles.visible = on
	wet_set.sea.visible = on
	wet_set._old_sea.visible = not on


func _measure() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	var weather := _weather()
	weather.change_seconds = 0.01
	var old := (wet_set._old_sea.mesh as PlaneMesh).material as ShaderMaterial
	old.shader = _flat_sea()
	for scale: float in [1.0, 0.67]:
		if only != "" and only != str(scale):
			continue
		Settings.put(&"render_scale", scale)
		print("COST render scale ", scale)
		for place: Array in [PLACES[0], PLACES[2], PLACES[4], ["sea_east", Vector3(57.0, 0.0, -30.0), -90.0, -14.0]]:
			await _go(place)
			await ticks(30)
			var name_: String = place[0]
			await _compare(name_ + " water vs old", _water.bind(true), _water.bind(false))
			await _compare(name_ + " reflections switch", Settings.put.bind(&"reflections", true), Settings.put.bind(&"reflections", false))
			await _compare(name_ + " weather_detail switch", Settings.put.bind(&"weather_detail", true), Settings.put.bind(&"weather_detail", false))
	Settings.put(&"render_scale", 0.67)
	for place: Array in [PLACES[0], PLACES[2]]:
		await _go(place)
		var name_: String = place[0]
		for strength: float in [0.33, 1.0]:
			await _compare("%s rain %.2f" % [name_, strength], func() -> void:
				weather.rain = strength
				weather.settle(), func() -> void:
				weather.rain = 0.0
				weather.settle())
		await _compare(name_ + " snow 0.8", func() -> void:
			weather.snow = 0.8
			weather.settle(), func() -> void:
			weather.snow = 0.0
			weather.settle())
	# A blast with everything it throws, on and off the detail switch.
	await _go(PLACES[0])
	for detail: bool in [false, true, false, true]:
		Settings.put(&"weather_detail", detail)
		Fx.clear()
		await ticks(30)
		Fx.explosion(Vector3(1.0, 0.1, -9.0), 5.0)
		await _sample(70)
		print("COST blast detail=%s  gpu %.2f ms  script %.2f ms  bits alive at end %d" % [detail, _gpu, _script, weather.bits.alive()])
	Settings.put(&"weather_detail", true)
	Fx.clear()
	for i in 200:
		weather.bits.emit(0, Vector3(randf_range(-2, 2), 1.5, randf_range(-6, -3)), Vector3(randf_range(-4, 4), randf_range(0, 5), randf_range(-4, 4)), 3.0, 0.01)
	await _sample(60)
	print("COST 200 sparks bouncing: script %.2f ms" % _script)
	print("COST draw calls %d  primitives %d" % [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])


## Leaves on the ground, then blown about by a blast; drips; and both switches off.
func _extras() -> void:
	await _go(["leaves", Vector3(-9.0, 0.0, 8.0), 140.0, -30.0])
	await ticks(30)
	await snap("leaves_lying")
	var ahead := player.global_position - player.global_basis.z * 0.0 + Basis(Vector3.UP, deg_to_rad(140.0)) * Vector3(0, 0, -6)
	Fx.explosion(ahead, 5.0)
	await _film("leaves", 3, 14)
	await _go(["drips", Vector3(22.5, 0.05, 19.5), 0.0, 4.0])
	_weather().rain = 0.5
	_weather().settle()
	await ticks(90)
	await snap("drips")
	await _go(["under", Vector3(0.0, 0.0, 2.6), 0.0, -12.0])
	await ticks(30)
	await snap("under_roof")
	_weather().rain = 0.0
	_weather().settle()
	Settings.put(&"reflections", false)
	Settings.put(&"weather_detail", false)
	Fx.clear()
	await _go(PLACES[3])
	await ticks(30)
	await snap("off_yard")
	await _go(PLACES[4])
	await snap("off_sea")
	Fx.impact(Vector3(20.6, 0.05, 11.0), Vector3.UP, &"metal", Vector3.DOWN, null)
