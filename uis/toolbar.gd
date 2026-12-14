extends Control

@export var list : Control
@export var timer : Timer

var selecting : int = 0
var last_drag : int = -1

func _ready() -> void:
	for i in list.get_child_count():
		var ui = list.get_child(i)
		if i == selecting:
			ui.frame.modulate.a = 1.0
		ui.lb_lt.show()
		ui.lb_lt.text = "%d" % ((i + 1) % 10)
		ui.set_pressed(func():
			list.get_child(selecting).frame.modulate.a = 0.0
			selecting = i
			ui.frame.modulate.a = 1.0
			var obj = ui.obj
			G.select_item(obj.res_id if obj else -1)
		)
		ui.can_drag = true
		ui.place = &"toolbar"
		ui.accept_drops = [&"toolbar", &"warehouse"]
		ui.drag_cb = func():
			last_drag = i
		ui.drop_cb = func(data : Dictionary):
			var from = data[&"from"]
			var obj = data[&"item"]
			if from == &"toolbar":
				list.get_child(last_drag).set_obj(ui.obj)
				last_drag = -1
			ui.set_obj(obj)
			if selecting == i:
				G.select_item(obj.res_id if obj else -1)
	timer.timeout.connect(func():
		for i in list.get_child_count():
			var ui = list.get_child(i)
			var obj = ui.obj
			if obj:
				ui.lb_rb.show()
				var arr = G.warehouse_items[G.warehouse_find_item(obj.res_id)]
				ui.lb_rb.text = "%d" % arr.size()
			else:
				ui.lb_rb.hide()
	)

func _process(delta: float) -> void:
	if last_drag != -1:
		if !get_viewport().gui_is_dragging():
			list.get_child(last_drag).set_obj(null)
			last_drag = -1
