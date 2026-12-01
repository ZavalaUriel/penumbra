class_name PanelOpciones
extends VentanaMenu
# Ventana de Opciones: volumen de música y efectos, sensibilidad del mouse,
# pantalla completa y sacudida de cámara. Los cambios se aplican al momento
# y se guardan al cerrar la ventana.

var _deslizador_musica: HSlider


func _ready() -> void:
	crear_marco("Opciones")
	var tabla := GridContainer.new()
	tabla.columns = 3
	tabla.add_theme_constant_override("h_separation", 18)
	tabla.add_theme_constant_override("v_separation", 14)
	contenido.add_child(tabla)

	_deslizador_musica = _agregar_deslizador(tabla, "Música", 0.0, 1.0, Ajustes.volumen_musica,
			_porcentaje, func(v): Ajustes.volumen_musica = v)
	var efectos := _agregar_deslizador(tabla, "Efectos", 0.0, 1.0, Ajustes.volumen_efectos,
			_porcentaje, func(v): Ajustes.volumen_efectos = v)
	# Al soltar el deslizador de efectos se escucha un ejemplo con el volumen nuevo
	efectos.drag_ended.connect(func(_cambio): Sonido.reproducir("cristal", false))
	_agregar_deslizador(tabla, "Sensibilidad del mouse", 0.3, 2.0, Ajustes.sensibilidad,
			func(v): return "%.1fx" % v, func(v): Ajustes.sensibilidad = v)

	_agregar_casilla("Pantalla completa", Ajustes.pantalla_completa,
			func(activo): Ajustes.pantalla_completa = activo)
	_agregar_casilla("Sacudida de cámara", Ajustes.sacudir_camara,
			func(activo): Ajustes.sacudir_camara = activo)
	agregar_volver()


func primer_foco() -> Control:
	return _deslizador_musica


func cerrar() -> void:
	Ajustes.guardar()
	super.cerrar()


func _agregar_deslizador(tabla: GridContainer, texto: String, minimo: float, maximo: float,
		valor: float, formato: Callable, al_cambiar: Callable) -> HSlider:
	var etiqueta := Label.new()
	etiqueta.text = texto
	tabla.add_child(etiqueta)
	var deslizador := HSlider.new()
	deslizador.min_value = minimo
	deslizador.max_value = maximo
	deslizador.step = 0.05
	deslizador.value = valor
	deslizador.custom_minimum_size = Vector2(260, 30)
	deslizador.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_estilo_deslizador(deslizador)
	tabla.add_child(deslizador)
	var lectura := Label.new()
	lectura.text = formato.call(valor)
	lectura.custom_minimum_size = Vector2(60, 0)
	lectura.add_theme_color_override("font_color", Color(1, 0.9, 0.7))
	tabla.add_child(lectura)
	deslizador.value_changed.connect(func(v):
		al_cambiar.call(v)
		lectura.text = formato.call(v)
		Ajustes.aplicar())
	return deslizador


func _agregar_casilla(texto: String, valor: bool, al_cambiar: Callable) -> void:
	var casilla := CheckButton.new()
	casilla.text = texto
	casilla.button_pressed = valor
	casilla.toggled.connect(func(activo):
		al_cambiar.call(activo)
		Ajustes.aplicar()
		Sonido.reproducir("boton", false))
	contenido.add_child(casilla)


func _porcentaje(valor: float) -> String:
	return "%d %%" % roundi(valor * 100.0)


func _estilo_deslizador(deslizador: HSlider) -> void:
	var riel := StyleBoxFlat.new()
	riel.bg_color = Color(0.1, 0.06, 0.2)
	riel.set_corner_radius_all(4)
	riel.content_margin_top = 4
	riel.content_margin_bottom = 4
	var lleno := riel.duplicate()
	lleno.bg_color = Color(0.98, 0.78, 0.42)
	deslizador.add_theme_stylebox_override("slider", riel)
	deslizador.add_theme_stylebox_override("grabber_area", lleno)
	deslizador.add_theme_stylebox_override("grabber_area_highlight", lleno)
