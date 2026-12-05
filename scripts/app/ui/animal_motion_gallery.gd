extends CanvasLayer
## Uses exactly the same rig renderer and action data as the game presenter.
signal panel_closed

const UISkin = preload("res://scripts/app/ui/handdrawn_ui_skin.gd")
const RENDERER_PATH = "res://scripts/app/ui/animal_rig_motion.gd"
const ACTIONS = ["idle", "move", "attack", "reveal"]

@onready var shell: Control = $Shell
@onready var center: CenterContainer = $Shell/Center
@onready var panel: PanelContainer = $Shell/Center/Panel
@onready var content: VBoxContainer = %Content
@onready var title_label: Label = %Title
@onready var count_label: Label = %Count
@onready var picker: Button = %CharacterPicker
@onready var character_list: PanelContainer = %CharacterList
@onready var character_rows: VBoxContainer = %CharacterRows
@onready var preview: Control = %Preview
@onready var empty_label: Label = %Empty
@onready var progress: ProgressBar = %Progress
@onready var pause_button: Button = %Pause
@onready var state_label: Label = %PlaybackState

var catalog: Array[Dictionary] = []
var current_index = -1
var action = "idle"
var elapsed = 0.0
var playing = true
var last_draw_succeeded = false
var renderer: Script
var action_buttons: Array[Button] = []
var ui_font: SystemFont
var list_touch_index = -1
var list_touch_row = -1
var list_touch_start = Vector2.ZERO
var list_scroll_start = 0
var list_touch_dragged = false

func _ready() -> void:
	layer = 220
	process_mode = Node.PROCESS_MODE_ALWAYS
	ui_font = SystemFont.new()
	ui_font.font_names = PackedStringArray(["Microsoft YaHei", "Noto Sans CJK SC", "sans-serif"])
	ui_font.font_weight = 700
	var theme = Theme.new()
	theme.default_font = ui_font
	shell.theme = theme
	panel.add_theme_stylebox_override("panel", UISkin.panel(UISkin.SURFACE, 18, false))
	character_list.add_theme_stylebox_override("panel", UISkin.panel(UISkin.SURFACE, 12, false))
	_style_button(%CloseList)
	for button in [%Close, %Previous, picker, %Next, %Idle, %Move, %Attack, %Reveal, pause_button, %Replay]:
		_style_button(button)
	for button in [%Idle, %Move, %Attack, %Reveal]:
		action_buttons.append(button)
	for i in range(ACTIONS.size()):
		action_buttons[i].pressed.connect(_select_action.bind(String(ACTIONS[i])))
	picker.pressed.connect(_toggle_character_list)
	%CloseList.pressed.connect(character_list.hide)
	%Previous.pressed.connect(_step_character.bind(-1))
	%Next.pressed.connect(_step_character.bind(1))
	pause_button.pressed.connect(_toggle_playback)
	%Replay.pressed.connect(_replay)
	%Close.pressed.connect(hide_panel)
	preview.draw.connect(_draw_preview)
	%EditorPreview.hide()
	progress.add_theme_stylebox_override("background", UISkin.panel(Color("cbd5b9"), 4, false))
	progress.add_theme_stylebox_override("fill", UISkin.panel(UISkin.PRIMARY, 4, false))
	get_viewport().size_changed.connect(_update_layout)
	_update_layout()
	if get_tree().current_scene == self:
		show_gallery(_default_cards())
	else:
		shell.hide()

func show_gallery(cards: Array, initial_card_id: String = "") -> void:
	if not is_node_ready():
		call_deferred("show_gallery", cards, initial_card_id)
		return
	var preferred = initial_card_id if not initial_card_id.is_empty() else current_card_id()
	if ResourceLoader.exists(RENDERER_PATH):
		renderer = load(RENDERER_PATH)
	catalog.clear()
	for row in character_rows.get_children():
		character_rows.remove_child(row)
		row.queue_free()
	character_list.hide()
	list_touch_index = -1
	current_index = -1
	for value in cards:
		if not value is Dictionary: continue
		var card: Dictionary = value
		var card_id = String(card.get("id", ""))
		if renderer == null or not renderer.has_rig(card_id): continue
		catalog.append(card.duplicate())
		var row = Button.new()
		row.name = "Character_" + card_id
		row.text = String(card.get("name", card_id))
		row.toggle_mode = true
		row.custom_minimum_size = Vector2(0, 48)
		_style_button(row)
		row.pressed.connect(_select_character.bind(catalog.size() - 1))
		character_rows.add_child(row)
		if card_id == preferred: current_index = catalog.size() - 1
	if current_index < 0 and not catalog.is_empty(): current_index = 0
	_update_character_label()
	count_label.text = "已收录 %d 位动物 · 未拥有也可预览" % catalog.size() if not catalog.is_empty() else "暂无可预览动物"
	for button in [%Previous, picker, %Next, %Idle, %Move, %Attack, %Reveal, pause_button, %Replay]:
		button.disabled = catalog.is_empty()
	empty_label.visible = catalog.is_empty()
	last_draw_succeeded = false
	elapsed = 0.0
	playing = not catalog.is_empty()
	shell.show()
	_update_layout()
	_refresh_playback_ui()
	preview.queue_redraw()

func hide_panel() -> void:
	if not is_panel_open(): return
	list_touch_index = -1
	shell.hide()
	panel_closed.emit()
	if get_tree().current_scene == self: get_tree().quit()

func is_panel_open() -> bool:
	return is_instance_valid(shell) and shell.visible

func current_card_id() -> String:
	return String(catalog[current_index].get("id", "")) if current_index >= 0 and current_index < catalog.size() else ""

func available_ids() -> Array[String]:
	var result: Array[String] = []
	for card in catalog: result.append(String(card.get("id", "")))
	return result

func playback_snapshot() -> Dictionary:
	return {"card_id": current_card_id(), "action": action, "time": elapsed, "duration": _duration(), "playing": playing, "count": catalog.size(), "open": is_panel_open(), "rendered": last_draw_succeeded}

func _process(delta: float) -> void:
	if not is_panel_open(): return
	if playing:
		var length = _duration()
		elapsed += minf(delta, 0.10)
		if action in ["idle", "move"]:
			elapsed = fposmod(elapsed, length)
		elif elapsed >= length:
			elapsed = length
			playing = false
	_refresh_playback_ui()
	preview.queue_redraw()

func _unhandled_key_input(event: InputEvent) -> void:
	if is_panel_open() and event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		hide_panel()
		get_viewport().set_input_as_handled()

func _input(event: InputEvent) -> void:
	if not is_node_ready() or not is_panel_open(): return
	var scroll: ScrollContainer = %CharacterScroll
	var rect = scroll.get_global_rect()
	# This list owns raw touch gestures; ignore the duplicate emulated mouse path.
	if event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION:
		if list_touch_index >= 0 or (character_list.visible and rect.has_point(event.position)):
			get_viewport().set_input_as_handled()
		return
	if not character_list.visible: return
	if event is InputEventScreenTouch:
		if event.pressed and list_touch_index < 0 and rect.has_point(event.position):
			list_touch_index = event.index
			list_touch_start = event.position
			list_scroll_start = scroll.scroll_vertical
			list_touch_dragged = false
			list_touch_row = -1
			for i in range(character_rows.get_child_count()):
				if character_rows.get_child(i).get_global_rect().has_point(event.position):
					list_touch_row = i
			get_viewport().set_input_as_handled()
		elif not event.pressed and event.index == list_touch_index:
			list_touch_index = -1
			if not event.canceled and not list_touch_dragged and list_touch_row >= 0 and rect.has_point(event.position):
				if character_rows.get_child(list_touch_row).get_global_rect().has_point(event.position):
					_select_character(list_touch_row)
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and event.index == list_touch_index:
		if event.position.distance_to(list_touch_start) >= 12.0: list_touch_dragged = true
		if list_touch_dragged:
			scroll.scroll_vertical = list_scroll_start + roundi(list_touch_start.y - event.position.y)
		get_viewport().set_input_as_handled()

func _select_character(index: int) -> void:
	if index < 0 or index >= catalog.size(): return
	current_index = index
	_update_character_label()
	character_list.hide()
	_replay()

func _update_character_label() -> void:
	picker.text = String(catalog[current_index].get("name", current_card_id())) if current_index >= 0 else "选择动物"
	for i in range(character_rows.get_child_count()):
		character_rows.get_child(i).set_pressed_no_signal(i == current_index)

func _toggle_character_list() -> void:
	character_list.visible = not character_list.visible
	if character_list.visible:
		_place_character_list()
		%CharacterScroll.scroll_vertical = 0

func _place_character_list() -> void:
	var rect = panel.get_global_rect()
	character_list.position = Vector2(rect.position.x + 20, picker.get_global_rect().end.y + 8)
	character_list.size = Vector2(rect.size.x - 40, minf(420, get_viewport().get_visible_rect().size.y * 0.48))

func _step_character(step: int) -> void:
	if catalog.is_empty(): return
	_select_character(posmod(current_index + step, catalog.size()))

func _select_action(next_action: String) -> void:
	if not ACTIONS.has(next_action) or catalog.is_empty(): return
	character_list.hide()
	action = next_action
	_replay()

func _toggle_playback() -> void:
	if catalog.is_empty(): return
	if not playing and elapsed >= _duration(): elapsed = 0.0
	playing = not playing
	_refresh_playback_ui()

func _replay() -> void:
	elapsed = 0.0
	playing = not catalog.is_empty()
	last_draw_succeeded = false
	_refresh_playback_ui()
	preview.queue_redraw()

func _duration() -> float:
	if renderer == null or current_card_id().is_empty(): return 1.0
	return maxf(0.001, float(renderer.duration(current_card_id(), action)))

func _refresh_playback_ui() -> void:
	pause_button.text = "暂停" if playing else "播放"
	state_label.text = "播放中" if playing else ("播放结束" if elapsed >= _duration() else "已暂停")
	progress.max_value = _duration()
	progress.value = elapsed
	for i in range(action_buttons.size()):
		action_buttons[i].set_pressed_no_signal(action == ACTIONS[i])

func _draw_preview() -> void:
	var rect = Rect2(Vector2.ZERO, preview.size)
	preview.draw_style_box(UISkin.panel(Color("e8efda"), 18, false), rect)
	if renderer == null or current_card_id().is_empty(): return
	var target_size = Vector2(preview.size.x * 0.76, minf(preview.size.y * 0.82, preview.size.x))
	var target = Rect2((preview.size - target_size) * 0.5, target_size)
	last_draw_succeeded = bool(renderer.draw(preview, current_card_id(), action, elapsed, target, Color.WHITE, false))

func _default_cards() -> Array:
	var value: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://runtime/config/cards.json"))
	return value if value is Array else []

func _style_button(button: Button) -> void:
	button.add_theme_stylebox_override("normal", UISkin.panel(UISkin.NAVY, 12, false))
	button.add_theme_stylebox_override("hover", UISkin.panel(UISkin.NAVY.lightened(0.10), 12, false))
	button.add_theme_stylebox_override("pressed", UISkin.panel(UISkin.PRIMARY, 12, false))
	button.add_theme_stylebox_override("disabled", UISkin.panel(UISkin.DISABLED, 12, false))
	button.add_theme_color_override("font_color", Color.WHITE)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", UISkin.INK)
	button.add_theme_color_override("font_hover_pressed_color", UISkin.INK)
	button.add_theme_color_override("font_disabled_color", UISkin.DISABLED_INK)
	button.add_theme_color_override("font_outline_color", UISkin.INK)
	button.add_theme_constant_override("outline_size", 1)

func _update_layout() -> void:
	if not is_node_ready(): return
	var size = get_viewport().get_visible_rect().size
	var scale_factor = clampf(minf(size.x / 720.0, size.y / 1280.0), 0.85, 1.5)
	var margin = 12.0 if size.x < 500 else 20.0
	center.offset_left = margin
	center.offset_top = margin
	center.offset_right = -margin
	center.offset_bottom = -margin
	panel.custom_minimum_size = Vector2(minf(size.x - margin * 2, 760.0 * scale_factor), size.y - margin * 2)
	content.add_theme_constant_override("separation", roundi(8 * scale_factor))
	title_label.add_theme_font_size_override("font_size", roundi(30 * scale_factor))
	count_label.add_theme_font_size_override("font_size", roundi(18 * scale_factor))
	%Hint.add_theme_font_size_override("font_size", roundi(18 * scale_factor))
	state_label.add_theme_font_size_override("font_size", roundi(18 * scale_factor))
	preview.custom_minimum_size = Vector2(0, 150 * scale_factor)
	for button in [%Close, %Previous, picker, %Next, %Idle, %Move, %Attack, %Reveal, pause_button, %Replay]:
		button.add_theme_font_size_override("font_size", roundi(22 * scale_factor))
		button.custom_minimum_size.y = maxf(44, 48 * scale_factor)
	for row in character_rows.get_children():
		row.add_theme_font_size_override("font_size", roundi(22 * scale_factor))
		row.custom_minimum_size.y = maxf(44, 48 * scale_factor)
	%CloseList.add_theme_font_size_override("font_size", roundi(22 * scale_factor))
	if character_list.visible: call_deferred("_place_character_list")
	preview.queue_redraw()
