class_name Enemy
extends CharacterBody3D

signal died

@export var speed := 2.5
@export var max_health := 100
@export var contact_damage := 10
@export var attack_range := 1.0
@export var attack_cooldown := 1.0
@export var min_groan_delay := 4.5
@export var max_groan_delay := 10.0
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

@onready var anim_player: AnimationPlayer = find_child("AnimationPlayer", true, false) as AnimationPlayer
@onready var collision_shape: CollisionShape3D = $CollisionShape3D
@onready var groan_audio: AudioStreamPlayer3D = find_child("AudioStreamPlayer3D*", true, false) as AudioStreamPlayer3D

var health: int
var player: Player
var attack_timer := 0.0
var groan_timer := 0.0
var health_bar_bg: MeshInstance3D
var health_bar: MeshInstance3D
var inventory: Array[Resource] = []
var ammo_inventory: Array[Resource] = []
var dead := false
var is_attacking := false
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")


func _ready() -> void:
	health = max_health
	player = get_tree().get_first_node_in_group("player") as Player
	# Desfase inicial aleatorio para que ninguna instancia empiece a sonar al mismo tiempo
	groan_timer = randf_range(0.5, max_groan_delay)
	_create_health_bar()
	_roll_inventory()
	if anim_player:
		anim_player.animation_finished.connect(_on_animation_finished)


func _roll_inventory() -> void:
	if not weapon_pool.is_empty() and randf() < weapon_drop_chance:
		inventory.append(weapon_pool.pick_random())
	if not ammo_pool.is_empty() and randf() < ammo_drop_chance:
		ammo_inventory.append(ammo_pool.pick_random())
	if not item_pool.is_empty() and randf() < item_drop_chance:
		inventory.append(item_pool.pick_random())


func _physics_process(delta: float) -> void:
	if dead:
		return

	if not is_on_floor():
		velocity.y -= gravity * delta

	attack_timer -= delta
	_process_groan(delta)

	if player:
		var to_player := player.global_position - global_position
		to_player.y = 0.0
		var distance := to_player.length()

		if distance > 0.1:
			var direction := to_player.normalized()
			look_at(global_position + direction, Vector3.UP)

			if is_attacking:
				velocity.x = 0.0
				velocity.z = 0.0
			else:
				velocity.x = direction.x * speed
				velocity.z = direction.z * speed
				_play_anim("Walk")
		else:
			velocity.x = 0.0
			velocity.z = 0.0
			if not is_attacking:
				_play_anim("Idle")

		if distance <= attack_range and attack_timer <= 0.0 and not is_attacking:
			is_attacking = true
			velocity.x = 0.0
			velocity.z = 0.0
			_play_anim("Attack", true)
			player.take_damage(contact_damage)
			attack_timer = attack_cooldown

	move_and_slide()


func _process_groan(delta: float) -> void:
	if not groan_audio or groan_audio.playing:
		return

	groan_timer -= delta
	if groan_timer <= 0.0:
		if player and global_position.distance_to(player.global_position) <= 22.0:
			groan_audio.pitch_scale = randf_range(0.85, 1.15)
			groan_audio.play()
		groan_timer = randf_range(min_groan_delay, max_groan_delay)


func _play_anim(anim_name: String, force_restart: bool = false) -> void:
	if not anim_player or not anim_player.has_animation(anim_name):
		return
	if force_restart or anim_player.current_animation != anim_name:
		anim_player.play(anim_name)


func _on_animation_finished(anim_name: StringName) -> void:
	if anim_name == &"Attack":
		is_attacking = false
	elif anim_name == &"Death":
		queue_free()


func take_damage(amount: int) -> void:
	if dead:
		return
	health = maxi(health - amount, 0)
	_update_health_bar()
	if health == 0:
		dead = true
		is_attacking = false
		velocity = Vector3.ZERO
		if collision_shape:
			collision_shape.set_deferred("disabled", true)
		if health_bar_bg:
			health_bar_bg.visible = false
		if health_bar:
			health_bar.visible = false
		if groan_audio:
			groan_audio.pitch_scale = randf_range(0.72, 0.82)
			groan_audio.play()
		died.emit()
		_drop_inventory()
		if anim_player and anim_player.has_animation("Death"):
			anim_player.play("Death")
			await get_tree().create_timer(3.5).timeout
			if is_instance_valid(self):
				queue_free()
		else:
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
	health_bar_bg = _make_bar_quad(Color(0.4, 0.4, 0.4), 0)
	health_bar_bg.position = Vector3(0.0, 2.1, 0.0)
	add_child(health_bar_bg)

	health_bar = _make_bar_quad(Color(0.2, 0.9, 0.2), 1)
	health_bar.position = health_bar_bg.position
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
