class_name Switchyard
extends BuiltMap
## Switchyard: a small goods station on the island at a clear winter noon. Four tracks run west to
## east and the wagons on them are the walls: between them three lanes, in the middle the signal
## cabin, in the south the goods shed with its loading platform, in the north the tank cars and the
## engine shed. One can walk through the open boxcars and crawl under the rest.


func _bounds() -> AABB:
	return AABB(Vector3(-31.0, -1.0, -22.0), Vector3(62.0, 9.0, 44.0))


func _plan_rect() -> Rect2:
	return Rect2(-32.0, -23.0, 64.0, 46.0)


func _sky() -> void:
	title = "Switchyard"
	SwitchyardLight.noon(self)


func _register() -> void:
	# The depot is small: larger squares of it cost far fewer draws than the culling loses.
	kit.chunk = 32.0
	kit.fine.chunk = 24.0


func _build() -> void:
	SwitchyardGround.build(self, kit)
	SwitchyardWagons.build(self, kit)
	SwitchyardCabin.build(self, kit)
	SwitchyardShed.build(self, kit)
	SwitchyardYard.build(self, kit)


func _surfaces(walls: ShaderMaterial) -> void:
	walls.set_shader_parameter(&"wet", 0.45)
	walls.set_shader_parameter(&"frost", 0.55)
	walls.set_shader_parameter(&"fill_open", Vector3(0.52, 0.68, 1.02))


func _live() -> void:
	# Small things are not worth drawing from across the yard.
	for view: Node in find_children("*", "MeshInstance3D", true, false):
		var mesh := view as MeshInstance3D
		if mesh.visibility_range_end > 25.0:
			mesh.visibility_range_end = 21.0
	for view: Node in find_children("*", "MultiMeshInstance3D", true, false):
		# The dry grass (it has no model's name).
		if str(view.get_meta(&"model", "")) == "":
			(view as MultiMeshInstance3D).visibility_range_end = 26.0
	SwitchyardHazards.place(self)
	SwitchyardGround.dress(self)
	SwitchyardWagons.dress(self)
	SwitchyardLight.scenery(self)


func _data() -> void:
	SwitchyardData.fill(self)


func bake_extra(space: PhysicsDirectSpaceState3D, wanted: PackedStringArray) -> void:
	if wanted.has("shade"):
		SwitchyardGround.bake_shade(space)


# ------------------------------------------------------------------ for tests/map.gd

func test_places() -> Array:
	return SwitchyardData.PLACES


func test_views() -> Array:
	return SwitchyardData.VIEWS


func test_routes() -> Array:
	return SwitchyardData.ROUTES


func test_starts() -> Array:
	return [Vector3(0.0, 2.85, -1.5), Vector3(2.0, 1.05, 16.0), Vector3(-13.0, 1.2, 3.2), Vector3(3.0, 0.05, -16.5), Vector3(17.0, 1.05, 11.0)]
