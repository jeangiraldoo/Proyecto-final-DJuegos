extends Node3D

@onready var luces_verdes: Node3D = $LucesVerdes
@onready var luces_rojas: Node3D = $LucesRojas

var turno_verde: bool = true

func _ready() -> void:
	actualizar_luces()

func actualizar_luces() -> void:
	luces_verdes.visible = turno_verde
	luces_rojas.visible = not turno_verde

func _on_timer_timeout() -> void:
	turno_verde = not turno_verde
	actualizar_luces()
