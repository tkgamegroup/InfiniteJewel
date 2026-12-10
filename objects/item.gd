extends Entity

class_name Item

const type_name : StringName = &"Item"

var res_id : int = -1
var name : String
var color : int

var coord : Vector2i
var ticks : int = 0
var channeling : Channeling = Channeling.new()

func _init() -> void:
	init_attributes({&"duration":-1,&"power":0,&"range":0})

func get_data() -> ItemData:
	if res_id == -1:
		return null
	return G.item_datas.datas[res_id]

func get_family() -> String:
	return get_data().family

func get_category() -> String:
	return get_data().category

func is_aura():
	for s in spells:
		if s.is_aura:
			return true
	return false

func setup(id : int):
	assert(id != -1)
	res_id = id
	var d = get_data()
	name = d.name
	color = d.color
	attributes[&"duration"].base_value = d.duration
	attributes[&"power"].base_value = d.power
	attributes[&"range"].base_value = d.range
	for n in d.spell_names:
		var spell = G.spells.find_data(n)
		assert(spell)
		spells.append(spell)
	d.dummy.transfer_born_stats(self)

func setup_by_name(n : String):
	setup(G.item_datas.find(n))

func get_display_name():
	var d = get_data()
	var ret = d.display_name
	if ret.is_empty():
		ret = name
	if !d.family.is_empty():
		ret += " (Lv.%d)" % d.lv
	return ret

func get_description(unused : int) -> String:
	var d = get_data()
	var ret = G.format_description(d.description, self)
	var duration = get_attr(&"duration")
	if duration != -1:
		ret += "\nThis item last for %s in scene." % G.format_time(duration)
	return ret

func on_placed():
	for s in spells:
		if s.auto_cast:
			if s.channel_duration != -1:
				channeling.start(self, s)

func step():
	ticks += 1
	var duration = get_attr(&"duration")
	if duration != -1:
		if ticks >= duration:
			G.dead_cells[coord] = 1
	if channeling.spell:
		channeling.step(self, 1)
