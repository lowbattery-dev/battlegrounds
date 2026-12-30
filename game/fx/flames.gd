class_name Flames
extends MultiMeshInstance3D
## Fire that stays, for maps and missions: a burning barrel, a wreck, a puddle of petrol.
##   Flames.make(map, at)          a barrel's worth (size 1: about 1.3 m of flame)
##   Flames.make(map, at, 2.2)     a burning wreck
##   Flames.make(map, at, 1.4, 9)  a puddle that burns out after nine seconds
##   Flames.barrel(map, at)        a rusty drum with a fire in it to warm one's hands by (solid)
##   Flames.strip(map, from, to, width, seconds)   a burning strip of petrol (napalm): it catches from
##       "from" to "to" within 0.8 s, burns "seconds" long with black smoke rolling above, then dies
##       down to small flames for 4 s more. One draw call however long. For the first rush call
##       Fx.explosion(point, 3.4, &"bottle") at a few points along it. It hurts nobody by itself.
## Tongues of simulated flame, black smoke right above and glowing bits in one draw call, and a
## soft light that flickers. Neither is drawn from far away.

const Textures := preload("res://fx/textures.gd")
const Outline := preload("res://fx/outline.gd")
const TONGUES := 7
const SMOKE := 2
const BITS := 10
const SEEN_TO := 80.0
const LIT_TO := 35.0
## A strip: seconds it takes to catch, and how long small flames stay after it.
const CATCHES := 0.8
const LINGERS := 4.0

var size := 1.0
## Seconds until it dies down and goes, or 0 to burn for ever.
var burns_for := 0.0

## The first light is always child 0.
var _lights: Array[OmniLight3D] = []
var _age := 0.0
## Where each tongue, smoke and bit stands, from the node, and how large it is beside "size".
var _places: Array[Transform3D] = []
var _customs: Array[Color] = []
var _strip := false


static func make(into: Node, at: Vector3, wide: float = 1.0, seconds: float = 0.0) -> Flames:
	var fire := Flames.new()
	fire.size = wide
	fire.burns_for = seconds
	into.add_child(fire)
	fire.global_position = at
	return fire


static func strip(into: Node, from: Vector3, to: Vector3, width: float = 6.0, seconds: float = 10.0) -> Flames:
	var fire := Flames.new()
	fire.size = 1.0
	fire.burns_for = seconds
	fire._strip = true
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector3i(from.round())) ^ hash(Vector3i(to.round()))
	var along := to - from
	var length := maxf(along.length(), 1.0)
	var across := along.cross(Vector3.UP).normalized() * width * 0.5
	var space := (into as Node3D).get_world_3d().direct_space_state if into is Node3D else null
	var smoke := int(length * 1.1)
	var tongues := int(length * width * 0.8)
	var bits := int(length * 1.6)
	for i in smoke + tongues + bits:
		var kind := 1.0 if i < smoke else (0.0 if i < smoke + tongues else 2.0)
		# Spread evenly along it, by chance across it.
		var share := fposmod(i * 0.618 + rng.randf() * 0.04, 1.0)
		var side := rng.randf_range(-1.0, 1.0) * (0.55 if kind == 1.0 else 1.0)
		var at := from + along * share + across * side
		if space:
			var down := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 2.0, at + Vector3.DOWN * 5.0, 1))
			at.y = down.position.y if not down.is_empty() else at.y
		# Highest down the middle, low and ragged at the edges.
		var own := rng.randf_range(0.8, 2.4) * (1.3 - absf(side) * 0.6)
		if kind == 1.0:
			own = rng.randf_range(1.4, 2.3)
		fire._places.append(Transform3D(Basis.from_scale(Vector3.ONE * own), at - from))
		fire._customs.append(Color(kind, rng.randf(), rng.randf(), share * CATCHES + rng.randf() * 0.12))
	into.add_child(fire)
	fire.global_position = from
	for k in 3:
		fire._lamp(along * (0.2 + 0.3 * k) + Vector3.UP * 1.2, 5.0 + width)
	return fire


## A rusty drum with a fire burning out of its top.
static func barrel(into: Node3D, at: Vector3) -> Node3D:
	var drum := (load("res://fx/hazard_vessel.gd") as GDScript).new() as Node3D
	drum.position = at
	into.add_child(drum)
	drum.call(&"build", "drum_red")
	drum.call(&"burnt_look", true)
	drum.remove_from_group(Hazards.GROUP)
	make(drum, drum.global_position + Vector3.UP * (float(drum.get(&"tall")) - 0.06), 0.42)
	return drum


func _ready() -> void:
	if _places.is_empty():
		for i in SMOKE + TONGUES + BITS:
			# The smoke first, so that the flames are drawn over it.
			var custom := Color(1.0, i * 0.5, 0.3 + i * 0.1, 0.0)
			if i >= SMOKE and i < SMOKE + TONGUES:
				var k := i - SMOKE
				custom = Color(0.0, (k + 0.5) / TONGUES, fposmod(k * 0.618 + 0.2, 1.0), 0.0)
			elif i >= SMOKE + TONGUES:
				custom = Color(2.0, fposmod(i * 0.618, 1.0), fposmod(i * 0.381, 1.0), 0.0)
			_places.append(Transform3D.IDENTITY)
			_customs.append(custom)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = Outline.card()
	multimesh.instance_count = _places.size()
	var box := AABB()
	for i in _places.size():
		multimesh.set_instance_transform(i, _places[i])
		multimesh.set_instance_custom_data(i, _customs[i])
		box = box.expand(_places[i].origin)
	custom_aabb = AABB(box.position - Vector3(4.0, 1.0, 4.0) * maxf(size, 1.0), box.size + Vector3(8.0, 10.0, 8.0) * maxf(size, 1.0))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_range_end = SEEN_TO + box.size.length()
	var material := ShaderMaterial.new()
	material.shader = preload("res://fx/flames.gdshader")
	material.render_priority = 1
	material.set_shader_parameter(&"loops", Textures.LOOPS)
	material.set_shader_parameter(&"outlines", Outline.texture())
	material.set_shader_parameter(&"size", size)
	var sky: Variant = Fx.puffs.material.get_shader_parameter(&"sky_colour")
	var sun: Variant = Fx.puffs.material.get_shader_parameter(&"sun_colour")
	if sky is Vector3 and sun is Vector3:
		material.set_shader_parameter(&"smoke_light", sky + sun * 0.3)
	material_override = material
	if not _strip:
		_lamp(Vector3.UP * size * 0.8, 3.5 + size * 2.5)


func _lamp(at: Vector3, reach: float) -> void:
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.47, 0.13)
	lamp.omni_range = reach
	lamp.position = at
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = LIT_TO
	lamp.distance_fade_length = 8.0
	add_child(lamp)
	_lights.append(lamp)


func _process(delta: float) -> void:
	_age += delta
	var left := 1.0
	var share := 1.0
	if burns_for > 0.0:
		var after := LINGERS if _strip else 0.0
		left = clampf((burns_for - _age) / 2.0, 0.0, 1.0)
		if _age >= burns_for + after:
			queue_free()
			return
		# The first rush stands half as high again and falls back.
		share = (0.3 + 0.7 * left) * (1.0 + (0.6 * clampf((3.0 - _age) / 2.0, 0.0, 1.0) if _strip else 0.0))
		(material_override as ShaderMaterial).set_shader_parameter(&"size", size * share)
		if _strip and _age > burns_for:
			(material_override as ShaderMaterial).set_shader_parameter(&"size", size * 0.3 * clampf((burns_for + after - _age) / 1.5, 0.0, 1.0))
	if _strip:
		(material_override as ShaderMaterial).set_shader_parameter(&"age", _age)
	# Three waves that never line up: a flicker, not a pulse.
	for i in _lights.size():
		var t := _age + i * 1.7
		var flicker := 1.0 + 0.2 * sin(t * 11.0) + 0.13 * sin(t * 23.7) + 0.09 * sin(t * 41.3)
		var caught := clampf(_age / CATCHES * 3.0 - i, 0.0, 1.0) if _strip else 1.0
		_lights[i].light_energy = (1.2 + size * (1.8 if _strip else 0.7)) * flicker * caught * (share if _strip else left)
