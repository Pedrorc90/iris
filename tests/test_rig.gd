extends SceneTree
## Prueba del rig de Iris (Fase 2, tarea 1), sin ventana.
## Uso: godot --headless --path . --script tests/test_rig.gd
## Sale con código 0 si todo pasa y 1 si algo falla.

const RIG_JSON := "res://assets/art/iris/iris_rig.json"
const DREAM_ONLY := ["eyes_open", "mouth_smile", "hair_clip"]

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


## Caja de las piezas visibles en coordenadas de Iris (sin el diapasón, que sobresale).
func _body_rect(iris: Node2D, rig: Node) -> Rect2:
	var rect := Rect2()
	var first := true
	for sprite: Sprite2D in rig.find_children("*", "Sprite2D", true, false):
		if not sprite.is_visible_in_tree() or sprite.name == "Fork":
			continue
		var to_iris := iris.global_transform.affine_inverse() * sprite.global_transform
		var r := sprite.get_rect()
		for corner in [r.position, r.position + Vector2(r.size.x, 0), r.end, r.position + Vector2(0, r.size.y)]:
			var p: Vector2 = to_iris * corner
			if first:
				rect = Rect2(p, Vector2.ZERO)
				first = false
			else:
				rect = rect.expand(p)
	return rect


func _run() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(RIG_JSON))
	var scene: Node = load("res://scenes/levels/bosque_prueba.tscn").instantiate()
	root.add_child(scene)
	var iris: Iris = scene.get_node("Iris")
	await _frames(30)
	var rig: Node2D = iris.get_node("Body/Rig")
	var skeleton: Skeleton2D = rig.get_node("Skeleton")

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

	# Piezas de vigilia visibles; las de sueño y los remiendos, ocultos.
	var vigil_ok := true
	for piece_name: String in data["states"]["vigilia"]:
		var piece := skeleton.find_child(piece_name.to_pascal_case(), true, false) as Sprite2D
		vigil_ok = vigil_ok and piece != null and piece.visible
	_check(vigil_ok, "piezas de vigilia visibles")
	var dream_hidden := true
	for sprite: Sprite2D in skeleton.find_children("*", "Sprite2D", true, false):
		var n := sprite.name.to_snake_case()
		if n in DREAM_ONLY or n.contains("glass") or n.begins_with("patch"):
			dream_hidden = dream_hidden and not sprite.visible
	_check(dream_hidden, "piezas de sueño y remiendos ocultos")
	_check(skeleton.find_child("CapeInk", true, false).get_parent().name == "Cape", "la capa cuelga del hueso Cape")
	_check(skeleton.find_child("Fork", true, false).get_parent().name == "ArmFrontLower", "el diapasón va en la mano")

	# Cada pieza cae donde la dibujó el SVG: su viewBox está en coordenadas del rig.
	var placed_ok := true
	var re := RegEx.create_from_string(r'viewBox="([-\d.]+) ([-\d.]+)')
	for sprite: Sprite2D in skeleton.find_children("*", "Sprite2D", true, false):
		if sprite.name.begins_with("Patch"):
			continue
		var m := re.search(FileAccess.get_file_as_string(sprite.texture.resource_path))
		var expected := Vector2(float(m.get_string(1)), float(m.get_string(2)))
		var to_skel := skeleton.global_transform.affine_inverse() * sprite.global_transform
		var got: Vector2 = to_skel * sprite.offset
		if got.distance_to(expected) > 0.5:
			placed_ok = false
			print("      %s en %s, su viewBox empieza en %s" % [sprite.name, got, expected])
	_check(placed_ok, "cada pieza cae en su viewBox (pivot + offset)")

	# Tamaño: el pie dibujado acaba a 5,5 px del rig por debajo del origen; el resto es margen transparente.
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
