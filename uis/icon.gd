extends Control

class_name UiIcon

@export var frame : Control
@export var tex_rect : TextureRect
@export var lb_lt : Label
@export var lb_rb : Label

var is_button : bool = false
var obj
var can_drag : bool = false
var place : StringName
var accept_drops : Array
var pressed_cb : Callable
var extra_tooltip_cb : Callable
var drag_cb : Callable
var drop_cb : Callable

func setup(_obj):
	obj = _obj

func set_obj(_obj):
	obj = _obj
	if obj:
		match obj.type_name:
			&"Item":
				tex_rect.texture = G.board_ui.get_tile_texture(obj.get_data().image_id)
			&"Tech":
				tex_rect.texture = G.spell_frames.get_frame_texture(&"default", obj.spell.image_id)
			&"Spell":
				tex_rect.texture = G.spell_frames.get_frame_texture(&"default", obj.image_id)
	else:
		tex_rect.texture = null

func set_pressed(cb : Callable):
	is_button = true
	pressed_cb = cb

func _get_drag_data(at_position: Vector2) -> Variant:
	if can_drag && obj:
		var sp = TextureRect.new()
		sp.texture = tex_rect.texture
		set_drag_preview(sp)
		if !drag_cb.is_null():
			drag_cb.call()
		return {&"from":place,&"item":obj}
	return null

func _can_drop_data(at_position: Vector2, data: Variant) -> bool:
	if !accept_drops.is_empty() && data is Dictionary:
		if accept_drops.has(data[&"from"]):
			return true
	return false

func _drop_data(at_position: Vector2, data: Variant) -> void:
	if !accept_drops.is_empty() && data is Dictionary && !drop_cb.is_null():
		if accept_drops.has(data[&"from"]):
			drop_cb.call(data)

func _ready() -> void:
	set_obj(obj)
	gui_input.connect(func(event: InputEvent):
		if is_button && !pressed_cb.is_null():
			if event is InputEventMouseButton:
				if event.button_index == MOUSE_BUTTON_LEFT:
					if event.is_released():
						pressed_cb.call()
	)
	mouse_entered.connect(func():
		if is_button:
			self.self_modulate.a = 1.0
		if obj:
			var text = obj.get_display_name() + "\n" + obj.get_description(-1)
			text = text.trim_suffix("\n")
			if !extra_tooltip_cb.is_null():
				text += extra_tooltip_cb.call()
			G.hover_ui.set_text(text)
	)
	mouse_exited.connect(func():
		if is_button:
			self.self_modulate.a = 0.0
		G.hover_ui.set_text("")
	)
