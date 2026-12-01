# Arte para la portada del empaque: Aurora apunta con su revólver y detrás se
# levanta la Matriarca entre las columnas. Uso: xvfb-run godot -s res://herramientas/portada.gd -- salida.png
extends SceneTree

func _initialize() -> void:
	await process_frame
	var vista := SubViewport.new()
	vista.size = Vector2i(1200, 1600)
	vista.msaa_3d = Viewport.MSAA_4X
	vista.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vista)
	var mundo := Node3D.new()
	vista.add_child(mundo)
	var amb := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var cielo := Sky.new()
	var mat := ProceduralSkyMaterial.new()
	mat.sky_top_color = Color(0.05, 0.02, 0.1)
	mat.sky_horizon_color = Color(0.55, 0.12, 0.3)
	mat.ground_horizon_color = Color(0.3, 0.07, 0.18)
	mat.ground_bottom_color = Color(0.02, 0.0, 0.04)
	cielo.sky_material = mat
	env.sky = cielo
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.8
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.fog_enabled = true
	env.fog_light_color = Color(0.18, 0.05, 0.14)
	env.fog_density = 0.012
	amb.environment = env
	mundo.add_child(amb)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-25, -40, 0)
	sol.light_color = Color(1.0, 0.8, 0.65)
	sol.light_energy = 1.2
	sol.shadow_enabled = true
	mundo.add_child(sol)
	var piso := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(80, 80)
	var piedra := StandardMaterial3D.new()
	piedra.albedo_color = Color(0.25, 0.18, 0.28)
	plano.material = piedra
	piso.mesh = plano
	mundo.add_child(piso)
	for i in 6:
		var col: Node3D = load("res://modelos/mazmorra/pillar_decorated.glb").instantiate()
		col.position = Vector3(-9 + i * 3.6, 0, -9 - (i % 2) * 2.0)
		col.scale = Vector3.ONE * 1.3
		mundo.add_child(col)
	var matriarca := ModeloAnimado.new()
	mundo.add_child(matriarca)
	matriarca.cargar(load("res://modelos/personajes/sombra_mage.glb"), 2.6)
	matriarca.position = Vector3(0.6, 0, -6.5)
	matriarca.rotation.y = PI + 0.25  # de frente a la cámara
	matriarca.reproducir("Spellcasting")
	var oscuro := StandardMaterial3D.new()
	oscuro.albedo_color = Color(0.2, 0.1, 0.16)
	oscuro.emission_enabled = true
	oscuro.emission = Color(0.8, 0.05, 0.3)
	oscuro.emission_energy_multiplier = 0.25
	for m in matriarca.mallas():
		if not m.name.ends_with("Eyes"):
			m.material_override = oscuro
	var rojo := OmniLight3D.new()
	rojo.position = Vector3(0.6, 6, -4.5)
	rojo.light_color = Color(1.0, 0.2, 0.4)
	rojo.light_energy = 2.0
	rojo.omni_range = 9.0
	mundo.add_child(rojo)
	var aurora := ModeloAnimado.new()
	mundo.add_child(aurora)
	aurora.cargar(load("res://modelos/personajes/aurora_mage.glb"), 1.0,
			["Spellbook", "Spellbook_open", "1H_Wand", "2H_Staff", "Mage_Hat"])
	aurora.position = Vector3(-0.4, 0, 1.2)
	aurora.rotation.y = PI - 0.75  # de frente, en guardia
	aurora.reproducir("2H_Ranged_Aiming")
	var arma: Node3D = load("res://modelos/armas/AssaultRifle_1.fbx").instantiate()
	arma.scale = Vector3.ONE * 0.27
	arma.position = Vector3(0.05, 0.05, 0)
	aurora.buscar("handslot_r").add_child(arma)
	var calida := OmniLight3D.new()
	calida.position = Vector3(1.5, 2.5, 3.5)
	calida.light_color = Color(1.0, 0.85, 0.6)
	calida.light_energy = 2.5
	calida.omni_range = 7.0
	mundo.add_child(calida)
	var cam := Camera3D.new()
	mundo.add_child(cam)
	cam.fov = 48
	cam.position = Vector3(2.6, 2.4, 7.5)
	cam.look_at(Vector3(-0.2, 2.6, -3.0))
	cam.current = true
	await create_timer(1.5).timeout
	await RenderingServer.frame_post_draw
	vista.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	quit()
