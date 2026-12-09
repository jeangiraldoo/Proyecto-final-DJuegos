extends Node3D

@export var enemy_scene: PackedScene
@export var spawn_distance := 20.0
@export var base_enemy_count := 5
@export var enemies_per_wave := 3
@export var break_time := 5.0

var kills := 0
var wave := 0
var enemies_to_spawn := 0
var enemies_alive := 0

@onready var player: Player = $Player
@onready var kill_label: Label = $UI/KillLabel
@onready var wave_label: Label = $UI/WaveLabel
@onready var health_bar: ProgressBar = $UI/HealthBar
@onready var game_over: Control = $GameOverLayer/GameOver
@onready var game_over_kills_label: Label = $GameOverLayer/GameOver/CenterContainer/VBoxContainer/KillsLabel
@onready var restart_button: Button = $GameOverLayer/GameOver/CenterContainer/VBoxContainer/RestartButton


func _ready() -> void:
	player.health_changed.connect(_on_player_health_changed)
	player.died.connect(_on_player_died)
	health_bar.max_value = player.max_health
	health_bar.value = player.health
	start_next_wave()


func start_next_wave() -> void:
	wave += 1
	enemies_to_spawn = base_enemy_count + enemies_per_wave * (wave - 1)
	wave_label.text = "Wave %d" % wave
	$SpawnTimer.start()


func _on_spawn_timer_timeout() -> void:
	if enemies_to_spawn <= 0:
		$SpawnTimer.stop()
		return

	enemies_to_spawn -= 1
	enemies_alive += 1
	var enemy := enemy_scene.instantiate() as Enemy
	add_child(enemy)
	var angle := randf() * TAU
	var offset := Vector3(cos(angle), 0.0, sin(angle)) * spawn_distance
	enemy.global_position = player.global_position + offset
	enemy.died.connect(_on_enemy_died)


func _on_enemy_died() -> void:
	kills += 1
	kill_label.text = "Kills: %d" % kills
	enemies_alive -= 1
	if enemies_alive == 0 and enemies_to_spawn == 0:
		$WaveTimer.start(break_time)


func _on_wave_timer_timeout() -> void:
	start_next_wave()


func _on_player_health_changed(current: int, maximum: int) -> void:
	health_bar.max_value = maximum
	health_bar.value = current


func _on_player_died() -> void:
	$SpawnTimer.stop()
	$WaveTimer.stop()
	game_over_kills_label.text = "Kills: %d" % kills
	game_over.show()
	restart_button.grab_focus()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = true


func _on_restart_button_pressed() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()
