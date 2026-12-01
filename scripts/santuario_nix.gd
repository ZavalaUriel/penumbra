extends Area3D
# Santuario de Nix: tienda donde Aurora cambia cristales de luz por una vida extra (E)
# o, desde Penumbra 2.0, por una caja de munición del arma que lleva (F).

var _dentro := false

@onready var cristal: Node3D = $Cristal
@onready var luz: OmniLight3D = $Luz


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _process(delta: float) -> void:
	cristal.rotate_y(1.2 * delta)


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("jugador"):
		_dentro = true
		Juego.interaccion.emit("[E]  Vida extra: %d cristales     [F]  Munición: %d cristales" % [Juego.PRECIO_VIDA, Juego.PRECIO_MUNICION])


func _on_body_exited(body: Node3D) -> void:
	if body.is_in_group("jugador"):
		_dentro = false
		Juego.interaccion.emit("")


func _unhandled_input(event: InputEvent) -> void:
	if not _dentro:
		return
	var compro := false
	if event.is_action_pressed("interactuar"):
		compro = Juego.comprar_vida()
	elif event.is_action_pressed("comprar_municion"):
		compro = Juego.comprar_municion()
	else:
		return
	if compro:
		Sonido.reproducir("compra", false)
		var color := Color(0.5, 0.9, 1.0)
		Efectos.estallido(get_parent(), cristal.global_position, color, 30)
		luz.light_energy = 6.0
		create_tween().tween_property(luz, "light_energy", 2.0, 0.6)
	else:
		Sonido.reproducir("error", false)
