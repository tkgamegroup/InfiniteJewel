extends Resource

class_name Spells

@export var datas : Array[Spell]

func find(n : String):
	for i in datas.size():
		if datas[i].name == n:
			return i
	return -1

func find_data(n : String):
	var idx = find(n)
	if idx == -1:
		return null
	return datas[idx]

func setup():
	for i in datas.size():
		var s = datas[i]
		s.id = i
		for e in s.effects:
			e.spell = s
		for e in s.channel_tick_effects:
			e.spell = s
		for e in s.channel_finished_effects:
			e.spell = s
		for e in s.eliminated_trigger_effects:
			e.spell = s
		for e in s.exploded_trigger_effects:
			e.spell = s
		for e in s.storage_effects:
			e.spell = s
	for i in Entity.Status.Count:
		var s = 1 << i
		var id = find(Entity.status_name(s))
		assert(id != -1)
		Entity.spell_to_status[id] = s
