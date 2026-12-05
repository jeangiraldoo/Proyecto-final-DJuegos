extends Node3D

const RANGE := 2.5

var weapon_data: Weapon

func shoot(camera: Camera3D, player: CharacterBody3D) -> void:
	var from := camera.global_position
	var to := from - camera.global_basis.z * RANGE
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [player.get_rid()]
	var result := get_world_3d().direct_space_state.intersect_ray(query)

	if result and result.collider.has_method("take_damage"):
		result.collider.take_damage(weapon_data.damage)
		print("damage: ", weapon_data.damage)
