class_name Efectos
extends RefCounted
# Efectos visuales reutilizables: un estallido de partículas de luz y
# un texto flotante (por ejemplo, los puntos ganados) que sube y se desvanece,
# y la traza de luz que deja una bala (versión 2.0).


static func estallido(padre: Node, posicion: Vector3, color: Color, cantidad := 24, tamano := 0.08) -> void:
	var particulas := CPUParticles3D.new()
	var malla := SphereMesh.new()
	malla.radius = tamano
	malla.height = tamano * 2.0
	malla.radial_segments = 6
	malla.rings = 3
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	material.vertex_color_use_as_albedo = true
	malla.material = material
	particulas.mesh = malla
	particulas.amount = cantidad
	particulas.one_shot = true
	particulas.explosiveness = 0.95
	particulas.lifetime = 0.7
	particulas.direction = Vector3.UP
	particulas.spread = 180.0
	particulas.initial_velocity_min = 2.0
	particulas.initial_velocity_max = 5.0
	particulas.gravity = Vector3(0, -4, 0)
	particulas.scale_amount_min = 0.6
	particulas.scale_amount_max = 1.2
	var curva := Curve.new()
	curva.add_point(Vector2(0, 1))
	curva.add_point(Vector2(1, 0))
	particulas.scale_amount_curve = curva
	padre.add_child(particulas)
	particulas.global_position = posicion
	particulas.emitting = true
	particulas.get_tree().create_timer(1.2).timeout.connect(particulas.queue_free)


static func texto_flotante(padre: Node, posicion: Vector3, texto: String, color: Color) -> void:
	var etiqueta := Label3D.new()
	etiqueta.text = texto
	etiqueta.modulate = color
	etiqueta.outline_modulate = Color(0.08, 0.03, 0.15, 0.9)
	etiqueta.font_size = 56
	etiqueta.outline_size = 14
	etiqueta.pixel_size = 0.008
	etiqueta.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	etiqueta.no_depth_test = true  # se lee aunque quede detrás de algo
	etiqueta.render_priority = 10
	padre.add_child(etiqueta)
	etiqueta.global_position = posicion
	var tween := etiqueta.create_tween().set_parallel()
	tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(etiqueta, "position:y", etiqueta.position.y + 1.3, 0.9) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(etiqueta, "scale", Vector3.ONE * 1.25, 0.12).from(Vector3.ONE * 0.4)
	tween.tween_property(etiqueta, "modulate:a", 0.0, 0.35).set_delay(0.55)
	tween.chain().tween_callback(etiqueta.queue_free)


## Línea brillante desde la boca del arma hasta donde pegó la bala; dura un instante.
static func traza(padre: Node, desde: Vector3, hasta: Vector3) -> void:
	var largo := desde.distance_to(hasta)
	if largo < 0.2:
		return
	var linea := MeshInstance3D.new()
	var cilindro := CylinderMesh.new()
	cilindro.top_radius = 0.012
	cilindro.bottom_radius = 0.012
	cilindro.height = largo
	cilindro.radial_segments = 4
	cilindro.rings = 1
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(1.0, 0.9, 0.6, 0.85)
	cilindro.material = material
	linea.mesh = cilindro
	linea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	padre.add_child(linea)
	var medio := (desde + hasta) * 0.5
	var eje := (hasta - desde).normalized()
	var otro := Vector3.UP if absf(eje.dot(Vector3.UP)) < 0.99 else Vector3.RIGHT
	var x := eje.cross(otro).normalized()
	linea.global_transform = Transform3D(Basis(x, eje, x.cross(eje)), medio)
	var tween := linea.create_tween()
	tween.tween_property(material, "albedo_color:a", 0.0, 0.07)
	tween.tween_callback(linea.queue_free)
