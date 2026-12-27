class_name Drydock
extends BattleMap
## Drydock: a small ship-repair yard on Tessaly Reach at dawn. Three routes run west to east: the
## open quay with the crane (north), the dry dock with a half-plated hull you walk through (middle)
## and the sheds and offices (south). This file sets the light, asks each part to build itself and
## hands matches and bots what they need to know. Heavy work is done ahead by maps/drydock/bake.gd.

const DIR := "res://maps/drydock/"
## Nobody gets this low: the dock floor is at -1.6.
const FLOOR_LIMIT := -4.0

## Lamps that are baked into the light: where, colour, how far they reach and how strong.
var lamps: Array = []
## Extra ways for bots: pairs of points joined by a climb (from, to).
var climbs: Array = []
var kit := DrydockKit.new()
## bake.gd sets this: build everything afresh and keep the drawing.
var rebuild := false
## The lettering asked for while building (bake.gd paints the sheet from it).
var words: Array = []


func _ready() -> void:
	title = "Drydock"
	floor_limit = FLOOR_LIMIT
	_sky_and_sun()
	add_child(kit)
	kit.lamps = lamps
	kit.chunk = 18.0
	kit.fine = DrydockKit.new()
	kit.fine.lamps = lamps
	kit.fine.words = kit.words
	kit.fine.casts_shadows = false
	kit.fine.chunk = 16.0
	add_child(kit.fine)
	DrydockSurf.register()
	var kept := null if rebuild else DrydockBaked.load_kept()
	if kept:
		# The drawing is already made: the builders now only lay colliders.
		kit._skip = true
		kit.fine._skip = true
	DrydockGround.build(self, kit)
	DrydockHull.build(self, kit)
	DrydockQuay.build(self, kit)
	DrydockSheds.build(self, kit)
	DrydockYard.build(self, kit)
	DrydockWalls.build(self, kit)
	DrydockFittings.build(self, kit)
	DrydockScatter.build(self, kit)
	kit.finish()
	kit.fine.finish()
	if kept:
		add_child(kept)
	else:
		# Small things are not worth drawing from across the yard.
		for view: Node in kit.fine.get_children():
			if view is GeometryInstance3D:
				(view as GeometryInstance3D).visibility_range_end = 27.0
				(view as GeometryInstance3D).visibility_range_end_margin = 3.0
	if rebuild:
		print("drawing ", error_string(DrydockBaked.keep([kit, kit.fine])))
	words = kit.words
	DrydockSigns.hang(self, words)
	DrydockLight.apply(self, DIR + "light.res")
	DrydockSurf.dress(self, DIR + "light.res")
	DrydockFittings.live(self)
	DrydockScenery.build(self)
	DrydockWater.build(self)
	DrydockData.fill(self)
	_navigation()
	_plan_picture()


func _sky_and_sun() -> void:
	var air := MapAtmosphere.new()
	# Living cloud when it is switched on, the photograph when not: both a burning dawn.
	air.weather = _dawn()
	air.sky_picture = DIR + "sky.hdr"
	# The photograph's sun is this far round it; the light stands a little higher than it looks,
	# or the whole yard would lie in shade.
	air.picture_sun_at = 0.613
	air.sun_height = 14.0
	air.sun_turn = 158.0
	air.sun_color = Color(1.0, 0.64, 0.38)
	air.sun_energy = 2.3
	air.sky_energy = 0.9
	air.ambient_energy = 2.0
	air.fog_color = Color("b7969a")
	air.fog_density = 0.0022
	air.hands_light = 1.3
	add_child(air)
	for child in air.get_children():
		if child is WorldEnvironment:
			var environment := (child as WorldEnvironment).environment
			# Cold blue shade against the orange sun.
			environment.ambient_light_color = Color("7f93b8")
			environment.fog_sun_scatter = 0.25
			environment.fog_aerial_perspective = 0.6
			var sky := environment.sky.sky_material as ShaderMaterial
			if not Settings.values.get(&"clouds", true):
				sky.set_shader_parameter(&"haze", Color("d9a68c"))
				sky.set_shader_parameter(&"sun_glow", Color("ffab62"))
		elif child is DirectionalLight3D:
			(child as DirectionalLight3D).directional_shadow_max_distance = 28.0
	if ResourceLoader.exists(DIR + "surroundings.res"):
		RenderingServer.global_shader_parameter_set(&"surroundings", load(DIR + "surroundings.res"))
	add_child(Grade.new({&"contrast": 1.05, &"saturation": 0.95}))


## The shared dawn, opened on a clear sun with broken cloud round it.
func _dawn() -> SkyWeather:
	var weather := SkyWeather.dawn()
	weather.start = Vector2(8100.0, 4950.0)
	return weather


func _exit_tree() -> void:
	# The range mirrors its own surroundings.
	RenderingServer.global_shader_parameter_set(&"surroundings", load("res://weapons/viewmodel/surroundings_day.res"))


func _navigation() -> void:
	region = NavigationRegion3D.new()
	region.name = "Walk"
	if ResourceLoader.exists(DIR + "navigation.res"):
		region.navigation_mesh = load(DIR + "navigation.res")
	add_child(region)
	for climb: Array in climbs:
		var link := NavigationLink3D.new()
		link.start_position = climb[0]
		link.end_position = climb[1]
		link.bidirectional = true
		add_child(link)


func _plan_picture() -> void:
	plan_rect = Rect2(-32.0, -23.0, 64.0, 46.0)
	if ResourceLoader.exists(DIR + "plan.png"):
		plan = load(DIR + "plan.png")
