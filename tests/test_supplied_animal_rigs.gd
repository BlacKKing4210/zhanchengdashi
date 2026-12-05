extends Node2D
## Run with a real renderer to also capture registration and articulated poses.
const Rig = preload("res://scripts/app/ui/animal_rig_motion.gd")
const ROSTER = "res://output/qa/F-ZC-ANIMAL-ART-001/source_manifest.csv"
const GALLERY = ["rabbit", "dog", "swan", "parrot", "crane", "fox"]
var examples: Array = []
var errors: Array = []


func _ready() -> void:
	var featured = OS.get_environment("RIG_CHECK_CHARACTER")
	var ids: Array[String] = []
	var file = FileAccess.open(ROSTER, FileAccess.READ)
	file.get_csv_line()
	while not file.eof_reached():
		var row = file.get_csv_line()
		if row.size() > 1:
			ids.append(row[0])
	var cards = JSON.parse_string(FileAccess.get_file_as_string("res://runtime/config/cards.json"))
	var total = 0
	var fallback = 0
	for card in cards:
		var id = str(card.id)
		if not str(card.get("art_path", "")).begins_with("res://assets/card_art/animals/"):
			continue
		if not featured.is_empty() and id != featured:
			continue
		var expected = id in ids
		if Rig.has_rig(id) != expected:
			errors.append(id + " source/rig mismatch")
			continue
		if not expected:
			fallback += 1
			continue
		total += 1
		for action in Rig.ACTIONS:
			if Rig.duration(id, action) <= 0:
				errors.append(id + " missing " + action)
		if (featured.is_empty() and id in GALLERY) or id == featured:
			examples.append(card)
	if featured.is_empty() and (total != 40 or fallback != 20):
		errors.append("Expected 40 rigs and 20 fallbacks")
	get_window().content_scale_size = Vector2i(920, 130 * (examples.size() + 1))
	get_window().size = get_window().content_scale_size
	queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var dest = OS.get_environment("RIG_CAPTURE")
		if not dest.is_empty():
			if get_viewport().get_texture().get_image().save_png(dest) != OK:
				errors.append("Capture failed")
	print("ANIMAL_RIG_COVERAGE rigs=", total, " fallback=", fallback, " errors=", errors)
	get_tree().quit(0 if errors.is_empty() else 1)


func _draw() -> void:
	draw_rect(Rect2(0, 0, 920, 1600), Color("#283641"))
	var labels = ["原画", "起始姿势", "待机", "移动", "攻击", "亮相"]
	for i in labels.size():
		draw_string(ThemeDB.fallback_font, Vector2(111 + i * 134, 50), labels[i], HORIZONTAL_ALIGNMENT_CENTER, 126, 21)
	for row in examples.size():
		var card = examples[row]
		var id = str(card.id)
		var tex = load(card.art_path) as Texture2D
		var bounds = Rect2(tex.get_image().get_used_rect())
		var row_y = 70 + row * 130
		draw_string(ThemeDB.fallback_font, Vector2(10, row_y + 68), id, HORIZONTAL_ALIGNMENT_LEFT, -1, 19)
		for col in 6:
			var rect = Rect2(115 + col * 134, row_y, 118, 118)
			if col == 0:
				var size = bounds.size * minf(rect.size.x / bounds.size.x, rect.size.y / bounds.size.y)
				draw_texture_rect_region(tex, Rect2(Vector2(rect.get_center().x - size.x / 2, rect.end.y - size.y), size), bounds)
			else:
				var action = ["idle", "idle", "move", "attack", "reveal"][col - 1]
				var phase = [0, .28, .25, .45, .45][col - 1]
				if not Rig.draw(self, id, action, Rig.duration(id, action) * phase, rect):
					errors.append(id + " failed to draw " + action)
