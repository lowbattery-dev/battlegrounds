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
	# The scanned boulder, with snow lying on it.
	var rock := MapModels.mesh("boulder").duplicate() as Mesh
	for i in rock.get_surface_count():
		var was := rock.surface_get_material(i) as BaseMaterial3D
		var snowed := ShaderMaterial.new()
		snowed.shader = load("res://maps/relay/rock.gdshader")
		if was:
			snowed.set_shader_parameter(&"albedo_tex", was.albedo_texture)
		snowed.set_shader_parameter(&"snow_diff", load(RelayLight.ART + "snow_diff.jpg"))
		snowed.set_shader_parameter(&"snow_nor", load(RelayLight.ART + "snow_nor.jpg"))
		rock.surface_set_material(i, snowed)
	MapModels.register("rl_boulder", rock)


func _build() -> void:
	RelayGround.build(self, kit)
	RelayStation.build(self, kit)
	RelayOuter.build(self, kit)


func _surfaces(walls: ShaderMaterial) -> void:
	RelayLight.dress(walls)


func _live() -> void:
	RelayGround.snow(self)
	RelayScenery.build(self)
	RelayLight.live(self)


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
