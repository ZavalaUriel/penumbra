extends CharacterBody3D
# La Matriarca de las Sombras (Velara), jefa final del Capítulo 3 de Penumbra.
# Espera quieta hasta que Aurora entra a la sala del trono (activar()).
# Fase 1: se mantiene a media distancia y lanza ráfagas de 3 proyectiles de sombra.
# Fase 2 (mitad de vida): ráfagas de 5, ondas expansivas que hay que saltar e
# invoca Sombras. Al ser derrotada suelta el último Eco: el recuerdo de Velara.

signal derrotada

const MODELO := preload("res://modelos/personajes/sombra_mage.glb")
const ESCENA_SOMBRA := preload("res://scenes/sombra.tscn")
const ESCENA_ECO := preload("res://scenes/eco.tscn")
const ESCENA_PROYECTIL := preload("res://scenes/proyectil_sombra.tscn")
const NOMBRE := "Matriarca de las Sombras"

@export var salud_maxima := 60
@export var radio_sala := 12.0
@export var recuerdo_final := ""

var salud := 0
var activa := false
var fase := 1
var gravedad: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _ataque := 2.5
var _invocar := 3.0
var _jugador: Node3D
var _origen: Vector3
var _cuerpo: ModeloAnimado
var _material: StandardMaterial3D
var _zona: Area3D
var _muerta := false


func _ready() -> void:
	add_to_group("enemigos")
	salud = salud_maxima
	_origen = global_position
	collision_layer = 4
	collision_mask = 1
	var forma := CollisionShape3D.new()
	var capsula := CapsuleShape3D.new()
	capsula.radius = 1.0
	capsula.height = 4.2
	forma.shape = capsula
	forma.position.y = 2.1
	add_child(forma)
	var modelo := Node3D.new()
	modelo.name = "Modelo"
	add_child(modelo)
	_cuerpo = ModeloAnimado.new()
	modelo.add_child(_cuerpo)
	_cuerpo.cargar(MODELO, 1.7)
	_material = StandardMaterial3D.new()
	_material.albedo_color = Color(0.2, 0.1, 0.16)
	_material.emission_enabled = true
	_material.emission = Color(0.6, 0.05, 0.25)
	_material.emission_energy_multiplier = 0.12
	_material.rim_enabled = true
	_material.rim = 0.8
	var ojos := StandardMaterial3D.new()
	ojos.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ojos.albedo_color = Color(1.0, 0.25, 0.3)
	for malla in _cuerpo.mallas():
		if malla.name.ends_with("Eyes"):
			malla.material_override = ojos
			continue
		var original := malla.get_active_material(0) as StandardMaterial3D
		if original and original.albedo_texture and _material.albedo_texture == null:
			_material.albedo_texture = original.albedo_texture
		malla.material_override = _material
	var luz := OmniLight3D.new()
	luz.light_color = Color(1.0, 0.2, 0.4)
	luz.light_energy = 0.9
	luz.omni_range = 6.0
	luz.position = Vector3(0, 3.2, -0.6)
	add_child(luz)
	_zona = Area3D.new()
	_zona.collision_layer = 0
	_zona.collision_mask = 2
	var forma_zona := CollisionShape3D.new()
	var esfera := SphereShape3D.new()
	esfera.radius = 1.7
	forma_zona.shape = esfera
	forma_zona.position.y = 1.6
	_zona.add_child(forma_zona)
	add_child(_zona)
	_cuerpo.reproducir("Skeleton_Inactive_Standing_Pose")


func activar() -> void:
	if activa or _muerta:
		return
	activa = true
	_cuerpo.accion("Skeletons_Awaken_Standing", 1.0)
	Juego.jefe_actualizado.emit(NOMBRE, salud, salud_maxima)


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravedad * delta
	if _jugador == null:
		_jugador = get_tree().get_first_node_in_group("jugador")
	if not activa or _muerta or _jugador == null:
		velocity.x = 0.0
		velocity.z = 0.0
		move_and_slide()
		return

	# Mira a Aurora y se mantiene a media distancia, sin salir de la sala
	var hacia := _jugador.global_position - global_position
	hacia.y = 0.0
	var distancia := hacia.length()
	var dir := hacia.normalized()
	$Modelo.rotation.y = lerp_angle($Modelo.rotation.y, atan2(-dir.x, -dir.z), 6.0 * delta)
	var mover := Vector3.ZERO
	if distancia > 10.0:
		mover = dir * 2.4
	elif distancia < 5.0:
		mover = -dir * 1.8
	if (global_position + mover).distance_to(_origen) > radio_sala:
		mover = (_origen - global_position).normalized() * 1.5
	velocity.x = mover.x
	velocity.z = mover.z
	move_and_slide()
	_cuerpo.reproducir("Walking_D_Skeletons" if mover.length() > 0.1 else "Idle_Combat")

	# Ataques
	_ataque -= delta
	if _ataque <= 0.0:
		if fase == 2 and randf() < 0.35:
			_onda()
			_ataque = 2.4
		else:
			_rafaga(3 if fase == 1 else 5)
			_ataque = 2.4 if fase == 1 else 1.7
	if fase == 2:
		_invocar -= delta
		if _invocar <= 0.0:
			_invocar = 11.0
			if get_tree().get_nodes_in_group("invocadas").size() < 3:
				_invocar_sombras()

	# Daño por contacto
	if _zona.overlaps_body(_jugador):
		_jugador.recibir_dano(1, global_position)


func _rafaga(cantidad: int) -> void:
	_cuerpo.accion("Spellcast_Shoot", 1.4, 0.5)
	Sonido.reproducir("sombra")
	var desde := global_position + Vector3(0, 2.6, 0)
	var objetivo := _jugador.global_position + Vector3(0, 1.0, 0)
	var base := (objetivo - desde).normalized()
	for i in cantidad:
		var angulo := deg_to_rad(lerpf(-22.0, 22.0, float(i) / maxf(cantidad - 1, 1)))
		var proyectil := ESCENA_PROYECTIL.instantiate()
		proyectil.direccion = base.rotated(Vector3.UP, angulo)
		get_parent().add_child(proyectil)
		proyectil.global_position = desde + proyectil.direccion * 1.2


## Golpea el suelo: un anillo de sombra crece a su alrededor; hay que saltarlo.
func _onda() -> void:
	_cuerpo.accion("Spellcast_Summon", 1.3, 0.8)
	Juego.aviso.emit("¡Salta la onda de sombra!")
	var onda := OndaSombra.new()
	get_parent().add_child(onda)
	onda.global_position = global_position + Vector3(0, 0.15, 0)


func _invocar_sombras() -> void:
	_cuerpo.accion("Spellcast_Summon", 1.0, 1.0)
	Juego.dialogo.emit("Matriarca", "¡Levántense, guardianes! ¡Protejan la última luz!")
	for lado in [-1, 1]:
		var sombra := ESCENA_SOMBRA.instantiate()
		sombra.probabilidad_municion = 1.0
		sombra.add_to_group("invocadas")
		# El nivel está en el origen, así que la posición local es la global; se asigna
		# antes de agregarla para que la Sombra tome ese punto como su origen de patrulla.
		sombra.position = global_position + Vector3(lado * 3.0, 0.5, 2.0)
		get_parent().add_child(sombra)
		Efectos.estallido(get_parent(), sombra.global_position + Vector3(0, 1, 0), Color(0.9, 0.2, 0.4), 24)


## Lo llama el disparo de Aurora.
func recibir_dano(cantidad: int, _desde: Vector3) -> void:
	if not activa or _muerta:
		return
	salud = maxi(salud - cantidad, 0)
	_material.emission_energy_multiplier = 3.0
	create_tween().tween_property(_material, "emission_energy_multiplier", 0.12, 0.25)
	Juego.jefe_actualizado.emit(NOMBRE, salud, salud_maxima)
	if fase == 1 and salud <= salud_maxima / 2:
		fase = 2
		_invocar = 1.5
		Juego.dialogo.emit("Matriarca", "¡No dejaré que el reino vuelva a perderlo todo!")
		_material.emission = Color(1.0, 0.05, 0.25)
	if salud <= 0:
		_morir()


func _morir() -> void:
	_muerta = true
	activa = false
	Juego.jefe_oculto.emit()
	Juego.sombra_derrotada(1000)
	Sonido.reproducir("sombra", false)
	_cuerpo.cancelar_accion()
	_cuerpo.accion("Death_A", 0.8)
	var nivel := get_tree().current_scene
	Efectos.texto_flotante(nivel, global_position + Vector3(0, 4.5, 0), "+1000", Color(1.0, 0.6, 0.7))
	Efectos.estallido(nivel, global_position + Vector3(0, 2, 0), Color(1.0, 0.85, 0.6), 60, 0.12)
	if _jugador:
		_jugador.sacudir(0.5)
	for sombra in get_tree().get_nodes_in_group("invocadas"):
		if is_instance_valid(sombra) and sombra.has_method("recibir_dano"):
			sombra.recibir_dano(99, global_position)
	Juego.jefe_derrotado.emit(NOMBRE)
	derrotada.emit()
	await get_tree().create_timer(2.0).timeout
	var eco := ESCENA_ECO.instantiate()
	eco.recuerdo = recuerdo_final
	nivel.add_child(eco)
	eco.global_position = global_position + Vector3(0, 1.2, 0)
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector3(1, 0.01, 1), 1.0)
	tween.tween_callback(queue_free)
