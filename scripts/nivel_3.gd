extends "res://scripts/nivel.gd"
# Capítulo 3: Corazón de la Sombra (Penumbra 2.0).
# La ciudadela se construye por código con piezas modulares de KayKit Dungeon:
#  1. Salón de entrada (z 6 a -34): Sombras, dos Ecos, cristales y una poción.
#  2. Abismo (z -34 a -56): plataformas flotantes; un Eco alto pide doble salto.
#  3. Antesala (z -56 a -66): Santuario de Nix, caja de la suerte y punto de control.
#  4. Sala del trono (z -66 a -98): la Matriarca. Al entrar, una reja cierra la salida.
# Al derrotarla suelta el último Eco; con él se abre el portal y el cielo amanece.

const M := "res://modelos/mazmorra/"
const ESC := {
	"jugador": preload("res://scenes/jugador.tscn"),
	"interfaz": preload("res://scenes/interfaz.tscn"),
	"nix": preload("res://scenes/nix.tscn"),
	"eco": preload("res://scenes/eco.tscn"),
	"cristal": preload("res://scenes/cristal.tscn"),
	"pocion": preload("res://scenes/pocion.tscn"),
	"municion": preload("res://scenes/municion.tscn"),
	"sombra": preload("res://scenes/sombra.tscn"),
	"punto": preload("res://scenes/punto_control.tscn"),
	"santuario": preload("res://scenes/santuario_nix.tscn"),
	"portal": preload("res://scenes/portal.tscn"),
	"matriarca": preload("res://scenes/matriarca.tscn"),
}

var _piedra: StandardMaterial3D
var _reja: StaticBody3D
var _ambiente: Environment
var _sol: DirectionalLight3D
var _matriarca: Node3D


func construir() -> void:
	_piedra = StandardMaterial3D.new()
	_piedra.albedo_color = Color(0.22, 0.2, 0.27)
	_piedra.roughness = 0.9
	_crear_ambiente()
	var escenario := Node3D.new()
	escenario.name = "Escenario"
	add_child(escenario)

	# 1. Salón de entrada
	_piso(escenario, Vector3(0, 0, -14), Vector2(14, 40), true)
	_muros(escenario, -7.0, 6.0, -34.0)
	_muros(escenario, 7.0, 6.0, -34.0)
	_muro_frontal(escenario, 6.0, 14.0)
	for z in [-2.0, -10.0, -18.0, -26.0]:
		for x in [-4.6, 4.6]:
			_pieza(escenario, "pillar_decorated", Vector3(x, 0, z), 0.0, 0.8, true)
	_bloque(escenario, Vector3(5.0, 1.1, -27.5), Vector3(2.4, 2.2, 2.4))  # repisa del Eco alto
	_pieza(escenario, "rubble_large", Vector3(-4.0, 0, -31.0), 0.4, 0.55)
	_pieza(escenario, "banner_patternA_blue", Vector3(-6.4, 0, -14.0), PI / 2, 0.9)
	_pieza(escenario, "banner_patternA_blue", Vector3(6.4, 0, -22.0), -PI / 2, 0.9)

	# 2. Abismo con plataformas
	var plataformas := [Vector3(-1.5, 0, -38.0), Vector3(1.5, 0.6, -42.0), Vector3(-1.0, 1.0, -46.0),
			Vector3(-4.6, 1.0, -46.0), Vector3(1.8, 0.6, -50.0), Vector3(0, 0.2, -53.8)]
	for p: Vector3 in plataformas:
		_piso(escenario, p, Vector2(3.2, 3.2), false, 0.8)
		_pieza(escenario, "floor_tile_small_broken_A", p + Vector3(0, 0.05, 0), 0.0, 1.55)
	_piso(escenario, Vector3(0, -22, -45), Vector2(120, 120), false, 0.5, true)  # fondo del abismo

	# 3. Antesala
	_piso(escenario, Vector3(0, 0, -61), Vector2(16, 10), true)
	_muros(escenario, -8.0, -56.0, -66.0)
	_muros(escenario, 8.0, -56.0, -66.0)

	# 4. Sala del trono
	_piso(escenario, Vector3(0, 0, -82), Vector2(30, 32), true)
	_muros(escenario, -15.0, -66.0, -98.0)
	_muros(escenario, 15.0, -66.0, -98.0)
	_muro_frontal(escenario, -98.0, 30.0)
	for i in 8:
		var a := TAU * i / 8.0
		_pieza(escenario, "pillar", Vector3(cos(a) * 11.0, 0, -82.0 + sin(a) * 11.0), 0.0, 0.8, true)
	_pieza(escenario, "stairs_wide", Vector3(0, 0, -97.0), PI, 0.5)

	# Antorchas en los muros
	for z in [-6.0, -16.0, -30.0]:
		_antorcha(escenario, Vector3(-6.6, 2.4, z), PI / 2)
		_antorcha(escenario, Vector3(6.6, 2.4, z), -PI / 2)
	for z in [-72.0, -84.0, -94.0]:
		_antorcha(escenario, Vector3(-14.6, 2.4, z), PI / 2)
		_antorcha(escenario, Vector3(14.6, 2.4, z), -PI / 2)

	# Objetos del juego
	_agregar("eco", Vector3(-5.0, 1.2, -14.0), "Ecos", "Eco1")
	_agregar("eco", Vector3(5.0, 3.4, -27.5), "Ecos", "Eco2")
	_agregar("eco", Vector3(-4.6, 4.4, -46.0), "Ecos", "Eco3")
	for p in [Vector3(0, 0, -6), Vector3(-2, 0, -12), Vector3(2, 0, -20), Vector3(0, 0.6, -42),
			Vector3(-1, 1.0, -46), Vector3(3, 0, -60), Vector3(-6, 0, -76), Vector3(6, 0, -88)]:
		_agregar("cristal", p, "Cristales")
	for p in [Vector3(4, 0, -4), Vector3(-3, 0, -24), Vector3(-5, 0, -64), Vector3(9, 0, -78),
			Vector3(-9, 0, -90)]:
		_agregar("municion", p, "Municion")
	_agregar("pocion", Vector3(-5.0, 0, -30.0), "Pociones")
	_agregar("pocion", Vector3(5.0, 0, -62.0), "Pociones")
	for p in [Vector3(-3, 0, -10), Vector3(3, 0, -17), Vector3(0, 0, -24), Vector3(-2, 0, -30)]:
		_agregar("sombra", p, "Enemigos")
	_agregar("punto", Vector3(0, 0, -32.0), "", "PuntoControl1")
	_agregar("punto", Vector3(0, 0, -64.0), "", "PuntoControl2")
	_agregar("santuario", Vector3(-5.0, 0, -59.0), "", "SantuarioNix")
	_agregar("portal", Vector3(0, 0, -94.0), "", "Portal")
	_matriarca = _agregar("matriarca", Vector3(0, 0, -84.0), "", "Matriarca")
	_matriarca.recuerdo_final = TextosHistoria.RECUERDO_FINAL
	_matriarca.derrotada.connect(_on_matriarca_derrotada)

	# Reja que cierra la sala del trono durante la pelea
	_reja = StaticBody3D.new()
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(16, 6, 0.6)
	forma.shape = caja
	_reja.add_child(forma)
	_reja.position = Vector3(0, 3, -66.5)
	_reja.process_mode = Node.PROCESS_MODE_DISABLED
	escenario.add_child(_reja)

	# Diálogos
	_dialogo(Vector3(0, 1, -36), Vector3(10, 3, 3), ["Nix: El suelo se acabó... salta de plataforma en plataforma.",
			"Nix: Ese Eco flota muy alto. Usa el doble salto."])
	_dialogo(Vector3(0, 1, -58), Vector3(16, 3, 3), ["Nix: Última parada antes de la sala del trono. Compra munición si te falta.",
			"Aurora: Esto se acaba hoy."])
	var entrada := _dialogo(Vector3(0, 1, -70), Vector3(28, 4, 3), [
			"Matriarca: Aurora... mi pequeña aprendiz. ¿Vienes a apagar lo único que me queda?",
			"Aurora: Vengo a devolverle la luz a todos, maestra. También a ti.",
			"Matriarca: Entonces tendrás que arrancármela."])
	entrada.body_entered.connect(_on_entrada_sala)

	var jugador := _agregar("jugador", Vector3(0, 0.8, 3.0), "", "Aurora")
	jugador.name = "Aurora"
	_agregar("nix", Vector3(-1, 2, 4), "", "Nix")
	_agregar("interfaz", Vector3.ZERO, "", "Interfaz")
	Juego.doble_salto = true  # el amuleto se obtuvo en el Capítulo 2


func _crear_ambiente() -> void:
	var mundo := WorldEnvironment.new()
	_ambiente = Environment.new()
	_ambiente.background_mode = Environment.BG_SKY
	var cielo := Sky.new()
	var material := ProceduralSkyMaterial.new()
	material.sky_top_color = Color(0.08, 0.03, 0.12)
	material.sky_horizon_color = Color(0.35, 0.08, 0.2)
	material.ground_bottom_color = Color(0.02, 0.0, 0.04)
	material.ground_horizon_color = Color(0.3, 0.07, 0.18)
	cielo.sky_material = material
	_ambiente.sky = cielo
	_ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	_ambiente.ambient_light_energy = 0.7
	_ambiente.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_ambiente.glow_enabled = true
	_ambiente.fog_enabled = true
	_ambiente.fog_light_color = Color(0.3, 0.1, 0.22)
	_ambiente.fog_density = 0.012
	mundo.environment = _ambiente
	add_child(mundo)
	_sol = DirectionalLight3D.new()
	_sol.rotation_degrees = Vector3(-50, 30, 0)
	_sol.light_color = Color(0.85, 0.6, 0.9)
	_sol.light_energy = 0.55
	_sol.shadow_enabled = true
	add_child(_sol)


## Piso con colisión. Con «baldosas» se cubre con losetas de piedra de 4 x 4 m.
func _piso(padre: Node3D, centro: Vector3, tam: Vector2, baldosas: bool, grosor := 1.0,
		solo_visual := false) -> void:
	var cuerpo := StaticBody3D.new()
	cuerpo.position = centro - Vector3(0, grosor * 0.5, 0)
	padre.add_child(cuerpo)
	var malla := MeshInstance3D.new()
	var caja := BoxMesh.new()
	caja.size = Vector3(tam.x, grosor, tam.y)
	malla.mesh = caja
	malla.material_override = _piedra
	if solo_visual:  # fondo del abismo: casi negro, con un brillo morado tenue
		var fondo := StandardMaterial3D.new()
		fondo.albedo_color = Color(0.03, 0.0, 0.05)
		fondo.emission_enabled = true
		fondo.emission = Color(0.25, 0.02, 0.3)
		fondo.emission_energy_multiplier = 0.3
		malla.material_override = fondo
	cuerpo.add_child(malla)
	if not solo_visual:
		var forma := CollisionShape3D.new()
		var figura := BoxShape3D.new()
		figura.size = caja.size
		forma.shape = figura
		cuerpo.add_child(forma)
	if baldosas:
		var nx := int(tam.x / 4.0)
		var nz := int(tam.y / 4.0)
		for i in nx:
			for j in nz:
				var p := Vector3(centro.x - tam.x * 0.5 + 2.0 + i * 4.0, centro.y + 0.02,
						centro.z - tam.y * 0.5 + 2.0 + j * 4.0)
				var nombre := "floor_tile_large" if (i + j) % 5 else "floor_tile_large_rocks"
				_pieza(padre, nombre, p, 0.0, 1.0)


func _bloque(padre: Node3D, centro: Vector3, tam: Vector3) -> void:
	var cuerpo := StaticBody3D.new()
	cuerpo.position = centro
	padre.add_child(cuerpo)
	var malla := MeshInstance3D.new()
	var caja := BoxMesh.new()
	caja.size = tam
	malla.mesh = caja
	malla.material_override = _piedra
	cuerpo.add_child(malla)
	var forma := CollisionShape3D.new()
	var figura := BoxShape3D.new()
	figura.size = tam
	forma.shape = figura
	cuerpo.add_child(forma)


## Muro lateral de piezas de 4 m entre dos valores de z, con una colisión continua.
func _muros(padre: Node3D, x: float, z_ini: float, z_fin: float) -> void:
	var z := z_ini - 2.0
	var i := 0
	while z > z_fin:
		var nombre: String = ["wall", "wall_arched", "wall_cracked", "wall_pillar", "wall_broken"][i % 5]
		_pieza(padre, nombre, Vector3(x, 0, z), PI / 2 if x < 0 else -PI / 2, 1.0)
		z -= 4.0
		i += 1
	_bloque(padre, Vector3(x + (-0.4 if x < 0 else 0.4), 2.5, (z_ini + z_fin) * 0.5),
			Vector3(1.0, 5.0, absf(z_ini - z_fin)))


func _muro_frontal(padre: Node3D, z: float, ancho: float) -> void:
	var x := -ancho * 0.5 + 2.0
	while x < ancho * 0.5:
		_pieza(padre, "wall", Vector3(x, 0, z), 0.0, 1.0)
		x += 4.0
	_bloque(padre, Vector3(0, 2.5, z), Vector3(ancho, 5.0, 1.0))


func _pieza(padre: Node3D, nombre: String, pos: Vector3, giro: float, escala: float,
		con_colision := false) -> Node3D:
	var modelo: Node3D = load(M + nombre + ".glb").instantiate()
	padre.add_child(modelo)
	modelo.position = pos
	modelo.rotation.y = giro
	modelo.scale = Vector3.ONE * escala
	if con_colision:
		var cuerpo := StaticBody3D.new()
		var forma := CollisionShape3D.new()
		var cilindro := CylinderShape3D.new()
		cilindro.radius = 0.55 * escala
		cilindro.height = 4.0 * escala
		forma.shape = cilindro
		forma.position.y = 2.0 * escala
		cuerpo.add_child(forma)
		cuerpo.position = pos
		padre.add_child(cuerpo)
	return modelo


func _antorcha(padre: Node3D, pos: Vector3, giro: float) -> void:
	_pieza(padre, "torch_mounted", pos, giro, 1.0)
	var luz := OmniLight3D.new()
	luz.light_color = Color(1.0, 0.6, 0.3)
	luz.light_energy = 1.6
	luz.omni_range = 7.0
	luz.position = pos + Vector3(0, 0.5, 0) + Vector3(sin(giro), 0, cos(giro)) * 0.4
	padre.add_child(luz)
	var tween := luz.create_tween().set_loops()
	tween.tween_property(luz, "light_energy", 1.2, randf_range(0.15, 0.3))
	tween.tween_property(luz, "light_energy", 1.8, randf_range(0.15, 0.3))


func _agregar(clave: String, pos: Vector3, grupo := "", nombre := "") -> Node:
	var nodo: Node = ESC[clave].instantiate()
	var padre: Node = self
	if grupo != "":
		padre = get_node_or_null(grupo)
		if padre == null:
			padre = Node3D.new()
			padre.name = grupo
			add_child(padre)
	if nombre != "":
		nodo.name = nombre
	if nodo is Node3D:
		nodo.position = pos
	padre.add_child(nodo)
	return nodo


func _dialogo(centro: Vector3, tam: Vector3, lineas: Array) -> Area3D:
	var area := Area3D.new()
	area.set_script(preload("res://scripts/disparador_dialogo.gd"))
	area.lineas = PackedStringArray(lineas)
	area.collision_layer = 0
	area.collision_mask = 2
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = tam
	forma.shape = caja
	area.add_child(forma)
	area.position = centro
	add_child(area)
	return area


func _on_entrada_sala(cuerpo: Node3D) -> void:
	if not cuerpo.is_in_group("jugador") or _matriarca == null or _matriarca.activa:
		return
	_reja.process_mode = Node.PROCESS_MODE_INHERIT
	Juego.aviso.emit("La reja se cerró detrás de ti")
	await get_tree().create_timer(4.0).timeout
	if is_instance_valid(_matriarca):
		_matriarca.activar()


## Final del capítulo: el cielo amanece, se abre la reja y Aurora celebra.
func _on_matriarca_derrotada() -> void:
	_reja.process_mode = Node.PROCESS_MODE_DISABLED
	var cielo := _ambiente.sky.sky_material as ProceduralSkyMaterial
	var tween := create_tween().set_parallel()
	tween.tween_property(cielo, "sky_top_color", Color(0.35, 0.45, 0.85), 4.0)
	tween.tween_property(cielo, "sky_horizon_color", Color(1.0, 0.7, 0.45), 4.0)
	tween.tween_property(_ambiente, "fog_light_color", Color(1.0, 0.8, 0.6), 4.0)
	tween.tween_property(_sol, "light_energy", 1.4, 4.0)
	tween.tween_property(_sol, "light_color", Color(1.0, 0.9, 0.75), 4.0)
	var aurora := get_node_or_null("Aurora")
	if aurora:
		aurora.celebrar()
	Juego.dialogo.emit("Matriarca", "La luz... se siente tibia otra vez...")
	Juego.dialogo.emit("Nix", "¡El último Eco! Tómalo, Aurora, y crucemos el portal.")
