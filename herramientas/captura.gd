# Toma capturas del juego para la documentación y para revisar los cambios.
# Uso (con pantalla, por ejemplo xvfb-run):
#   godot -s res://herramientas/captura.gd -- "escena|x,y,z|giro|inclinacion|archivo.png|cuadros" ...
# escena: número de nivel (0, 1, 2), una ruta .tscn o "menu". Si x,y,z está vacío no mueve a Aurora.
extends SceneTree

func _initialize() -> void:
	await process_frame
	var juego := root.get_node("Juego")
	for toma in OS.get_cmdline_user_args():
		if not "|" in toma:
			continue
		var p := toma.split("|")
		var escena := p[0]
		if escena.is_valid_int():
			juego.cargar_nivel(int(escena))
		elif escena.begins_with("historia:"):
			juego.mostrar_historia(escena.split(":")[1], -1)
		elif escena == "menu":
			juego.ir_al_menu()
		elif escena.begins_with("res://"):
			juego._cambiar_escena(escena)
		await create_timer(1.5, true, false, true).timeout
		var aurora: Node3D = get_first_node_in_group("jugador")
		if aurora and p.size() > 1 and p[1] != "":
			var c := p[1].split(",")
			aurora.global_position = Vector3(float(c[0]), float(c[1]), float(c[2]))
			aurora.velocity = Vector3.ZERO
		if aurora and p.size() > 2 and p[2] != "":
			aurora.get_node("Pivote").rotation.y = deg_to_rad(float(p[2]))
			aurora.get_node("Modelo").rotation.y = deg_to_rad(float(p[6]) if p.size() > 6 else float(p[2]))
		if aurora and p.size() > 3 and p[3] != "":
			aurora.get_node("Pivote/SpringArm3D").rotation.x = deg_to_rad(float(p[3]))
		var banderas := p[7] if p.size() > 7 else ""
		Input.action_release("apuntar")
		if aurora:
			aurora.primera_persona = banderas.contains("fp")
			if banderas.contains("apuntar"):
				Input.action_press("apuntar")
			for arma in Armas.ORDEN:
				if banderas.contains(arma):
					juego.dar_arma(arma, 10, 10)
			if banderas.contains("espera"):
				await create_timer(3.5, true, false, true).timeout
			if banderas.contains("inmune"):
				aurora.invulnerable = 1000.0
			if banderas.contains("jefe"):
				var m = current_scene.get_node("Matriarca")
				m.activar()
				await create_timer(2.5, true, false, true).timeout
				if banderas.contains("fase2"):
					m.recibir_dano(31, aurora.global_position)
					await create_timer(2.0, true, false, true).timeout
			if banderas.contains("caja"):
				var caja = load("res://scenes/caja_suerte.tscn").instantiate()
				caja.position = aurora.global_position + Vector3(0, 0, -2.5)
				current_scene.add_child(caja)
				await create_timer(0.6, true, false, true).timeout
				caja.abrir()
				await create_timer(0.5, true, false, true).timeout
			if banderas.contains("disparar"):
				await create_timer(0.6, true, false, true).timeout
				aurora.disparar()
				await create_timer(0.03, true, false, true).timeout
		var segundos := float(p[5]) if p.size() > 5 else 1.0
		if banderas == "saltar":
			var esc := InputEventAction.new()
			esc.action = "ui_cancel"
			esc.pressed = true
			Input.parse_input_event(esc)
			await create_timer(0.5, true, false, true).timeout
		if banderas.begins_with("avanzar"):
			for i in int(banderas.substr(7)):
				var ev := InputEventAction.new()
				ev.action = "ui_accept"
				ev.pressed = true
				Input.parse_input_event(ev)
				await create_timer(0.05, true, false, true).timeout
				Input.parse_input_event(ev)
				await create_timer(0.05, true, false, true).timeout
		await create_timer(segundos, true, false, true).timeout
		var img := root.get_viewport().get_texture().get_image()
		img.save_png(p[4])
		Input.action_release("apuntar")
		print("captura: ", p[4])
	quit()
