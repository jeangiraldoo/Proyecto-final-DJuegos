extends Node3D

@onready var contenedor_luces: Node3D = $Luces

var luces: Array[Node] = []
var paso: int = 0

func _ready() -> void:
	luces = contenedor_luces.get_children()
	apagar_todas()

func apagar_todas() -> void:
	for luz in luces:
		luz.visible = false

func encender_todas() -> void:
	for luz in luces:
		luz.visible = true

func _on_timer_timeout() -> void:
	paso += 1
	var total: int = luces.size()
	
	# Pasos 1 al 5: enciende los focos uno a uno en cascada
	if paso <= total:
		for i in range(paso):
			luces[i].visible = true
	# Paso 6: apaga todos un instante
	elif paso == total + 1:
		apagar_todas()
	# Paso 7: destello con todos encendidos a la vez
	elif paso == total + 2:
		encender_todas()
	# Paso 8: apaga y reinicia el ciclo
	else:
		apagar_todas()
		paso = 0
