class_name BotJob
extends RefCounted
## One bot's share of what the team is doing: where to go, by which way, and what to do there.

## attack: straight in. flank: the long way round. hold: keep a spot. watch: keep a long view.
## escort: stay by a team mate. trade: get back at whoever killed one.
enum Kind { ATTACK, FLANK, HOLD, WATCH, ESCORT, TRADE }

var kind: Kind = Kind.ATTACK
var at := Vector3.ZERO
## A point to pass on the way, or INF.
var via := Vector3.INF
## What to face once there, and for how long.
var face := Vector3.ZERO
var hold: float = 0.0
## How far to either side the head turns while waiting, in degrees.
var sweep: float = 40.0
var duck: bool = false
var born: float = 0.0
var goal: MatchGoal
