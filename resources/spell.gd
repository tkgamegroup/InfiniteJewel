extends Resource

class_name Spell

const type_name : StringName = &"Spell"

@export var name : String
@export var display_name : String
@export var image_id : int
@export var description : String
@export var modifiers : Array[ModifierTarget]
@export var is_aura : bool = false
@export var auto_cast : bool = false
@export var effects : Array[Effect]
@export var channel_duration : int = -1
@export var channel_tick_effects : Array[Effect]
@export var channel_finished_effects : Array[Effect]
@export var eliminated_trigger_effects : Array[Effect]
@export var exploded_trigger_effects : Array[Effect]
@export var storage_effects : Array[Effect]
@export var orb_effects : Array[Effect]

var id : int = -1

static func is_target_satisfy(target, type : StringName, name : String, category : StringName):
	if !type.is_empty():
		if target.type_name != type:
			return false
	if !name.is_empty():
		if target.name != name:
			return false
	if !category.is_empty():
		if target.category != category:
			return false
	return true

static func get_targets(type_name : StringName, name : String = "", category : StringName = &"") -> Array[Entity]:
	var ret : Array[Entity] = []
	match type_name:
		&"Game":
			ret.append(G.stats)
		&"AllGems":
			for y in range(G.board_upper, G.board_lower):
				for x in G.board_width:
					var g = G.cells[Vector2i(x, y)].gem
					if g:
						if is_target_satisfy(g, &"", name, category):
							ret.append(g)
			ret.append(Gem.dummy)
		&"AllItems":
			for i in G.board_items:
				if is_target_satisfy(i, &"", name, category):
					ret.append(i)
			for g in G.warehouse_items:
				for i in g:
					if is_target_satisfy(i, &"", name, category):
						ret.append(i)
			for d in G.item_datas.datas:
				if is_target_satisfy(d, &"", name, category):
					ret.append(d.dummy)
		&"AllPatterns":
			for p in G.patterns:
				if is_target_satisfy(p, &"", name, category):
					ret.append(p)
			for item in G.patterns_ui.on_sells:
				if is_target_satisfy(item[1], &"", name, category):
					ret.append(item[1])
			ret.append(Pattern.dummy)
		&"AllBuildings":
			for b in G.buildings:
				if is_target_satisfy(b, &"", name, category):
					ret.append(b)
			for d in G.building_datas.datas:
				if is_target_satisfy(d, &"", name, category):
					ret.append(d.dummy)
	return ret

static func is_sucessor(base_name : String, name : String):
	var num_base = ""
	var num = ""
	for i in range(base_name.length() - 1, -1, -1):
		if !base_name[i].is_valid_int():
			num_base = base_name.substr(i + 1)
			break
	for i in range(name.length() - 1, -1, -1):
		if !name[i].is_valid_int():
			num = name.substr(i + 1)
			break
	if base_name.substr(0, base_name.length() - num_base.length()) != name.substr(0, name.length() - num.length()):
		return false
	if num.is_empty():
		return false
	if num_base.is_empty():
		num_base = "1"
	if num.to_int() > num_base.to_int():
		return true
	return false

func apply_target(caster, t, lv : int, m : ModifierTarget):
	if m.target_attribute == &"spells":
		if m.type == Modifier.Type.Add:
			t.learn(m.base_value + m.value_per_lv * max(lv - 1, 0))
	else:
		if m.type == Modifier.Type.Switch:
			t.attributes[m.target_attribute].switch(1)
		else:
			t.add_mod(m.target_attribute, caster, m.type, m.base_value + m.value_per_lv * lv, m.priority, m.category)

func revert_target(caster, t, m : ModifierTarget):
	if m.target_attribute == &"spells":
		if m.type == Modifier.Type.Add:
			t.unlearn_family(m.base_value)
	else:
		if m.type == Modifier.Type.Switch:
			t.attributes[m.target_attribute].switch(0)
		else:
			t.remove_mod(m.target_attribute, caster)

func apply(caster, targets : Array, lv : int):
	for m in modifiers:
		if targets.is_empty():
			for t in get_targets(m.target_type, m.target_name, m.target_category):
				apply_target(caster, t, lv, m)
		else:
			for t in targets:
				if is_target_satisfy(t, m.target_type, m.target_name, m.target_category):
					apply_target(caster, t, lv, m)

func revert(caster, targets : Array):
	for m in modifiers:
		if targets.is_empty():
			for t in get_targets(m.target_type, m.target_name, m.target_category):
				revert_target(caster, t, m)
		else:
			for t in targets:
				if is_target_satisfy(t, m.target_type, m.target_name, m.target_category):
					revert_target(caster, t, m)

func get_display_name():
	return display_name

func get_description(lv : int) -> String:
	return G.format_description(description, self, lv)
