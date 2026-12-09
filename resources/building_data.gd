extends Resource

class_name BuildingData

@export var name : String
@export var description : String
@export var max_lv : int = 1
@export var upgrade_cost : Array[int]
@export var upgrade_duration : Array[int]
@export var products : Array[Product]
@export var default_product : String

var dummy : Building = Building.new()
