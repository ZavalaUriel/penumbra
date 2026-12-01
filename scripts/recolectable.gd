extends Area3D
# Objeto que Aurora recoge al tocarlo: cristal de luz, Fragmento de Eco,
# Poción de Vitalidad o Amuleto de Doble Salto. Flota, gira y desaparece al tomarlo.

enum Tipo { CRISTAL, ECO, POCION, AMULETO, MUNICION }

@export var tipo: Tipo = Tipo.CRISTAL
@export var tipo_municion := ""  # vacío = la que más le falta al jugador
@export_multiline var recuerdo := ""  # Ecos: lo que Aurora recuerda al tomarlo (v1.1)

var _tiempo := randf() * TAU
var _altura_base := 0.0
var _tomado := false

@onready var visual: Node3D = $Visual


func _ready() -> void:
	if tipo == Tipo.ECO:
		add_to_group("ecos")
	_altura_base = visual.position.y
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_tiempo += delta
	visual.rotate_y(1.8 * delta)
	visual.position.y = _altura_base + sin(_tiempo * 2.5) * 0.12


func _on_body_entered(body: Node3D) -> void:
	if _tomado or not body.is_in_group("jugador"):
		return
	match tipo:
		Tipo.CRISTAL:
			Juego.agregar_cristales(1)
			Sonido.reproducir("cristal")
			_texto("+%d" % Juego.PUNTOS_CRISTAL, Color(0.6, 0.95, 1.0))
		Tipo.ECO:
			Juego.recolectar_eco()
			Sonido.reproducir("eco", false)
			_texto("+%d" % Juego.PUNTOS_ECO, Color(1.0, 0.85, 0.4))
			if recuerdo != "":
				Juego.dialogo.emit("Recuerdo", recuerdo)
		Tipo.POCION:
			if not Juego.curar():
				Juego.aviso.emit("Tu salud ya está completa")
				return
			Sonido.reproducir("vida", false)
			Juego.aviso.emit("Poción de Vitalidad: salud recuperada")
			_texto("Salud completa", Color(0.55, 1.0, 0.6))
		Tipo.MUNICION:
			var clase := tipo_municion if tipo_municion != "" else Juego.municion_mas_necesaria()
			var tomadas := Juego.agregar_municion(clase, Armas.MUNICIONES[clase]["caja"])
			if tomadas <= 0:
				Juego.aviso.emit("Tu reserva de munición está llena")
				return
			Sonido.reproducir("recarga", false)
			_texto("+%d %s" % [tomadas, Armas.MUNICIONES[clase]["nombre"].to_lower()], Color(1.0, 0.85, 0.4))
		Tipo.AMULETO:
			Juego.doble_salto = true
			Sonido.reproducir("vida", false)
			Juego.aviso.emit("Amuleto de Doble Salto obtenido")
			var texto := "¡El Amuleto de Doble Salto! Presiona Espacio otra vez en el aire."
			Juego.dialogo.emit("Nix", texto)
	_tomado = true
	set_deferred("monitoring", false)
	var brillo := Color(1.0, 0.95, 0.7)
	Efectos.estallido(get_parent(), visual.global_position, brillo, 12, 0.05)
	var tween := create_tween()
	tween.tween_property(visual, "scale", Vector3.ZERO, 0.2)
	tween.tween_callback(queue_free)


func _texto(texto: String, color: Color) -> void:
	Efectos.texto_flotante(get_parent(), visual.global_position + Vector3(0, 0.4, 0), texto, color)
