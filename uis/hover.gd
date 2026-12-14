extends Control

class_name UiHover

@export var txt : Label
@export var timer : Timer

var coord : Vector2i = Vector2i(-1, -1)

func set_text(text : String):
	txt.text = text
	if text.is_empty():
		self.hide()
	else:
		self.show()

func update():
	var mouse_pos = G.board_ui.tilemap.get_local_mouse_position()
	coord = G.board_ui.tilemap.local_to_map(mouse_pos)
	
	var text = ""
	if G.is_valid_coord(coord):
		var cell = G.cells[coord]
		var g = cell.gem
		var i = cell.item
		if g:
			text += "Gem of %s" % str(G.Colors.find_key(g.color))
			text += "\nDurability: %d/%d" % [g.durability, g.get_attr(&"max_durability")]
			var val = g.get_attr(&"value")
			var val_inc = G.get_value_increase(g.color)
			text += "\nValue: %s" % ("%d" % val if val_inc == 0 else "%d+%d" % [val, val_inc])
		if i:
			text += i.get_display_name()
			text += "\n" + i.get_description(-1)
		if !g && !i:
			if G.caves.has(coord):
				if G.caves_locked:
					text += "Unknown"
				else:
					text += "Cave"
		G.board_ui.hover_frame.position = G.board_ui.get_pos([coord])
		G.board_ui.hover_frame.show()
	else:
		G.board_ui.hover_frame.hide()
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
	timer.timeout.connect(update)
