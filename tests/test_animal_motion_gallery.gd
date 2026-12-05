extends Node
## GPU + native button coverage. Optional --gallery-evidence=<directory> exports a bounded set of PNGs/JSON.
const Base = preload("res://tests/test_online_rewards_release.gd")
const RENDERER_PATH = "res://scripts/app/ui/animal_rig_motion.gd"
const ACTIONS = ["idle", "move", "attack", "reveal"]
const BUTTONS = ["Idle", "Move", "Attack", "Reveal"]
var viewport: SubViewport
var app
var gallery
var renderer: Script
var checks: Array = []
var coverage: Array = []
var captures: Array = []
var failures = 0
var evidence = ""
var rig_sources: Array = []
var touch_only = false

func check(value: bool, id: String, actual: Variant = null) -> void:
	checks.append({"id": id, "pass": value, "actual": str(actual)})
	if not value:
		failures += 1
		push_error("ANIMAL_GALLERY_FAIL " + id)

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--gallery-evidence="): evidence = arg.trim_prefix("--gallery-evidence=").trim_suffix("/")
		if arg == "--gallery-touch-only": touch_only = true
	if DisplayServer.get_name() == "headless":
		check(false, "gpu_display_required")
		await finish()
		return
	GameAudio.set_music_enabled(false)
	GameAudio.set_sfx_enabled(false)
	if not ResourceLoader.exists(RENDERER_PATH):
		check(false, "shared_renderer_ready")
		await finish()
		return
	renderer = load(RENDERER_PATH)
	viewport = SubViewport.new()
	viewport.size = Vector2i(720, 1280)
	viewport.gui_embed_subwindows = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	app = Base.TestApp.new()
	viewport.add_child(app)
	await get_tree().process_frame
	app.set_process(false)
	app.screen = "deck"
	var expected: Array[String] = []
	for card in app.cards:
		if renderer.has_rig(String(card.id)):
			expected.append(String(card.id))
			var path = "res://assets/animal_rigs/" + String(card.id) + ".json"
			rig_sources.append({"id":String(card.id), "path":path, "sha256":FileAccess.get_sha256(path)})
	check(not expected.is_empty(), "rig_catalog_is_nonempty", expected.size())
	if expected.is_empty():
		await finish()
		return
	var unowned: String = expected.back()
	app.card_counts[unowned] = 0
	app.selected_card_id = unowned
	await frame()
	await capture("deck-entry")
	await mouse(app.canvas_offset + app._animal_motion_gallery_button_rect().get_center() * app.canvas_scale)
	check(app._is_animal_motion_gallery_open(), "actual_deck_entry_opens_gallery")
	gallery = app.animal_motion_gallery
	await frame()
	check(gallery.available_ids() == expected, "every_rig_is_listed_in_source_order", gallery.available_ids().size())
	check(gallery.current_card_id() == unowned and app._card_total_count(unowned) == 0, "unowned_selected_animal_is_available")
	check(gallery.playback_snapshot().rendered, "shared_renderer_draws_actual_preview")
	if touch_only:
		viewport.size = Vector2i(360, 640)
		await frame()
		await raw_touch_list_probe()
		await finish()
		return
	var deck_selection = app.selected_card_id
	await mouse(app.canvas_offset + app._deck_slot_rect(0).get_center() * app.canvas_scale)
	check(app.selected_card_id == deck_selection and app.screen == "deck", "overlay_blocks_underlying_deck_hit_target")
	for i in range(ACTIONS.size()):
		await click(BUTTONS[i])
		check(gallery.playback_snapshot().action == ACTIONS[i], "native_action_button_" + ACTIONS[i])
		await capture(ACTIONS[i])
	await click("Move")
	await click("Pause")
	var paused_time = gallery.elapsed
	for i in range(8): await get_tree().process_frame
	check(not gallery.playing and is_equal_approx(gallery.elapsed, paused_time), "native_pause_freezes_time")
	await capture("paused")
	await click("Replay")
	check(gallery.playing and gallery.elapsed < 0.20, "native_replay_restarts_and_plays", gallery.elapsed)
	await click("CharacterPicker")
	check(gallery.character_list.visible, "native_character_picker_opens")
	await capture("character-list")
	await mouse(gallery.character_rows.get_child(0).get_global_rect().get_center())
	await frame()
	check(gallery.current_card_id() == expected.front() and not gallery.character_list.visible, "native_character_picker_changes_animal_and_closes", gallery.current_card_id())
	await click("CharacterPicker")
	for i in range(18):
		var wheel = InputEventMouseButton.new()
		wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
		wheel.pressed = true
		wheel.factor = 4.0
		wheel.position = gallery.get_node("%CharacterScroll").get_global_rect().get_center()
		viewport.push_input(wheel, true)
		var wheel_release = wheel.duplicate()
		wheel_release.pressed = false
		viewport.push_input(wheel_release, true)
		await get_tree().process_frame
	await frame()
	var last_row: Control = gallery.character_rows.get_child(expected.size() - 1)
	check(gallery.get_node("%CharacterScroll").get_global_rect().encloses(last_row.get_global_rect()), "native_scroll_reaches_last_animal")
	await capture("character-list-end")
	await mouse(last_row.get_global_rect().get_center())
	check(gallery.current_card_id() == expected.back() and not gallery.character_list.visible, "native_scroll_last_animal_selects")
	var seen: Array[String] = []
	for n in range(expected.size()):
		var id = gallery.current_card_id()
		seen.append(id)
		for i in range(ACTIONS.size()):
			await click(BUTTONS[i])
			var snapshot: Dictionary = gallery.playback_snapshot()
			var passed = snapshot.card_id == id and snapshot.action == ACTIONS[i] and snapshot.rendered and snapshot.duration > 0.0
			coverage.append({"id": id, "action": ACTIONS[i], "pass": passed, "duration": snapshot.duration})
			if not passed: check(false, "full_cast_" + id + "_" + ACTIONS[i], snapshot)
		await click("Next")
	var sorted_seen = seen.duplicate()
	var sorted_expected = expected.duplicate()
	sorted_seen.sort()
	sorted_expected.sort()
	check(sorted_seen == sorted_expected, "native_next_cycles_complete_cast_without_duplicates", seen.size())
	check(coverage.size() == expected.size() * 4 and coverage.all(func(row): return row["pass"]), "every_rig_action_renders", coverage.size())
	for name in ["Attack", "Reveal"]:
		await click(name)
		var deadline = Time.get_ticks_msec() + 5000
		while gallery.playing and Time.get_ticks_msec() < deadline:
			await get_tree().process_frame
		var completed_time: float = gallery.elapsed
		for i in range(4): await get_tree().process_frame
		check(not gallery.playing and is_equal_approx(completed_time, gallery.elapsed) and is_equal_approx(gallery.elapsed, gallery.playback_snapshot().duration), "one_shot_ends_and_holds_" + name)
	for size in [Vector2i(360, 640), Vector2i(720, 1600), Vector2i(1280, 720)]:
		viewport.size = size
		await frame()
		var panel_rect: Rect2 = gallery.panel.get_global_rect()
		check(Rect2(Vector2.ZERO, Vector2(size)).encloses(panel_rect), "panel_fits_" + str(size), panel_rect)
		for name in ["Close", "Previous", "CharacterPicker", "Next", "Idle", "Move", "Attack", "Reveal", "Pause", "Replay"]:
			var button: Control = gallery.get_node("%" + name)
			check(panel_rect.encloses(button.get_global_rect()) and button.size.y >= 44.0, "touch_target_" + name + "_" + str(size), button.get_global_rect())
		await capture("layout-%dx%d" % [size.x, size.y])
		if size.x == 360:
			check(Input.emulate_mouse_from_touch, "mobile_mouse_emulation_enabled")
			await touch("Move")
			check(gallery.action == "move", "mobile_emulated_tap_selects_action")
			await touch("Pause")
			check(not gallery.playing, "mobile_emulated_tap_pauses")
			await raw_touch_list_probe()
	viewport.size = Vector2i(720, 1280)
	await frame()
	await click("Close")
	check(not app._is_animal_motion_gallery_open() and app.screen == "deck", "native_close_returns_to_deck")
	await mouse(app.canvas_offset + app._animal_motion_gallery_button_rect().get_center() * app.canvas_scale)
	check(app._is_animal_motion_gallery_open(), "gallery_reopens")
	await click("Attack")
	var before_focus_id: String = gallery.current_card_id()
	app.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	app.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	await frame()
	check(app._is_animal_motion_gallery_open() and gallery.action == "attack" and gallery.current_card_id() == before_focus_id, "application_switch_retains_gallery_selection")
	await key(KEY_ESCAPE)
	check(not app._is_animal_motion_gallery_open(), "escape_closes_gallery_first")
	await finish()

func raw_touch_list_probe() -> void:
	await click("CharacterPicker")
	var scroll: ScrollContainer = gallery.get_node("%CharacterScroll")
	var selected: String = gallery.current_card_id()
	var rect = scroll.get_global_rect()
	for i in range(14):
		var start = rect.position + rect.size * Vector2(0.5, 0.82)
		var end = rect.position + rect.size * Vector2(0.5, 0.18)
		await raw_list_touch(start, true)
		var drag = InputEventScreenDrag.new()
		drag.index = 0
		drag.position = end
		drag.relative = end - start
		viewport.push_input(drag, true)
		await get_tree().process_frame
		await raw_list_touch(end, false)
	await frame()
	check(scroll.scroll_vertical > 200, "raw_touch_drag_scrolls_list", scroll.scroll_vertical)
	check(gallery.current_card_id() == selected and gallery.character_list.visible, "drag_does_not_select_animal")
	var last: Control = gallery.character_rows.get_child(gallery.character_rows.get_child_count() - 1)
	check(rect.encloses(last.get_global_rect()), "touch_drag_reaches_last_animal", last.get_global_rect())
	await capture("mobile-list-drag")
	if rect.encloses(last.get_global_rect()):
		await raw_list_touch(last.get_global_rect().get_center(), true)
		await raw_list_touch(last.get_global_rect().get_center(), false)
		check(gallery.current_card_id() == gallery.available_ids().back() and not gallery.character_list.visible, "touch_tap_last_animal_selects")
	if gallery.character_list.visible: await click("CloseList")

func raw_list_touch(point: Vector2, pressed: bool) -> void:
	var event = InputEventScreenTouch.new()
	event.index = 0
	event.pressed = pressed
	event.position = point
	viewport.push_input(event, true)
	await get_tree().process_frame

func frame() -> void:
	if is_instance_valid(app):
		app.toast_timer = 0
		app.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame

func click(name: String) -> void:
	var button: Control = gallery.get_node("%" + name)
	await mouse(button.get_global_rect().get_center())

func mouse(point: Vector2) -> void:
	var motion = InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	viewport.push_input(motion, true)
	await get_tree().process_frame
	for pressed in [true, false]:
		var event = InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = point
		event.global_position = point
		viewport.push_input(event, true)
		await get_tree().process_frame
	await frame()

func touch(name: String) -> void:
	var button: Control = gallery.get_node("%" + name)
	for pressed in [true, false]:
		var event = InputEventScreenTouch.new()
		event.index = 0
		event.pressed = pressed
		event.position = button.get_global_rect().get_center()
		viewport.push_input(event, true)
		# push_input bypasses the OS backend. Include its ordinary touch-to-mouse event pair.
		var mouse_event = InputEventMouseButton.new()
		mouse_event.device = InputEvent.DEVICE_ID_EMULATION
		mouse_event.button_index = MOUSE_BUTTON_LEFT
		mouse_event.pressed = pressed
		mouse_event.position = event.position
		mouse_event.global_position = event.position
		viewport.push_input(mouse_event, true)
		await get_tree().process_frame
	await frame()

func key(code: Key) -> void:
	for pressed in [true, false]:
		var event = InputEventKey.new()
		event.keycode = code
		event.pressed = pressed
		viewport.push_input(event, true)
		await get_tree().process_frame


func capture(id: String) -> void:
	if evidence.is_empty(): return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(evidence))
	await frame()
	await RenderingServer.frame_post_draw
	var image = viewport.get_texture().get_image()
	var path = evidence + "/" + id + ".png"
	check(image.save_png(path) == OK, "capture_" + id)
	captures.append({"id": id, "path": path, "sha256": FileAccess.get_sha256(path), "size": [image.get_width(), image.get_height()]})

func finish() -> void:
	var report = {"request_id": "REQ-20261205-ANIMAL-RIG", "checks": checks, "failures": failures, "coverage": coverage, "captures": captures, "rig_sources":rig_sources, "viewer_sha256": FileAccess.get_sha256("res://scripts/app/ui/animal_motion_gallery.gd"), "scene_sha256": FileAccess.get_sha256("res://scenes/ui/animal_motion_gallery.tscn"), "renderer_sha256": FileAccess.get_sha256(RENDERER_PATH) if ResourceLoader.exists(RENDERER_PATH) else "missing", "main_sha256": FileAccess.get_sha256("res://scripts/app/main.gd"), "test_sha256": FileAccess.get_sha256("res://tests/test_animal_motion_gallery.gd"), "engine": Engine.get_version_info(), "renderer": RenderingServer.get_current_rendering_method(), "boundary": "GPU SubViewport and native mouse/key events. Mobile taps pair synthetic ScreenTouch with the platform-equivalent emulated mouse event; no physical device claim. Isolated game state, no server or player-profile writes; not exported-device acceptance."}
	if not evidence.is_empty():
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(evidence))
		var file = FileAccess.open(evidence + "/report.json", FileAccess.WRITE)
		file.store_string(JSON.stringify(report, "\t"))
		file.close()
	print("ANIMAL_GALLERY checks=%d failures=%d rig_actions=%d captures=%d" % [checks.size(), failures, coverage.size(), captures.size()])
	if is_instance_valid(app): app.queue_free()
	await get_tree().process_frame
	get_tree().quit(1 if failures else 0)
