extends Resource

class_name Weapon

@export var name: String
@export var damage: int
@export var scene: PackedScene
@export var magazine_size: int
@export var reserve_size: int
@export var melee := false

var ammo: int
var reserve_ammo: int


func make_instance() -> Weapon:
	var instance := duplicate() as Weapon
	instance.ammo = magazine_size
	instance.reserve_ammo = reserve_size
	return instance
