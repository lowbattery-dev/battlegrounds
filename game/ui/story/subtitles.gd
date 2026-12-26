extends Control
## What is being said, with the speaker's name in their colour: at most two lines of 42 letters at a time;
## a long line is shown in turns. Size and on or off come from Settings.

const LETTERS := 42
const SIZE := 19

var voice: StoryVoice


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS


## Break text into pages of at most two lines of LETTERS.
static func pages(text: String) -> Array[PackedStringArray]:
	var out: Array[PackedStringArray] = []
	var page := PackedStringArray()
	var row := ""
	for word in text.split(" ", false):
		if row != "" and row.length() + 1 + word.length() > LETTERS:
			page.append(row)
			row = ""
			if page.size() == 2:
				out.append(page)
				page = PackedStringArray()
		row = word if row == "" else row + " " + word
	if row != "":
		page.append(row)
	if not page.is_empty():
		out.append(page)
	return out


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if voice == null or get_tree().paused or not Settings.values.get(&"subtitles", true):
		return
	var scale_by: float = Settings.values.get(&"subtitle_size", 1.0)
	var letters := int(SIZE * scale_by)
	var bottom := size.y - 66.0
	for line: StoryVoice.Line in voice.speaking():
		var all := pages(line.text)
		if all.is_empty():
			continue
		var turn := mini(int(line.time / maxf(line.seconds, 0.1) * all.size()), all.size() - 1)
		var rows := all[turn]
		var top := bottom - (rows.size() - 1) * letters * 1.3
		var name_of := Cast.title(line.who) + ("  (radio)" if line.through == &"radio" else "")
		var wide := 0.0
		for row in rows:
			wide = maxf(wide, HudStyle.width(row, letters))
		HudStyle.shade(self, Vector2(size.x * 0.5, (top + bottom) * 0.5 - letters * 0.6), Vector2(wide * 0.65 + 60.0, letters * (rows.size() + 1.6)), 0.5)
		HudStyle.text(self, Vector2(size.x * 0.5, top - letters * 1.25), name_of, letters - 3, Cast.colour(line.who), HORIZONTAL_ALIGNMENT_CENTER, Type.caps())
		for i in rows.size():
			HudStyle.text(self, Vector2(size.x * 0.5, top + i * letters * 1.3), rows[i], letters, HudStyle.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		bottom = top - letters * 3.0
