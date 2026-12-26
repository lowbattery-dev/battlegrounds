class_name BotContact
extends RefCounted
## What a bot knows about one enemy. Only what it has seen, heard, felt or been told: never the truth
## about someone it cannot sense.

enum Source { SEEN, HEARD, HURT, TOLD }

var who: Fighter
## Feet, as last known, and how they were moving.
var at := Vector3.ZERO
var velocity := Vector3.ZERO
## Their stance as last seen: 0 standing, 1 crouched, 2 lying.
var level: float = 0.0
## How far out "at" may be, in metres.
var doubt: float = 0.0
var source: Source = Source.SEEN
## When anything was last learned, and when they were last in sight.
var known_at: float = -100.0
var seen_at: float = -100.0
## In sight right now, and which body points could be seen (bit 0 head, 1 chest, 2 hips, 3 legs).
var visible: bool = false
var points: int = 0
## Fills from 0 to 1 while in view; at 1 they are noticed.
var awareness: float = 0.0
var noticed: bool = false
## When they first came into view this time, and when the bot may act on it.
var first_seen: float = 0.0
var react_at: float = 0.0
## How long they have stayed about where they are, and where that began.
var still_since: float = 0.0
var still_at := Vector3.ZERO
## Which body point gets the next look.
var next_point: int = 1


func age(now: float) -> float:
	return now - known_at


## In sight, and long enough to do something about it.
func ready(now: float) -> bool:
	return visible and noticed and now >= react_at


## Someone learned of them, without seeing them now.
func learn(point: Vector3, unsure: float, from: Source, now: float) -> void:
	if visible:
		return
	# A vaguer report must not spoil a fresh, sharper one.
	if age(now) < 1.5 and unsure > doubt + 2.0:
		return
	if point.distance_to(still_at) > 2.5 + unsure:
		still_at = point
		still_since = now
	at = point
	velocity = Vector3.ZERO
	doubt = unsure
	source = from
	known_at = now
