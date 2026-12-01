class_name TablaControles
extends RefCounted
# Lista de controles de Penumbra 2.0. Llena las tablas del menú principal y de la pausa,
# así las dos muestran siempre lo mismo.

const CONTROLES := [
	["W A S D / Flechas", "Moverse"],
	["Mouse", "Mover la cámara"],
	["Espacio", "Saltar (doble salto con el Amuleto)"],
	["Clic izquierdo", "Disparar"],
	["Clic derecho (mantener)", "Apuntar: zoom y mira"],
	["R", "Recargar"],
	["Q / Rueda / 1-6", "Cambiar de arma"],
	["V", "Primera / tercera persona"],
	["E", "Interactuar: vida extra, caja de la suerte"],
	["F", "Comprar munición en el santuario"],
	["Esc / P", "Pausa"],
]


const CONTROLES_TACTILES := [
	["Joystick izquierdo", "Moverse"],
	["Arrastrar a la derecha", "Mover la cámara"],
	["Saltar", "Saltar (doble salto con el Amuleto)"],
	["Disparar", "Disparar (mantener en armas automáticas)"],
	["Apuntar", "Un toque apunta con mira, otro deja de apuntar"],
	["Recargar", "Recargar"],
	["Arma", "Cambiar de arma"],
	["Vista", "Primera / tercera persona"],
	["Usar", "Vida extra, caja de la suerte"],
	["Munición", "Comprar munición en el santuario"],
	["II (arriba)", "Pausa"],
]


static func llenar(tabla: GridContainer) -> void:
	for hijo in tabla.get_children():
		hijo.queue_free()
	var lista: Array = CONTROLES_TACTILES if ControlesTactiles.disponible() else CONTROLES
	for fila in lista:
		for i in 2:
			var etiqueta := Label.new()
			etiqueta.text = fila[i]
			etiqueta.add_theme_font_size_override("font_size", 19)
			etiqueta.add_theme_color_override("font_color",
					Color(0.98, 0.8, 0.45) if i == 0 else Color(0.97, 0.95, 1.0))
			tabla.add_child(etiqueta)
	tabla.add_theme_constant_override("v_separation", 6)
