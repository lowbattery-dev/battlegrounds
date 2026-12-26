extends HudWidget
## Base for one part of the match's screen display.

var game: Match


func watch(of: Match) -> void:
	game = of


func own_team() -> int:
	return game.player.team


func colour_of(team: int) -> Color:
	return Teams.OWN_COLOR if team == own_team() else Teams.ENEMY_COLOR


## The name's colour: yours in amber, so you find yourself at once.
func name_colour(who: Fighter) -> Color:
	return HudStyle.GOLD if who == game.player else colour_of(who.team)
