extends Effect

class_name EfPreserve

func excute(caster):
	var i = caster as Item
	G.warehouse_add_item(i)
