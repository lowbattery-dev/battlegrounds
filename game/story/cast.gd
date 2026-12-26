class_name Cast
extends Object
## Who is in the story: the name on the subtitles, its colour, the gun each carries and which head and
## pack their soldier body gets, so the same person always looks the same.

const PEOPLE := {
	&"tam": {"name": "Tam", "colour": Color("7fb4e6"), "guns": [&"commando", &"m1911+silencer"], "look": 0},
	&"marrow": {"name": "Marrow", "colour": Color("e8b45a"), "guns": [&"commando", &"m1911+silencer"], "look": 1},
	&"ruta": {"name": "Ruta", "colour": Color("d98a7a"), "guns": [&"mp5k", &"m1911+silencer"], "look": 2},
	&"pell": {"name": "Pell", "colour": Color("9fd0c4"), "guns": [&"m16", &"m1911"], "look": 3},
	&"bas": {"name": "Bas", "colour": Color("a8c67a"), "guns": [&"galil", &"m1911"], "look": 4},
	&"nan": {"name": "Nan", "colour": Color("c7a6d8"), "guns": [], "look": 5},
	&"hale": {"name": "Hale", "colour": Color("e6dcc0"), "guns": [], "look": 0},
	&"gade": {"name": "Gade", "colour": Color("b8c4d0"), "guns": [], "look": 6},
	&"vesk": {"name": "Vesk", "colour": Color("d9d27a"), "guns": [], "look": 0},
	&"reyle": {"name": "Reyle", "colour": Color("9ab0e0"), "guns": [], "look": 0},
}


static func of(who: StringName) -> Dictionary:
	return PEOPLE.get(who, {"name": String(who).capitalize(), "colour": HudStyle.WHITE, "guns": [], "look": 0})


static func colour(who: StringName) -> Color:
	return of(who).colour


static func title(who: StringName) -> String:
	return of(who).name
