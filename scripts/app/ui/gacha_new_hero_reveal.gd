extends RefCounted
## Presentation only. The caller decides first ownership and grants the card.
signal hero_revealed(card: Dictionary)
const CardRules = preload("res://scripts/app/systems/card_rules.gd")
const UISkin = preload("res://scripts/app/ui/handdrawn_ui_skin.gd")
const Effects = preload("res://scripts/app/ui/gacha_effects.gd")
const MOUSE = preload("res://assets/ui/approved/gacha/mouse.webp")
const REVEAL_SECONDS = 2.0
const FLIP_SECONDS = 0.56
const REPEAT_HOLD_SECONDS = 0.60
const SIZE = Vector2(720, 1280)
const LIGHT_CENTER = Vector2(360, 535)
const RARITY_ENERGY = {"common": 0.27, "rare": 0.49, "epic": 0.73, "legendary": 1.0}
const HERO_RECT = Rect2(96, 260, 528, 528)
const CARD_RECT = Rect2(181, 310, 358, 358 * 158.0 / 132.0)
var app
var current: Dictionary = {}
var pending: Array = []
var stage = ""
var elapsed = 0.0
var completed_count = 0
var repeat_draw = false


func _init(owner) -> void:
	app = owner


func enqueue(card: Dictionary) -> bool:
	var id = String(card.get("id", ""))
	if id.is_empty() or not CardRules.is_animal_card(card):
		return false
	if String(current.get("id", "")) == id:
		return false
	for queued in pending:
		if String(queued.get("id", "")) == id:
			return false
	pending.append(card.duplicate(true))
	if not active():
		_begin_next()
	return true


func active() -> bool:
	return not current.is_empty()


func show_repeat(card: Dictionary) -> void:
	current = card.duplicate(true)
	repeat_draw = true
	_show_hero()


func update(delta: float) -> void:
	if not active():
		return
	elapsed += maxf(0.0, delta)
	if stage == "rarity" and elapsed >= REVEAL_SECONDS:
		_begin_flip()
	elif stage == "flip" and elapsed >= FLIP_SECONDS:
		_show_hero()
	elif repeat_draw and elapsed >= REPEAT_HOLD_SECONDS:
		_begin_next()


func tap() -> bool:
	if not active():
		return false
	if stage == "rarity":
		_begin_flip()
	elif stage == "hero":
		completed_count += 1
		_begin_next()
	# Flip input is consumed without dismissing or restarting the animation.
	return true


func _begin_next() -> void:
	repeat_draw = false
	current = pending.pop_front() if not pending.is_empty() else {}
	stage = "rarity" if not current.is_empty() else ""
	elapsed = 0.0


func _begin_flip() -> void:
	if not active() or stage != "rarity":
		return
	stage = "flip"
	elapsed = 0.0


func _show_hero() -> void:
	if not active() or (stage != "flip" and not repeat_draw):
		return
	stage = "hero"
	elapsed = 0.0
	if not repeat_draw:
		hero_revealed.emit(current.duplicate(true))


func draw() -> void:
	if not active():
		return
	var rarity = String(current.get("rarity", "common"))
	var color = UISkin.rarity(rarity)
	var energy = float(RARITY_ENERGY.get(rarity, 0.27))
	var view: Rect2 = app._battle_view_rect() if app.has_method("_battle_view_rect") else Rect2(Vector2.ZERO, SIZE)
	app.draw_rect(view, Color("112832"))
	if app.has_method("_draw_forest"):
		app._draw_forest(view)
		app.draw_rect(view, Color(0.025, 0.10, 0.16, 0.79))
	var charge = 0.28 + 0.42 * (1.0 - exp(-elapsed * 3.0))
	if stage == "flip":
		charge = lerpf(0.68, 1.0, smoothstep(0.0, 0.28, elapsed))
	elif stage == "hero":
		charge = 0.67
	Effects.draw_woodland_reveal(app, LIGHT_CENTER, color, energy, charge, elapsed if stage == "hero" else 1.0)
	if stage == "hero":
		_draw_hero(color, energy)
	else:
		_text("新伙伴即将登场", Rect2(60, 124, 600, 78), 44, Color("fff6d8"))
		if stage == "flip" and elapsed >= 0.30:
			var buildup = smoothstep(0.30, FLIP_SECONDS, elapsed)
			var size = HERO_RECT.size * lerpf(0.54, 0.92, buildup)
			var center = HERO_RECT.get_center() + Vector2(0, lerpf(32.0, -84.0, buildup))
			_draw_portrait(Rect2(center - size * 0.5, size), Color("0c2635").lerp(Color("2e5566"), buildup * 0.45))
		else:
			_draw_reveal_card(color, charge)


func _draw_reveal_card(color: Color, charge: float) -> void:
	var rect = CARD_RECT
	rect.position.y += -7.0 * sin(elapsed * 4.0) if stage == "rarity" else 16.0 * smoothstep(0.0, 0.22, elapsed)
	var width_scale = lerpf(1.0, 0.04, smoothstep(0.08, 0.29, elapsed)) if stage == "flip" else 1.0
	# Transform the whole card around its center so art cannot reflow or stretch at rest.
	app._set_tracked_draw_transform(app.canvas_offset + Vector2(rect.get_center().x * (1.0 - width_scale), 0) * app.canvas_scale, 0.0, Vector2(width_scale, 1.0) * app.canvas_scale)
	app.draw_style_box(UISkin.panel(color.darkened(0.18), 32, true), rect.grow(8))
	app.draw_style_box(UISkin.panel(UISkin.RAISED, 26, false), rect)
	app.draw_style_box(UISkin.panel(color, 20, false), rect.grow(-18))
	_draw_paw(rect.get_center(), color.lerp(UISkin.RAISED, charge * 0.3))
	app._set_tracked_draw_transform(app.canvas_offset, 0.0, Vector2.ONE * app.canvas_scale)


func _draw_paw(center: Vector2, color: Color) -> void:
	# A simple motif keeps the card back free of quality words and instructions.
	app.draw_circle(center + Vector2(0, 24), 47, UISkin.RAISED)
	for offset in [Vector2(-61, -24), Vector2(-25, -67), Vector2(25, -67), Vector2(61, -24)]:
		app.draw_circle(center + offset, 22, UISkin.RAISED)
	app.draw_circle(center + Vector2(0, 32), 18, color.lerp(UISkin.RAISED, 0.55))


func _draw_hero(color: Color, energy: float) -> void:
	var dropping = smoothstep(0.0, 0.20, elapsed)
	var bounce = sin(PI * clampf((elapsed - 0.20) / 0.25, 0, 1))
	var art_size = HERO_RECT.size * Vector2(lerpf(0.92, 1.0, dropping), lerpf(0.92, 1.0, dropping))
	art_size *= Vector2(1 + bounce * 0.035, 1 - bounce * 0.037)
	var center = HERO_RECT.get_center() + Vector2(0, -84.0 * (1.0 - dropping) - 13.0 * bounce)
	var foot = Vector2(360, 791)
	app._set_tracked_draw_transform(app.canvas_offset + foot * app.canvas_scale, 0.0, Vector2(1, 0.18) * app.canvas_scale)
	app.draw_circle(Vector2.ZERO, lerpf(98., 147., dropping), Color(0.01, 0.06, 0.09, lerpf(0.21, 0.58, dropping)), true, -1.0, true)
	app._set_tracked_draw_transform(app.canvas_offset, 0.0, Vector2.ONE * app.canvas_scale)
	if elapsed >= 0.16 and elapsed < 0.62:
		Effects.draw_woodland_landing(app, foot, color, elapsed - 0.16, energy)
	# An authored reveal owns its body motion. Keep the stage light/landing effects,
	# but do not compound the rig with the legacy whole-portrait bounce/squash.
	_draw_portrait(Rect2(center - art_size * 0.5, art_size), Color.WHITE, HERO_RECT)
	_text(String(current.get("name", current.get("id", ""))), Rect2(64, 840, 592, 64), 46, Color("fff6d8"))
	if not repeat_draw:
		_draw_slogan()
	app.draw_style_box(UISkin.panel(UISkin.PRIMARY, 18, true), Rect2(138, 1112, 444, 76))
	_text("继续", Rect2(138, 1112, 444, 76), 34)


func _draw_slogan() -> void:
	var slogan = CardRules.string_from_value(current.get("slogan", "")).strip_edges()
	if slogan.is_empty():
		return
	var rect = Rect2(64, 936, 592, 128)
	var border = UISkin.SURFACE.darkened(0.10)
	app.draw_style_box(UISkin.panel(border, 22, true), rect)
	app.draw_style_box(UISkin.panel(UISkin.RAISED, 20, false), rect.grow(-2))
	var pointer = PackedVector2Array([Vector2(344, 939), Vector2(359, 919), Vector2(378, 939)])
	app.draw_colored_polygon(pointer, UISkin.RAISED)
	app.draw_polyline(PackedVector2Array([pointer[0], pointer[1], pointer[2]]), border, 2.0, true)
	# Config validation limits slogans to 32 characters. Wrap without ellipsis or font shrinking.
	var lines: Array[String] = []
	var line = ""
	for character in slogan:
		if not line.is_empty() and app.font.get_string_size(line + character, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x > 540:
			lines.append(line)
			line = ""
		line += character
	if not line.is_empty():
		lines.append(line)
	var top = 996.0 - float(lines.size()) * 19.0
	for index in range(lines.size()):
		_text(lines[index], Rect2(90, top + index * 38.0, 540, 38), 30)


func _draw_portrait(rect: Rect2, tint: Color = Color.WHITE, rig_rect: Rect2 = Rect2()) -> void:
	if app.has_method("_draw_animal_rig_visible") and app._has_animal_rig(current):
		var action = "idle"
		var action_time = 0.0
		if stage == "hero":
			var length: float = app._animal_rig_duration(current, "reveal")
			action = "reveal" if elapsed <= length else "idle"
			action_time = elapsed if action == "reveal" else elapsed - length
		# This is the rig's own visible-pixel frame. Never derive it from the
		# separate 1254px mouse close-up, which has different source proportions.
		if app._draw_animal_rig_visible(current, rig_rect if rig_rect.has_area() else rect, action, action_time, tint):
			return
	var texture: Texture2D = _portrait_texture()
	if texture == null:
		return
	var normalized: Rect2 = app._animal_texture_visible_rect(texture)
	var source = Rect2(normalized.position * texture.get_size(), normalized.size * texture.get_size())
	if not source.has_area():
		return
	var art_scale = minf(rect.size.x / source.size.x, rect.size.y / source.size.y)
	var size = source.size * art_scale
	var target = Rect2(rect.get_center().x - size.x * 0.5, rect.end.y - size.y, size.x, size.y)
	app.draw_texture_rect_region(texture, target, source, tint)


func _portrait_texture() -> Texture2D:
	# One runtime texture, also available to collection cards; never replace other IDs.
	if String(current.get("id", "")) == "mouse" and app.has_method("_draw_forest"):
		return MOUSE
	return app._card_art_texture_or_null(current)


func _text(content: String, rect: Rect2, font_size: int, color: Color = UISkin.INK) -> void:
	app._draw_text_native(content, rect, font_size, color, HORIZONTAL_ALIGNMENT_CENTER)
