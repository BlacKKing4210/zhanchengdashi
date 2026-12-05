extends "res://tests/test_gacha_approved_art.gd"
## GPU capture of the same real draw and native input at a fixed timeline.

func _ready() -> void:
	GameAudio.set_music_enabled(false)
	GameAudio.set_sfx_enabled(false)
	gpu = DisplayServer.get_name() != "headless"
	if not gpu:
		get_tree().quit(2)
		return
	var stage_name = "candidate"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--stage="):
			stage_name = arg.trim_prefix("--stage=")
	var folder = "res://temp/qa/gacha-reveal-motion/" + stage_name + "/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	viewport = SubViewport.new()
	viewport.size = Vector2i(720, 1280)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	app = TestApp.new()
	viewport.add_child(app)
	await get_tree().process_frame
	app.set_process(false)
	catalog = app.cards.duplicate(true)
	await record(folder, "mouse", Vector2i(720, 1280), false)
	await record(folder, "bear", Vector2i(360, 800), false)
	await record(folder, "mouse", Vector2i(720, 1280), true)
	print("GACHA_MOTION checks=%d failures=%d" % [checks, failures])
	app.queue_free()
	await get_tree().process_frame
	get_tree().quit(1 if failures else 0)


func record(folder: String, id: String, size: Vector2i, duplicate: bool) -> void:
	reset([fixture(id)], 12, {id: 1} if duplicate else {})
	viewport.size = size
	var prefix = folder + (id + "-duplicate" if duplicate else id)
	await tap(app._gacha_draw_rect().get_center(), true)
	check(app.gacha_tickets == 11 and app._card_total_count(id) == (2 if duplicate else 1), "draw grants this one animal")
	var frame_count = 38 if duplicate else 58
	var tapped = false
	for frame in range(frame_count):
		if not duplicate and not tapped and app._new_hero_reveal_active() and frame >= 21:
			await tap(Vector2(360, 535), true)
			tapped = true
		app.queue_redraw()
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var image = viewport.get_texture().get_image()
		if image.save_png("%s-%03d.png" % [prefix, frame]) != OK:
			check(false, "save reveal frame")
		app._update_gacha_animation(0.04)
		app._ensure_gacha().update()
	if not duplicate:
		check(tapped and app.gacha_hero_reveal.stage == "hero", "native tap leads to hero hold")
		await tap(Vector2(360, 1150), true)
		app._update_gacha_animation(1.0)
		app._ensure_gacha().update()
	check(not app._is_gacha_animating() and app.gacha_tickets == 11 and app.gacha_view.recent_cards == [id], "returns to actual result once")
