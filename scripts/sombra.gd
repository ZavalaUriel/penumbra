extends CharacterBody3D
# Sombra: enemigo con tres comportamientos.
#  PATRULLA:    camina entre puntos al azar cerca de su origen.
#  PERSECUCION: si ve a Aurora, la sigue y la daña al tocarla.
#  REGRESO:     si Aurora escapa o se aleja demasiado, vuelve a su origen.
# No camina hacia el vacío y, al ser derrotada, suelta cristales.
# Versión 1.1: si tiene un modelo 3D asignado, se dibuja como un guardián caído
# envuelto en sombra (esqueleto animado de KayKit con un material oscuro).

enum Comportamiento { PATRULLA, PERSECUCION, REGRESO }

@export var salud := 4
@export var velocidad_patrulla := 1.8
@export var velocidad_persecucion := 3.4
@export var radio_patrulla := 4.0
@export var distancia_vision := 9.0
@export var distancia_maxima := 14.0  # no se aleja más de esto de su origen
@export var puntos := 50
@export var cristales_al_morir := 1
@export var nombre_jefe := ""  # si tiene nombre, el HUD muestra su barra de vida
@export var modelo_3d: PackedScene  # modelo animado; si está vacío se usan las formas básicas
@export var escala_modelo := 0.8
@export var color_sombra := Color(0.45, 0.12, 0.7)

const ESCENA_CRISTAL := preload("res://scenes/cristal.tscn")
const ESCENA_MUNICION := preload("res://scenes/municion.tscn")
@export var probabilidad_municion := 0.5  # Penumbra 2.0: a veces suelta munición
const COLOR_CALMA := Color(0.7, 0.3, 1.0)
const COLOR_ALERTA := Color(1.0, 0.15, 0.1)

var comportamiento := Comportamiento.PATRULLA
var salud_maxima := 0
var origen: Vector3
var destino: Vector3
var aturdida := 0.0
var gravedad: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _espera := 0.0
var _tiempo := randf() * 10.0
var _jugador: Node3D
var _material: StandardMaterial3D
var _material_ojos: StandardMaterial3D
var _cuerpo: ModeloAnimado

@onready var modelo: Node3D = $Modelo
@onready var cuerpo: MeshInstance3D = $Modelo/Cuerpo
@onready var ojos: MeshInstance3D = $Modelo/OjoIzq
@onready var zona_dano: Area3D = $ZonaDano


func _ready() -> void:
	add_to_group("enemigos")
	salud_maxima = salud
	origen = global_position
	destino = origen
	# Cada Sombra usa su propia copia del material para poder destellar sola
	_material = cuerpo.material_override.duplicate()
	cuerpo.material_override = _material
	$Modelo/Capucha.material_override = _material
	_material_ojos = ojos.material_override.duplicate()
	ojos.material_override = _material_ojos
	$Modelo/OjoDer.material_override = _material_ojos
	if modelo_3d:
		_preparar_modelo()


## Oculta las formas básicas y carga el esqueleto animado. Cada parte del modelo
## conserva su textura, pero oscurecida y con un brillo morado en los bordes;
## los ojos usan el material que cambia de color al ver a Aurora.
func _preparar_modelo() -> void:
	for nodo in [cuerpo, $Modelo/Capucha, ojos, $Modelo/OjoDer]:
		nodo.visible = false
	_cuerpo = ModeloAnimado.new()
	modelo.add_child(_cuerpo)
	_cuerpo.cargar(modelo_3d, escala_modelo)
	_material.albedo_color = Color(0.32, 0.22, 0.42)
	_material.emission = color_sombra
	_material.emission_energy_multiplier = 0.25
	for malla in _cuerpo.mallas():
		if malla.name.ends_with("Eyes"):
			malla.material_override = _material_ojos
			continue
		var original := malla.get_active_material(0) as StandardMaterial3D
		if original and original.albedo_texture and _material.albedo_texture == null:
			_material.albedo_texture = original.albedo_texture
		malla.material_override = _material
	_cuerpo.reproducir("Idle_Combat")


func _physics_process(delta: float) -> void:
	if _jugador == null:
		_jugador = get_tree().get_first_node_in_group("jugador")
	if not is_on_floor():
		velocity.y -= gravedad * delta
	_tiempo += delta
	if _cuerpo == null:
		modelo.position.y = 0.12 + sin(_tiempo * 3.0) * 0.08  # flota

	if aturdida > 0.0:
		aturdida -= delta
		velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)
		move_and_slide()
		return

	_decidir_comportamiento()
	var meta := destino
	var rapidez := velocidad_patrulla
	if comportamiento == Comportamiento.PERSECUCION:
		meta = _jugador.global_position
		rapidez = velocidad_persecucion
	var hacia := meta - global_position
	hacia.y = 0.0
	if hacia.length() > 0.4 and _hay_suelo(hacia.normalized()):
		var dir := hacia.normalized()
		velocity.x = dir.x * rapidez
		velocity.z = dir.z * rapidez
		modelo.rotation.y = lerp_angle(modelo.rotation.y, atan2(-dir.x, -dir.z), 8.0 * delta)
		if _cuerpo:
			if comportamiento == Comportamiento.PERSECUCION:
				_cuerpo.reproducir("Running_C", 0.9)
			else:
				_cuerpo.reproducir("Walking_D_Skeletons", 1.1)
	else:
		velocity.x = 0.0
		velocity.z = 0.0
		_llego_al_destino(delta)
		if _cuerpo:
			_cuerpo.reproducir("Idle_Combat")
	move_and_slide()

	# Colisión con Aurora: la daña al tocarla
	if _jugador and zona_dano.overlaps_body(_jugador):
		_jugador.recibir_dano(1, global_position)
	if global_position.y < -20.0:
		queue_free()


func _decidir_comportamiento() -> void:
	if _jugador == null:
		return
	var distancia := global_position.distance_to(_jugador.global_position)
	var altura: float = abs(_jugador.global_position.y - global_position.y)
	var lejos_de_casa := global_position.distance_to(origen) > distancia_maxima
	match comportamiento:
		Comportamiento.PATRULLA:
			if distancia < distancia_vision and altura < 2.5:
				_cambiar(Comportamiento.PERSECUCION)
		Comportamiento.PERSECUCION:
			if distancia > distancia_vision * 1.6 or lejos_de_casa:
				destino = origen
				_cambiar(Comportamiento.REGRESO)


func _llego_al_destino(delta: float) -> void:
	if comportamiento == Comportamiento.REGRESO:
		if global_position.distance_to(origen) < 1.0 or not _hay_suelo((origen - global_position).normalized()):
			_cambiar(Comportamiento.PATRULLA)
	elif comportamiento == Comportamiento.PATRULLA:
		_espera -= delta
		if _espera <= 0.0:
			var angulo := randf() * TAU
			destino = origen + Vector3(cos(angulo), 0, sin(angulo)) * randf_range(1.0, radio_patrulla)
			_espera = randf_range(0.6, 1.6)


func _cambiar(nuevo: Comportamiento) -> void:
	comportamiento = nuevo
	var color := COLOR_ALERTA if nuevo == Comportamiento.PERSECUCION else COLOR_CALMA
	_material_ojos.albedo_color = color
	_material_ojos.emission = color
	if nombre_jefe != "":
		if nuevo == Comportamiento.PERSECUCION:
			Juego.jefe_actualizado.emit(nombre_jefe, salud, salud_maxima)
		elif nuevo == Comportamiento.PATRULLA:
			Juego.jefe_oculto.emit()


## Revisa con un rayo si hay piso un poco más adelante, para no caer al vacío.
func _hay_suelo(dir: Vector3) -> bool:
	var desde := global_position + dir * 0.9 + Vector3(0, 0.5, 0)
	var hasta := desde + Vector3(0, -2.5, 0)
	var consulta := PhysicsRayQueryParameters3D.create(desde, hasta, 1)
	return not get_world_3d().direct_space_state.intersect_ray(consulta).is_empty()


## Lo llama el disparo de Aurora (o la explosión de la Matriarca) al pegarle.
func recibir_dano(cantidad: int, desde: Vector3) -> void:
	salud -= cantidad
	aturdida = 0.35
	var empuje := global_position - desde
	empuje.y = 0.0
	velocity = empuje.normalized() * 6.0 + Vector3(0, 2.0, 0)
	_cambiar(Comportamiento.PERSECUCION)
	if _cuerpo:
		_cuerpo.accion("Hit_B", 1.5)
	# Destello al recibir el golpe
	_material.emission_energy_multiplier = 5.0
	create_tween().tween_property(_material, "emission_energy_multiplier", 0.25, 0.3)
	if nombre_jefe != "":
		Juego.jefe_actualizado.emit(nombre_jefe, maxi(salud, 0), salud_maxima)
	if salud <= 0:
		_morir()


func _morir() -> void:
	var nivel := get_tree().current_scene
	Juego.sombra_derrotada(puntos)
	Sonido.reproducir("sombra")
	if nombre_jefe != "":
		Juego.jefe_oculto.emit()
	Efectos.texto_flotante(nivel, global_position + Vector3(0, 2.2, 0), "+%d" % puntos, Color(0.85, 0.7, 1.0))
	if _jugador:
		_jugador.sacudir(0.3 if nombre_jefe != "" else 0.12)
	Efectos.estallido(nivel, global_position + Vector3(0, 1, 0), Color(0.6, 0.3, 1.0), 30)
	# Suelta sus cristales en el nivel, repartidos en círculo
	for i in cristales_al_morir:
		var cristal := ESCENA_CRISTAL.instantiate()
		var angulo := TAU * i / cristales_al_morir
		var separacion := 0.8 if cristales_al_morir > 1 else 0.0
		cristal.position = global_position + Vector3(cos(angulo), 0, sin(angulo)) * separacion
		nivel.add_child.call_deferred(cristal)
	if randf() < probabilidad_municion:
		var caja := ESCENA_MUNICION.instantiate()
		caja.position = global_position + Vector3(0.6, 0, -0.6)
		nivel.add_child.call_deferred(caja)
	queue_free()
