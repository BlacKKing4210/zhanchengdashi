extends Node
## GPU regression: godot --path . --rendering-method gl_compatibility res://tests/test_home_world_camera.tscn
## Keeps images in memory. Optional --home-world-report=<res:// or user:// path> writes JSON only.
const Main = preload("res://scripts/app/main.gd")
const Home = preload("res://scripts/app/ui/home_view.gd")
const Rules = preload("res://scripts/shared/home_rules.gd")

class ProbeHome extends Home:
	var background_only = false
	func _init(owner) -> void: super(owner)
	func _draw_plot(p: Dictionary) -> void:
		if not background_only: super(p)
	func _draw_residents() -> void:
		if not background_only: super()
	func _draw_details() -> void:
		if not background_only: super()
	func _panel(rect: Rect2, color: Color = Home.Palette.RAISED, radius: int = 16) -> void:
		if not background_only: super(rect, color, radius)
	func _text(value: String, rect: Rect2, size: int = 24, color: Color = Home.Palette.INK) -> void:
		if not background_only: super(value, rect, size, color)
	func _type_icon(kind: String, center: Vector2, size: float, background: Color = Color("dedad3")) -> void:
		if not background_only: super(kind, center, size, background)

class IsolatedApp extends Main:
	func _init() -> void: home_preview = true
	func _auto_login_saved_account_on_startup() -> void: pass
	func _setup_online_room() -> void: online_room_service = OnlineRoom
	func _ensure_home():
		if home_view == null:
			home_view = ProbeHome.new(self)
			home_view.preview = true
		return home_view
	func _home_load_preview() -> void:
		var view = _ensure_home()
		view.state = Rules.initial_state(Rules.day_key())
		view.accept_snapshot(Rules.daily_snapshot(view.state, Rules.day_key()), false)
	func _home_save_preview(_candidate: Dictionary) -> bool: return true
	func _draw_top_bar() -> void:
		if home_view == null or not home_view.background_only: super()
	func _draw_nav() -> void:
		if home_view == null or not home_view.background_only: super()

var app
var viewport: SubViewport
var checks: Array = []
var failures = 0

func check(value: bool, id: String, actual: Variant = null) -> void:
	checks.append({"id": id, "pass": value, "actual": str(actual)})
	if not value:
		failures += 1
		push_error("HOME_WORLD_CAMERA_FAIL " + id)

func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Home world camera verification requires a GPU display; headless pixels are not evidence.")
		get_tree().quit(1)
		return
	GameAudio.set_music_enabled(false)
	GameAudio.set_sfx_enabled(false)
	viewport = SubViewport.new()
	viewport.size = Vector2i(720, 1280)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	app = IsolatedApp.new()
	viewport.add_child(app)
	await get_tree().process_frame
	app.set_process(false)
	app.screen = "home"
	app.wallet_gold = 9914
	app.gacha_tickets = 13
	var h = app.home_view
	h.modal = ""
	h.snapshot.can_claim = false
	h.simulation.clock = 55
	var normal_before = await image()
	await drag(Vector2(350, 600), Vector2(482, 668))
	check(h.pan.distance_to(Vector2(132, 68)) < 0.01, "native_drag_changes_pan", h.pan)
	var normal_after = await image()
	var hud_error = 0.0
	for rect in [Rect2i(80, 25, 130, 29), Rect2i(500, 25, 160, 29), Rect2i(35, 90, 645, 75), Rect2i(160, 1170, 110, 80)]:
		hud_error = maxf(hud_error, rect_error(normal_before, normal_after, rect, Vector2i.ZERO))
	check(hud_error < 0.01, "hud_stays_fixed", hud_error)
	check(app.wallet_gold == 9914, "drag_does_not_purchase")
	h.background_only = true
	h.pan = Vector2.ZERO
	var a = await image()
	await drag(Vector2(350, 600), Vector2(482, 668))
	var b = await image()
	var move_error = rect_error(a, b, Rect2i(10, 20, 555, 1170), Vector2i(132, 68))
	var static_error = rect_error(a, b, Rect2i(30, 210, 660, 790), Vector2i.ZERO)
	check(move_error < 2.0, "world_and_chrome_share_pan", move_error)
	check(static_error > 1.5, "visible_natural_landmarks_reject_flat_or_static_ground", static_error)
	for i in range(3):
		var event = InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_WHEEL_UP
		event.pressed = true
		event.position = app.canvas_offset + Vector2(360, 600) * app.canvas_scale
		viewport.push_input(event, true)
		await get_tree().process_frame
	check(is_equal_approx(h.zoom, 1.24), "native_wheel_changes_zoom", h.zoom)
	var z = await image()
	var zoom_error = projected_zoom_error(b, z, h.map_point(Vector2.ZERO), h.zoom)
	check(zoom_error < 2.5, "world_and_chrome_share_zoom", zoom_error)
	var stats = field_stats(a)
	check(stats.x < 0.32, "restrained_ground_saturation", stats.x)
	check(stats.y < 0.16, "restrained_ground_value_contrast", stats.y)
	h.zoom = 0.70
	h.pan = Vector2.ZERO
	await drag(Vector2(350, 600), Vector2(-4000, 4000))
	check(h.pan.is_equal_approx(Vector2(-1470, 1470)), "native_drag_respects_existing_extreme_bounds", h.pan)
	for size in [Vector2i(720, 1600), Vector2i(1080, 2400), Vector2i(720, 2000)]:
		viewport.size = size
		var long_image = await image()
		var covered = true
		for point in [Vector2i(4, 4), Vector2i(size.x - 5, 4), Vector2i(4, size.y - 5), size - Vector2i(5, 5)]:
			var pixel = long_image.get_pixelv(point)
			covered = covered and minf(pixel.r, minf(pixel.g, pixel.b)) > 60.0 / 255.0 and maxf(pixel.r, maxf(pixel.g, pixel.b)) < 230.0 / 255.0
		check(covered, "full_muted_ground_at_%dx%d" % [size.x, size.y])
	viewport.size = Vector2i(720, 1280)
	h.zoom = 1.0
	h.pan = Vector2.ZERO
	h.background_only = false
	h.simulation.clock = 150
	check(h.simulation.is_night(), "real_night_fixture")
	await image()
	var before_header_drag = h.pan
	await drag(Vector2(360, 110), Vector2(480, 180))
	check(h.pan == before_header_drag, "header_drag_does_not_move_world")
	var report = {"test": "home_world_camera", "checks": checks, "failures": failures, "renderer": RenderingServer.get_current_rendering_method(), "engine": Engine.get_version_info(), "home_sha256": FileAccess.get_sha256("res://scripts/app/ui/home_view.gd"), "test_sha256": FileAccess.get_sha256("res://tests/test_home_world_camera.gd"), "boundary": "GPU rendering and native viewport mouse drag/wheel; in-memory state only, no server, profile save or package acceptance."}
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--home-world-report="):
			var path = arg.trim_prefix("--home-world-report=")
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
			var file = FileAccess.open(path, FileAccess.WRITE)
			if file == null:
				push_error("Cannot write requested home world report.")
				get_tree().quit(1)
				return
			file.store_string(JSON.stringify(report, "\t"))
			file.close()
	print("HOME_WORLD_CAMERA_RESULT ", JSON.stringify(report))
	app.queue_free()
	await get_tree().process_frame
	get_tree().quit(1 if failures else 0)

func image() -> Image:
	app.toast_timer = 0
	app.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	return viewport.get_texture().get_image()

func drag(start: Vector2, finish: Vector2) -> void:
	app._layout(viewport.size)
	var press = InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = app.canvas_offset + start * app.canvas_scale
	viewport.push_input(press, true)
	await get_tree().process_frame
	var motion = InputEventMouseMotion.new()
	motion.position = app.canvas_offset + finish * app.canvas_scale
	motion.relative = (finish - start) * app.canvas_scale
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	viewport.push_input(motion, true)
	await get_tree().process_frame
	var release = InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.position = motion.position
	viewport.push_input(release, true)
	await get_tree().process_frame

func color_error(a: Color, b: Color) -> float:
	return (absf(a.r-b.r) + absf(a.g-b.g) + absf(a.b-b.b)) * 85.0

func rect_error(a: Image, b: Image, rect: Rect2i, offset: Vector2i) -> float:
	var error = 0.0
	var count = 0
	for y in range(rect.position.y, rect.end.y, 4):
		for x in range(rect.position.x, rect.end.x, 4):
			error += color_error(a.get_pixel(x, y), b.get_pixel(x + offset.x, y + offset.y))
			count += 1
	return error / maxf(1.0, count)

func projected_zoom_error(a: Image, b: Image, origin: Vector2, ratio: float) -> float:
	var error = 0.0
	var count = 0
	for y in range(60, 1170, 4):
		for x in range(30, 690, 4):
			var p = Vector2i((origin + (Vector2(x, y) - origin) * ratio).round())
			if p.x < 2 or p.x >= 718 or p.y < 2 or p.y >= 1278: continue
			error += color_error(a.get_pixel(x, y), b.get_pixelv(p))
			count += 1
	return error / maxf(1.0, count)

func field_stats(a: Image) -> Vector2:
	var saturation = 0.0
	var total = 0.0
	var squares = 0.0
	var count = 0
	for y in range(0, a.get_height(), 8):
		for x in range(0, a.get_width(), 8):
			var c = a.get_pixel(x, y)
			var hi = maxf(c.r, maxf(c.g, c.b))
			var lo = minf(c.r, minf(c.g, c.b))
			var value = (c.r + c.g + c.b) / 3.0
			saturation += (hi-lo) / maxf(0.001, hi)
			total += value
			squares += value * value
			count += 1
	var mean = total / count
	return Vector2(saturation / count, sqrt(maxf(0.0, squares/count-mean*mean)) / maxf(0.001, mean))
