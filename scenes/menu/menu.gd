extends Control


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	$Embers.position = Vector2(size.x * 0.5, size.y)
	$CenterContainer/VBoxContainer/HordeButton.grab_focus()


func _on_campaign_button_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/campaign/campaign.tscn")


func _on_horde_button_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/main/main.tscn")
