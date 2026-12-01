extends Area3D
# Pebetero de luz que funciona como punto de control: al encenderlo,
# Aurora reaparece aquí cuando pierde una vida.

var encendido := false

@onready var llama: MeshInstance3D = $Llama
@onready var luz: OmniLight3D = $Luz
@onready var chispas: CPUParticles3D = $Chispas


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	llama.scale = Vector3.ZERO
	luz.light_energy = 0.0
	chispas.emitting = false


func _on_body_entered(body: Node3D) -> void:
	if encendido or not body.is_in_group("jugador"):
		return
	encendido = true
	body.activar_punto_control(global_position + global_basis.z * 1.5 + Vector3(0, 0.3, 0))
	Sonido.reproducir("vida", false)
	Juego.aviso.emit("Punto de control activado")
	chispas.emitting = true
	var tween := create_tween().set_parallel()
	tween.tween_property(llama, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_BACK)
	tween.tween_property(luz, "light_energy", 3.0, 0.5)
