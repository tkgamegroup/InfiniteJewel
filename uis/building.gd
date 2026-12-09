extends FoldableContainer

class_name UiBuilding

@export var product_list : Control
@export var task_list : Control
@export var timer : Timer

const slot_size = Vector2(36.0, 36.0)

var building : Building

func update_title():
	title = "%s LV.%d" % [building.name, building.lv]

func update_product_list():
	for n in product_list.get_children():
		n.queue_free()
	for i in building.products.size():
		var p = building.products[i]
		var slot = Control.new()
		slot.custom_minimum_size = slot_size
		product_list.add_child(slot)
		if p:
			var ui = G.icon_pb.instantiate()
			ui.setup(G.get_res_data(p.type_name, p.id))
			ui.set_pressed(func():
				building.add_task(i)
			)
			ui.extra_tooltip_cb = func():
				var text = ""
				if p.name == "upgrade":
					text += "\nNew at Lv.%d: " % (building.lv + 1)
					var d = building.get_data()
					for pp in d.products:
						if pp.building_lv == building.lv + 1:
							var obj = G.get_res_data(pp.type_name, pp.id)
							text += "\n  %s" % obj.get_display_name()
				if p.cost != -1:
					text += "\nCost: %d" % p.cost
				var duration = building.get_duration(p)
				if duration != -1:
					text += "\nDuration: %s" % G.format_time(duration)
				return text
			slot.add_child(ui)

func update_task_list():
	for n in task_list.get_children():
		n.queue_free()
	for i in building.tasks.size():
		var ui = G.task_pb.instantiate()
		ui.setup(building, i)
		task_list.add_child(ui)

func _ready() -> void:
	update_title()
	timer.timeout.connect(func():
		for n in task_list.get_children():
			n.update_progress()
	)
