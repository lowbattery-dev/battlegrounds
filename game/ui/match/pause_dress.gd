extends Object
## The pause menu is shared with the range; this gives it the words and buttons of the place you are in.

const Menu := preload("res://ui/menu.gd")


## "hidden" are the buttons to take away; the new one goes where they were, above the bottom.
static func dress(menu: Menu, heading: String, hidden: Array[String], label: String, action: Callable) -> void:
	var list: VBoxContainer = menu._pause_list
	for child in list.get_children():
		if child is MarginContainer and (child.get_child(0) as Label).text == "FIRING RANGE":
			(child.get_child(0) as Label).text = heading
		elif child is Button and (child as Button).text in hidden:
			child.visible = false
	var button: Button = menu._add_button(label, action)
	list.move_child(button, list.get_child_count() - 2)
