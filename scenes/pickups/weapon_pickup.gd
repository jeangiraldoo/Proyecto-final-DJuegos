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

	await get_tree().physics_frame
	for body in get_overlapping_bodies():
		_on_body_entered(body)


func prompt_text() -> String:
	return "Press E to pick up %s" % weapon.name


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		player = body
		player.register_pickup(self)


func _on_body_exited(body: Node3D) -> void:
	if body == player:
		player.unregister_pickup(self)
		player = null


func _unhandled_input(event: InputEvent) -> void:
	if player and event.is_action_pressed("interact") and player.add_weapon(weapon):
		get_viewport().set_input_as_handled()
		player.unregister_pickup(self)
		queue_free()
