extends Control
# Menú principal: iniciar la partida, ver los controles, ajustar las opciones,
# ver los créditos o salir. Muestra el récord guardado y la versión del juego.

const MUSICA := preload("res://audio/musica_menu.wav")

var opciones: PanelOpciones
var creditos: PanelCreditos

@onready var principal: Control = %Principal
@onready var controles: Control = %PanelControles


func _ready() -> void:
	Juego.cambiar_estado(Juego.Estado.MENU)
	Sonido.reproducir_musica(MUSICA)
	%Record.text = "Récord: %d" % Juego.record
	%Version.text = "Versión " + Juego.VERSION
	%BotonJugar.pressed.connect(Juego.nueva_partida)
	# Continuar: empieza en el último capítulo alcanzado (Penumbra 2.0)
	%BotonContinuar.pressed.connect(Juego.continuar_partida)
	%BotonContinuar.visible = Juego.capitulo_guardado > 0
	if Juego.capitulo_guardado > 0:
		%BotonContinuar.text = "Continuar (Capítulo %d)" % (Juego.capitulo_guardado + 1)
	%BotonControles.pressed.connect(_mostrar_controles.bind(true))
	%BotonVolver.pressed.connect(_mostrar_controles.bind(false))
	%BotonSalir.pressed.connect(get_tree().quit)
	for boton in find_children("*", "Button", true, false):
		boton.pressed.connect(Sonido.reproducir.bind("boton", false))

	# Ventanas que se abren sobre el menú y regresan a él al cerrarse
	opciones = PanelOpciones.new()
	creditos = PanelCreditos.new()
	for ventana: VentanaMenu in [opciones, creditos]:
		add_child(ventana)
		ventana.cerrada.connect(_volver_al_menu)
	%BotonOpciones.pressed.connect(_abrir_ventana.bind(opciones))
	%BotonCreditos.pressed.connect(_abrir_ventana.bind(creditos))

	TablaControles.llenar($PanelControles/Centro/Panel/Contenido/Tabla)
	controles.hide()
	(%BotonContinuar if %BotonContinuar.visible else %BotonJugar).grab_focus()
	_animar_entrada()


## El título aparece poco a poco y los botones entran uno tras otro desde la izquierda.
func _animar_entrada() -> void:
	%Titulo.modulate.a = 0.0
	create_tween().tween_property(%Titulo, "modulate:a", 1.0, 1.5)
	var retraso := 0.35
	for boton in principal.get_children():
		if not boton is Button:
			continue
		boton.modulate.a = 0.0
		var tween := create_tween().set_parallel()
		tween.tween_property(boton, "modulate:a", 1.0, 0.35).set_delay(retraso)
		tween.tween_property(boton, "position:x", boton.position.x, 0.35).from(boton.position.x - 40.0) \
				.set_delay(retraso).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		retraso += 0.08


func _mostrar_controles(mostrar: bool) -> void:
	principal.visible = not mostrar
	controles.visible = mostrar
	if mostrar:
		%BotonVolver.grab_focus()
	else:
		%BotonControles.grab_focus()


func _abrir_ventana(ventana: VentanaMenu) -> void:
	principal.hide()
	ventana.abrir()


func _volver_al_menu() -> void:
	principal.show()
	%BotonJugar.grab_focus()
