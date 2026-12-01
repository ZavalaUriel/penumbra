class_name Decorado
extends RefCounted
# Decorado de los niveles (versión 1.1). Se aplica al cargar cada nivel:
#  - Cambia los árboles, hongos y columnas hechos con formas básicas por modelos 3D
#    (Kenney Nature Kit y KayKit Dungeon, licencia CC0). Las colisiones originales se
#    conservan, así que el recorrido del nivel no cambia.
#  - Reparte pasto, flores, rocas, estatuas y escombros sobre el suelo, lejos de los
#    objetos del juego. Estos adornos no tienen colisión: nunca estorban al jugador.
# Usa una semilla fija, así el nivel se ve igual cada vez que se juega.

const N := "res://modelos/naturaleza/"
const M := "res://modelos/mazmorra/"

const ARBOLES_BOSQUE := ["tree_default_dark", "tree_oak_dark", "tree_detailed_dark",
		"tree_fat_darkh", "tree_thin_dark", "tree_pineTallA_detailed", "tree_pineTallB_detailed"]
const HONGOS := ["mushroom_redGroup", "mushroom_tanGroup", "mushroom_redTall", "mushroom_tanTall",
		"mushroom_red", "mushroom_tan"]
const PEQUENOS_BOSQUE := ["grass", "grass_large", "grass_leafs", "grass_leafsLarge", "flower_purpleA",
		"flower_purpleC", "mushroom_red", "mushroom_tanGroup", "rock_smallA", "plant_bush",
		"plant_bushDetailed", "stump_old", "log"]
const MEDIANOS_BOSQUE := ["rock_largeA", "rock_largeC", "rock_tallC", "log_large", "stump_roundDetailed",
		"plant_bushLarge"]
const PEQUENOS_RUINAS := ["grass", "grass_large", "grass_leafsLarge", "flower_yellowA", "flower_purpleA",
		"flower_redB", "stone_smallA", "rock_smallC", "rock_smallFlatA", "plant_bush"]
const MEDIANOS_RUINAS := ["statue_columnDamaged", "statue_column", "statue_head", "statue_obelisk",
		"statue_ring", "stone_largeA", "stone_largeC", "stone_tallB"]
const GRANDES_RUINAS := ["rubble_half", "sword_shield_broken", "candle_triple", "banner_thin_white"]


static func aplicar(nivel: Node3D, tema: String) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(nivel.name)
	var escenario := nivel.get_node_or_null("Escenario")
	if escenario == null:
		return
	var adornos := Node3D.new()
	adornos.name = "Adornos"
	nivel.add_child(adornos)
	match tema:
		"bosque":
			if escenario.has_node("Arboles"):
				_reemplazar_grupos(escenario.get_node("Arboles"), adornos, ARBOLES_BOSQUE, 1.0, rng)
			if escenario.has_node("Hongos"):
				_reemplazar_grupos(escenario.get_node("Hongos"), adornos, HONGOS, 1.15, rng)
			_esparcir(nivel, adornos, PEQUENOS_BOSQUE, 260, Vector2(1.4, 2.6), 2.0, rng)
			_esparcir(nivel, adornos, MEDIANOS_BOSQUE, 40, Vector2(2.2, 3.4), 3.5, rng)
		"ruinas":
			_cambiar_columnas(escenario, adornos)
			_esparcir(nivel, adornos, PEQUENOS_RUINAS, 220, Vector2(1.4, 2.6), 2.0, rng)
			_esparcir(nivel, adornos, MEDIANOS_RUINAS, 34, Vector2(1.8, 2.6), 3.5, rng)
			_esparcir(nivel, adornos, GRANDES_RUINAS, 10, Vector2(0.55, 0.75), 5.0, rng)


static func _modelo(ruta: String) -> Node3D:
	var escena: PackedScene = load(ruta)
	return escena.instantiate()


## Agrupa las mallas que forman cada árbol u hongo (tronco + copa) por su posición,
## las oculta y pone en su lugar un modelo del mismo tamaño.
static func _reemplazar_grupos(contenedor: Node, destino: Node3D, nombres: Array, ajuste: float,
		rng: RandomNumberGenerator) -> void:
	var grupos: Array = []  # cada grupo: [centro_xz, y_min, y_max]
	for malla: MeshInstance3D in contenedor.find_children("*", "MeshInstance3D", true, false):
		if malla.mesh == null:
			continue
		var caja := malla.global_transform * malla.mesh.get_aabb()
		var centro := Vector2(caja.get_center().x, caja.get_center().z)
		var encontrado := false
		for g in grupos:
			if g[0].distance_to(centro) < 1.3:
				g[1] = minf(g[1], caja.position.y)
				g[2] = maxf(g[2], caja.end.y)
				encontrado = true
				break
		if not encontrado:
			grupos.append([centro, caja.position.y, caja.end.y])
		malla.visible = false
	for g in grupos:
		var nombre: String = nombres[rng.randi() % nombres.size()]
		var modelo := _modelo(N + nombre + ".glb")
		var alto_modelo := _alto(modelo)
		var escala: float = (g[2] - g[1]) / maxf(alto_modelo, 0.1) * ajuste
		destino.add_child(modelo)
		modelo.global_position = Vector3(g[0].x, g[1], g[0].y)
		modelo.rotation.y = rng.randf() * TAU
		modelo.scale = Vector3.ONE * escala


## Las columnas de piedra lisas (cilindros altos) se cambian por pilares labrados.
static func _cambiar_columnas(escenario: Node, destino: Node3D) -> void:
	for malla: MeshInstance3D in escenario.find_children("*", "MeshInstance3D", true, false):
		var cilindro := malla.mesh as CylinderMesh
		if cilindro == null or cilindro.height < 2.5 or absf(cilindro.top_radius - cilindro.bottom_radius) > 0.05:
			continue
		if malla.global_basis.y.dot(Vector3.UP) < 0.95:
			continue  # columnas caídas: se quedan como están
		var caja := malla.global_transform * cilindro.get_aabb()
		malla.visible = false
		var pilar := _modelo(M + "pillar.glb")
		destino.add_child(pilar)
		pilar.global_position = Vector3(caja.get_center().x, caja.position.y, caja.get_center().z)
		var ancho := cilindro.top_radius * 2.4 / 1.5
		pilar.scale = Vector3(ancho, caja.size.y / 4.0, ancho)


## Reparte adornos sin colisión sobre el suelo, lejos de los objetos del juego.
static func _esparcir(nivel: Node3D, destino: Node3D, nombres: Array, cantidad: int,
		escala: Vector2, separacion: float, rng: RandomNumberGenerator) -> void:
	var limites := _limites(nivel)
	var evitar := _puntos_a_evitar(nivel)
	var espacio := nivel.get_world_3d().direct_space_state
	var cache := {}
	var colocados := 0
	var intentos := 0
	while colocados < cantidad and intentos < cantidad * 12:
		intentos += 1
		var x := rng.randf_range(limites.position.x, limites.end.x)
		var z := rng.randf_range(limites.position.z, limites.end.z)
		var consulta := PhysicsRayQueryParameters3D.create(Vector3(x, 40, z), Vector3(x, -10, z), 1)
		var golpe := espacio.intersect_ray(consulta)
		if golpe.is_empty() or golpe.normal.y < 0.9:
			continue
		var cuerpo_golpe: Node = golpe.collider
		if cuerpo_golpe.get_parent().name in ["Arboles", "Hongos"]:
			continue  # no poner adornos encima de los troncos
		var punto: Vector3 = golpe.position
		var cerca := false
		for p: Vector3 in evitar:
			if Vector2(p.x, p.z).distance_to(Vector2(punto.x, punto.z)) < separacion and absf(p.y - punto.y) < 4.0:
				cerca = true
				break
		if cerca:
			continue
		var nombre: String = nombres[rng.randi() % nombres.size()]
		var ruta: String = (M if ResourceLoader.exists(M + nombre + ".glb") else N) + nombre + ".glb"
		if not cache.has(ruta):
			cache[ruta] = load(ruta)
		var modelo: Node3D = cache[ruta].instantiate()
		destino.add_child(modelo)
		modelo.global_position = punto
		modelo.rotation.y = rng.randf() * TAU
		modelo.scale = Vector3.ONE * rng.randf_range(escala.x, escala.y)
		colocados += 1


static func _limites(nivel: Node3D) -> AABB:
	var caja := AABB()
	var primero := true
	for forma: CollisionShape3D in nivel.get_node("Escenario").find_children("*", "CollisionShape3D", true, false):
		if forma.shape == null:
			continue
		var c := forma.global_transform * forma.shape.get_debug_mesh().get_aabb()
		caja = c if primero else caja.merge(c)
		primero = false
	return caja


## Posiciones de todo lo que el jugador usa: objetos, enemigos, áreas y su punto de inicio.
static func _puntos_a_evitar(nivel: Node3D) -> Array[Vector3]:
	var lista: Array[Vector3] = []
	for n in nivel.find_children("*", "Node3D", true, false):
		if n.get_parent() == nivel.get_node("Escenario") and n is StaticBody3D:
			continue
		if n is Area3D or n is CharacterBody3D or n is AnimatableBody3D or n.is_in_group("ecos") \
				or n.name in ["Portal", "Nix"]:
			lista.append(n.global_position)
	return lista


static func _alto(nodo: Node) -> float:
	var alto := 0.0
	for m: MeshInstance3D in nodo.find_children("*", "MeshInstance3D", true, false):
		if m.mesh:
			alto = maxf(alto, m.mesh.get_aabb().end.y)
	return alto
