extends Control

class_name UiHover

@export var txt : Label
@export var timer : Timer

func set_text(text : String):
	txt.text = text
	if text.is_empty():
		self.hide()
	else:
		self.show()

func get_value_str(v : int, col : int):
	var ret = "%d" % v
	var inc = G.get_value_increase(col)
	if inc > 0:
		ret += "+%d" % inc
	return ret 

func update_hover():
	var mouse_pos = G.board_ui.tilemap.get_local_mouse_position()
	var coord = G.board_ui.tilemap.local_to_map(mouse_pos)
	
	var text = ""
	if G.is_valid_coord(coord):
		var cell = G.cells[coord]
		var g = cell.gem
		var i = cell.item
		if g:
			text += "Gem of %s" % str(G.Colors.find_key(g.color))
			text += "\nDurability: %d/%d" % [g.durability, g.get_attr(&"max_durability")]
			text += "\nValue: %s" % get_value_str(g.get_attr(&"value"), g.color)
		if i:
			text += "Item: %s" % i.name
			if i.durability != -1:
				text += "\nDurability: %d/%d" % [i.durability, i.get_attr(&"max_durability")]
			var value = i.get_attr(&"value")
			if value != -1:
				text += "\nValue: %s" % get_value_str(value, i.color)
			text += "\n" + i.get_description(-1)
		if !g && !i:
			if G.caves.has(coord):
				if G.caves_locked:
					text += "Unknown"
				else:
					text += "Cave"
	set_text(text)
	
	var cc = G.offset_to_cube(coord)
	G.debug_ui.coord_text.text = "%d, %d (%d, %d, %d)" % [coord.x, coord.y, cc.x, cc.y, cc.z]
	
	var matched_text = ""
	for i in G.patterns.size():
		var p = G.patterns[i]
		if !p.match_with(coord).is_empty():
			matched_text += "\npattern %d is matched" % (i + 1)
	G.debug_ui.matched_text.text = matched_text.trim_prefix("\n")

func _ready() -> void:
	timer.timeout.connect(update_hover)
