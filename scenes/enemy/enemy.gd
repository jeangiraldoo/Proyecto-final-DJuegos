class_name Enemy
extends CharacterBody3D

signal died

@export var speed := 2.5
@export var max_health := 100
@export var contact_damage := 10
@export var attack_range := 1.0
@export var attack_cooldown := 1.0
@export var weapon_pool: Array[Resource]
@export var ammo_pool: Array[Resource]
@export var item_pool: Array[Resource]
@export_range(0.0, 1.0) var weapon_drop_chance := 0.25
@export_range(0.0, 1.0) var ammo_drop_chance := 0.25
@export_range(0.0, 1.0) var item_drop_chance := 0.1

const BAR_WIDTH := 1.2
const BAR_HEIGHT := 0.16
const WEAPON_PICKUP := preload("res://scenes/pickups/weapon_pickup.tscn")
const HERB_PICKUP := preload("res://scenes/pickups/herb_pickup.tscn")
const AMMO_PICKUP := preload("res://scenes/pickups/ammo_pickup.tscn")

var health: int
var player: Player
var attack_timer := 0.0
var health_bar: MeshInstance3D
var inventory: Array[Resource] = []
var ammo_inventory: Array[Resource] = []
var dead := false
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

func _ready() -> void:
	health = max_health
	player = get_tree().get_first_node_in_group("player") as Player
	_create_health_bar()
	_roll_inventory()


func _roll_inventory() -> void:
	if not weapon_pool.is_empty() and randf() < weapon_drop_chance:
		inventory.append(weapon_pool.pick_random())
	if not ammo_pool.is_empty() and randf() < ammo_drop_chance:
		ammo_inventory.append(ammo_pool.pick_random())
	if not item_pool.is_empty() and randf() < item_drop_chance:
		inventory.append(item_pool.pick_random())


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta

	attack_timer -= delta

	if player:
		var to_player := player.global_position - global_position
		to_player.y = 0.0
		if to_player.length() > 0.1:
			var direction := to_player.normalized()
			velocity.x = direction.x * speed
			velocity.z = direction.z * speed
			look_at(global_position + direction, Vector3.UP)
		else:
			velocity.x = 0.0
			velocity.z = 0.0

		if to_player.length() <= attack_range and attack_timer <= 0.0:
			player.take_damage(contact_damage)
			attack_timer = attack_cooldown

	move_and_slide()


func take_damage(amount: int) -> void:
	if dead:
		return
	health = maxi(health - amount, 0)
	_update_health_bar()
	if health == 0:
		dead = true
		died.emit()
		_drop_inventory()
		queue_free()


func _drop_inventory() -> void:
	for item in inventory:
		var pickup
		if item is Weapon:
			pickup = WEAPON_PICKUP.instantiate()
			pickup.weapon = item
		else:
			pickup = HERB_PICKUP.instantiate()
			pickup.herb = item
		_place_on_ground(pickup)

	for weapon in ammo_inventory:
		var pickup = AMMO_PICKUP.instantiate()
		pickup.weapon = weapon
		pickup.amount = weapon.magazine_size
		_place_on_ground(pickup)


func _place_on_ground(pickup: Node3D) -> void:
	var offset := Vector3(randf_range(-0.5, 0.5), 0.0, randf_range(-0.5, 0.5))
	get_parent().add_child(pickup)
	pickup.global_position = Vector3(global_position.x, 0.1, global_position.z) + offset


func _create_health_bar() -> void:
	var background := _make_bar_quad(Color(0.4, 0.4, 0.4), 0)
	background.position = Vector3(0.0, 1.5, 0.0)
	add_child(background)

	health_bar = _make_bar_quad(Color(0.2, 0.9, 0.2), 1)
	health_bar.position = background.position
	add_child(health_bar)


func _make_bar_quad(color: Color, priority: int) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = Vector2(BAR_WIDTH, BAR_HEIGHT)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.no_depth_test = true
	material.render_priority = priority
	material.albedo_color = color
	quad.material = material
	var mesh := MeshInstance3D.new()
	mesh.mesh = quad
	return mesh


func _update_health_bar() -> void:
	var quad := health_bar.mesh as QuadMesh
	quad.size = Vector2(BAR_WIDTH * health / max_health, BAR_HEIGHT)
