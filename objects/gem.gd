extends Entity

class_name Gem

const type_name : StringName = &"Gem"
const name : String = ""
const category : StringName = &""

static var sid : int = 0
static var dummy : Gem = Gem.new()

var id : int
var color : int
var durability : int
var is_rare : bool = false

func _init() -> void:
	id = sid
	sid += 1
	init_attributes({&"max_durability":1,&"value":0,&"damage_mult":100})
	if randf() < 0.0001:
		is_rare = true

func setup(_color : int, max_durability : int, value : int):
	color = _color
	durability = max_durability
	attributes[&"max_durability"].base_value = max_durability
	attributes[&"value"].base_value = value
	dummy.transfer_born_stats(self)
