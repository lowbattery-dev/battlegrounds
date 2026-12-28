class_name Relay
extends BuiltMap
## Relay: a radio station on a snowy ridge at blue dusk, north up (-z). The long outer track with the
## mast and the two dishes lies north, the control building in the middle, the cable trench south and
## the ridge falls away into the valley beyond. This file sets the light and asks each part to build
## itself; maps/common/built_map.gd does the rest.


func _bounds() -> AABB:
	return AABB(Vector3(-34.0, -2.2, -25.0), Vector3(68.0, 12.2, 47.0))


func _plan_rect() -> Rect2:
	return Rect2(-33.0, -24.0, 66.0, 46.0)


func _sky() -> void:
	title = "Relay"
	RelayLight.dusk(self)


func _register() -> void:
	# The sun is five degrees up: only the big things' shadows are seen, and plain boxes throw them.
	kit.casts_shadows = false
	kit.chunk = 24.0
	kit.fine.chunk = 22.0
	# The scanned boulder, with snow lying on it.
	var rock := ArrayMesh.new()
	var scanned := MapModels.mesh("boulder") as ArrayMesh
	for i in scanned.get_surface_count():
		var was := scanned.surface_get_material(i) as BaseMaterial3D
		rock.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _lighter(scanned, i, 420))
		var snowed := ShaderMaterial.new()
		snowed.shader = load("res://maps/relay/rock.gdshader")
		if was:
			snowed.set_shader_parameter(&"albedo_tex", was.albedo_texture)
		snowed.set_shader_parameter(&"snow_diff", load(RelayLight.ART + "snow_diff.jpg"))
		rock.surface_set_material(i, snowed)
	MapModels.register("rl_boulder", rock)


## A surface of a scanned mesh with at most about so many triangles, using the lighter versions the
## import made for seeing from far off.
func _lighter(mesh: ArrayMesh, surface: int, most: int) -> Array:
	var arrays := mesh.surface_get_arrays(surface)
	var full: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	if full.size() / 3 <= most:
		return arrays
	var wide := 2 if (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() <= 65535 else 4
	var best := full
	for lod: Dictionary in RenderingServer.mesh_get_surface(mesh.get_rid(), surface).get("lods", []):
		var bytes: PackedByteArray = lod.index_data
		var index := PackedInt32Array()
		for k in bytes.size() / wide:
			index.append(bytes.decode_u16(k * 2) if wide == 2 else bytes.decode_u32(k * 4))
		if not index.is_empty():
			best = index
		if index.size() / 3 <= most:
			break
	print("boulder ", full.size() / 3, " to ", best.size() / 3, " triangles")
	arrays[Mesh.ARRAY_INDEX] = best
	return arrays


func _build() -> void:
	RelayGround.build(self, kit)
	RelayStation.build(self, kit)
	RelayOuter.build(self, kit)
	RelayShadows.build(kit)


func _surfaces(walls: ShaderMaterial) -> void:
	RelayLight.dress(walls)


func _live() -> void:
	RelayGround.snow(self)
	RelayScenery.build(self)
	RelayLight.live(self)
	_hazards()
	# Small things are gone beyond twenty metres or so.
	for view: Node in find_children("*", "GeometryInstance3D", true, false):
		var thing := view as GeometryInstance3D
		if is_equal_approx(thing.visibility_range_end, 30.0):
			thing.visibility_range_end = 22.0


## Things that break or blow up come from fx/hazards.gd, once the game has it: fuel drums, gas
## bottles and the glass in the wide windows upstairs.
func _hazards() -> void:
	if not ResourceLoader.exists("res://fx/hazards.gd"):
		return
	var hazards: GDScript = load("res://fx/hazards.gd")
	for spot: Array in [[Vector3(19.4, 0.0, 11.0), 0.3], [Vector3(-2.2, 0.0, -11.2), 1.9], [Vector3(-19.4, 0.0, 9.0), 0.8], [Vector3(18.0, 0.0, -18.0), 2.4]]:
		hazards.call(&"drum", self, spot[0], spot[1])
	hazards.call(&"bottle", self, Vector3(2.4, 0.0, 5.82), 0.0)
	hazards.call(&"bottle", self, Vector3(12.0, 0.0, -0.32), PI)
	# Glass would stand between the lamps and the snow while the light is being worked out.
	if rebuild:
		return
	var high := RelayStation.UP + 1.65
	for face: float in [-1.0, 1.0]:
		for hole: Array in [[-5.6, 2.7], [-1.0, 3.0], [3.4, 2.6]]:
			hazards.call(&"pane", self, Transform3D(Basis(Vector3.UP, 0.0 if face > 0.0 else PI), Vector3(hole[0], high, face * 5.42)), Vector2(hole[1] - 0.1, 1.34))
	hazards.call(&"pane", self, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-9.92, high, -0.5)), Vector2(2.3, 1.34))
	hazards.call(&"pane", self, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(5.92, high, -3.1)), Vector2(1.7, 1.34))


func _data() -> void:
	RelayData.fill(self)


# ------------------------------------------------------------------ for tests/map.gd

## Places the pictures are taken from: name, feet, the way looked, pitch in radians.
func test_places() -> Array:
	return [["01_west_start", Vector3(-30.0, 0.0, -3.4), -90.0, 0.04], ["02_east_start", Vector3(29.6, 0.0, -5.6), 80.0, 0.06],
			["03_track_w", Vector3(-27.0, 0.0, -13.0), -84.0, 0.08], ["04_track_e", Vector3(27.0, 0.0, -14.0), 96.0, 0.06],
			["05_dishes", Vector3(-8.0, 0.0, -10.0), 52.0, 0.3], ["06_mast", Vector3(4.0, 0.0, -9.0), -52.0, 0.34],
			["07_station_nw", Vector3(-17.0, 0.0, -10.0), -128.0, 0.12], ["08_station_se", Vector3(15.0, 0.0, -1.0), 82.0, 0.12],
			["09_lower_floor", Vector3(-8.8, 0.0, 2.6), -96.0, -0.04], ["10_control_room", Vector3(4.4, RelayStation.UP, -1.6), 108.0, -0.08],
			["11_window_view", Vector3(-1.0, RelayStation.UP, 3.0), 180.0, -0.06], ["12_trench", Vector3(-23.0, -1.65, 13.0), -90.0, 0.04],
			["13_trench_bridge", Vector3(18.0, -1.65, 13.0), 90.0, 0.1], ["14_south", Vector3(-14.0, 0.0, 8.0), -108.0, 0.04],
			["15_site_b", Vector3(8.0, 0.0, 10.0), -70.0, 0.02], ["16_valley", Vector3(2.0, 0.0, 18.0), 180.0, -0.04],
			["17_west_sky", Vector3(8.0, 0.0, -6.0), 112.0, 0.1], ["18_east_stair", Vector3(14.0, 0.0, 6.6), 62.0, 0.2]]


func test_views() -> Array:
	return [[Vector3(-27.0, 7.5, 9.0), Vector3(-2.0, 3.0, -4.0)], [Vector3(27.0, 6.0, -5.0), Vector3(-4.0, 3.5, -8.0)],
			[Vector3(-4.0, 5.0, -21.0), Vector3(12.0, 3.0, 4.0)]]


func test_routes() -> Array:
	return [["track", Vector3(1.0, 0.0, -17.6)], ["station", Vector3(-2.0, 0.0, 0.6)], ["trench", Vector3(1.0, -1.65, 12.0)]]


func test_ceiling() -> float:
	return 7.0
