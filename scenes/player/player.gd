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
var shots_fired := 0
var herbs_used := 0

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var ammo_label: Label = $CanvasLayer/AmmoLabel
@onready var prompt_label: Label = $CanvasLayer/PromptLabel
@onready var walk_sound: AudioStreamPlayer = $WalkSound

var nearby_pickups: Array = []

const INVENTORY_ACTIONS := ["num_one", "num_two", "num_three", "num_four", "num_five", "num_six", "num_seven", "num_eight", "num_nine"]

var inventory : Array[Resource] = [null, null, null, null, null, null, null, null, null]

var curr_item: Resource
var curr_slot := -1
var held_object: Node3D

const KNIFE_RESOURCE: Weapon = preload("res://scenes/weapons/knife/resource.tres")
var knife: Weapon

func _ready() -> void:
	add_to_group("player")
	health = max_health
	knife = KNIFE_RESOURCE.make_instance()
	hold_item(knife, -1)
	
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
	elif event.is_action_pressed("reload"):
		reload_weapon()
	elif event.is_action_pressed("knife"):
		equip_knife()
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


func register_pickup(pickup: Node) -> void:
	if not nearby_pickups.has(pickup):
		nearby_pickups.append(pickup)
	update_prompt()


func unregister_pickup(pickup: Node) -> void:
	nearby_pickups.erase(pickup)
	update_prompt()


func update_prompt() -> void:
	if nearby_pickups.is_empty():
		prompt_label.text = ""
	else:
		prompt_label.text = nearby_pickups.back().prompt_text()


func add_weapon(weapon: Weapon) -> bool:
	return add_item(weapon.make_instance())


func add_ammo(weapon: Weapon, amount: int) -> bool:
	for item in inventory:
		var owned := item as Weapon
		if owned and owned.name == weapon.name and owned.reserve_ammo < owned.reserve_size:
			owned.reserve_ammo = mini(owned.reserve_ammo + amount, owned.reserve_size)
			update_ammo_label()
			return true
	return false


func add_item(item: Resource) -> bool:
	var slot := inventory.find(null)
	if slot == -1:
		return false

	inventory[slot] = item
	if not curr_item:
		equip_inventory_item(slot)
	return true


func equip_inventory_item(slot: int):
	if not inventory[slot]:
		return
	hold_item(inventory[slot], slot)


func swap_slots(a: int, b: int) -> void:
	var temp = inventory[a]
	inventory[a] = inventory[b]
	inventory[b] = temp
	if curr_slot == a:
		curr_slot = b
	elif curr_slot == b:
		curr_slot = a


func equip_knife() -> void:
	if curr_item != knife:
		hold_item(knife, -1)


func hold_item(item: Resource, slot: int) -> void:
	if held_object:
		camera.remove_child(held_object)
		held_object.queue_free()

	curr_item = item
	curr_slot = slot

	held_object = item.scene.instantiate()
	if item is Weapon:
		held_object.weapon_data = item
	held_object.position = Vector3(0.9, held_object.position.y, -0.8)

	camera.add_child(held_object)
	update_ammo_label()


func heal(amount: int) -> void:
	if dead:
		return
	health = mini(health + amount, max_health)
	health_changed.emit(health, max_health)


func use_herb() -> void:
	herbs_used += 1
	heal(curr_item.heal_amount)
	inventory[curr_slot] = null
	hold_item(knife, -1)


func reload_weapon() -> void:
	var weapon := curr_item as Weapon
	if not weapon:
		return

	var amount := mini(weapon.magazine_size - weapon.ammo, weapon.reserve_ammo)
	if amount <= 0:
		return
	weapon.ammo += amount
	weapon.reserve_ammo -= amount
	update_ammo_label()


func update_ammo_label() -> void:
	var weapon := curr_item as Weapon
	if weapon and not weapon.melee:
		ammo_label.text = "%d / %d" % [weapon.ammo, weapon.reserve_ammo]
	else:
		ammo_label.text = ""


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
		if is_on_floor() and not walk_sound.playing:
			walk_sound.play()
	else:
		velocity.x = move_toward(velocity.x, 0.0, speed)
		velocity.z = move_toward(velocity.z, 0.0, speed)
		if walk_sound.playing:
			walk_sound.stop()

	move_and_slide()


func _process(delta: float) -> void:
	fire_cooldown -= delta
	if Input.is_action_pressed("shoot") and curr_item is Weapon:
		use_weapon()


func use_weapon() -> void:
	if not curr_item or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return

	if curr_item is Herb:
		use_herb()
		return

	var weapon := curr_item as Weapon
	if fire_cooldown > 0.0 or (not weapon.melee and weapon.ammo <= 0):
		return

	fire_cooldown = fire_rate
	if not weapon.melee:
		shots_fired += 1
		weapon.ammo -= 1
		update_ammo_label()
	held_object.shoot(camera, $".")
