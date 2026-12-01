extends Node3D
# Fondo animado del menú principal: la cámara orbita lentamente alrededor del altar.
# Penumbra 2.0: en el altar está el modelo 3D de Aurora, en guardia con su pistola,
# vigilada por dos Sombras del otro lado de las columnas.

const AURORA := preload("res://modelos/personajes/aurora_mage.glb")
const SOMBRA := preload("res://modelos/personajes/sombra_minion.glb")
const PISTOLA := preload("res://modelos/armas/Pistol_1.fbx")

@onready var pivote: Node3D = $Pivote


func _ready() -> void:
	var modelo: Node3D = $Modelo
	for malla in modelo.find_children("*", "MeshInstance3D", true, false):
		malla.visible = false
	var aurora := ModeloAnimado.new()
	modelo.add_child(aurora)
	aurora.cargar(AURORA, 0.6, ["Spellbook", "Spellbook_open", "1H_Wand", "2H_Staff", "Mage_Hat"])
	aurora.reproducir("1H_Ranged_Aiming")
	var mano := aurora.buscar("handslot_r")
	if mano:
		var pistola: Node3D = PISTOLA.instantiate()
		pistola.scale = Vector3.ONE * 0.13 / 0.6
		pistola.position = Vector3(0.05, 0.05, 0)
		mano.add_child(pistola)
	var oscuro := StandardMaterial3D.new()
	oscuro.albedo_color = Color(0.3, 0.2, 0.42)
	oscuro.emission_enabled = true
	oscuro.emission = Color(0.45, 0.12, 0.7)
	oscuro.emission_energy_multiplier = 0.3
	for x in [-5.5, 5.5]:
		var sombra := ModeloAnimado.new()
		add_child(sombra)
		sombra.cargar(SOMBRA, 0.8)
		sombra.position = modelo.position + Vector3(x, 0, -6.0)
		sombra.rotation.y = PI + (0.4 if x < 0 else -0.4)
		for malla in sombra.mallas():
			if not malla.name.ends_with("Eyes"):
				malla.material_override = oscuro
		sombra.reproducir("Idle_Combat")


func _process(delta: float) -> void:
	pivote.rotate_y(0.12 * delta)
