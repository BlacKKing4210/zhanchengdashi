extends Node
## Reproducible six-team drawing workload. External scene also runs against the installed debug APK.
const Main = preload("res://scripts/app/main.gd")
const Rules = preload("res://scripts/app/systems/multiplayer_rules.gd")
const Rig = preload("res://scripts/app/ui/animal_rig_motion.gd")
const UNIT_COUNT = 72
const WARMUP = 90
const SAMPLES = 180
const FIXTURE_SEED = 20261205

class ProfileApp extends Main:
	var metrics = {}
	var measured_frames: Array = []
	var collect = false
	var skip_units = false
	var static_animals = false
	var active_unit_id = -1
	var active_card_id = ""
	var branch_samples: Array = []
	func _auto_login_saved_account_on_startup() -> void: pass
	func _setup_online_room() -> void: pass
	func _load_rank_database() -> void: _ensure_rank_database_shape()
	func _save_rank_database() -> void: pass
	func _report_completed_battle(_type: String, _map: String, _outcome: String, _placement: int) -> void: pass
	func _draw() -> void:
		metrics = {}
		var started = Time.get_ticks_usec()
		super._draw()
		metrics["draw_us"] = Time.get_ticks_usec() - started
		if collect: measured_frames.append(metrics.duplicate())
	func measure(label: String, started: int) -> void:
		metrics[label] = int(metrics.get(label, 0)) + Time.get_ticks_usec() - started
	func _draw_world_tile_content(center: Vector2, tile: Dictionary, can_unlock: bool, cost: int) -> void:
		var started = Time.get_ticks_usec()
		super._draw_world_tile_content(center, tile, can_unlock, cost)
		measure("buildings_us", started)
	func _draw_unit(unit: Dictionary) -> void:
		if skip_units: return
		active_unit_id = int(unit.id)
		active_card_id = String(_unit_card(unit).id)
		var started = Time.get_ticks_usec()
		super._draw_unit(unit)
		measure("units_us", started)
		active_unit_id = -1
	func _has_animal_rig(card: Dictionary) -> bool:
		return false if static_animals else super._has_animal_rig(card)
	func _draw_animal_rig_visible(card: Dictionary, target: Rect2, action: String, seconds: float, tint: Color = Color.WHITE, flip_h: bool = false) -> bool:
		var started = Time.get_ticks_usec()
		var result = super._draw_animal_rig_visible(card, target, action, seconds, tint, flip_h)
		measure("rig_us", started)
		metrics["rig_draws"] = int(metrics.get("rig_draws", 0)) + 1
		if result and branch_samples.size() < 40:
			branch_samples.append({"unit_id":active_unit_id,"card_id":String(card.id),"action":action,"time":seconds,"branch":"rig","draw_succeeded":result})
		return result
	func _draw_animal_texture_at_foot(texture: Texture2D, foot: Vector2, size: Vector2, pose: Dictionary, visual_scale: float = 1.0, bottom_padding_ratio: float = 0.0, source_rect: Rect2 = Rect2()) -> void:
		super._draw_animal_texture_at_foot(texture, foot, size, pose, visual_scale, bottom_padding_ratio, source_rect)
		if active_unit_id >= 0:
			metrics["fallback_draws"] = int(metrics.get("fallback_draws", 0)) + 1
			if branch_samples.size() < 40: branch_samples.append({"unit_id":active_unit_id,"card_id":active_card_id,"branch":"fallback","has_rig":Rig.has_rig(active_card_id)})

var app: ProfileApp
var viewport: Viewport
var output = ""
var results: Array = []
var source_start = {}
var update_results: Array = []

func _ready() -> void:
	call_deferred("run")

func source_hashes() -> Dictionary:
	var result = {}
	for path in ["res://scripts/app/main.gd", "res://scripts/app/ui/animal_rig_motion.gd"]:
		result[path] = FileAccess.get_sha256(path) if FileAccess.file_exists(path) else "exported-source-remapped"
	return result

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--perf-output="): output = arg.trim_prefix("--perf-output=")
	if DisplayServer.get_name() == "headless":
		push_error("Rendered performance needs a GPU display")
		get_tree().quit(1)
		return
	source_start = source_hashes()
	GameAudio.set_music_enabled(false)
	GameAudio.set_sfx_enabled(false)
	viewport = get_viewport()
	app = ProfileApp.new()
	app.home_preview = true
	add_child(app)
	app.set_process(false)
	await get_tree().process_frame
	setup_fixture()
	for mode in ["full", "static_animals", "no_units"]:
		app.static_animals = mode == "static_animals"
		app.skip_units = mode == "no_units"
		app.branch_samples.clear()
		app.collect = false
		Rig._meshes.clear()
		Rig._mesh_order.clear()
		for n in range(WARMUP):
			animate_fixture(2.0 + float(n) / 60.0)
			app.queue_redraw()
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		app.measured_frames.clear()
		var intervals: Array = []
		var started = Time.get_ticks_usec()
		app.collect = true
		for n in range(SAMPLES):
			var tick = Time.get_ticks_usec()
			animate_fixture(2.0 + float(n) / 60.0)
			app.queue_redraw()
			await get_tree().process_frame
			intervals.append(Time.get_ticks_usec() - tick)
		await RenderingServer.frame_post_draw
		app.collect = false
		var totals = {}
		for row in app.measured_frames:
			for key in row: totals[key] = int(totals.get(key, 0)) + int(row[key])
		var means = {}
		for key in totals: means[key] = float(totals[key]) / maxi(1, app.measured_frames.size())
		intervals.sort()
		var result = {"mode":mode, "wall_seconds":(Time.get_ticks_usec()-started)/1000000.0,"frames":app.measured_frames.size(),"frame_p50_us":intervals[intervals.size()/2],"frame_p95_us":intervals[ceili(intervals.size()*.95)-1],"mean":means,"mesh_cache_count":Rig._meshes.size(),"draw_calls":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),"branch_samples":app.branch_samples.duplicate(true)}
		results.append(result)
		var brief = result.duplicate()
		brief.erase("branch_samples")
		print("BATTLE_RENDER_PERF ", JSON.stringify(brief))
		if not output.is_empty():
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
			viewport.get_texture().get_image().save_png(output + "/" + mode + ".png")
	app.static_animals = false
	app.skip_units = false
	# Actual consecutive render frames for branch/visual evidence; readback is outside all timed samples.
	for n in range(48):
		animate_fixture(float(n) / 60.0)
		app.queue_redraw()
		await get_tree().process_frame
		if n % 8 == 0 and not output.is_empty():
			await RenderingServer.frame_post_draw
			viewport.get_texture().get_image().save_png(output + "/proof-%02d.png" % n)
	# Fixed-step CPU decomposition, isolated from display pacing and all sampled GPU intervals.
	for unit in app.units:
		unit.hp = 1000000.0
		unit.max_hp = 1000000.0
		unit.cooldown = 9999.0
	for method in ["_update_units", "_update_battle"]:
		var timings: Array = []
		for n in range(240):
			var tick = Time.get_ticks_usec()
			app.call(method, 1.0 / 60.0)
			if n >= 60: timings.append(Time.get_ticks_usec() - tick)
		var total = 0
		for value in timings: total += int(value)
		timings.sort()
		update_results.append({"method":method,"mean_us":float(total)/timings.size(),"p50_us":timings[timings.size()/2],"p95_us":timings[ceili(timings.size()*.95)-1],"unit_count":app.units.size()})
	var report = {"seed":FIXTURE_SEED,"unit_count":app.units.size(),"team_count":app.room_active_team_ids.size(),"tiles":app.tiles.size(),"warmup_frames":WARMUP,"sample_frames":SAMPLES,"fixture":"72 supplied animals (12 rig types plus real bear fallback), 6 teams, frozen simulation/advancing authored motion; same deterministic central grid.","results":results,"source_start":source_start,"source_end":source_hashes(),"verifier_sha256":FileAccess.get_sha256(get_script().resource_path),"engine":Engine.get_version_info(),"platform":OS.get_name(),"renderer":RenderingServer.get_current_rendering_method(),"boundary":"Drawing hotspot decomposition; excludes combat simulation and does not substitute for installed-package normal battle presentation timings."}
	if not output.is_empty():
		report["fixed_step_cpu"] = update_results
		var file = FileAccess.open(output + "/render-profile.json", FileAccess.WRITE)
		file.store_string(JSON.stringify(report, "\t"))
		file.close()
	var valid = app.units.size() == UNIT_COUNT and app.room_active_team_ids.size() == 6 and report.source_start == report.source_end and results[0].mean.get("rig_draws",0) > 30 and results[1].mean.get("rig_draws",0) == 0
	app.queue_free()
	await get_tree().process_frame
	get_tree().quit(0 if valid else 1)

func setup_fixture() -> void:
	seed(FIXTURE_SEED)
	app.battle_mode = "multiplayer"
	app.screen = "battle"
	app.multiplayer_free_for_all = true
	app._reset_battle()
	var match_data = Rules.create_free_for_all_match(app._board_cell_type_rows(), FIXTURE_SEED)
	app.tiles = match_data.tiles
	app.room_match_data = match_data
	app.room_active_team_ids = match_data.team_ids.duplicate()
	app.room_base_keys = match_data.base_keys.duplicate(true)
	app.room_match_seed = FIXTURE_SEED
	app.battle_match_seed = FIXTURE_SEED
	app.battle_layout_seed = int(match_data.layout_seed)
	app.local_team_id = 1
	app._initialize_battle_team_colors(FIXTURE_SEED)
	app._init_multiplayer_state()
	app.multiplayer_board_bounds = Rules.board_bounds(app.tiles, Vector2.ZERO, app.HEX_SIZE)
	app.board_pan = Vector2.ZERO
	app.units.clear()
	app.effects.clear()
	var cast: Array[String] = []
	for card in app.cards:
		if Rig.has_rig(String(card.id)):
			cast.append(String(card.id))
		if cast.size() == 12: break
	cast.append("bear")
	for n in range(UNIT_COUNT):
		var team = n % 6 + 1
		app._spawn_unit(team, app._battle_base_key(team), cast[n % cast.size()], false, 0, {"skill_triggers_enabled":false})
		var unit: Dictionary = app.units.back()
		unit.pos = Vector2(float(n / 12) * 44 - 154, float(n % 12) * 38 - 209)
		unit.motion_moving = true
		unit.motion_move_direction = Vector2.RIGHT
		unit.motion_time = 0.0
	app._layout(Vector2(720,1280))
	app.toast_timer = 0

func animate_fixture(seconds: float) -> void:
	app.ui_time = seconds
	for i in range(app.units.size()):
		var unit: Dictionary = app.units[i]
		if i % 3 == 0:
			unit.motion_kind = "attack"
			unit.motion_duration = 0.54
			unit.motion_time = 0.54 - fposmod(seconds + i * 0.01, 0.54)
			unit.motion_direction = Vector2.RIGHT
