class_name Enemy
extends CharacterBody3D

signal died

@export var speed := 2.5
@export var max_health := 100
@export var contact_damage := 10
@export var attack_range := 1.0
@export var attack_cooldown := 1.0

const BAR_WIDTH := 1.2
const BAR_HEIGHT := 0.16

var health: int
var player: Player
var attack_timer := 0.0
var health_bar: MeshInstance3D
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

func _ready() -> void:
	health = max_health
	player = get_tree().get_first_node_in_group("player") as Player
	_create_health_bar()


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
	health = maxi(health - amount, 0)
	_update_health_bar()
	if health == 0:
		died.emit()
		queue_free()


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
