extends Entity

class_name Pattern

const type_name : StringName = &"Pattern"

static var dummy : Pattern = Pattern.new()

var coords : Array[Vector3i]

func _init() -> void:
	init_attributes({&"damage":1,&"crit_chance":0})

func match_with(off : Vector2i):
	var ret = []
	var c_off = G.offset_to_cube(off)
	var first_color = G.Colors.None
	for c in coords:
		var oc = G.cube_to_offset(c_off + c)
		var col = G.get_cell_color(oc)
		if col == G.Colors.None:
			return []
		if first_color == G.Colors.None:
			first_color = col
		elif col != first_color:
			return []
		ret.append(oc)
	return ret

func setup(_coords : Array[Vector3i]):
	coords = _coords
	dummy.transfer_born_stats(self)
