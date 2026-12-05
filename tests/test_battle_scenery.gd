extends Node

const Harness = preload("res://tests/test_online_rewards_release.gd")
const OUT = "res://temp/qa/deck-home-world-20261205/battle/"
var game: Harness.TestApp
var viewport: SubViewport
var failed = 0
var records = []
var save_captures = false


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		get_tree().quit(1)
		return
	var folder = "baseline" if "--baseline" in OS.get_cmdline_user_args() else "candidate"
	save_captures = "--capture" in OS.get_cmdline_user_args()
	if save_captures:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT + folder))
	viewport = SubViewport.new()
	viewport.size = Vector2i(720, 1280)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	game = Harness.TestApp.new()
	viewport.add_child(game)
	game.set_process(false)
	GameAudio.set_music_enabled(false)
	GameAudio.set_sfx_enabled(false)
	await get_tree().process_frame
	for mode in ["classic", "duo", "team", "ffa", "tall-ffa"]:
		viewport.size = Vector2i(720, 1800 if mode == "tall-ffa" else 1280)
		game._layout(viewport.size)
		if mode == "classic":
			game._start_match("1v1_crossroads")
		else:
			game.room_fill_with_ai = true
			if mode == "duo":
				game._start_multiplayer_match("2v2_hourglass", 2)
			else:
				game._start_multiplayer_match("3v3_crossroads" if mode == "team" else "", 3, mode != "team")
		game.toast_timer = 0
		await grab(folder, mode + "-opening")
		var center = game.multiplayer_board_bounds.get_center()
		# Frame a board edge reproducibly even when a new match randomly assigns a base.
		var half_width = game._battle_view_bounds(game.multiplayer_board_bounds).size.x * game._battle_camera_zoom() * 0.5
		await drag(Vector2(330, 600), Vector2(412 + half_width, 640) - game._world_to_canvas(center))
		game.board_pan = game.board_pan.round()
		var initial = game._world_to_canvas(center)
		var before = await grab(folder, mode + "-start")
		var sample_points: Array[Vector2i] = []
		for y in range(165, 980, 5):
			for x in range(12, 540, 5):
				var p = Vector2i(x, y)
				if game.tiles.has(game._tile_at_canvas(Vector2(p))) or game._battle_hud_has_point(Vector2(p)) or game._battle_hud_has_point(Vector2(p) + Vector2(126, 64)):
					continue
				sample_points.append(Vector2i(game.canvas_offset + Vector2(p) * game.canvas_scale))
		await drag(Vector2(330, 600), Vector2(126, 64))
		var delta = Vector2i(((game._world_to_canvas(center) - initial) * game.canvas_scale).round())
		var after = await grab(folder, mode + "-drag")
		var matches = 0
		for p in sample_points:
			var diff = before.get_pixelv(p) - after.get_pixelv(p + delta)
			if maxf(absf(diff.r), maxf(absf(diff.g), absf(diff.b))) <= 2.0 / 255.0:
				matches += 1
		var ratio = float(matches) / maxi(sample_points.size(), 1)
		check(sample_points.size() > 40 and delta.length() > 20 and ratio > 0.94, mode + " background tracks the board")
		var hud = Rect2i(Vector2i(game.canvas_offset) + Vector2i(52, 23), Vector2i(170, 31))
		check(before.get_region(hud).get_data() == after.get_region(hud).get_data(), mode + " wallet stays fixed")
		await drag(Vector2(456, 664), Vector2(-126, -64))
		var returned = await grab(folder, mode + "-return")
		check(before.get_data() == returned.get_data(), mode + " returns to same pixels")
		for corner in [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]:
			await drag(Vector2(330, 600), corner * 7000.0)
			var label = "-limit" if corner == Vector2.ONE else "-limit-%d-%d" % [corner.x, corner.y]
			var edge = await grab(folder, mode + label)
			for point in [Vector2i.ZERO, Vector2i(edge.get_width()-1, 0), Vector2i(0, edge.get_height()-1), edge.get_size()-Vector2i.ONE]:
				var c = edge.get_pixelv(point)
				check(c.a > 0.99 and c.s > 0.12 and c.v < 0.98, mode + " forest reaches corner")
		records.append({"mode":mode, "matching_world_fraction":ratio, "pan_pixels":[delta.x,delta.y], "samples":sample_points.size(), "world_bounds":str(game.multiplayer_board_bounds)})
	print("BATTLE_SCENERY ", JSON.stringify(records), " failures=", failed)
	game.queue_free()
	await get_tree().process_frame
	get_tree().quit(1 if failed else 0)


func drag(at: Vector2, by: Vector2) -> void:
	for step in range(3):
		var event: InputEvent
		if step == 1:
			var motion = InputEventScreenDrag.new()
			motion.position = game.canvas_offset + (at + by) * game.canvas_scale
			motion.relative = by * game.canvas_scale
			event = motion
		else:
			var touch = InputEventScreenTouch.new()
			touch.position = game.canvas_offset + (at if step == 0 else at + by) * game.canvas_scale
			touch.pressed = step == 0
			event = touch
		viewport.push_input(event, true)
		await get_tree().process_frame


func grab(folder: String, id: String) -> Image:
	game.queue_redraw()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image = viewport.get_texture().get_image()
	if save_captures:
		check(image.save_png(OUT + folder + "/" + id + ".png") == OK, id)
	return image


func check(ok: bool, label: String) -> void:
	if not ok:
		failed += 1
		push_error(label)
