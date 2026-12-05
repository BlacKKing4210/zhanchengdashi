extends RefCounted
## Paint the fixed hex ground in a single canvas draw. Camera translation lives
## in the draw transform, so panning never remeshes the board.

const Rules = preload("res://scripts/app/systems/board_rules.gd")
const BattleSkin = preload("res://scripts/app/ui/handdrawn_ui_skin.gd")
const SEAM = Color("f5e8c4")
const HALF_LINE_WIDTH = 0.9
var keys: Array = []
var palette = PackedByteArray()
var geometry: ArrayMesh
var palette_image: Image
var palette_texture: ImageTexture
var shape_config: Array = []


func draw(app: CanvasItem, tiles: Dictionary, axial: bool, origin: Vector2, zoom: float, team_mode: bool, seed_value: int) -> void:
	if tiles.is_empty():
		return
	var config = [axial, origin, zoom]
	var layout_changed = tiles.size() != keys.size() or config != shape_config
	var colors_changed = false
	var i = 0
	for key in tiles:
		if layout_changed:
			break
		if key != keys[i]:
			layout_changed = true
			break
		var index = _color_index(tiles[key], team_mode, seed_value)
		if index != palette[i]:
			palette[i] = index
			palette_image.set_pixel(i, 0, BattleSkin.TERRAIN_COLORS[index])
			colors_changed = true
		i += 1
	if layout_changed:
		shape_config = config
		_rebuild(app, tiles, zoom, team_mode, seed_value)
	elif colors_changed:
		palette_texture.update(palette_image)
	var shift: Vector2 = app._world_to_canvas(Vector2.ZERO)
	app.draw_mesh(geometry, palette_texture, Transform2D(0.0, shift))


static func _color_index(tile: Dictionary, team_mode: bool, seed_value: int) -> int:
	var owner = Rules.visual_owner(tile)
	if owner == 0 and int(tile.get("eliminated_team", 0)) != 0:
		return 3
	return BattleSkin.terrain_index(owner, team_mode, seed_value)


func _rebuild(app: CanvasItem, tiles: Dictionary, zoom: float, team_mode: bool, seed_value: int) -> void:
	keys = tiles.keys()
	palette.resize(keys.size())
	var vertices = PackedVector2Array()
	var colors = PackedColorArray()
	var uv = PackedVector2Array()
	var indices = PackedInt32Array()
	var palette_width = keys.size() + 1
	palette_image = Image.create(palette_width, 1, false, Image.FORMAT_RGBA8)
	palette_image.set_pixel(keys.size(), 0, SEAM)
	var stroke_uv = Vector2((keys.size() + 0.5) / palette_width, 0.5)
	var corners: PackedVector2Array = app._hex_points(Vector2.ZERO)
	# Adjacent hexes share the stroke. Mitered inside/outside vertices leave
	# an opaque seam and a subpixel antialias fringe on the outer map edges.
	var adjust = 1.0 / cos(PI / 6.0)
	var layers = [-(HALF_LINE_WIDTH + 0.45) * adjust, -(HALF_LINE_WIDTH - 0.45) * adjust,
		(HALF_LINE_WIDTH - 0.45) * adjust, (HALF_LINE_WIDTH + 0.45) * adjust]
	for i in keys.size():
		var key = keys[i]
		var center: Vector2 = app._battle_view_vector(app._hex_center(key)) * zoom
		var color_id = _color_index(tiles[key], team_mode, seed_value)
		palette[i] = color_id
		palette_image.set_pixel(i, 0, BattleSkin.TERRAIN_COLORS[color_id])
		var fill_uv = Vector2((i + 0.5) / palette_width, 0.5)
		var base = vertices.size()
		for point in corners:
			vertices.append(center + point)
			colors.append(Color.WHITE)
			uv.append(fill_uv)
		for k in range(1, 5):
			indices.append_array(PackedInt32Array([base, base + k, base + k + 1]))
		var ring_start = vertices.size()
		for band in layers.size():
			var color = Color.WHITE
			if band == 0 or band == 3:
				color.a = 0.0
			for point in corners:
				vertices.append(center + point + point.normalized() * layers[band])
				colors.append(color)
				uv.append(stroke_uv)
		for band in range(3):
			for k in range(6):
				var a = ring_start + band*6 + k
				var b = ring_start + band*6 + (k+1)%6
				indices.append_array(PackedInt32Array([a,b,b+6,a,b+6,a+6]))
	var arrays = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = indices
	geometry = ArrayMesh.new()
	geometry.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	palette_texture = ImageTexture.create_from_image(palette_image)
