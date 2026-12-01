extends Area3D
# Caja de la suerte (Penumbra 2.0). Al abrirla con E, las armas giran sobre ella
# como una ruleta y entrega una al azar con poca munición: medio cargador y media
# caja de reserva. Prefiere armas que Aurora todavía no tiene.
# Hay cajas fijas en los niveles y, si Aurora se queda sin balas, aparece una cerca.

const MODELO_COFRE := preload("res://modelos/mazmorra/chest_gold.glb")
const DURACION_RULETA := 1.3

var _dentro := false
var _abierta := false
var _luz: OmniLight3D
var _ruleta: Node3D
var _cofre: Node3D


func _ready() -> void:
	add_to_group("cajas_suerte")
	collision_layer = 0
	collision_mask = 2
	var forma := CollisionShape3D.new()
	var esfera := SphereShape3D.new()
	esfera.radius = 1.6
	forma.shape = esfera
	forma.position.y = 0.6
	add_child(forma)
	_cofre = MODELO_COFRE.instantiate()
	_cofre.scale = Vector3.ONE * 0.55
	add_child(_cofre)
	_luz = OmniLight3D.new()
	_luz.light_color = Color(1.0, 0.8, 0.35)
	_luz.light_energy = 1.5
	_luz.omni_range = 4.0
	_luz.position.y = 1.2
	add_child(_luz)
	var letrero := Label3D.new()
	letrero.text = "Caja de la suerte"
	letrero.font_size = 40
	letrero.outline_size = 10
	letrero.pixel_size = 0.006
	letrero.modulate = Color(1.0, 0.85, 0.4)
	letrero.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	letrero.position.y = 1.5
	add_child(letrero)
	_ruleta = Node3D.new()
	_ruleta.position.y = 1.3
	add_child(_ruleta)
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	# Aparece con un pequeño salto
	scale = Vector3.ONE * 0.2
	create_tween().tween_property(self, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	_luz.light_energy = 1.5 + sin(Time.get_ticks_msec() * 0.006) * 0.5
	_ruleta.rotate_y(4.0 * delta)


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("jugador") and not _abierta:
		_dentro = true
		Juego.interaccion.emit("[E]  Abrir la caja de la suerte")


func _on_body_exited(body: Node3D) -> void:
	if body.is_in_group("jugador"):
		_dentro = false
		Juego.interaccion.emit("")


func _unhandled_input(event: InputEvent) -> void:
	if _dentro and not _abierta and event.is_action_pressed("interactuar"):
		abrir()


## Elige el arma: primero las que no se tienen; si ya se tienen todas, cualquiera.
func elegir_arma() -> String:
	var nuevas := Armas.ORDEN.filter(func(a): return not Juego.armas.has(a))
	var opciones: Array = nuevas if not nuevas.is_empty() else Armas.ORDEN.duplicate()
	return opciones.pick_random()


func abrir() -> void:
	_abierta = true
	Juego.interaccion.emit("")
	Sonido.reproducir("caja", false)
	var arma := elegir_arma()
	# Ruleta: los modelos de las armas cambian rápido sobre la caja
	var tiempo := 0.0
	var paso := 0.07
	while tiempo < DURACION_RULETA:
		_mostrar(Armas.ORDEN.pick_random())
		await get_tree().create_timer(paso).timeout
		tiempo += paso
		paso *= 1.12
	_mostrar(arma)
	var tipo: String = Armas.dato(arma, "municion")
	var cargador := ceili(int(Armas.dato(arma, "cargador")) * 0.5)
	var reserva := int(Armas.MUNICIONES[tipo]["caja"]) / 2
	Juego.dar_arma(arma, cargador, reserva)
	Juego.aviso.emit("Caja de la suerte: %s (%d balas)" % [Armas.dato(arma, "nombre"), cargador + reserva])
	Sonido.reproducir("vida", false)
	Efectos.estallido(get_parent(), global_position + Vector3(0, 1.2, 0), Color(1.0, 0.85, 0.4), 30)
	_luz.light_energy = 6.0
	await get_tree().create_timer(1.2).timeout
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector3.ZERO, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_callback(queue_free)


func _mostrar(arma: String) -> void:
	for hijo in _ruleta.get_children():
		hijo.queue_free()
	var modelo: Node3D = load(Armas.dato(arma, "modelo")).instantiate()
	modelo.scale = Vector3.ONE * float(Armas.dato(arma, "escala")) * 1.6
	_ruleta.add_child(modelo)
