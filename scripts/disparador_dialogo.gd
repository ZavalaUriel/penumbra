extends Area3D
# Zona invisible que dispara un diálogo del guion la primera vez que Aurora entra.
# Cada línea se escribe como "Personaje: texto".

@export var lineas: PackedStringArray = []

var _usado := false


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if _usado or not body.is_in_group("jugador"):
		return
	_usado = true
	for linea in lineas:
		var partes := linea.split(":", true, 1)
		Juego.dialogo.emit(partes[0].strip_edges(), partes[1].strip_edges())
