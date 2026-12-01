class_name PanelCreditos
extends VentanaMenu
# Ventana de Créditos del menú principal.

const CREDITOS := [
	["Diseño, programación y documentación", "José Luis Uriel Zavala Zavala"],
	["Asignatura", "IDGS1003 Creación de Videojuegos"],
	["Institución", "Universidad Tecnológica de León, 2026"],
	["Motor", "Godot Engine 4.7 (licencia MIT)"],
	["Personajes y mazmorra", "KayKit por Kay Lousberg (CC0)"],
	["Naturaleza", "Nature Kit por Kenney (CC0)"],
	["Armas", "Ultimate Gun Pack por Quaternius (CC0)"],
	["Música y efectos de sonido", "Generados para el proyecto"],
]


func _ready() -> void:
	crear_marco("Créditos")
	for credito in CREDITOS:
		var bloque := VBoxContainer.new()
		bloque.add_theme_constant_override("separation", 0)
		var rol := Label.new()
		rol.text = credito[0]
		rol.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rol.add_theme_font_size_override("font_size", 16)
		rol.add_theme_color_override("font_color", Color(0.55, 0.9, 1.0))
		bloque.add_child(rol)
		var nombre := Label.new()
		nombre.text = credito[1]
		nombre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bloque.add_child(nombre)
		contenido.add_child(bloque)
	var gracias := Label.new()
	gracias.text = "Gracias por jugar"
	gracias.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gracias.add_theme_color_override("font_color", COLOR_TITULO)
	contenido.add_child(gracias)
	agregar_volver()
