extends Node3D
# Nix, el espíritu guía con forma de zorro. Flota junto al hombro de Aurora,
# la sigue con suavidad y brilla con más fuerza cuando habla.

const DESPLAZAMIENTO := Vector3(-1.0, 2.0, -0.4)

var _tiempo := 0.0
var _jugador: Node3D

@onready var luz: OmniLight3D = $Luz


func _ready() -> void:
	Juego.dialogo.connect(_on_dialogo)


func _process(delta: float) -> void:
	if _jugador == null:
		_jugador = get_tree().get_first_node_in_group("jugador")
		if _jugador:
			global_position = _jugador.global_position + DESPLAZAMIENTO
		return
	_tiempo += delta
	var pivote: Node3D = _jugador.get_node("Pivote")
	var meta := _jugador.global_position + pivote.global_basis * DESPLAZAMIENTO
	meta.y += sin(_tiempo * 2.2) * 0.15
	global_position = global_position.lerp(meta, clampf(4.0 * delta, 0.0, 1.0))
	rotation.y = lerp_angle(rotation.y, pivote.global_rotation.y, clampf(5.0 * delta, 0.0, 1.0))


func _on_dialogo(quien: String, _texto: String) -> void:
	if quien != "Nix":
		return
	luz.light_energy = 3.5
	create_tween().tween_property(luz, "light_energy", 1.2, 1.5)
