extends RefCounted
## Approved gacha composition and session-only history. Rewards remain in main.
const UISkin = preload("res://scripts/app/ui/handdrawn_ui_skin.gd")
const Effects = preload("res://scripts/app/ui/gacha_effects.gd")
const POSTER = preload("res://assets/ui/approved/gacha/poster.webp")
const RESULTS_FOLIAGE = preload("res://assets/ui/approved/gacha/results_foliage.webp")
const HISTORY_LIMIT = 10
var app
var history_open = false
var results_visible = false
var recent_cards: Array = []
var _batch: Array = []
var _identity = ""
var _identity_initialized = false
var _results_header: StyleBoxFlat
var _back_frame: StyleBoxFlat


func _init(owner) -> void:
	app = owner
	sync_identity()


func sync_identity() -> void:
	var key = String(OnlineRoom.current_user_id) + ":" + String(app.account_applied_user_id)
	if _identity_initialized and key != _identity:
		history_open = false
		results_visible = false
		recent_cards.clear()
		_batch.clear()
		app.last_gacha_cards.clear()
		app.gacha_pending_cards.clear()
		app.gacha_card_flip_timers.clear()
		app.gacha_new_card_ids.clear()
		app.gacha_fx_timer = 0.0
		app.gacha_reveal_timer = 0.0
		app.gacha_hero_reveal = null
	_identity = key
	_identity_initialized = true


func enter() -> void:
	sync_identity()
	history_open = false
	results_visible = false


func begin_draw(actual_ids: Array) -> void:
	sync_identity()
	history_open = false
	results_visible = true
	_batch = actual_ids.duplicate()


func update() -> void:
	sync_identity()
	if _batch.is_empty() or app._is_gacha_animating():
		return
	# Newest transaction first; keep the true roll order inside a ten draw.
	recent_cards = (_batch + recent_cards).slice(0, HISTORY_LIMIT)
	_batch.clear()
	results_visible = true


func history_button_rect() -> Rect2:
	return Rect2(508, 142, 184, 54)


func history_close_rect() -> Rect2:
	return Rect2(601, 242, 48, 48)


func history_return_rect() -> Rect2:
	return Rect2(160, 958, 400, 60)


func tap_modal(pos: Vector2) -> bool:
	sync_identity()
	if not history_open:
		return false
	if history_close_rect().has_point(pos) or history_return_rect().has_point(pos):
		history_open = false
		GameAudio.play_sfx("ui_click")
	return true


func tap(pos: Vector2) -> void:
	sync_identity()
	if tap_modal(pos) or app._is_gacha_animating():
		return
	if not results_visible and history_button_rect().has_point(pos):
		history_open = true
		GameAudio.play_sfx("ui_click")
	elif app._gacha_ten_draw_rect().has_point(pos):
		app._draw_gacha_rewards(10)
	elif app._gacha_draw_rect().has_point(pos):
		app._draw_gacha_rewards(1)


func draw() -> void:
	sync_identity()
	var busy = app._is_gacha_animating()
	if results_visible and (busy or not app.last_gacha_cards.is_empty()):
		_draw_results_or_opening()
	else:
		_draw_poster()


func _draw_poster() -> void:
	app.draw_rect(Rect2(0, 0, 720, 1280), Color("124b43"))
	# Continuous alpha is authored in the runtime asset, not a stepped draw stack.
	app.draw_texture_rect(POSTER, Rect2(0, 126, 720, 960), false)
	app._draw_top_bar()
	app._draw_text_center("抽卡", Rect2(40, 68, 640, 58), 44, Color("fff7da"))
	app._cta(history_button_rect(), "最近获得", false)
	app._draw_text_center("伙伴集结", Rect2(40, 238, 640, 78), 65, Color("fff7cf"))
	app._draw_text_center("和伙伴一起出发", Rect2(60, 316, 600, 42), 25, Color("fff9e5"))
	_draw_actions(false)
	if app.gacha_tickets <= 0:
		app._draw_text_center("抽卡券不足", Rect2(220, 958, 280, 32), 24, Color("fff8df"))


func _draw_results_or_opening() -> void:
	var count = app.last_gacha_cards.size() + app.gacha_pending_cards.size()
	if app.gacha_fx_timer > 0.0:
		_draw_opening(count, 1.0 - app.gacha_fx_timer / app.GACHA_FX_SECONDS)
	else:
		# Original approved08slots and exact names remain unchanged.
		_draw_results_background()
		app._draw_top_bar()
		app._draw_text_center("抽卡", Rect2(40, 68, 640, 58), 46, UISkin.INK)
		app._resource(Rect2(238, 130, 244, 48), "抽卡券", str(app.gacha_tickets), UISkin.GOLD)
		app._box(Rect2(46, 208, 628, 822), UISkin.PAPER, UISkin.INK, 4)
		app._draw_text_center("最近获得", Rect2(46, 236, 628, 42), 30, UISkin.INK)
		for index in range(count):
			if index < app.last_gacha_cards.size():
				app._draw_gacha_reward_card(index, app._card_by_id(String(app.last_gacha_cards[index])), count)
			else:
				app._draw_gacha_card_back(app._gacha_reward_card_rect(index, count), index)
	_draw_actions(app._is_gacha_animating())


func _draw_opening(count: int, phase: float) -> void:
	var view: Rect2 = app._battle_view_rect()
	app._draw_forest(view)
	app.draw_rect(view, Color(0.025, 0.10, 0.16, 0.76))
	app._draw_top_bar()
	app._draw_text_center("抽卡", Rect2(40, 68, 640, 58), 44, Color("fff7da"))
	app._draw_text_center("伙伴即将登场", Rect2(62, 265, 596, 60), 35, Color("fff5c9"))
	var center = Vector2(360, 618)
	var charge = smoothstep(0.02, 0.70, phase)
	var burst_age = 1.0 if phase < 0.74 else (phase - 0.74) * 1.55
	Effects.draw_woodland_reveal(app, center, UISkin.GOLD, 0.64, charge, burst_age)
	var fan = smoothstep(0.0, 0.39, phase) * (1.0 - 0.80 * smoothstep(0.50, 0.84, phase))
	var squeeze = lerpf(1.0, 0.27, smoothstep(0.57, 1.0, phase))
	if count > 1:
		var side_size = Vector2(154 * squeeze, 213)
		for side in [-1, 1]:
			var side_center = center + Vector2(side * 148.0 * fan, 33.0 * fan)
			app._draw_gacha_card_back(Rect2(side_center - side_size * 0.5, side_size), 0)
	var front_size = Vector2(248 * squeeze, lerpf(310.0, 282.0, charge))
	app._draw_gacha_card_back(Rect2(center - front_size * 0.5, front_size), 0)


func _draw_results_background() -> void:
	# Retained08 has its own quiet green field and cream title surface.
	app.draw_rect(Rect2(0, 0, 720, 1280), Color("658a41"))
	for y in [65.0, 1023.0]:
		app.draw_texture_rect(RESULTS_FOLIAGE, Rect2(-28, y, 184, 204), false)
	app._set_tracked_draw_transform(app.canvas_offset + Vector2(720, 0) * app.canvas_scale, 0, Vector2(-app.canvas_scale, app.canvas_scale))
	for y in [65.0, 1023.0]:
		app.draw_texture_rect(RESULTS_FOLIAGE, Rect2(-28, y, 184, 204), false)
	app._set_tracked_draw_transform(app.canvas_offset, 0, Vector2.ONE * app.canvas_scale)
	if _results_header == null:
		_results_header = StyleBoxFlat.new()
		_results_header.bg_color = UISkin.PAPER
		_results_header.set_corner_radius_all(20)
	app.draw_style_box(_results_header, Rect2(32, 75, 656, 120))


func card_back_frame() -> StyleBoxFlat:
	if _back_frame == null:
		_back_frame = StyleBoxFlat.new()
		_back_frame.bg_color = Color("304774")
		_back_frame.border_color = Color("f5d976")
		_back_frame.set_border_width_all(3)
		_back_frame.set_corner_radius_all(12)
	return _back_frame


func _draw_actions(busy: bool) -> void:
	# Same fixed CTA/nav rectangles. Only promo/opening need the dark bottom scrim.
	if not results_visible or app.gacha_fx_timer > 0.0:
		Effects.draw_action_scrim(app)
	if not busy and not results_visible:
		for value in [1, 10]:
			var x = 184.0 if value == 1 else 457.0
			app.draw_texture_rect(UISkin.TICKET, Rect2(x, 1000, 38, 38), false)
			app._draw_text_native("×" + str(value), Rect2(x + 45, 1001, 84, 36), 24, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
	var one_enabled = not busy and app.gacha_tickets > 0
	var ten_enabled = not busy and app.gacha_tickets >= 10
	app._cta(app._gacha_draw_rect(), "抽1次", true, one_enabled)
	if ten_enabled and results_visible and app.gacha_fx_timer <= 0.0:
		app._cta(app._gacha_ten_draw_rect(), "抽10次", true)
	elif ten_enabled:
		app._box(app._gacha_ten_draw_rect(), UISkin.GOLD, UISkin.INK, 3)
		app._draw_text_center("抽10次", app._gacha_ten_draw_rect(), 28, UISkin.INK)
	else:
		app._cta(app._gacha_ten_draw_rect(), "抽10次", true, false)


func draw_modal() -> void:
	if not history_open:
		return
	app.draw_rect(Rect2(0, 0, 720, 1280), Color(0, 0, 0, 0.55))
	app._box(Rect2(46, 214, 628, 824), UISkin.PAPER, UISkin.INK, 4)
	app._box(Rect2(46, 214, 628, 104), UISkin.NAVY, UISkin.INK, 3)
	app._draw_text_center("最近获得", Rect2(88, 240, 544, 54), 36, Color("fff6db"))
	app._box(history_close_rect(), UISkin.RAISED, UISkin.INK, 2)
	app.draw_line(Vector2(616, 257), Vector2(634, 275), UISkin.INK, 3.5, true)
	app.draw_line(Vector2(634, 257), Vector2(616, 275), UISkin.INK, 3.5, true)
	if recent_cards.is_empty():
		app._draw_text_center("暂无记录", Rect2(88, 540, 544, 60), 30, UISkin.INK)
	for i in range(recent_cards.size()):
		var card = app._card_by_id(String(recent_cards[i]))
		if card.is_empty():
			continue
		var rect = Rect2(88 + (i % 2) * 280, 336 + (i / 2) * 124, 264, 108)
		app._box(rect, UISkin.rarity(String(card.get("rarity", "common"))), UISkin.INK, 3)
		_draw_history_portrait(card, Rect2(rect.position + Vector2(10, 10), Vector2(88, 84)))
		app._draw_text_center_wrapped(String(card.get("name", "")), Rect2(rect.position + Vector2(108, 14), Vector2(146, 80)), 25, UISkin.INK, 2)
	app._cta(history_return_rect(), "返回抽卡", true)


func _draw_history_portrait(card: Dictionary, rect: Rect2) -> void:
	var texture = app._card_art_texture_or_null(card)
	if texture == null:
		return
	var normalized = app._animal_texture_visible_rect(texture)
	var source = Rect2(normalized.position * texture.get_size(), normalized.size * texture.get_size())
	if not source.has_area():
		return
	var scale = minf(rect.size.x / source.size.x, rect.size.y / source.size.y)
	var size = source.size * scale
	app.draw_texture_rect_region(texture, Rect2(rect.get_center() - size * 0.5, size), source)
