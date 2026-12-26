class_name StoryBrain
extends BotBrain
## The match brain, with one change: between fights a story person carries out their order instead of
## asking a team director for a job, and those told to stay put do not go hunting.


func think(gap: float) -> void:
	super(gap)
	var person := bot as StoryBot
	if person.stays and mode == Mode.HUNT:
		mode = Mode.ON_JOB


func _act_job(delta: float) -> void:
	(bot as StoryBot).carry_out(delta)
