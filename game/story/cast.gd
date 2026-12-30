class_name Cast
extends Object
## Who is in the story: the name on the subtitles, its colour, the gun each carries and which person of the
## library (art/soldier/people.py) stands for them, so the same person always looks the same.
## Those without a gun have empty hands. Reyle is only ever a voice on the radio.

const PEOPLE := {
	&"tam": {"name": "Tam", "colour": Color("7fb4e6"), "guns": [&"commando", &"m1911+silencer"], "look": 0},
	&"marrow": {"name": "Marrow", "colour": Color("e8b45a"), "guns": [&"commando", &"m1911+silencer"], "look": 1, "body": "story_marrow"},
	&"ruta": {"name": "Ruta", "colour": Color("d98a7a"), "guns": [&"mp5k", &"m1911+silencer"], "look": 2, "body": "story_ruta"},
	&"pell": {"name": "Pell", "colour": Color("9fd0c4"), "guns": [&"m16", &"m1911"], "look": 3, "body": "story_pell"},
	&"bas": {"name": "Bas", "colour": Color("a8c67a"), "guns": [&"galil", &"m1911"], "look": 4, "body": "story_bas"},
	&"nan": {"name": "Nan", "colour": Color("c7a6d8"), "guns": [], "look": 5, "body": "story_nan"},
	&"hale": {"name": "Hale", "colour": Color("e6dcc0"), "guns": [], "look": 0, "body": "story_hale"},
	&"gade": {"name": "Gade", "colour": Color("b8c4d0"), "guns": [], "look": 6, "body": "story_gade"},
	&"vesk": {"name": "Vesk", "colour": Color("d9d27a"), "guns": [], "look": 0, "body": "story_vesk"},
	&"boy": {"name": "Boy", "colour": Color("d8d2c0"), "guns": [], "look": 0, "body": "story_boy"},
	&"reyle": {"name": "Reyle", "colour": Color("9ab0e0"), "guns": [], "look": 0},
}


static func of(who: StringName) -> Dictionary:
	return PEOPLE.get(who, {"name": String(who).capitalize(), "colour": HudStyle.WHITE, "guns": [], "look": 0})


## The model of this person, or "" for one of the side's soldiers.
static func body(who: StringName) -> String:
	var model: String = of(who).get("body", "")
	return model if PersonLook.has(model) else ""


static func colour(who: StringName) -> Color:
	return of(who).colour


static func title(who: StringName) -> String:
	return of(who).name
