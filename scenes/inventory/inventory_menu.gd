extends CanvasLayer

var selected_slot := -1
var slot_buttons: Array[Button] = []

@onready var player: Player = $"../Player"
@onready var heartbeat: Heartbeat = $CenterContainer/Panel/VBox/Row/Heartbeat


func _ready() -> void:
	hide()
	heartbeat.player = player
	var grid := $CenterContainer/Panel/VBox/Row/Grid
	for i in player.inventory.size():
		var button := grid.get_child(i) as Button
		slot_buttons.append(button)
		button.pressed.connect(_on_slot_pressed.bind(i))


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("inventory")):
		close()
	elif not visible and not get_tree().paused and event.is_action_pressed("inventory"):
		open()
	else:
		return
	get_viewport().set_input_as_handled()


func open() -> void:
	selected_slot = -1
	refresh()
	show()
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close() -> void:
	hide()
	selected_slot = -1
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func refresh() -> void:
	for i in slot_buttons.size():
		var text := describe(player.inventory[i])
		if i == player.curr_slot:
			text += "\n(held)"
		slot_buttons[i].text = text
		slot_buttons[i].modulate = Color(1.0, 0.8, 0.5) if i == selected_slot else Color.WHITE


func describe(item: Resource) -> String:
	if not item:
		return "-"
	var weapon := item as Weapon
	if weapon:
		return "%s\n%d / %d" % [weapon.name, weapon.ammo, weapon.reserve_ammo]
	var herb := item as Herb
	if herb:
		return "%s\nheal %d" % [herb.name, herb.heal_amount]
	return item.resource_name


func _on_slot_pressed(index: int) -> void:
	if selected_slot == -1:
		selected_slot = index
	elif selected_slot == index:
		selected_slot = -1
	else:
		player.swap_slots(selected_slot, index)
		selected_slot = -1
	refresh()
