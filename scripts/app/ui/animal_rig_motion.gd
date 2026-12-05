extends RefCounted
## Shared player for the meshes sampled from the editable Rigby2D characters.
## Safe to call from an existing CanvasItem draw pass, including modal previews.

const FOLDER = "res://assets/animal_rigs/"
const ACTIONS = ["idle", "move", "attack", "reveal"]
const MESH_CACHE_LIMIT = 512
static var _available: Dictionary = {}
static var _characters: Dictionary = {}
static var _meshes: Dictionary = {}
static var _mesh_order: Array[String] = []
static var _release_connected = false


static func _release_resources() -> void:
	_mesh_order.clear()
	_meshes.clear()
	_characters.clear()
	_available.clear()
	_release_connected = false


static func has_rig(card_id: String) -> bool:
	if not _available.has(card_id):
		_available[card_id] = card_id.is_valid_identifier() and FileAccess.file_exists(FOLDER + card_id + ".json")
	return _available[card_id]


static func _character(id: String) -> Dictionary:
	if not has_rig(id):
		return {}
	if _characters.has(id):
		return _characters[id]
	var json = JSON.parse_string(FileAccess.get_file_as_string(FOLDER + id + ".json"))
	if not json is Dictionary:
		_available[id] = false
		return {}
	var texture = load(str(json.texture)) as Texture2D
	if texture == null or json.bounds.size() != 4 or json.uv.size() % 2 != 0:
		_available[id] = false
		return {}
	var box = Rect2(json.bounds[0], json.bounds[1], json.bounds[2], json.bounds[3])
	var original = Vector2(json.source_size[0], json.source_size[1])
	var uv = PackedVector2Array()
	for i in range(0, json.uv.size(), 2):
		var point = Vector2(json.uv[i], json.uv[i + 1])
		uv.append((box.position + point * box.size) / original)
	var data = {"size": box.size, "texture": texture, "uv": uv, "indices": PackedInt32Array(json.indices), "clips": {}}
	for action in ACTIONS:
		var clip: Dictionary = json.actions.get(action, {})
		if clip.is_empty():
			continue
		var bytes = Marshalls.base64_to_raw(clip.vertices)
		var intervals = int(clip.intervals)
		if intervals > 0 and float(clip.duration) > 0.0 and bytes.size() == (intervals + 1) * uv.size() * 4:
			data.clips[action] = {"seconds": float(clip.duration), "intervals": intervals, "bytes": bytes}
	_characters[id] = data
	return data


static func duration(id: String, action: String) -> float:
	var data = _character(id)
	return float(data.get("clips", {}).get(action, {}).get("seconds", 0.0))


static func _frame_mesh(id: String, action: String, frame: int, data: Dictionary, clip: Dictionary) -> ArrayMesh:
	var key = "%s/%s/%d" % [id, action, frame]
	if _meshes.has(key):
		return _meshes[key]
	var count: int = data.uv.size()
	var vertices = PackedVector2Array()
	vertices.resize(count)
	var bytes: PackedByteArray = clip.bytes
	var offset = frame * count * 4
	for i in range(count):
		vertices[i] = Vector2(bytes.decode_s16(offset), bytes.decode_s16(offset + 2)) / 16.0
		offset += 4
	var arrays = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = data.uv
	arrays[Mesh.ARRAY_INDEX] = data.indices
	var mesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	if _mesh_order.size() >= MESH_CACHE_LIMIT:
		_meshes.erase(_mesh_order.pop_front())
	_mesh_order.append(key)
	_meshes[key] = mesh
	return mesh


static func draw(canvas: CanvasItem, id: String, action: String, time_seconds: float, target: Rect2, tint: Color = Color.WHITE, flip_h: bool = false) -> bool:
	if not target.has_area():
		return false
	if not _release_connected and canvas.is_inside_tree():
		canvas.get_tree().root.tree_exiting.connect(_release_resources, CONNECT_ONE_SHOT)
		_release_connected = true
	var data = _character(id)
	var clip: Dictionary = data.get("clips", {}).get(action, {})
	if clip.is_empty():
		return false
	var seconds: float = clip.seconds
	var time = maxf(0.0, time_seconds)
	if action == "idle" or action == "move":
		time = fmod(time, seconds)
	var frame = roundi(clampf(time / seconds, 0.0, 1.0) * clip.intervals)
	var size: Vector2 = data.size
	var scale_factor = minf(target.size.x / size.x, target.size.y / size.y)
	var origin = Vector2(target.get_center().x - size.x * scale_factor * 0.5, target.end.y - size.y * scale_factor)
	var axis_x = Vector2.RIGHT * scale_factor
	if flip_h:
		origin.x += size.x * scale_factor
		axis_x = -axis_x
	var placement = Transform2D(axis_x, Vector2.DOWN * scale_factor, origin)
	canvas.draw_mesh(_frame_mesh(id, action, frame, data, clip), data.texture, placement, tint)
	return true
