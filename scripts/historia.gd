extends Control
# Escena de historia de Penumbra (introducción, interludios y epílogo).
# Muestra las diapositivas de TextosHistoria sobre un pequeño escenario 3D que cambia
# según la escena: personajes animados, color del cielo y una cámara que gira despacio.
# Enter / Espacio / clic: siguiente (o termina de escribir el texto).  Esc: saltar.

const AURORA := preload("res://modelos/personajes/aurora_mage.glb")
const VELARA := preload("res://modelos/personajes/sombra_mage.glb")
const SOMBRA := preload("res://modelos/personajes/sombra_minion.glb")
const PILAR := preload("res://modelos/mazmorra/pillar.glb")
const ARBOL := preload("res://modelos/naturaleza/tree_oak_dark.glb")
const ESCENA_NIX := preload("res://scenes/nix.tscn")
const MUSICA := preload("res://audio/musica_menu.wav")

# Color del cielo (arriba, horizonte) y de la luz para cada escenario
const CIELOS := {
	"reino": [Color(0.35, 0.45, 0.85), Color(1.0, 0.72, 0.45), Color(1.0, 0.9, 0.75)],
	"aurora": [Color(0.25, 0.25, 0.55), Color(0.95, 0.6, 0.5), Color(1.0, 0.85, 0.75)],
	"velara": [Color(0.1, 0.04, 0.16), Color(0.45, 0.12, 0.3), Color(0.8, 0.5, 0.9)],
	"sombras": [Color(0.05, 0.02, 0.1), Color(0.25, 0.08, 0.3), Color(0.6, 0.4, 0.9)],
	"dormida": [Color(0.06, 0.05, 0.14), Color(0.2, 0.15, 0.35), Color(0.6, 0.6, 0.9)],
	"despertar": [Color(0.2, 0.2, 0.45), Color(0.85, 0.55, 0.55), Color(1.0, 0.85, 0.8)],
	"bosque": [Color(0.05, 0.16, 0.18), Color(0.2, 0.45, 0.4), Color(0.6, 0.95, 0.9)],
	"ciudadela": [Color(0.08, 0.03, 0.12), Color(0.4, 0.08, 0.2), Color(1.0, 0.5, 0.6)],
	"final": [Color(0.4, 0.55, 0.95), Color(1.0, 0.8, 0.5), Color(1.0, 0.95, 0.8)],
}

var _diapositivas: Array = []
var _indice := -1
var _tween_texto: Tween
var _cielo: ProceduralSkyMaterial
var _ambiente: Environment
var _sol: DirectionalLight3D
var _camara: Camera3D
var _angulo := 0.0
var _aurora: ModeloAnimado
var _velara: ModeloAnimado
var _sombras: Array[ModeloAnimado] = []
var _nix: Node3D
var _arboles: Node3D
var _terminado := false

var _titulo: Label
var _nombre: Label
var _texto: Label
var _caja_texto: PanelContainer
var _ayuda: Label
var _final: PanelContainer


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	Sonido.reproducir_musica(MUSICA)
	_diapositivas = TextosHistoria.ESCENAS.get(Juego.historia_clave, [])
	_crear_escenario()
	_crear_interfaz()
	_siguiente()


func _crear_escenario() -> void:
	var contenedor := SubViewportContainer.new()
	contenedor.stretch = true
	contenedor.set_anchors_preset(Control.PRESET_FULL_RECT)
	contenedor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(contenedor)
	var vista := SubViewport.new()
	vista.msaa_3d = Viewport.MSAA_2X
	contenedor.add_child(vista)
	var mundo := Node3D.new()
	vista.add_child(mundo)
	var ambiente := WorldEnvironment.new()
	var env := Environment.new()
	_ambiente = env
	env.background_mode = Environment.BG_SKY
	var cielo := Sky.new()
	_cielo = ProceduralSkyMaterial.new()
	cielo.sky_material = _cielo
	env.sky = cielo
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.fog_enabled = true
	env.fog_density = 0.008
	ambiente.environment = env
	mundo.add_child(ambiente)
	_sol = DirectionalLight3D.new()
	_sol.rotation_degrees = Vector3(-40, 35, 0)
	_sol.shadow_enabled = true
	mundo.add_child(_sol)
	# Plataforma circular con pilares alrededor
	var piso := MeshInstance3D.new()
	var disco := CylinderMesh.new()
	disco.top_radius = 7.0
	disco.bottom_radius = 7.5
	disco.height = 0.6
	var piedra := StandardMaterial3D.new()
	piedra.albedo_color = Color(0.45, 0.42, 0.5)
	disco.material = piedra
	piso.mesh = disco
	piso.position.y = -0.3
	mundo.add_child(piso)
	for i in 6:
		var pilar: Node3D = PILAR.instantiate()
		var a := TAU * i / 6.0 + 0.3
		pilar.position = Vector3(cos(a) * 6.3, 0, sin(a) * 6.3)
		pilar.scale = Vector3.ONE * 0.7
		mundo.add_child(pilar)
	_arboles = Node3D.new()
	mundo.add_child(_arboles)
	for i in 7:
		var arbol: Node3D = ARBOL.instantiate()
		var a := TAU * i / 7.0
		arbol.position = Vector3(cos(a) * 9.5, -0.3, sin(a) * 9.5)
		arbol.scale = Vector3.ONE * 4.5
		_arboles.add_child(arbol)
	# Motas de luz
	var motas := CPUParticles3D.new()
	var esfera := SphereMesh.new()
	esfera.radius = 0.04
	esfera.height = 0.08
	var brillo := StandardMaterial3D.new()
	brillo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	brillo.albedo_color = Color(1.0, 0.9, 0.6)
	esfera.material = brillo
	motas.mesh = esfera
	motas.amount = 60
	motas.lifetime = 6.0
	motas.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	motas.emission_box_extents = Vector3(7, 0.5, 7)
	motas.gravity = Vector3(0, 0.25, 0)
	motas.position.y = 0.5
	mundo.add_child(motas)
	# Personajes
	_aurora = _personaje(mundo, AURORA, 0.75, Vector3(0, 0, 0.6),
			["Spellbook", "Spellbook_open", "1H_Wand", "2H_Staff", "Mage_Hat"])
	_velara = _personaje(mundo, VELARA, 1.3, Vector3(0, 0, -1.8), [])
	var oscuro := StandardMaterial3D.new()
	oscuro.albedo_color = Color(0.25, 0.12, 0.22)
	oscuro.emission_enabled = true
	oscuro.emission = Color(0.6, 0.05, 0.3)
	oscuro.emission_energy_multiplier = 0.2
	for malla in _velara.mallas():
		if not malla.name.ends_with("Eyes"):
			var original := malla.get_active_material(0) as StandardMaterial3D
			if original and oscuro.albedo_texture == null:
				oscuro.albedo_texture = original.albedo_texture
			malla.material_override = oscuro
	for x in [-2.2, 2.2]:
		var sombra := _personaje(mundo, SOMBRA, 1.0, Vector3(x, 0, -0.5), [])
		for malla in sombra.mallas():
			if not malla.name.ends_with("Eyes"):
				malla.material_override = oscuro
		_sombras.append(sombra)
	_nix = ESCENA_NIX.instantiate()
	_nix.process_mode = Node.PROCESS_MODE_DISABLED
	mundo.add_child(_nix)
	_nix.position = Vector3(-1.3, 2.0, 0.8)
	_camara = Camera3D.new()
	_camara.fov = 50.0
	mundo.add_child(_camara)


func _personaje(mundo: Node3D, escena: PackedScene, escala: float, pos: Vector3,
		ocultar: Array) -> ModeloAnimado:
	var modelo := ModeloAnimado.new()
	mundo.add_child(modelo)
	modelo.cargar(escena, escala, PackedStringArray(ocultar))
	modelo.position = pos
	modelo.rotation.y = PI  # de frente a la cámara
	modelo.visible = false
	return modelo


func _crear_interfaz() -> void:
	var degradado := ColorRect.new()
	degradado.color = Color(0, 0, 0, 0.45)
	degradado.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	degradado.offset_top = -200
	degradado.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(degradado)
	_titulo = Label.new()
	_titulo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_titulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_titulo.add_theme_font_size_override("font_size", 64)
	_titulo.add_theme_color_override("font_color", Color(1.0, 0.85, 0.5))
	_titulo.add_theme_color_override("font_outline_color", Color(0.1, 0.03, 0.12))
	_titulo.add_theme_constant_override("outline_size", 16)
	add_child(_titulo)
	_caja_texto = PanelContainer.new()
	_caja_texto.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_caja_texto.custom_minimum_size = Vector2(900, 120)
	_caja_texto.offset_left = -450
	_caja_texto.offset_right = 450
	_caja_texto.offset_top = -170
	_caja_texto.offset_bottom = -40
	add_child(_caja_texto)
	var caja := VBoxContainer.new()
	_caja_texto.add_child(caja)
	_nombre = Label.new()
	_nombre.add_theme_color_override("font_color", Color(0.55, 0.9, 1.0))
	caja.add_child(_nombre)
	_texto = Label.new()
	_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_texto.add_theme_font_size_override("font_size", 22)
	caja.add_child(_texto)
	_ayuda = Label.new()
	_ayuda.text = "Toca la pantalla para continuar" if Juego.tactil else "Enter / Espacio: continuar     Esc: saltar"
	if Juego.tactil:
		var saltar := Button.new()
		saltar.text = "Saltar historia"
		saltar.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		saltar.offset_left = -220
		saltar.offset_top = 20
		saltar.offset_right = -20
		saltar.pressed.connect(_terminar)
		add_child(saltar)
	_ayuda.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_ayuda.offset_left = -360
	_ayuda.offset_top = -32
	_ayuda.add_theme_font_size_override("font_size", 14)
	_ayuda.add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
	add_child(_ayuda)


func _process(delta: float) -> void:
	_angulo += delta * 0.12
	_camara.position = Vector3(sin(_angulo) * 4.4, 1.9, cos(_angulo) * 4.4)
	_camara.look_at(Vector3(0, 1.0, 0))


func _unhandled_input(event: InputEvent) -> void:
	if _terminado:
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pausa"):
		_terminar()
	elif event.is_action_pressed("ui_accept") or event.is_action_pressed("saltar") \
			or event.is_action_pressed("atacar"):  # en el teléfono, el toque llega como clic
		if _tween_texto and _tween_texto.is_running():
			_tween_texto.kill()
			_texto.visible_ratio = 1.0
		else:
			_siguiente()


func _siguiente() -> void:
	_indice += 1
	if _indice >= _diapositivas.size():
		_terminar()
		return
	var d: Dictionary = _diapositivas[_indice]
	Sonido.reproducir("boton", false)
	_mostrar_escena(d.get("escena", "reino"))
	_titulo.text = d.get("titulo", "")
	_titulo.modulate.a = 0.0
	if _titulo.text != "":
		create_tween().tween_property(_titulo, "modulate:a", 1.0, 0.8)
	var texto: String = d.get("texto", "")
	_caja_texto.visible = texto != ""
	var quien: String = d.get("quien", "")
	_nombre.text = quien
	_nombre.visible = quien != ""
	_texto.text = texto
	_texto.visible_ratio = 0.0
	_tween_texto = create_tween()
	_tween_texto.tween_property(_texto, "visible_ratio", 1.0, texto.length() * 0.03)


func _mostrar_escena(escena: String) -> void:
	var colores: Array = CIELOS.get(escena, CIELOS["reino"])
	var tween := create_tween().set_parallel()
	tween.tween_property(_cielo, "sky_top_color", colores[0], 1.0)
	tween.tween_property(_cielo, "sky_horizon_color", colores[1], 1.0)
	tween.tween_property(_cielo, "ground_horizon_color", colores[1], 1.0)
	tween.tween_property(_sol, "light_color", colores[2], 1.0)
	tween.tween_property(_ambiente, "fog_light_color", colores[1], 1.0)
	_aurora.visible = escena in ["aurora", "dormida", "despertar", "bosque", "ciudadela", "final"]
	_velara.visible = escena in ["velara", "final"]
	for s in _sombras:
		s.visible = escena == "sombras"
		s.reproducir("Idle_Combat")
	_nix.visible = escena in ["despertar", "bosque", "ciudadela", "final"]
	_arboles.visible = escena == "bosque"
	match escena:
		"dormida":
			_aurora.reproducir("Lie_Idle")
		"despertar":
			_aurora.cancelar_accion()
			_aurora.accion("Lie_StandUp", 0.8)
			_aurora.actual = ""
		"final":
			_aurora.cancelar_accion()
			_aurora.accion("Cheer", 1.0)
			_aurora.actual = ""
		_:
			_aurora.reproducir("Idle")
	_velara.position = Vector3(1.6, 0, -1.4) if escena == "final" else Vector3(0, 0, -1.2)
	_velara.reproducir("Idle" if escena == "final" else "Spellcasting")


func _terminar() -> void:
	if _terminado:
		return
	_terminado = true
	if Juego.historia_clave == "epilogo":
		_mostrar_resultados()
	else:
		Juego.continuar_historia()


## Al final del epilogo: estadísticas de la partida y regreso al menú.
func _mostrar_resultados() -> void:
	_caja_texto.hide()
	_ayuda.hide()
	_titulo.text = ""
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_final = PanelContainer.new()
	_final.set_anchors_preset(Control.PRESET_CENTER)
	add_child(_final)
	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", 10)
	_final.add_child(caja)
	var titulo := Label.new()
	titulo.text = "¡Penumbra completado!"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 34)
	titulo.add_theme_color_override("font_color", Color(1.0, 0.85, 0.5))
	caja.add_child(titulo)
	var datos := Label.new()
	var minutos := int(Juego.tiempo) / 60
	var segundos := int(Juego.tiempo) % 60
	datos.text = "Puntaje final: %d%s\nRécord: %d\nSombras derrotadas: %d\nTiempo: %d:%02d" % [
			Juego.puntaje, "   ¡Nuevo récord!" if Juego.nuevo_record else "", Juego.record,
			Juego.sombras_derrotadas, minutos, segundos]
	datos.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caja.add_child(datos)
	var boton := Button.new()
	boton.text = "Volver al menú principal"
	boton.pressed.connect(Juego.continuar_historia)
	caja.add_child(boton)
	_final.position -= _final.get_combined_minimum_size() * 0.5
	boton.grab_focus()
