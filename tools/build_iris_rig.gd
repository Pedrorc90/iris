extends SceneTree
## Genera scenes/player/iris_rig.tscn desde assets/art/iris/iris_rig.json.
## Uso: godot --headless --path . --script res://tools/build_iris_rig.gd
## Vuelve a ejecutarlo si cambian las piezas o el JSON; no edites el .tscn a mano.

const RIG_JSON := "res://assets/art/iris/iris_rig.json"
const ART_DIR := "res://assets/art/iris/"
const OUT_SCENE := "res://scenes/player/iris_rig.tscn"
## Las piezas están dibujadas al doble del tamaño de juego.
const RIG_SCALE := 0.5
## Estado que se ve al arrancar; el cambio entre estados llega en la tarea 3.
const START_STATE := "capucha_vigilia"
## Lado aproximado de cada celda de la malla, en px del rig.
const MESH_CELL := 8.0
## Media anchura de la franja donde se mezclan los dos huesos (codo, rodilla, cintura), en px del rig.
const BLEND_HALF := 10.0

## Piezas de una sola malla que doblan entre dos huesos: [hueso de arriba, hueso de abajo].
const SKINNED := {
	"arm_back": ["arm_back_upper", "arm_back_lower"],
	"arm_front": ["arm_front_upper", "arm_front_lower"],
	"leg_back": ["leg_back_thigh", "leg_back_shin"],
	"leg_front": ["leg_front_thigh", "leg_front_shin"],
	"gown": ["torso", "hips"],
}


func _init() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(RIG_JSON))
	var bones_data: Dictionary = data["bones"]
	var root := Node2D.new()
	root.name = "IrisRig"
	root.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var skeleton := Skeleton2D.new()
	skeleton.name = "Skeleton"
	skeleton.scale = Vector2.ONE * RIG_SCALE
	root.add_child(skeleton)

	var bones := {}
	# Los padres van antes que los hijos en el JSON; por si acaso, se crean en varias pasadas.
	while bones.size() < bones_data.size():
		for bone_name: String in bones_data:
			if bones.has(bone_name):
				continue
			var parent_name = bones_data[bone_name]["parent"]
			if parent_name != null and not bones.has(parent_name):
				continue
			var bone := Bone2D.new()
			bone.name = bone_name.to_pascal_case()
			var rest := _rest(bone_name, bones_data)
			var parent: Node = skeleton
			if parent_name != null:
				parent = bones[parent_name]
				rest -= _rest(parent_name, bones_data)
			bone.position = rest
			bone.rest = Transform2D(0.0, rest)
			bone.set_autocalculate_length_and_angle(false)
			bone.set_length(16.0)
			parent.add_child(bone)
			bones[bone_name] = bone

	var visible_pieces: Array = data["states"][START_STATE]
	for entry: Array in data["pieces"]:
		var piece_name: String = entry[0]
		var info: Dictionary = entry[1]
		var pair := _skinned_pair(piece_name)
		var node: Node2D
		if pair.is_empty():
			node = _make_sprite(piece_name, info)
			node.position = -_rest(info["parent"], bones_data)
			bones[info["parent"]].add_child(node)
		else:
			node = _make_skinned(piece_name, info, pair, bones_data)
			skeleton.add_child(node)
		node.visible = piece_name in visible_pieces

	# Remiendos: un hueco por slot en la manta, con todas las variantes ocultas hasta la tarea 3.
	var patch_files := Array(DirAccess.get_files_at(ART_DIR)).filter(
		func(f: String) -> bool: return f.begins_with("patch_") and f.ends_with(".svg"))
	var slots: Array = data["patch_slots"]
	for i in slots.size():
		var slot := Node2D.new()
		slot.name = "PatchSlot%d" % (i + 1)
		slot.position = _vec(slots[i]["pos"]) - _rest("cloak", bones_data)
		slot.rotation_degrees = slots[i]["rot_deg"]
		slot.scale = Vector2.ONE * float(slots[i]["scale"])
		bones["cloak"].add_child(slot)
		for file: String in patch_files:
			var sprite := Sprite2D.new()
			sprite.name = file.get_basename().to_pascal_case()
			sprite.texture = load(ART_DIR + file)
			sprite.z_index = 2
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


## Pareja de huesos si la pieza es de malla con pesos (por su nombre o el de su familia), si no vacía.
func _skinned_pair(piece_name: String) -> Array:
	for key: String in SKINNED:
		if piece_name == key or piece_name.begins_with(key + "_"):
			return SKINNED[key]
	return []


func _make_sprite(piece_name: String, info: Dictionary) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.name = piece_name.to_pascal_case()
	sprite.texture = load(info["file"])
	sprite.centered = false
	sprite.offset = _vec(info["offset"])
	sprite.z_index = int(info["z"])
	return sprite


## Malla en rejilla sobre la textura, en coordenadas del rig (el Polygon2D cuelga del Skeleton2D sin transformar).
## Cada vértice pesa en el hueso de abajo según lo lejos que quede de la articulación a lo largo del hueso de arriba.
func _make_skinned(piece_name: String, info: Dictionary, pair: Array, bones_data: Dictionary) -> Polygon2D:
	var poly := Polygon2D.new()
	poly.name = piece_name.to_pascal_case()
	poly.texture = load(info["file"])
	poly.z_index = int(info["z"])
	var origin := _vec(info["offset"])
	var size := _vec(info["size"])
	var tex_scale := poly.texture.get_size() / size
	var cols := maxi(1, ceili(size.x / MESH_CELL))
	var rows := maxi(1, ceili(size.y / MESH_CELL))

	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	for r in rows + 1:
		for c in cols + 1:
			var local := Vector2(size.x * c / cols, size.y * r / rows)
			points.append(origin + local)
			uvs.append(local * tex_scale)
	var cells: Array = []
	for r in rows:
		for c in cols:
			var i := r * (cols + 1) + c
			cells.append(PackedInt32Array([i, i + 1, i + cols + 2, i + cols + 1]))
	poly.polygon = points
	poly.uv = uvs
	poly.polygons = cells

	var upper_start := _rest(pair[0], bones_data)
	var joint := _rest(pair[1], bones_data)
	# Eje del hueso de arriba; si los dos huesos nacen en el mismo punto (torso y caderas), la vertical.
	var axis := (joint - upper_start).normalized() if joint != upper_start else Vector2.DOWN
	var upper_w := PackedFloat32Array()
	var lower_w := PackedFloat32Array()
	for p in points:
		var along := (p - joint).dot(axis)
		var w := smoothstep(-BLEND_HALF, BLEND_HALF, along)
		lower_w.append(w)
		upper_w.append(1.0 - w)
	poly.skeleton = NodePath("..")
	poly.add_bone(_bone_path(pair[0], bones_data), upper_w)
	poly.add_bone(_bone_path(pair[1], bones_data), lower_w)
	return poly


## Ruta del hueso desde el Skeleton2D, p. ej. «Torso/ArmFrontUpper».
func _bone_path(bone_name: String, bones_data: Dictionary) -> NodePath:
	var parts: Array[String] = []
	var current = bone_name
	while current != null:
		parts.push_front(String(current).to_pascal_case())
		current = bones_data[current]["parent"]
	return NodePath("/".join(parts))


func _rest(bone_name: String, bones_data: Dictionary) -> Vector2:
	return _vec(bones_data[bone_name]["rest"])


func _own(node: Node, owner_node: Node) -> void:
	for child in node.get_children():
		child.owner = owner_node
		_own(child, owner_node)


func _vec(a: Array) -> Vector2:
	return Vector2(a[0], a[1])
