extends Resource

class_name Technology

const type_name : StringName = &"Tech"

@export var name : String
@export var description : String
@export var prerequisite : String
@export var prerequisite_building : String
@export var spell_name : String

var spell : Spell
var acquired : bool = false

func acquire():
	if acquired:
		return
	acquired = true
	spell.apply(self, [], 1)

func is_prerequisites_met():
	if !prerequisite.is_empty():
		var id = G.technologies.find(prerequisite)
		assert(id != -1)
		if !G.technologies.datas[id].acquired:
			return false
	if !prerequisite_building.is_empty():
		var b = G.get_building(prerequisite_building)
		assert(b)
		if !b.is_enable:
			return false
	return true

func get_display_name():
	return name

func get_description(lv : int) -> String:
	if lv == -1:
		lv = 0
	var ret = description + "\n" + G.format_description(spell.description, spell, lv)
	return ret.trim_prefix("\n").trim_suffix("\n")
