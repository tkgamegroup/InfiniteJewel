extends Control

class_name UiTalentTree

@export var container : GridContainer
@export var dependencies_layer : Control
@export var timer : Timer

const slot_size = Vector2(42, 69)
const max_columns = 5
const hgap = 48.0
const vgap = 24.0
const line_pb = preload("res://sprites/direct_line.tscn")

func slot_center(row : int, column : int):
	return Vector2(column, row) * (slot_size + Vector2(hgap, vgap)) + slot_size * Vector2(0.5, 0.3)

func _ready() -> void:
	container.columns = max_columns
	container.add_theme_constant_override(&"h_separation", hgap)
	container.add_theme_constant_override(&"v_separation", vgap)
	
	for t in G.talent_tree.tree:
		var row = t.row
		var curr_rows = container.get_child_count() / max_columns
		if row >= curr_rows:
			var n = row - curr_rows + 1
			for i in n:
				for j in max_columns:
					var slot = Control.new()
					slot.custom_minimum_size = slot_size
					container.add_child(slot)
		var col = t.column
		var ui = G.talent_pb.instantiate()
		ui.setup(t)
		container.get_child(row * max_columns + col).add_child(ui)
		t.ui = ui
		
	for t in G.talent_tree.tree:
		if !t.prerequisite.is_empty():
			var pre = G.talent_tree.find_data(t.prerequisite)
			var p0 = slot_center(pre.row, pre.column)
			var p1 = slot_center(t.row, t.column)
			var line = line_pb.instantiate()
			line.add_point(p0)
			line.add_point(p1)
			dependencies_layer.add_child(line)
	
	timer.timeout.connect(func():
		for t in G.talent_tree.tree:
			t.ui.update_frame()
	)
