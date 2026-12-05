class_name Player
extends CharacterBody3D

signal health_changed(current: int, maximum: int)
signal died

@export var speed := 6.0
@export var mouse_sensitivity := 0.002
@export var fire_rate := 0.2
@export var max_health := 100
@export var jump_velocity := 4.5

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var fire_cooldown := 0.0
var health: int
var dead := false

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D

const INVENTORY_ACTIONS := ["num_one", "num_two", "num_three", "num_four", "num_five", "num_six", "num_seven", "num_eight", "num_nine"]

var inventory : Array[Weapon] = [null, null, null, null, null, null, null, null, null]

var curr_weapon: Weapon
var held_object: Node3D

func _ready() -> void:
	add_to_group("player")
	health = max_health
	
	if not InputMap.has_action("shoot"):
		InputMap.add_action("shoot")
		var mouse_event := InputEventMouseButton.new()
		mouse_event.button_index = MOUSE_BUTTON_LEFT
		InputMap.action_add_event("shoot", mouse_event)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		use_weapon()
	elif event.is_action_pressed("shoot"):
		use_weapon()
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * mouse_sensitivity)
		head.rotate_x(-event.relative.y * mouse_sensitivity)
		head.rotation.x = clampf(head.rotation.x, -PI / 2.0, PI / 2.0)
	else:
		for slot in INVENTORY_ACTIONS.size():
			if event.is_action_pressed(INVENTORY_ACTIONS[slot]):
				equip_inventory_item(slot)
				break


func take_damage(amount: int) -> void:
	if dead:
		return
	health = maxi(health - amount, 0)
	health_changed.emit(health, max_health)
	if health == 0:
		dead = true
		died.emit()


func add_weapon(weapon: Weapon) -> bool:
	var slot := inventory.find(null)
	if slot == -1:
		return false

	inventory[slot] = weapon
	if not curr_weapon:
		equip_inventory_item(slot)
	return true


func equip_inventory_item(slot: int):
	if not inventory[slot]:
		return
	
	if held_object:
		print("previous weapon: ", curr_weapon.name)
		camera.remove_child(held_object)
		held_object.queue_free()
		
	print("Slot: ", slot)
		
	curr_weapon = inventory[slot]
		
	held_object = curr_weapon.scene.instantiate()
	held_object.weapon_data = curr_weapon
	held_object.position = Vector3(0.9, held_object.position.y, -0.8)
	
	camera.add_child(held_object)
	
	print("new weapon: ", curr_weapon.name)


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	elif Input.is_action_just_pressed("jump"):
		velocity.y = jump_velocity

	var input_dir := Input.get_vector("left", "right", "forward", "back")
	var direction := (transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()
	if direction:
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
	else:
		velocity.x = move_toward(velocity.x, 0.0, speed)
		velocity.z = move_toward(velocity.z, 0.0, speed)

	move_and_slide()


func _process(delta: float) -> void:
	fire_cooldown -= delta
	if Input.is_action_pressed("shoot"):
		use_weapon()


func use_weapon() -> void:
	if not curr_weapon or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED or fire_cooldown > 0.0:
		return

	fire_cooldown = fire_rate
	held_object.shoot(camera, $".")
