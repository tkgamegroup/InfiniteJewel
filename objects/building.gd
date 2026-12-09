extends Entity

class_name Building

const type_name : StringName = &"Building"

var name : String
var res_id : int
var is_enable : bool = false
var products : Array[Product]
var default_product : String
var tasks : Array[BuildingTask]
var lv : int = 0

var ui : UiBuilding = null

func _init() -> void:
	init_attributes({&"max_tasks":1,&"production_time_decrease":0,&"research_time_decrease":0,&"bonus_chance":0,&"power":0})

func get_data() -> BuildingData:
	if res_id == -1:
		return null
	return G.building_datas.datas[res_id]

func setup(id : int):
	assert(id != -1)
	res_id = id
	var d = get_data()
	assert(d.upgrade_cost.is_empty() || d.upgrade_cost.size() == d.max_lv - 1)
	assert(d.upgrade_duration.is_empty() || d.upgrade_duration.size() == d.max_lv - 1)
	name = d.name
	default_product = d.default_product
	d.dummy.transfer_born_stats(self)

func enable():
	if is_enable:
		return
	is_enable = true
	
	G.enable_warehouse()
	upgrade()
	
	ui.show()
	ui.timer.start()

func upgrade():
	lv += 1
	G.prerequisites_changed = true
	G.add_message("Building completed: %s LV.%d" % [name, lv])
	
	ui.update_title()
	ui.update_product_list()

func add_product(p : Product):
	if p.type_name == &"Item":
		var d = G.item_datas.datas[p.id]
		if !d.family.is_empty():
			for i in products.size():
				var pp = products[i]
				if pp && pp.type_name == &"Item":
					var dd = G.item_datas.datas[pp.id]
					if dd.family == d.family && dd.lv < d.lv:
						for j in G.warehouse_items.size():
							var arr = G.warehouse_items[j]
							var replaced = false
							for k in arr.size():
								if arr[k].name == dd.name:
									var new_i = Item.new()
									new_i.setup_by_name(d.name)
									arr[k] = new_i
									replaced = true
							if replaced:
								G.warehouse_ui.refresh(j)
						p.index = pp.index
						products[i] = null
						break
	if p.type_name == &"Spell":
		var s = G.spells.datas[p.id]
		if !s.family.is_empty():
			for i in products.size():
				var pp = products[i]
				if pp && pp.type_name == &"Spell":
					var ss = G.spells.datas[pp.id]
					if ss.family == s.family && ss.lv < s.lv:
						p.index = pp.index
						products[i] = null
						break
	if p.type_name == &"Tech":
		var t = G.technologies.datas[p.id]
		if !t.is_prerequisites_met() || t.acquired:
			return
	if p.index == -1:
		var added = false
		for i in products.size():
			if products[i] == null:
				products[i] = p
				added = true
				break
		if !added:
			products.append(p)
	else:
		if p.index >= products.size():
			products.resize(p.index + 1)
		products[p.index] = p

func collect_products():
	products.clear()
	var d = get_data()
	for p in d.products:
		if p.building_lv <= lv:
			add_product(p)
	if lv < d.max_lv:
		var p = Product.new()
		p.type_name = &"Spell"
		p.name = "upgrade"
		p.index = 13
		p.building_lv = lv
		if !d.upgrade_cost.is_empty():
			p.cost = d.upgrade_cost[lv - 1]
		else:
			p.cost = -1
		if !d.upgrade_duration.is_empty():
			p.duration = d.upgrade_duration[lv - 1]
		else:
			p.duration = -1
		p.id = 0
		add_product(p)
	
	if !default_product.is_empty():
		for i in products.size():
			if products[i] && products[i].name == default_product:
				add_task(i)
				break
		default_product = ""

func get_duration(p : Product):
	var ret = p.duration
	if ret == -1:
		return ret
	match p.type_name:
		&"Item":
			var decrease = get_attr(&"production_time_decrease")
			if decrease > 0:
				ret *= (100 - decrease) * 0.01
		&"Tech":
			var decrease = get_attr(&"research_time_decrease")
			if decrease > 0:
				ret *= (100 - decrease) * 0.01
	return ret

func task_rewind(t : BuildingTask):
	var p = products[t.id]
	t.duration = get_duration(p)
	t.progress = 0

func add_task(idx : int):
	if products.size() <= idx:
		return
	var p = products[idx]
	if p == null:
		return
	if p.duration == 0:
		if G.cost_money(p.cost):
			match p.type_name:
				&"Spell":
					var spell = G.spells.datas[p.id]
					if spell.name == "upgrade":
						upgrade()
		else:
			G.add_message("Not enough money", true)
		return
	var max_tasks = get_attr(&"max_tasks")
	if tasks.size() >= max_tasks:
		for i in tasks.size():
			var t2 = tasks[i]
			var p2 = products[t2.id]
			if p2.type_name == &"Item":
				if G.warehouse_available_slot(p2.id) == -1:
					remove_task(i)
					break
		if tasks.size() >= max_tasks:
			return
	var t = BuildingTask.new()
	t.id = idx
	task_rewind(t)
	tasks.append(t)
	
	ui.update_task_list()

func remove_task(idx : int):
	if tasks.size() <= idx:
		return
	tasks.remove_at(idx)
	
	ui.update_task_list()

func step():
	if is_enable:
		for i in tasks.size():
			var t = tasks[i]
			var p = products[t.id]
			match p.type_name:
				&"Item":
					var slot = G.warehouse_available_slot(p.id)
					if slot != -1:
						if t.progress >= t.duration:
							var item = Item.new()
							item.setup(p.id)
							G.warehouse_add_item(item, slot)
							G.add_message("Item crafted: %s" % item.name)
							task_rewind(t)
						else:
							t.advance()
				&"Tech":
					if t.progress >= t.duration:
						var tech = G.technologies.datas[p.id]
						tech.acquire()
						G.prerequisites_changed = true
						G.add_message("Research completed: %s" % tech.name)
						remove_task(i)
					else:
						t.advance()
				&"Spell":
					var spell = G.spells.datas[p.id]
					if t.channeling.spell:
						t.channeling.step(self, 1)
						t.progress += 1
						if !t.channeling.spell:
							task_rewind(t)
					else:
						if t.progress >= t.duration:
							if spell.name == "upgrade":
								upgrade()
								remove_task(i)
							else:
								if !spell.effects.is_empty():
									for e in spell.effects:
										e.excute(self)
									task_rewind(t)
								else:
									if spell.channel_duration != -1:
										t.channeling.start(self, spell)
										t.duration = -spell.channel_duration
										t.progress = 0
						else:
							t.advance()
