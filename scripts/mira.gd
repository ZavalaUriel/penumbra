class_name Mira
extends Control
# Mira dibujada en el centro de la pantalla (Penumbra 2.0). Solo se ve al apuntar.
# Sus líneas se separan según la dispersión del arma, y al acertar un disparo
# aparece una marca en forma de X durante un instante.

var separacion := 8.0
var _impacto := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	anchor_left = 0.5
	anchor_right = 0.5
	anchor_top = 0.5
	anchor_bottom = 0.5
	offset_left = -40
	offset_right = 40
	offset_top = -40
	offset_bottom = 40


func marcar_impacto() -> void:
	_impacto = 0.18
	queue_redraw()


func _process(delta: float) -> void:
	if _impacto > 0.0:
		_impacto -= delta
		queue_redraw()


func _draw() -> void:
	var c := size * 0.5
	var color := Color(1, 1, 1, 0.9)
	var sombra := Color(0, 0, 0, 0.6)
	var largo := 12.0
	if visible:
		for d in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
			var a: Vector2 = c + d * separacion
			var b: Vector2 = c + d * (separacion + largo)
			draw_line(a, b, sombra, 5.0)
			draw_line(a, b, color, 2.5)
		draw_circle(c, 2.2, sombra)
		draw_circle(c, 1.4, color)
	if _impacto > 0.0:
		var rojo := Color(1.0, 0.3, 0.3, clampf(_impacto / 0.18, 0.0, 1.0))
		for d in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			draw_line(c + d * 6.0, c + d * 14.0, rojo, 3.0)
