class_name ControlesTactiles
extends Control
# Controles en pantalla para teléfonos y tabletas (Penumbra 2.0).
#  - Joystick a la izquierda: mueve a Aurora (acciones mover_*).
#  - Arrastrar en la mitad derecha: mueve la cámara.
#  - Botones: disparar, apuntar, saltar, recargar, cambiar arma, interactuar, vista y pausa.
# Cada dedo se sigue por su índice, así se puede correr, mirar y disparar a la vez.
# Mientras se juega se desactiva la emulación de mouse, para que tocar la pantalla
# no cuente también como clic (el clic izquierdo dispara).

const RADIO_JOYSTICK := 90.0
const SENSIBILIDAD := 0.006

# nombre, acción, posición desde la esquina inferior derecha, radio
const BOTONES := [
	["Disparar", "atacar", Vector2(-120, -250), 62.0],
	["Saltar", "saltar", Vector2(-255, -175), 50.0],
	["Apuntar", "apuntar", Vector2(-250, -320), 46.0],
	["Recargar", "recargar", Vector2(-105, -390), 40.0],
	["Arma", "cambiar_arma", Vector2(-215, -440), 38.0],
	["Usar", "interactuar", Vector2(-380, -190), 40.0],
	["Vista", "vista", Vector2(-75, -500), 32.0],
	["Munición", "comprar_municion", Vector2(-380, -300), 36.0],
]

var _dedo_joystick := -1
var _centro_joystick := Vector2.ZERO
var _vector := Vector2.ZERO
var _dedo_camara := -1
var _dedos_boton := {}  # índice del dedo -> acción
var _fuente: Font


static func disponible() -> bool:
	return DisplayServer.is_touchscreen_available() or OS.has_feature("mobile") or OS.get_name() == "Android" \
			or "tactil" in OS.get_cmdline_user_args()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fuente = ThemeDB.fallback_font
	Juego.estado_cambiado.connect(_on_estado)
	resized.connect(queue_redraw)
	_on_estado(Juego.estado)


func _on_estado(estado) -> void:
	var jugando: bool = estado == Juego.Estado.JUGANDO
	visible = jugando
	queue_redraw()
	Input.emulate_mouse_from_touch = not jugando
	if not jugando:
		_soltar_todo()


func _boton_en(punto: Vector2) -> String:
	for b in BOTONES:
		var centro: Vector2 = _pantalla() + b[2]
		if punto.distance_to(centro) <= b[3] * 1.15:
			return b[1]
	if punto.distance_to(Vector2(_pantalla().x * 0.5, 44)) < 45:
		return "pausa"
	return ""


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			var accion := _boton_en(event.position)
			if accion != "":
				_dedos_boton[event.index] = accion
				_presionar(accion, true)
			elif event.position.x < _pantalla().x * 0.4 and _dedo_joystick == -1:
				_dedo_joystick = event.index
				_centro_joystick = event.position
				_vector = Vector2.ZERO
			elif _dedo_camara == -1:
				_dedo_camara = event.index
		else:
			if _dedos_boton.has(event.index):
				_presionar(_dedos_boton[event.index], false)
				_dedos_boton.erase(event.index)
			elif event.index == _dedo_joystick:
				_dedo_joystick = -1
				_vector = Vector2.ZERO
				_aplicar_movimiento()
			elif event.index == _dedo_camara:
				_dedo_camara = -1
		queue_redraw()
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		if event.index == _dedo_joystick:
			_vector = ((event.position - _centro_joystick) / RADIO_JOYSTICK).limit_length(1.0)
			_aplicar_movimiento()
			queue_redraw()
		elif event.index == _dedo_camara:
			var aurora := get_tree().get_first_node_in_group("jugador")
			if aurora:
				var factor := SENSIBILIDAD * Ajustes.sensibilidad * (0.6 if aurora.apuntando else 1.0)
				aurora._girar_camara(-event.relative.x * factor, -event.relative.y * factor)
		get_viewport().set_input_as_handled()


func _presionar(accion: String, presionado: bool) -> void:
	if accion in ["pausa", "vista", "recargar", "cambiar_arma", "interactuar", "comprar_municion"]:
		# Estas acciones se leen como eventos (_unhandled_input), así que se envían como tales
		if presionado:
			var ev := InputEventAction.new()
			ev.action = accion
			ev.pressed = true
			Input.parse_input_event(ev)
		return
	if accion == "apuntar":
		# Apuntar funciona como interruptor: un toque apunta y otro deja de apuntar
		if presionado:
			if Input.is_action_pressed("apuntar"):
				Input.action_release("apuntar")
			else:
				Input.action_press("apuntar")
		return
	if presionado:
		Input.action_press(accion)
	else:
		Input.action_release(accion)


func _aplicar_movimiento() -> void:
	var pares := [["mover_izquierda", -_vector.x], ["mover_derecha", _vector.x],
			["mover_adelante", -_vector.y], ["mover_atras", _vector.y]]
	for par in pares:
		if par[1] > 0.15:
			Input.action_press(par[0], par[1])
		else:
			Input.action_release(par[0])


func _soltar_todo() -> void:
	for accion in ["mover_izquierda", "mover_derecha", "mover_adelante", "mover_atras",
			"atacar", "saltar", "apuntar"]:
		Input.action_release(accion)
	_dedos_boton.clear()
	_dedo_joystick = -1
	_dedo_camara = -1
	_vector = Vector2.ZERO


func _draw() -> void:
	var base := Color(1, 1, 1, 0.12)
	var borde := Color(1, 1, 1, 0.45)
	# Joystick
	var centro := _centro_joystick if _dedo_joystick != -1 else Vector2(170, _pantalla().y - 170)
	draw_circle(centro, RADIO_JOYSTICK, base)
	draw_arc(centro, RADIO_JOYSTICK, 0, TAU, 48, borde, 2.0)
	draw_circle(centro + _vector * RADIO_JOYSTICK, 36, Color(1, 1, 1, 0.35))
	# Botones
	var presionados := _dedos_boton.values()
	for b in BOTONES:
		var c: Vector2 = _pantalla() + b[2]
		var activo: bool = b[1] in presionados or (b[1] == "apuntar" and Input.is_action_pressed("apuntar"))
		draw_circle(c, b[3], Color(1.0, 0.8, 0.4, 0.4) if activo else base)
		draw_arc(c, b[3], 0, TAU, 40, borde, 2.0)
		var tam := 16 if b[3] > 40 else 13
		var ancho := _fuente.get_string_size(b[0], HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
		draw_string(_fuente, c + Vector2(-ancho * 0.5, tam * 0.35), b[0], HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(1, 1, 1, 0.85))
	# Pausa
	var p := Vector2(_pantalla().x * 0.5, 44)
	draw_circle(p, 30, base)
	draw_rect(Rect2(p + Vector2(-9, -11), Vector2(6, 22)), Color(1, 1, 1, 0.8))
	draw_rect(Rect2(p + Vector2(3, -11), Vector2(6, 22)), Color(1, 1, 1, 0.8))


## Tamaño visible de la pantalla (la capa del HUD no le da tamaño a este nodo).
func _pantalla() -> Vector2:
	return get_viewport_rect().size
