extends Resource

class_name ItemData

@export var name : String
@export var family : String
@export var lv : int = 0
@export var display_name : String
@export var category : StringName
@export var image_id : int
@export var description : String
@export var max_stack : int = 1
@export var color : int
@export var duration : int = -1
@export var power : int
@export var range : int
@export var spell_names : Array[String]

var dummy : Item = Item.new()
