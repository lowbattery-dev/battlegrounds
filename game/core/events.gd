extends Node
## Global signals. Systems talk through these so they do not need to know about each other.

@warning_ignore_start("unused_signal")

## The local player exists and is ready. The HUD attaches itself to it.
signal player_spawned(player: Player)
## The local player's bullet hit something that can be hurt. result is a Health.Result.
signal player_hit(result: int, hit: HitInfo)
## Points for the local player, shown in the middle of the screen.
signal score_popup(points: int, reason: String)
## The local player was hurt. from is the world position of the attacker.
signal player_hurt(amount: float, from: Vector3)
## Someone fell or came back, on any side. hit says who did it and with what.
signal fighter_died(victim: Fighter, hit: HitInfo)
signal fighter_spawned(fighter: Fighter)
## Any weapon fired. Bots listen to this to hear shots.
signal shot_fired(shooter: Node, origin: Vector3, loudness: float)
## A decoy played a shot. Bots and the map take it for the real thing; nothing that shows a gun firing may.
signal decoy_fired(owner: Node, origin: Vector3, loudness: float)

@warning_ignore_restore("unused_signal")
