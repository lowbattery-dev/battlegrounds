extends Sentry
## One of the patrol under whose noses the squad crawls. Once they are past, he is done looking: he
## walks off his round and takes no more notice, so that nobody is spotted at the door for it.

var leaving: bool = false


func decide(gap: float) -> void:
	if leaving and not alerted:
		brain.mode = BotBrain.Mode.ON_JOB
		return
	super(gap)
