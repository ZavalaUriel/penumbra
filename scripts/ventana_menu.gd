class_name VentanaMenu
extends Control
# Base de las ventanas que se abren sobre un menú (Opciones y Créditos):
# fondo oscuro, panel centrado con título y botón Volver.
# Esc también cierra la ventana sin reanudar ni pausar la partida.

signal cerrada

const COLOR_TITULO := Color(0.98, 0.8, 0.45)

var contenido: VBoxContainer
var boton_volver: Button


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	hide()


## Construye el marco común y regresa el contenedor donde va cada ventana.
func crear_marco(titulo: String) -> VBoxContainer:
	var fondo := ColorRect.new()
	fondo.color = Color(0, 0, 0, 0.7)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centro)
	var panel := PanelContainer.new()
	centro.add_child(panel)
	contenido = VBoxContainer.new()
	contenido.add_theme_constant_override("separation", 14)
	panel.add_child(contenido)
	var etiqueta := Label.new()
	etiqueta.text = titulo
	etiqueta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	etiqueta.add_theme_font_size_override("font_size", 42)
	etiqueta.add_theme_color_override("font_color", COLOR_TITULO)
	contenido.add_child(etiqueta)
	return contenido


## Agrega el botón Volver al final del contenido.
func agregar_volver() -> void:
	boton_volver = Button.new()
	boton_volver.text = "Volver"
	boton_volver.custom_minimum_size = Vector2(330, 54)
	boton_volver.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	boton_volver.pressed.connect(cerrar)
	boton_volver.pressed.connect(Sonido.reproducir.bind("boton", false))
	contenido.add_child(boton_volver)


func abrir() -> void:
	show()
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.15)
	primer_foco().grab_focus()


## Control que recibe el foco del teclado al abrir; cada ventana puede cambiarlo.
func primer_foco() -> Control:
	return boton_volver


func cerrar() -> void:
	hide()
	cerrada.emit()


func _input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("pausa") or event.is_action_pressed("ui_cancel")):
		get_viewport().set_input_as_handled()
		cerrar()
