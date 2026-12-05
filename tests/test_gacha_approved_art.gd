extends Node
## Real viewport input, real roll/grant/queue; isolated from network and saves.
const Main = preload("res://scripts/app/main.gd")
const OUT = "res://temp/qa/approved-art-20261205/gacha/"

class TestApp extends Main:
	var text_probe: Array = []
	func _auto_login_saved_account_on_startup() -> void: pass
	func _setup_online_room() -> void: pass
	func _load_rank_database() -> void: _ensure_rank_database_shape()
	func _save_rank_database() -> void: pass
	func _update_server_profile_sync(_delta: float) -> void: pass
	func _draw_text_native(label: String, rect: Rect2, size: int, color: Color, alignment: HorizontalAlignment) -> void:
		text_probe.append({"text": label, "rect": rect, "size": size})
		super._draw_text_native(label, rect, size, color, alignment)
	func _draw() -> void:
		text_probe.clear()
		super._draw()

var app: TestApp
var viewport: SubViewport
var catalog: Array = []
var checks = 0
var failures = 0
var gpu = false
var mode = "candidate"
var observations: Array = []
var captures: Array = []
var source_start: Dictionary = {}


func source_hashes() -> Dictionary:
	var result: Dictionary = {}
	for file in ["scripts/app/main.gd", "scripts/app/ui/gacha_view.gd", "scripts/app/ui/gacha_effects.gd", "scripts/app/ui/gacha_new_hero_reveal.gd", "assets/ui/approved/gacha/mouse.webp", "assets/ui/approved/gacha/poster.webp", "assets/ui/approved/gacha/results_foliage.webp", "runtime/config/cards.json", "tests/test_gacha_approved_art.gd"]:
		result[file] = FileAccess.get_sha256("res://" + file)
	return result

func check(ok: bool, label: String, actual: Variant = null) -> void:
	checks += 1
	observations.append({"ok": ok, "label": label, "actual": str(actual)})
	if not ok:
		failures += 1
		push_error("GACHA_APPROVED: " + label + " actual=" + str(actual))

func _ready() -> void:
	source_start = source_hashes()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--receipt="): mode = arg.trim_prefix("--receipt=")
	gpu = DisplayServer.get_name() != "headless"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	GameAudio.set_music_enabled(false)
	GameAudio.set_sfx_enabled(false)
	viewport = SubViewport.new()
	viewport.size = Vector2i(720, 1280)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	app = TestApp.new()
	viewport.add_child(app)
	app.set_process(false)
	await get_tree().process_frame
	catalog = app.cards.duplicate(true)
	app.account_center_open = false
	app.screen = "lobby"
	await tap(app._nav_rect(3).get_center())
	check(app.screen == "gacha", "native navigation reaches actual gacha")
	check(app.has_method("_ensure_gacha"), "approved poster/history presenter integrated")
	if not app.has_method("_ensure_gacha"):
		await capture("before-old-gacha")
		finish()
		return
	await availability_and_history()
	await single_hero_and_duplicates()
	await ten_draw_and_return()
	await account_switch()
	finish()

func fixture(id: String) -> Dictionary:
	for card in catalog:
		if String(card.id) == id: return card.duplicate(true)
	return {}

func reset(pool: Array, tickets: int, owned: Dictionary = {}) -> void:
	app.set_process(false)
	app.cards = pool.duplicate(true)
	app.card_counts = owned.duplicate(true)
	app.card_levels = {}
	app.deck.clear()
	app.gacha_tickets = tickets
	app.wallet_gold = 60
	app.screen = "gacha"
	app.account_center_open = false
	app.gacha_fx_timer = 0
	app.gacha_reveal_timer = 0
	app.gacha_pending_cards.clear()
	app.gacha_card_flip_timers.clear()
	app.gacha_new_card_ids.clear()
	app.last_gacha_cards.clear()
	app.gacha_hero_reveal = null
	app.toast_timer = 0
	app.gacha_view = null
	app._ensure_gacha().enter()
	viewport.size = Vector2i(720, 1280)
	app._layout(viewport.size)

func availability_and_history() -> void:
	reset([fixture("mouse")], 0)
	await capture("11-no-tickets")
	var before: Dictionary = app.card_counts.duplicate(true)
	await tap(app._gacha_draw_rect().get_center())
	await tap(app._gacha_ten_draw_rect().get_center(), true)
	check(app.gacha_tickets == 0 and app.card_counts == before and not app._is_gacha_animating(), "zero tickets cannot spend/grant/start animation")
	await tap(app.gacha_view.history_button_rect().get_center())
	check(app.gacha_view.history_open, "recent-history button opens empty modal")
	await capture("history-empty")
	await tap(app._nav_rect(2).get_center())
	check(app.screen == "gacha" and app.gacha_view.history_open, "history modal blocks underlying battle navigation")
	await key_escape()
	check(not app.gacha_view.history_open and app.screen == "gacha", "Escape returns from history to poster without navigation")
	app.gacha_tickets = 1
	await tap(app._gacha_ten_draw_rect().get_center())
	check(app.gacha_tickets == 1 and app.card_counts == before, "one ticket cannot perform ten draw")
	app.gacha_tickets = 30
	app.toast_timer = 0
	await capture("06-poster")

func single_hero_and_duplicates() -> void:
	reset([fixture("mouse")], 30)
	await tap(app._gacha_draw_rect().get_center())
	check(app.gacha_tickets == 29 and app._card_total_count("mouse") == 1, "real single roll grants one and spends one")
	await capture("07-opening")
	await tap(app._gacha_ten_draw_rect().get_center())
	await tap(app._nav_rect(0).get_center())
	check(app.gacha_tickets == 29 and app.screen == "gacha", "busy phase rejects repeat draw and navigation")
	await until_hero()
	check(app._new_hero_reveal_active(), "first ownership routes to real hero presenter")
	if app._new_hero_reveal_active():
		await tap(Vector2(360, 535), true)
		await advance(0.65)
		check(app.gacha_hero_reveal.stage == "hero", "native reveal input and timer reach hero")
		await capture("09-mouse-hero")
		check(app.gacha_hero_reveal._portrait_texture().resource_path == "res://assets/ui/approved/gacha/mouse.webp", "mouse hero reuses shared high-resolution transparent texture")
		await tap(Vector2(360, 1150), true)
	await advance(0.45)
	check(not app._is_gacha_animating() and app.gacha_view.recent_cards == ["mouse"], "completed single stores actual session history once")
	await tap(app._nav_rect(3).get_center())
	check(not app.gacha_view.results_visible, "active gacha navigation returns results to poster")
	viewport.size = Vector2i(360, 640)
	app._layout(viewport.size)
	await tap(app._gacha_draw_rect().get_center(), true)
	await advance(1.35)
	check(app.gacha_tickets == 28 and app._card_total_count("mouse") == 2 and not app._new_hero_reveal_active(), "360 touch duplicate spends/grants once without new-hero replay")
	check(app.gacha_view.recent_cards == ["mouse", "mouse"], "separate real draw records accumulate newest batch first")
	await tap(app._nav_rect(3).get_center())
	await tap(app.gacha_view.history_button_rect().get_center(), true)
	check(app.gacha_view.history_open and app.gacha_view.recent_cards.size() == 2, "recent-history survives return to poster")
	await tap(app.gacha_view.history_close_rect().get_center(), true)
	check(not app.gacha_view.history_open, "touch close returns to poster")

func ten_draw_and_return() -> void:
	var pool = [fixture("frog"), fixture("ant"), fixture("sparrow"), fixture("rabbit"), fixture("duck"), fixture("snail"), fixture("hamster"), fixture("pigeon"), fixture("parrot")]
	var owned: Dictionary = {}
	for card in pool: owned[card.id] = 1
	reset(pool, 30, owned)
	seed(92625017)
	await tap(app._gacha_ten_draw_rect().get_center(), true)
	var actual: Array = app.gacha_pending_cards.duplicate()
	check(actual.size() == 10 and app.gacha_tickets == 20, "real ten draw produces ten actual IDs and spends ten")
	var inventory: Dictionary = app.card_counts.duplicate(true)
	await advance(3.35)
	check(not app._is_gacha_animating() and app.last_gacha_cards == actual, "all ten animation slots reveal actual granted order")
	check(app.gacha_view.recent_cards == actual and app.card_counts == inventory, "history mirrors actual transaction without regrant")
	check(app.gacha_view.results_visible, "completion reaches approved results layout")
	var rows: Dictionary = {}
	for i in range(10):
		var rect: Rect2 = app._gacha_reward_card_rect(i, 10)
		rows[rect.position.y] = int(rows.get(rect.position.y, 0)) + 1
	check(rows.values() == [2, 3, 3, 2], "ten-card layout preserves2-3-3-2")
	await capture("08-real-ten-result")
	if gpu:
		var picture = viewport.get_texture().get_image()
		check(picture.get_pixel(180, 100).is_equal_approx(Color("fbf5e6")), "approved08 cream title surface restored")
		check(picture.get_pixel(25, 500).is_equal_approx(Color("658a41")), "approved08 quiet green results background restored")
		check(picture.get_pixel(120, 1100).is_equal_approx(picture.get_pixel(392, 1100)), "approved08 both CTA fills match lime at actual pixel positions")
	await tap(app._nav_rect(3).get_center())
	check(not app.gacha_view.results_visible, "approved active-tab route returns ten results to poster")
	await tap(app.gacha_view.history_button_rect().get_center())
	await capture("10-real-recent-history")
	check(app.gacha_view.history_open and app.gacha_view.recent_cards == actual, "modal displays actual ten IDs, not preview fixture")
	await tap(app._gacha_draw_rect().get_center())
	check(app.gacha_tickets == 20 and app.card_counts == inventory, "history consumes taps above underlying spend button")
	await tap(app.gacha_view.history_return_rect().get_center())
	check(not app.gacha_view.history_open, "history return action closes to poster")
	app.cards = [fixture("duck")]
	await tap(app._gacha_draw_rect().get_center())
	await advance(1.35)
	check(app.gacha_view.recent_cards.size() == 10 and app.gacha_view.recent_cards[0] == "duck" and app.gacha_view.recent_cards.slice(1) == actual.slice(0, 9), "latest real draw prepends and bounds session history at ten")
	check(app.wallet_gold == 60, "all presentation and history transitions preserve wallet")

func account_switch() -> void:
	await tap(app._nav_rect(3).get_center())
	await tap(app.gacha_view.history_button_rect().get_center())
	check(not app.gacha_view.recent_cards.is_empty(), "account-isolation fixture has previous-session records")
	app.account_applied_user_id = "SYNTHETIC-QA-SECOND-ACCOUNT"
	app.gacha_view.sync_identity()
	check(app.gacha_view.recent_cards.is_empty() and app.last_gacha_cards.is_empty() and not app.gacha_view.history_open and not app.gacha_view.results_visible, "identity change clears history, results and overlay; no previous-account leak")

func until_hero() -> void:
	app.set_process(true)
	var deadline = Time.get_ticks_msec() + 4000
	while not app._new_hero_reveal_active() and app._is_gacha_animating() and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	app.set_process(false)
	check(Time.get_ticks_msec() < deadline, "real first-ownership queue reaches reveal within bounded time")

func advance(seconds: float) -> void:
	app.set_process(true)
	await get_tree().create_timer(seconds).timeout
	app.set_process(false)

func tap(point: Vector2, touch: bool = false) -> void:
	app._layout(viewport.size)
	for pressed in [true, false]:
		var event: InputEvent
		if touch:
			event = InputEventScreenTouch.new()
			event.index = 0
		else:
			event = InputEventMouseButton.new()
			event.button_index = MOUSE_BUTTON_LEFT
		event.position = app.canvas_offset + point * app.canvas_scale
		event.pressed = pressed
		viewport.push_input(event, true)
		await get_tree().process_frame

func key_escape() -> void:
	var event = InputEventKey.new()
	event.keycode = KEY_ESCAPE
	event.pressed = true
	viewport.push_input(event, true)
	await get_tree().process_frame

func capture(label: String) -> void:
	if not gpu: return
	app.queue_redraw()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var name = mode + "-" + label + ".png"
	check(viewport.get_texture().get_image().save_png(OUT + name) == OK, "GPU capture " + name)
	captures.append(name)
	for item in app.text_probe:
		if item.rect.size.x > 0:
			check(app.font.get_string_size(item.text, HORIZONTAL_ALIGNMENT_LEFT, -1, item.size).x <= item.rect.size.x + 1, "full-size text fits " + item.text)

func finish() -> void:
	var source_end = source_hashes()
	for file in source_start:
		if file != "scripts/app/main.gd": check(source_start[file] == source_end[file], "protected domain source stable during actual test " + file)
	var result = {"checks": checks, "failures": failures, "gpu": gpu, "input": "SubViewport.push_input mouse/touch and real process timers", "observations": observations, "captures": captures, "test_only_account": true, "source_start_sha256": source_start, "source_end_sha256": source_end, "shared_main_stable_during_run": source_start["scripts/app/main.gd"] == source_end["scripts/app/main.gd"]}
	var file = FileAccess.open(OUT + mode + ("-gpu.json" if gpu else "-headless.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(result, "\t"))
	file.close()
	print("GACHA_APPROVED_ART_RESULT checks=%d failures=%d gpu=%s" % [checks, failures, gpu])
	app.queue_free()
	viewport.queue_free()
	get_tree().quit(1 if failures else 0)
