extends Node
# Ajustes (Autoload): opciones que el jugador elige en el menú de Opciones
# (volumen, sensibilidad del mouse, pantalla completa y sacudida de cámara).
# Se aplican al instante y se guardan en user://ajustes.cfg.

const RUTA := "user://ajustes.cfg"

var volumen_musica := 0.8
var volumen_efectos := 0.9
var sensibilidad := 1.0  # multiplica la sensibilidad base del mouse
var pantalla_completa := false
var sacudir_camara := true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	cargar()
	aplicar()


func aplicar() -> void:
	_aplicar_volumen("Musica", volumen_musica)
	_aplicar_volumen("Efectos", volumen_efectos)
	if DisplayServer.get_name() == "headless":
		return
	var modo := DisplayServer.WINDOW_MODE_FULLSCREEN if pantalla_completa else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != modo:
		DisplayServer.window_set_mode(modo)


func _aplicar_volumen(bus: String, valor: float) -> void:
	var indice := AudioServer.get_bus_index(bus)
	AudioServer.set_bus_volume_db(indice, linear_to_db(maxf(valor, 0.0001)))
	AudioServer.set_bus_mute(indice, valor <= 0.0)


func guardar() -> void:
	var config := ConfigFile.new()
	config.set_value("audio", "musica", volumen_musica)
	config.set_value("audio", "efectos", volumen_efectos)
	config.set_value("control", "sensibilidad", sensibilidad)
	config.set_value("video", "pantalla_completa", pantalla_completa)
	config.set_value("video", "sacudir_camara", sacudir_camara)
	config.save(RUTA)


func cargar() -> void:
	var config := ConfigFile.new()
	if config.load(RUTA) != OK:
		return
	volumen_musica = config.get_value("audio", "musica", volumen_musica)
	volumen_efectos = config.get_value("audio", "efectos", volumen_efectos)
	sensibilidad = config.get_value("control", "sensibilidad", sensibilidad)
	pantalla_completa = config.get_value("video", "pantalla_completa", pantalla_completa)
	sacudir_camara = config.get_value("video", "sacudir_camara", sacudir_camara)
