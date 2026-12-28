class_name BuiltMap
extends BattleMap
## The base of a map that is built by scripts and worked out ahead by maps/common/map_bake.gd
## (Switchyard, Relay). It fixes the order things are made in: sky, solids (or their kept drawing),
## lettering, baked light, live things, what matches must know, walkable mesh and plan. A map extends
## it and fills in the functions under "what a map says". Its files lie beside its .tscn.

var kit: SiteKit
## map_bake.gd sets this: build everything afresh and keep the drawing.
var rebuild := false
## Lamps baked into the light: where, colour, how far they reach and how strong.
var lamps: Array = []
## Extra ways for bots: pairs of points joined by a climb or a crawl (from, to).
var climbs: Array = []
## The lettering asked for while building (map_bake.gd paints the sheet from it).
var words: Array = []


var folder: String:
	get:
		return scene_file_path.get_base_dir() + "/"


func _ready() -> void:
	floor_limit = -4.0
	_sky()
	kit = SiteKit.new()
	add_child(kit)
	kit.lamps = lamps
	kit.chunk = 18.0
	var fine := SiteKit.new()
	fine.lamps = lamps
	fine.words = kit.words
	fine.casts_shadows = false
	fine.chunk = 16.0
	kit.fine = fine
	add_child(fine)
	DrydockSurf.register()
	_register()
	var kept := null if rebuild else MapBaked.load_kept(folder)
	if kept:
		# The drawing is already made: the builders now only lay colliders.
		kit._skip = true
		fine._skip = true
	_build()
	kit.finish()
	fine.finish()
	if kept:
		add_child(kept)
	else:
		# Small things are not worth drawing from across the map.
		for view: Node in fine.get_children():
			if view is GeometryInstance3D:
				(view as GeometryInstance3D).visibility_range_end = 30.0
				(view as GeometryInstance3D).visibility_range_end_margin = 3.0
	if rebuild:
		print("drawing ", error_string(MapBaked.keep(folder, [kit, fine])))
	words = kit.words
	MapLettering.hang(self, words, folder)
	var walls := MapLight.apply(self, folder + "light.res")
	if walls:
		_surfaces(walls)
		# Only the shared surface reads values at the corners; a map may have dressed its walls in its own.
		if walls.shader.resource_path.ends_with("lit.gdshader"):
			SurfaceShade.dress(self, walls, MapBaked.setting(walls))
	_live()
	_data()
	_navigation()
	plan_rect = _plan_rect()
	if ResourceLoader.exists(folder + "plan.png"):
		plan = load(folder + "plan.png")


## Give a material of the map's own the baked light (it needs light_volume, light_from and light_span).
func light(material: ShaderMaterial) -> void:
	if has_meta(&"light"):
		(get_meta(&"light") as MapLight).hand_to(material, get_meta(&"light_volume"))


# ------------------------------------------------------------------ what a map says

## Everything that can be walked on and needs baked light lies inside this.
func _bounds() -> AABB:
	return AABB(Vector3(-32, -2, -24), Vector3(64, 10, 48))


## The piece of ground the plan picture shows.
func _plan_rect() -> Rect2:
	var box := _bounds()
	return Rect2(box.position.x, box.position.z, box.size.x, box.size.z)


## The sun, the sky, the haze and the grade.
func _sky() -> void:
	pass


## Models the kit is asked for by name.
func _register() -> void:
	pass


## Every solid, with "kit".
func _build() -> void:
	pass


## The walls' material, once the baked light is in: doors, paths, stains.
func _surfaces(_walls: ShaderMaterial) -> void:
	pass


## Things that move or are not built of solids: scenery, water, smoke.
func _live() -> void:
	pass


## Spawns, sites, zones and covers.
func _data() -> void:
	pass


## Anything more the map wants worked out ahead; "wanted" holds the words given to map_bake.gd.
func bake_extra(_space: PhysicsDirectSpaceState3D, _wanted: PackedStringArray) -> void:
	pass


# ------------------------------------------------------------------ help for _data

## Feet, then the way they look (degrees; 0 is north, -90 east).
func spawn_at(at: Vector3, facing: float, side: int) -> void:
	var spawn := Spawn.new()
	spawn.at = Transform3D(Basis(Vector3.UP, deg_to_rad(facing)), at + Vector3.UP * 0.05)
	spawn.side = side
	spawns.append(spawn)


static func area(name: String, at: Vector3, size: Vector3) -> Area:
	var made := Area.new()
	made.title = name
	made.at = at
	made.size = size
	return made


## A cover chosen by hand: feet, the way the danger lies, low or tall.
func cover_at(at: Vector3, faces: Vector3, low: bool) -> void:
	var cover := Cover.new()
	cover.at = at
	cover.faces = faces
	cover.low = low
	cover.peek = at + faces.cross(Vector3.UP) * 0.9
	covers.append(cover)


## The covers cover_finder found when the map was baked.
func load_covers() -> void:
	if ResourceLoader.exists(folder + "covers.res"):
		covers.append_array(CoverFinder.load_covers(folder + "covers.res"))


func _navigation() -> void:
	region = NavigationRegion3D.new()
	region.name = "Walk"
	if ResourceLoader.exists(folder + "navigation.res"):
		region.navigation_mesh = load(folder + "navigation.res")
	add_child(region)
	for climb: Array in climbs:
		var link := NavigationLink3D.new()
		link.start_position = climb[0]
		link.end_position = climb[1]
		link.bidirectional = true
		add_child(link)
