class_name RangeArmoury
extends Object
## The armoury stand under the roof: a table and a rack holding real guns from the game's
## own models, thinned down since they only lie there, with ammunition and tools.

const Props := preload("res://maps/common/map_props.gd")
const X := 3.9
const Z := 3.5
## Each gun is thinned to about this many triangles.
const TRIANGLES := 3500
const MODELS := "res://weapons/models/%s.res"
## The thinned copies, kept by art/world/bake_map.gd: thinning at every start is slow.
const THIN := "res://art/world/armoury_%s.res"
## Which lie on the rack: row from the bottom, then left and right. The first that exists wins.
const RACK := [["ak47"], ["mp5k", "uzi"], ["m14", "galil"], ["famas", "commando"], ["fnfal", "m16"], ["psg1", "m60"]]


static func build(map: Node3D, kit: MapKit) -> void:
	var real := MapModels.size("table")
	kit.model("table", Transform3D(Basis.from_scale(Vector3(2.0 / real.x, 0.895 / real.y, 0.72 / real.z)), Vector3(X, 0.0, Z)))
	kit.collide_box(Transform3D(Basis.IDENTITY, Vector3(X, 0.86, Z)), Vector3(2.0, 0.07, 0.72), &"wood")
	kit.collide_box(Transform3D(Basis.IDENTITY, Vector3(X, 0.42, Z)), Vector3(1.96, 0.82, 0.66), &"wood")
	kit.contact(Vector3(X, 0, Z), Vector2(2.0, 0.7), 0.0, 0.45, 0.3)
	# The rack: three timber uprights, a back of boards and pegs under every gun.
	for x: float in [-1.05, 0.0, 1.05]:
		kit.box(Vector3(X + x, 0.95, 4.14), Vector3(0.08, 1.9, 0.07), Props.DARK_WOOD, &"wood", 0.0, 0.0)
	for y: float in [1.02, 1.36, 1.70]:
		kit.box(Vector3(X, y, 4.17), Vector3(2.1, 0.11, 0.025), Props.WOOD.darkened(0.25), &"", 0.0, 0.0)
	kit.collide_box(Transform3D(Basis.IDENTITY, Vector3(X, 0.95, 4.12)), Vector3(2.1, 1.9, 0.12), &"wood")
	# Nobody climbs the rack towards the roof.
	kit.collide_people(Transform3D(Basis.IDENTITY, Vector3(X, 2.45, 4.1)), Vector3(2.2, 1.1, 0.3))
	var facing := Basis(Vector3.UP, PI)
	kit.board("armoury", Transform3D(facing, Vector3(X, 2.17, 4.1)), 0.42, Color("3b332a"), &"", 0.04)
	# And a board on the front beam that is seen from the spot the range starts at.
	kit.board("armoury_small", Transform3D(Basis.IDENTITY, Vector3(5.95, 2.66, -0.72)), 0.26, Color("2a2723"), &"", 0.04)

	# Side on to whoever stands at the table, muzzles all one way.
	var side_on := Basis(Vector3.UP, PI * 0.5)
	for i in RACK.size():
		var slot := Vector3(X - 0.52 + (i % 2) * 1.04, 1.1 + (i / 2) * 0.34, 4.07)
		_lay(map, RACK[i], Transform3D(side_on, slot))
		for x: float in [-0.22, 0.14]:
			kit.box(slot + Vector3(x, -0.075, 0.03), Vector3(0.035, 0.025, 0.11), Props.STEEL, &"", 0.0, 0.0, MapMaterials.Kind.METAL)
	# On the table: a machine gun lying on its side, two pistols, magazines and rounds.
	var flat := Basis(Vector3.FORWARD, PI * 0.5)
	_lay(map, ["hk21", "m60", "rpk"], Transform3D(Basis(Vector3.UP, deg_to_rad(97.0)) * flat, Vector3(X + 0.28, 0.935, Z + 0.05)))
	_lay(map, ["m1911"], Transform3D(Basis(Vector3.UP, deg_to_rad(38.0)) * flat, Vector3(X - 0.62, 0.915, Z - 0.14)))
	_lay(map, ["m1911"], Transform3D(Basis(Vector3.UP, deg_to_rad(-22.0)) * flat, Vector3(X - 0.3, 0.915, Z - 0.17)))
	var random := RandomNumberGenerator.new()
	random.seed = 31
	for i in 26:
		var at := Vector3(X - 0.55 + random.randfn(0.0, 0.08), 0.902, Z + 0.1 + random.randfn(0.0, 0.05))
		kit.model("brass", Transform3D(Basis(Vector3.UP, random.randf() * TAU), at))
	kit.model("ammo_box", Transform3D(Basis(Vector3.UP, 0.25), Vector3(X - 0.82, 0.895, Z + 0.14)))
	kit.model("ammo_box", Transform3D(Basis(Vector3.UP, -0.1), Vector3(X + 0.86, 0.895, Z + 0.16)))


## Lays one gun down, its middle at xf. Ids that are not there are skipped.
static func _lay(map: Node3D, ids: Array, xf: Transform3D) -> void:
	for id: String in ids:
		var mesh: ArrayMesh
		if ResourceLoader.exists(THIN % id) and not MapKit.baking:
			mesh = load(THIN % id)
		elif ResourceLoader.exists(MODELS % id):
			mesh = _thinned(load(MODELS % id) as GunModel)
			if MapKit.baking:
				ResourceSaver.save(mesh, THIN % id, ResourceSaver.FLAG_COMPRESS)
		if mesh == null:
			continue
		var view := MeshInstance3D.new()
		view.mesh = mesh
		view.transform = xf.translated_local(-mesh.get_aabb().get_center())
		view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		view.visibility_range_end = 28.0
		map.add_child(view)
		return


## All the parts of a gun as one mesh of a few thousand triangles.
static func _thinned(model: GunModel) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for part: StringName in [&"body", &"magazine", &"bolt", &"barrels", &"cylinder", &"pump", &"handle", &"trigger", &"hammer", &"cover"]:
		if model.parts.has(part):
			for i in model.parts[part].get_surface_count():
				tool.append_from(model.parts[part], i, Transform3D.IDENTITY)
	var arrays := tool.commit_to_arrays()
	var whole := ImporterMesh.new()
	whole.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays)
	whole.generate_lods(60.0, 60.0, [])
	# The finest of the ready-made rough copies that is small enough.
	var best := PackedInt32Array()
	for i in whole.get_surface_lod_count(0):
		var indices := whole.get_surface_lod_indices(0, i)
		if best.is_empty() or (indices.size() <= TRIANGLES * 3 and (best.size() > TRIANGLES * 3 or indices.size() > best.size())) \
				or (best.size() > TRIANGLES * 3 and indices.size() < best.size()):
			best = indices
	if not best.is_empty():
		arrays[Mesh.ARRAY_INDEX] = best
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, _material(model))
	return mesh


## The gun's own three pictures on a plain material: here it is scenery, not held.
static func _material(model: GunModel) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	var skin := model.skin as ShaderMaterial
	if skin == null:
		material.vertex_color_use_as_albedo = true
		material.vertex_color_is_srgb = true
		material.roughness = 0.5
		material.metallic = 0.4
		return material
	var orm: Texture2D = skin.get_shader_parameter(&"orm_map")
	material.albedo_texture = skin.get_shader_parameter(&"colour_map")
	material.normal_enabled = true
	material.normal_texture = skin.get_shader_parameter(&"normal_map")
	material.ao_enabled = true
	material.ao_texture = orm
	material.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	material.roughness_texture = orm
	material.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	material.metallic = 1.0
	material.metallic_texture = orm
	material.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	return material
