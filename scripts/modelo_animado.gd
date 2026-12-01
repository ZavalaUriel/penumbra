class_name ModeloAnimado
extends Node3D
# Carga un modelo 3D con esqueleto y animaciones (.glb de KayKit) y facilita
# cambiar de animación con una mezcla suave entre ellas.
# Las animaciones de ciclo (caminar, correr, reposo) se marcan para repetirse.

const CICLOS := ["Idle", "Idle_B", "Idle_Combat", "Unarmed_Idle", "2H_Melee_Idle",
		"Running_A", "Running_B", "Running_C", "Walking_A", "Walking_B", "Walking_C",
		"Walking_D_Skeletons", "Walking_Backwards", "Jump_Idle", "Spellcasting",
		"Lie_Idle", "Sit_Floor_Idle", "Blocking", "Skeletons_Inactive_Floor_Pose",
		"1H_Ranged_Aiming", "2H_Ranged_Aiming"]

var anim: AnimationPlayer
var instancia: Node3D
var actual := ""
var _accion := 0.0  # tiempo restante de una animación de una sola vez


## Instancia el modelo dentro de este nodo. Los modelos de KayKit miran hacia +Z,
## así que se giran 180° para que miren hacia -Z como el resto del juego.
func cargar(escena: PackedScene, escala := 1.0, ocultar: PackedStringArray = []) -> void:
	instancia = escena.instantiate()
	instancia.rotation.y = PI
	instancia.scale = Vector3.ONE * escala
	add_child(instancia)
	for nombre in ocultar:
		var nodo := instancia.find_child(nombre, true, false)
		if nodo is Node3D:
			nodo.visible = false
	anim = instancia.find_child("AnimationPlayer", true, false)
	if anim:
		for nombre in CICLOS:
			if anim.has_animation(nombre):
				anim.get_animation(nombre).loop_mode = Animation.LOOP_LINEAR


func _process(delta: float) -> void:
	if _accion > 0.0:
		_accion -= delta


## Cambia a una animación de ciclo. No hace nada mientras se reproduce una acción.
func reproducir(nombre: String, velocidad := 1.0, mezcla := 0.18) -> void:
	if anim == null or not anim.has_animation(nombre) or _accion > 0.0:
		return
	anim.speed_scale = velocidad
	if actual == nombre:
		return
	actual = nombre
	anim.play(nombre, mezcla)


## Reproduce una animación una sola vez (atacar, recibir golpe, celebrar...).
func accion(nombre: String, velocidad := 1.0, duracion := -1.0) -> void:
	if anim == null or not anim.has_animation(nombre):
		return
	anim.speed_scale = velocidad
	actual = nombre
	anim.play(nombre, 0.08)
	var largo := anim.get_animation(nombre).length / velocidad
	_accion = largo if duracion < 0.0 else minf(duracion, largo)


func en_accion() -> bool:
	return _accion > 0.0


## Termina la acción en curso para poder cambiar de animación de inmediato.
func cancelar_accion() -> void:
	_accion = 0.0


## Todas las mallas del modelo, para cambiarles el material.
func mallas() -> Array[MeshInstance3D]:
	var lista: Array[MeshInstance3D] = []
	if instancia:
		for n in instancia.find_children("*", "MeshInstance3D", true, false):
			lista.append(n)
	return lista


## Busca un nodo del modelo por nombre (por ejemplo, el báculo en la mano).
func buscar(nombre: String) -> Node3D:
	return instancia.find_child(nombre, true, false) as Node3D if instancia else null
