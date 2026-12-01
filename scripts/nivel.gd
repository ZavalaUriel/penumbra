extends Node3D
# Script raíz de cada nivel: lo registra en el Juego, cuenta sus Fragmentos de Eco,
# inicia la música y lanza el diálogo de entrada.
# Versión 1.1: aplica el decorado 3D del nivel y reparte entre los Ecos los
# recuerdos que Aurora recupera al tomarlos (la historia se cuenta mientras se juega).
# Penumbra 2.0: uno de cada tres cristales se cambia por una caja de munición y se
# colocan cajas de la suerte junto al santuario y al último punto de control.

const ESCENA_MUNICION := preload("res://scenes/municion.tscn")
const ESCENA_CAJA := preload("res://scenes/caja_suerte.tscn")

@export var nombre := "Capítulo 1: Ruinas del Amanecer"
@export var musica: AudioStreamWAV
@export var dialogo_inicial: PackedStringArray = []
@export var tema := ""  # "ruinas", "bosque" o vacío
@export var recuerdos: PackedStringArray = []
@export var municion_cada := 3  # 0 = no cambiar cristales por munición
@export var ecos_extra := 0  # Ecos que aparecen después (el que suelta la jefa)
@export var lugares_caja: PackedStringArray = ["SantuarioNix", "PuntoControl2"]


func _ready() -> void:
	construir()
	if tema != "":
		Decorado.aplicar(self, tema)
	_colocar_municion()
	_colocar_cajas()
	var ecos := get_tree().get_nodes_in_group("ecos")
	ecos.sort_custom(func(a, b): return String(a.name) < String(b.name))
	for i in mini(ecos.size(), recuerdos.size()):
		ecos[i].recuerdo = recuerdos[i]
	Juego.iniciar_nivel(nombre, ecos.size() + ecos_extra)
	if musica:
		Sonido.reproducir_musica(musica)
	for linea in dialogo_inicial:
		var partes := linea.split(":", true, 1)
		Juego.dialogo.emit(partes[0].strip_edges(), partes[1].strip_edges())


func _colocar_municion() -> void:
	if municion_cada <= 0:
		return
	var cristales := find_children("*", "Area3D", true, false).filter(
			func(n): return n.scene_file_path == "res://scenes/cristal.tscn")
	cristales.sort_custom(func(a, b): return String(a.name) < String(b.name))
	for i in cristales.size():
		if i % municion_cada != municion_cada - 1:
			continue
		var caja := ESCENA_MUNICION.instantiate()
		cristales[i].get_parent().add_child(caja)
		caja.global_position = cristales[i].global_position - Vector3(0, 0.4, 0)
		cristales[i].queue_free()


func _colocar_cajas() -> void:
	var espacio := get_world_3d().direct_space_state
	for nombre in lugares_caja:
		var ancla := get_node_or_null(nombre) as Node3D
		if ancla == null:
			continue
		for desvio: Vector3 in [Vector3(2.8, 0, 1.5), Vector3(-2.8, 0, 1.5), Vector3(2.8, 0, -1.5), Vector3(-2.8, 0, -1.5)]:
			var punto: Vector3 = ancla.global_position + desvio
			var golpe := espacio.intersect_ray(PhysicsRayQueryParameters3D.create(
					punto + Vector3(0, 4, 0), punto + Vector3(0, -4, 0), 1))
			if not golpe.is_empty() and golpe.normal.y > 0.9:
				var caja := ESCENA_CAJA.instantiate()
				add_child(caja)
				caja.global_position = golpe.position
				break


## Los niveles construidos por código (Capítulo 3) crean aquí su escenario.
func construir() -> void:
	pass
