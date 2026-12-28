extends StaticBody3D
## The solid part of a drum or a gas bottle: bullets and blades that meet it are passed on to it.

var thing: Node


func take_hit(hit: HitInfo) -> Health.Result:
	thing.call(&"shot", hit)
	# Not a person: no hit mark and no points.
	return Health.Result.NONE
