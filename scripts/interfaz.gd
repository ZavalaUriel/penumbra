extends CanvasLayer
# Interfaz del nivel: HUD (salud, vidas, puntaje, cristales y Ecos), avisos,
# diálogos del guion (con efecto de máquina de escribir), mensaje de interacción,
# barra de vida de la Sombra mayor, menú de pausa, controles, opciones,
# pantalla de fin del juego y pantalla de victoria.
# Penumbra 2.0: panel de armas y munición, barra de recarga, mira al apuntar y
# marca de impacto.

const CORAZON_LLENO := preload("res://ui/corazon_lleno.png")
const CORAZON_VACIO := preload("res://ui/corazon_vacio.png")

var _dialogos: Array = []
const COLORES_NOMBRE := {"Nix": Color(0.55, 0.9, 1.0), "Recuerdo": Color(0.85, 0.75, 1.0),
		"Matriarca": Color(1.0, 0.4, 0.45), "Aldeana": Color(0.7, 1.0, 0.7)}
var _tiempo_dialogo := 0.0
var _tween_aviso: Tween
var _tween_latido: Tween
var _puntaje_mostrado := 0.0
var _tween_puntaje: Tween
var opciones: PanelOpciones
var barra_jefe: VBoxContainer
var _nombre_jefe: Label
var _vida_jefe: ProgressBar
var mira: Mira
var _nombre_arma: Label
var _balas: Label
var _lista_armas: Label
var _barra_recarga: ProgressBar

@onready var hud: Control = $HUD
@onready var corazones: HBoxContainer = %Corazones
@onready var vidas: Label = %Vidas
@onready var puntaje: Label = %Puntaje
@onready var cristales: Label = %Cristales
@onready var ecos: Label = %Ecos
@onready var aviso: Label = %Aviso
@onready var titulo: Label = %Titulo
@onready var interaccion: PanelContainer = %Interaccion
@onready var texto_interaccion: Label = %TextoInteraccion
@onready var dialogo: PanelContainer = %Dialogo
@onready var nombre_dialogo: Label = %NombreDialogo
@onready var texto_dialogo: Label = %TextoDialogo
@onready var dano: ColorRect = %Dano
@onready var menu_pausa: Control = $MenuPausa
@onready var controles: Control = $Controles
@onready var game_over: Control = $GameOver
@onready var victoria: Control = $Victoria


func _ready() -> void:
	Juego.puntaje_cambiado.connect(_actualizar_puntaje)
	Juego.cristales_cambiados.connect(_actualizar_cristales)
	Juego.vidas_cambiadas.connect(_actualizar_vidas)
	Juego.ecos_cambiados.connect(_actualizar_ecos)
	Juego.salud_cambiada.connect(_actualizar_salud)
	Juego.aviso.connect(_mostrar_aviso)
	Juego.dialogo.connect(_encolar_dialogo)
	Juego.interaccion.connect(_mostrar_interaccion)
	Juego.jugador_herido.connect(_destello_dano)
	Juego.nivel_iniciado.connect(_mostrar_titulo)
	Juego.estado_cambiado.connect(_on_estado_cambiado)
	Juego.jefe_actualizado.connect(_actualizar_jefe)
	Juego.jefe_oculto.connect(_ocultar_jefe)

	%BotonContinuar.pressed.connect(Juego.cambiar_estado.bind(Juego.Estado.JUGANDO))
	%BotonControles.pressed.connect(_abrir_controles)
	%BotonOpciones.pressed.connect(_abrir_opciones)
	%BotonSalirPausa.pressed.connect(Juego.ir_al_menu)
	%BotonVolverControles.pressed.connect(_cerrar_controles)
	%BotonReintentar.pressed.connect(Juego.reintentar_nivel)
	%BotonMenuGameOver.pressed.connect(Juego.ir_al_menu)
	%BotonJugarDeNuevo.pressed.connect(Juego.nueva_partida)
	%BotonMenuVictoria.pressed.connect(Juego.ir_al_menu)
	for boton in find_children("*", "Button", true, false):
		boton.pressed.connect(Sonido.reproducir.bind("boton", false))

	opciones = PanelOpciones.new()
	add_child(opciones)
	opciones.cerrada.connect(_cerrar_opciones)
	_crear_barra_jefe()
	_crear_panel_armas()
	TablaControles.llenar($Controles/Centro/Panel/Contenido/Tabla)
	if ControlesTactiles.disponible():
		var tactiles := ControlesTactiles.new()
		add_child(tactiles)
		move_child(tactiles, 1)  # debajo de los menús de pausa
	Juego.arma_cambiada.connect(_actualizar_arma)
	Juego.municion_cambiada.connect(_actualizar_balas)
	Juego.apuntando_cambiado.connect(func(apunta): mira.visible = apunta; mira.queue_redraw())
	Juego.impacto_confirmado.connect(func(_c): mira.marcar_impacto())
	Juego.recargando.connect(_mostrar_recarga)

	for panel in [menu_pausa, controles, game_over, victoria]:
		panel.hide()
	interaccion.hide()
	dialogo.hide()
	aviso.modulate.a = 0.0
	titulo.modulate.a = 0.0
	dano.color.a = 0.0
	_puntaje_mostrado = Juego.puntaje


func _process(delta: float) -> void:
	# Muestra los diálogos en cola, uno tras otro
	if _tiempo_dialogo > 0.0:
		_tiempo_dialogo -= delta
		if _tiempo_dialogo <= 0.0:
			dialogo.hide()
	elif not _dialogos.is_empty():
		var siguiente: Array = _dialogos.pop_front()
		nombre_dialogo.text = siguiente[0]
		texto_dialogo.text = siguiente[1]
		var color: Color = COLORES_NOMBRE.get(siguiente[0], Color(1.0, 0.82, 0.5))
		nombre_dialogo.add_theme_color_override("font_color", color)
		dialogo.show()
		texto_dialogo.visible_ratio = 0.0
		var escritura: float = siguiente[1].length() * 0.025
		create_tween().tween_property(texto_dialogo, "visible_ratio", 1.0, escritura)
		_tiempo_dialogo = 1.6 + escritura + siguiente[1].length() * 0.035


## El puntaje sube contando hasta el valor nuevo en lugar de saltar de golpe.
func _actualizar_puntaje(valor: int) -> void:
	if _tween_puntaje:
		_tween_puntaje.kill()
	if valor <= _puntaje_mostrado:
		_mostrar_puntaje(valor)
		return
	_tween_puntaje = create_tween()
	_tween_puntaje.tween_method(_mostrar_puntaje, _puntaje_mostrado, float(valor), 0.5)
	_resaltar(puntaje)


func _mostrar_puntaje(valor: float) -> void:
	_puntaje_mostrado = valor
	puntaje.text = "Puntaje  %06d" % int(valor)


func _actualizar_cristales(valor: int) -> void:
	if cristales.text != "x %d" % valor:
		_resaltar(cristales)
	cristales.text = "x %d" % valor


func _actualizar_vidas(valor: int) -> void:
	if vidas.text != "x %d" % valor:
		_resaltar(vidas)
	vidas.text = "x %d" % valor


func _actualizar_ecos(recolectados: int, total: int) -> void:
	if recolectados > 0:
		_resaltar(ecos)
	ecos.text = "%d / %d" % [recolectados, total]


## Pequeño salto de tamaño y brillo de un dato del HUD cuando cambia.
func _resaltar(control: Control) -> void:
	control.pivot_offset = control.size / 2.0
	var tween := create_tween().set_parallel()
	tween.tween_property(control, "scale", Vector2.ONE, 0.3).from(Vector2.ONE * 1.3) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(control, "modulate", Color.WHITE, 0.3).from(Color(1.6, 1.5, 1.0))


func _encolar_dialogo(quien: String, texto: String) -> void:
	_dialogos.append([quien, Juego.texto_controles(texto)])


func _actualizar_salud(salud: int) -> void:
	for i in corazones.get_child_count():
		var corazon: TextureRect = corazones.get_child(i)
		corazon.texture = CORAZON_LLENO if i < salud else CORAZON_VACIO
		corazon.pivot_offset = corazon.size / 2.0
		corazon.scale = Vector2.ONE
	# Con un solo corazón, este late para advertir que la salud está baja
	if _tween_latido:
		_tween_latido.kill()
	if salud == 1:
		var ultimo: TextureRect = corazones.get_child(0)
		_tween_latido = create_tween().set_loops()
		_tween_latido.tween_property(ultimo, "scale", Vector2.ONE * 1.25, 0.18)
		_tween_latido.tween_property(ultimo, "scale", Vector2.ONE, 0.32)
		_tween_latido.tween_interval(0.25)


func _mostrar_aviso(texto: String) -> void:
	texto = Juego.texto_controles(texto)
	aviso.text = texto
	aviso.modulate.a = 1.0
	if _tween_aviso:
		_tween_aviso.kill()
	_tween_aviso = create_tween()
	_tween_aviso.tween_interval(2.0)
	_tween_aviso.tween_property(aviso, "modulate:a", 0.0, 0.6)


func _mostrar_interaccion(texto: String) -> void:
	texto = Juego.texto_controles(texto)
	texto_interaccion.text = texto
	interaccion.visible = texto != ""


func _destello_dano() -> void:
	dano.color.a = 0.35
	create_tween().tween_property(dano, "color:a", 0.0, 0.45)
	# El panel de salud tiembla con el golpe
	var panel: Control = corazones.get_parent().get_parent()
	var x := panel.position.x
	var tween := create_tween()
	for desplazamiento in [8.0, -6.0, 4.0, -2.0, 0.0]:
		tween.tween_property(panel, "position:x", x + desplazamiento, 0.04)


func _mostrar_titulo(nombre: String) -> void:
	titulo.text = nombre
	titulo.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(titulo, "modulate:a", 1.0, 0.6)
	tween.tween_interval(2.4)
	tween.tween_property(titulo, "modulate:a", 0.0, 1.0)


func _on_estado_cambiado(nuevo: Juego.Estado) -> void:
	hud.visible = nuevo == Juego.Estado.JUGANDO
	menu_pausa.visible = nuevo == Juego.Estado.PAUSA
	controles.hide()
	opciones.hide()
	if nuevo != Juego.Estado.JUGANDO:
		barra_jefe.hide()
	game_over.visible = nuevo == Juego.Estado.GAME_OVER
	victoria.visible = nuevo == Juego.Estado.VICTORIA
	if nuevo == Juego.Estado.PAUSA:
		%BotonContinuar.grab_focus()
	elif nuevo == Juego.Estado.GAME_OVER:
		%PuntajeFinal.text = "Puntaje: %d\nRécord: %d" % [Juego.puntaje, Juego.record]
		%BotonReintentar.grab_focus()
	elif nuevo == Juego.Estado.VICTORIA:
		var minutos := int(Juego.tiempo) / 60
		var segundos := int(Juego.tiempo) % 60
		var texto := "Puntaje final: %d" % Juego.puntaje
		if Juego.nuevo_record:
			texto += "   ¡Nuevo récord!"
		texto += "\nSombras derrotadas: %d\nCristales sin gastar: %d\nTiempo: %d:%02d" % [
				Juego.sombras_derrotadas, Juego.cristales, minutos, segundos]
		%Estadisticas.text = texto
		%BotonJugarDeNuevo.grab_focus()


func _abrir_controles() -> void:
	menu_pausa.hide()
	controles.show()
	%BotonVolverControles.grab_focus()


func _abrir_opciones() -> void:
	menu_pausa.hide()
	opciones.abrir()


func _cerrar_opciones() -> void:
	menu_pausa.show()
	%BotonOpciones.grab_focus()


func _cerrar_controles() -> void:
	controles.hide()
	menu_pausa.show()
	%BotonContinuar.grab_focus()


# ---------------- Barra de vida de la Sombra mayor ----------------

func _crear_barra_jefe() -> void:
	barra_jefe = VBoxContainer.new()
	barra_jefe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	barra_jefe.set_anchors_preset(Control.PRESET_CENTER_TOP)
	barra_jefe.position = Vector2(-240, 120)
	barra_jefe.custom_minimum_size = Vector2(480, 0)
	barra_jefe.add_theme_constant_override("separation", 4)
	hud.add_child(barra_jefe)
	_nombre_jefe = Label.new()
	_nombre_jefe.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_nombre_jefe.add_theme_color_override("font_color", Color(0.85, 0.7, 1.0))
	_nombre_jefe.add_theme_constant_override("outline_size", 8)
	_nombre_jefe.add_theme_color_override("font_outline_color", Color(0.05, 0.02, 0.1))
	barra_jefe.add_child(_nombre_jefe)
	_vida_jefe = ProgressBar.new()
	_vida_jefe.show_percentage = false
	_vida_jefe.custom_minimum_size = Vector2(480, 18)
	var fondo := StyleBoxFlat.new()
	fondo.bg_color = Color(0.08, 0.04, 0.14, 0.85)
	fondo.border_color = Color(0.98, 0.78, 0.42, 0.8)
	fondo.set_border_width_all(2)
	fondo.set_corner_radius_all(6)
	var relleno := StyleBoxFlat.new()
	relleno.bg_color = Color(0.62, 0.22, 0.95)
	relleno.set_corner_radius_all(5)
	_vida_jefe.add_theme_stylebox_override("background", fondo)
	_vida_jefe.add_theme_stylebox_override("fill", relleno)
	barra_jefe.add_child(_vida_jefe)
	barra_jefe.hide()


func _actualizar_jefe(nombre: String, salud: int, maxima: int) -> void:
	_nombre_jefe.text = nombre
	_vida_jefe.max_value = maxima
	if not barra_jefe.visible:
		_vida_jefe.value = salud
		barra_jefe.show()
		barra_jefe.modulate.a = 0.0
		create_tween().tween_property(barra_jefe, "modulate:a", 1.0, 0.3)
	else:
		create_tween().tween_property(_vida_jefe, "value", float(salud), 0.25)


func _ocultar_jefe() -> void:
	if not barra_jefe.visible:
		return
	var tween := create_tween()
	tween.tween_property(barra_jefe, "modulate:a", 0.0, 0.5)
	tween.tween_callback(barra_jefe.hide)


# ---------------- Armas y munición (Penumbra 2.0) ----------------

func _crear_panel_armas() -> void:
	$HUD/Mira.hide()  # la mira fija de la beta se cambia por la que solo aparece al apuntar
	mira = Mira.new()
	hud.add_child(mira)
	mira.hide()
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.offset_right = -16
	panel.offset_bottom = -16
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(panel)
	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", 2)
	panel.add_child(caja)
	_nombre_arma = Label.new()
	_nombre_arma.add_theme_color_override("font_color", Color(1.0, 0.82, 0.5))
	_nombre_arma.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	caja.add_child(_nombre_arma)
	_balas = Label.new()
	_balas.add_theme_font_size_override("font_size", 34)
	_balas.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	caja.add_child(_balas)
	_barra_recarga = ProgressBar.new()
	_barra_recarga.custom_minimum_size = Vector2(170, 6)
	_barra_recarga.show_percentage = false
	_barra_recarga.hide()
	caja.add_child(_barra_recarga)
	_lista_armas = Label.new()
	_lista_armas.add_theme_font_size_override("font_size", 14)
	_lista_armas.add_theme_color_override("font_color", Color(0.8, 0.8, 0.9))
	_lista_armas.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	caja.add_child(_lista_armas)
	_actualizar_arma(Juego.arma_actual)
	_actualizar_balas(Juego.cargador(), Juego.reserva())


func _actualizar_arma(arma: String) -> void:
	_nombre_arma.text = Armas.dato(arma, "nombre")
	var partes: Array[String] = []
	for i in Armas.ORDEN.size():
		var nombre: String = Armas.ORDEN[i]
		if Juego.armas.has(nombre):
			var marca := "▶ " if nombre == arma else ""
			partes.append("%s%d %s" % [marca, i + 1, Armas.dato(nombre, "nombre")])
	_lista_armas.text = "\n".join(partes)
	_barra_recarga.hide()
	_resaltar(_nombre_arma)


func _actualizar_balas(cargador: int, reserva: int) -> void:
	_balas.text = "%d / %d" % [cargador, reserva]
	var lleno: int = Armas.dato(Juego.arma_actual, "cargador")
	var color := Color(1, 1, 1)
	if cargador == 0:
		color = Color(1.0, 0.35, 0.35)
	elif cargador <= lleno / 4:
		color = Color(1.0, 0.75, 0.35)
	_balas.add_theme_color_override("font_color", color)
	_actualizar_arma_lista()


func _actualizar_arma_lista() -> void:
	var partes: Array[String] = []
	for i in Armas.ORDEN.size():
		var nombre: String = Armas.ORDEN[i]
		if Juego.armas.has(nombre):
			var marca := "▶ " if nombre == Juego.arma_actual else ""
			partes.append("%s%d %s" % [marca, i + 1, Armas.dato(nombre, "nombre")])
	_lista_armas.text = "\n".join(partes)


func _mostrar_recarga(segundos: float) -> void:
	_barra_recarga.show()
	_barra_recarga.value = 0.0
	var tween := create_tween()
	tween.tween_property(_barra_recarga, "value", 100.0, segundos)
	tween.tween_callback(_barra_recarga.hide)
