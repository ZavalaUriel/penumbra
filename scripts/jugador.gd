extends CharacterBody3D
# Aurora, la cazadora de la Guardia del Alba (Penumbra, versión 2.0).
# Movimiento: moverse respecto a la cámara y saltar (coyote time, jump buffer,
# altura variable y doble salto con el amuleto).
# Armas de fuego: disparo por rayo desde el centro de la cámara, dispersión que se
# reduce al apuntar, cargador y recarga, cambio de arma, retroceso, destello y traza.
# Cámara: tercera persona sobre el hombro; al apuntar (clic derecho) se acerca, hace
# zoom y aparece la mira. Con V se cambia a primera persona.
# Si se acaba toda la munición, aparece cerca una caja de la suerte con un arma al azar.
# Recibe daño con invulnerabilidad temporal y reaparece en el último punto de control.

const VELOCIDAD := 6.0
const VELOCIDAD_APUNTANDO := 3.4
const ACELERACION := 45.0
const VELOCIDAD_SALTO := 6.5
const MULTIPLICADOR_CAIDA := 1.6
const TIEMPO_COYOTE := 0.12
const TIEMPO_BUFFER := 0.12
const SENSIBILIDAD_MOUSE := 0.0025
const SENSIBILIDAD_CONTROL := 2.6
const TIEMPO_INVULNERABLE := 1.2
const ALTURA_VACIO := -15.0
const MODELO_AURORA := preload("res://modelos/personajes/aurora_mage.glb")
const ESCENA_CAJA := preload("res://scenes/caja_suerte.tscn")
const ESCALA_MODELO := 0.6
const CAPAS_DISPARO := 1 | 4  # mundo y enemigos

# Cámara: (largo del brazo, desplazamiento al hombro)
const CAMARA_NORMAL := Vector2(4.2, 0.75)
const CAMARA_APUNTANDO := Vector2(2.3, 1.05)
const FOV_NORMAL := 70.0

var gravedad: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var tiempo_coyote := 0.0
var tiempo_buffer := 0.0
var saltos_aereos := 0
var invulnerable := 0.0
var punto_reaparicion: Vector3
var apuntando := false
var primera_persona := false
var recargando := 0.0
var _espera_disparo := 0.0
var _encarar := 0.0  # tiempo que Aurora sigue mirando hacia donde disparó
var _sacudida := 0.0
var _sacudida_x := 0.0
var _alto_camara := 0.0
var _en_suelo_antes := true
var _espera_caja := 1.2
var _caja_emergencia: Node3D

@onready var pivote: Node3D = $Pivote
@onready var brazo: SpringArm3D = $Pivote/SpringArm3D
@onready var camara: Camera3D = $Pivote/SpringArm3D/Camera3D
@onready var modelo: Node3D = $Modelo
@onready var luz_baculo: OmniLight3D = $Modelo/BaculoDeLuz/Luz

var cuerpo: ModeloAnimado
var sosten_arma: Node3D  # en la mano de Aurora
var arma_vista: Node3D  # arma frente a la cámara en primera persona
var _destello: OmniLight3D


func _ready() -> void:
	add_to_group("jugador")
	punto_reaparicion = global_position
	brazo.add_excluded_object(get_rid())
	_preparar_modelo()
	Juego.arma_cambiada.connect(_on_arma_cambiada)
	_on_arma_cambiada(Juego.arma_actual)


## Cambia las formas básicas por el modelo 3D animado y le prepara la mano para las armas.
func _preparar_modelo() -> void:
	for nodo in modelo.find_children("*", "MeshInstance3D", true, false):
		nodo.visible = false
	cuerpo = ModeloAnimado.new()
	cuerpo.name = "Cuerpo3D"
	modelo.add_child(cuerpo)
	cuerpo.cargar(MODELO_AURORA, ESCALA_MODELO,
			["Spellbook", "Spellbook_open", "1H_Wand", "2H_Staff", "Mage_Hat"])
	var mano := cuerpo.buscar("handslot_r")
	sosten_arma = Node3D.new()
	sosten_arma.name = "SostenArma"
	(mano if mano else cuerpo).add_child(sosten_arma)
	arma_vista = Node3D.new()
	arma_vista.name = "ArmaVista"
	camara.add_child(arma_vista)
	arma_vista.position = Vector3(0.22, -0.2, -0.42)
	arma_vista.visible = false
	_destello = OmniLight3D.new()
	_destello.light_color = Color(1.0, 0.8, 0.45)
	_destello.omni_range = 4.0
	_destello.light_energy = 0.0
	add_child(_destello)
	luz_baculo.light_energy = 0.0
	cuerpo.reproducir("Idle")


func _on_arma_cambiada(arma: String) -> void:
	recargando = 0.0
	for contenedor in [sosten_arma, arma_vista]:
		for hijo in contenedor.get_children():
			hijo.queue_free()
	var escena: PackedScene = load(Armas.dato(arma, "modelo"))
	var escala: float = Armas.dato(arma, "escala")
	# Modelo en la mano (tercera persona). Los modelos tienen el cañón hacia +X.
	var en_mano: Node3D = escena.instantiate()
	sosten_arma.add_child(en_mano)
	en_mano.scale = Vector3.ONE * escala / ESCALA_MODELO
	en_mano.rotation_degrees = Vector3(0, 0, 0)
	en_mano.position = Vector3(0.05, 0.05, 0)
	# Modelo frente a la cámara (primera persona)
	var vista: Node3D = escena.instantiate()
	arma_vista.add_child(vista)
	vista.scale = Vector3.ONE * escala
	vista.rotation_degrees = Vector3(0, 90, 0)
	for m: MeshInstance3D in vista.find_children("*", "MeshInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _unhandled_input(event: InputEvent) -> void:
	# Cámara: el pivote gira a los lados y el brazo arriba y abajo
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var sensibilidad := SENSIBILIDAD_MOUSE * Ajustes.sensibilidad * (0.6 if apuntando else 1.0)
		_girar_camara(-event.relative.x * sensibilidad, -event.relative.y * sensibilidad)
	if Juego.estado != Juego.Estado.JUGANDO:
		return
	if event.is_action_pressed("vista"):
		primera_persona = not primera_persona
	elif event.is_action_pressed("recargar"):
		_empezar_recarga()
	elif event.is_action_pressed("cambiar_arma") or event.is_action_pressed("arma_siguiente"):
		Juego.siguiente_arma(1)
	elif event.is_action_pressed("arma_anterior"):
		Juego.siguiente_arma(-1)
	else:
		for i in Armas.ORDEN.size():
			if event.is_action_pressed("arma_%d" % (i + 1)):
				Juego.equipar(Armas.ORDEN[i])


func _girar_camara(lado: float, arriba: float) -> void:
	pivote.rotate_y(lado)
	brazo.rotation.x = clamp(brazo.rotation.x + arriba, deg_to_rad(-70), deg_to_rad(45))


func _physics_process(delta: float) -> void:
	# 0. Cámara con la palanca derecha del control
	var palanca := Input.get_vector("camara_izquierda", "camara_derecha", "camara_arriba", "camara_abajo")
	if palanca != Vector2.ZERO:
		var s := SENSIBILIDAD_CONTROL * Ajustes.sensibilidad * delta * (0.6 if apuntando else 1.0)
		_girar_camara(-palanca.x * s, -palanca.y * s)

	# 1. Gravedad, más fuerte al caer, y coyote time
	if is_on_floor():
		tiempo_coyote = TIEMPO_COYOTE
		saltos_aereos = 1 if Juego.doble_salto else 0
	else:
		tiempo_coyote -= delta
		var factor := MULTIPLICADOR_CAIDA if velocity.y < 0.0 else 1.0
		velocity.y -= gravedad * factor * delta

	# 2. Salto con jump buffer, doble salto y altura variable
	if Input.is_action_just_pressed("saltar"):
		tiempo_buffer = TIEMPO_BUFFER
	else:
		tiempo_buffer -= delta
	if tiempo_buffer > 0.0 and tiempo_coyote > 0.0:
		_saltar()
	elif Input.is_action_just_pressed("saltar") and saltos_aereos > 0:
		saltos_aereos -= 1
		_saltar()
	if Input.is_action_just_released("saltar") and velocity.y > 0.0:
		velocity.y *= 0.55

	# 3. Apuntar: más lento, la cámara se acerca y aparece la mira
	var quiere_apuntar := Input.is_action_pressed("apuntar") and Juego.estado == Juego.Estado.JUGANDO
	if quiere_apuntar != apuntando:
		apuntando = quiere_apuntar
		Juego.apuntando_cambiado.emit(apuntando)

	# 4. Movimiento relativo a hacia dónde mira la cámara
	var entrada := Input.get_vector("mover_izquierda", "mover_derecha",
			"mover_adelante", "mover_atras")
	var direccion := pivote.global_basis * Vector3(entrada.x, 0, entrada.y)
	direccion.y = 0.0
	direccion = direccion.normalized() * minf(entrada.length(), 1.0)
	var rapidez_max := VELOCIDAD_APUNTANDO if apuntando else VELOCIDAD
	velocity.x = move_toward(velocity.x, direccion.x * rapidez_max, ACELERACION * delta)
	velocity.z = move_toward(velocity.z, direccion.z * rapidez_max, ACELERACION * delta)

	var velocidad_caida := velocity.y
	move_and_slide()
	_animar(direccion, delta)
	if is_on_floor() and not _en_suelo_antes and velocidad_caida < -7.0:
		_aterrizar()
	_en_suelo_antes = is_on_floor()

	# 5. Disparo, recarga y caja de emergencia
	_espera_disparo -= delta
	_encarar -= delta
	if recargando > 0.0:
		recargando -= delta
		if recargando <= 0.0:
			Juego.recargar()
			Sonido.reproducir("recarga", false)
	if Juego.estado == Juego.Estado.JUGANDO:
		var automatica: bool = Armas.dato(Juego.arma_actual, "automatica")
		var gatillo := Input.is_action_pressed("atacar") if automatica else Input.is_action_just_pressed("atacar")
		if gatillo and _espera_disparo <= 0.0:
			disparar()
		_revisar_sin_municion(delta)

	# 6. Invulnerabilidad después de un golpe (el modelo parpadea en _process)
	if invulnerable > 0.0:
		invulnerable -= delta

	# 7. Caída al vacío: se pierde una vida completa
	if global_position.y < ALTURA_VACIO and Juego.estado == Juego.Estado.JUGANDO:
		Sonido.reproducir("golpe")
		sacudir(0.4)
		Juego.perder_vida()
		_reaparecer()


func _saltar() -> void:
	velocity.y = VELOCIDAD_SALTO
	tiempo_buffer = 0.0
	tiempo_coyote = 0.0
	Sonido.reproducir("salto")


# ---------------- Disparo ----------------

## Dispara el arma actual. Regresa true si salió al menos una bala.
func disparar() -> bool:
	var arma := Juego.arma_actual
	if recargando > 0.0:
		return false
	if not Juego.gastar_bala():
		_espera_disparo = 0.3
		Sonido.reproducir("vacio", false)
		if Juego.reserva() > 0:
			_empezar_recarga()
		else:
			Juego.aviso.emit("Sin munición para: %s" % Armas.dato(arma, "nombre"))
		return false
	_espera_disparo = Armas.dato(arma, "cadencia")
	_encarar = 0.7
	modelo.rotation.y = pivote.rotation.y
	var manos := "1H" if Armas.dato(arma, "mano") == 1 else "2H"
	cuerpo.accion(manos + "_Ranged_Shoot", 2.0, 0.2)
	Sonido.reproducir(_sonido_arma(arma))

	# El rayo sale del centro de la cámara, empezando a la altura de Aurora
	var adelante := -camara.global_basis.z
	var origen := camara.global_position
	var hasta_jugador := (global_position + Vector3(0, 1.3, 0) - origen).dot(adelante)
	origen += adelante * maxf(hasta_jugador, 0.0)
	var dispersion: float = Armas.dato(arma, "disp_mira" if apuntando else "disp_cadera")
	var alcance: float = Armas.dato(arma, "alcance")
	var boca := _boca_del_arma()
	var acerto := false
	for i in int(Armas.dato(arma, "balas")):
		var dir := _dispersar(adelante, dispersion)
		var consulta := PhysicsRayQueryParameters3D.create(origen, origen + dir * alcance, CAPAS_DISPARO, [get_rid()])
		var golpe := get_world_3d().direct_space_state.intersect_ray(consulta)
		var fin: Vector3 = origen + dir * alcance
		if not golpe.is_empty():
			fin = golpe.position
			var objetivo: Object = golpe.collider
			if objetivo.has_method("recibir_dano") and not objetivo.is_in_group("jugador"):
				objetivo.recibir_dano(Armas.dato(arma, "dano"), global_position)
				Efectos.estallido(get_parent(), fin, Color(0.75, 0.4, 1.0), 8, 0.05)
				acerto = true
			else:
				Efectos.estallido(get_parent(), fin, Color(1.0, 0.85, 0.55), 5, 0.03)
		Efectos.traza(get_parent(), boca, fin)
	if acerto:
		Juego.impacto_confirmado.emit(false)
	# Destello del cañón y retroceso de la cámara
	_destello.global_position = boca
	_destello.light_energy = 3.0
	create_tween().tween_property(_destello, "light_energy", 0.0, 0.08)
	var patada := 0.012 + float(Armas.dato(arma, "dano")) * 0.004
	brazo.rotation.x = clamp(brazo.rotation.x + patada * (0.5 if apuntando else 1.0), deg_to_rad(-70), deg_to_rad(45))
	sacudir(0.03 + patada)
	return true


func _dispersar(dir: Vector3, grados: float) -> Vector3:
	if grados <= 0.0:
		return dir
	var lado := dir.cross(Vector3.UP).normalized()
	var arriba := lado.cross(dir).normalized()
	var angulo := randf() * TAU
	var radio := tan(deg_to_rad(grados)) * sqrt(randf())
	return (dir + (lado * cos(angulo) + arriba * sin(angulo)) * radio).normalized()


func _boca_del_arma() -> Vector3:
	var contenedor := arma_vista if primera_persona else sosten_arma
	var adelante := -camara.global_basis.z
	return contenedor.global_position + adelante * (0.45 if primera_persona else 0.35)


func _sonido_arma(arma: String) -> String:
	match arma:
		"escopeta":
			return "escopeta"
		"rifle", "subfusil":
			return "rifle"
		"francotirador", "revolver":
			return "francotirador"
	return "pistola"


func _empezar_recarga() -> void:
	var arma := Juego.arma_actual
	if recargando > 0.0 or Juego.cargador() >= int(Armas.dato(arma, "cargador")):
		return
	if Juego.reserva() <= 0:
		Juego.aviso.emit("No te queda %s" % Armas.MUNICIONES[Juego.tipo_municion()]["nombre"].to_lower())
		return
	recargando = Armas.dato(arma, "recarga")
	Juego.recargando.emit(recargando)
	var manos := "1H" if Armas.dato(arma, "mano") == 1 else "2H"
	var largo: float = cuerpo.anim.get_animation(manos + "_Ranged_Reload").length
	cuerpo.accion(manos + "_Ranged_Reload", largo / recargando)
	Sonido.reproducir("vacio", false)


## Sin balas en ningún cargador ni en la reserva: aparece una caja de la suerte cerca.
func _revisar_sin_municion(delta: float) -> void:
	if Juego.municion_total() > 0 or is_instance_valid(_caja_emergencia):
		_espera_caja = 1.2
		return
	_espera_caja -= delta
	if _espera_caja > 0.0:
		return
	_espera_caja = 1.2
	var adelante := -pivote.global_basis.z
	adelante.y = 0.0
	var espacio := get_world_3d().direct_space_state
	for distancia in [3.0, 2.0, 1.2, 0.0]:
		var punto: Vector3 = global_position + adelante.normalized() * distancia
		var consulta := PhysicsRayQueryParameters3D.create(punto + Vector3(0, 3, 0), punto + Vector3(0, -3, 0), 1)
		var golpe := espacio.intersect_ray(consulta)
		if not golpe.is_empty():
			_caja_emergencia = ESCENA_CAJA.instantiate()
			get_parent().add_child(_caja_emergencia)
			_caja_emergencia.global_position = golpe.position
			Juego.aviso.emit("¡Sin munición! Apareció una caja de la suerte")
			Sonido.reproducir("portal", false)
			return


# ---------------- Animación y cámara ----------------

func _animar(direccion: Vector3, delta: float) -> void:
	var manos := "1H" if Armas.dato(Juego.arma_actual, "mano") == 1 else "2H"
	if apuntando or _encarar > 0.0:
		modelo.rotation.y = lerp_angle(modelo.rotation.y, pivote.rotation.y, 20.0 * delta)
	elif direccion.length() > 0.1:
		modelo.rotation.y = lerp_angle(modelo.rotation.y, atan2(-direccion.x, -direccion.z), 12.0 * delta)
	var rapidez := Vector2(velocity.x, velocity.z).length()
	if not is_on_floor():
		cuerpo.reproducir("Jump_Idle", 1.0, 0.12)
	elif apuntando:
		cuerpo.reproducir(manos + "_Ranged_Aiming" if rapidez < 0.6 else "Walking_A")
	elif rapidez > 0.6:
		cuerpo.reproducir("Running_A", clampf(rapidez / VELOCIDAD, 0.6, 1.15))
	else:
		cuerpo.reproducir("Idle")


func _process(delta: float) -> void:
	# Cámara: tercera persona, apuntando o primera persona
	var fov_meta := FOV_NORMAL
	var meta := CAMARA_NORMAL
	if apuntando:
		meta = CAMARA_APUNTANDO
		fov_meta = Armas.dato(Juego.arma_actual, "zoom")
	if primera_persona:
		meta = Vector2.ZERO
		fov_meta = fov_meta + 5.0 if apuntando else 75.0
	var suave := clampf(12.0 * delta, 0.0, 1.0)
	brazo.spring_length = lerpf(brazo.spring_length, meta.x, suave)
	camara.fov = lerpf(camara.fov, fov_meta, suave)
	var hombro := lerpf(camara.h_offset - _sacudida_x, meta.y, suave)
	modelo.visible = not primera_persona and (invulnerable <= 0.0 or fmod(invulnerable, 0.2) > 0.1)
	arma_vista.visible = primera_persona
	arma_vista.position = Vector3(0.0 if apuntando else 0.22, -0.14 if apuntando else -0.2, -0.42)

	# Sacudida de la cámara; se reduce sola en unos instantes
	_sacudida_x = 0.0
	var vertical := 0.0
	if _sacudida > 0.0:
		_sacudida = move_toward(_sacudida, 0.0, 1.6 * delta)
		_sacudida_x = randf_range(-1.0, 1.0) * _sacudida
		vertical = randf_range(-1.0, 1.0) * _sacudida
	camara.h_offset = hombro + _sacudida_x
	_alto_camara = lerpf(_alto_camara, 0.35 if apuntando and not primera_persona else 0.0, suave)
	camara.v_offset = vertical + _alto_camara


## Lo llaman las Sombras, las espinas y los proyectiles de la Matriarca al tocar a Aurora.
func recibir_dano(cantidad: int, origen: Vector3) -> void:
	if invulnerable > 0.0 or Juego.estado != Juego.Estado.JUGANDO:
		return
	Sonido.reproducir("golpe")
	sacudir(0.25)
	invulnerable = TIEMPO_INVULNERABLE
	cuerpo.accion("Hit_A", 1.6)
	var empuje := global_position - origen
	empuje.y = 0.0
	empuje = empuje.normalized() * 7.0
	velocity = Vector3(empuje.x, 4.0, empuje.z)
	if Juego.recibir_dano(cantidad):
		_reaparecer()


func activar_punto_control(posicion: Vector3) -> void:
	punto_reaparicion = posicion


func _reaparecer() -> void:
	if Juego.vidas <= 0:
		return
	global_position = punto_reaparicion
	velocity = Vector3.ZERO
	invulnerable = TIEMPO_INVULNERABLE


func sacudir(fuerza: float) -> void:
	if Ajustes.sacudir_camara:
		_sacudida = maxf(_sacudida, fuerza)


## Al caer desde lo alto, el modelo se aplasta y levanta un poco de polvo.
func _aterrizar() -> void:
	var tween := create_tween()
	tween.tween_property(modelo, "scale", Vector3(1.18, 0.8, 1.18), 0.06)
	tween.tween_property(modelo, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Efectos.estallido(get_parent(), global_position + Vector3(0, 0.1, 0), Color(0.95, 0.9, 1.0), 10, 0.04)
	cuerpo.accion("Jump_Land", 1.8, 0.2)


## Celebración al derrotar a la Matriarca (la usa el Capítulo 3).
func celebrar() -> void:
	cuerpo.cancelar_accion()
	cuerpo.accion("Cheer", 1.0)
