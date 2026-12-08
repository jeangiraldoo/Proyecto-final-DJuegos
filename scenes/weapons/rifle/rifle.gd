extends Node3D

const SPREAD := 0.02

var weapon_data: Weapon
@onready var sonido_disparo: AudioStreamPlayer = $AudioStreamPlayer

func shoot(camera: Camera3D, player: CharacterBody3D) -> void:
	sonido_disparo.play()
	var from := camera.global_position
	var forward := -camera.global_basis.z
	var damage := weapon_data.damage

	var dir := (forward + camera.global_basis * Vector3(randf_range(-SPREAD, SPREAD), randf_range(-SPREAD, SPREAD), 0.0)).normalized()
	var query := PhysicsRayQueryParameters3D.create(from, from + dir * 100.0)
	query.exclude = [player.get_rid()]
	var result := get_world_3d().direct_space_state.intersect_ray(query)

	if result and result.collider.has_method("take_damage"):
		result.collider.take_damage(damage)
		print("damage: ", damage)
