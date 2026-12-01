# Imprime el tamaño (AABB) de cada modelo importado. Uso: godot --headless -s res://herramientas/medir_modelos.gd
extends SceneTree

func _aabb(n: Node, xf: Transform3D) -> AABB:
	var caja := AABB()
	var vacia := true
	var t := xf
	if n is Node3D:
		t = xf * (n as Node3D).transform
	if n is MeshInstance3D and (n as MeshInstance3D).mesh:
		var b := t * (n as MeshInstance3D).mesh.get_aabb()
		caja = b
		vacia = false
	for h in n.get_children():
		var c := _aabb(h, t)
		if c.size != Vector3.ZERO:
			caja = c if vacia else caja.merge(c)
			vacia = false
	return caja

func _initialize() -> void:
	for carpeta in ["res://modelos/armas", "res://modelos/personajes", "res://modelos/mazmorra", "res://modelos/naturaleza"]:
		for f in DirAccess.get_files_at(carpeta):
			if not (f.ends_with(".glb") or f.ends_with(".fbx")):
				continue
			var escena: PackedScene = load(carpeta + "/" + f)
			var n := escena.instantiate()
			var c := _aabb(n, Transform3D())
			print("%-40s pos=(%.2f,%.2f,%.2f) tam=(%.2f,%.2f,%.2f)" % [f, c.position.x, c.position.y, c.position.z, c.size.x, c.size.y, c.size.z])
			n.free()
	quit()
