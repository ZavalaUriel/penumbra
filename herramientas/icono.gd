# Genera el ícono del juego: Aurora con su pistola sobre un fondo morado.
# Uso: xvfb-run godot -s res://herramientas/icono.gd -- salida.png
extends SceneTree

func _initialize() -> void:
	await process_frame
	var vista := SubViewport.new()
	vista.size = Vector2i(512, 512)
	vista.transparent_bg = false
	vista.msaa_3d = Viewport.MSAA_4X
	vista.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vista)
	var mundo := Node3D.new()
	vista.add_child(mundo)
	var amb := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.05, 0.02, 0.08)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.45, 0.7)
	env.glow_enabled = true
	amb.environment = env
	mundo.add_child(amb)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-30, -35, 0)
	sol.light_color = Color(1.0, 0.85, 0.7)
	mundo.add_child(sol)
	var borde := OmniLight3D.new()
	borde.position = Vector3(1.2, 1.6, -1.2)
	borde.light_color = Color(0.7, 0.3, 1.0)
	borde.light_energy = 3.0
	mundo.add_child(borde)
	var aurora := ModeloAnimado.new()
	mundo.add_child(aurora)
	aurora.cargar(load("res://modelos/personajes/aurora_mage.glb"), 1.0,
			["Spellbook", "Spellbook_open", "1H_Wand", "2H_Staff", "Mage_Hat"])
	aurora.rotation.y = PI - 0.5
	aurora.reproducir("1H_Ranged_Aiming")
	var mano := aurora.buscar("handslot_r")
	var pistola: Node3D = load("res://modelos/armas/Revolver_1.fbx").instantiate()
	pistola.scale = Vector3.ONE * 0.14
	pistola.position = Vector3(0.05, 0.05, 0)
	mano.add_child(pistola)
	var cam := Camera3D.new()
	mundo.add_child(cam)
	cam.fov = 32
	cam.position = Vector3(0.9, 1.9, 4.6)
	cam.look_at(Vector3(0.15, 1.45, 0))
	cam.current = true
	await create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	vista.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	quit()
