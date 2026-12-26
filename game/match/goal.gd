class_name MatchGoal
extends RefCounted
## One thing a team should be doing right now. The match says what matters; the team's director shares it
## out among the bots.

## hunt: find and beat the other side near here. take: get inside. hold: stay and keep others out.
## plant, defuse: stand here and hold the use key. guard: watch over someone who is planting or defusing.
const KINDS: Array[StringName] = [&"hunt", &"take", &"hold", &"plant", &"defuse", &"guard"]

var kind: StringName = &"hunt"
var at := Vector3.ZERO
var radius: float = 6.0
## 0 to 1: how much of the team this deserves.
var weight: float = 0.5
