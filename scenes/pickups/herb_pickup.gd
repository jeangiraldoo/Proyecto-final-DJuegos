extends Area3D

@export var herb: Herb

var player: Node3D


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

	if herb:
		var model := herb.scene.instantiate() as Node3D
		add_child(model)


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		player = body


func _on_body_exited(body: Node3D) -> void:
	if body == player:
		player = null


func _unhandled_input(event: InputEvent) -> void:
	if player and event.is_action_pressed("interact") and player.add_item(herb):
		get_viewport().set_input_as_handled()
		queue_free()
