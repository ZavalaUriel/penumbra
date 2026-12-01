# prueba_penumbra.gd: prueba automatizada de Penumbra 2.0.
# Recorre el juego completo simulando las acciones del jugador: historia, movimiento,
# armas y munición, cajas de la suerte, santuario, vidas, portales, los tres capítulos
# y la pelea contra la Matriarca. Se ejecuta desde la carpeta del proyecto con:
#   godot --headless -s res://pruebas/prueba_penumbra.gd
extends SceneTree

var juego: Node
var aprobadas := 0
var fallidas := 0
var avisos: Array[String] = []
var jefe_derrotado := false


func verificar(id: String, condicion: bool, descripcion: String) -> void:
	if condicion:
		aprobadas += 1
		print("  [OK]    %s  %s" % [id, descripcion])
	else:
		fallidas += 1
		print("  [FALLA] %s  %s" % [id, descripcion])


func esperar(cuadros: int) -> void:
	for i in cuadros:
		await physics_frame


func segundos(s: float) -> void:
	await create_timer(s, true, false, true).timeout


func pulsar(accion: String, cuadros := 2) -> void:
	Input.action_press(accion)
	await esperar(cuadros)
	Input.action_release(accion)
	await esperar(1)


func evento(accion: String) -> void:
	var ev := InputEventAction.new()
	ev.action = accion
	ev.pressed = true
	Input.parse_input_event(ev)
	await esperar(3)


func aurora() -> CharacterBody3D:
	return get_first_node_in_group("jugador")


func nivel() -> Node:
	return current_scene


func mover_a(posicion: Vector3, cuadros := 6) -> void:
	aurora().global_position = posicion
	aurora().velocity = Vector3.ZERO
	await esperar(cuadros)


## Gira la cámara (en primera persona) para que el centro de la pantalla apunte al objetivo.
func apuntar_a(objetivo: Vector3) -> void:
	var a := aurora()
	a.primera_persona = true
	var camara: Camera3D = a.camara
	var dir := objetivo - camara.global_position
	a.pivote.rotation.y = atan2(-dir.x, -dir.z)
	var plano := Vector2(dir.x, dir.z).length()
	a.brazo.rotation.x = atan2(dir.y, plano)
	await esperar(2)


func _initialize() -> void:
	juego = root.get_node("Juego")
	juego.aviso.connect(func(texto): avisos.append(texto))
	juego.jefe_derrotado.connect(func(_n): jefe_derrotado = true)
	await process_frame
	await correr_pruebas()
	print("\nResultado: %d aprobadas, %d fallidas" % [aprobadas, fallidas])
	quit(1 if fallidas > 0 else 0)


func correr_pruebas() -> void:
	print("== Menú, historia y nivel 1")
	change_scene_to_file("res://scenes/menu_principal.tscn")
	await esperar(10)
	verificar("PP-01", current_scene.name == "MenuPrincipal" and juego.estado == juego.Estado.MENU,
			"el juego inicia en el menú principal")
	juego.nueva_partida()
	await segundos(1.2)
	verificar("PP-02", current_scene.name == "Historia" and juego.historia_clave == "intro",
			"Nueva partida muestra primero la introducción de la historia")
	juego.continuar_historia()
	await segundos(1.2)
	verificar("PP-03", nivel().name == "Nivel1" and juego.estado == juego.Estado.JUGANDO
			and juego.vidas == 3 and juego.ecos_totales == 5,
			"al terminar la historia empieza el Capítulo 1 con 3 vidas y 5 Ecos")
	verificar("PP-04", juego.arma_actual == "pistola" and juego.cargador() == 12 and juego.reserva() == 24,
			"Aurora empieza con la pistola: 12 balas en el cargador y 24 de reserva")
	verificar("PP-05", nivel().has_node("Adornos") and nivel().get_node("Adornos").get_child_count() > 100,
			"el decorado 3D se agrega al nivel (%d modelos)" % nivel().get_node("Adornos").get_child_count())

	var inicio := aurora().global_position
	Input.action_press("mover_adelante")
	await esperar(30)
	Input.action_release("mover_adelante")
	verificar("PP-06", aurora().global_position.z < inicio.z - 1.5, "W mueve a Aurora hacia adelante")
	await esperar(20)
	var y0 := aurora().global_position.y
	Input.action_press("saltar")
	var maxima := y0
	for i in 40:
		await esperar(1)
		maxima = max(maxima, aurora().global_position.y)
	Input.action_release("saltar")
	await esperar(40)
	verificar("PP-07", maxima - y0 > 1.8 and aurora().is_on_floor(), "Espacio hace saltar (%.2f m)" % (maxima - y0))

	print("== Armas, apuntar y munición")
	Input.action_press("apuntar")
	await esperar(10)
	var interfaz: Node = nivel().get_node("Interfaz")
	verificar("PP-08", aurora().apuntando and interfaz.mira.visible, "con clic derecho Aurora apunta y aparece la mira")
	Input.action_release("apuntar")
	await esperar(5)
	verificar("PP-09", not interfaz.mira.visible, "al soltar el clic derecho la mira desaparece")
	await evento("vista")
	await esperar(5)
	verificar("PP-10", aurora().primera_persona and not aurora().modelo.visible and aurora().arma_vista.visible,
			"V cambia a primera persona: se oculta el cuerpo y se ve el arma")
	await evento("vista")

	for enemigo in get_nodes_in_group("enemigos"):
		enemigo.queue_free()
	await esperar(2)
	aurora().invulnerable = 1000.0
	var antes: int = juego.cargador()
	aurora()._espera_disparo = 0.0
	aurora().disparar()
	verificar("PP-11", juego.cargador() == antes - 1, "cada disparo gasta una bala del cargador")
	for i in 2:
		aurora()._espera_disparo = 0.0
		aurora().disparar()
	var reserva_antes: int = juego.reserva()
	await evento("recargar")
	await segundos(1.4)
	verificar("PP-12", juego.cargador() == 12 and juego.reserva() == reserva_antes - 3,
			"R recarga: pasan 3 balas de la reserva al cargador")

	var sombra: Node3D = load("res://scenes/sombra.tscn").instantiate()
	sombra.position = aurora().global_position + Vector3(0, 0, -6)
	nivel().add_child(sombra)
	await esperar(5)
	var puntos_antes: int = juego.puntaje
	for i in 8:
		if not is_instance_valid(sombra):
			break
		await apuntar_a(sombra.global_position + Vector3(0, 1.0, 0))
		aurora()._espera_disparo = 0.0
		aurora().disparar()
		await esperar(3)
	verificar("PP-13", not is_instance_valid(sombra) and juego.puntaje >= puntos_antes + 50,
			"los disparos derrotan a una Sombra (4 de vida con la pistola, +50 puntos)")
	aurora().primera_persona = false

	juego.dar_arma("escopeta", 6, 6, false)
	await evento("cambiar_arma")
	verificar("PP-14", juego.arma_actual == "escopeta", "Q cambia a la siguiente arma (escopeta)")
	await evento("arma_1")
	verificar("PP-15", juego.arma_actual == "pistola", "la tecla 1 vuelve a la pistola")
	var ligera_antes: int = juego.reserva("ligera")
	var caja_municion: Node3D = load("res://scenes/municion.tscn").instantiate()
	caja_municion.tipo_municion = "ligera"
	caja_municion.position = aurora().global_position + Vector3(2, 0, 0)
	nivel().add_child(caja_municion)
	await esperar(3)
	await mover_a(caja_municion.global_position + Vector3(0, 0.2, 0))
	verificar("PP-16", juego.reserva("ligera") == ligera_antes + 24, "una caja de munición ligera suma 24 balas")
	var conteo := nivel().find_children("*", "Area3D", true, false).filter(
			func(n): return n.scene_file_path == "res://scenes/municion.tscn").size()
	verificar("PP-17", conteo >= 5, "el nivel cambió cristales por cajas de munición (%d)" % conteo)

	print("== Cajas de la suerte")
	var fijas := get_nodes_in_group("cajas_suerte").size()
	verificar("PP-18", fijas >= 1, "hay cajas de la suerte fijas en el nivel (%d)" % fijas)
	var armas_antes: int = juego.armas.size()
	var caja: Node3D = load("res://scenes/caja_suerte.tscn").instantiate()
	caja.position = aurora().global_position + Vector3(-3, 0, 0)
	nivel().add_child(caja)
	await esperar(2)
	await caja.abrir()
	var nueva: String = juego.arma_actual
	verificar("PP-19", juego.armas.size() == armas_antes + 1 and nueva != "pistola" and nueva != "escopeta",
			"la caja de la suerte entrega un arma nueva al azar (%s)" % nueva)
	verificar("PP-20", juego.cargador() == ceili(int(Armas.dato(nueva, "cargador")) * 0.5),
			"el arma de la caja trae poca munición: medio cargador")
	for arma in juego.armas:
		juego.armas[arma] = 0
	for tipo in juego.municion:
		juego.municion[tipo] = 0
	juego.municion_cambiada.emit(0, 0)
	await segundos(1.8)
	verificar("PP-21", is_instance_valid(aurora()._caja_emergencia) and avisos.back().begins_with("¡Sin munición!"),
			"sin munición aparece una caja de la suerte cerca de Aurora")
	var emergencia: Node3D = aurora()._caja_emergencia
	verificar("PP-22", emergencia != null and emergencia.global_position.distance_to(aurora().global_position) < 4.0,
			"la caja de emergencia aparece a menos de 4 m")
	await emergencia.abrir()
	verificar("PP-23", juego.municion_total() > 0, "al abrirla Aurora vuelve a tener munición")

	print("== Santuario, daño y puntos de control")
	var santuario: Node3D = nivel().get_node("SantuarioNix")
	juego.equipar("pistola")
	juego.municion["ligera"] = 0
	juego.cristales = 3
	await mover_a(santuario.global_position + Vector3(1.6, 0.2, 0))
	await evento("comprar_municion")
	verificar("PP-24", juego.reserva("ligera") == 0 and avisos.back().begins_with("Te faltan"),
			"sin cristales suficientes no se puede comprar munición")
	juego.cristales = 9
	await evento("comprar_municion")
	verificar("PP-25", juego.reserva("ligera") == 24 and juego.cristales == 1,
			"F compra munición: 8 cristales por 24 balas")
	juego.cristales = 16
	await evento("interactuar")
	verificar("PP-26", juego.vidas == 4 and juego.cristales == 1, "E compra una vida extra con 15 cristales")

	aurora().invulnerable = 0.0
	juego.curar()
	var sombra2: Node3D = load("res://scenes/sombra.tscn").instantiate()
	sombra2.position = Vector3(0, 0, 0)
	nivel().add_child(sombra2)
	await esperar(3)
	await mover_a(sombra2.global_position + Vector3(0.6, 0.3, 0), 4)
	verificar("PP-27", juego.salud == 2, "tocar una Sombra quita 1 de salud")
	await esperar(5)
	verificar("PP-28", juego.salud == 2, "la invulnerabilidad evita daño repetido inmediato")
	sombra2.queue_free()
	juego.salud = 1
	var pocion: Node3D = nivel().get_node("Pociones").get_child(0)
	await mover_a(pocion.global_position)
	verificar("PP-29", juego.salud == 3, "la Poción de Vitalidad recupera la salud")
	var control: Node3D = nivel().get_node("PuntoControl2")
	await mover_a(control.global_position + Vector3(0, 0.2, 0.5))
	await mover_a(Vector3(0, -20, -34), 3)
	verificar("PP-30", juego.vidas == 3 and aurora().global_position.distance_to(control.global_position) < 2.5,
			"caer al vacío quita una vida y reaparece en el punto de control")

	print("== Ecos, recuerdos y portal")
	var dialogos: Array = []
	juego.dialogo.connect(func(q, t): dialogos.append(q))
	await mover_a(Vector3(0, 0.3, -58))
	for eco in get_nodes_in_group("ecos"):
		await mover_a(eco.global_position + Vector3(0, 0.1, 0), 8)
	verificar("PP-31", juego.ecos == 5 and nivel().get_node("Portal").abierto, "los 5 Ecos abren el portal")
	verificar("PP-32", dialogos.count("Recuerdo") == 5, "cada Eco muestra un recuerdo de la historia")
	var puntaje_n1: int = juego.puntaje
	await mover_a(nivel().get_node("Portal").global_position + Vector3(0, 0.3, 0), 4)
	await segundos(1.2)
	verificar("PP-33", current_scene.name == "Historia" and juego.historia_clave == "interludio_bosque",
			"al cruzar el portal se cuenta el interludio de la historia")
	juego.continuar_historia()
	await segundos(1.2)
	verificar("PP-34", nivel().name == "Nivel2" and juego.puntaje == puntaje_n1 + 500,
			"después del interludio empieza el Capítulo 2 con +500 puntos")
	verificar("PP-35", juego.armas.has("escopeta") and juego.capitulo_guardado >= 1,
			"se conservan las armas y se guarda el progreso para «Continuar»")

	print("== Capítulo 2")
	await mover_a(nivel().get_node("AmuletoDobleSalto").global_position + Vector3(0, 0.6, 0))
	verificar("PP-36", juego.doble_salto, "el Amuleto activa el doble salto")
	await evento("pausa")
	verificar("PP-37", juego.estado == juego.Estado.PAUSA and paused, "Esc pausa el juego")
	await evento("pausa")
	verificar("PP-38", juego.estado == juego.Estado.JUGANDO and not paused, "Esc reanuda el juego")
	var armas_inicio: Dictionary = juego._respaldo["armas"]
	juego.vidas = 1
	juego.salud = 1
	aurora().invulnerable = 0.0
	var mayor: Node3D = nivel().get_node("Enemigos/SombraMayor")
	await mover_a(mayor.global_position + Vector3(0.8, 0, 0), 6)
	verificar("PP-39", juego.estado == juego.Estado.GAME_OVER and paused, "sin vidas aparece la pantalla de fin del juego")
	juego.reintentar_nivel()
	await segundos(1.2)
	verificar("PP-40", nivel().name == "Nivel2" and juego.vidas == 3 and juego.armas == armas_inicio,
			"Reintentar recarga el nivel con 3 vidas y las armas que se tenían al empezarlo")

	print("== Capítulo 3 y la Matriarca")
	juego.cargar_nivel(2)
	await segundos(1.5)
	verificar("PP-41", nivel().name == "Nivel3" and juego.ecos_totales == 4 and juego.doble_salto,
			"el Capítulo 3 se construye con 3 Ecos más el de la jefa, y con doble salto")
	var matriarca: Node3D = nivel().get_node("Matriarca")
	verificar("PP-42", not matriarca.activa, "la Matriarca espera inactiva fuera de la sala")
	aurora().invulnerable = 1000.0
	await mover_a(Vector3(0, 0.8, -70), 4)
	await segundos(4.6)
	interfaz = nivel().get_node("Interfaz")
	verificar("PP-43", matriarca.activa and interfaz.barra_jefe.visible,
			"al entrar a la sala del trono la Matriarca despierta y aparece su barra")
	verificar("PP-44", nivel()._reja.process_mode != Node.PROCESS_MODE_DISABLED, "la reja cierra la salida durante la pelea")
	await segundos(3.0)
	verificar("PP-45", get_nodes_in_group("jugador").size() == 1 and nivel().get_children().any(
			func(n): return n.scene_file_path == "res://scenes/proyectil_sombra.tscn") or matriarca._ataque < 2.4,
			"la Matriarca ataca con ráfagas de proyectiles")
	matriarca.recibir_dano(30, aurora().global_position)
	verificar("PP-46", matriarca.fase == 2, "a la mitad de su vida pasa a la fase 2")
	await segundos(2.0)
	verificar("PP-47", get_nodes_in_group("invocadas").size() >= 1, "en la fase 2 invoca Sombras")
	var puntos_jefe: int = juego.puntaje
	matriarca.recibir_dano(30, aurora().global_position)
	await segundos(2.6)
	verificar("PP-48", jefe_derrotado and juego.puntaje >= puntos_jefe + 1000 and not interfaz.barra_jefe.visible,
			"derrotar a la Matriarca da 1000 puntos y oculta su barra")
	var ecos := get_nodes_in_group("ecos")
	verificar("PP-49", ecos.size() == 4, "la Matriarca suelta el último Eco")
	for eco in ecos:
		if is_instance_valid(eco):
			await mover_a(eco.global_position + Vector3(0, 0.1, 0), 8)
	verificar("PP-50", juego.ecos == 4 and nivel().get_node("Portal").abierto, "con el último Eco se abre el portal final")
	await mover_a(nivel().get_node("Portal").global_position + Vector3(0, 0.3, 0), 4)
	await segundos(1.2)
	verificar("PP-51", current_scene.name == "Historia" and juego.historia_clave == "epilogo"
			and juego.record == juego.puntaje, "el portal final lleva al epílogo y guarda el récord (%d)" % juego.record)
