extends Control

class_name UiBoard

@export var scroller : ScrollContainer
@export var tilemap : TileMapLayer
@export var content : Control
@export var watch_dragger : Control
@export var area_unlock_text : Label
@export var hover_frame : Sprite2D
var watch_dragging : bool = false
var watch_dragger_offset : float
var status_sps : Array[AnimatedSprite2D]
var last_used_sps : int = 0
var used_sps : int = 0

const status_pb = preload("res://sprites/status.tscn")

func get_pos(coords : Array, is_global : bool = false) -> Vector2:
	var ret = Vector2(0, 0)
	for c in coords:
		ret += tilemap.map_to_local(c)
	if coords.size() > 1:
		ret /= coords.size()
	if is_global:
		ret += tilemap.global_position
	else:
		ret += tilemap.position
	return ret

func get_page_pct():
	var vbar = scroller.get_v_scroll_bar()
	var from = vbar.value / vbar.max_value
	var to = (vbar.value + vbar.page) / vbar.max_value
	return Vector2(from, to)

func get_page_range():
	var pct = get_page_pct()
	var from_y = max(int(lerp(G.board_upper, G.board_lower, pct[0])) - 1, G.board_upper)
	var to_y = min(int(lerp(G.board_upper, G.board_lower, pct[1])), G.board_lower - 1)
	return [from_y, to_y]

func update_control():
	var used = tilemap.get_used_rect()
	tilemap.position.y = 8 - tilemap.map_to_local(used.position).y
	content.custom_minimum_size = tilemap.map_to_local(used.size)
	content.size = content.custom_minimum_size

func refresh_cell(c : Vector2i):
	var img_id = -1
	var cell = G.cells[c]
	if !cell.is_empty():
		var g = cell.gem
		var i = cell.item
		if g:
			img_id = g.color
			if g.status == 1:
				if used_sps >= status_sps.size():
					var new_sp = status_pb.instantiate()
					content.add_child(new_sp)
					status_sps.append(new_sp)
				var sp = status_sps[used_sps]
				sp.frame = 1
				sp.position = get_pos([c])
				sp.show()
				used_sps += 1
		else:
			img_id = i.get_data().image_id
			if G.caves.has(c):
				img_id += 1
	else:
		if G.caves.has(c):
			if G.caves_locked:
				img_id = 6
			else:
				img_id = 12
	tilemap.set_cell(c, img_id, Vector2i(0, 0))

func refresh_board():
	var page_range = get_page_range()
	used_sps = 0
	for y in range(page_range[0], page_range[1]):
		for x in G.board_width:
			var c = Vector2i(x, y)
			refresh_cell(c)
	for i in range(used_sps, last_used_sps):
		status_sps[i].hide()
	last_used_sps = used_sps

func get_tile_texture(id):
	return tilemap.tile_set.get_source(id).texture

func _ready() -> void:
	content.mouse_entered.connect(func():
		if G.touch_mode == 0:
			G.hover_ui.timer.start()
		G.tool_sp.show()
	)
	content.mouse_exited.connect(func():
		if G.touch_mode == 0:
			G.hover_ui.timer.stop()
		G.hover_ui.update()
		G.tool_sp.hide()
	)
	content.gui_input.connect(func(event: InputEvent):
		if G.selecting_item != -1:
			if event is InputEventMouseButton:
				if event.button_index == MOUSE_BUTTON_LEFT && event.pressed:
					if !G.caves_locked:
						var mpos = tilemap.get_local_mouse_position()
						var coord = tilemap.local_to_map(mpos)
						var ok = false
						if G.caves.has(coord):
							if G.cells[coord].is_empty():
								ok = true
						else:
							var dist = 10000.0
							for c in G.offset_adjacents(coord):
								if G.caves.has(c) && G.cells[c].is_empty():
									var d = tilemap.map_to_local(c).distance_to(mpos)
									if d < dist:
										dist = d
										coord = c
										ok = true
						if ok:
							G.place_item(G.warehouse_find_item(G.selecting_item), coord)
		else:
			if event is InputEventMouseButton:
				if event.button_index == MOUSE_BUTTON_LEFT && event.pressed:
					G.hover_ui.update()
					var coord = G.hover_ui.coord
					if G.debug_ui.click_clear_enable:
						for c in G.offset_within(coord, G.debug_ui.click_clear_range):
							if G.is_valid_coord(c):
								G.destroy_cell(c)
					if G.debug_ui.click_spawn_enable:
						var cell = G.cells[coord]
						if cell.gem:
							cell.gem = null
						if cell.item:
							cell.item = null
						var i = Item.new()
						i.setup(G.debug_ui.click_spawn_id)
						cell.item = i
						i.coord = coord
						G.board_items.append(i)
	)
	
	scroller.get_v_scroll_bar().value_changed.connect(func(v):
		var bar = scroller.get_v_scroll_bar()
		var aligned = floor(v / 16.0) * 16.0
		if !is_equal_approx(v, aligned):
			bar.value = aligned
	)
	scroller.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton:
			if event.is_pressed():
				if event.button_index == MOUSE_BUTTON_WHEEL_UP:
					scroller.scroll_vertical -= 16
					scroller.accept_event()
				elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
					scroller.scroll_vertical += 16
					scroller.accept_event()
	)
	watch_dragger.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton:
			if event.button_index == MOUSE_BUTTON_LEFT:
				if event.is_pressed():
					watch_dragging = true
					watch_dragger_offset = content.get_local_mouse_position().y
				else:
					watch_dragging = false
		elif event is InputEventMouseMotion:
			if watch_dragging:
				var mpos = content.get_local_mouse_position()
				var change = int((mpos.y - watch_dragger_offset) / 16.0)
				var v = clamp(G.watch_offset + change, 0, 64 - G.stats.get_attr(&"watch_size"))
				if G.watch_offset != v:
					G.watch_offset = v
					watch_dragger_offset = mpos.y
	)
