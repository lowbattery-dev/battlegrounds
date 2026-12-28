class_name StreakList
extends Object
## The ten rewards for kills in one life: name, the kills each needs, one line, its picture, and the
## weapon its damage is counted under (that is what the kill feed names).

const ICONS := "res://streaks/icons/%s.svg"
const IDS: Array[StringName] = [&"sweep", &"scuttler", &"static", &"supply", &"firewall", &"sentry",
	&"mortar", &"gunhawk", &"high_sweep", &"overwatch"]
const DEFAULT: Array[StringName] = [&"sweep", &"mortar", &"gunhawk"]
const PICKS := 3
const ABOUT := {
	&"sweep": {"title": "Sweep", "kills": 3, "line": "Enemies show on your team's map for 25 s."},
	&"scuttler": {"title": "Scuttler", "kills": 3, "line": "Drive a little car with a bomb on it."},
	&"static": {"title": "Static", "kills": 4, "line": "Their maps are snow for 30 s."},
	&"supply": {"title": "Supply Drop", "kills": 5, "line": "Mark a spot; a crate comes down on it."},
	&"firewall": {"title": "Firewall", "kills": 5, "line": "A jet lays a strip of burning petrol."},
	&"sentry": {"title": "Sentry", "kills": 6, "line": "A gun on legs that guards where you put it."},
	&"mortar": {"title": "Mortar Run", "kills": 6, "line": "Twelve shells on three spots you pick."},
	&"gunhawk": {"title": "Gunhawk", "kills": 7, "line": "A helicopter circles and fires at anyone in the open."},
	&"high_sweep": {"title": "High Sweep", "kills": 8, "line": "Moving marks, and which way they face."},
	&"overwatch": {"title": "Overwatch", "kills": 9, "line": "You take the gun in the helicopter's door."},
}
## Blast radius, damage at the middle and at the edge, for those that hurt. A radius of 0 is bullets or fire.
const HARM := {
	&"scuttler": [5.5, 220.0, 45.0],
	&"firewall": [0.0, 0.0, 0.0],
	&"sentry": [0.0, 0.0, 0.0],
	&"mortar": [6.5, 210.0, 45.0],
	&"gunhawk": [0.0, 0.0, 0.0],
	&"overwatch": [2.4, 90.0, 30.0],
}

static var _icons := {}
static var _weapons := {}


static func title(id: StringName) -> String:
	return ABOUT[id].title


## Kills this fighter needs for it: Head Start takes one off.
static func cost(who: Fighter, id: StringName) -> int:
	return Gear.streak_cost(who, ABOUT[id].kills)


static func icon(id: StringName) -> Texture2D:
	if not _icons.has(id):
		_icons[id] = load(ICONS % id)
	return _icons[id]


static func weapon(id: StringName) -> WeaponData:
	if not _weapons.has(id):
		var out := WeaponData.new()
		out.id = id
		out.display_name = title(id)
		out.group = WeaponData.Group.LMG if id in [&"sentry", &"gunhawk", &"overwatch"] else WeaponData.Group.SPECIAL
		var harm: Array = HARM.get(id, [0.0, 0.0, 0.0])
		out.blast_radius = harm[0]
		out.blast_near = harm[1]
		out.blast_far = harm[2]
		out.set_meta(&"streak", true)
		_weapons[id] = out
	return _weapons[id]
