extends Node
## Actual card pixels and native pointer input; battle selection keeps rarity fill.
const MAIN_PATH = "res://scripts/app/main.gd"
const Main = preload(MAIN_PATH)
const ApprovedPalette = preload("res://scripts/app/ui/handdrawn_ui_skin.gd")
const OUT = "res://temp/qa/deck-home-world-20261205/deck/"

class TestApp extends Main:
	var isolate_nondeck = false
	var isolated_card: Dictionary = {}
	func _auto_login_saved_account_on_startup() -> void: pass
	func _setup_online_room() -> void: pass
	func _load_rank_database() -> void: _ensure_rank_database_shape()
	func _save_rank_database() -> void: pass
	func _update_server_profile_sync(_delta: float) -> void: pass
	func _draw() -> void:
		if not isolate_nondeck:
			super._draw()
			return
		_layout(get_viewport_rect().size)
		_set_tracked_draw_transform(canvas_offset, 0, Vector2.ONE * canvas_scale)
		draw_rect(Rect2(0, 0, 720, 1280), Color("223344"))
		_draw_card(Rect2(240, 260, 132, 158), isolated_card, true, false, false)
		_set_tracked_draw_transform(Vector2.ZERO, 0, Vector2.ONE)

var app: TestApp
var viewport: SubViewport
var checks = 0
var failures = 0
var gpu = false
var run_name = "candidate"
var captures: Array = []
var observations: Array = []
var source_start: Dictionary = {}


func hashes() -> Dictionary:
	return {"main": FileAccess.get_sha256(MAIN_PATH), "main_resource": MAIN_PATH, "evaluator": FileAccess.get_sha256("res://tests/test_deck_selection_rarity.gd"), "cards": FileAccess.get_sha256("res://runtime/config/cards.json"), "wood": FileAccess.get_sha256("res://assets/ui/approved/pages/deck_wood_frame.png")}


func check(ok: bool, label: String, actual: Variant = null) -> void:
	checks += 1
	observations.append({"ok": ok, "label": label, "actual": str(actual)})
	if not ok:
		failures += 1
		push_error("DECK_RARITY: " + label + " actual=" + str(actual))


func _ready() -> void:
	source_start = hashes()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--receipt="): run_name = arg.trim_prefix("--receipt=")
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
	for card in app.cards:
		app.card_counts[card.id] = 25
		app.card_levels[card.id] = 1
	app.deck = ["gold_mine_card", "defense_watch_tower", "mouse", "duck", "fox", "bear", "hamster", "sheep"]
	app.screen = "lobby"
	app.account_center_open = false
	await tap(app._nav_rect(1).get_center())
	check(app.screen == "deck", "native navigation reaches actual deck")
	app.selected_card_id = ""
	app.detail_pulse_timer = 0
	await capture("equipped-idle")
	await equipped_matrix()
	await collection_matrix()
	await pending_and_clicks()
	await nondeck_regression()
	var source_end = hashes()
	check(source_start.evaluator == source_end.evaluator, "same protected evaluator unchanged during execution")
	check(source_start.cards == source_end.cards and source_start.wood == source_end.wood, "formal cards and original wood source unchanged during execution")
	var report = {"checks": checks, "failures": failures, "gpu": gpu, "observations": observations, "captures": captures, "input": "Real SubViewport mouse/touch/wheel on current main.gd; no equip callback override", "source_start_sha256": source_start, "source_end_sha256": source_end, "shared_main_stable": source_start.main == source_end.main}
	var f = FileAccess.open(OUT + run_name + ("-gpu.json" if gpu else "-headless.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(report, "\t"))
	f.close()
	print("DECK_SELECTION_RARITY_RESULT checks=%d failures=%d gpu=%s" % [checks, failures, gpu])
	app.queue_free()
	viewport.queue_free()
	get_tree().quit(1 if failures else 0)


func equipped_matrix() -> void:
	for index in [2, 3, 4, 5]:
		app.selected_card_id = ""
		app.detail_pulse_timer = 0
		var idle = await picture()
		var rect: Rect2 = app._deck_slot_rect(index)
		await tap(rect.get_center(), index % 2 == 0)
		var id = String(app.deck[index])
		check(app.selected_card_id == id and app.selected_slot == index, "native slot click selects " + id)
		var selected = await picture()
		if gpu:
			check(changes(idle, selected, rect.grow(-10)) == 0, "equipped selection preserves quality interior " + id, changes(idle, selected, rect.grow(-10)))
			check(changes(idle, selected, rect.grow(5)) > 0, "equipped selection has visible edge " + id)
		await capture("equipped-selected-" + String(app._card_by_id(id).rarity))


func choose_collection(rarity: String) -> String:
	for card in app._available_collection_cards():
		if String(card.get("rarity", "")) == rarity and app._card_kind(card) == "animal": return String(card.id)
	return ""


func collection_index(id: String) -> int:
	var available = app._available_collection_cards()
	for i in range(available.size()):
		if String(available[i].id) == id: return i
	return -1


func collection_matrix() -> void:
	for rarity in ["common", "rare", "epic", "legendary"]:
		var id = choose_collection(rarity)
		check(not id.is_empty(), "real collection contains quality " + rarity)
		await collection_pair(id, true, "collection-partial-" + rarity)
	var before_locked: Dictionary = app.card_counts.duplicate(true)
	# A locked group with following rows lets the first locked card really cross
	# the upper viewport boundary instead of being pinned by max-scroll.
	for card in app._available_collection_cards():
		if String(card.get("rarity", "")) == "common": app.card_counts[card.id] = 0
	var locked = choose_collection("common")
	await collection_pair(locked, false, "locked-full")
	await collection_pair(locked, true, "locked-partial")
	check(app._card_total_count(locked) == 0, "locked card inspection never grants ownership")
	app.card_counts = before_locked


func collection_pair(id: String, partial: bool, label: String) -> void:
	app.selected_card_id = ""
	app.pending_equip_card_id = ""
	app.detail_pulse_timer = 0
	app.toast_timer = 0
	var index = collection_index(id)
	var row = floori(float(index) / 4.0)
	app.deck_scroll = row * 176.0 + (65.0 if partial else 0.0)
	app.deck_scroll = minf(app.deck_scroll, app._collection_max_scroll_for_count(app._available_collection_cards().size()))
	var view: Rect2 = app._collection_view_rect()
	var rect: Rect2 = app._collection_card_rect(index, Vector2(view.position.x, view.position.y - app.deck_scroll))
	var visible = rect.intersection(view)
	var idle = await picture()
	await capture(label + "-idle")
	await tap(visible.get_center(), partial)
	check(app.selected_card_id == id, "native collection hit-test agrees with visible card " + label, app.selected_card_id)
	if app._card_total_count(id) == 0:
		check(app.toast_text == "尚未拥有该卡牌", "native locked-card feedback retained " + label)
		await capture(label + "-feedback")
		# Compare card pixels independently of the intentional transient toast.
		app.toast_timer = 0
	if partial: check(not view.encloses(rect) and visible.size.y < rect.size.y, "fixture is actually partially clipped " + label)
	var selected = await picture()
	if gpu:
		var interior = rect.grow(-10).intersection(view)
		check(changes(idle, selected, interior) == 0, "collection selection preserves quality interior " + label, changes(idle, selected, interior))
		check(changes(idle, selected, visible) > 0, "collection visible selection edge " + label)
		check(changes(idle, selected, Rect2(rect.position.x, view.position.y - 8, rect.size.x, 8)) == 0, "selection remains clipped below collection header " + label)
	await capture(label + "-selected")


func pending_and_clicks() -> void:
	app.deck_scroll = 0
	app.selected_card_id = ""
	app.toast_timer = 0
	var before_scroll = app.deck_scroll
	var wheel = InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel.pressed = true
	wheel.position = app._collection_view_rect().get_center()
	viewport.push_input(wheel, true)
	await get_tree().process_frame
	check(app.deck_scroll > before_scroll, "native wheel scrolls collection")
	app.deck_scroll = 0
	var first: Dictionary = app._available_collection_cards()[0]
	var slot = app._collection_card_rect(0, app._collection_view_rect().position)
	await tap(slot.get_center())
	check(app.selected_card_id == first.id and app._can_show_equip_button(first.id), "native collection click exposes real equip action")
	var counts: Dictionary = app.card_counts.duplicate(true)
	var idle = await picture()
	await capture("pending-before")
	await tap(app._equip_button_rect().get_center())
	check(app.pending_equip_card_id == first.id, "native equip action enters pending slot selection")
	var pending = await picture()
	if gpu:
		for i in range(8):
			var rect: Rect2 = app._deck_slot_rect(i)
			check(changes(idle, pending, rect.grow(-10)) == 0, "pending equip keeps quality interior slot" + str(i), changes(idle, pending, rect.grow(-10)))
	await capture("pending-equip")
	await tap(app._deck_slot_rect(2).get_center(), true)
	check(app.deck[2] == first.id and app.pending_equip_card_id.is_empty(), "native pending slot click equips selected owned card")
	check(app.card_counts == counts and app._deck_meets_required_cards(app.deck), "equip preserves quantities and mandatory deck rules")


func nondeck_regression() -> void:
	app.screen = "battle"
	app.isolate_nondeck = true
	for rarity in ["common", "rare", "epic", "legendary"]:
		var card: Dictionary = {}
		for candidate in app.cards:
			if String(candidate.get("rarity", "")) == rarity and app._card_kind(candidate) == "animal":
				card = candidate
				break
		check(not card.is_empty(), "battle fixture has formal quality " + rarity)
		if card.is_empty(): continue
		app.isolated_card = card
		var battle = await picture()
		await capture("nondeck-battle-selected-" + rarity)
		if gpu:
			check(battle.get_pixel(306, 404).to_html(false) == ApprovedPalette.rarity(rarity).to_html(false), "battle selected card preserves formal quality " + rarity, battle.get_pixel(306, 404).to_html(false))
			check(battle.get_pixel(306, 262).to_html(false) == "f2ad1e", "battle selected card retains gold outer rim " + rarity)
			check(battle.get_pixel(306, 264).to_html(false) == "ffffff", "battle selected card retains white inner rim " + rarity)
	# The battle override must not change other pages' intentional gold selection.
	app.screen = "lobby"
	app.isolated_card = app._card_by_id("mouse")
	var im = await picture()
	await capture("nondeck-lobby-selected-gold")
	if gpu:
		check(im.get_pixel(306, 404).to_html(false) == ApprovedPalette.GOLD.to_html(false), "lobby selected card retains intentional gold fill", im.get_pixel(306, 404).to_html(false))


func changes(a: Image, b: Image, rect: Rect2) -> int:
	var count = 0
	for y in range(ceili(rect.position.y), floori(rect.end.y)):
		for x in range(ceili(rect.position.x), floori(rect.end.x)):
			if a.get_pixel(x, y) != b.get_pixel(x, y): count += 1
	return count


func picture() -> Image:
	app.queue_redraw()
	await get_tree().process_frame
	if gpu:
		await RenderingServer.frame_post_draw
		return viewport.get_texture().get_image()
	return null


func capture(label: String) -> void:
	if not gpu: return
	var im = await picture()
	var name = run_name + "-" + label + ".png"
	check(im.save_png(OUT + name) == OK, "actual engine capture " + name)
	captures.append(name)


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
