extends Object
## The table of who has done what, one team above the other. The scoreboard and the end screen share it.

const WIDE := 760.0
const ROW := 26.0
const HEAD := 46.0
const COLUMNS := [["SCORE", 420.0], ["KILLS", 500.0], ["ASSISTS", 586.0], ["DEATHS", 666.0], ["RATIO", 744.0]]


static func height(game: Match) -> float:
	return (HEAD + game.setup.team_size * ROW + 14.0) * 2.0 + 18.0


## "at" is the table's top left corner. The player's team comes first.
static func draw(on: CanvasItem, game: Match, at: Vector2) -> void:
	var own := game.player.team
	for column: Array in COLUMNS:
		HudStyle.text(on, at + Vector2(column[1], 12.0), column[0], 11, HudStyle.DIM, HORIZONTAL_ALIGNMENT_RIGHT, Type.caps())
	var y := at.y + 18.0
	for team: int in [own, Teams.other(own)]:
		var tint := Teams.OWN_COLOR if team == own else Teams.ENEMY_COLOR
		HudStyle.text(on, Vector2(at.x, y + 30.0), str(game.scores[team]), 30, tint, HORIZONTAL_ALIGNMENT_LEFT, Type.number())
		HudStyle.text(on, Vector2(at.x + 88.0, y + 29.0), Teams.NAMES[team].to_upper(), 19, HudStyle.WHITE, HORIZONTAL_ALIGNMENT_LEFT, Type.sign())
		HudStyle.bar(on, Rect2(at.x, y + HEAD - 8.0, WIDE, 1.5), Color(tint, 0.8))
		y += HEAD
		for entry in game.team_cards(team):
			_row(on, game, entry, Vector2(at.x, y), tint)
			y += ROW
		y += (game.setup.team_size - game.team_cards(team).size()) * ROW + 14.0


static func _row(on: CanvasItem, game: Match, entry: MatchCard, at: Vector2, tint: Color) -> void:
	var who := entry.fighter
	var me := who == game.player
	on.draw_rect(Rect2(at.x, at.y, WIDE, ROW - 2.0), Color(HudStyle.GOLD, 0.16) if me else Color(tint, 0.09))
	var base := at.y + 17.0
	HudStyle.text(on, Vector2(at.x + 12.0, base), who.display_name, 16, HudStyle.GOLD if me else HudStyle.WHITE)
	if who.down and game.phase == Match.Phase.PLAYING:
		HudStyle.text(on, Vector2(at.x + 200.0, base), "DOWN", 11, Color(HudStyle.DIM, 0.7), HORIZONTAL_ALIGNMENT_LEFT, Type.caps())
	var ratio := "%.2f" % (float(who.kills) / maxi(who.deaths, 1))
	var values := [str(who.score), str(who.kills), str(who.assists), str(who.deaths), ratio]
	for i in values.size():
		HudStyle.text(on, Vector2(at.x + COLUMNS[i][1], base), values[i], 16, HudStyle.WHITE, HORIZONTAL_ALIGNMENT_RIGHT, Type.number())
