extends SceneTree
## Genera scenes/player/iris_rig.tscn desde assets/art/iris/iris_rig.json.
## Uso: godot --headless --path . --script res://tools/build_iris_rig.gd
## Vuelve a ejecutarlo si cambian las piezas o el JSON; no edites el .tscn a mano.

const RIG_JSON := "res://assets/art/iris/iris_rig.json"
const OUT_SCENE := "res://scenes/player/iris_rig.tscn"
## Las piezas están dibujadas al doble del tamaño de juego.
const RIG_SCALE := 0.5
## Piezas que cuelgan del hueso «cape» para que la capa pueda ondear sola (decisión F2-01 1A).
const CAPE_PIECES := ["cape_ink", "cape_knot"]
const CAPE_PREFIX := "cape_glass_"
const PATCH_PREFIX := "patch_"


func _init() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(RIG_JSON))
	var root := Node2D.new()
	root.name = "IrisRig"
	root.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var skeleton := Skeleton2D.new()
	skeleton.name = "Skeleton"
	skeleton.scale = Vector2.ONE * RIG_SCALE
	root.add_child(skeleton)

	var bones_data: Dictionary = data["bones"]
	var bones := {}
	# Los padres van antes que los hijos en el JSON; por si acaso, se crean en varias pasadas.
	while bones.size() < bones_data.size():
		for bone_name: String in bones_data:
			if bones.has(bone_name):
				continue
			var info: Dictionary = bones_data[bone_name]
			var parent_name = info["parent"]
			if parent_name != null and not bones.has(parent_name):
				continue
			var bone := Bone2D.new()
			bone.name = _pascal(bone_name)
			var rest := _vec(info["rest"])
			var parent: Node = skeleton
			if parent_name != null:
				parent = bones[parent_name]
				rest -= _vec(bones_data[parent_name]["rest"])
			bone.position = rest
			bone.rest = Transform2D(0.0, rest)
			bone.set_autocalculate_length_and_angle(false)
			bone.set_length(16.0)
			parent.add_child(bone)
			bones[bone_name] = bone

	var visible_pieces: Array = data["states"]["vigilia"]
	var pieces: Dictionary = data["pieces"]
	for piece_name: String in pieces:
		var info: Dictionary = pieces[piece_name]
		if piece_name.begins_with(PATCH_PREFIX):
			continue
		var bone_name := _bone_for(piece_name, info, bones)
		var sprite := _make_sprite(piece_name, info)
		sprite.position = _vec(info["pivot"]) - _global_rest(bone_name, bones_data)
		sprite.visible = piece_name in visible_pieces or not _is_state_piece(piece_name, data["states"])
		bones[bone_name].add_child(sprite)

	# Remiendos: un hueco por slot, con todas las variantes ocultas hasta la tarea 3.
	var slots: Array = data["patch_slots"]
	for i in slots.size():
		var slot := Node2D.new()
		slot.name = "PatchSlot%d" % (i + 1)
		slot.position = _vec(slots[i]["pos"]) - _global_rest("cape", bones_data)
		slot.rotation_degrees = slots[i]["rot_deg"]
		bones["cape"].add_child(slot)
		for piece_name: String in pieces:
			if not piece_name.begins_with(PATCH_PREFIX):
				continue
			var sprite := _make_sprite(piece_name, pieces[piece_name])
			sprite.visible = false
			slot.add_child(sprite)

	_own(root, root)
	var scene := PackedScene.new()
	var err := scene.pack(root)
	if err == OK:
		err = ResourceSaver.save(scene, OUT_SCENE)
	print("iris_rig: %d huesos, guardado en %s (%s)" % [bones.size(), OUT_SCENE, error_string(err)])
	root.free()
	quit(0 if err == OK else 1)


## Hueso del que cuelga la pieza: el suyo si existe (brazos, piernas, diapasón), el de la capa para la capa,
## y si no, el padre que indica el JSON.
func _bone_for(piece_name: String, info: Dictionary, bones: Dictionary) -> String:
	if bones.has(piece_name):
		return piece_name
	if piece_name in CAPE_PIECES or piece_name.begins_with(CAPE_PREFIX):
		return "cape"
	return info["parent"]


func _make_sprite(piece_name: String, info: Dictionary) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.name = _pascal(piece_name)
	sprite.texture = load(info["file"])
	sprite.centered = false
	sprite.offset = _vec(info["offset"])
	sprite.z_index = int(info["z"])
	return sprite


## Si la pieza cambia entre vigilia y sueño (si no, se ve siempre).
func _is_state_piece(piece_name: String, states: Dictionary) -> bool:
	for state: String in states:
		for entry: String in states[state]:
			if entry == piece_name or (entry.ends_with("<paleta>") and piece_name.begins_with(entry.trim_suffix("<paleta>"))):
				return true
	return false


func _global_rest(bone_name: String, bones_data: Dictionary) -> Vector2:
	return _vec(bones_data[bone_name]["rest"])


func _own(node: Node, owner_node: Node) -> void:
	for child in node.get_children():
		child.owner = owner_node
		_own(child, owner_node)


func _vec(a: Array) -> Vector2:
	return Vector2(a[0], a[1])


func _pascal(snake: String) -> String:
	return snake.to_pascal_case()
