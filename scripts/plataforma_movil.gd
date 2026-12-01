extends AnimatableBody3D
# Plataforma que va y viene entre su posición inicial y un desplazamiento.
# Al ser AnimatableBody3D, Aurora se mueve con ella cuando está encima.

@export var desplazamiento := Vector3(8, 0, 0)
@export var duracion := 2.5
@export var pausa := 0.6


func _ready() -> void:
	var inicio := position
	var tween := create_tween().set_loops()
	tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(self, "position", inicio + desplazamiento, duracion)
	tween.tween_interval(pausa)
	tween.tween_property(self, "position", inicio, duracion)
	tween.tween_interval(pausa)
