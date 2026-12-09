extends Node3D

@onready var puerta: MeshInstance3D = $"cabin-overhang-door-rotate/door"
@onready var mensaje: Label = $CanvasLayer/Label
@onready var sonido_puerta: AudioStreamPlayer3D = find_child("AudioStreamPlayer3D*", true, false)

var jugador_cerca: bool = false
var esta_abierta: bool = true

func _ready() -> void:
	mensaje.visible = false
	actualizar_texto()

func _unhandled_input(event: InputEvent) -> void:
	if jugador_cerca and event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_E:
			alternar_puerta()

func alternar_puerta() -> void:
	esta_abierta = not esta_abierta
	actualizar_texto()
	if sonido_puerta:
		sonido_puerta.pitch_scale = 1.0 if esta_abierta else 0.88
		sonido_puerta.play()
	var angulo_objetivo: float = 0.0 if esta_abierta else 90.0
	var tween := create_tween()
	tween.tween_property(puerta, "rotation_degrees:y", angulo_objetivo, 0.3)

func actualizar_texto() -> void:
	if esta_abierta:
		mensaje.text = "Presiona [E] para abrir"
	else:
		mensaje.text = "Presiona [E] para cerrar"

func _on_area_3d_body_entered(body: Node3D) -> void:
	if body.name == "Player":
		jugador_cerca = true
		actualizar_texto()
		mensaje.visible = true

func _on_area_3d_body_exited(body: Node3D) -> void:
	if body.name == "Player":
		jugador_cerca = false
		mensaje.visible = false
