extends Area3D
# Proyectil de sombra que lanza la Matriarca. Avanza en línea recta, daña a Aurora
# al tocarla y desaparece al chocar con el escenario o después de unos segundos.

@export var velocidad := 9.0
var direccion := Vector3.FORWARD
var _vida := 4.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1 | 2
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	global_position += direccion * velocidad * delta
	_vida -= delta
	if _vida <= 0.0:
		queue_free()


func _on_body_entered(cuerpo: Node3D) -> void:
	if cuerpo.is_in_group("jugador"):
		cuerpo.recibir_dano(1, global_position)
	elif cuerpo.is_in_group("enemigos"):
		return
	Efectos.estallido(get_parent(), global_position, Color(1.0, 0.2, 0.4), 10, 0.05)
	queue_free()
