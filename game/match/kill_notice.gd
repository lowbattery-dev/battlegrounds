class_name KillNotice
extends RefCounted
## One death, as the screen tells it: who did it, to whom, and with what.

var killer: Fighter
var victim: Fighter
## Nothing for the knife or a fall.
var weapon: WeaponData
var headshot: bool = false
## &"gun", &"knife", &"grenade" or &"fall".
var how: StringName = &"gun"
var distance: float = 0.0
var at: float = 0.0


func weapon_words() -> String:
	match how:
		&"knife": return "Knife"
		&"grenade": return "Frag grenade"
		&"fall": return "A long fall"
	return weapon.display_name if weapon else ""
