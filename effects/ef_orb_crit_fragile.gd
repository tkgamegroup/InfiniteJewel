extends Effect

class_name EfOrbCritFragile

@export var chance : int

var spell_id : int = -1

func orb(caster, datas : Dictionary):
	if datas.is_crit:
		if randi() % 100 < chance:
			if spell_id == -1:
				spell_id = G.spells.find("Fragile")
			var cell = G.cells[datas.coord]
			if cell.gem:
				var s = G.spells.datas[spell_id]
				cell.gem.add_buff(s, -1)
