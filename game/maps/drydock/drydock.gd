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
	DrydockLight.morning(self)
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
	DrydockBaked.shade(self)
	DrydockFittings.live(self)
	DrydockScenery.build(self)
	DrydockWater.build(self)
	DrydockData.fill(self)
	_navigation()
	_plan_picture()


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
