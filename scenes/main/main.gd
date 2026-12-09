extends Node3D

@export var enemy_scene: PackedScene
@export var spawn_distance := 20.0
@export var base_enemy_count := 5
@export var enemies_per_wave := 3
@export var break_time := 5.0

const ROMAN_VALUES := [1000, 900, 500, 400, 100, 90, 50, 40, 10, 9, 5, 4, 1]
const ROMAN_SYMBOLS := ["M", "CM", "D", "CD", "C", "XC", "L", "XL", "X", "IX", "V", "IV", "I"]
const PISTOL_RESOURCE: Weapon = preload("res://scenes/weapons/pistol/resource.tres")

var kills := 0
var wave := 0
var enemies_to_spawn := 0
var enemies_alive := 0
var time_survived := 0.0

@onready var player: Player = $Player
@onready var mission_label: Label = $UI/MissionLabel
@onready var wave_label: Label = $UI/WaveLabel
@onready var scoreboard: CanvasLayer = $ScoreboardLayer
@onready var score_wave: Label = $ScoreboardLayer/Panel/VBox/Grid/WaveValue
@onready var score_kills: Label = $ScoreboardLayer/Panel/VBox/Grid/KillsValue
@onready var score_shots: Label = $ScoreboardLayer/Panel/VBox/Grid/ShotsValue
@onready var score_herbs: Label = $ScoreboardLayer/Panel/VBox/Grid/HerbsValue
@onready var score_time: Label = $ScoreboardLayer/Panel/VBox/Grid/TimeValue
@onready var health_bar: ProgressBar = $UI/HealthBar
@onready var game_over: Control = $GameOverLayer/GameOver
@onready var game_over_kills_label: Label = $GameOverLayer/GameOver/CenterContainer/VBoxContainer/KillsLabel
@onready var restart_button: Button = $GameOverLayer/GameOver/CenterContainer/VBoxContainer/RestartButton


func _ready() -> void:
	player.health_changed.connect(_on_player_health_changed)
	player.died.connect(_on_player_died)
	health_bar.max_value = player.max_health
	health_bar.value = player.health
	player.add_weapon(PISTOL_RESOURCE)
	var mission_tween := create_tween()
	mission_tween.tween_property(mission_label, "modulate:a", 1.0, 1.0)
	start_next_wave()


func _process(delta: float) -> void:
	time_survived += delta
	scoreboard.visible = Input.is_action_pressed("scoreboard")
	if scoreboard.visible:
		update_scoreboard()


func update_scoreboard() -> void:
	var seconds := int(time_survived)
	score_wave.text = str(wave)
	score_kills.text = str(kills)
	score_shots.text = str(player.shots_fired)
	score_herbs.text = str(player.herbs_used)
	score_time.text = "%02d:%02d" % [floori(seconds / 60.0), seconds % 60]


func start_next_wave() -> void:
	wave += 1
	enemies_to_spawn = base_enemy_count + enemies_per_wave * (wave - 1)
	wave_label.text = to_roman(wave)
	if wave > 1:
		$WaveSound.play()
	$SpawnTimer.start()


func to_roman(number: int) -> String:
	var result := ""
	var remaining := number
	for i in ROMAN_VALUES.size():
		while remaining >= ROMAN_VALUES[i]:
			result += ROMAN_SYMBOLS[i]
			remaining -= ROMAN_VALUES[i]
	return result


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
	enemies_alive -= 1
	if enemies_alive == 0 and enemies_to_spawn == 0:
		$WaveTimer.start(break_time)


func _on_mission_timer_timeout() -> void:
	var tween := create_tween()
	tween.tween_property(mission_label, "modulate:a", 0.0, 1.5)
	tween.tween_callback(mission_label.hide)


func _on_wave_timer_timeout() -> void:
	start_next_wave()


func _on_player_health_changed(current: int, maximum: int) -> void:
	health_bar.max_value = maximum
	health_bar.value = current


func _on_player_died() -> void:
	$SpawnTimer.stop()
	$WaveTimer.stop()
	scoreboard.hide()
	game_over_kills_label.text = "Kills: %d" % kills
	game_over.show()
	restart_button.grab_focus()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = true


func _on_restart_button_pressed() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()
