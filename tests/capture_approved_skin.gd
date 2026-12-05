extends Node

const Base = preload("res://tests/test_online_rewards_release.gd")
const OUTPUT = "res://temp/qa/approved-art-20261205/"
var app: Base.TestApp
var canvas: SubViewport
var failures = 0


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		get_tree().quit(1)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	GameAudio.set_music_enabled(false)
	GameAudio.set_sfx_enabled(false)
	canvas = SubViewport.new()
	canvas.size = Vector2i(720, 1280)
	canvas.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(canvas)
	app = Base.TestApp.new()
	canvas.add_child(app)
	app.set_process(false)
	await get_tree().process_frame
	await capture("lobby")
	app.wallet_gold = 1000000
	app.gacha_tickets = 1000000
	await capture("wallet-max")
	app.wallet_gold = 60
	app.gacha_tickets = 10
	await tap(app._nav_rect(1).get_center())
	check(app.screen == app.SCREEN_DECK, "deck navigation")
	await capture("deck")
	await tap(app._nav_rect(2).get_center())
	check(app.screen == app.SCREEN_LOBBY, "lobby navigation")
	await tap(app._start_rect().get_center())
	check(app.screen == app.SCREEN_BATTLE, "start single battle")
	await capture("battle")
	await capture_field_actions()
	await tap(app._pause_button_rect().get_center())
	check(app.pause_open, "pause opens")
	await capture("pause")
	await tap(app._pause_continue_rect().get_center())
	check(not app.pause_open, "resume")
	app._damage_tile(app._battle_base_key(app.ENEMY), app.PLAYER, 999999)
	check(app.game_over, "victory")
	await capture("victory")
	app.room_fill_with_ai = true
	app._start_multiplayer_match("", 3)
	check(app.room_players_per_side == 3 and app._should_draw_3v3_team_scoreboard(), "3v3 scoreboard")
	await capture("team")
	app._finish_multiplayer_battle("loss", false)
	check(app.result_text == "失败", "defeat")
	await capture("defeat")
	app._start_multiplayer_match("", 3, true)
	check(app.multiplayer_free_for_all and app._multiplayer_live_ranking().size() == 6, "six player map")
	await capture("ffa")
	canvas.size = Vector2i(720, 1560)
	await capture("ffa-tall")
	canvas.size = Vector2i(720, 1280)
	app._finish_multiplayer_free_for_all(6, false)
	await capture("ffa-result")
	app.queue_free()
	await get_tree().process_frame
	print("APPROVED_SKIN_CAPTURE failures=", failures)
	get_tree().quit(1 if failures else 0)


func tap(position: Vector2) -> void:
	for pressed in [true, false]:
		var event = InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = app.canvas_offset + position * app.canvas_scale
		canvas.push_input(event, true)
		await get_tree().process_frame


func capture_field_actions() -> void:
	var site = app.MultiplayerRules.INVALID_KEY
	for key in app.tiles:
		if app._can_unlock(key, app.PLAYER) and app._unlock_cost(key, app.PLAYER) > 0:
			site = key
			break
	check(site != app.MultiplayerRules.INVALID_KEY, "purchasable site")
	if site == app.MultiplayerRules.INVALID_KEY:
		return
	var position = app._world_to_canvas(app._hex_center(site))
	app.board_pan += Vector2(360, 700) - position
	app._layout(canvas.size)
	position = app._world_to_canvas(app._hex_center(site))
	var cost = app._unlock_cost(site, app.PLAYER)
	app.gold = cost - 1
	await tap(position)
	check(app.gold == cost - 1 and app.toast_text.contains("金币不足"), "insufficient gold feedback")
	await capture("no-gold", true)
	app.gold = cost + 10
	await tap(position)
	check(app.gold == 10 and not app._can_unlock(site, app.PLAYER), "exactly one purchase")
	await capture("purchase", true)
	app._spawn_unit(app.PLAYER, site, "rabbit")
	var victim = app.units.size() - 1
	var rabbit: Dictionary = app.units[victim]
	await tap(app._world_to_canvas(rabbit.pos) + Vector2(0, -8))
	check(app.selected_unit_id == rabbit.id, "unit selection")
	await capture("selected")
	app._spawn_unit(app.ENEMY, site, "parrot")
	var attacker = app.units.size() - 1
	app.units[attacker].pos = rabbit.pos + Vector2(61, -24)
	var health: float = rabbit.hp
	app._unit_attack_target(attacker, {"kind":"unit", "index":victim, "unit_id":rabbit.id, "pos":rabbit.pos, "tile":rabbit.tile}, 65)
	for frame in range(60):
		app.animal_skills.update_projectiles(1.0 / 60.0)
		app._update_effects(1.0 / 60.0)
		if float(rabbit.hp) < health:
			break
	check(float(rabbit.hp) < health, "ranged hit")
	await capture("hit")


func capture(id: String, keep_toast: bool = false) -> void:
	if not keep_toast:
		app.toast_timer = 0.0
	app.queue_redraw()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	check(canvas.get_texture().get_image().save_png(OUTPUT + id + ".png") == OK, id)


func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)
