extends Node
# Juego (Autoload): administra el estado de la partida, el puntaje, la salud,
# las vidas, los cristales, los Ecos del nivel, el récord y el cambio de niveles.
# Los demás nodos se comunican con él mediante funciones y señales.
# Versión 2.0 (Penumbra): armas de fuego con cargador y munición de reserva por tipo,
# recarga, cajas de munición y cajas de la suerte.
# Tres capítulos con escenas de historia entre ellos (introducción,
# interludios y epílogo), progreso guardado para «Continuar» y la jefa final.

enum Estado { MENU, JUGANDO, PAUSA, GAME_OVER, VICTORIA }

signal estado_cambiado(nuevo: Estado)
signal puntaje_cambiado(puntaje: int)
signal salud_cambiada(salud: int)
signal vidas_cambiadas(vidas: int)
signal cristales_cambiados(cristales: int)
signal ecos_cambiados(recolectados: int, total: int)
signal todos_los_ecos
signal nivel_iniciado(nombre: String)
signal jugador_herido
signal aviso(texto: String)
signal dialogo(quien: String, texto: String)
signal interaccion(texto: String)  # texto vacío = ocultar el mensaje
signal jefe_actualizado(nombre: String, salud: int, maxima: int)
signal jefe_oculto
signal jefe_derrotado(nombre: String)
signal arma_cambiada(arma: String)
signal municion_cambiada(cargador: int, reserva: int)
signal apuntando_cambiado(apuntando: bool)
signal impacto_confirmado(critico: bool)
signal recargando(segundos: float)

# Se lee de Configuración del proyecto > Aplicación > Config > Versión, así coincide con la versión exportada
var VERSION: String = ProjectSettings.get_setting("application/config/version")

const SALUD_MAXIMA := 3
const VIDAS_INICIALES := 3
const VIDAS_MAXIMAS := 9
const PRECIO_VIDA := 15
const PRECIO_MUNICION := 8
const PUNTOS_CRISTAL := 10
const PUNTOS_ECO := 100
const PUNTOS_NIVEL := 500
const NIVELES := ["res://scenes/nivel_1.tscn", "res://scenes/nivel_2.tscn", "res://scenes/nivel_3.tscn"]
# Escena de historia que se muestra antes de cada capítulo (y el epílogo al final)
const HISTORIA_ANTES := ["intro", "interludio_bosque", "interludio_corazon"]
const ESCENA_MENU := "res://scenes/menu_principal.tscn"
const ESCENA_HISTORIA := "res://scenes/historia.tscn"
const RUTA_RECORD := "user://record.cfg"
const RUTA_PROGRESO := "user://progreso.cfg"

var estado: Estado = Estado.MENU
var puntaje := 0
var salud := SALUD_MAXIMA
var vidas := VIDAS_INICIALES
var cristales := 0
var ecos := 0
var ecos_totales := 0
var nivel_actual := 0
var doble_salto := false
var record := 0
var nuevo_record := false
var tiempo := 0.0
var sombras_derrotadas := 0
# Inventario de armas: balas en el cargador de cada arma, y reserva por tipo de munición
var armas := {}
var municion := {}
var arma_actual := "pistola"
var capitulo_guardado := 0  # último capítulo alcanzado, para «Continuar»
var tactil := false  # true en teléfonos y tabletas: los textos muestran los botones en pantalla
var historia_clave := ""  # qué historia muestra la escena de historia
var _tras_historia := -1  # nivel que se carga al terminar la historia (-1 = menú)

var _respaldo := {}  # datos al entrar al nivel, para poder reintentarlo
var _fundido: ColorRect
var _cambiando := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_cargar_record()
	_cargar_progreso()
	tactil = ControlesTactiles.disponible()
	# Capa negra para las transiciones entre escenas
	var capa := CanvasLayer.new()
	capa.layer = 100
	add_child(capa)
	_fundido = ColorRect.new()
	_fundido.color = Color.BLACK
	_fundido.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fundido.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fundido.modulate.a = 0.0
	capa.add_child(_fundido)


func _process(delta: float) -> void:
	if estado == Estado.JUGANDO:
		tiempo += delta


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pausa"):
		if estado == Estado.JUGANDO:
			cambiar_estado(Estado.PAUSA)
		elif estado == Estado.PAUSA:
			cambiar_estado(Estado.JUGANDO)


func cambiar_estado(nuevo: Estado) -> void:
	estado = nuevo
	get_tree().paused = nuevo in [Estado.PAUSA, Estado.GAME_OVER, Estado.VICTORIA]
	if nuevo == Estado.JUGANDO:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	estado_cambiado.emit(nuevo)


# ---------------- Partida y niveles ----------------

func nueva_partida() -> void:
	puntaje = 0
	vidas = VIDAS_INICIALES
	cristales = 0
	doble_salto = false
	tiempo = 0.0
	sombras_derrotadas = 0
	nuevo_record = false
	_armas_iniciales()
	mostrar_historia(HISTORIA_ANTES[0], 0)


## Empieza desde el último capítulo alcanzado, con vidas y puntaje nuevos.
func continuar_partida() -> void:
	puntaje = 0
	vidas = VIDAS_INICIALES
	cristales = 0
	tiempo = 0.0
	sombras_derrotadas = 0
	nuevo_record = false
	doble_salto = capitulo_guardado >= 2  # el amuleto se obtiene en el Capítulo 2
	_armas_iniciales()
	if capitulo_guardado >= 1:
		dar_arma("escopeta", 6, 6, false)
	if capitulo_guardado >= 2:
		dar_arma("subfusil", 30, 30, false)
	cargar_nivel(capitulo_guardado)


## Muestra una escena de historia; al terminar se carga el nivel indicado.
func mostrar_historia(clave: String, nivel_siguiente: int) -> void:
	historia_clave = clave
	_tras_historia = nivel_siguiente
	cambiar_estado(Estado.MENU)
	_cambiar_escena(ESCENA_HISTORIA)


## La llama la escena de historia cuando el jugador termina de leerla o la salta.
func continuar_historia() -> void:
	if _tras_historia >= 0:
		cargar_nivel(_tras_historia)
	else:
		ir_al_menu()


func cargar_nivel(indice: int) -> void:
	nivel_actual = indice
	if indice > capitulo_guardado:
		capitulo_guardado = indice
		_guardar_progreso()
	_respaldo = {"puntaje": puntaje, "cristales": cristales, "doble_salto": doble_salto,
			"sombras": sombras_derrotadas, "armas": armas.duplicate(), "municion": municion.duplicate(),
			"arma": arma_actual}
	_cambiar_escena(NIVELES[indice])


func reintentar_nivel() -> void:
	puntaje = _respaldo.get("puntaje", 0)
	cristales = _respaldo.get("cristales", 0)
	doble_salto = _respaldo.get("doble_salto", false)
	sombras_derrotadas = _respaldo.get("sombras", 0)
	armas = _respaldo.get("armas", {"pistola": 12}).duplicate()
	municion = _respaldo.get("municion", {"ligera": 24}).duplicate()
	arma_actual = _respaldo.get("arma", "pistola")
	vidas = VIDAS_INICIALES
	cargar_nivel(nivel_actual)


func ir_al_menu() -> void:
	_cambiar_escena(ESCENA_MENU)


## Lo llama cada nivel al cargarse (nivel.gd).
func iniciar_nivel(nombre: String, total_ecos: int) -> void:
	salud = SALUD_MAXIMA
	ecos = 0
	ecos_totales = total_ecos
	cambiar_estado(Estado.JUGANDO)
	puntaje_cambiado.emit(puntaje)
	salud_cambiada.emit(salud)
	vidas_cambiadas.emit(vidas)
	cristales_cambiados.emit(cristales)
	ecos_cambiados.emit(ecos, ecos_totales)
	nivel_iniciado.emit(nombre)
	if armas.is_empty():
		_armas_iniciales()
	arma_cambiada.emit(arma_actual)
	_avisar_municion()


func nivel_completado() -> void:
	agregar_puntos(PUNTOS_NIVEL)
	if nivel_actual + 1 < NIVELES.size():
		mostrar_historia(HISTORIA_ANTES[nivel_actual + 1], nivel_actual + 1)
	else:
		_guardar_record()
		mostrar_historia("epilogo", -1)


func _cambiar_escena(ruta: String) -> void:
	if _cambiando:
		return
	_cambiando = true
	Engine.time_scale = 1.0
	get_tree().paused = true
	var tween := create_tween()
	tween.tween_property(_fundido, "modulate:a", 1.0, 0.35)
	await tween.finished
	get_tree().change_scene_to_file(ruta)
	await get_tree().process_frame
	await get_tree().process_frame
	if ruta in [ESCENA_MENU, ESCENA_HISTORIA]:
		cambiar_estado(Estado.MENU)
	tween = create_tween()
	tween.tween_property(_fundido, "modulate:a", 0.0, 0.35)
	_cambiando = false


# ---------------- Puntaje y objetos ----------------

func agregar_puntos(cantidad: int) -> void:
	puntaje += cantidad
	puntaje_cambiado.emit(puntaje)


func agregar_cristales(cantidad: int) -> void:
	cristales += cantidad
	cristales_cambiados.emit(cristales)
	agregar_puntos(PUNTOS_CRISTAL * cantidad)


func recolectar_eco() -> void:
	ecos += 1
	ecos_cambiados.emit(ecos, ecos_totales)
	agregar_puntos(PUNTOS_ECO)
	if ecos == ecos_totales:
		todos_los_ecos.emit()
		aviso.emit("¡Reuniste todos los Ecos! El portal se ha abierto")
	else:
		aviso.emit("Eco recuperado (%d / %d)" % [ecos, ecos_totales])


func sombra_derrotada(puntos: int) -> void:
	sombras_derrotadas += 1
	agregar_puntos(puntos)
	congelar_impacto(0.07)


## Detiene el juego un instante al asestar un golpe fuerte ("hit stop"),
## para que el impacto se sienta. Usa tiempo real, no el tiempo del juego.
func congelar_impacto(duracion: float) -> void:
	if Engine.time_scale < 1.0:
		return
	Engine.time_scale = 0.05
	await get_tree().create_timer(duracion, true, false, true).timeout
	Engine.time_scale = 1.0


# ---------------- Textos según el dispositivo ----------------

# En pantalla táctil, las indicaciones de teclado se cambian por los botones en pantalla
const TEXTOS_TACTILES := [
	["¡salta con Espacio! Si mantienes la tecla, saltarás más alto.", "¡toca «Saltar»! Si lo mantienes presionado, saltarás más alto."],
	["Apunta con el clic derecho y dispara con el izquierdo.", "Toca «Apuntar» para ver la mira y luego «Disparar»."],
	["recarga con R", "recarga con el botón «Recargar»"],
	["una vida extra (E) y con 8, munición (F)", "una vida extra («Usar») y con 8, munición («Munición»)"],
	["Presiona Espacio otra vez en el aire.", "Toca «Saltar» otra vez en el aire."],
	["[E]", "[Usar]"],
	["[F]", "[Munición]"],
]


## Cambia las indicaciones de teclado por las de los botones táctiles cuando hace falta.
func texto_controles(texto: String) -> String:
	if not tactil:
		return texto
	for par in TEXTOS_TACTILES:
		texto = texto.replace(par[0], par[1])
	return texto


# ---------------- Armas y munición ----------------

func _armas_iniciales() -> void:
	armas = {"pistola": 12}
	municion = {"ligera": 24}
	arma_actual = "pistola"


func tipo_municion(arma := "") -> String:
	return Armas.dato(arma if arma != "" else arma_actual, "municion")


func cargador() -> int:
	return armas.get(arma_actual, 0)


func reserva(tipo := "") -> int:
	return municion.get(tipo if tipo != "" else tipo_municion(), 0)


## Todas las balas que quedan: en los cargadores y en la reserva de cada tipo.
func municion_total() -> int:
	var total := 0
	for arma in armas:
		total += armas[arma]
	for tipo in municion:
		total += municion[tipo]
	return total


func _avisar_municion() -> void:
	municion_cambiada.emit(cargador(), reserva())


## Entrega un arma con algunas balas. Si ya se tenía, solo suma la munición.
func dar_arma(arma: String, balas_cargador: int, balas_reserva: int, equipar_ahora := true) -> void:
	var tipo := tipo_municion(arma)
	if armas.has(arma):
		armas[arma] = mini(armas[arma] + balas_cargador, Armas.dato(arma, "cargador"))
	else:
		armas[arma] = mini(balas_cargador, Armas.dato(arma, "cargador"))
	municion[tipo] = mini(municion.get(tipo, 0) + balas_reserva, Armas.MUNICIONES[tipo]["max"])
	if equipar_ahora:
		equipar(arma)
	else:
		_avisar_municion()


func equipar(arma: String) -> void:
	if not armas.has(arma):
		return
	arma_actual = arma
	arma_cambiada.emit(arma)
	_avisar_municion()


## Cambia a la siguiente (1) o anterior (-1) arma que se tenga.
func siguiente_arma(direccion := 1) -> void:
	var propias: Array = Armas.ORDEN.filter(func(a): return armas.has(a))
	if propias.size() < 2:
		return
	var i := propias.find(arma_actual)
	equipar(propias[(i + direccion + propias.size()) % propias.size()])


## Gasta una bala del cargador. Regresa false si está vacío.
func gastar_bala() -> bool:
	if cargador() <= 0:
		return false
	armas[arma_actual] -= 1
	_avisar_municion()
	return true


## Pasa balas de la reserva al cargador. Regresa cuántas se cargaron.
func recargar() -> int:
	var faltan: int = Armas.dato(arma_actual, "cargador") - cargador()
	var tipo := tipo_municion()
	var cargadas := mini(faltan, reserva(tipo))
	if cargadas <= 0:
		return 0
	armas[arma_actual] += cargadas
	municion[tipo] -= cargadas
	_avisar_municion()
	return cargadas


## Suma munición de un tipo hasta su máximo. Regresa cuántas balas se tomaron.
func agregar_municion(tipo: String, cantidad: int) -> int:
	var antes: int = municion.get(tipo, 0)
	municion[tipo] = mini(antes + cantidad, Armas.MUNICIONES[tipo]["max"])
	_avisar_municion()
	return municion[tipo] - antes


## Tipo de munición que más le sirve al jugador: el de un arma que tenga y esté más vacío.
func municion_mas_necesaria() -> String:
	var mejor := tipo_municion()
	var menor := 1.0
	for arma in armas:
		var tipo := tipo_municion(arma)
		var lleno: float = float(municion.get(tipo, 0)) / float(Armas.MUNICIONES[tipo]["max"])
		if lleno < menor:
			menor = lleno
			mejor = tipo
	return mejor


# ---------------- Salud y vidas (oportunidades) ----------------

## Resta salud al jugador. Regresa true si con este golpe se perdió una vida.
func recibir_dano(cantidad: int) -> bool:
	salud = max(salud - cantidad, 0)
	salud_cambiada.emit(salud)
	jugador_herido.emit()
	if salud == 0:
		perder_vida()
		return true
	return false


func perder_vida() -> void:
	vidas -= 1
	vidas_cambiadas.emit(vidas)
	salud = SALUD_MAXIMA
	salud_cambiada.emit(salud)
	if vidas <= 0:
		_guardar_record()
		cambiar_estado(Estado.GAME_OVER)
	else:
		aviso.emit("Perdiste una vida")


## Poción de Vitalidad: recupera la salud. Regresa false si ya estaba completa.
func curar() -> bool:
	if salud >= SALUD_MAXIMA:
		return false
	salud = SALUD_MAXIMA
	salud_cambiada.emit(salud)
	return true


# ---------------- Transacción: Santuario de Nix ----------------

## Cambia cristales por una vida extra. Valida, descuenta y entrega.
func comprar_vida() -> bool:
	if vidas >= VIDAS_MAXIMAS:
		aviso.emit("Ya tienes el máximo de vidas")
		return false
	if cristales < PRECIO_VIDA:
		var faltan := PRECIO_VIDA - cristales
		var verbo := "Te falta" if faltan == 1 else "Te faltan"
		aviso.emit("%s %s" % [verbo, _texto_cristales(faltan)])
		return false
	cristales -= PRECIO_VIDA
	vidas += 1
	cristales_cambiados.emit(cristales)
	vidas_cambiadas.emit(vidas)
	var verbo := "Te queda" if cristales == 1 else "Te quedan"
	aviso.emit("¡Vida extra! %s %s" % [verbo, _texto_cristales(cristales)])
	return true


## Segunda transacción del santuario: cristales por una caja de la munición del arma actual.
func comprar_municion() -> bool:
	var tipo := tipo_municion()
	if reserva(tipo) >= Armas.MUNICIONES[tipo]["max"]:
		aviso.emit("Tu reserva de %s está llena" % Armas.MUNICIONES[tipo]["nombre"].to_lower())
		return false
	if cristales < PRECIO_MUNICION:
		var faltan := PRECIO_MUNICION - cristales
		aviso.emit("%s %s" % ["Te falta" if faltan == 1 else "Te faltan", _texto_cristales(faltan)])
		return false
	cristales -= PRECIO_MUNICION
	cristales_cambiados.emit(cristales)
	var tomadas := agregar_municion(tipo, Armas.MUNICIONES[tipo]["caja"])
	aviso.emit("+%d de %s" % [tomadas, Armas.MUNICIONES[tipo]["nombre"].to_lower()])
	return true


func _texto_cristales(cantidad: int) -> String:
	return "1 cristal" if cantidad == 1 else "%d cristales" % cantidad


# ---------------- Récord ----------------

func _guardar_record() -> void:
	if puntaje <= record:
		return
	record = puntaje
	nuevo_record = true
	var config := ConfigFile.new()
	config.set_value("partida", "record", record)
	config.save(RUTA_RECORD)


func _guardar_progreso() -> void:
	var config := ConfigFile.new()
	config.set_value("partida", "capitulo", capitulo_guardado)
	config.save(RUTA_PROGRESO)


func _cargar_progreso() -> void:
	var config := ConfigFile.new()
	if config.load(RUTA_PROGRESO) == OK:
		capitulo_guardado = config.get_value("partida", "capitulo", 0)


func _cargar_record() -> void:
	var config := ConfigFile.new()
	if config.load(RUTA_RECORD) == OK:
		record = config.get_value("partida", "record", 0)
