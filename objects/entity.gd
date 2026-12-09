extends RefCounted

class_name Entity

enum Status
{
	Fragile = 1 << 0,
	Count = 1
}

static func status_name(s : int):
	match s:
		Status.Fragile: return "Fragile"
	return ""

static var spell_to_status : Dictionary

var attributes : Dictionary[StringName, Attribute]
var spells : Array[Spell]
## Array of [Spell, duration]
var buffs : Array[Array]
var status : int = 0

func init_attributes(_attrs : Dictionary):
	for n in _attrs.keys():
		var a = Attribute.new()
		a.base_value = _attrs[n]
		attributes[n] = a

func init_attribute_names(attr_names : Array):
	for n in attr_names:
		var a = Attribute.new()
		attributes[n] = a

func get_attr(n : StringName):
	return attributes[n].get_value()

func add_mod(n : StringName, source, type : int, value, priority : int, category : int = 0):
	attributes[n].add_modifier(source, type, value, priority, category)

func remove_mod(n : StringName, source):
	attributes[n].remove_modifier(source)

func learn(id : int):
	for s in spells:
		if s.id == id:
			return
	var s = G.spells.datas[id]
	if !s.family.is_empty():
		for i in range(spells.size() - 1, -1, -1):
			if spells[i].family == s.family && spells[i].lv < s.lv:
				spells.remove_at(i)
	spells.append(s)

func unlearn(id : int):
	for s in spells:
		if s.id == id:
			spells.erase(s)
			return

func unlearn_family(id : int):
	var s0 = G.spells.datas[id]
	for i in range(spells.size() - 1, -1, -1):
		var s = spells[i]
		if s.id == id || (!s0.family.is_empty() && s0.family == s.family):
			spells.remove_at(i)

func find_buff(s : Spell):
	for i in buffs.size():
		if buffs[i][0] == s:
			return i
	return -1

func add_buff(s : Spell, duration : int):
	var idx = find_buff(s)
	if idx == -1:
		s.apply(s, [self], 0)
		buffs.append([s, duration])
		G.buff_manager[self] = 1
		if spell_to_status.has(s.id):
			status |= spell_to_status[s.id]

func remove_buff(s : Spell):
	var idx = find_buff(s)
	if idx != -1:
		buffs.remove_at(idx)
		s.revert(s, [self])
		if buffs.is_empty():
			G.buff_manager.erase(self)
		if spell_to_status.has(s.id):
			status &= ~spell_to_status[s.id]

func step_buffs(ticks : int):
	for i in range(buffs.size() - 1, -1, -1):
		var b = buffs[i]
		if b[1] != -1:
			b[1] -= ticks
			if b[1] <= 0:
				var s = b[0]
				buffs.remove_at(i)
				s.revert(s, [self])
	if buffs.is_empty():
		G.buff_manager.erase(self)

func transfer_born_stats(target : Entity):
	for n in attributes.keys():
		for m in attributes[n].modifiers:
			target.add_mod(n, m.source, m.type, m.value, m.priority, m.category)
