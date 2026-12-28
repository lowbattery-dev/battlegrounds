extends Area3D
## What bullets meet of a pane of glass: they are passed on to it and go on their way.

var thing: Node


func take_hit(hit: HitInfo) -> Health.Result:
	thing.call(&"shot", hit)
	return Health.Result.NONE
