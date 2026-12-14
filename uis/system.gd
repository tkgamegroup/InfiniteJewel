extends Control

@export var touch_check : CheckBox

func _ready() -> void:
	touch_check.set_pressed_no_signal(G.touch_mode == 1)
	touch_check.toggled.connect(func(v : bool):
		G.change_touch_mode(1 if v else 0)
	)
