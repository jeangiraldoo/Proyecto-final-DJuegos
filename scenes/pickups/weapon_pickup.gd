extends Area3D

@export var weapon: Weapon

var player: Node3D


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

	if weapon:
		var model := weapon.scene.instantiate() as Node3D
		model.scale = Vector3.ONE * 0.6
		add_child(model)


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		player = body


func _on_body_exited(body: Node3D) -> void:
	if body == player:
		player = null


func _unhandled_input(event: InputEvent) -> void:
	if player and event.is_action_pressed("interact") and player.add_weapon(weapon):
		get_viewport().set_input_as_handled()
		queue_free()
