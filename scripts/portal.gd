extends Node3D
# Portal de salida del nivel. Permanece sellado hasta reunir todos los Ecos;
# al cruzarlo abierto se completa el nivel una sola vez.

const COLOR_CERRADO := Color(0.3, 0.08, 0.45)
const COLOR_ABIERTO := Color(1.0, 0.8, 0.45)

var abierto := false
var _completado := false

@onready var superficie: MeshInstance3D = $Superficie
@onready var luz: OmniLight3D = $Luz
@onready var entrada: Area3D = $Entrada
@onready var remolino: CPUParticles3D = $Remolino


func _ready() -> void:
	Juego.todos_los_ecos.connect(_abrir)
	entrada.body_entered.connect(_on_body_entered)
	remolino.emitting = false


func _abrir() -> void:
	abierto = true
	Sonido.reproducir("portal", false)
	remolino.emitting = true
	var material := superficie.material_override as StandardMaterial3D
	var tween := create_tween().set_parallel()
	tween.tween_property(material, "emission", COLOR_ABIERTO, 1.5)
	tween.tween_property(material, "albedo_color", Color(COLOR_ABIERTO, 0.75), 1.5)
	tween.tween_property(luz, "light_color", COLOR_ABIERTO, 1.5)
	tween.tween_property(luz, "light_energy", 5.0, 1.5)


func _on_body_entered(body: Node3D) -> void:
	if not body.is_in_group("jugador"):
		return
	if not abierto:
		var faltan := Juego.ecos_totales - Juego.ecos
		Juego.aviso.emit("El portal está sellado: faltan %d Ecos" % faltan)
		return
	if _completado:
		return
	_completado = true  # el final del nivel solo se dispara una vez (BUG-001)
	Sonido.reproducir("portal", false)
	Juego.nivel_completado()
