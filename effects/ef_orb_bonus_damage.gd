extends Effect

class_name EfOrbBonusDamage

@export var value : int

func orb(caster, datas : Dictionary):
	datas.damage += value
