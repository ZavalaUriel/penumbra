class_name OndaSombra
extends Node3D
# Onda expansiva de la Matriarca: un anillo que crece desde ella sobre el suelo.
# Daña a Aurora si el anillo la alcanza mientras está en el suelo; hay que saltarlo.

const RADIO_FINAL := 15.0
const DURACION := 1.8
const GROSOR := 0.7

var _tiempo := 0.0
var _anillo: MeshInstance3D
var _toro: TorusMesh
var _golpeo := false


func _ready() -> void:
	_anillo = MeshInstance3D.new()
	_toro = TorusMesh.new()
	_toro.rings = 48
	_toro.ring_segments = 6
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(1.0, 0.15, 0.4, 0.8)
	_toro.material = material
	_anillo.mesh = _toro
	_anillo.scale = Vector3(1, 0.25, 1)
	add_child(_anillo)


func _physics_process(delta: float) -> void:
	_tiempo += delta
	var radio := lerpf(0.5, RADIO_FINAL, _tiempo / DURACION)
	_toro.inner_radius = maxf(radio - GROSOR * 0.5, 0.05)
	_toro.outer_radius = radio + GROSOR * 0.5
	var jugador := get_tree().get_first_node_in_group("jugador") as CharacterBody3D
	if jugador and not _golpeo:
		var plano := Vector2(jugador.global_position.x - global_position.x, jugador.global_position.z - global_position.z)
		var en_anillo := absf(plano.length() - radio) < GROSOR + 0.3
		if en_anillo and jugador.is_on_floor() and absf(jugador.global_position.y - global_position.y) < 1.0:
			_golpeo = true
			jugador.recibir_dano(1, global_position)
	if _tiempo >= DURACION:
		queue_free()
