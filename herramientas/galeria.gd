# Galería de personajes para revisar modelos y materiales.
# Uso: xvfb-run godot -s res://herramientas/galeria.gd -- salida.png
extends SceneTree

func _initialize() -> void:
	await process_frame
	var mundo := Node3D.new()
	root.add_child(mundo)
	var amb := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.25, 0.22, 0.32)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.6, 0.6, 0.7)
	amb.environment = env
	mundo.add_child(amb)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-45, 30, 0)
	sol.shadow_enabled = true
	mundo.add_child(sol)
	var piso := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(30, 30)
	piso.mesh = plano
	mundo.add_child(piso)
	var x := -6.0
	for ruta in ["res://scenes/jugador.tscn", "res://scenes/jugador.tscn", "res://scenes/sombra.tscn", "res://scenes/sombra_mayor.tscn", "res://scenes/matriarca.tscn"]:
		if not ResourceLoader.exists(ruta):
			continue
		var n: Node3D = load(ruta).instantiate()
		mundo.add_child(n)
		n.set_physics_process(false)
		n.position = Vector3(x, 0, 0)
		var m: Node3D = n.get_node("Modelo")
		m.rotation.y = PI
		if n.has_node("Pivote"):
			n.get_node("Pivote/SpringArm3D/Camera3D").current = false
		if n.name == "Aurora":
			n.cuerpo.anim.play("2H_Melee_Idle" if x < -4 else "Running_A")
		x += 3.0
	var cam := Camera3D.new()
	mundo.add_child(cam)
	var cerca := OS.get_cmdline_user_args().size() > 1
	cam.position = Vector3(-4.5, 1.4, 3.2) if cerca else Vector3(0, 2.6, 8.5)
	cam.look_at(Vector3(-4.5, 0.9, 0) if cerca else Vector3(0, 1.4, 0))
	cam.current = true
	await create_timer(1.5).timeout
	for c in mundo.get_children():
		if c is Node3D: print(c.name, ' ', c.global_position, ' vis=', c.is_visible_in_tree())
	print('cam ', root.get_viewport().get_camera_3d().get_path())
	root.get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	quit()
