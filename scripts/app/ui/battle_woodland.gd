extends RefCounted
## Terrain and scenery share the board camera; their world size is independent of map bounds.

const MEADOW = preload("res://assets/ui/approved/pages/battle_meadow.svg")
const GROVES = preload("res://assets/ui/approved/pages/battle_groves.webp")
const MEADOW_SPAN = 680.0
const GROVE_SPAN = 164.0
const ATLAS_CELL = 320


static func draw(canvas: CanvasItem, viewport: Rect2, origin: Vector2, zoom: float) -> void:
	var world = Rect2((viewport.position - origin) / zoom, viewport.size / zoom)
	var tile_size = Vector2.ONE * MEADOW_SPAN * zoom
	for y in range(floori(world.position.y / MEADOW_SPAN), ceili(world.end.y / MEADOW_SPAN)):
		for x in range(floori(world.position.x / MEADOW_SPAN), ceili(world.end.x / MEADOW_SPAN)):
			var corner = origin + Vector2(x, y) * tile_size
			canvas.draw_texture_rect(MEADOW, Rect2(corner, tile_size), false)
	# Pad by one cell so larger trees can enter from outside the visible area.
	for y in range(floori(world.position.y / GROVE_SPAN) - 1, ceili(world.end.y / GROVE_SPAN) + 1):
		for x in range(floori(world.position.x / GROVE_SPAN) - 1, ceili(world.end.x / GROVE_SPAN) + 1):
			var pattern = hash(Vector2i(x, y)) & 0x7fffffff
			if pattern % 7 < 2:
				continue
			var offset = Vector2(24 + (pattern >> 4) % 114, 28 + (pattern >> 11) % 112)
			var foot = origin + (Vector2(x, y) * GROVE_SPAN + offset) * zoom
			var size = (72.0 + (pattern >> 19) % 55) * zoom
			var sprite = (pattern >> 12) % 6
			var source = Rect2(Vector2(sprite % 3, floori(sprite / 3.0)) * ATLAS_CELL, Vector2.ONE * ATLAS_CELL)
			canvas.draw_texture_rect_region(GROVES, Rect2(foot - Vector2(size * 0.5, size), Vector2.ONE * size), source)
