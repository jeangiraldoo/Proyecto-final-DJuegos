extends Node3D

@export var enemy_scene: PackedScene
@export var spawn_distance := 20.0

var kills := 0

@onready var player: Player = $Player
@onready var kill_label: Label = $UI/KillLabel
@onready var health_bar: ProgressBar = $UI/HealthBar
@onready var game_over: Control = $GameOverLayer/GameOver
@onready var game_over_kills_label: Label = $GameOverLayer/GameOver/CenterContainer/VBoxContainer/KillsLabel
@onready var restart_button: Button = $GameOverLayer/GameOver/CenterContainer/VBoxContainer/RestartButton


func _ready() -> void:
	player.health_changed.connect(_on_player_health_changed)
	player.died.connect(_on_player_died)
	health_bar.max_value = player.max_health
	health_bar.value = player.health


func _on_spawn_timer_timeout() -> void:
	var enemy := enemy_scene.instantiate() as Enemy
	add_child(enemy)
	var angle := randf() * TAU
	var offset := Vector3(cos(angle), 0.0, sin(angle)) * spawn_distance
	enemy.global_position = player.global_position + offset
	enemy.died.connect(_on_enemy_died)


func _on_enemy_died() -> void:
	kills += 1
	kill_label.text = "Kills: %d" % kills


func _on_player_health_changed(current: int, maximum: int) -> void:
	health_bar.max_value = maximum
	health_bar.value = current


func _on_player_died() -> void:
	$SpawnTimer.stop()
	game_over_kills_label.text = "Kills: %d" % kills
	game_over.show()
	restart_button.grab_focus()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = true


func _on_restart_button_pressed() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()
