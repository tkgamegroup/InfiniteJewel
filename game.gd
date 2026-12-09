extends Node

enum Colors
{
	None,
	Red,
	Yellow,
	Green,
	Blue,
	Purple
}

const ColorRGBs = [Color(0, 0, 0), Color("f8312f"), Color("fcd53f"), Color("00d26a"), Color("0074ba"), Color("8d65c5")]

const board_width : int = 64
var board_upper : int = 0
var board_lower : int = 1000
const area_size : int = 1000
const area_unlock_clear_size : int = 32
var cells : Dictionary[Vector2i, Cell]
var caves : Dictionary[Vector2i, int]
var caves_locked : bool = true
var patterns : Array[Pattern]
var money : int = 0
var spells : Spells
var talent_tree : TalentTree
var technologies : Technologies
var item_datas : ItemDatas
var building_datas : BuildingDatas
var warehouse_enable : bool = false
## Array of Items
var warehouse_items : Array[Array]
var workshop : Building = Building.new()
var tailor_shop : Building = Building.new()
var watchtower : Building = Building.new()
var alchemy_workshop : Building = Building.new()
var buildings : Array[Building] = [watchtower, workshop, tailor_shop, alchemy_workshop]

var selecting_item : int = -1

var stats : Entity = Entity.new()

var elapsed_ticks : int = 0
var caves_upper : int = 0
var watch_offset : int = 0
var watch_start : Vector2i
var watch_end : Vector2i
## upper, lower
var area_unlock_clear_region : Array[int]
var area_unlock_clear_required_percentage : int = 10
var area_unlock_clear_required_number : int
var area_unlock_cleared_number : int
## Array of [deep, speed]
var rare_detections : Array
var holes : Array[Array]
var dead_cells : Dictionary[Vector2i, int]
var board_items : Array[Item]
var buff_manager : Dictionary[Entity, int]
var prerequisites_changed : bool = false

@onready var canvas : CanvasLayer = $/root/Main/CanvasLayer
@onready var vfx : UiVisualEffects = $/root/Main/%VFX
@onready var board_ui : UiBoard = $/root/Main/%Board
@onready var control_panel : Control = $/root/Main/%ControlPanel
@onready var block_ui : Control = $/root/Main/%Block
@onready var block_txt : Label = $/root/Main/%Block/PanelContainer/Label
@onready var money_txt : Label = $/root/Main/%Money
@onready var quick_stats : Label = $/root/Main/%QuickStats
@onready var patterns_ui : UiPatterns = $/root/Main/%Patterns
@onready var warehouse_ui : UiWarehouse = $/root/Main/%Warehouse
@onready var watchtower_ui : UiBuilding = $/root/Main/%Watchtower
@onready var workshop_ui : UiBuilding = $/root/Main/%Workshop
@onready var tailor_shop_ui : UiBuilding = $/root/Main/%TailorShop
@onready var alchemy_workshop_ui : UiBuilding = $/root/Main/%AlchemyWorkshop
@onready var talent_tree_ui : UiTalentTree = $/root/Main/%TalentTree
@onready var hover_ui : UiHover = $/root/Main/%Hover
@onready var statictics_ui : UiStatistics = $/root/Main/%Statistics
@onready var debug_ui : UiDebug = $/root/Main/%Debug
@onready var messages_ui : Control = $/root/Main/%Messages
@onready var step_timer : Timer = $/root/Main/StepTimer
@onready var refresh_timer : Timer = $/root/Main/RefreshTimer

# the bigger ui goes first so that preload has no problem with the dependencies
const spell_frames = preload("uid://dapneh85xjoae")
const pattern_pb = preload("uid://ct8pyfaf240h8")
const talent_pb = preload("uid://bprmmmbm1hmdk")
const task_pb = preload("uid://cskvv7238ctk5")
const icon_pb = preload("uid://ddno2ameayof3")
const money_add_pb = preload("uid://bqaudcrbr7upt")
const money_cost_pb = preload("uid://dqk8ycrd2jyfx")
const message_pb = preload("uid://c320tp1w3ujru")
const error_message_pb = preload("uid://lvedrc62tume")

func cube_to_offset(c : Vector3i) -> Vector2i:
	var col = c.x
	var row = c.y + (c.x - (c.x & 1)) / 2
	return Vector2i(col, row)

func offset_to_cube(hex : Vector2i) -> Vector3i:
	var q = hex.x
	var r = hex.y - (hex.x - (hex.x & 1)) / 2
	return Vector3i(q, r, -q-r)

func cube_distance(a : Vector3i, b : Vector3i):
	return (abs(a.x - b.x) + abs(a.y - b.y) + abs(a.z - b.z)) / 2

func offset_distance(a : Vector2i, b : Vector2i):
	return cube_distance(offset_to_cube(a), offset_to_cube(b))

static var cube_dirs = [Vector3i(1, 0, -1), Vector3i(1, -1, 0), Vector3i(0, -1, 1), Vector3i(-1, 0, 1), Vector3i(-1, 1, 0), Vector3i(0, 1, -1)]

func cube_dir(d : int):
	return cube_dirs[d]

func cube_adjacents(c : Vector3i) -> Array[Vector3i]:
	var ret : Array[Vector3i] = []
	for d in cube_dirs:
		ret.append(c + d)
	return ret

func offset_adjacents(c : Vector2i) -> Array[Vector2i]:
	var ret : Array[Vector2i] = []
	for cc in cube_adjacents(offset_to_cube(c)):
		var oc = cube_to_offset(cc)
		ret.append(oc)
	return ret

func cube_ring(c : Vector3i, r : int) -> Array[Vector3i]:
	var ret : Array[Vector3i] = []
	var cc = c + cube_dir(4) * r
	for i in 6:
		for j in r:
			ret.append(cc)
			cc = cc + cube_dir(i)
	return ret

func offset_ring(c : Vector2i, r : int) -> Array[Vector2i]:
	var ret : Array[Vector2i] = []
	if r == 0:
		ret.append(c)
		return ret
	for cc in cube_ring(offset_to_cube(c), r):
		ret.append(cube_to_offset(cc))
	return ret

func cube_within(c : Vector3i, r : int) -> Array[Vector3i]:
	var ret : Array[Vector3i] = []
	for i in r + 1:
		for cc in cube_ring(c, i):
			ret.append(cc)
	return ret

func offset_within(c : Vector2i, r : int) -> Array[Vector2i]:
	var ret : Array[Vector2i] = []
	for i in r + 1:
		for cc in offset_ring(c, i):
			ret.append(cc)
	return ret

func is_valid_coord(c : Vector2i):
	return c.x >= 0 && c.x < board_width && c.y >= board_upper && c.y < board_lower

func get_board_page_random_coord():
	var page_range = board_ui.get_page_range()
	page_range[1] -= 10
	var cands = []
	for y in range(page_range[0], page_range[1]):
		for x in G.board_width:
			var c = Vector2i(x, y)
			if cells[c].gem:
				cands.append(Vector2i(x, y))
	return cands.pick_random()

func get_res_id(type_name : StringName, name : String):
	match type_name:
		&"Item": return item_datas.find(name)
		&"Spell": return spells.find(name)
		&"Talent": return talent_tree.find(name)
		&"Tech": return technologies.find(name)
	return -1

func get_res_data(type_name : StringName, id : int):
	match type_name:
		&"Item": return item_datas.datas[id].dummy
		&"Spell": return spells.datas[id]
		&"Talent": return talent_tree.tree[id]
		&"Tech": return technologies.datas[id]
	return null

func format_time(ticks : int):
	var secs = max(ticks / 10, 0)
	return "%02d:%02d" % [secs / 60, secs % 60]

func rect_str(r : Rect2):
	return "%d, %d, %d, %d" % [int(r.position.x), int(r.position.y), int(r.end.x), int(r.end.y)]

func format_description(desc : String, obj, lv : int = 0):
	var ret = ""
	var placeholder = ""
	for c in desc:
		if c == "%":
			placeholder += "%"
			if placeholder.length() > 1 && placeholder.right(1) == "%":
				if placeholder.length() == 2:
					ret += "%"
				else:
					var name = placeholder.substr(1, placeholder.length() - 2)
					if name.begins_with("m:"):
						var idx = int(name.substr(2))
						var m = obj.modifiers[idx]
						ret += str(m.base_value + m.value_per_lv * lv)
					else:
						var sp = name.split("|")
						if sp.size() <= 1:
							ret += str(obj.get_attr(name))
						else:
							ret += sp[max(lv - 1, 0)]
				placeholder = ""
		else:
			if placeholder.is_empty():
				ret += c
			else:
				placeholder += c
	return ret

func add_money(v : int):
	if v != 0:
		money += v
		money_txt.text = "%d" % money
		var sz = money_txt.size
		var sp
		if v > 0:
			statictics_ui.accumulated_income += v
			sp = money_add_pb.instantiate()
			sp.text = "+%d" % v
			sp.reset_size()
			sp.position = Vector2(sz.x * 0.5 - sp.size.x - randf() * 200.0, randf() * (sz.y - sp.size.y + 4.0) - 4.0)
		else:
			sp = money_cost_pb.instantiate()
			sp.text = "%d" % v
			sp.reset_size()
			sp.position = Vector2(sz.x * 0.5, (sz.y - sp.size.y) * 0.5)
		money_txt.add_child(sp)
		var tween = create_tween()
		tween.tween_interval(0.5)
		tween.tween_property(sp, "modulate:a", 0.0, 0.5)
		tween.tween_callback(sp.queue_free)

func cost_money(v : int):
	if v == -1 || debug_ui.infinite_money:
		return true
	if money >= v:
		add_money(-v)
		return true
	return false

func add_pattern(p : Pattern):
	patterns.append(p)
	patterns_ui.on_add_pattern(p)

func durability_from_y(y : int):
	var n = (int(y / 8) + 1) * 8
	return 3 + int(1.25 * ((n * n) / 32))

func add_new_cell(c : Vector2i):
	var cell = Cell.new()
	cells[c] = cell
	var is_cave = false
	if c.y > 20 && randi() % 100 < 3:
		is_cave = true
		for cc in offset_adjacents(c):
			if caves.has(cc):
				is_cave = false
				break
	var color = 0
	if !is_cave:
		color = Colors.Red + randi() % 5
		var durability = durability_from_y(c.y)
		var value = 1 + int(c.y / 1000)
		var g = Gem.new()
		g.setup(color, durability, value)
		cell.gem = g
	else:
		caves[c] = 1
	board_ui.refresh_cell(c)

func get_building(n : String) -> Building:
	for b in buildings:
		if b.name == n:
			return b
	return null

func enable_warehouse():
	if warehouse_enable:
		return
	warehouse_enable = true
	warehouse_ui.show()

func get_ui_pos(obj):
	match obj.type_name:
		&"Building":
			return obj.ui.get_global_rect().get_center()
	return Vector2(0.0, 0.0)

func block_controls(text : String):
	block_ui.show()
	block_txt.text = text

func unblock_controls():
	block_ui.hide()
	block_txt.text = ""

func add_damage_number(coord : Vector2i, value : int, is_crit : bool):
	var pos = board_ui.get_pos([coord])
	var y_range = board_ui.get_page_pct() * board_ui.content.size.y
	if pos.y + 100.0 < y_range[0] || pos.y - 100.0 > y_range[1]:
		return
	var txt = Label.new()
	txt.text = ("%d" % value) + ("!" if is_crit else "")
	txt.position = pos
	txt.reset_size()
	txt.position -= txt.size * 0.5
	board_ui.content.add_child(txt)
	var tween = create_tween()
	tween.tween_property(txt, "modulate:a", 0.0, 0.15).set_delay(0.2)
	tween.tween_callback(txt.queue_free)

func add_combo_text(coords : Array):
	var pos = board_ui.get_pos(coords)
	var txt = Label.new()
	txt.text = "Combo"
	txt.reset_size()
	pos -= txt.size * 0.5
	txt.position = pos
	board_ui.content.add_child(txt)
	var tween = create_tween()
	tween.tween_property(txt, "position", pos - Vector2(0.0, 40.0), 0.2)
	tween.parallel().tween_property(txt, "modulate:a", 0.0, 0.15).set_delay(0.2)
	tween.tween_callback(txt.queue_free)

func add_message(text : String, is_error : bool = false):
	var lb
	if is_error:
		lb = error_message_pb.instantiate()
	else:
		lb = message_pb.instantiate()
	lb.text = text
	messages_ui.add_child(lb)
	var tween = create_tween()
	tween.tween_interval(1.0)
	tween.tween_property(lb, "modulate:a", 0.0, 1.5)
	tween.tween_callback(lb.queue_free)

func get_value_increase(col : int):
	match col:
		Colors.Red: return stats.get_attr(&"red_value_increase")
		Colors.Yellow: return stats.get_attr(&"yellow_value_increase")
		Colors.Green: return stats.get_attr(&"green_value_increase")
		Colors.Blue: return stats.get_attr(&"blue_value_increase")
		Colors.Purple: return stats.get_attr(&"purple_value_increase")
	return 0

func get_cell_color(c : Vector2i):
	if !is_valid_coord(c):
		return Colors.None
	var cell = cells[c]
	if cell.gem:
		return cell.gem.color
	if cell.item:
		return cell.item.color
	return Colors.None

func inflict_damage(caster, c : Vector2i, value : int, is_crit : bool):
	var cell = cells[c]
	var g = cell.gem
	var i = cell.item
	if g:
		var d = {&"damage":value,&"is_crit":is_crit,&"coord":c}
		for s in caster.spells:
			for e in s.orb_effects:
				e.orb(caster, d)
		value = d.damage
		is_crit = d.is_crit
		if is_crit:
			value *= 2
		value = int(value * g.get_attr(&"damage_mult") * 0.01)
		g.durability -= value
		add_damage_number(c, value, is_crit)
		if g.durability <= 0:
			destroy_cell(c)
		statictics_ui.accumulated_damage += value
	if i:
		assert(!g)
		if !caves.has(c):
			destroy_cell(c)

func add_hole(c : Vector2i):
	var arr = holes[c.x]
	var l = 0
	var r = arr.size()
	while l < r:
		var m = (l + r) / 2
		if arr[m] == c.y:
			return
		elif arr[m] > c.y:
			l = m + 1
		else:
			r = m
	arr.insert(l, c.y)

func destroy_cell(c : Vector2i):
	if dead_cells.has(c):
		return
	var cell = cells[c]
	if cell.is_empty():
		return
	var g = cell.gem
	if g:
		var value = g.get_attr(&"value")
		value += get_value_increase(g.color)
		var sp = ColorRect.new()
		sp.color = Color.GOLD
		sp.size = Vector2(5, 5)
		sp.position = board_ui.tilemap.to_global(board_ui.tilemap.map_to_local(c))
		canvas.add_child(sp)
		var tween = create_tween()
		var target_rect = money_txt.get_global_rect()
		tween.tween_property(sp, "position", target_rect.position + Vector2(0, target_rect.size.y * 0.5), 0.5)
		tween.tween_callback(func():
			add_money(value)
		)
		tween.tween_callback(sp.queue_free)
	dead_cells[c] = 1

func warehouse_find_item(res_id : int):
	for i in warehouse_items.size():
		var arr = warehouse_items[i]
		if arr[0].res_id == res_id:
			return i
	return -1

func warehouse_available_slot(res_id : int):
	var idx = warehouse_find_item(res_id)
	if idx == -1:
		return warehouse_items.size()
	var arr = warehouse_items[idx]
	if arr.size() < arr[0].get_data().max_stack:
		return idx
	return -1

func warehouse_add_item(i : Item, slot : int = -1):
	if slot == -1:
		slot = warehouse_available_slot(i.res_id)
	if slot == -1:
		return
	enable_warehouse()
	if slot == warehouse_items.size():
		slot = warehouse_items.bsearch_custom([i], func(a, b):
			return a[0].res_id < b[0].res_id
		)
		warehouse_items.insert(slot, [i])
		warehouse_ui.insert(slot)
	else:
		warehouse_items[slot].append(i)
		warehouse_ui.flash(slot)
	for s in i.spells:
		for e in s.storage_effects:
			e.excute(i)

func warehouse_get_item(slot : int):
	var is_empty = false
	var arr = warehouse_items[slot]
	var i = arr.pop_back() as Item
	if arr.is_empty():
		warehouse_items.remove_at(slot)
		is_empty = true
	if is_empty:
		warehouse_ui.remove(slot)
	else:
		warehouse_ui.flash(slot)
	return [i, is_empty]

func place_item(warehouse_slot : int, c : Vector2i):
	if warehouse_items.size() <= warehouse_slot:
		return -1
	var ret = warehouse_get_item(warehouse_slot)
	var i = ret[0]
	var cell = cells[c]
	if cell.is_empty():
		cell.item = i
		i.coord = c
		i.on_placed()
		if i.is_aura():
			aura_entered(i)
		board_items.append(i)
	return ret[1]

func get_first_place():
	for y in range(board_upper, board_lower):
		for x in G.board_width:
			var c = Vector2i(x, y)
			if caves.has(c) && cells[c].is_empty():
				return c
	return Vector2i(-1, -1)
	
func get_board_page_random_place():
	var page_range = board_ui.get_page_range()
	page_range[1] -= 10
	var cands = []
	for y in range(page_range[0], page_range[1]):
		for x in G.board_width:
			var c = Vector2i(x, y)
			if caves.has(c) && cells[c].is_empty():
				cands.append(Vector2i(x, y))
	return cands.pick_random()

func max_y_until_durability(d : int):
	for y in range(board_upper, board_lower):
		if durability_from_y(y) >= d:
			return y - 1
	return 0

func first_middle_place_from_top(min_y : int):
	for y in range(min_y, board_lower):
		var x = board_width / 2
		for i in board_width:
			x += i * (1 if i % 2 == 0 else -1)
			var c = Vector2i(x, y)
			if caves.has(c) && cells[c].is_empty():
				return c
	return Vector2i(-1, -1)

func first_middle_place_from_bottom(max_y : int):
	for y in range(max_y, board_upper, -1):
		var x = board_width / 2
		for i in board_width:
			x += i * (1 if i % 2 == 0 else -1)
			var c = Vector2i(x, y)
			if caves.has(c) && cells[c].is_empty():
				return c
	return Vector2i(-1, -1)

func aura_entered(i : Item):
	var targets = []
	for c in offset_within(i.coord, i.get_attr(&"range")):
		if is_valid_coord(c):
			var cell = cells[c]
			cell.auras.append(i.coord)
			if cell.gem:
				targets.append(cell.gem)
			if cell.item:
				targets.append(cell.item)
	for s in i.spells:
		if s.is_aura:
			s.apply(i, targets, 0)

func aura_left(i : Item):
	var targets = []
	for c in offset_within(i.coord, i.get_attr(&"range")):
		if is_valid_coord(c):
			var cell = cells[c]
			cell.auras.erase(i.coord)
			if cell.gem:
				targets.append(cell.gem)
			if cell.item:
				targets.append(cell.item)
	for s in i.spells:
		if s.is_aura:
			s.revert(i, targets)

func move_cell(c_up : Vector2i, c : Vector2i):
	if is_valid_coord(c_up):
		var cell_up = cells[c_up]
		var cell = cells[c]
		if !cell_up.is_empty():
			var g = cell_up.gem
			var i = cell_up.item
			if !cell_up.auras.is_empty() && (g || i):
				for ac in cell_up.auras:
					var a = cells[ac].item
					for s in a.spells:
						if s.is_aura:
							if g:
								s.revert(a, [g])
							if i:
								s.revert(a, [i])
			if i && i.is_aura():
				aura_left(i)
			cell_up.gem = null
			cell_up.item = null
			cell.gem = g
			cell.item = i
			if i:
				i.coord = c
			if !cell.auras.is_empty() && (g || i):
				for ac in cell_up.auras:
					var a = cells[ac].item
					for s in a.spells:
						if s.is_aura:
							if g:
								s.apply(a, [g], 0)
							if i:
								s.apply(a, [i], 0)
			if i && i.is_aura():
				aura_entered(i)
			return true
	return false

func rare_gem_name(col : int):
	match col:
		Colors.Red: return "Ruby"
		Colors.Yellow: return "Heliodor"
		Colors.Green: return "Emerald"
		Colors.Blue: return "Sapphire"
		Colors.Purple: return "Amethyst"
	return ""

func detect_gems(y : int, col : int):
	for x in board_width:
		var c = Vector2i(x, y)
		var cell = cells[c]
		var g = cell.gem
		if g && !cell.item:
			if g.color == col && g.is_rare:
				var i = Item.new()
				i.setup_by_name(rare_gem_name(g.color))
				cell.gem = null
				cell.item = i
				add_message("Rare gem detected!")

var damage_ticks : int = 0
var clear_caves_ticks : int = 0
var board_change_ticks : int = 0
var detect_ticks : int = 0
var last_no_moves : bool = false
var settled : bool = false

func step():
	var page = board_ui.get_page_pct()
	var page_start = max(int(round(lerp(board_upper, board_lower, page[0]))), board_upper)
	
	if debug_ui.auto_watch:
		var found = false
		for i in range(watch_offset, 64):
			for x in board_width:
				var off = Vector2i(x, page_start + i)
				for p in patterns:
					var res = p.match_with(off)
					if !res.is_empty():
						watch_offset = i
						found = true
						break
				if found:
					break
			if found:
				break
	
	watch_start = Vector2i(0, watch_offset + page_start)
	watch_end = Vector2i(G.board_width, watch_start.y + stats.get_attr(&"watch_size"))
	board_ui.content.queue_redraw()
	
	if damage_ticks >= 10:
		for y in range(watch_start.y, watch_end.y):
			for x in board_width:
				var off = Vector2i(x, y)
				for p in patterns:
					var res = p.match_with(off)
					if !res.is_empty():
						for c in res:
							var damage = p.get_attr(&"damage") * 1
							var crit = randf() < p.get_attr(&"crit_chance") * 0.01
							inflict_damage(p, c, damage, crit)
		damage_ticks = 0
	damage_ticks += 1
	
	for b in buildings:
		b.step()
	
	if debug_ui.auto_place:
		while !warehouse_items.is_empty():
			var i = warehouse_items[0][0] as Item
			if i.name == "Bomb":
				var p = i.get_attr(&"power")
				var c = first_middle_place_from_bottom(max_y_until_durability(p))
				if c.x != -1:
					place_item(0, c)
			elif i.name == "Flag":
				var c = first_middle_place_from_top(max(20, board_upper))
				if c.x != -1:
					place_item(0, c)
			else:
				var c = get_board_page_random_place()
				place_item(0, c)
	
	for i in board_items:
		i.step()
	
	for c in dead_cells.keys():
		if !caves.has(c):
			add_hole(c)
		var cell = cells[c]
		var i = cell.item
		cell.gem = null
		cell.item = null
		if i:
			board_items.erase(i)
			if i.is_aura():
				aura_left(i)
			for s in i.spells:
				for e in s.eliminated_trigger_effects:
					e.excute(i)
		if c.y >= area_unlock_clear_region[0] && c.y < area_unlock_clear_region[1]:
			area_unlock_cleared_number += 1
	dead_cells.clear()
	
	var new_poses : Dictionary[Vector2i, Array] = {}
	var no_moves = true
	for x in board_width:
		var arr = holes[x]
		for i in arr.size():
			var y = arr[i]
			var c = Vector2i(x, y)
			var c_up = Vector2i(x, y - 1)
			if caves.has(c_up):
				c_up.y -= 1
			if is_valid_coord(c_up):
				if move_cell(c_up, c):
					arr[i] = c_up.y
					for xx in range(-3, 4):
						for yy in range(-3, 4):
							new_poses.get_or_add(c + Vector2i(xx, yy), []).append(c)
					no_moves = false
	settled = no_moves && last_no_moves
	last_no_moves = no_moves
	
	for off in new_poses.keys():
		for p in patterns:
			var res = p.match_with(off)
			var ok = false
			for c in res:
				var arr = new_poses[off]
				if arr.has(c):
					ok = true
					break
			if ok:
				add_combo_text(res)
				for c in res:
					destroy_cell(c)
	
	if clear_caves_ticks >= 10:
		clear_invalid_caves()
		clear_caves_ticks = 0
	clear_caves_ticks += 1
	
	if board_change_ticks >= 50:
		update_board_size()
		board_change_ticks = 0
	board_change_ticks += 1
	
	if detect_ticks >= 10:
		for i in rare_detections.size():
			var d = rare_detections[i]
			if d[0] != -1:
				for j in d[1]:
					d[0] = max(board_upper, d[0])
					if d[0] < board_lower:
						detect_gems(d[0], Colors.Red + i)
						d[0] += 1
		detect_ticks = 0
	detect_ticks += 1
	
	for e in buff_manager:
		e.step_buffs(1)
	
	if prerequisites_changed:
		prerequisites_changed = false
		for b in buildings:
			if b.is_enable:
				b.collect_products()
				b.ui.update_product_list()
	
	if settled:
		if debug_ui.auto_exit_when_settled:
			if debug_ui.auto_exit_time == -1 || elapsed_ticks >= debug_ui.auto_exit_time:
				debug_ui.auto_exit_when_settled = false
				var file = FileAccess.open("G:\\InfiniteJewel\\test\\samples\\%d.txt" % OS.get_process_id(), FileAccess.WRITE)
				file.store_string("%d" % money)
				file.close()
				get_tree().quit()
	
	elapsed_ticks += 1
	
	statictics_ui.step()

func board_size_changed():
	area_unlock_clear_region = [board_lower - area_unlock_clear_size, board_lower]
	area_unlock_clear_required_number = int(area_unlock_clear_size * board_width * area_unlock_clear_required_percentage * 0.01)
	board_ui.update_control()

func clear_invalid_caves():
	var all_cleared = true
	for x in board_width:
		var c = Vector2i(x, caves_upper)
		if caves.has(c):
			var ok = true
			for cc in offset_adjacents(c):
				if is_valid_coord(cc) && !cells[cc].is_empty():
					ok = false
					all_cleared = false
			if ok:
				caves.erase(c)
	if all_cleared:
		caves_upper += 1

func update_board_size():
	var prev_board_upper = board_upper
	var prev_board_lower = board_lower
	while true:
		var changed = false
		var all_empty = true
		for x in board_width:
			var c = Vector2i(x, board_upper)
			if cells[c].gem != null:
				all_empty = false
				break
		if all_empty:
			for x in board_width:
				var c = Vector2i(x, board_upper)
				cells.erase(c)
				board_ui.tilemap.set_cell(c, -1, Vector2i(0, 0))
			board_upper += 1
			changed = true
		if !changed:
			break
	if area_unlock_cleared_number >= area_unlock_clear_required_number:
		var y0 = board_lower
		board_lower += area_size
		for y in range(y0, board_lower):
			for x in board_width:
				add_new_cell(Vector2i(x, y))
		area_unlock_cleared_number = 0
	if board_upper != prev_board_upper || board_lower != prev_board_lower:
		board_size_changed()

func select_item(id : int):
	selecting_item = id
	block_controls("Cancel")
	var item_data = item_datas.datas[id]
	var tex = board_ui.get_tile_texture(item_data.image_id)
	Input.set_custom_mouse_cursor(tex, Input.CURSOR_ARROW, Vector2(8.0, 8.0))

func cancel_selct_item():
	selecting_item = -1
	Input.set_custom_mouse_cursor(null)
	unblock_controls()

func _ready() -> void:
	holes.resize(board_width)
	
	spells = load("uid://drfsf7frpauo8")
	spells.setup()
	talent_tree = load("uid://cuec3l8g0e5k6")
	talent_tree.setup()
	item_datas = load("uid://b1xiow740xxr2")
	item_datas.setup()
	technologies = load("uid://bgwgytx16cvsx")
	technologies.setup()
	building_datas = load("uid://b2d7rxm5u6rna")
	building_datas.setup()
	
	stats.init_attributes({
		&"red_value_increase":0,
		&"yellow_value_increase":0,
		&"green_value_increase":0,
		&"blue_value_increase":0,
		&"purple_value_increase":0,
		&"watch_size":4,
		&"caves_unlocked":0,
		&"watchtower_enable":0,
		&"workshop_enable":0,
		&"tailor_shop_enable":0,
		&"alchemy_workshop_enable":0,
		&"ruby_detection_enable":0,
		&"heliodor_detection_enable":0,
		&"emerald_detection_enable":0,
		&"sapphire_detection_enable":0,
		&"amethyst_detection_enable":0})
	stats.attributes[&"caves_unlocked"].callbacks.append(func(v : int):
		if v == 1:
			if caves_locked:
				caves_locked = false
	)
	stats.attributes[&"watchtower_enable"].callbacks.append(func(v : int):
		if v == 1:
			watchtower.enable()
	)
	stats.attributes[&"workshop_enable"].callbacks.append(func(v : int):
		if v == 1:
			workshop.enable()
	)
	stats.attributes[&"tailor_shop_enable"].callbacks.append(func(v : int):
		if v == 1:
			tailor_shop.enable()
	)
	stats.attributes[&"alchemy_workshop_enable"].callbacks.append(func(v : int):
		if v == 1:
			alchemy_workshop.enable()
	)
	stats.attributes[&"ruby_detection_enable"].callbacks.append(func(v : int):
		if v == 1:
			rare_detections[0][0] = 0
	)
	stats.attributes[&"heliodor_detection_enable"].callbacks.append(func(v : int):
		if v == 1:
			rare_detections[1][0] = 0
	)
	stats.attributes[&"emerald_detection_enable"].callbacks.append(func(v : int):
		if v == 1:
			rare_detections[2][0] = 0
	)
	stats.attributes[&"sapphire_detection_enable"].callbacks.append(func(v : int):
		if v == 1:
			rare_detections[3][0] = 0
	)
	stats.attributes[&"amethyst_detection_enable"].callbacks.append(func(v : int):
		if v == 1:
			rare_detections[4][0] = 0
	)
	
	var p1 = Pattern.new()
	p1.setup([Vector3i(0, 0, 0), Vector3i(1, 0, -1), Vector3i(2, 0, -2), Vector3i(3, 0, -3)] as Array[Vector3i])
	add_pattern(p1)
	var p2 = Pattern.new()
	p2.setup([Vector3i(0, 0, 0), Vector3i(0, 1, -1), Vector3i(0, 2, -2), Vector3i(0, 3, -3)] as Array[Vector3i])
	add_pattern(p2)
	var p3 = Pattern.new()
	p3.setup([Vector3i(0, 0, 0), Vector3i(1, -1, 0), Vector3i(2, -2, 0), Vector3i(3, -3, 0)] as Array[Vector3i])
	add_pattern(p3)
	
	for y in range(board_upper, board_lower):
		for x in board_width:
			add_new_cell(Vector2i(x, y))
	board_size_changed()
	
	watchtower_ui.building = watchtower
	watchtower.ui = watchtower_ui
	watchtower.setup(building_datas.find("Watchtower"))
	workshop_ui.building = workshop
	workshop.ui = workshop_ui
	workshop.setup(building_datas.find("Workshop"))
	tailor_shop_ui.building = tailor_shop
	tailor_shop.ui = tailor_shop_ui
	tailor_shop.setup(building_datas.find("Tailor Shop"))
	alchemy_workshop_ui.building = alchemy_workshop
	alchemy_workshop.ui = alchemy_workshop_ui
	alchemy_workshop.setup(building_datas.find("Alchemy Workshop"))
	
	for i in 5:
		rare_detections.append([-1, 1])
	
	for t in talent_tree.tree:
		if t.init_lv > 0:
			t.add_points(t.init_lv)
	
	block_ui.gui_input.connect(func(event: InputEvent):
		if selecting_item != -1:
			if event is InputEventMouseButton:
				if event.button_index == MOUSE_BUTTON_LEFT && event.pressed:
					cancel_selct_item()
	)
	
	board_ui.content.mouse_entered.connect(func():
		hover_ui.timer.start()
	)
	board_ui.content.mouse_exited.connect(func():
		hover_ui.timer.stop()
		hover_ui.set_text("")
	)
	board_ui.content.gui_input.connect(func(event: InputEvent):
		if selecting_item != -1:
			if event is InputEventMouseButton:
				if event.button_index == MOUSE_BUTTON_LEFT && event.pressed:
					if !caves_locked:
						var mpos = board_ui.tilemap.get_local_mouse_position()
						var coord = board_ui.tilemap.local_to_map(mpos)
						var ok = false
						if caves.has(coord):
							if cells[coord].is_empty():
								ok = true
						else:
							var dist = 10000.0
							for c in offset_adjacents(coord):
								if caves.has(c) && cells[c].is_empty():
									var d = board_ui.tilemap.map_to_local(c).distance_to(mpos)
									if d < dist:
										dist = d
										coord = c
										ok = true
						if ok:
							if place_item(warehouse_find_item(selecting_item), coord):
								cancel_selct_item()
		else:
			if event is InputEventMouseButton:
				if event.button_index == MOUSE_BUTTON_LEFT && event.pressed:
					var mpos = board_ui.tilemap.get_local_mouse_position()
					var coord = board_ui.tilemap.local_to_map(mpos)
					if debug_ui.click_clear_enable:
						for c in offset_within(coord, debug_ui.click_clear_range):
							if is_valid_coord(c):
								destroy_cell(c)
					if debug_ui.click_spawn_enable:
						var cell = cells[coord]
						if cell.gem:
							cell.gem = null
						if cell.item:
							cell.item = null
						var i = Item.new()
						i.setup(debug_ui.click_spawn_id)
						cell.item = i
						i.coord = coord
						board_items.append(i)
	)
	
	step_timer.timeout.connect(step)
	refresh_timer.timeout.connect(board_ui.refresh_board)

func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		if debug_ui.key_change_color_enable:
			if event.is_pressed():
				var mpos = board_ui.tilemap.get_local_mouse_position()
				var coord = board_ui.tilemap.local_to_map(mpos)
				if is_valid_coord(coord):
					var g = cells[coord].gem
					if g:
						if event.keycode >= KEY_1 && event.keycode <= KEY_5:
							var col = Colors.Red + event.keycode - KEY_1
							if g.color != col:
								g.color = col
		if debug_ui.manual:
			if event.is_pressed():
				if event.keycode == KEY_F1:
					step()
				elif event.keycode == KEY_F2:
					for i in 10:
						step()
				elif event.keycode == KEY_F3:
					for i in 100:
						step()
	elif event is InputEventMouseButton:
		if selecting_item != -1:
			if event.is_pressed() && event.button_index == MOUSE_BUTTON_RIGHT:
				cancel_selct_item()
