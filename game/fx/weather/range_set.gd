extends Node3D
## The range's first set of water and weather: old puddles by the shed and on the yard's
## concrete, a damp floor and the moving sea in place of the flat one.

const Sea := preload("res://fx/weather/sea.gd")
const Scenery := preload("res://maps/range/range_scenery.gd")

var puddles := Puddles.new()
var sea := Sea.new()
var weather := Weather.new()
var _old_sea: MeshInstance3D


func _ready() -> void:
	_lay_water()
	weather.name = "Weather"
	weather.puddles = puddles
	add_child(weather)
	_swap_sea()
	_vents_and_edges()
	var land := Rect2(Scenery.WEST - 14.0, Scenery.NORTH - 14.0, Scenery.EAST - Scenery.WEST + 28.0, Scenery.SOUTH - Scenery.NORTH + 28.0)
	weather.setup(land, Scenery.SEA_LEVEL)


func _lay_water() -> void:
	puddles.name = "Puddles"
	add_child(puddles)
	# The firing line: in the ruts down range and on the apron behind.
	puddles.puddle(Vector3(1.3, 0.0, -6.4), Vector2(3.4, 4.4), 12.0)
	puddles.puddle(Vector3(-2.3, 0.0, -13.5), Vector2(1.8, 2.8), -8.0)
	puddles.puddle(Vector3(3.4, 0.0, -21.0), Vector2(2.2, 3.6), 4.0)
	puddles.puddle(Vector3(-9.5, 0.0, 6.0), Vector2(3.6, 2.4), 30.0)
	puddles.puddle(Vector3(0.8, 0.0, 9.6), Vector2(4.4, 3.0), -14.0)
	puddles.puddle(Vector3(3.6, 0.0, 33.0), Vector2(3.0, 5.0), 6.0)
	# Near the shed.
	puddles.puddle(Vector3(15.4, 0.0, -11.3), Vector2(3.4, 4.6), 22.0)
	puddles.puddle(Vector3(13.6, 0.0, -6.2), Vector2(2.0, 2.6), -35.0)
	puddles.puddle(Vector3(19.0, 0.0, -17.0), Vector2(2.8, 2.0), 0.0)
	# The yard's concrete, where it is open to the sky.
	var floor_y := RangeYard.FLOOR
	puddles.puddle(Vector3(12.6, floor_y, 10.4), Vector2(3.0, 2.6), 15.0)
	puddles.puddle(Vector3(16.8, floor_y, 6.6), Vector2(2.2, 2.0), -20.0)
	puddles.puddle(Vector3(22.6, floor_y, 16.6), Vector2(3.8, 3.0), 8.0)
	puddles.puddle(Vector3(25.6, floor_y, 20.6), Vector2(2.4, 2.8), -30.0)
	puddles.puddle(Vector3(11.6, floor_y, 15.0), Vector2(1.8, 2.4), 0.0)
	# Damp floor in the roofed room.
	puddles.floor_patch(Vector3(23.4, floor_y, 7.6), Vector2(6.0, 7.0), 4.0)
	puddles.finish()


## Steam from the shed, drips off the roofs' edges and spray where the waves break.
func _vents_and_edges() -> void:
	# A stove pipe on the range hut.
	weather.add_vent(Vector3(21.4, 3.3, -13.8))
	# The front of the firing line's roof, and the yard's two roofs.
	weather.add_drips(Vector3(-7.0, 3.0, -1.2), Vector3(7.0, 3.0, -1.2))
	weather.add_drips(Vector3(19.0, 3.12, 13.2), Vector3(28.0, 3.12, 13.2))
	weather.add_drips(Vector3(19.0, 3.12, 16.9), Vector3(10.0, 3.12, 16.9))
	# The feet of the sea stacks and a few spots under the western cliff.
	for spot: Vector2 in [Vector2(-55.8, -69.5), Vector2(-58.0, -65.4), Vector2(-66.4, -77.4), Vector2(-85.3, 10.5),
			Vector2(-42.8, -148.5), Vector2(-39.5, -42.0), Vector2(-39.0, -18.0), Vector2(-40.0, -66.0), Vector2(-39.0, 8.0)]:
		weather.add_surf(Vector3(spot.x, Scenery.SEA_LEVEL, spot.y))


## The flat sea the scenery laid gives way to the moving one.
func _swap_sea() -> void:
	for node: Node in get_parent().get_children():
		var old := node as MeshInstance3D
		if old == null or not old.mesh is PlaneMesh:
			continue
		var was := (old.mesh as PlaneMesh).material as ShaderMaterial
		if was == null or was.shader != Sea.MIRRORED:
			continue
		_old_sea = old
		sea.position = Vector3(0.0, old.position.y, 0.0)
		sea.name = "Sea"
		add_child(sea)
		var land := Rect2(Scenery.WEST - 2.0, Scenery.NORTH - 2.0, Scenery.EAST - Scenery.WEST + 4.0, Scenery.SOUTH - Scenery.NORTH + 4.0)
		sea.build(land, MapAtmosphere.noise(), was.get_shader_parameter(&"deep"), was.get_shader_parameter(&"far_water"))
		old.visible = false
		var suns := get_parent().find_children("*", "DirectionalLight3D", true, false)
		var worlds := get_parent().find_children("*", "WorldEnvironment", true, false)
		sea.light(suns[0] if not suns.is_empty() else null, (worlds[0] as WorldEnvironment).environment if not worlds.is_empty() else null)
		sea.set_stacks(PackedVector3Array([Vector3(-62.0, -70.0, 6.0), Vector3(-70.0, -78.0, 4.0),
				Vector3(-90.0, 10.0, 5.0), Vector3(-48.0, -150.0, 5.0)]))
		weather.sea = sea
		return
