extends SceneTree
## Prueba del rig de Iris · C, la soñadora (Fase 2, tarea 1), sin ventana.
## Uso: godot --headless --path . --script tests/test_rig.gd
## Sale con código 0 si todo pasa y 1 si algo falla.

const RIG_JSON := "res://assets/art/iris/iris_rig.json"
const START_STATE := "capucha_vigilia"
## Piezas de malla con pesos y sus dos huesos.
const SKINNED := {
	"ArmBack": ["ArmBackUpper", "ArmBackLower"],
	"ArmFront": ["ArmFrontUpper", "ArmFrontLower"],
	"LegBack": ["LegBackThigh", "LegBackShin"],
	"LegFront": ["LegFrontThigh", "LegFrontShin"],
	"GownInk": ["Torso", "Hips"],
}
## Ángulo de doblado para comprobar que la malla sigue al hueso de abajo.
const BEND_DEG := 60.0

var _fallos := 0


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, que: String) -> void:
	print(("OK    " if ok else "FALLO ") + que)
	if not ok:
		_fallos += 1


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


## Posición de un vértice tras el skinning, en coordenadas del Skeleton2D (lo mismo que hace la GPU).
func _skinned(poly: Polygon2D, skeleton: Skeleton2D, i: int) -> Vector2:
	var out := Vector2.ZERO
	var total := 0.0
	for b in poly.get_bone_count():
		var w: float = poly.get_bone_weights(b)[i]
		if w == 0.0:
			continue
		var bone: Bone2D = skeleton.get_node(poly.get_bone_path(b))
		var pose := skeleton.global_transform.affine_inverse() * bone.global_transform
		out += w * (pose * bone.get_skeleton_rest().affine_inverse() * poly.polygon[i])
		total += w
	return out / total


## Caja de las piezas visibles en coordenadas de Iris (sin el diapasón, que sobresale).
func _body_rect(iris: Node2D, rig: Node) -> Rect2:
	var rect := Rect2()
	var first := true
	for item: Node2D in rig.find_children("*", "", true, false):
		if not (item is Sprite2D or item is Polygon2D) or not item.is_visible_in_tree():
			continue
		var r: Rect2 = item.get_rect() if item is Sprite2D else Rect2(item.polygon[0], item.polygon[-1] - item.polygon[0])
		var to_iris := iris.global_transform.affine_inverse() * item.global_transform
		for corner in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
			var p: Vector2 = to_iris * corner
			rect = Rect2(p, Vector2.ZERO) if first else rect.expand(p)
			first = false
	return rect


func _run() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(RIG_JSON))
	var scene: Node = load("res://scenes/levels/bosque_prueba.tscn").instantiate()
	root.add_child(scene)
	var iris: Iris = scene.get_node("Iris")
	await _frames(30)
	var rig: Node2D = iris.get_node("Body/Rig")
	var skeleton: Skeleton2D = rig.get_node("Skeleton")
	# Las animaciones (tarea 2) mueven los huesos: se paran y se vuelve a la pose de reposo para medir el rig.
	iris.get_node("IrisAnimator").process_mode = Node.PROCESS_MODE_DISABLED
	iris.get_node("AnimationPlayer").stop()
	for bone: Bone2D in skeleton.find_children("*", "Bone2D", true, false):
		bone.transform = bone.rest
	await _frames(1)

	# Huesos y jerarquía.
	var bones := skeleton.find_children("*", "Bone2D", true, false)
	_check(bones.size() == data["bones"].size(), "%d huesos (esperados %d)" % [bones.size(), data["bones"].size()])
	var hierarchy_ok := true
	for bone_name: String in data["bones"]:
		var bone := skeleton.find_child(bone_name.to_pascal_case(), true, false)
		var parent_name = data["bones"][bone_name]["parent"]
		var expected_parent := "Skeleton" if parent_name == null else String(parent_name).to_pascal_case()
		if bone == null or bone.get_parent().name != expected_parent:
			hierarchy_ok = false
			print("      hueso %s mal colgado" % bone_name)
	_check(hierarchy_ok, "cada hueso cuelga del padre del JSON")
	_check(is_equal_approx(skeleton.scale.x, 0.5), "Skeleton2D a escala 0,5")

	# Todas las piezas montadas; solo se ve el estado de arranque.
	var visible_names: Array = data["states"][START_STATE]
	var all_ok := true
	var state_ok := true
	for entry: Array in data["pieces"]:
		# El diapasón comparte nombre con su hueso: se buscan solo pintables.
		var found := skeleton.find_children(String(entry[0]).to_pascal_case(), "", true, false).filter(
			func(n: Node) -> bool: return n is Sprite2D or n is Polygon2D)
		var piece: Node2D = found[0] if not found.is_empty() else null
		if piece == null:
			all_ok = false
			print("      falta %s" % entry[0])
			continue
		if piece.visible != (entry[0] in visible_names):
			state_ok = false
			print("      %s visible=%s" % [entry[0], piece.visible])
	_check(all_ok, "las %d piezas del JSON están montadas" % data["pieces"].size())
	_check(state_ok, "solo se ven las %d piezas de %s" % [visible_names.size(), START_STATE])
	var patches := skeleton.find_children("Patch*", "Sprite2D", true, false)
	_check(patches.size() == 4 * 5 and patches.all(func(p: Sprite2D) -> bool: return not p.visible),
		"4 huecos de remiendo con 5 variantes ocultas (%d)" % patches.size())
	var fork: Sprite2D = skeleton.find_children("Fork", "Sprite2D", true, false)[0]
	_check(fork.get_parent() is Bone2D and fork.get_parent().name == "Fork", "el diapasón cuelga del hueso Fork")

	# Brazos, piernas y camisón: una malla con pesos a sus dos huesos.
	var skin_ok := true
	for poly_name: String in SKINNED:
		var poly := skeleton.find_child(poly_name, false, false) as Polygon2D
		var ok := poly != null and poly.get_bone_count() == 2
		if ok:
			for b in 2:
				ok = ok and String(poly.get_bone_path(b)).ends_with(SKINNED[poly_name][b])
			for i in poly.polygon.size():
				ok = ok and is_equal_approx(poly.get_bone_weights(0)[i] + poly.get_bone_weights(1)[i], 1.0)
		if not ok:
			skin_ok = false
			print("      %s mal pesado" % poly_name)
	_check(skin_ok, "brazos, piernas y camisón son Polygon2D con pesos que suman 1 a sus dos huesos")

	# Cada pieza cae donde la dibujó el SVG: su viewBox está en coordenadas del rig.
	var placed_ok := true
	var re := RegEx.create_from_string(r'viewBox="([-\d.]+) ([-\d.]+)')
	for item: Node2D in skeleton.find_children("*", "", true, false):
		if not (item is Sprite2D or item is Polygon2D) or item.name.begins_with("Patch"):
			continue
		var m := re.search(FileAccess.get_file_as_string(item.texture.resource_path))
		var expected := Vector2(float(m.get_string(1)), float(m.get_string(2)))
		var to_skel := skeleton.global_transform.affine_inverse() * item.global_transform
		var got: Vector2 = to_skel * (item.offset if item is Sprite2D else item.polygon[0])
		if got.distance_to(expected) > 0.5:
			placed_ok = false
			print("      %s en %s, su viewBox empieza en %s" % [item.name, got, expected])
	_check(placed_ok, "cada pieza cae en su viewBox")

	# Doblar codo y rodilla: la punta sigue al hueso de abajo y la malla no se abre.
	var bend_ok := true
	for poly_name: String in ["ArmFront", "LegBack"]:
		var poly: Polygon2D = skeleton.find_child(poly_name, false, false)
		var lower: Bone2D = skeleton.find_child(SKINNED[poly_name][1], true, false)
		var rest_tip := poly.polygon[-1]
		lower.rotation_degrees = BEND_DEG
		var tip := _skinned(poly, skeleton, poly.polygon.size() - 1)
		# Solo gira el hueso de abajo: la punta gira lo mismo alrededor de la articulación.
		var joint := lower.get_skeleton_rest().origin
		var expected_tip := joint + (rest_tip - joint).rotated(deg_to_rad(BEND_DEG))
		var max_gap := 0.0
		for c in poly.polygons:
			var cell: PackedInt32Array = c
			for k in 4:
				var a := _skinned(poly, skeleton, cell[k])
				var b := _skinned(poly, skeleton, cell[(k + 1) % 4])
				max_gap = maxf(max_gap, a.distance_to(b))
		lower.rotation_degrees = 0.0
		var ok := tip.distance_to(expected_tip) < 0.5 and max_gap < 4.0 * 8.0
		print("      %s: punta a %.2f px de la esperada, lado de celda máximo %.1f px" % [poly_name, tip.distance_to(expected_tip), max_gap])
		bend_ok = bend_ok and ok
	_check(bend_ok, "al doblar %.0f° codo y rodilla, la malla sigue al hueso sin abrirse" % BEND_DEG)

	# Tamaño: dibujada a unos 330 px, en pantalla la mitad más márgenes transparentes.
	var rect := _body_rect(iris, rig)
	_check(absf(rect.size.y - 165.0) <= 10.0, "Iris mide %.0f px con márgenes (165 ±10)" % rect.size.y)

	# Colisión intacta y giro con facing.
	var collision: CollisionShape2D = iris.get_node("Collision")
	var capsule := collision.shape as CapsuleShape2D
	_check(collision.position == Vector2(0, -64) and capsule.radius == 22.0 and capsule.height == 128.0, "colisión sin cambios")
	Input.action_press("move_left")
	await _frames(5)
	Input.action_release("move_left")
	_check(iris.facing == -1 and rig.global_transform.x.x < 0.0, "el rig se gira al mirar a la izquierda")

	quit(1 if _fallos > 0 else 0)

