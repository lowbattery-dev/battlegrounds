class_name MapSigns
extends Object
## Every painted thing with words or a printed face in the maps: boards, plates, stencils,
## paper and the faces of the steel targets. They are all rendered once, with the game's
## own lettering, into one picture by art/world/bake_signs.gd, then worn and chipped there.
## Here is the list of them, where each sits in the picture, and how to hang one.
## After changing the list run the bake again.

const SHEET := Vector2i(2048, 2560)
const PATH := "res://art/world/signs.png"
const GAP := 6

## Name: width and height in pixels, the look, then lines of text as [words, share of height].
const LIST := {
	# Over the firing line: the lane, then the distance.
	"lane1": [480, 136, "lane", "1", "10 M"],
	"lane2": [480, 136, "lane", "2", "25 M"],
	"lane3": [480, 136, "lane", "3", "50 M"],
	"lane4": [480, 136, "lane", "4", "75 M"],
	"lane5": [480, 136, "lane", "5", "100 M"],
	# Behind each target.
	"dist10": [256, 180, "black", [["10", 0.66], ["METRES", 0.17]]],
	"dist25": [256, 180, "black", [["25", 0.66], ["METRES", 0.17]]],
	"dist50": [256, 180, "black", [["50", 0.66], ["METRES", 0.17]]],
	"dist75": [256, 180, "black", [["75", 0.66], ["METRES", 0.17]]],
	"dist100": [256, 180, "black", [["100", 0.66], ["METRES", 0.17]]],
	"dist150": [360, 150, "black", [["150 M", 0.8]]],
	"dist200": [360, 150, "black", [["200 M", 0.8]]],
	"rails": [480, 220, "black", [["30 M", 0.52], ["MOVING TARGETS", 0.2]]],
	"armoury": [760, 160, "green", [["ARMOURY", 0.6], ["SIGN OUT EVERY WEAPON", 0.19]]],
	"armoury_small": [420, 100, "green", [["ARMOURY  ›", 0.66]]],
	"penetration": [760, 120, "green", [["PENETRATION BAY", 0.7]]],
	"blast": [520, 150, "red", [["DANGER", 0.46], ["BLAST PIT  ·  EXPLOSIVES", 0.25]]],
	"yard": [520, 140, "green", [["THE YARD", 0.6], ["CLOSE QUARTERS COURSE", 0.2]]],
	"course": [520, 140, "green", [["COURSE", 0.6], ["CLIMB · CRAWL · CROUCH", 0.2]]],
	"live_fire": [330, 250, "red", [["DANGER", 0.3], ["LIVE FIRING", 0.19], ["STAY BEHIND THE LINE", 0.11]]],
	"muzzle": [380, 240, "red", [["WARNING", 0.3], ["CLOSE QUARTERS", 0.17], ["MUZZLE DOWN", 0.17]]],
	"in_use": [420, 240, "red", [["STOP", 0.46], ["RANGE IN USE", 0.22]]],
	"cliff": [380, 220, "blue", [["NO ENTRY", 0.36], ["CLIFF EDGE", 0.24]]],
	"store": [380, 220, "blue", [["STORE 2", 0.38], ["NO SMOKING", 0.24]]],
	"protection": [420, 230, "blue", [["EYE AND EAR", 0.24], ["PROTECTION", 0.24], ["MUST BE WORN", 0.18]]],
	"firstaid": [230, 250, "aid", [["FIRST AID", 0.16]]],
	"plywood": [330, 110, "plate", [["PLYWOOD", 0.46], ["30 MM", 0.3]]],
	"thinsteel": [330, 110, "plate", [["THIN STEEL", 0.46], ["25 MM", 0.3]]],
	"brick": [330, 110, "plate", [["BRICK", 0.46], ["100 MM", 0.3]]],
	"concretew": [330, 110, "plate", [["CONCRETE", 0.46], ["250 MM", 0.3]]],
	"s_concrete": [240, 56, "plate", [["CONCRETE", 0.68]]],
	"s_metal": [240, 56, "plate", [["STEEL", 0.68]]],
	"s_wood": [240, 56, "plate", [["TIMBER", 0.68]]],
	"s_dirt": [240, 56, "plate", [["SAND", 0.68]]],
	"s_gel": [240, 56, "plate", [["GEL BLOCK", 0.68]]],
	"post10": [96, 96, "plate", [["10", 0.66]]],
	"post25": [96, 96, "plate", [["25", 0.66]]],
	"post50": [96, 96, "plate", [["50", 0.66]]],
	"post75": [96, 96, "plate", [["75", 0.66]]],
	# Stencils: paint straight on floors, walls, crates and steel. No board.
	"n1": [110, 170, "white", [["1", 0.96]]],
	"n2": [110, 170, "white", [["2", 0.96]]],
	"n3": [110, 170, "white", [["3", 0.96]]],
	"n4": [110, 170, "white", [["4", 0.96]]],
	"n5": [110, 170, "white", [["5", 0.96]]],
	"room1": [200, 170, "white", [["01", 0.96]]],
	"room2": [200, 170, "white", [["02", 0.96]]],
	"room3": [200, 170, "white", [["03", 0.96]]],
	"room4": [200, 170, "white", [["04", 0.96]]],
	"keep_clear": [420, 90, "yellow", [["KEEP CLEAR", 0.9]]],
	"start": [240, 90, "yellow", [["START", 0.9]]],
	"climb": [260, 90, "white", [["CLIMB", 0.9]]],
	"crawl": [260, 90, "white", [["CRAWL", 0.9]]],
	"dive": [200, 90, "ink", [["DIVE", 0.9]]],
	"crouch": [320, 90, "white", [["CROUCH", 0.9]]],
	"stairs": [260, 90, "white", [["STAIRS", 0.9]]],
	"surfaces": [320, 80, "white", [["SURFACES", 0.9]]],
	"through": [520, 80, "white", [["SHOOT THROUGH", 0.9]]],
	"h09": [160, 70, "white", [["0.9 M", 0.9]]],
	"h12": [160, 70, "white", [["1.2 M", 0.9]]],
	"h16": [160, 70, "white", [["1.6 M", 0.9]]],
	"m15": [200, 90, "white", [["15 M", 0.9]]],
	"pattern": [460, 80, "ink", [["PATTERN  ·  15 M", 0.82]]],
	"hut": [200, 70, "white", [["HUT 4", 0.9]]],
	"box_a": [300, 60, "white", [["BGU 4821 3", 0.9]]],
	"box_b": [300, 60, "white", [["BGU 1735 6", 0.9]]],
	"box_c": [300, 60, "white", [["BGU 6094 1", 0.9]]],
	"max24": [200, 44, "white", [["MAX GROSS 24 T", 0.85]]],
	"ammo556": [300, 90, "ink", [["5.56 MM  BALL", 0.42], ["840 RDS  LOT 24-07", 0.3]]],
	"ammo762": [300, 90, "ink", [["7.62 MM  LINKED", 0.42], ["200 RDS  LOT 23-11", 0.3]]],
	"truck_no": [260, 70, "white", [["BG-047", 0.9]]],
	"hangar": [200, 220, "white", [["2", 0.94]]],
	"tower": [360, 90, "ink", [["BGU RANGE", 0.82]]],
	# Paper and target faces.
	"scores": [230, 300, "paper", []],
	"rules": [300, 380, "rules", []],
	"target": [256, 448, "target", []],
	"gong": [192, 192, "gong", []],
}

static var _rects := {}
static var _material: ShaderMaterial


## Where each one lies in the sheet: tallest first, in rows.
static func rects() -> Dictionary:
	if _rects.is_empty():
		var names := LIST.keys()
		names.sort_custom(func(a: String, b: String) -> bool:
			var ha: int = LIST[a][1]
			var hb: int = LIST[b][1]
			return a < b if ha == hb else ha > hb)
		var x := GAP
		var y := GAP
		var row := 0
		for name: String in names:
			var w: int = LIST[name][0]
			var h: int = LIST[name][1]
			if x + w + GAP > SHEET.x:
				x = GAP
				y += row + GAP
				row = 0
			_rects[name] = Rect2i(x, y, w, h)
			x += w + GAP
			row = maxi(row, h)
		if y + row > SHEET.y:
			push_error("MapSigns: the sheet is full")
	return _rects


static func material() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = load("res://art/world/sign.gdshader")
		_material.set_shader_parameter(&"sheet", load(PATH))
		_material.render_priority = 1
	return _material


## How wide a sign is when it is this tall.
static func width_of(name: String, height: float) -> float:
	return height * float(LIST[name][0]) / float(LIST[name][1])


## Its corner of the sheet, in texture coordinates.
static func uv_of(name: String) -> Rect2:
	var r: Rect2i = rects()[name]
	return Rect2(Vector2(r.position) / Vector2(SHEET), Vector2(r.size) / Vector2(SHEET))
