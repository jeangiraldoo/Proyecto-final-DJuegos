class_name Heartbeat
extends Control

const SAMPLES := 160
const SAMPLE_INTERVAL := 1.0 / 60.0
const SCREEN_COLOR := Color(0.02, 0.05, 0.03, 1)
const GRID_COLOR := Color(0.1, 0.4, 0.18, 0.35)
const HEALTHY_COLOR := Color(0.35, 1.0, 0.45, 1)
const WARNING_COLOR := Color(1.0, 0.6, 0.15, 1)
const CRITICAL_COLOR := Color(1.0, 0.2, 0.15, 1)
const FRAME_COLOR := Color(0.25, 0.25, 0.25, 1)

var player: Player
var phase := 0.0
var bpm := 0
var trace_color := HEALTHY_COLOR
var history := PackedFloat32Array()
var sample_timer := 0.0


func _ready() -> void:
	history.resize(SAMPLES)
	history.fill(0.0)


func _process(delta: float) -> void:
	var fraction := 1.0
	var alive := true
	if player:
		fraction = float(player.health) / player.max_health
		alive = player.health > 0

	var period := lerpf(0.5, 1.2, fraction)
	bpm = roundi(60.0 / period) if alive else 0
	trace_color = _color_for(fraction)
	phase = fmod(phase + delta / period, 1.0)

	sample_timer += delta
	while sample_timer >= SAMPLE_INTERVAL:
		sample_timer -= SAMPLE_INTERVAL
		history.remove_at(0)
		history.append(wave(phase) if alive else 0.0)
	queue_redraw()


func _color_for(fraction: float) -> Color:
	if fraction < 0.3:
		return CRITICAL_COLOR
	if fraction < 0.6:
		return WARNING_COLOR
	return HEALTHY_COLOR


func wave(t: float) -> float:
	var p := 0.1 * exp(-pow((t - 0.12) / 0.03, 2.0))
	var qrs := -0.2 * exp(-pow((t - 0.2) / 0.012, 2.0)) \
		+ 1.0 * exp(-pow((t - 0.23) / 0.012, 2.0)) \
		- 0.3 * exp(-pow((t - 0.27) / 0.012, 2.0))
	var tw := 0.2 * exp(-pow((t - 0.45) / 0.06, 2.0))
	return p + qrs + tw


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), SCREEN_COLOR)

	for i in range(1, 8):
		var x := size.x * i / 8.0
		draw_line(Vector2(x, 0), Vector2(x, size.y), GRID_COLOR, 1.0)
	for i in range(1, 8):
		var y := size.y * i / 8.0
		draw_line(Vector2(0, y), Vector2(size.x, y), GRID_COLOR, 1.0)

	var mid := size.y * 0.55
	var points := PackedVector2Array()
	for i in SAMPLES:
		var x := size.x * float(i) / (SAMPLES - 1)
		var y := mid - history[i] * size.y * 0.35
		points.append(Vector2(x, y))
	draw_polyline(points, trace_color, 2.0)

	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(size.x - 84, 28), str(bpm), HORIZONTAL_ALIGNMENT_RIGHT, 72, 26, trace_color)

	draw_rect(Rect2(Vector2.ZERO, size), FRAME_COLOR, false, 6.0)
