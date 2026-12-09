extends Node3D

@onready var contenedor_luces: Node3D = $Luces
var tiempo: float = 0.0

func _process(delta: float) -> void:
	tiempo += delta * 2.5
	var energia: float = (sin(tiempo) + 1.0) * 2.25
	for luz in contenedor_luces.get_children():
		if luz is OmniLight3D:
			luz.light_energy = energia
