extends Control

class_name UiWarehouse

@export var list : Control

func connect_ui(ui : Control, idx : int):
	var arr = G.warehouse_items[idx]
	ui.setup(arr[0])
	ui.can_drag = true
	ui.place = &"warehouse"

func insert(idx : int):
	var ui = G.icon_pb.instantiate()
	connect_ui(ui, idx)
	ui.lb_rb.show()
	list.add_child(ui)
	list.move_child(ui, idx)
	flash(idx)

func remove(idx : int):
	list.get_child(idx).queue_free()

func flash(idx : int):
	var arr = G.warehouse_items[idx]
	var ui = list.get_child(idx)
	ui.lb_rb.text = "%d" % arr.size()
	ui.lb_rb.scale = Vector2(1.2, 1.2)
	var tween = G.create_tween()
	tween.tween_property(ui.lb_rb, "scale", Vector2(1.0, 1.0), 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BOUNCE)

func refresh(idx : int):
	var ui = list.get_child(idx)
	connect_ui(ui, idx)

func _ready() -> void:
	pass
