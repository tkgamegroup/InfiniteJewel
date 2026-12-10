@tool
extends EditorPlugin

var ui : Control
var tabbar : TabBar
var sheet : Tree
var row_type : Script = null

func refresh_datas(fn : String):
	var r : Resource = load("res://datas/%s" % fn)
	sheet.clear()
	row_type = null
	for p in r.get_property_list():
		if p.type == TYPE_ARRAY && (p.usage & PROPERTY_USAGE_DEFAULT == PROPERTY_USAGE_DEFAULT):
			var arr : Array = r[p.name]
			row_type = arr.get_typed_script()
			if row_type is Resource:
				var columns = []
				for pp in row_type.get_script_property_list():
					if pp.usage & PROPERTY_USAGE_DEFAULT == PROPERTY_USAGE_DEFAULT:
						columns.append([pp.name, pp.type])
				sheet.columns = columns.size() + 1
				sheet.column_titles_visible = true
				sheet.set_column_title(0, "________")
				var i = 0
				for c in columns:
					sheet.set_column_title(i + 1, c[0])
					i += 1
				var root = sheet.create_item()
				var idx = 0
				for row in arr:
					var item = sheet.create_item(root)
					item.set_text(0, "%d" % idx)
					i = 0
					for c in columns:
						var name = c[0]
						var type = c[1]
						var val_text = ""
						if type == TYPE_STRING:
							if name == "description":
								val_text = row[name].substr(0, 50)
							else:
								val_text = row[name]
						elif type == TYPE_INT:
							val_text = "%d" % row[name]
						elif type == TYPE_BOOL:
							val_text = "%d" % int(row[name])
						elif type == TYPE_ARRAY:
							var val : Array = row[name]
							var ts = val.get_typed_script()
							if ts:
								var tsn = ts.get_global_name()
								if tsn == "Effect":
									for e in val:
										val_text += ";%s" % e.get_script().get_global_name()
										var p_str = ""
										for ppp in e.get_property_list():
											if (ppp.usage & PROPERTY_USAGE_DEFAULT == PROPERTY_USAGE_DEFAULT) && ppp.type == TYPE_INT:
												p_str += ",%s=%d" % [ppp.name, e[ppp.name]]
										p_str = p_str.trim_prefix(",")
										if !p_str.is_empty():
											val_text += "(%s)" % p_str
									val_text = val_text.trim_prefix(";")
								elif tsn == "ModifierTarget":
									for m in val:
										val_text += ";%s(%s,%s,%s):%s" % [str(m.target_type), m.target_name, m.target_family, m.target_category, str(m.target_attribute)]
										if m.target_attribute == &"spells":
											if m.type == Modifier.Type.Add:
												val_text += ".add(%d, %d)" % [m.base_value, m.value_per_lv]
										else:
											if m.type == Modifier.Type.Flat:
												val_text += "+=%d+%dn" % [m.base_value, m.value_per_lv]
											elif m.type == Modifier.Type.Pct:
												val_text += "+=(%d+%dn)%%" % [m.base_value, m.value_per_lv]
											elif m.type == Modifier.Type.Switch:
												val_text += "=%d+%dn" % [m.base_value, m.value_per_lv]
									val_text = val_text.trim_prefix(";")
								elif tsn == "Product":
									for pdt in val:
										val_text += ";%s(%s,lv%d)" % [str(pdt.type_name), pdt.name, pdt.building_lv]
									val_text = val_text.trim_prefix(";")
							else:
								var bt = val.get_typed_builtin()
								if bt == TYPE_INT:
									for v in val:
										val_text += ";%d" % v
									val_text = val_text.trim_prefix(";")
								elif bt == TYPE_STRING:
									for v in val:
										val_text += ";%s" % v
									val_text = val_text.trim_prefix(";")
						item.set_text(i + 1, val_text)
						i += 1
					idx += 1
				
				get_tree().create_timer(0.1).timeout.connect(align_tree_items)
				break

func align_tree_items():
	var font = sheet.get_theme_font("font")
	var font_size = sheet.get_theme_font_size("font_size")
	for i in range(1, sheet.columns):
		var max_width = 0.0
		var items = [sheet.get_root()]
		while !items.is_empty():
			var item = items.pop_back()
			max_width = max(max_width, font.get_string_size(item.get_text(i), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x)
			for c in item.get_children():
				items.append(c)
		sheet.set_column_custom_minimum_width(i, int(max_width) + 20)

func _get_plugin_name() -> String:
	return "Stupiton"

func _get_plugin_icon() -> Texture2D:
	return EditorInterface.get_editor_theme().get_icon("Node", "EditorIcons")

func _has_main_screen() -> bool:
	return true

func _make_visible(visible: bool) -> void:
	ui.visible = visible

func _enter_tree() -> void:
	ui = VBoxContainer.new()
	ui.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.size_flags_vertical = Control.SIZE_EXPAND_FILL
	EditorInterface.get_editor_main_screen().add_child(ui)
	ui.hide()
	
	var top_bar = HBoxContainer.new()
	top_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.add_child(top_bar)
	tabbar = TabBar.new()
	tabbar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabbar.tab_changed.connect(func(idx : int):
		refresh_datas(tabbar.get_tab_title(idx))
	)
	top_bar.add_child(tabbar)
	var refresh_button = Button.new()
	refresh_button.text = "Refresh"
	refresh_button.pressed.connect(func():
		tabbar.clear_tabs()
		for fn in DirAccess.get_files_at("res://datas"):
			if fn.ends_with(".tres"):
				if fn.get_basename() != "theme":
					tabbar.add_tab(fn)
	)
	top_bar.add_child(refresh_button)
	
	sheet = Tree.new()
	sheet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sheet.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sheet.select_mode = Tree.SELECT_ROW
	ui.add_child(sheet)

func _exit_tree() -> void:
	ui.queue_free()
	ui = null
