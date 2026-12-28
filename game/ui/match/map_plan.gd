extends Control
## The chosen map seen from above in the lobby, with what the mode is fought over drawn on it: the two bomb
## sites, or the four places the zone visits, and where each side starts.

const SIDES: Array[Color] = [Color(0.0, 0.0, 0.0, 0.0), Color("7fb4e6"), Color("e2603f")]

## What has been read of each map, so turning the rows does not read them again.
static var _known := {}

var setup: MatchSetup


func _draw() -> void:
	if setup == null:
		return
	var told: Dictionary = _read(setup.map)
	var picture: Texture2D = told.get("plan")
	if picture == null:
		return
	var shown: Rect2 = told.rect
	var scale := minf(size.x / shown.size.x, size.y / shown.size.y)
	var frame := Rect2((size - shown.size * scale) * 0.5, shown.size * scale)
	draw_texture_rect(picture, frame, false, Color(1.0, 1.0, 1.0, 0.85))
	draw_rect(frame, Color(HudStyle.WHITE, 0.25), false, 1.0)
	var places: Array = told.sites if setup.mode == MatchSetup.Mode.BOMB else (told.zones if setup.mode == MatchSetup.Mode.ZONE else [])
	for i in places.size():
		var area: BattleMap.Area = places[i]
		var box := Rect2(frame.position + (Vector2(area.at.x, area.at.z) - Vector2(area.size.x, area.size.z) * 0.5 - shown.position) * scale,
				Vector2(area.size.x, area.size.z) * scale)
		draw_rect(box, Color(HudStyle.AMBER, 0.22))
		draw_rect(box, HudStyle.AMBER, false, 1.2)
		var letter: String = area.title if setup.mode == MatchSetup.Mode.BOMB else str(i + 1)
		HudStyle.text(self, box.get_center() + Vector2(0.0, 5.0), letter, 14, HudStyle.WHITE, HORIZONTAL_ALIGNMENT_CENTER, Type.sign())
	for start: Array in told.starts:
		var at: Vector2 = frame.position + (start[0] - shown.position) * scale
		draw_circle(at, 4.0, Color(HudStyle.INK, 0.7))
		draw_circle(at, 3.0, SIDES[start[1]])


## Make the map without putting it in the tree, which builds nothing, and ask it only what matches ask.
static func _read(index: int) -> Dictionary:
	if _known.has(index):
		return _known[index]
	var found := {}
	var map := MatchMaps.load_map(index)
	if map:
		var folder := "res://maps/%s/" % String(MatchMaps.LIST[index].title).to_lower()
		if map is BuiltMap:
			(map as BuiltMap)._data()
			map.plan_rect = (map as BuiltMap)._plan_rect()
		elif map is Drydock:
			DrydockData.fill(map as Drydock)
			(map as Drydock)._plan_picture()
		if ResourceLoader.exists(folder + "plan.png"):
			var starts: Array = []
			for side: int in [Teams.LANTERN, Teams.CORVANE]:
				var middle := Vector2.ZERO
				var count := 0
				for spawn in map.spawns:
					if spawn.side == side:
						middle += Vector2(spawn.at.origin.x, spawn.at.origin.z)
						count += 1
				if count > 0:
					starts.append([middle / count, side])
			found = {"plan": load(folder + "plan.png"), "rect": map.plan_rect, "sites": map.sites, "zones": map.zones, "starts": starts}
		map.free()
	_known[index] = found
	return found
