extends Node3D
## What mission 1 adds to Drydock: the slip with its mud, weed, chain, ladder and gate, the drying nets,
## the things left in the harbour office, the tower and beacon to take bearings on, the crane walk, the
## loudspeaker, the fuel hut's door, the load on the crane, and the lamp house with its pump.

const Kit := preload("res://story/levels/level1/kit.gd")
const Props := preload("res://maps/common/map_props.gd")

# ---------------------------------------------------------------- where things are

## The lane walls stop only the player: the friends' paths do not know about them.
const PLAYER_ONLY := 6
const START := Vector3(-28.6, 0.05, 5.8)
## The player is past each part of the lesson when north of (less than) these.
const SPRINT_Z := 4.4
const CHAIN_Z := 1.2
const LEDGE_Z := -2.6
const TOP := Vector3(-28.6, 0.05, -4.6)
const GATE := Vector3(-28.6, 0.0, -6.2)
const TOWER := Vector3(-14.0, 17.0, -58.0)
const BEACON := Vector3(-44.0, 5.5, -2.0)
const DESK := Vector3(-3.0, 0.8, 12.0)
const NETS := [-19.0, -14.0, -9.5]
const NET_Z := 8.9
## The planks over the dock's north side that two of theirs shoot from.
const WALK := Vector3(-10.0, 2.5, -11.6)
const HORN := Vector3(10.6, 0.0, -10.9)
const HUT_DOOR := Vector3(24.1, 0.0, -18.0)
const PADLOCK := Vector3(24.72, 1.13, -17.93)
## Where their truck stops, under the crane, and the load that hangs over it.
const TRUCK := Vector3(1.2, 0.0, -15.2)
const LOAD := Vector3(1.0, 4.1, -15.2)
const RELEASE := Vector3(1.0, 6.7, -15.2)
const LAMP := Vector3(27.6, 0.0, -1.0)
const PUMP := Vector3(28.1, 0.0, 0.9)
const FAR_LAMP := Vector3(52.0, 0.0, -14.0)
## What stands here in the way of feet and the map's walking mesh does not know, seen from above and with room
## for a shoulder: the slip's two walls, its quay step, the lamp house and the pump.
const IN_THE_WAY: Array[Rect2] = [Rect2(-31.0, -6.3, 1.2, 13.3), Rect2(-27.4, -6.3, 1.2, 13.3), Rect2(-30.0, -3.7, 2.8, 2.2),
		Rect2(26.24, -2.36, 2.72, 2.72), Rect2(27.4, 0.33, 1.4, 1.15)]

var gate := Node3D.new()
var hut_door := Node3D.new()
var padlock: Node3D
var horn_mark: StaticBody3D
var release_mark: StaticBody3D
var release: Node3D
var load_of_chain: Node3D
var pump_handle: Node3D
var lamp_light: OmniLight3D
var beam: SpotLight3D
var _lens: StandardMaterial3D
var _cone: MeshInstance3D
var _gauge := Node3D.new()
var _flame: MeshInstance3D
var _steam: float = 0.0
var _gate_open: float = 0.0
var _gate_want: float = 0.0
var _door_open: float = 0.0
var _door_want: float = 0.0


func _ready() -> void:
	var fixed := Kit.blank(self)
	fixed.surf = -1
	_slip(fixed)
	_nets(fixed)
	_office(fixed)
	_landmarks(fixed)
	_crane_walk(fixed)
	_hut(fixed)
	_lamp_house(fixed)
	Kit.done(fixed)
	_moving()


func _process(delta: float) -> void:
	_gate_open = move_toward(_gate_open, _gate_want, delta * 0.8)
	# Away from the player, who waits at the foot of the step.
	gate.rotation.y = deg_to_rad(105.0) * smoothstep(0.0, 1.0, _gate_open)
	_door_open = move_toward(_door_open, _door_want, delta * 0.9)
	hut_door.rotation.y = deg_to_rad(112.0) * smoothstep(0.0, 1.0, _door_open)
	# The kettle is still warm.
	_steam -= delta
	if _steam <= 0.0:
		_steam = 0.4
		Fx.puff(DESK + Vector3(0.55, 0.3, -0.05), Vector3.UP, 0.09, Color(0.9, 0.92, 0.95, 0.22))


func set_gate(open: bool, at_once: bool = false) -> void:
	_gate_want = 1.0 if open else 0.0
	if at_once:
		_gate_open = _gate_want


func set_door(open: bool, at_once: bool = false) -> void:
	_door_want = 1.0 if open else 0.0
	if at_once:
		_door_open = _door_want


# ---------------------------------------------------------------- the slip

func _slip(kit: DrydockKit) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	# Low walls of old blocks either side; the player-only wall above stops climbing out.
	for x: float in [-30.4, -26.8]:
		for course in 2:
			var z := -6.1 + (0.35 if course == 1 else 0.0)
			while z < 6.7:
				var long := minf(rng.randf_range(0.7, 1.15), 6.7 - z)
				var tone := Color("8b9296").darkened(rng.randf_range(0.05, 0.35))
				if course == 0:
					tone = tone.lerp(Color("39402c"), rng.randf_range(0.2, 0.55))
				kit.box(Vector3(x + rng.randf_range(-0.015, 0.015), 0.24 + course * 0.47, z + long * 0.5),
						Vector3(0.4, 0.455, long - 0.025), tone, &"", 0.0, 0.035)
				z += long
		kit.box(Vector3(x, 1.02, 0.3), Vector3(0.5, 0.14, 13.0), Color("a9a08c"), &"", 0.0, 0.03)
		_player_wall(Vector3(x, 1.4, 0.3), Vector3(0.4, 2.8, 13.0))
	# Old tyres hung as fenders.
	for spot: Array in [[-30.14, 4.1], [-30.14, -0.6], [-27.06, 2.7], [-27.06, -4.1]]:
		var side := signf(spot[0] + 28.6)
		Kit.scan(self, "tyre", Vector3(spot[0], 0.18, spot[1]), 90.0)
		for dz: float in [-0.22, 0.22]:
			Props.tube(kit, Vector3(spot[0] - side * 0.02, 0.68, spot[1] + dz), Vector3(spot[0] + side * 0.16, 1.08, spot[1] + dz), 0.012, Color("4a3a2c"), 5)
	_mud(Rect2(-30.2, -2.0, 3.2, 9.6))
	# Wrack where the tide left it.
	for i in 26:
		var at := Vector3(rng.randf_range(-30.0, -27.2), 0.012 + i * 0.0002, rng.randf_range(-1.6, 6.6))
		if i < 14:
			at.x = -29.95 if i % 2 == 0 else -27.25
		var turn := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.45, 0.85))
		Kit.put(kit, "weed", Transform3D(turn, at))
	Kit.put(kit, "chain", Transform3D(Basis.IDENTITY, Vector3(-28.6, 0.0, CHAIN_Z)), 0.5)
	# Nothing gets over the chain but under it: this stops only the player's head.
	_player_wall(Vector3(-28.6, 1.95, CHAIN_Z), Vector3(3.2, 1.8, 0.4))
	# The quay step and its ladder.
	for i in 4:
		kit.box(Vector3(-29.72 + i * 0.75, 0.62, LEDGE_Z), Vector3(0.73, 1.26, 1.6), Color("8b9296").darkened(0.08 + 0.07 * (i % 3)), &"", 0.0, 0.05)
	kit.box(Vector3(-28.6, 1.27, LEDGE_Z), Vector3(3.2, 0.08, 1.66), Color("a9a08c"), &"", 0.0, 0.02)
	_wall(Vector3(-28.6, 0.65, LEDGE_Z), Vector3(3.2, 1.3, 1.6), &"concrete")
	Kit.put(kit, "ladder", Transform3D(Basis.IDENTITY, Vector3(-28.6, 0.0, LEDGE_Z + 0.86)), 0.6)


## A wet skin of mud over the lane, thick in the middle and breaking up at its edges, with puddles.
func _mud(area: Rect2) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 3
	noise.frequency = 0.85
	for pass_of in 2:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var step := 0.16
		var across := int(area.size.x / step)
		var along := int(area.size.y / step)
		var corner := func(i: int, j: int) -> void:
			var at := area.position + Vector2(i * area.size.x / across, j * area.size.y / along)
			var edge := minf(minf(i, across - i) / 3.0, minf(j, along - j) / 6.0)
			var thick := noise.get_noise_2d(at.x, at.y)
			var cover := clampf(edge * 0.8 + thick * 2.2 - 0.25, 0.0, 1.0)
			var tone := Color(0.62, 0.55, 0.45).darkened(clampf(noise.get_noise_2d(at.x * 3.1, at.y * 3.1) + 0.2, 0.0, 0.5))
			if pass_of == 1:
				cover = clampf((noise.get_noise_2d(at.x + 40.0, at.y * 0.7) - 0.22) * 6.0, 0.0, 0.92) * clampf(edge, 0.0, 1.0)
				tone = Color(0.07, 0.065, 0.05)
			tool.set_color(Color(tone, cover))
			tool.set_uv(at * 0.55)
			tool.set_normal(Vector3.UP)
			tool.set_tangent(Plane(1, 0, 0, 1))
			tool.add_vertex(Vector3(at.x, 0.008 + pass_of * 0.004, at.y))
		for i in across:
			for j in along:
				for p: Vector2i in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]:
					corner.call(p.x, p.y)
		var material := StandardMaterial3D.new()
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.vertex_color_use_as_albedo = true
		material.roughness = 0.34 if pass_of == 0 else 0.04
		material.metallic_specular = 0.6
		if pass_of == 0:
			material.albedo_texture = load(Kit.DIR + "mud.jpg")
			material.normal_enabled = true
			material.normal_texture = load(Kit.DIR + "mud_n.jpg")
			material.normal_scale = 1.3
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		var view := MeshInstance3D.new()
		view.mesh = tool.commit()
		view.material_override = material
		view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(view)


## A wall only the player meets.
func _player_wall(at: Vector3, size: Vector3) -> void:
	_wall(at, size, &"concrete").collision_layer = 1 << (PLAYER_ONLY - 1)


func _wall(at: Vector3, size: Vector3, surface: StringName, parent: Node3D = null) -> StaticBody3D:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	body.set_meta(&"surface", surface)
	(parent if parent else self).add_child(body)
	body.position = at
	return body


# ---------------------------------------------------------------- nets, office, landmarks

func _nets(kit: DrydockKit) -> void:
	for i in NETS.size():
		var x: float = NETS[i]
		var at := Transform3D(Basis(Vector3.UP, deg_to_rad([3.0, -4.0, 2.0][i])), Vector3(x, 0.0, NET_Z))
		Kit.put(kit, "net", at)
		# A second fall of mesh just behind, turned about, so that it hangs thick.
		Kit.put(kit, "net", Transform3D(at.basis.rotated(Vector3.UP, PI).scaled(Vector3(1.0, 0.93, 1.0)), at.origin + Vector3(0.05, 0.02, 0.07)))
		kit.contact(at.origin, Vector2(2.6, 0.5), at.basis.get_euler().y, 0.35, 0.3)
	# Fish boxes by the first check-in.
	for i in 3:
		kit.crate_stack(Vector3(-25.6 + i * 0.78, 0, -12.4), Vector3(0.72, 0.48, 0.5), 4.0 * (i - 1), Color("7d8a88"))


## Does a net stand between these two? Eyes do not see well through hung nets.
func behind_nets(from: Vector3, to: Vector3) -> bool:
	for x: float in NETS:
		if AABB(Vector3(x - 1.2, 0.0, NET_Z - 0.12), Vector3(2.4, 2.1, 0.24)).intersects_segment(from, to) != null:
			return true
	return false


func _office(_kit: DrydockKit) -> void:
	Kit.scan(self, "chair", Vector3(-1.5, 0.29, 13.3), 24.0, Vector3(0, 0, 90.0))
	_kit.contact(Vector3(-1.95, 0.0, 13.45), Vector2(1.0, 0.6), deg_to_rad(24.0), 0.55, 0.3)
	Kit.scan(self, "kettle", DESK + Vector3(0.55, 0.0, -0.05), -35.0)
	Kit.scan(self, "radio", DESK + Vector3(-0.52, 0.0, -0.16), 12.0).scale = Vector3.ONE * 0.75
	Kit.scan(self, "tidebook", DESK + Vector3(-0.1, 0.0, 0.16), 8.0).scale = Vector3.ONE * 0.55
	Kit.scan(self, "lifebuoy", Vector3(-5.82, 1.35, 16.6), 90.0, Vector3(90.0, 0, 0))
	_letter(DESK + Vector3(0.22, 0.004, 0.18))
	_tracks(PackedVector3Array([Vector3(1.0, 0, 9.0), Vector3(6.0, 0, 8.4), Vector3(13.0, 0, 8.2), Vector3(17.0, 0, 6.6),
			Vector3(18.6, 0, 2.0), Vector3(18.8, 0, -6.0), Vector3(17.5, 0, -10.0), Vector3(20.0, 0, -13.6), Vector3(23.6, 0, -15.6)]))


## The stamped letter: a sheet of paper with her words and the stamp across them.
func _letter(at: Vector3) -> void:
	var sheet := Node3D.new()
	add_child(sheet)
	sheet.position = at
	sheet.rotation_degrees.y = 188.0
	var paper := MeshInstance3D.new()
	var quad := PlaneMesh.new()
	quad.size = Vector2(0.21, 0.29)
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color("d9d3bf")
	skin.roughness = 0.95
	quad.material = skin
	paper.mesh = quad
	sheet.add_child(paper)
	for row: Array in [["TESSALY HARBOUR OFFICE", -0.115, 16, Color("24231f"), 0.0], ["Your report of a position error", -0.07, 13, Color("24231f"), 0.0],
			["NO FAULT FOUND", 0.015, 24, Color("8c1f16"), 12.0], ["E.H.", 0.095, 20, Color("22304a"), -4.0]]:
		var words := Label3D.new()
		words.text = row[0]
		words.font = Type.label()
		words.font_size = row[2]
		words.pixel_size = 0.0007
		words.modulate = row[3]
		words.outline_size = 0
		words.shaded = true
		words.double_sided = false
		words.position = Vector3(0.0, 0.002, row[1])
		words.rotation_degrees = Vector3(-90.0, row[4], 0.0)
		sheet.add_child(words)
	for i in 3:
		var ruled := MeshInstance3D.new()
		var line := PlaneMesh.new()
		line.size = Vector2(0.15 - i * 0.025, 0.0022)
		var ink := StandardMaterial3D.new()
		ink.albedo_color = Color("6b675c")
		line.material = ink
		ruled.mesh = line
		ruled.position = Vector3(-i * 0.012, 0.0015, -0.047 + i * 0.012)
		sheet.add_child(ruled)


## Two fresh tyre tracks from the office door towards the fuel hut.
func _tracks(path: PackedVector3Array) -> void:
	var tread := Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)
	for x in 64:
		for y in 64:
			var across := absf(x - 31.5) / 31.5
			var bar := fposmod(y + absf(x - 31.5) * 0.7, 16.0) < 9.0
			var rib := absf(x - 31.5) < 4.0
			var cover := (0.85 if bar or rib else 0.22) * clampf((1.0 - across) * 5.0, 0.0, 1.0)
			tread.set_pixel(x, y, Color(1, 1, 1, cover * (0.75 + 0.25 * randf())))
	tread.generate_mipmaps()
	var material := StandardMaterial3D.new()
	material.albedo_texture = ImageTexture.create_from_image(tread)
	material.albedo_color = Color(0.055, 0.045, 0.035, 0.8)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.roughness = 0.25
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var curve := Curve3D.new()
	for i in path.size():
		var before := path[maxi(i - 1, 0)]
		var after := path[mini(i + 1, path.size() - 1)]
		var lean := (after - before) / 6.0
		curve.add_point(path[i], -lean, lean)
	for side: float in [-0.98, 0.98]:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		var long := curve.get_baked_length()
		var at := 0.0
		while at <= long:
			var here := curve.sample_baked(at)
			var way := (curve.sample_baked(minf(at + 0.2, long)) - curve.sample_baked(maxf(at - 0.2, 0.0))).normalized()
			var right := way.cross(Vector3.UP)
			for edge: float in [-0.14, 0.14]:
				tool.set_uv(Vector2(0.5 + edge / 0.28, at * 2.4))
				tool.set_normal(Vector3.UP)
				tool.add_vertex(here + right * (side + edge) + Vector3.UP * 0.014)
			at += 0.25
		var view := MeshInstance3D.new()
		view.mesh = tool.commit()
		view.material_override = material
		view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(view)


func _landmarks(kit: DrydockKit) -> void:
	Kit.put(kit, "tower", Transform3D(Basis(Vector3.UP, deg_to_rad(12.0)), Vector3(TOWER.x, 0.0, TOWER.z)))
	Kit.put(kit, "beacon", Transform3D(Basis.IDENTITY, Vector3(BEACON.x, 0.0, BEACON.z)))
	var green := OmniLight3D.new()
	green.light_color = Color("40ff90")
	green.omni_range = 7.0
	green.light_energy = 2.0
	add_child(green)
	green.position = BEACON
	var bulb := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.2
	ball.height = 0.44
	ball.material = Kit.glow(Color("50ff98"), 4.0)
	bulb.mesh = ball
	bulb.position = BEACON
	add_child(bulb)


# ---------------------------------------------------------------- the dock and the north quay

## A contractor's platform of tubes and planks, waist railed, on the north quay.
func _crane_walk(kit: DrydockKit) -> void:
	var tube := Color("8b9296")
	var steel := MapMaterials.Kind.METAL
	for x: float in [-2.4, -0.8, 0.8, 2.4]:
		for z: float in [-0.65, 0.65]:
			kit.cylinder(Transform3D(Basis.IDENTITY, WALK + Vector3(x, -WALK.y * 0.5 + 0.55, z)), 0.035, WALK.y + 1.1, tube, &"", 10, steel)
			kit.box(WALK + Vector3(x, -WALK.y + 0.02, z), Vector3(0.18, 0.04, 0.18), tube, &"", 0.0, 0.0, steel)
	for z: float in [-0.65, 0.65]:
		for y: float in [-0.08, 0.55, 1.05]:
			Props.tube(kit, WALK + Vector3(-2.45, y, z), WALK + Vector3(2.45, y, z), 0.028, tube, 8)
		for x: float in [-2.4, -0.8, 0.8]:
			Props.tube(kit, WALK + Vector3(x, -WALK.y + 0.2, z), WALK + Vector3(x + 1.6, -0.3, z), 0.022, tube, 6)
	for i in 5:
		kit.box(WALK + Vector3(0, -0.04, -0.52 + i * 0.26), Vector3(5.0, 0.05, 0.245), Color("8e7b5e").darkened(0.05 * (i % 3)), &"", 0.0, 0.008)
	for z: float in [-0.67, 0.67]:
		kit.box(WALK + Vector3(0, 0.08, z), Vector3(4.9, 0.16, 0.035), Color("665849"), &"", 0.0, 0.004)
	_wall(WALK + Vector3(0, -0.07, 0), Vector3(5.0, 0.12, 1.36), &"wood")
	for z: float in [-0.7, 0.7]:
		_wall(WALK + Vector3(0, 0.55, z), Vector3(5.0, 1.1, 0.04), &"metal").collision_layer = MapKit.BOUNDS
	for x: float in [-2.5, 2.5]:
		_wall(WALK + Vector3(x, 0.55, 0), Vector3(0.04, 1.1, 1.4), &"metal").collision_layer = MapKit.BOUNDS
	kit.sheet_roof(WALK + Vector3(-1.2, -WALK.y + 0.9, 0.72), 1.6, 0.06, Color("7d7f7c"))


func _hut(kit: DrydockKit) -> void:
	# Diesel along the sill, and the cans it came from.
	var slick := MeshInstance3D.new()
	var quad := PlaneMesh.new()
	quad.size = Vector2(3.6, 1.1)
	var skin := StandardMaterial3D.new()
	var spot := Gradient.new()
	spot.offsets = PackedFloat32Array([0.0, 0.7, 1.0])
	spot.colors = PackedColorArray([Color(0.09, 0.07, 0.03, 0.85), Color(0.09, 0.07, 0.03, 0.7), Color(0.09, 0.07, 0.03, 0.0)])
	var round := GradientTexture2D.new()
	round.gradient = spot
	round.fill = GradientTexture2D.FILL_RADIAL
	round.fill_from = Vector2(0.5, 0.5)
	round.fill_to = Vector2(1.0, 0.5)
	skin.albedo_texture = round
	skin.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	skin.roughness = 0.03
	skin.metallic = 0.35
	quad.material = skin
	slick.mesh = quad
	slick.position = HUT_DOOR + Vector3(0, 0.016, 0.45)
	add_child(slick)
	kit.model("jerrycan", Transform3D(Basis(Vector3.UP, 0.6), HUT_DOOR + Vector3(-1.05, 0, 0.55)))
	kit.contact(HUT_DOOR + Vector3(-1.05, 0, 0.55), Vector2(0.26, 0.09), 0.6, 0.6, 0.2)
	kit.model("jerrycan", Transform3D(Basis(Vector3.UP, 1.9) * Basis(Vector3.RIGHT, PI * 0.5), HUT_DOOR + Vector3(1.15, 0.087, 0.8)))
	kit.contact(HUT_DOOR + Vector3(1.15, 0, 0.8) + Basis(Vector3.UP, 1.9) * Vector3(0, 0, 0.25), Vector2(0.24, 0.36), 1.9, 0.6, 0.22)
	Kit.put(kit, "horn", Transform3D(Basis.IDENTITY, HORN))
	_wall(HORN + Vector3(0, 1.5, -0.1), Vector3(0.12, 3.0, 0.12), &"metal")


func _lamp_house(kit: DrydockKit) -> void:
	kit.box(LAMP + Vector3(0, 0.04, 0.4), Vector3(3.2, 0.08, 3.9), Color("8b9296"), &"", 0.0, 0.03)
	Kit.put(kit, "lamp_house", Transform3D(Basis.IDENTITY, LAMP + Vector3.UP * 0.08))
	# The drum wall stops people and shots; the side facing south is the way in.
	for i in 8:
		if i == 1:
			continue
		var angle := TAU * (i + 1) / 8.0
		var out := Vector3(cos(angle), 0.0, sin(angle))
		var piece := _wall(LAMP + out * 0.94 + Vector3.UP * 0.5, Vector3(0.14, 0.9, 0.8), &"concrete")
		piece.rotation.y = -angle
	Kit.put(kit, "pump", Transform3D(Basis(Vector3.UP, deg_to_rad(-8.0)), PUMP + Vector3.UP * 0.08))
	_wall(PUMP + Vector3.UP * 0.4, Vector3(0.7, 0.6, 0.45), &"metal")
	# The low light far out, on its own stone stump, dark.
	kit.cylinder(Transform3D(Basis.IDENTITY, FAR_LAMP + Vector3.UP * 0.4), 2.4, 4.4, Color("8b9296"), &"", 16, MapMaterials.Kind.MATTE, 1.9)
	Kit.put(kit, "beacon", Transform3D(Basis.IDENTITY, FAR_LAMP + Vector3.UP * 2.6))


## Everything that moves or changes while the level runs.
func _moving() -> void:
	_build_gate()
	_build_door()
	load_of_chain = Kit.loose(self, "chain_load", LOAD)
	release = Kit.loose(self, "release", RELEASE)
	release_mark = Kit.Mark.new(0.34)
	add_child(release_mark)
	release_mark.position = RELEASE
	var cable := Kit.blank(self)
	Props.cable(cable, Vector3(RELEASE.x, 8.55, RELEASE.z), RELEASE + Vector3.UP * 0.25, 0.0, 0.02)
	Kit.done(cable)
	horn_mark = Kit.Mark.new(0.36)
	add_child(horn_mark)
	horn_mark.position = HORN + Vector3(0, 3.3, 0.14)
	pump_handle = Kit.loose(self, "pump_handle", PUMP + Vector3(-0.12, 0.92, 0.0))
	_build_lamp()


func _build_gate() -> void:
	add_child(gate)
	gate.position = GATE + Vector3(-1.6, 0, 0)
	var bars := Kit.blank(gate)
	var iron := Color("3a3734")
	var steel := MapMaterials.Kind.METAL
	for y: float in [0.16, 1.1, 2.3]:
		bars.box(Vector3(1.6, y, 0), Vector3(3.16, 0.06, 0.05), iron, &"", 0.0, 0.008, steel)
	for i in 17:
		var x := 0.08 + i * 0.19
		bars.cylinder(Transform3D(Basis.IDENTITY, Vector3(x, 1.28, 0)), 0.016, 2.4, iron, &"", 8, steel)
		bars.cylinder(Transform3D(Basis.IDENTITY, Vector3(x, 2.54, 0)), 0.03, 0.12, iron, &"", 8, steel, 0.002)
	Props.tube(bars, Vector3(0.05, 0.2, 0), Vector3(3.1, 1.08, 0), 0.02, iron, 6)
	Kit.done(bars)
	_wall(Vector3(1.6, 1.3, 0), Vector3(3.2, 2.6, 0.12), &"metal", gate)
	var posts := Kit.blank(self)
	for x: float in [-1.66, 1.66]:
		posts.box(GATE + Vector3(x, 1.35, 0), Vector3(0.14, 2.7, 0.14), iron, &"", 0.0, 0.02, steel)
	Kit.done(posts)


func _build_door() -> void:
	add_child(hut_door)
	hut_door.position = HUT_DOOR + Vector3(-0.66, 0, 0.0)
	Kit.loose(hut_door, "door", Vector3(0.66, 0.0, 0.0))
	_wall(Vector3(0.66, 1.1, 0), Vector3(1.3, 2.2, 0.09), &"wood", hut_door)
	padlock = Kit.loose(self, "padlock", PADLOCK + Vector3(0, 0, 0.03))


# ---------------------------------------------------------------- the lamp

func _build_lamp() -> void:
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.7, 0.82, 0.85, 0.12)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.04
	glass.metallic_specular = 0.9
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	Kit.special(self, "lantern_glass", glass, LAMP + Vector3.UP * 0.08)
	_lens = Kit.glow(Color("ffb45a"), 0.0)
	_lens.albedo_color = Color(0.55, 0.62, 0.6, 0.75)
	_lens.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	Kit.special(self, "lens", _lens, LAMP + Vector3.UP * 0.08)
	lamp_light = OmniLight3D.new()
	lamp_light.light_color = Color("ffb25c")
	lamp_light.omni_range = 11.0
	lamp_light.light_energy = 0.0
	add_child(lamp_light)
	lamp_light.position = LAMP + Vector3.UP * 1.55
	beam = SpotLight3D.new()
	beam.light_color = Color("ffc477")
	beam.spot_range = 60.0
	beam.spot_angle = 9.0
	beam.light_energy = 0.0
	add_child(beam)
	beam.position = LAMP + Vector3.UP * 1.55
	beam.look_at(FAR_LAMP + Vector3.UP * 5.0)
	_cone = _beam_cone()
	_flame = MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.05
	ball.height = 0.16
	ball.material = Kit.glow(Color("ffd27a"), 6.0)
	_flame.mesh = ball
	_flame.position = LAMP + Vector3.UP * 1.45
	add_child(_flame)
	var needle := MeshInstance3D.new()
	var bar := BoxMesh.new()
	bar.size = Vector3(0.008, 0.055, 0.003)
	var red := StandardMaterial3D.new()
	red.albedo_color = Color("a02818")
	bar.material = red
	needle.mesh = bar
	needle.position = Vector3(0, 0.022, 0)
	_gauge.add_child(needle)
	add_child(_gauge)
	_gauge.position = PUMP + Vector3(0.18, 0.74, 0.085)
	light_lamp(0.0)


## The light that shows the way out to the low lamp: a soft cone in the dawn air.
func _beam_cone() -> MeshInstance3D:
	var view := MeshInstance3D.new()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var long := 34.0
	for i in 20:
		var a := TAU * i / 20.0
		var b := TAU * (i + 1) / 20.0
		for corner: Array in [[a, 0.0], [b, 0.0], [b, 1.0], [a, 0.0], [b, 1.0], [a, 1.0]]:
			var wide := lerpf(0.16, 2.4, corner[1])
			tool.set_color(Color(1.0, 0.76, 0.45, 0.16 * (1.0 - corner[1])))
			tool.add_vertex(Vector3(cos(corner[0]) * wide, sin(corner[0]) * wide, -1.0 - long * corner[1]))
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.proximity_fade_enabled = false
	view.mesh = tool.commit()
	view.material_override = material
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(view)
	view.position = LAMP + Vector3.UP * 1.55
	view.look_at(FAR_LAMP + Vector3.UP * 5.0)
	return view


## 0 dark, 1 warm and steady.
func light_lamp(strength: float) -> void:
	_lens.emission_energy_multiplier = strength * 3.2
	lamp_light.light_energy = strength * 3.0
	lamp_light.visible = strength > 0.0
	beam.light_energy = maxf(strength - 0.6, 0.0) * 14.0
	beam.visible = strength > 0.6
	_cone.visible = strength > 0.6
	(_cone.material_override as StandardMaterial3D).albedo_color.a = clampf((strength - 0.6) * 2.5, 0.0, 1.0)
	_flame.visible = strength > 0.0
	_flame.scale = Vector3.ONE * (0.5 + strength * 0.7)


## The needle on the pump's gauge: 0 empty, 1 full pressure.
func set_pressure(share: float) -> void:
	_gauge.rotation.z = deg_to_rad(lerpf(120.0, -120.0, share))
