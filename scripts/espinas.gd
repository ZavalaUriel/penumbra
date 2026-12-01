extends Area3D
# Trampa de espinas de sombra: suben y bajan en un ciclo y dañan a Aurora
# solo mientras están arriba.

@export var tiempo_arriba := 1.4
@export var tiempo_abajo := 1.6
@export var desfase := 0.0

var arriba := false

@onready var puas: Node3D = $Puas


func _ready() -> void:
	puas.position.y = -0.7
	if desfase > 0.0:
		await get_tree().create_timer(desfase, false).timeout
	var tween := create_tween().set_loops()
	tween.tween_callback(func(): arriba = true)
	tween.tween_property(puas, "position:y", 0.0, 0.12)
	tween.tween_interval(tiempo_arriba)
	tween.tween_callback(func(): arriba = false)
	tween.tween_property(puas, "position:y", -0.7, 0.3)
	tween.tween_interval(tiempo_abajo)


func _physics_process(_delta: float) -> void:
	if not arriba:
		return
	for cuerpo in get_overlapping_bodies():
		if cuerpo.is_in_group("jugador"):
			cuerpo.recibir_dano(1, global_position)
