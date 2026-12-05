extends Node2D

const PlayerDisplayName = preload("res://scripts/shared/player_display_name.gd")
const ProfileSyncRules = preload("res://scripts/shared/profile_sync_rules.gd")

const CardRules = preload("res://scripts/app/systems/card_rules.gd")
const BoardRules = preload("res://scripts/app/systems/board_rules.gd")
const DefenseTowerRules = preload("res://scripts/app/systems/defense_tower_rules.gd")
const AnimalSkillRules = preload("res://scripts/app/systems/animal_skill_rules.gd")
const AnimalSkillRuntime = preload("res://scripts/app/systems/animal_skill_runtime.gd")
const ProjectileVisualRules = preload("res://scripts/app/systems/projectile_visual_rules.gd")
var animal_skills = AnimalSkillRuntime.new(self)
const MultiplayerRules = preload("res://scripts/app/systems/multiplayer_rules.gd")
const ClassicMapRules = preload("res://scripts/app/systems/classic_map_rules.gd")
const RankingRules = preload("res://scripts/app/systems/ranking_rules.gd")
const RankAIDecks = preload("res://scripts/app/systems/rank_ai_decks.gd")
const PlayerNameLibrary = preload("res://scripts/core/player_name_library.gd")
const RankMirrorRules = preload("res://scripts/app/systems/rank_mirror_rules.gd")
const UnitMotionFeedback = preload("res://scripts/app/systems/unit_motion_feedback.gd")
const UnitSequenceAnimation = preload("res://scripts/app/systems/unit_sequence_animation.gd")
const DeckService = preload("res://scripts/foundation/deck/deck_service.gd")
const GachaService = preload("res://scripts/foundation/gacha/gacha_service.gd")
const PageRouter = preload("res://scripts/foundation/ui/page_router.gd")
const MainPageLayout = preload("res://scripts/foundation/ui/main_page_layout.gd")
const HanddrawnSkin = preload("res://scripts/app/ui/handdrawn_ui_skin.gd")
const GachaEffects = preload("res://scripts/app/ui/gacha_effects.gd")
const BattleWoodland = preload("res://scripts/app/ui/battle_woodland.gd")
var drawing_battle_world: bool = false
var canvas_view_size = Vector2(720, 1280)
const BattleAnalyticsContract = preload("res://scripts/shared/battle_analytics_contract.gd")
const AccountIdentityRules = preload("res://scripts/shared/account_identity_rules.gd")
const GmResourceRules = preload("res://scripts/app/systems/gm_resource_rules.gd")
const RuntimeGmPanel = preload("res://scripts/app/ui/runtime_gm_panel.gd")
const AccountAvatarPicker = preload("res://scripts/app/ui/account_avatar_picker.gd")
const HomeRules = preload("res://scripts/shared/home_rules.gd")
const HomeView = preload("res://scripts/app/ui/home_view.gd")
const GachaNewHeroReveal = preload("res://scripts/app/ui/gacha_new_hero_reveal.gd")
const GachaView = preload("res://scripts/app/ui/gacha_view.gd")
const ANIMAL_RIG_RENDERER_PATH = "res://scripts/app/ui/animal_rig_motion.gd"
const ANIMAL_MOTION_GALLERY_PATH = "res://scenes/ui/animal_motion_gallery.tscn"

const DESIGN_SIZE = Vector2(720.0, 1280.0)
const HEX_SIZE = 43.0
const DEFAULT_BATTLE_CAMERA_ZOOM = 1.30
const GRID_COLS = BoardRules.GRID_COLS
const GRID_ROWS = BoardRules.GRID_ROWS
const PLAYER = BoardRules.PLAYER
const ENEMY = BoardRules.ENEMY
const NEUTRAL = BoardRules.NEUTRAL

const SCREEN_LOBBY = "lobby"
const SCREEN_HOME = "home"
const SCREEN_DECK = "deck"
const SCREEN_BATTLE = "battle"
const SCREEN_GACHA = "gacha"
const SCREEN_ROOM = "room"

const BATTLE_MODE_CLASSIC = "classic"
const BATTLE_MODE_MULTIPLAYER = "multiplayer"
const MULTIPLAYER_HOT_BADGE_TEXT = "HOT!"

const DECK_SIZE = 8
const BATTLE_TIME = 180.0
const STARTING_GOLD = 60
const INCOME_INTERVAL = 3.0
const BASE_INCOME = 12
const MINE_INCOME = 10
const TOWER_DAMAGE = 44.0
const BASE_ATTACK_DAMAGE = 2.0
const TOWER_RANGE = 210.0
# One configured movement-speed unit travels half a hex cell per second.
# Table values remain final panel values; apply this baseline only in battle.
const UNIT_MOVE_SPEED_MULT = 0.5
const UNIT_ATTACK_SPEED_MULT = 0.5
const UNIT_BASE_ATTACK_COOLDOWN = 0.85
const ANIMAL_RARITY_VISUAL_SCALES = {
	"common": 1.0,
	"rare": 1.2,
	"epic": 1.5,
	"legendary": 1.8,
}
const INTEGRATED_ANIMAL_ART_DISPLAY_SCALE = 1.35
const INTEGRATED_ANIMAL_ART_CARD_IDS = {
	# Values are cleaned subject-bottom padding divided by the 480-pixel source height.
	"mouse": 112.0 / 480.0,
	"ant": 112.0 / 480.0,
	"sparrow": 137.0 / 480.0,
	"frog": 134.0 / 480.0,
	"rabbit": 106.0 / 480.0,
	"chicken": 91.0 / 480.0,
	"pigeon": 147.0 / 480.0,
	"hamster": 119.0 / 480.0,
	"snail": 138.0 / 480.0,
	"tadpole": 136.0 / 480.0,
	"cat": 98.0 / 480.0,
	"dog": 97.0 / 480.0,
	"duck": 107.0 / 480.0,
	"squirrel": 140.0 / 480.0,
	"hedgehog": 101.0 / 480.0,
	"turtle": 120.0 / 480.0,
	"goat": 98.0 / 480.0,
	"sheep": 91.0 / 480.0,
	"parrot": 127.0 / 480.0,
	"fox": 90.0 / 480.0,
	"monkey": 89.0 / 480.0,
	"pig": 77.0 / 480.0,
	"deer": 62.0 / 480.0,
	"beaver": 112.0 / 480.0,
	"otter": 113.0 / 480.0,
	"penguin": 107.0 / 480.0,
	"peacock": 94.0 / 480.0,
	"kangaroo": 73.0 / 480.0,
	"seal": 117.0 / 480.0,
	"swan": 115.0 / 480.0,
	"wolf": 83.0 / 480.0,
	"horse": 85.0 / 480.0,
	"cow": 82.0 / 480.0,
	"zebra": 119.0 / 480.0,
	"camel": 77.0 / 480.0,
	"dolphin": 103.0 / 480.0,
	"falcon": 125.0 / 480.0,
	"boar": 106.0 / 480.0,
	"crane": 90.0 / 480.0,
	"lynx": 78.0 / 480.0,
}
const CARD_SPEED_FAST_THRESHOLD = 65.0
const CARD_SPEED_SUPER_FAST_THRESHOLD = 75.0
const SKILL_AURA_RADIUS = HEX_SIZE * 3.2
const SKILL_AOE_RADIUS = HEX_SIZE * 1.45
const SKILL_SUPPORT_RADIUS = HEX_SIZE * 3.4
const SKILL_SLOW_SECONDS = 2.4
const SKILL_STUN_SECONDS = 0.72
const STARTING_GACHA_TICKETS = 10
const BATTLE_WIN_REWARD_TICKETS = 3
const BATTLE_LOSS_REWARD_TICKETS = 1
const RANK_DB_PATH = "user://rank_mirror_db.json"
const MIRROR_LIMIT_PER_RANK = 20
const ENEMY_FIRST_UNLOCK_DELAY = 4.0
const ENEMY_UNLOCK_INTERVAL = 2.2
const PROJECTILE_TIME = 0.30
const MULTIPLAYER_BATTLE_TIME = 360.0
const MULTIPLAYER_FREE_FOR_ALL_TIME = MULTIPLAYER_BATTLE_TIME
const MULTIPLAYER_AI_UNLOCK_INTERVAL = 4.5
const BATTLE_TOTAL_ANIMAL_CAP = 72
const BOARD_DRAG_THRESHOLD = 12.0
const TOWER_BASE_COST = 50
const TOWER_COST_STEP = 50
const ONLINE_SIMULATION_STEP = 0.05
const ONLINE_SNAPSHOT_INTERVAL = 0.20
const ONLINE_ROOM_CODE_LENGTH = 6
const ONLINE_AUTO_RETRY_INITIAL_DELAY = 1.5
const ONLINE_AUTO_RETRY_MAX_DELAY = 15.0
const ACCOUNT_PASSWORD_REVEAL_SECONDS = 10.0
const ACCOUNT_CREDENTIAL_CLIPBOARD_SECONDS = 60.0
const GOLD_GAIN_FEEDBACK_DURATION = 0.90
const GOLD_GAIN_FEEDBACK_RISE = 38.0
const GOLD_GAIN_FEEDBACK_MERGE_WINDOW = 0.18
const UNIT_VALUE_FEEDBACK_DURATION = 0.90
const UNIT_VALUE_FEEDBACK_RISE = 38.0
const UNIT_VALUE_FEEDBACK_MERGE_WINDOW = 0.18
const RESULT_PLAYER_ROW_HEIGHT = 72.0
const RESULT_PLAYER_ROW_GAP = 10.0
const ROOM_WARM_HUES = [0.015, 0.075, 0.135]
const ROOM_COOL_HUES = [0.50, 0.59, 0.69]

const UNIT_LOW_PRICE = BoardRules.UNIT_LOW_PRICE
const UNIT_MID_PRICE = BoardRules.UNIT_MID_PRICE
const UNIT_HIGH_PRICE = BoardRules.UNIT_HIGH_PRICE

const PLAYER_BASE = BoardRules.PLAYER_BASE
const ENEMY_BASE = BoardRules.ENEMY_BASE

const COLOR_LINE = Color(0.07, 0.09, 0.14)
const COLOR_BLUE = Color(0.25, 0.55, 0.95)
const COLOR_PURPLE = Color(0.32, 0.22, 0.65)
const COLOR_YELLOW = Color(1.0, 0.80, 0.25)
const COLOR_ORANGE = Color(1.0, 0.54, 0.13)
const COLOR_GREEN = Color(0.49, 0.82, 0.37)
const COLOR_RED = Color(0.95, 0.34, 0.32)
const COLOR_GOLD = Color(1.0, 0.62, 0.08)
const BACKGROUND_BASE_COLOR = Color(0.60, 0.85, 0.50)
const BACKGROUND_TOP_COLOR = Color(0.68, 0.90, 0.60)

const COLLECTION_COLUMNS = 4
const COLLECTION_CARD_SIZE = Vector2(132.0, 158.0)
const COLLECTION_CARD_GAP = Vector2(24.0, 18.0)
const DETAIL_PULSE_SECONDS = 0.28
const DETAIL_UPGRADE_MOTION_SECONDS = 0.55
const GACHA_FX_SECONDS = 0.72
const GACHA_CARD_REVEAL_INTERVAL = 0.18
const GACHA_CARD_FLIP_SECONDS = 0.34
const UNLOCK_CARD_POPUP_SECONDS = 1.08
const BUILDING_CARD_PREVIEW_SECONDS = 3.0
const MINE_CARD_ID = "gold_mine_card"
const COMMON_DEFENSE_CARD_ID = "defense_watch_tower"
const CARD_KIND_ANIMAL = "animal"
const CARD_KIND_DEFENSE = "defense"
const CARD_KIND_MINE = "mine"

const UNIT_ART = {
	"rabbit": preload("res://assets/art/units/rabbit.png"),
	"wolf": preload("res://assets/art/units/wolf.png"),
	"bear": preload("res://assets/art/units/bear.png"),
}

const BUILDING_ART = {
	"base": preload("res://assets/art/buildings/base.png"),
	"barracks": preload("res://assets/art/buildings/barracks.png"),
	"tower": preload("res://assets/art/buildings/tower.png"),
	"mine": preload("res://assets/art/buildings/mine.png"),
	"hall": preload("res://assets/art/buildings/hall.png"),
}

const RANK_CASTLE_ART = {
	"bronze": preload("res://assets/art/buildings/rank_castles/castle_bronze.png"),
	"silver": preload("res://assets/art/buildings/rank_castles/castle_silver.png"),
	"gold": preload("res://assets/art/buildings/rank_castles/castle_gold.png"),
	"platinum": preload("res://assets/art/buildings/rank_castles/castle_platinum.png"),
	"diamond": preload("res://assets/art/buildings/rank_castles/castle_diamond.png"),
	"star": preload("res://assets/art/buildings/rank_castles/castle_star.png"),
	"king": preload("res://assets/art/buildings/rank_castles/castle_king.png"),
}

const NAV_ITEMS = [
	{"id": SCREEN_HOME, "label": "家园", "locked": false},
	{"id": SCREEN_DECK, "label": "编组", "locked": false},
	{"id": SCREEN_LOBBY, "label": "战斗", "locked": false},
	{"id": SCREEN_GACHA, "label": "抽卡", "locked": false},
	{"id": SCREEN_ROOM, "label": "房间", "locked": false},
]

var tiles = {}
var units = []
var unit_index_cache = {}
var tower_target_locks = {}
var effects = []
var projectile_visual_serial = 0
var online_projectile_visual_seen = {}
var online_projectile_visual_match = ""
var online_projectile_visual_highest = 0
var animal_texture_visible_rect_cache = {}
var animal_region_visible_rect_cache = {}
var cards = []
var card_indices_by_id: Dictionary = {}
var deck = []
var enemy_deck = []
var enemy_card_levels = {}

var card_counts = {}
var card_levels = {}
var gacha_tickets = STARTING_GACHA_TICKETS
var last_gacha_cards = []
var gacha_detail_card_id = ""
var gacha_pending_cards = []
var gacha_card_flip_timers = []
var gacha_fx_timer = 0.0
var gacha_reveal_timer = 0.0
var gacha_new_card_ids: Dictionary = {}
var gacha_hero_reveal
var gacha_view
var rank_db = {}
var active_match_mirror = {}
var active_match_rank_key = ""
var active_match_player_stars = RankingRules.INITIAL_STARS
var last_rank_result = {}

var screen = SCREEN_LOBBY
var home_view
var home_preview = OS.is_debug_build() and OS.get_cmdline_user_args().has("--home-preview")
var home_pending_action: Dictionary = {}
var home_inflight_baseline: Dictionary = {}
var home_request_elapsed = 0.0
var home_preview_save_path = "user://home_preview_v1.json"
var battle_mode = BATTLE_MODE_CLASSIC
var selected_tile = Vector2i(-99, -99)
var selected_unit_id: int = -1
var selected_slot = 0
var selected_card_id = ""
var selected_building_card_id = ""
var selected_building_card_team = NEUTRAL
var selected_building_card_timer = 0.0
var selected_building_card_key = MultiplayerRules.INVALID_KEY
var pending_equip_card_id = ""
var deck_scroll = 0.0
var deck_visual_styles: Dictionary = {}

var gold = STARTING_GOLD
var enemy_gold = STARTING_GOLD
var battle_timer = BATTLE_TIME
var income_timer = INCOME_INTERVAL
var enemy_timer = 1.0
var multiplayer_gold = {}
var multiplayer_ai_timers = {}
var multiplayer_alive = {}
var multiplayer_placements = {}
var multiplayer_team_decks = {}
var multiplayer_team_card_levels = {}
var team_spawned_legendary_buildings = {}
var multiplayer_placement = 0
var multiplayer_free_for_all = false
var last_multiplayer_star_delta = 0
var room_players_per_side = 1
var room_fill_with_ai = true
var room_invite_code = ""
var room_human_teams = {PLAYER: "我"}
var room_pending_invites = {}
var room_active_team_ids = []
var room_base_keys = {}
var room_map_id = ""
var room_map_name = ""
var room_match_data = {}
var room_requested_map_id = ""
var room_match_seed = 0
var room_result = ""
var authority_room_result = ""
var free_for_all_room_snapshot = {}
var online_room_service: Node
var online_connection_state = "offline"
var online_auto_connect_enabled = false
var startup_auto_connect_test_enabled = false
var online_reconnect_timer = -1.0
var online_reconnect_delay = ONLINE_AUTO_RETRY_INITIAL_DELAY
var online_room_active = false
var online_room_is_host = false
var online_room_can_start = false
var online_room_ready = false
var online_room_revision = 0
var online_room_pending_action = ""
var online_room_pending_revision = -1
var online_room_pending_confirmed = false
var online_room_join_code = ""
var online_room_slots = []
var online_match_id = ""
var online_match_authority = false
var online_snapshot_timer = 0.0
var online_simulation_accumulator = 0.0
var online_snapshot_sequence = 0
var online_last_received_sequence = -1
var online_command_sequence = 0
var online_last_command_sequences = {}
var local_battle_report_id = ""
var local_battle_report_submitted = false
var local_team_id = PLAYER
var classic_map_id = ""
var classic_map_name = ""
var classic_requested_map_id = ""
var classic_base_keys = {}
var battle_match_seed = 0
var battle_layout_seed = 0
var team_territory_colors = {}
var team_unlocked_colors = {}
var tower_purchase_counts = {}
var combat_building_keys = []
var game_over = false
var result_ack_pending = false
var result_ack_delay = 0.0
var pause_open = false
var account_center_open = false
var player_agreement_open = false
var account_switch_open = false
var account_manual_login_open = false
var account_switch_entries: Array = []
var account_switch_loading = false
var account_username_field: LineEdit
var account_name_field: LineEdit
var account_password_field: LineEdit
var online_room_code_field: LineEdit
var online_room_code_syncing = false
var account_pending_auth_name = ""
var account_pending_auth_password = ""
var account_session_auth_name = ""
var account_session_password = ""
var account_password_revealed = false
var account_password_reveal_timer = 0.0
var account_clipboard_payload = ""
var account_clipboard_clear_timer = 0.0
var account_profile_sync_timer = 0.0
var account_profile_signature = ""
var account_confirmed_profile: Dictionary = {}
var account_pending_profile: Dictionary = {}
var account_applied_user_id = ""
var account_selected_avatar_id = AccountIdentityRules.DEFAULT_AVATAR_ID
var account_identity_saving = false
var account_avatar_picker = null
var animal_motion_gallery = null
var animal_rig_renderer: Script
var battle_reward_given = false
var last_battle_reward_tickets = 0
var last_battle_reward_gold = 0
var wallet_gold = STARTING_GOLD
var reward_rng = RandomNumberGenerator.new()
var result_text = ""
var result_player_entries = []
var result_players_scroll = 0.0
var toast_text = ""
var toast_timer = 0.0
var detail_pulse_timer = 0.0
var detail_upgrade_motion_timer = 0.0
var ui_time = 0.0
var board_origin = Vector2.ZERO # Classic-mode board origin only.
var board_pan = Vector2.ZERO # Multiplayer camera pan; never store it in world state.
var multiplayer_board_bounds = Rect2(Vector2.ZERO, Vector2.ZERO)
var battle_ground = preload("res://scripts/app/ui/battle_terrain_mesh.gd").new()
var ground_navigation: AStar2D = AStar2D.new()
var ground_navigation_ids = {}
var canvas_scale = 1.0
var canvas_offset = Vector2.ZERO
var next_unit_id = 1
var board_pointer_down = false
var board_pointer_dragged = false
var board_pointer_started_in_view = false
var board_pointer_start = Vector2.ZERO
var board_pointer_last = Vector2.ZERO
var board_pointer_distance = 0.0
var gm_panel = null
var gm_panel_paused_battle = false
var gm_previous_pause_open = false

var font: Font
var texture_cache = {}
var page_router: RefCounted
var main_page_layout: RefCounted
var text_draw_origin = Vector2.ZERO
var text_draw_rotation = 0.0
var text_draw_scale = Vector2.ONE


func _ready() -> void:
	randomize()
	reward_rng.randomize()
	var ui_font = SystemFont.new()
	ui_font.font_names = PackedStringArray(["Microsoft YaHei", "Noto Sans CJK SC", "Noto Sans CJK", "Droid Sans Fallback", "sans-serif"])
	ui_font.font_weight = 700
	font = ui_font
	main_page_layout = MainPageLayout.new(DESIGN_SIZE)
	page_router = PageRouter.new()
	for nav_item in NAV_ITEMS:
		page_router.register_page(String(nav_item["id"]), not bool(nav_item.get("locked", false)))
	page_router.register_page(SCREEN_BATTLE)
	page_router.go_to(screen)
	_load_cards()
	_prewarm_defense_tower_art()
	_init_player_collection()
	_init_deck()
	_init_enemy_deck()
	_load_rank_database()
	_reset_room()
	_reset_battle()
	_setup_online_room()
	_setup_account_fields()
	_setup_online_room_code_field()
	if home_preview:
		_home_load_preview()
		screen = SCREEN_HOME
		page_router.go_to(SCREEN_HOME)
		home_view.enter()
	call_deferred("_auto_login_saved_account_on_startup")


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		_close_gm_panel()
		_close_account_avatar_picker()
		_clear_all_account_password_memory()
		_release_account_field_focus()


func _process(delta: float) -> void:
	ui_time += delta
	if _is_gm_panel_open() and _is_online_match_active():
		_close_gm_panel()
		_toast("互联网对战已开始，GM 面板已关闭")
	if toast_timer > 0.0:
		toast_timer -= delta
	if detail_pulse_timer > 0.0:
		detail_pulse_timer = maxf(0.0, detail_pulse_timer - delta)
	if detail_upgrade_motion_timer > 0.0:
		detail_upgrade_motion_timer = maxf(0.0, detail_upgrade_motion_timer - delta)
	if account_password_reveal_timer > 0.0:
		account_password_reveal_timer = maxf(0.0, account_password_reveal_timer - delta)
		if account_password_reveal_timer <= 0.0:
			account_password_revealed = false
	_update_account_clipboard_expiry(delta)
	_update_building_card_preview(delta)
	_update_gacha_animation(delta)
	if gacha_view != null:
		gacha_view.update()
	result_ack_delay = maxf(0.0, result_ack_delay - delta)
	_update_account_fields_layout()
	_update_online_room_code_field_layout()
	_update_server_profile_sync(delta)
	_update_online_auto_connection(delta)
	if home_view != null:
		home_view.update(delta)
		_home_update_request(delta)

	if screen == SCREEN_BATTLE and not pause_open:
		if _is_online_match_active():
			if game_over or not online_match_authority:
				_update_effects(delta)
			else:
				_update_online_authority_battle(delta)
			if online_match_authority:
				_update_online_authority_snapshot(delta)
		elif game_over:
			_update_effects(delta)
		else:
			_update_battle(delta)

	queue_redraw()


func _input(event: InputEvent) -> void:
	if _is_animal_motion_gallery_open():
		if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
			_close_animal_motion_gallery()
			get_viewport().set_input_as_handled()
		return
	if screen == SCREEN_GACHA and gacha_view != null and gacha_view.history_open and event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		gacha_view.history_open = false
		get_viewport().set_input_as_handled()
		return
	if _new_hero_reveal_active() and event is InputEventKey:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F2 or event.physical_keycode == KEY_F2:
			if _toggle_gm_panel():
				get_viewport().set_input_as_handled()
			return
		if event.keycode == KEY_ESCAPE and _is_account_avatar_picker_open():
			_close_account_avatar_picker()
			get_viewport().set_input_as_handled()
			return
		if event.keycode == KEY_ESCAPE and _is_gm_panel_open():
			_close_gm_panel()
			get_viewport().set_input_as_handled()
			return
	if _is_gm_panel_open():
		return
	if _is_account_avatar_picker_open():
		return
	var pointer_position = Vector2.ZERO
	var pressed = false
	if event is InputEventMouseButton:
		pressed = event.pressed and event.button_index == MOUSE_BUTTON_LEFT
		pointer_position = event.position
	elif event is InputEventScreenTouch:
		pressed = event.pressed
		pointer_position = event.position
	if not pressed:
		return
	if account_name_field != null and account_name_field.visible and account_name_field.get_global_rect().has_point(pointer_position):
		_focus_account_field(account_name_field)
		return
	if account_username_field != null and account_username_field.visible and account_username_field.get_global_rect().has_point(pointer_position):
		_focus_account_field(account_username_field)
		return
	if account_password_field != null and account_password_field.visible and account_password_field.get_global_rect().has_point(pointer_position):
		_focus_account_field(account_password_field)
		return
	if _online_room_code_field_should_show() and online_room_code_field != null and online_room_code_field.get_global_rect().has_point(pointer_position):
		_focus_online_room_code_input()


func _unhandled_input(event: InputEvent) -> void:
	if _is_gm_panel_open() or _is_account_avatar_picker_open() or _is_animal_motion_gallery_open():
		return
	if screen == SCREEN_HOME and not account_center_open:
		_layout(get_viewport_rect().size)
		if _ensure_home().handle_pointer(event):
			return
	if screen == SCREEN_ROOM and _handle_online_room_keyboard(event):
		return
	if _handle_result_scroll_input(event):
		return
	if _handle_multiplayer_pointer_input(event):
		return
	if event is InputEventMouseButton:
		if screen == SCREEN_DECK and event.pressed:
			_layout(get_viewport_rect().size)
			var deck_pos = _screen_to_canvas(event.position)
			var in_collection_frame = _collection_frame_rect().has_point(deck_pos)
			if in_collection_frame and event.button_index == MOUSE_BUTTON_WHEEL_UP:
				_scroll_deck(-82.0)
				return
			if in_collection_frame and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				_scroll_deck(82.0)
				return
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_handle_tap(event.position)
	elif event is InputEventScreenTouch and event.pressed:
		_handle_tap(event.position)
	elif screen == SCREEN_DECK and event is InputEventScreenDrag:
		_layout(get_viewport_rect().size)
		var drag_pos = _screen_to_canvas(event.position)
		if _collection_frame_rect().has_point(drag_pos):
			_scroll_deck(-event.relative.y / maxf(canvas_scale, 0.001))
	elif screen == SCREEN_DECK and event is InputEventMouseMotion:
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			_layout(get_viewport_rect().size)
			var drag_pos = _screen_to_canvas(event.position)
			if _collection_frame_rect().has_point(drag_pos):
				_scroll_deck(-event.relative.y / maxf(canvas_scale, 0.001))
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_R and screen == SCREEN_BATTLE:
			_restart_battle()
		elif event.keycode == KEY_ESCAPE and screen == SCREEN_BATTLE:
			pause_open = not pause_open
			GameAudio.set_paused_mix(pause_open)


func _gm_debug_available() -> bool:
	return OS.is_debug_build()


func _toggle_gm_panel() -> bool:
	if not _gm_debug_available():
		return false
	if _is_gm_panel_open():
		_close_gm_panel()
		return true
	if _is_online_match_active():
		_toast("互联网对战期间禁止打开 GM 面板")
		return true
	var panel = _ensure_gm_panel()
	if panel == null:
		return false
	if screen == SCREEN_BATTLE:
		gm_panel_paused_battle = true
		gm_previous_pause_open = pause_open
		pause_open = true
		GameAudio.set_paused_mix(true)
	panel.call("show_panel", _gm_context())
	return true


func _ensure_gm_panel():
	if not _gm_debug_available():
		return null
	if is_instance_valid(gm_panel):
		return gm_panel
	gm_panel = RuntimeGmPanel.new()
	gm_panel.name = "RuntimeGmPanel"
	gm_panel.connect("resource_change_requested", Callable(self, "_on_gm_resource_change_requested"))
	gm_panel.connect("panel_closed", Callable(self, "_on_gm_panel_closed"))
	add_child(gm_panel)
	return gm_panel


func _close_gm_panel() -> void:
	if not is_instance_valid(gm_panel) or not bool(gm_panel.call("is_panel_open")):
		return
	gm_panel.call("hide_panel")


func _is_gm_panel_open() -> bool:
	return is_instance_valid(gm_panel) and bool(gm_panel.call("is_panel_open"))


func _on_gm_panel_closed() -> void:
	if gm_panel_paused_battle:
		pause_open = gm_previous_pause_open
		GameAudio.set_paused_mix(pause_open)
	gm_panel_paused_battle = false
	gm_previous_pause_open = false


func _gm_context() -> Dictionary:
	var card_entries = []
	for card_value in cards:
		if typeof(card_value) != TYPE_DICTIONARY:
			continue
		var card: Dictionary = card_value
		var card_id = String(card.get("id", ""))
		if card_id.is_empty():
			continue
		card_entries.append({"id": card_id, "name": String(card.get("name", card_id))})
	return {
		"debug_build": _gm_debug_available(),
		"online_match_active": _is_online_match_active(),
		"logged_in": not OnlineRoom.current_user_id.is_empty(),
		"classic_battle_active": screen == SCREEN_BATTLE and battle_mode == BATTLE_MODE_CLASSIC,
		"resources": {
			GmResourceRules.RESOURCE_BATTLE_GOLD: gold,
			GmResourceRules.RESOURCE_GACHA_TICKETS: gacha_tickets,
		},
		"card_counts": card_counts.duplicate(true),
		"card_levels": card_levels.duplicate(true),
		"cards": card_entries,
	}


func _gm_current_value(resource_id: String, card_id: String) -> int:
	match resource_id:
		GmResourceRules.RESOURCE_BATTLE_GOLD:
			return gold
		GmResourceRules.RESOURCE_GACHA_TICKETS:
			return gacha_tickets
		GmResourceRules.RESOURCE_CARD_COUNT:
			return _card_total_count(card_id)
		GmResourceRules.RESOURCE_CARD_LEVEL:
			return _card_level(card_id)
	return 0


func _on_gm_resource_change_requested(resource_id: String, operation_id: String, amount_text: String, card_id: String) -> void:
	if not is_instance_valid(gm_panel):
		return
	var current_value = _gm_current_value(resource_id, card_id)
	var result = GmResourceRules.evaluate(resource_id, operation_id, amount_text, current_value, _gm_context(), card_id)
	if not bool(result.get("ok", false)):
		gm_panel.call("show_result", String(result.get("message", "GM 操作失败")), false)
		return
	var next_value = int(result.get("next_value", current_value))
	match resource_id:
		GmResourceRules.RESOURCE_BATTLE_GOLD:
			gold = next_value
		GmResourceRules.RESOURCE_GACHA_TICKETS:
			gacha_tickets = next_value
		GmResourceRules.RESOURCE_CARD_COUNT:
			card_counts[card_id] = next_value
		GmResourceRules.RESOURCE_CARD_LEVEL:
			card_levels[card_id] = next_value
	gm_panel.call("set_context", _gm_context())
	gm_panel.call("show_result", String(result.get("message", "GM 操作成功")), true)
	_toast(String(result.get("message", "GM 操作成功")))
	queue_redraw()


func _restart_battle() -> void:
	if screen != SCREEN_BATTLE:
		return
	if _is_online_match_active():
		_toast("互联网对战不能由单个客户端重开")
		return
	_reset_battle()
	GameAudio.play_battle_music()


func _handle_result_scroll_input(event: InputEvent) -> bool:
	if screen != SCREEN_BATTLE or not game_over:
		return false
	_layout(get_viewport_rect().size)
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		var canvas_pos = _screen_to_canvas(event.position)
		if _result_other_players_rect().has_point(canvas_pos):
			_scroll_result_players(-82.0 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 82.0)
			return true
	if event is InputEventScreenDrag:
		var touch_pos = _screen_to_canvas(event.position)
		if _result_other_players_rect().has_point(touch_pos):
			_scroll_result_players(-event.relative.y / maxf(canvas_scale, 0.001))
			return true
	if event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		var mouse_pos = _screen_to_canvas(event.position)
		if _result_other_players_rect().has_point(mouse_pos):
			_scroll_result_players(-event.relative.y / maxf(canvas_scale, 0.001))
			return true
	return false


func _handle_multiplayer_pointer_input(event: InputEvent) -> bool:
	if screen != SCREEN_BATTLE or not _uses_axial_battle_map():
		return false
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_begin_board_pointer(event.position)
			else:
				_end_board_pointer(event.position)
			return true
		if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_layout(get_viewport_rect().size)
			if _battle_view_rect().has_point(_screen_to_canvas(event.position)) and not _battle_hud_has_point(_screen_to_canvas(event.position)) and not pause_open and not game_over:
				board_pan.y += 84.0 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -84.0
				_clamp_board_pan()
				return true
	if event is InputEventMouseMotion and board_pointer_down:
		_move_board_pointer(event.position, event.relative)
		return true
	if event is InputEventScreenTouch:
		if event.pressed:
			_begin_board_pointer(event.position)
		else:
			_end_board_pointer(event.position)
		return true
	if event is InputEventScreenDrag and board_pointer_down:
		_move_board_pointer(event.position, event.relative)
		return true
	return false


func _begin_board_pointer(screen_pos: Vector2) -> void:
	_layout(get_viewport_rect().size)
	board_pointer_down = true
	board_pointer_dragged = false
	board_pointer_start = screen_pos
	board_pointer_last = screen_pos
	board_pointer_distance = 0.0
	var canvas_pos = _screen_to_canvas(screen_pos)
	board_pointer_started_in_view = _battle_view_rect().has_point(canvas_pos) and not _battle_hud_has_point(canvas_pos) and not pause_open and not game_over


func _move_board_pointer(screen_pos: Vector2, relative: Vector2) -> void:
	if not board_pointer_down:
		return
	board_pointer_distance = screen_pos.distance_to(board_pointer_start) / maxf(canvas_scale, 0.001)
	if board_pointer_started_in_view and board_pointer_distance >= BOARD_DRAG_THRESHOLD:
		board_pointer_dragged = true
	if board_pointer_dragged:
		board_pan += relative / maxf(canvas_scale, 0.001)
		_clamp_board_pan()
	board_pointer_last = screen_pos


func _end_board_pointer(screen_pos: Vector2) -> void:
	if not board_pointer_down:
		return
	var should_tap = not board_pointer_dragged
	# A gesture that began on an overlay must never fall through on release.
	if _battle_hud_has_point(_screen_to_canvas(board_pointer_start)):
		should_tap = should_tap and board_pointer_distance < BOARD_DRAG_THRESHOLD and _battle_hud_has_point(_screen_to_canvas(screen_pos))
	board_pointer_down = false
	board_pointer_started_in_view = false
	board_pointer_distance = 0.0
	if should_tap:
		_handle_tap(screen_pos)


func _handle_tap(screen_pos: Vector2) -> void:
	if _is_animal_motion_gallery_open():
		return
	_layout(get_viewport_rect().size)
	var pos = _screen_to_canvas(screen_pos)
	if gacha_view != null:
		gacha_view.sync_identity()
	if _new_hero_reveal_active():
		gacha_hero_reveal.tap()
		return
	if screen == SCREEN_GACHA and gacha_view != null and gacha_view.tap_modal(pos):
		return
	if screen == SCREEN_HOME and home_view != null and (not home_view.modal.is_empty() or home_view.busy):
		home_view.tap(pos)
		return
	if account_center_open:
		_handle_account_center_tap(pos)
		return

	if screen != SCREEN_BATTLE:
		if screen == SCREEN_LOBBY and _lobby_base_rect().has_point(pos):
			account_center_open = true
			player_agreement_open = false
			account_switch_open = false
			account_manual_login_open = false
			_sync_account_identity_editor(true)
			_set_account_fields_visible(true)
			_ensure_online_room_connection()
			GameAudio.play_sfx("ui_confirm")
			return
		if _handle_nav(pos):
			return
		if screen == SCREEN_HOME:
			_ensure_home().tap(pos)
			return
		if screen == SCREEN_LOBBY and _multiplayer_start_rect().has_point(pos):
			GameAudio.play_sfx("ui_confirm")
			_start_lobby_multiplayer_match()
			return
		if screen == SCREEN_LOBBY and _start_rect().has_point(pos):
			_start_match()
			return
		if screen == SCREEN_ROOM:
			_handle_room_tap(pos)
			return
		if screen == SCREEN_DECK:
			_handle_deck_tap(pos)
			return
		if screen == SCREEN_GACHA:
			_handle_gacha_tap(pos)
			return

	if game_over:
		if _result_return_rect().has_point(pos) and result_ack_delay <= 0.0:
			result_ack_pending = false
			GameAudio.play_sfx("ui_confirm")
			_return_to_lobby()
		return

	if pause_open:
		if _pause_continue_rect().has_point(pos):
			pause_open = false
			GameAudio.set_paused_mix(false)
		elif _pause_exit_rect().has_point(pos):
			_exit_battle_without_settlement()
		return

	if _pause_button_rect().has_point(pos):
		pause_open = true
		GameAudio.set_paused_mix(true)
		return
	if _battle_hud_has_point(pos) or (_uses_axial_battle_map() and not _battle_view_rect().has_point(pos)):
		return
	if _select_unit_at_canvas(pos):
		_clear_building_card_preview(true)
		return

	selected_unit_id = -1
	var key = _tile_at_canvas(pos)
	selected_tile = key
	if key.x == -99:
		_clear_building_card_preview(true)
		return
	if tiles.has(key) and _show_building_card_preview(tiles[key], key):
		var preview_team = int(tiles[key].get("team", NEUTRAL))
		if preview_team == _local_control_team():
			_pulse(_hex_center(key), _team_color(preview_team).lightened(0.22))
		return
	_clear_building_card_preview(true)

	if _try_unlock(key):
		return

	var controlled_team = _local_control_team()
	if tiles.has(key) and int(tiles[key]["team"]) == controlled_team:
		_pulse(_hex_center(key), _team_color(controlled_team).lightened(0.22))


func _draw() -> void:
	var view_size = get_viewport_rect().size
	_layout(view_size)
	_draw_full_bleed_background(view_size)
	_set_tracked_draw_transform(canvas_offset, 0.0, Vector2(canvas_scale, canvas_scale))

	if screen == SCREEN_HOME:
		_ensure_home().draw()
	elif screen == SCREEN_DECK:
		_draw_deck_screen()
	elif screen == SCREEN_BATTLE:
		_draw_battle_screen()
	elif screen == SCREEN_GACHA:
		_draw_gacha_screen()
	elif screen == SCREEN_ROOM:
		_draw_room_screen()
	else:
		_draw_lobby_screen()

	if screen != SCREEN_BATTLE:
		_draw_nav()
	if screen == SCREEN_GACHA and gacha_view != null:
		gacha_view.draw_modal()
	if account_center_open:
		_draw_account_center()
	if screen == SCREEN_HOME and home_view != null and not home_view.modal.is_empty():
		home_view._draw_modal()
	if _new_hero_reveal_active():
		gacha_hero_reveal.draw()

	_draw_toast()
	_set_tracked_draw_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_full_bleed_background(view_size: Vector2) -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if screen == SCREEN_HOME or screen == SCREEN_BATTLE:
		return
	if screen == SCREEN_LOBBY:
		draw_rect(Rect2(Vector2.ZERO, view_size), HanddrawnSkin.PAPER)
	else:
		_draw_forest(Rect2(Vector2.ZERO, view_size))


func _draw_forest(rect: Rect2) -> void:
	var texture_size = HanddrawnSkin.FOREST.get_size()
	var scale_factor = maxf(rect.size.x / texture_size.x, rect.size.y / texture_size.y)
	var crop = rect.size / scale_factor
	draw_texture_rect_region(HanddrawnSkin.FOREST, rect, Rect2((texture_size - crop) * 0.5, crop))


func _layout(view_size: Vector2) -> void:
	canvas_view_size = view_size
	canvas_scale = minf(view_size.x / DESIGN_SIZE.x, view_size.y / DESIGN_SIZE.y)
	canvas_scale = maxf(canvas_scale, 0.001)
	canvas_offset = (view_size - DESIGN_SIZE * canvas_scale) * 0.5
	var play_rect = _battle_view_rect()
	if _uses_axial_battle_map():
		_clamp_board_pan()
		return
	var board_bounds = _board_hex_bounds(Vector2.ZERO)
	board_origin = play_rect.get_center() - board_bounds.get_center()


func _set_tracked_draw_transform(origin: Vector2, rotation: float, scale: Vector2) -> void:
	text_draw_origin = origin
	text_draw_rotation = rotation
	text_draw_scale = scale
	draw_set_transform(origin, rotation, scale)


func _board_hex_bounds(origin: Vector2) -> Rect2:
	var min_pos = Vector2(999999.0, 999999.0)
	var max_pos = Vector2(-999999.0, -999999.0)
	for y in range(GRID_ROWS):
		for x in range(GRID_COLS):
			var center = BoardRules.hex_center(Vector2i(x, y), origin, HEX_SIZE)
			for point in BoardRules.hex_points(center, HEX_SIZE):
				min_pos.x = minf(min_pos.x, point.x)
				min_pos.y = minf(min_pos.y, point.y)
				max_pos.x = maxf(max_pos.x, point.x)
				max_pos.y = maxf(max_pos.y, point.y)
	return Rect2(min_pos, max_pos - min_pos)


func _screen_to_canvas(pos: Vector2) -> Vector2:
	return (pos - canvas_offset) / maxf(canvas_scale, 0.001)


func _battle_view_rect() -> Rect2:
	return Rect2(-canvas_offset / canvas_scale, canvas_view_size / canvas_scale)


func _battle_hud_has_point(pos: Vector2) -> bool:
	if Rect2(26, 1132, 668, 118).has_point(pos) or _pause_button_rect().grow(5).has_point(pos):
		return true
	for rect in [Rect2(46, 18, 186, 44), Rect2(250, 18, 220, 44), Rect2(488, 18, 186, 44)]:
		if rect.grow(5).has_point(pos): return true
	if _should_draw_3v3_team_scoreboard():
		if _multiplayer_team_scoreboard_rect(0).has_point(pos) or _multiplayer_team_scoreboard_rect(1).has_point(pos): return true
	return battle_mode == BATTLE_MODE_MULTIPLAYER and multiplayer_free_for_all and Rect2(500, 148, 148, 184).has_point(pos)


func _reset_multiplayer_board_pan() -> void:
	var view_rect = _battle_view_rect()
	var player_base = _battle_base_key(_local_control_team())
	var base_pos = MultiplayerRules.hex_center(player_base, Vector2.ZERO, HEX_SIZE)
	# Initial framing uses the HUD-safe area; drawing/culling still use the whole screen.
	var focus_rect = Rect2(20, 144, 680, 968)
	var desired_pos = focus_rect.position + Vector2(focus_rect.size.x * 0.5, focus_rect.size.y * 0.76)
	board_pan = desired_pos - view_rect.get_center() - _battle_view_vector(base_pos) * _battle_camera_zoom()
	var view_bounds = _battle_view_bounds(multiplayer_board_bounds)
	var projected_bounds = Rect2(view_bounds.position * _battle_camera_zoom(), view_bounds.size * _battle_camera_zoom())
	for axis in range(2):
		if projected_bounds.size[axis] <= focus_rect.size[axis]:
			board_pan[axis] = focus_rect.get_center()[axis] - view_rect.get_center()[axis] - projected_bounds.get_center()[axis]
		else:
			board_pan[axis] = clampf(board_pan[axis], focus_rect.end[axis] - view_rect.get_center()[axis] - projected_bounds.end[axis], focus_rect.position[axis] - view_rect.get_center()[axis] - projected_bounds.position[axis])
	_clamp_board_pan()


func _clamp_board_pan() -> void:
	if not _uses_axial_battle_map():
		return
	var view_rect = _battle_view_rect()
	var bounds = multiplayer_board_bounds
	if bounds.size.x <= 0.0 or bounds.size.y <= 0.0:
		bounds = MultiplayerRules.board_bounds(tiles, Vector2.ZERO, HEX_SIZE)
	bounds = _battle_view_bounds(bounds)
	var camera_zoom = _battle_camera_zoom()
	bounds = Rect2(bounds.position * camera_zoom, bounds.size * camera_zoom)
	var view_center = view_rect.get_center()
	var margin = HEX_SIZE * camera_zoom * 1.5
	var bounds_right = bounds.position.x + bounds.size.x
	var bounds_bottom = bounds.position.y + bounds.size.y
	var min_x = view_rect.position.x + margin - view_center.x - bounds_right
	var max_x = view_rect.position.x + view_rect.size.x - margin - view_center.x - bounds.position.x
	var min_y = view_rect.position.y + margin - view_center.y - bounds_bottom
	var max_y = view_rect.position.y + view_rect.size.y - margin - view_center.y - bounds.position.y
	board_pan.x = clampf(board_pan.x, min_x, max_x)
	board_pan.y = clampf(board_pan.y, min_y, max_y)


func _uses_axial_battle_map() -> bool:
	return battle_mode == BATTLE_MODE_MULTIPLAYER or classic_map_id != ""


func _battle_camera_zoom() -> float:
	return DEFAULT_BATTLE_CAMERA_ZOOM if _uses_axial_battle_map() else 1.0


func _battle_base_key(team: int) -> Vector2i:
	if battle_mode == BATTLE_MODE_MULTIPLAYER:
		return _multiplayer_base_key(team)
	return classic_base_keys.get(team, MultiplayerRules.INVALID_KEY)


func _load_cards() -> void:
	cards.clear()
	card_indices_by_id.clear()
	if ConfigDB.has_table("cards"):
		var rows = ConfigDB.get_table("cards")
		if typeof(rows) == TYPE_ARRAY:
			for row in rows:
				if typeof(row) == TYPE_DICTIONARY:
					var card = _card_from_row(row)
					if String(card["id"]) != "":
						cards.append(card)

	if not cards.is_empty():
		return

	var fallback = [
		{"id": "rabbit", "name": "兔子", "rarity": "common", "tier": 1, "art_path": "res://assets/card_art/animals/rabbit.png"},
		{"id": "wolf", "name": "狼", "rarity": "rare", "tier": 4, "art_path": "res://assets/card_art/animals/wolf.png"},
		{"id": "bear", "name": "熊", "rarity": "epic", "tier": 5, "art_path": "res://assets/card_art/animals/bear.png"},
		{"id": "cat", "name": "猫", "rarity": "common", "tier": 2, "art_path": "res://assets/card_art/animals/cat.png"},
		{"id": "dog", "name": "狗", "rarity": "common", "tier": 2, "art_path": "res://assets/card_art/animals/dog.png"},
		{"id": "tiger", "name": "老虎", "rarity": "epic", "tier": 5, "art_path": "res://assets/card_art/animals/tiger.png"},
		{"id": "eagle", "name": "老鹰", "rarity": "epic", "tier": 5, "art_path": "res://assets/card_art/animals/eagle.png"},
		{"id": "elephant", "name": "大象", "rarity": "legendary", "tier": 6, "art_path": "res://assets/card_art/animals/elephant.png"},
	]
	for row in fallback:
		cards.append(_card_from_row(row))


func _card_from_row(row: Dictionary) -> Dictionary:
	return CardRules.card_from_row(row)


func _rarity_for_tier(tier: int) -> String:
	return CardRules.rarity_for_tier(tier)


func _init_player_collection() -> void:
	card_counts.clear()
	card_levels.clear()
	var common_count = 0
	for card in cards:
		var id = String(card["id"])
		card_counts[id] = 0
		card_levels[id] = 1
		if _card_kind(card) == CARD_KIND_ANIMAL and String(card["rarity"]) == "common" and common_count < 8:
			card_counts[id] = 1
			common_count += 1
	if _card_by_id(MINE_CARD_ID).is_empty() == false:
		card_counts[MINE_CARD_ID] = max(1, _card_total_count(MINE_CARD_ID))
		card_levels[MINE_CARD_ID] = max(1, _card_level(MINE_CARD_ID))
	if _card_by_id(COMMON_DEFENSE_CARD_ID).is_empty() == false:
		card_counts[COMMON_DEFENSE_CARD_ID] = max(1, _card_total_count(COMMON_DEFENSE_CARD_ID))
		card_levels[COMMON_DEFENSE_CARD_ID] = max(1, _card_level(COMMON_DEFENSE_CARD_ID))


func _init_deck() -> void:
	deck.clear()
	var owned = _owned_card_ids()
	if owned.is_empty():
		for i in range(DECK_SIZE):
			deck.append("")
		selected_card_id = ""
		return
	for card_id in _mandatory_card_ids():
		if owned.has(card_id) and not deck.has(card_id):
			deck.append(card_id)
	for card_id in owned:
		var id = String(card_id)
		if deck.size() >= DECK_SIZE:
			break
		if id != "" and not deck.has(id):
			deck.append(id)
	for i in range(DECK_SIZE):
		if deck.size() >= DECK_SIZE:
			break
		deck.append(String(owned[i % owned.size()]) if not owned.is_empty() else "")
	_ensure_deck_valid()
	selected_card_id = String(deck[0]) if not deck.is_empty() else ""


func _init_enemy_deck() -> void:
	enemy_deck.clear()
	enemy_card_levels.clear()
	for required_id in _mandatory_card_ids():
		if not _card_by_id(String(required_id)).is_empty() and not enemy_deck.has(required_id):
			enemy_deck.append(String(required_id))
	var common_cards = []
	for card in cards:
		if _card_kind(card) == CARD_KIND_ANIMAL and String(card.get("rarity", "common")) == "common":
			common_cards.append(String(card.get("id", "")))
	var animal_index = 0
	while enemy_deck.size() < DECK_SIZE:
		if common_cards.is_empty():
			enemy_deck.append("rabbit")
		else:
			enemy_deck.append(String(common_cards[animal_index % common_cards.size()]))
		animal_index += 1
	for card_id in enemy_deck:
		enemy_card_levels[String(card_id)] = 1


func _load_rank_database() -> void:
	if home_preview:
		_ensure_rank_database_shape()
		return
	rank_db = {}
	if FileAccess.file_exists(RANK_DB_PATH):
		var file = FileAccess.open(RANK_DB_PATH, FileAccess.READ)
		if file != null:
			var parsed = JSON.parse_string(file.get_as_text())
			if typeof(parsed) == TYPE_DICTIONARY:
				rank_db = parsed
	_ensure_rank_database_shape()
	wallet_gold = int(rank_db.get("wallets", {}).get("local", STARTING_GOLD))
	_save_rank_database()


func _ensure_rank_database_shape() -> void:
	if typeof(rank_db) != TYPE_DICTIONARY:
		rank_db = {}
	var stored_mirror_policy_version = maxi(0, int(rank_db.get("mirror_policy_version", 0)))
	rank_db["version"] = RankingRules.DB_VERSION
	if not rank_db.has("player") or typeof(rank_db["player"]) != TYPE_DICTIONARY:
		rank_db["player"] = RankingRules.default_profile()
	rank_db["player"] = RankingRules.normalize_profile(rank_db["player"])
	if not rank_db.has("mirrors") or typeof(rank_db["mirrors"]) != TYPE_DICTIONARY:
		rank_db["mirrors"] = {}
	rank_db["mirrors"] = RankMirrorRules.migrate_legacy_mirrors(rank_db["mirrors"], stored_mirror_policy_version)
	rank_db["mirror_policy_version"] = RankMirrorRules.POLICY_VERSION


func _save_rank_database() -> void:
	if home_preview:
		return
	_ensure_rank_database_shape()
	if typeof(rank_db.get("wallets")) != TYPE_DICTIONARY:
		rank_db["wallets"] = {}
	rank_db["wallets"][account_applied_user_id if not account_applied_user_id.is_empty() else "local"] = wallet_gold
	var file = FileAccess.open(RANK_DB_PATH, FileAccess.WRITE)
	if file == null:
		_toast("段位数据保存失败")
		return
	file.store_string(JSON.stringify(rank_db, "\t"))


func _player_profile() -> Dictionary:
	_ensure_rank_database_shape()
	return rank_db["player"]


func _player_rank_state() -> Dictionary:
	return RankingRules.rank_state_for_profile(_player_profile())


func _current_rank_key() -> String:
	return String(_player_rank_state()["key"])


func _mirror_count_for_rank(rank_key: String) -> int:
	_ensure_rank_database_shape()
	var mirrors = rank_db["mirrors"]
	if mirrors.has(rank_key) and typeof(mirrors[rank_key]) == TYPE_ARRAY:
		return mirrors[rank_key].size()
	return 0


func _start_match(map_id: String = "") -> void:
	battle_mode = BATTLE_MODE_CLASSIC
	classic_requested_map_id = map_id
	var player_rank_state = _player_rank_state()
	active_match_rank_key = String(player_rank_state["key"])
	active_match_player_stars = int(player_rank_state["stars"])
	active_match_mirror = _select_match_mirror(active_match_rank_key)
	_apply_match_mirror(active_match_mirror)
	last_rank_result = {}
	screen = SCREEN_BATTLE
	_reset_battle()
	GameAudio.play_battle_music()
	_toast("%s · %s" % [classic_map_name, "匹配到" + String(active_match_mirror.get("rank_display", String(player_rank_state["display"]))) + "对手"])


func _setup_online_room() -> void:
	online_room_service = get_node_or_null("/root/OnlineRoom")
	if online_room_service == null:
		return
	_connect_online_signal("server_connected", "_on_online_server_connected")
	_connect_online_signal("server_connection_failed", "_on_online_server_connection_failed")
	_connect_online_signal("server_disconnected", "_on_online_server_disconnected")
	_connect_online_signal("operation_completed", "_on_online_operation_completed")
	_connect_online_signal("operation_failed", "_on_online_operation_failed")
	_connect_online_signal("room_snapshot_changed", "_on_online_room_snapshot")
	_connect_online_signal("room_left", "_on_online_room_left")
	_connect_online_signal("match_started", "_on_online_match_started")
	_connect_online_signal("authority_changed", "_on_online_authority_changed")
	_connect_online_signal("battle_command_received", "_on_online_battle_command")
	_connect_online_signal("authority_snapshot_received", "_on_online_authority_snapshot")
	_connect_online_signal("account_state_changed", "_on_account_state_changed")
	if bool(online_room_service.call("is_connected_to_server")):
		online_connection_state = "connected"


func _auto_login_saved_account_on_startup() -> void:
	if home_preview: return
	# `Main` is instantiated through Bootstrap.  During a graphical startup the
	# deferred callback can still observe Bootstrap as current_scene, so do not
	# use scene identity as a runtime gate.  Test scenes intentionally suppress
	# the network bootstrap to keep isolated adapter tests offline.
	var active_scene = get_tree().current_scene
	if active_scene != null and active_scene.scene_file_path.begins_with("res://tests/") and not startup_auto_connect_test_enabled:
		return
	online_auto_connect_enabled = true
	online_reconnect_timer = -1.0
	online_reconnect_delay = ONLINE_AUTO_RETRY_INITIAL_DELAY
	_auto_login_saved_account()


func _auto_login_saved_account() -> void:
	if online_room_service == null:
		return
	_ensure_online_room_connection()


func _update_online_auto_connection(delta: float) -> void:
	if not online_auto_connect_enabled or online_room_service == null:
		return
	if bool(online_room_service.call("is_connected_to_server")):
		online_reconnect_timer = -1.0
		online_reconnect_delay = ONLINE_AUTO_RETRY_INITIAL_DELAY
		return
	if online_connection_state == "connecting":
		return
	if online_reconnect_timer > 0.0:
		online_reconnect_timer = maxf(0.0, online_reconnect_timer - delta)
		return
	_ensure_online_room_connection()
	if online_connection_state in ["offline", "error", "unavailable"]:
		_schedule_online_reconnect()


func _schedule_online_reconnect() -> void:
	if not online_auto_connect_enabled:
		return
	online_reconnect_timer = online_reconnect_delay
	online_reconnect_delay = minf(online_reconnect_delay * 2.0, ONLINE_AUTO_RETRY_MAX_DELAY)


func _connect_online_signal(signal_name: String, method_name: String) -> void:
	if online_room_service == null or not online_room_service.has_signal(signal_name):
		return
	var callback = Callable(self, method_name)
	if not online_room_service.is_connected(signal_name, callback):
		online_room_service.connect(signal_name, callback)


func _open_online_room() -> void:
	screen = SCREEN_ROOM
	pending_equip_card_id = ""
	_ensure_online_room_connection()


func _ensure_online_room_connection() -> bool:
	if online_room_service == null:
		_setup_online_room()
	if online_room_service == null:
		online_connection_state = "unavailable"
		_toast("联网模块未加载")
		return false
	if bool(online_room_service.call("is_connected_to_server")):
		online_connection_state = "connected"
		return true
	if online_connection_state == "connecting":
		return false
	online_connection_state = "connecting"
	var error = int(online_room_service.call("connect_to_server", "", -1, _online_player_name()))
	if error != OK:
		online_connection_state = "error"
		_toast("无法连接互联网房间服务器")
		return false
	_toast("正在连接互联网房间服务器…")
	return false


func _online_player_name() -> String:
	if online_room_service != null:
		if online_room_service.get("current_identity_complete") == false:
			return PlayerDisplayName.UNKNOWN
		var username_value = online_room_service.get("current_username")
		if typeof(username_value) == TYPE_STRING:
			var username = String(username_value).strip_edges()
			if not username.is_empty():
				return username
	return PlayerDisplayName.UNKNOWN


func _on_online_server_connected(host: String, port: int, _peer_id: int) -> void:
	online_connection_state = "connected"
	online_reconnect_timer = -1.0
	online_reconnect_delay = ONLINE_AUTO_RETRY_INITIAL_DELAY
	_toast("已连接 %s:%d" % [host, port])


func _on_online_server_connection_failed(message: String) -> void:
	online_connection_state = "error"
	_schedule_online_reconnect()
	_toast(message)


func _on_online_server_disconnected() -> void:
	_home_connection_lost()
	var keep_result = screen == SCREEN_BATTLE and result_ack_pending
	account_pending_profile.clear()
	online_connection_state = "offline"
	_clear_all_account_password_memory()
	_reset_online_room_state()
	if _is_online_match_active():
		_clear_online_match_state()
		if not keep_result:
			screen = SCREEN_ROOM
	_schedule_online_reconnect()
	_toast("互联网房间服务器已断开")


func _on_online_operation_completed(operation: String, result: Dictionary) -> void:
	if operation.begins_with("home_"):
		_home_operation_completed(operation, result)
		return
	if operation == online_room_pending_action:
		online_room_pending_confirmed = true
	match operation:
		"register_account":
			_toast("账号注册成功，正在登录")
			if not account_pending_auth_name.is_empty() and not account_pending_auth_password.is_empty():
				if not OnlineRoom.login_account(account_pending_auth_name, account_pending_auth_password):
					_clear_pending_account_auth()
		"login_account":
			_toast("登录成功，服务器资料已同步")
			var logged_in_account = String(result.get("account", account_pending_auth_name)).strip_edges()
			if not account_pending_auth_password.is_empty() and logged_in_account.to_lower() == account_pending_auth_name.to_lower():
				_remember_account_password(logged_in_account, account_pending_auth_password)
			_clear_pending_account_auth()
			if account_password_field != null:
				account_password_field.clear()
			_release_account_field_focus()
			account_manual_login_open = false
			_sync_account_identity_editor(true)
			_set_account_fields_visible(account_center_open)
		"update_account_identity":
			account_identity_saving = false
			_sync_account_identity_editor(true)
			_set_account_fields_visible(account_center_open)
			if bool(result.get("conflict", false)):
				_toast("资料已在其他设备更新，已载入最新资料")
			else:
				_toast("用户名与头像已保存")
				GameAudio.play_sfx("ui_confirm")
		"save_player_profile":
			account_profile_sync_timer = 0.0
		"list_accounts":
			account_switch_loading = false
		"switch_account":
			_clear_all_account_password_memory()
			account_switch_loading = false
			account_switch_open = false
			_sync_account_identity_editor(true)
			_set_account_fields_visible(account_center_open)
			_toast("已切换账号，服务器资料已同步")
		"create_new_account":
			_clear_all_account_password_memory()
			account_switch_loading = false
			account_switch_open = false
			_sync_account_identity_editor(true)
			_set_account_fields_visible(account_center_open)
			_toast("已新建账号，开始新的游戏进度")
		"create_room":
			_toast("互联网房间创建成功")
		"join_room":
			GameAudio.play_sfx("room_join")
			_toast("已加入互联网房间")
		"set_ready":
			_toast("准备状态已同步")


func _on_online_operation_failed(operation: String, error: String) -> void:
	if operation.begins_with("home_"):
		_home_operation_failed(error)
		return
	if operation == "save_player_profile":
		account_pending_profile.clear()
	if operation == online_room_pending_action:
		_clear_online_room_pending_action()
	if operation in ["register_account", "login_account"]:
		_clear_pending_account_auth()
	if operation in ["list_accounts", "switch_account", "create_new_account"]:
		account_switch_loading = false
	if operation == "update_account_identity":
		account_identity_saving = false
	GameAudio.play_sfx("ui_error")
	if operation == "set_auto_account_credentials":
		_toast(
			"本机无法查看该自动账号密码，请重新登录"
			if OnlineRoom.current_account_has_password
			else "自动账号密码创建失败，请重新连接"
		)
		return
	_toast(_online_error_message(operation, error))


func _on_account_state_changed(state: Dictionary) -> void:
	var summaries = state.get("accounts", [])
	if typeof(summaries) == TYPE_ARRAY:
		account_switch_entries = (summaries as Array).duplicate(true)
	if bool(state.get("logged_in", false)):
		var state_account = String(state.get("account", "")).strip_edges()
		if not account_session_password.is_empty() and state_account.to_lower() != account_session_auth_name.to_lower():
			_clear_session_account_password()
		var remote_profile: Dictionary = state.get("profile", {})
		var user_id = String(state.get("user_id", ""))
		var has_remote_wallet = remote_profile.has("wallet_gold")
		var local_wallet = wallet_gold if user_id == account_applied_user_id else int(rank_db.get("wallets", {}).get(user_id, STARTING_GOLD))
		if not has_remote_wallet:
			remote_profile = remote_profile.duplicate(true)
			remote_profile["wallet_gold"] = local_wallet
		var operation = String(state.get("operation", ""))
		var apply_profile = remote_profile
		if user_id == account_applied_user_id and operation.begins_with("home_") and not home_inflight_baseline.is_empty():
			apply_profile = ProfileSyncRules.rebase(remote_profile, _server_profile_snapshot(), home_inflight_baseline)
			apply_profile["home"] = remote_profile.get("home", {}).duplicate(true)
		elif user_id == account_applied_user_id and operation == "save_player_profile" and not account_pending_profile.is_empty():
			var baseline = account_confirmed_profile if bool(state.get("conflict", false)) else account_pending_profile
			apply_profile = ProfileSyncRules.rebase(remote_profile, _server_profile_snapshot(), baseline)
		elif user_id == account_applied_user_id and operation not in ["", "load_player_profile", "login_account", "authenticate_installation", "switch_account", "create_new_account", "home_state", "home_unlock", "home_claim"]:
			# Room commands and identity-only ACKs are not a profile reload.
			apply_profile = _server_profile_snapshot()
		if not has_remote_wallet:
			# Older servers omit this field: local fallback is already current,
			# so never add the pending reward delta to it a second time.
			apply_profile["wallet_gold"] = local_wallet
		if account_applied_user_id != user_id:
			_home_reset_account()
		account_applied_user_id = user_id
		account_confirmed_profile = remote_profile.duplicate(true)
		if operation == "save_player_profile":
			account_pending_profile.clear()
		_apply_server_profile(apply_profile)
		account_profile_signature = JSON.stringify(remote_profile)
		_sync_account_identity_editor(false)
		if operation in ["login_account", "authenticate_installation", "switch_account", "create_new_account"]:
			call_deferred("_home_request", "state")
		if not account_manual_login_open:
			_set_account_fields_visible(account_center_open and not account_switch_open and not player_agreement_open)
	else:
		_home_reset_account()
		account_identity_saving = false
		_clear_session_account_password()
		account_profile_signature = ""
		account_applied_user_id = ""
		account_confirmed_profile.clear()
		account_pending_profile.clear()
		_set_account_fields_visible(account_center_open and not player_agreement_open)


func _online_error_message(operation: String, error: String) -> String:
	var messages = {
		"account_exists": "该账号已经存在",
		"invalid_account": "账号长度需为 3-32 个字符",
		"invalid_password": "密码长度需为 8-72 个字符",
		"invalid_credentials": "账号或密码错误",
		"invalid_device_credentials": "设备登录凭据已失效，请使用账号密码登录",
		"invalid_session": "登录已失效，请重新登录",
		"invalid_username_length": "用户名需为 2-16 个字符",
		"invalid_username_characters": "用户名包含不可用字符，请修改",
		"invalid_avatar": "该头像暂未开放",
		"avatar_locked": "该头像尚未解锁，请先获得对应动物卡",
		"account_not_owned": "该账号不属于当前设备",
		"account_limit": "当前设备最多保留 8 个账号",
		"storage_error": "服务器保存失败，请稍后重试",
		"room_not_found": "房间码不存在或已经失效",
		"room_full": "房间已满",
		"room_running": "房间已经开战",
		"host_only": "只有房主可以执行此操作",
		"players_not_ready": "仍有真人玩家未准备",
		"room_not_full": "玩家未满且随机补位未开启",
		"room_size_conflict": "目标规模外仍有真人玩家",
		"slot_occupied": "该槽位已被其他玩家占用",
		"inactive_team_slot": "该槽位在当前规模中未启用",
	}
	if messages.has(error):
		return String(messages[error])
	if error != "":
		return error
	return "%s 操作失败" % operation


func _on_online_room_snapshot(snapshot: Dictionary) -> void:
	if not bool(snapshot.get("ok", false)):
		return
	var incoming_revision = int(snapshot.get("revision", online_room_revision))
	if online_room_pending_confirmed and incoming_revision > online_room_pending_revision:
		_clear_online_room_pending_action()
	online_room_revision = maxi(online_room_revision, incoming_revision)
	online_room_active = true
	_release_online_room_code_focus()
	room_invite_code = String(snapshot.get("room_code", ""))
	room_players_per_side = clampi(int(snapshot.get("players_per_side", 1)), 1, 3)
	room_fill_with_ai = bool(snapshot.get("fill_with_ai", false))
	online_room_is_host = bool(snapshot.get("is_host", false))
	online_room_can_start = bool(snapshot.get("can_start", false))
	local_team_id = int(snapshot.get("local_team_id", PLAYER))
	online_room_slots = (snapshot.get("slots", []) as Array).duplicate(true)
	room_active_team_ids = _room_active_teams()
	room_human_teams.clear()
	room_pending_invites.clear()
	online_room_ready = false
	for slot_value in online_room_slots:
		if typeof(slot_value) != TYPE_DICTIONARY:
			continue
		var slot: Dictionary = slot_value
		if String(slot.get("kind", "")) != "human":
			continue
		var team = int(slot.get("team_id", NEUTRAL))
		room_human_teams[team] = _room_human_display_name(slot)
		if bool(slot.get("is_local", false)):
			online_room_ready = bool(slot.get("ready", false))
	if screen != SCREEN_BATTLE:
		screen = SCREEN_ROOM


func _on_online_room_left() -> void:
	var keep_result = screen == SCREEN_BATTLE and result_ack_pending
	_reset_online_room_state()
	_clear_online_match_state()
	if not keep_result:
		screen = SCREEN_ROOM
	_toast("已离开互联网房间")


func _reset_online_room_state() -> void:
	online_room_active = false
	online_room_is_host = false
	online_room_can_start = false
	online_room_ready = false
	online_room_revision = 0
	_clear_online_room_pending_action()
	online_room_slots.clear()
	room_invite_code = ""
	room_human_teams.clear()
	room_pending_invites.clear()
	local_team_id = PLAYER
	room_active_team_ids = _room_active_teams()


func _on_online_match_started(match_data: Dictionary) -> void:
	_clear_online_room_pending_action()
	var match_id = String(match_data.get("match_id", ""))
	var map_id = String(match_data.get("map_id", ""))
	if match_id == "" or map_id == "":
		_on_online_operation_failed("start_room", "比赛初始化数据不完整")
		return
	var room_snapshot = match_data.get("room_snapshot", {})
	if typeof(room_snapshot) == TYPE_DICTIONARY:
		_on_online_room_snapshot(room_snapshot)
	online_match_id = match_id
	online_match_authority = bool(match_data.get("is_authority", false))
	local_team_id = int(match_data.get("local_team_id", local_team_id))
	online_snapshot_timer = 0.0
	online_simulation_accumulator = 0.0
	online_snapshot_sequence = 0
	online_last_received_sequence = -1
	online_command_sequence = 0
	online_last_command_sequences.clear()
	multiplayer_free_for_all = false
	battle_mode = BATTLE_MODE_MULTIPLAYER
	room_players_per_side = clampi(int(match_data.get("players_per_side", room_players_per_side)), 1, 3)
	room_requested_map_id = map_id
	room_match_seed = int(match_data.get("match_seed", 0))
	var player_rank_state = _player_rank_state()
	active_match_rank_key = String(player_rank_state["key"])
	active_match_player_stars = int(player_rank_state["stars"])
	active_match_mirror = {}
	_init_enemy_deck()
	last_rank_result = {}
	screen = SCREEN_BATTLE
	_reset_battle()
	GameAudio.play_battle_music()
	_toast("互联网 %dV%d · %s" % [room_players_per_side, room_players_per_side, room_map_name])


func _on_online_authority_changed(match_data: Dictionary) -> void:
	if String(match_data.get("match_id", "")) != online_match_id:
		return
	var was_authority = online_match_authority
	online_match_authority = bool(match_data.get("is_authority", false))
	# The server starts a fresh snapshot sequence on authority migration.
	# Observers must accept it, while projectile IDs continue across the match.
	online_last_received_sequence = -1
	if online_match_authority and not was_authority:
		online_snapshot_sequence = 0
		online_snapshot_timer = 0.0
		online_simulation_accumulator = 0.0
		_toast("房主已离开，你已接管战斗同步")
	elif was_authority and not online_match_authority:
		_toast("战斗同步权威已迁移")


func _on_online_battle_command(envelope: Dictionary) -> void:
	if not online_match_authority or String(envelope.get("match_id", "")) != online_match_id:
		return
	var command_value = envelope.get("command", {})
	if typeof(command_value) != TYPE_DICTIONARY:
		return
	var command: Dictionary = command_value
	if String(command.get("action", "")) != "unlock_tile":
		return
	var peer_id = int(envelope.get("sender_peer_id", 0))
	var sequence = int(command.get("sequence", -1))
	if peer_id <= 1 or sequence <= int(online_last_command_sequences.get(peer_id, -1)):
		return
	online_last_command_sequences[peer_id] = sequence
	var team = int(envelope.get("sender_team_id", NEUTRAL))
	if not room_active_team_ids.has(team) or not _is_multiplayer_team_alive(team):
		return
	var key = Vector2i(int(command.get("q", -9999)), int(command.get("r", -9999)))
	if not tiles.has(key):
		return
	_try_unlock_for_team(key, team, team == local_team_id)
	online_snapshot_timer = 0.0
	online_simulation_accumulator = 0.0


func _on_online_authority_snapshot(envelope: Dictionary) -> void:
	if online_match_authority or String(envelope.get("match_id", "")) != online_match_id:
		return
	var sequence = int(envelope.get("sequence", -1))
	if sequence <= online_last_received_sequence:
		return
	var snapshot_value = envelope.get("snapshot", {})
	if typeof(snapshot_value) != TYPE_DICTIONARY:
		return
	online_last_received_sequence = sequence
	_apply_online_battle_snapshot(snapshot_value)


func _is_online_match_active() -> bool:
	return online_match_id != "" and battle_mode == BATTLE_MODE_MULTIPLAYER


func _local_control_team() -> int:
	if _is_online_match_active() or (battle_mode == BATTLE_MODE_MULTIPLAYER and multiplayer_free_for_all):
		return local_team_id
	return PLAYER


func _clear_online_match_state() -> void:
	online_match_id = ""
	online_match_authority = false
	online_snapshot_timer = 0.0
	online_snapshot_sequence = 0
	online_last_received_sequence = -1
	online_command_sequence = 0
	online_last_command_sequences.clear()
	local_team_id = PLAYER
	room_match_seed = 0


func _update_online_authority_snapshot(delta: float) -> void:
	if online_room_service == null or not bool(online_room_service.call("is_connected_to_server")):
		return
	online_snapshot_timer -= delta
	if online_snapshot_timer > 0.0:
		return
	online_snapshot_timer = ONLINE_SNAPSHOT_INTERVAL
	online_snapshot_sequence += 1
	var snapshot = _online_battle_snapshot()
	snapshot["sequence"] = online_snapshot_sequence
	online_room_service.call("send_authority_snapshot", snapshot)


func _update_online_authority_battle(delta: float) -> void:
	online_simulation_accumulator += minf(delta, 0.25)
	while online_simulation_accumulator >= ONLINE_SIMULATION_STEP and not game_over:
		online_simulation_accumulator -= ONLINE_SIMULATION_STEP
		_update_battle(ONLINE_SIMULATION_STEP)


func _online_battle_snapshot() -> Dictionary:
	return {
		"match_id": online_match_id,
		"battle_timer": battle_timer,
		"income_timer": income_timer,
		"tiles": tiles.duplicate(true),
		"units": units.duplicate(true),
		"effects": effects.duplicate(true),
		"projectile_visual_serial": projectile_visual_serial,
		"battle_match_seed": battle_match_seed,
		"battle_layout_seed": battle_layout_seed,
		"team_territory_colors": team_territory_colors.duplicate(true),
		"team_unlocked_colors": team_unlocked_colors.duplicate(true),
		"gold": gold,
		"enemy_gold": enemy_gold,
		"multiplayer_gold": multiplayer_gold.duplicate(true),
		"multiplayer_ai_timers": multiplayer_ai_timers.duplicate(true),
		"multiplayer_alive": multiplayer_alive.duplicate(true),
		"multiplayer_placements": multiplayer_placements.duplicate(true),
		"multiplayer_team_decks": multiplayer_team_decks.duplicate(true),
		"multiplayer_team_card_levels": multiplayer_team_card_levels.duplicate(true),
		"team_spawned_legendary_buildings": team_spawned_legendary_buildings.duplicate(true),
		"enemy_deck": enemy_deck.duplicate(),
		"enemy_card_levels": enemy_card_levels.duplicate(true),
		"multiplayer_placement": multiplayer_placement,
		"tower_purchase_counts": tower_purchase_counts.duplicate(true),
		"next_unit_id": next_unit_id,
		"game_over": game_over,
		"room_result": room_result,
		"authority_room_result": authority_room_result,
		"result_text": result_text,
	}


func _apply_online_battle_snapshot(snapshot: Dictionary) -> void:
	if String(snapshot.get("match_id", "")) != online_match_id:
		return
	# A terminal result belongs to the player until acknowledged. Late live
	# snapshots must not erase it or trigger a second reward settlement.
	if result_ack_pending:
		return
	var was_game_over = game_over
	var base_result_audio_played = false
	if typeof(snapshot.get("tiles", null)) == TYPE_DICTIONARY:
		var snapshot_tiles = snapshot["tiles"] as Dictionary
		base_result_audio_played = _play_online_snapshot_base_result_audio(tiles, snapshot_tiles)
		tiles = snapshot_tiles.duplicate(true)
	if typeof(snapshot.get("units", null)) == TYPE_ARRAY:
		units = (snapshot["units"] as Array).duplicate(true)
	# A new authority continues the same match's sequence even when all old
	# effects have expired; otherwise receivers would discard its reused IDs.
	projectile_visual_serial = maxi(projectile_visual_serial, int(snapshot.get("projectile_visual_serial", 0)))
	if typeof(snapshot.get("effects", null)) == TYPE_ARRAY:
		_merge_online_snapshot_effects(snapshot["effects"] as Array)
	battle_match_seed = int(snapshot.get("battle_match_seed", battle_match_seed))
	battle_layout_seed = int(snapshot.get("battle_layout_seed", battle_layout_seed))
	if typeof(snapshot.get("team_territory_colors", null)) == TYPE_DICTIONARY:
		team_territory_colors = (snapshot["team_territory_colors"] as Dictionary).duplicate(true)
	if typeof(snapshot.get("team_unlocked_colors", null)) == TYPE_DICTIONARY:
		team_unlocked_colors = (snapshot["team_unlocked_colors"] as Dictionary).duplicate(true)
	battle_timer = maxf(0.0, float(snapshot.get("battle_timer", battle_timer)))
	income_timer = float(snapshot.get("income_timer", income_timer))
	gold = int(snapshot.get("gold", gold))
	enemy_gold = int(snapshot.get("enemy_gold", enemy_gold))
	if typeof(snapshot.get("multiplayer_gold", null)) == TYPE_DICTIONARY:
		multiplayer_gold = (snapshot["multiplayer_gold"] as Dictionary).duplicate(true)
	if typeof(snapshot.get("multiplayer_ai_timers", null)) == TYPE_DICTIONARY:
		multiplayer_ai_timers = (snapshot["multiplayer_ai_timers"] as Dictionary).duplicate(true)
	if typeof(snapshot.get("multiplayer_alive", null)) == TYPE_DICTIONARY:
		multiplayer_alive = (snapshot["multiplayer_alive"] as Dictionary).duplicate(true)
	if typeof(snapshot.get("multiplayer_placements", null)) == TYPE_DICTIONARY:
		multiplayer_placements = (snapshot["multiplayer_placements"] as Dictionary).duplicate(true)
	if typeof(snapshot.get("multiplayer_team_decks", null)) == TYPE_DICTIONARY:
		multiplayer_team_decks = (snapshot["multiplayer_team_decks"] as Dictionary).duplicate(true)
	if typeof(snapshot.get("multiplayer_team_card_levels", null)) == TYPE_DICTIONARY:
		multiplayer_team_card_levels = (snapshot["multiplayer_team_card_levels"] as Dictionary).duplicate(true)
	if typeof(snapshot.get("team_spawned_legendary_buildings", null)) == TYPE_DICTIONARY:
		team_spawned_legendary_buildings = (snapshot["team_spawned_legendary_buildings"] as Dictionary).duplicate(true)
	if typeof(snapshot.get("enemy_deck", null)) == TYPE_ARRAY:
		enemy_deck = (snapshot["enemy_deck"] as Array).duplicate()
	if typeof(snapshot.get("enemy_card_levels", null)) == TYPE_DICTIONARY:
		enemy_card_levels = (snapshot["enemy_card_levels"] as Dictionary).duplicate(true)
	multiplayer_placement = int(snapshot.get("multiplayer_placement", multiplayer_placement))
	if typeof(snapshot.get("tower_purchase_counts", null)) == TYPE_DICTIONARY:
		tower_purchase_counts = (snapshot["tower_purchase_counts"] as Dictionary).duplicate(true)
	next_unit_id = int(snapshot.get("next_unit_id", next_unit_id))
	game_over = bool(snapshot.get("game_over", game_over))
	_clear_selected_unit_if_invalid()
	_refresh_combat_building_keys()
	multiplayer_board_bounds = MultiplayerRules.board_bounds(tiles, Vector2.ZERO, HEX_SIZE)
	if game_over and not was_game_over:
		_apply_online_local_result(String(snapshot.get("authority_room_result", snapshot.get("room_result", "draw"))), not base_result_audio_played)
	elif not game_over:
		room_result = ""
		authority_room_result = ""
		result_text = ""


func _play_online_snapshot_base_result_audio(previous_tiles: Dictionary, snapshot_tiles: Dictionary) -> bool:
	for original_team_value in room_base_keys.keys():
		var original_team = int(original_team_value)
		var base_key: Vector2i = room_base_keys[original_team_value]
		if not previous_tiles.has(base_key) or not snapshot_tiles.has(base_key):
			continue
		var previous_tile: Dictionary = previous_tiles[base_key]
		var snapshot_tile: Dictionary = snapshot_tiles[base_key]
		if String(previous_tile.get("building", "")) != "base" or int(previous_tile.get("team", NEUTRAL)) != original_team:
			continue
		if String(snapshot_tile.get("building", "")) != "base":
			continue
		var attacker = int(snapshot_tile.get("team", NEUTRAL))
		if attacker == NEUTRAL or attacker == original_team:
			continue
		return _play_base_destroy_result_audio(original_team, attacker)
	return false


func _apply_online_local_result(authority_outcome: String, play_audio: bool = true) -> void:
	_hold_battle_result()
	authority_room_result = authority_outcome
	var local_outcome = _local_outcome_for_authority_result(authority_outcome)
	room_result = local_outcome
	result_text = "胜利" if local_outcome == "win" else ("平局" if local_outcome == "draw" else "失败")
	if play_audio:
		GameAudio.play_result("victory" if local_outcome == "win" else ("draw" if local_outcome == "draw" else "defeat"))
	var reward = _room_result_rewards(local_outcome)
	last_multiplayer_star_delta = int(reward.get("star_delta", -1))
	last_battle_reward_tickets = int(reward.get("gacha_tickets", 1))
	if battle_reward_given:
		return
	battle_reward_given = true
	gacha_tickets += last_battle_reward_tickets
	_apply_multiplayer_rank_result(local_outcome, last_multiplayer_star_delta)
	_rebuild_result_player_entries()


func _local_outcome_for_authority_result(authority_outcome: String) -> String:
	var local_outcome = authority_outcome
	if _multiplayer_side_for_team(local_team_id) == 1:
		if authority_outcome == "win":
			local_outcome = "loss"
		elif authority_outcome == "loss":
			local_outcome = "win"
	return local_outcome if local_outcome in ["win", "draw", "loss"] else "draw"


func _handle_online_room_keyboard(event: InputEvent) -> bool:
	if online_room_active or not (event is InputEventKey) or not event.pressed or event.echo:
		return false
	if online_room_code_field != null and online_room_code_field.has_focus():
		return false
	if event.keycode == KEY_BACKSPACE:
		_set_online_room_code(online_room_join_code.left(maxi(0, online_room_join_code.length() - 1)))
		return true
	if event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
		_request_online_join()
		return true
	if event.ctrl_pressed and event.keycode == KEY_V:
		_set_online_room_code(DisplayServer.clipboard_get())
		return true
	var character = String.chr(event.unicode)
	if character >= "0" and character <= "9" and online_room_join_code.length() < ONLINE_ROOM_CODE_LENGTH:
		_set_online_room_code(online_room_join_code + character)
		return true
	return false


func _sanitize_online_room_code(value: String) -> String:
	var result = ""
	for index in range(value.length()):
		var character = String.chr(value.unicode_at(index))
		if character >= "0" and character <= "9":
			result += character
			if result.length() >= ONLINE_ROOM_CODE_LENGTH:
				break
	return result


func _set_online_room_code(value: String) -> void:
	var sanitized = _sanitize_online_room_code(value)
	online_room_join_code = sanitized
	if online_room_code_field == null or online_room_code_field.text == sanitized:
		return
	online_room_code_syncing = true
	online_room_code_field.text = sanitized
	online_room_code_field.caret_column = sanitized.length()
	online_room_code_syncing = false


func _on_online_room_code_text_changed(value: String) -> void:
	if online_room_code_syncing:
		return
	_set_online_room_code(value)


func _on_online_room_code_text_submitted(value: String) -> void:
	_set_online_room_code(value)
	_request_online_join()


func _request_online_create_room() -> void:
	if not _ensure_online_room_connection():
		return
	online_room_service.call(
		"create_room",
		_online_player_name(),
		room_players_per_side,
		{"fill_with_ai": room_fill_with_ai}
	)


func _request_online_join() -> void:
	if online_room_join_code.length() != ONLINE_ROOM_CODE_LENGTH:
		_toast("请输入6位房间码")
		_focus_online_room_code_input()
		return
	_release_online_room_code_focus()
	if not _ensure_online_room_connection():
		return
	online_room_service.call("join_room", online_room_join_code, _online_player_name())


func _reset_room() -> void:
	room_players_per_side = 1
	room_fill_with_ai = true
	room_invite_code = _generate_room_invite_code()
	room_human_teams.clear()
	room_human_teams[PLAYER] = "我"
	room_pending_invites.clear()
	room_active_team_ids = _room_active_teams()
	room_base_keys.clear()
	room_map_id = ""
	room_map_name = ""
	room_match_data.clear()
	room_requested_map_id = ""
	room_match_seed = 0
	free_for_all_room_snapshot.clear()


func _capture_room_state_for_free_for_all() -> Dictionary:
	return {
		"players_per_side": room_players_per_side,
		"fill_with_ai": room_fill_with_ai,
		"invite_code": room_invite_code,
		"human_teams": room_human_teams.duplicate(true),
		"pending_invites": room_pending_invites.duplicate(true),
		"active_team_ids": room_active_team_ids.duplicate(),
		"base_keys": room_base_keys.duplicate(true),
		"map_id": room_map_id,
		"map_name": room_map_name,
		"match_data": room_match_data.duplicate(true),
		"requested_map_id": room_requested_map_id,
		"match_seed": room_match_seed,
	}


func _restore_room_state_after_free_for_all() -> void:
	if free_for_all_room_snapshot.is_empty():
		_reset_room()
		return
	room_players_per_side = int(free_for_all_room_snapshot.get("players_per_side", 1))
	room_fill_with_ai = bool(free_for_all_room_snapshot.get("fill_with_ai", true))
	room_invite_code = String(free_for_all_room_snapshot.get("invite_code", ""))
	room_human_teams = (free_for_all_room_snapshot.get("human_teams", {PLAYER: "我"}) as Dictionary).duplicate(true)
	room_pending_invites = (free_for_all_room_snapshot.get("pending_invites", {}) as Dictionary).duplicate(true)
	room_active_team_ids = (free_for_all_room_snapshot.get("active_team_ids", [PLAYER, 4]) as Array).duplicate()
	room_base_keys = (free_for_all_room_snapshot.get("base_keys", {}) as Dictionary).duplicate(true)
	room_map_id = String(free_for_all_room_snapshot.get("map_id", ""))
	room_map_name = String(free_for_all_room_snapshot.get("map_name", ""))
	room_match_data = (free_for_all_room_snapshot.get("match_data", {}) as Dictionary).duplicate(true)
	room_requested_map_id = String(free_for_all_room_snapshot.get("requested_map_id", ""))
	room_match_seed = int(free_for_all_room_snapshot.get("match_seed", 0))
	free_for_all_room_snapshot.clear()


func _generate_room_invite_code() -> String:
	const CODE_ALPHABET = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
	var code = ""
	for _index in range(6):
		code += CODE_ALPHABET[randi() % CODE_ALPHABET.length()]
	return code


func _room_active_teams() -> Array:
	var result = []
	for index in range(room_players_per_side):
		result.append(1 + index)
	for index in range(room_players_per_side):
		result.append(4 + index)
	return result


func _set_room_size(players_per_side: int) -> void:
	if online_room_active:
		if not online_room_is_host:
			_toast("只有房主可以切换房间规模")
			return
		online_room_service.call("update_room_options", {
			"players_per_side": clampi(players_per_side, 1, 3),
			"fill_with_ai": room_fill_with_ai,
		})
		return
	room_players_per_side = clampi(players_per_side, 1, 3)
	GameAudio.play_sfx("ui_click")
	room_active_team_ids = _room_active_teams()
	for team in room_human_teams.keys().duplicate():
		if int(team) != PLAYER and not room_active_team_ids.has(int(team)):
			room_human_teams.erase(team)
	for team in room_pending_invites.keys().duplicate():
		if not room_active_team_ids.has(int(team)):
			room_pending_invites.erase(team)
	_toast("已切换为%dV%d" % [room_players_per_side, room_players_per_side])


func room_accept_invite(player_name: String, side: String = "A", slot_index: int = -1) -> bool:
	var first_team = 1 if side.to_upper() == "A" else 4
	var start_index = 1 if first_team == 1 else 0
	var candidate_indices = []
	if slot_index >= 0:
		candidate_indices.append(slot_index)
	else:
		for index in range(start_index, room_players_per_side):
			candidate_indices.append(index)
	for index in candidate_indices:
		if index < start_index or index >= room_players_per_side:
			continue
		var team = first_team + index
		if room_human_teams.has(team):
			continue
		room_human_teams[team] = player_name.strip_edges() if player_name.strip_edges() != "" else "未命名玩家"
		room_pending_invites.erase(team)
		GameAudio.play_sfx("room_join")
		_toast("%s 已加入%s方" % [String(room_human_teams[team]), "我" if first_team == 1 else "对"])
		return true
	return false


func _copy_room_invite(team: int) -> void:
	if not room_active_team_ids.has(team) or room_human_teams.has(team):
		return
	if online_room_active:
		DisplayServer.clipboard_set(room_invite_code)
		GameAudio.play_sfx("ui_confirm")
		_toast("房间码已复制，发给其他玩家即可加入")
		return
	room_pending_invites[team] = true
	DisplayServer.clipboard_set(room_invite_code)
	GameAudio.play_sfx("ui_confirm")
	_toast("房间码已复制，等待玩家加入")


func _room_can_start() -> bool:
	if online_room_active:
		return online_room_is_host and (
			online_room_can_start
			or _online_room_snapshot_can_start_without_host_ready()
		)
	if room_fill_with_ai:
		return true
	for team in room_active_team_ids:
		if not room_human_teams.has(team):
			return false
	return true


func _online_room_snapshot_can_start_without_host_ready() -> bool:
	if not online_room_active or not online_room_is_host:
		return false
	var found_host = false
	for team_value in room_active_team_ids:
		var team = int(team_value)
		var slot = _online_slot_for_team(team)
		var kind = String(slot.get("kind", "empty"))
		if kind == "empty":
			return false
		if kind == "human":
			var is_host_slot = bool(slot.get("is_host", false)) or team == local_team_id
			if is_host_slot:
				found_host = true
			elif not bool(slot.get("ready", false)):
				return false
		elif kind != "ai":
			return false
	return found_host


func _online_room_host_ready_sync_needed() -> bool:
	if not online_room_active or not online_room_is_host:
		return false
	var host_slot = _online_slot_for_team(local_team_id)
	return (
		String(host_slot.get("kind", "empty")) == "human"
		and not bool(host_slot.get("ready", false))
	)


func _room_primary_action_state() -> Dictionary:
	if online_room_is_host:
		return {
			"label": "启动中…" if online_room_pending_action == "start_room" else "开始",
			"enabled": online_room_pending_action.is_empty() and _room_can_start(),
			"operation": "start_room",
		}
	return {
		"label": "同步中…" if online_room_pending_action == "set_ready" else ("取消准备" if online_room_ready else "准备"),
		"enabled": online_room_pending_action.is_empty(),
		"operation": "set_ready",
	}


func _begin_online_room_action(operation: String) -> void:
	online_room_pending_action = operation
	online_room_pending_revision = online_room_revision
	online_room_pending_confirmed = false
	queue_redraw()


func _clear_online_room_pending_action() -> void:
	online_room_pending_action = ""
	online_room_pending_revision = -1
	online_room_pending_confirmed = false
	queue_redraw()


func _room_start_block_message() -> String:
	for team in room_active_team_ids:
		var slot = _online_slot_for_team(int(team))
		if String(slot.get("kind", "empty")) == "empty":
			return "玩家未满，可等待加入或开启随机玩家补位"
	return "等待其他真人玩家准备"


func _start_lobby_multiplayer_match() -> void:
	_start_multiplayer_match("", MultiplayerRules.MAX_PLAYERS_PER_SIDE, true)


func _start_multiplayer_match(map_id: String = "", players_per_side: int = -1, free_for_all: bool = false) -> void:
	multiplayer_free_for_all = free_for_all
	if multiplayer_free_for_all:
		free_for_all_room_snapshot = _capture_room_state_for_free_for_all()
		room_players_per_side = MultiplayerRules.MAX_PLAYERS_PER_SIDE
		room_fill_with_ai = true
		local_team_id = PLAYER
		room_human_teams.clear()
		room_pending_invites.clear()
	else:
		local_team_id = PLAYER
		if players_per_side > 0:
			_set_room_size(players_per_side)
	if not multiplayer_free_for_all and not _room_can_start():
		GameAudio.play_sfx("ui_error")
		_toast("仍有空位，请邀请玩家或开启随机补位")
		return
	battle_mode = BATTLE_MODE_MULTIPLAYER
	room_requested_map_id = map_id
	room_active_team_ids = _room_active_teams()
	var player_rank_state = _player_rank_state()
	active_match_rank_key = String(player_rank_state["key"])
	active_match_player_stars = int(player_rank_state["stars"])
	active_match_mirror = {}
	_init_enemy_deck()
	last_rank_result = {}
	screen = SCREEN_BATTLE
	_reset_battle()
	GameAudio.play_battle_music()
	if multiplayer_free_for_all:
		_toast("6人自由混战 · %s" % [room_map_name if room_map_name != "" else "随机地图"])
	else:
		_toast("%dV%d · %s" % [room_players_per_side, room_players_per_side, room_map_name if room_map_name != "" else "随机地图"])


func _return_to_lobby() -> void:
	if _is_online_match_active():
		if online_room_service != null and bool(online_room_service.call("is_connected_to_server")):
			online_room_service.call("leave_room")
		_clear_online_match_state()
		screen = SCREEN_ROOM
		battle_mode = BATTLE_MODE_CLASSIC
		_reset_battle()
		GameAudio.play_menu_music()
		return
	var was_free_for_all = battle_mode == BATTLE_MODE_MULTIPLAYER and multiplayer_free_for_all
	var return_to_room = battle_mode == BATTLE_MODE_MULTIPLAYER and not multiplayer_free_for_all
	screen = SCREEN_ROOM if return_to_room else SCREEN_LOBBY
	battle_mode = BATTLE_MODE_CLASSIC
	_reset_battle()
	if was_free_for_all:
		_restore_room_state_after_free_for_all()
	multiplayer_free_for_all = false
	GameAudio.play_menu_music()


func _exit_battle_without_settlement() -> void:
	pause_open = false
	GameAudio.set_paused_mix(false)
	_return_to_lobby()


func _select_match_mirror(rank_key: String) -> Dictionary:
	_ensure_rank_database_shape()
	var mirrors = rank_db["mirrors"]
	var pool = []
	var other_player_pool = []
	var signatures = {}
	var card_rarities = RankMirrorRules.card_rarities_from_cards(cards)
	var current_player_id = String(_player_profile().get("player_id", "local_player"))
	if mirrors.has(rank_key) and typeof(mirrors[rank_key]) == TYPE_ARRAY:
		for mirror in mirrors[rank_key]:
			if typeof(mirror) == TYPE_DICTIONARY:
				if not RankMirrorRules.should_record_deck(mirror.get("deck", []), card_rarities, rank_key):
					continue
				var signature = RankAIDecks.deck_signature(mirror.get("deck", []))
				if signature.is_empty() or signatures.has(signature):
					continue
				signatures[signature] = true
				pool.append(mirror)
				if String(mirror.get("player_id", "")) != current_player_id:
					other_player_pool.append(mirror)
	var baseline_pool = RankAIDecks.mirrors_for_rank(rank_key)
	for mirror in baseline_pool:
		mirror["rank_display"] = RankingRules.display_for_key_and_stars(rank_key, 1)
	if rank_key not in ["bronze", "silver"] and not baseline_pool.is_empty() and (other_player_pool.is_empty() or randf() < 0.75):
		return baseline_pool[randi() % baseline_pool.size()].duplicate(true)
	if not other_player_pool.is_empty():
		return other_player_pool[randi() % other_player_pool.size()].duplicate(true)
	if not pool.is_empty():
		return pool[randi() % pool.size()].duplicate(true)
	if not baseline_pool.is_empty():
		return baseline_pool[randi() % baseline_pool.size()].duplicate(true)
	return _generated_match_mirror(rank_key)


func _generated_match_mirror(rank_key: String) -> Dictionary:
	var rank = RankingRules.rank_for_key(rank_key)
	var stars = 1
	var roster = RankAIDecks.validated_ai_roster(
		[],
		{},
		rank_key,
		randi(),
		RankMirrorRules.card_rarities_from_cards(cards)
	)
	return {
		"mirror_id": "generated_%s" % rank_key,
		"player_id": "generated",
		"name": PlayerNameLibrary.name_for_index(randi()),
		"rank_key": rank_key,
		"rank_display": RankingRules.display_for_key_and_stars(rank_key, stars),
		"stars": stars,
		"elo": int(rank["min_elo"]),
		"deck": (roster.get("deck", []) as Array).duplicate(),
		"card_levels": (roster.get("card_levels", {}) as Dictionary).duplicate(true),
		"created_at_unix": 0,
	}


func _apply_match_mirror(mirror: Dictionary) -> void:
	enemy_deck.clear()
	enemy_card_levels.clear()
	var mirror_rank_key = String(mirror.get("rank_key", active_match_rank_key)).strip_edges().to_lower()
	var card_rarities = RankMirrorRules.card_rarities_from_cards(cards)
	var mirror_deck = mirror.get("deck", [])
	var levels = mirror.get("card_levels", {})
	var eligible_deck = mirror_deck if RankMirrorRules.is_valid_ai_candidate_deck(mirror_deck, card_rarities, mirror_rank_key) else []
	var roster = RankAIDecks.validated_ai_roster(eligible_deck, levels, mirror_rank_key, randi(), card_rarities)
	enemy_deck = (roster.get("deck", []) as Array).duplicate()
	enemy_card_levels = (roster.get("card_levels", {}) as Dictionary).duplicate(true)


func _owned_card_ids() -> Array:
	var owned = []
	for card in _collection_cards():
		var id = String(card["id"])
		if int(card_counts.get(id, 0)) > 0:
			owned.append(id)
	return owned


func _collection_cards() -> Array:
	var sorted = cards.duplicate()
	sorted.sort_custom(Callable(self, "_is_collection_card_before"))
	return sorted


func _available_collection_cards() -> Array:
	var used = {}
	for card_id in deck:
		var id = String(card_id)
		if id != "":
			used[id] = true
	var available = []
	for card in _collection_cards():
		if not used.has(String(card.get("id", ""))):
			available.append(card)
	return available


func _is_card_in_deck(card_id: String) -> bool:
	for deck_card_id in deck:
		if String(deck_card_id) == card_id:
			return true
	return false


func _card_kind(card: Dictionary) -> String:
	var id = String(card.get("id", ""))
	if id == MINE_CARD_ID:
		return CARD_KIND_MINE
	if id.begins_with("defense_"):
		return CARD_KIND_DEFENSE
	var tags = card.get("tags", [])
	if typeof(tags) == TYPE_ARRAY:
		for tag in tags:
			var text = String(tag)
			if text == "mine" or text == "gold_mine":
				return CARD_KIND_MINE
			if text == "defense" or text == "tower":
				return CARD_KIND_DEFENSE
	return CARD_KIND_ANIMAL


func _card_has_tag(card: Dictionary, required_tag: String) -> bool:
	var tags = card.get("tags", [])
	if typeof(tags) != TYPE_ARRAY:
		return false
	for tag in tags:
		if String(tag) == required_tag:
			return true
	return false


func _card_is_flying(card: Dictionary) -> bool:
	return _card_has_tag(card, "flying")


func _card_kind_by_id(card_id: String) -> String:
	var card = _card_by_id(card_id)
	if card.is_empty():
		return CARD_KIND_ANIMAL
	return _card_kind(card)


func _is_animal_card_id(card_id: String) -> bool:
	return _card_kind_by_id(card_id) == CARD_KIND_ANIMAL


func _is_defense_card_id(card_id: String) -> bool:
	return _card_kind_by_id(card_id) == CARD_KIND_DEFENSE


func _is_mine_card_id(card_id: String) -> bool:
	return _card_kind_by_id(card_id) == CARD_KIND_MINE


func _is_legendary_animal_card_id(card_id: String) -> bool:
	var card = _card_by_id(card_id)
	return not card.is_empty() and _card_kind(card) == CARD_KIND_ANIMAL and String(card.get("rarity", "common")) == "legendary"


func _has_live_legendary_animal_camp(team: int, card_id: String) -> bool:
	if not _is_legendary_animal_card_id(card_id):
		return false
	for tile_value in tiles.values():
		if typeof(tile_value) != TYPE_DICTIONARY:
			continue
		var tile: Dictionary = tile_value
		if int(tile.get("team", NEUTRAL)) != team:
			continue
		if String(tile.get("building", "")) not in ["barracks", "hall"]:
			continue
		if String(tile.get("site_card", "")) == card_id:
			return true
	return false


func _animal_camp_card_for_target_rarity(roster: Array, target_rarity: String, site_seed: int, team: int) -> String:
	for rarity_value in CardRules.rarity_search_order(target_rarity):
		var rarity = String(rarity_value)
		var rank = _rarity_sort_rank(rarity)
		var options = []
		for card_id in roster:
			var id = String(card_id)
			if id == "":
				continue
			var card = _card_by_id(id)
			if card.is_empty() or _card_kind(card) != CARD_KIND_ANIMAL or String(card.get("rarity", "common")) != rarity:
				continue
			if rarity == "legendary" and _has_live_legendary_animal_camp(team, id):
				continue
			options.append(id)
		if not options.is_empty():
			var pick_seed = absi(site_seed + rank * 97 + roster.size() * 13)
			return String(options[pick_seed % options.size()])
	return ""


func _is_legendary_building_card_id(card_id: String) -> bool:
	var card = _card_by_id(card_id)
	if card.is_empty() or String(card.get("rarity", "common")) != "legendary":
		return false
	var kind = _card_kind(card)
	return kind == CARD_KIND_MINE or kind == CARD_KIND_DEFENSE


func _has_spawned_legendary_building(team: int, card_id: String) -> bool:
	if not _is_legendary_building_card_id(card_id):
		return false
	var used_value = team_spawned_legendary_buildings.get(team, {})
	return typeof(used_value) == TYPE_DICTIONARY and (used_value as Dictionary).has(card_id)


func _can_spawn_building_card(team: int, card_id: String) -> bool:
	return not _has_spawned_legendary_building(team, card_id)


func _consume_legendary_building_spawn(team: int, card_id: String) -> void:
	if not _is_legendary_building_card_id(card_id):
		return
	var used_value = team_spawned_legendary_buildings.get(team, {})
	var used = (used_value as Dictionary).duplicate() if typeof(used_value) == TYPE_DICTIONARY else {}
	used[card_id] = true
	team_spawned_legendary_buildings[team] = used


func _mandatory_card_ids() -> Array:
	var result = []
	if not _card_by_id(MINE_CARD_ID).is_empty():
		result.append(MINE_CARD_ID)
	if not _card_by_id(COMMON_DEFENSE_CARD_ID).is_empty():
		result.append(COMMON_DEFENSE_CARD_ID)
	return result


func _deck_defense_count(candidate_deck: Array) -> int:
	var count = 0
	for card_id in candidate_deck:
		if _is_defense_card_id(String(card_id)):
			count += 1
	return count


func _deck_has_mine(candidate_deck: Array) -> bool:
	for card_id in candidate_deck:
		if _is_mine_card_id(String(card_id)):
			return true
	return false


func _deck_has_common_defense(candidate_deck: Array) -> bool:
	for card_id in candidate_deck:
		var card = _card_by_id(String(card_id))
		if not card.is_empty() and _card_kind(card) == CARD_KIND_DEFENSE and String(card.get("rarity", "common")) == "common":
			return true
	return false


func _deck_meets_required_cards(candidate_deck: Array) -> bool:
	return DeckService.has_required(candidate_deck, _mandatory_card_ids())


func _is_collection_card_before(a, b) -> bool:
	var a_id = String(a.get("id", ""))
	var b_id = String(b.get("id", ""))
	var a_owned = _card_total_count(a_id) > 0
	var b_owned = _card_total_count(b_id) > 0
	if a_owned != b_owned:
		return a_owned
	var a_rarity = _rarity_sort_rank(String(a.get("rarity", "common")))
	var b_rarity = _rarity_sort_rank(String(b.get("rarity", "common")))
	if a_rarity != b_rarity:
		return a_rarity > b_rarity
	var a_tier = int(a.get("tier", 0))
	var b_tier = int(b.get("tier", 0))
	if a_tier != b_tier:
		return a_tier > b_tier
	return a_id < b_id


func _card_level(card_id: String) -> int:
	return CardRules.card_level(card_levels, card_id)


func _uses_enemy_roster(team: int) -> bool:
	return team == ENEMY or (battle_mode == BATTLE_MODE_MULTIPLAYER and team != _local_control_team())


func _team_deck(team: int) -> Array:
	if battle_mode == BATTLE_MODE_MULTIPLAYER and multiplayer_team_decks.has(team):
		var team_roster = multiplayer_team_decks[team]
		return team_roster if typeof(team_roster) == TYPE_ARRAY else []
	return enemy_deck if _uses_enemy_roster(team) else deck


func _team_deck_card(team: int, index: int) -> String:
	var roster = _team_deck(team)
	if roster.is_empty():
		return "rabbit"
	return String(roster[index % roster.size()])


func _card_level_for_team(card_id: String, team: int) -> int:
	if battle_mode == BATTLE_MODE_MULTIPLAYER and multiplayer_team_card_levels.has(team):
		var levels = multiplayer_team_card_levels[team]
		if typeof(levels) == TYPE_DICTIONARY:
			return CardRules.card_level(levels, card_id)
	if _uses_enemy_roster(team):
		return CardRules.card_level(enemy_card_levels, card_id)
	return _card_level(card_id)


func _card_total_count(card_id: String) -> int:
	return CardRules.card_total_count(card_counts, card_id)


func _card_spare_count(card_id: String) -> int:
	return CardRules.card_spare_count(card_counts, card_id)


func _next_upgrade_cost(card_id: String) -> int:
	return CardRules.next_upgrade_cost(card_levels, card_id)


func _card_can_upgrade(card_id: String) -> bool:
	# Match the real upgrade guards; one state for dots, progress and button.
	if card_id == "" or _card_total_count(card_id) <= 0:
		return false
	var cost = _next_upgrade_cost(card_id)
	return cost >= 0 and _card_spare_count(card_id) >= cost


func _card_multiplier(card_id: String) -> float:
	return CardRules.card_multiplier(card_levels, card_id)


func _card_stats(card: Dictionary) -> Dictionary:
	return _card_stats_with_levels(card, card_levels)


func _card_stats_for_team(card: Dictionary, team: int) -> Dictionary:
	if battle_mode == BATTLE_MODE_MULTIPLAYER and multiplayer_team_card_levels.has(team):
		var levels = multiplayer_team_card_levels[team]
		if typeof(levels) == TYPE_DICTIONARY:
			return _card_stats_with_levels(card, levels)
	if _uses_enemy_roster(team):
		return _card_stats_with_levels(card, enemy_card_levels)
	return _card_stats(card)


func _card_stats_with_levels(card: Dictionary, levels: Dictionary) -> Dictionary:
	var stats = CardRules.card_stats(card, levels)
	var cell_size = sqrt(3.0) * HEX_SIZE
	stats["move_speed"] = float(stats["move_speed"]) * cell_size * UNIT_MOVE_SPEED_MULT
	stats["attack_range_cells"] = float(stats["attack_range"])
	if _card_kind(card) != CARD_KIND_DEFENSE:
		# Fixed jumps must still reach the adjacent parity; their attack pose closes
		# the visible gap without changing the approved 2/3-cell landing rule.
		var jumping = _card_kind(card) == CARD_KIND_ANIMAL and AnimalSkillRules.PROFILES.get(String(card.get("skill_text", "")).strip_edges(), {}).has("jump")
		var contact_cells = 1.01 if jumping else 0.65
		stats["attack_range"] = float(stats["attack_range"]) * cell_size if float(stats["attack_range"]) > 0.0 else cell_size * contact_cells
		return stats
	var range_tiles = maxf(0.0, float(stats.get("attack_range", 0.0)))
	stats["attack_range_cells"] = range_tiles
	stats["attack_range"] = DefenseTowerRules.range_world(range_tiles, HEX_SIZE)
	var interval_multiplier = 1.0
	var interval_source = float(card.get("base_summon_interval_sec", 1.5))
	if DefenseTowerRules.uses_global_animal_pulse(card):
		interval_multiplier = 1.0
		interval_source = float(card.get("skill_cooldown_sec", interval_source))
	stats["summon_interval_sec"] = DefenseTowerRules.interval_seconds(
		interval_source,
		interval_multiplier
	)
	return stats


func _card_skill_text(card: Dictionary) -> String:
	return String(card.get("skill_text", "")).strip_edges()


func _card_display_skill_text(card: Dictionary, _include_no_skill: bool) -> String:
	# `skill_text` is the player-facing source of truth. Structured fields may
	# still drive an effect, but must not invent a visible skill description.
	return _card_skill_text(card)


func _card_ui_skill_text(card: Dictionary) -> String:
	var skill_text = _card_display_skill_text(card, false)
	if _card_kind(card) != CARD_KIND_ANIMAL:
		return skill_text
	var range_label = _attack_range_label(float(card.get("base_attack_range", card.get("attack_range", 0.0))))
	if range_label not in ["远程", "超远程"]:
		return skill_text
	if skill_text == "":
		return range_label
	if skill_text.contains("远程"):
		return skill_text
	return "%s · %s" % [range_label, skill_text]


func _card_structured_skill_text(card: Dictionary) -> String:
	if _card_kind(card) != CARD_KIND_ANIMAL:
		return ""
	var trigger = String(card.get("skill_trigger", ""))
	var effect = String(card.get("skill_effect", ""))
	if effect == "":
		return _card_speed_skill_text(card)
	match effect:
		"summon":
			return _card_extra_summon_skill_text(card)
		"slow":
			return "攻击时减速目标" if trigger == "on_attack" else "减速目标"
		"stun":
			return "登场时眩晕附近敌人" if trigger == "on_spawn" else "眩晕目标"
		"shield":
			return "获得护盾" if trigger == "on_spawn" else "提供护盾"
		"buff_attack":
			return "提高友军攻击"
		"buff_hp":
			return "提高友军生命"
		"buff_speed":
			return "提高移动速度"
		"gold":
			return _card_gold_skill_text(card, trigger)
		"heal", "repair":
			return "治疗友军"
		"thorns":
			return "受到伤害时反击"
		"execute":
			return "攻击低生命目标时斩杀"
		"copy":
			return "复制友军效果"
		"revive":
			return "阵亡后返回战场"
		_:
			return _card_speed_skill_text(card)


func _card_gold_skill_text(card: Dictionary, trigger: String) -> String:
	var amount = maxi(1, roundi(float(card.get("skill_power", 1.0))))
	var chance = clampf(float(card.get("skill_chance", 1.0)), 0.0, 1.0)
	var target = String(card.get("skill_target", "self"))
	match trigger:
		"on_death":
			if target == "enemy":
				return "阵亡时，对方获得%d金币" % amount
			return "阵亡时，获得%d金币" % amount
		"on_ally_death":
			return "友军阵亡时，获得%d金币" % amount
		"on_capture":
			return "参与占领后，获得%d金币" % amount
		"on_interval":
			return "每%d秒，获得%d金币" % [maxi(1, roundi(float(card.get("skill_cooldown_sec", 1.0)))), amount]
		"on_attack":
			if chance < 1.0:
				return "攻击后，%d%%概率获得%d金币" % [roundi(chance * 100.0), amount]
			return "攻击后，获得%d金币" % amount
		"on_damage":
			return "受伤后，获得%d金币" % amount
		"on_spawn":
			return "登场时，获得%d金币" % amount
	return "获得%d金币" % amount


func _card_speed_skill_text(card: Dictionary) -> String:
	if _card_kind(card) != CARD_KIND_ANIMAL:
		return ""
	var speed = float(card.get("base_move_speed", card.get("move_speed", 0.0)))
	if speed >= CARD_SPEED_SUPER_FAST_THRESHOLD:
		return "速度超快"
	if speed >= CARD_SPEED_FAST_THRESHOLD:
		return "速度快"
	return ""


func _card_extra_summon_skill_text(card: Dictionary) -> String:
	if _card_kind(card) != CARD_KIND_ANIMAL or String(card.get("skill_effect", "")) != "summon":
		return ""
	var animal_name = String(card.get("name", ""))
	if String(card.get("skill_trigger", "")) == "on_death":
		return "阵亡时，在原位置召唤1只%s" % animal_name
	return "召唤时，额外召唤1只%s" % animal_name


func _attack_range_label(value: float) -> String:
	return CardRules.attack_range_label(value, HEX_SIZE)


func _try_upgrade_selected_card() -> void:
	var card_id = selected_card_id
	if card_id == "" or _card_total_count(card_id) <= 0:
		GameAudio.play_sfx("ui_error")
		_toast("未拥有该卡牌")
		return
	var cost = _next_upgrade_cost(card_id)
	if cost < 0:
		GameAudio.play_sfx("ui_error")
		_toast("已满级")
		return
	if _card_spare_count(card_id) < cost:
		GameAudio.play_sfx("ui_error")
		_toast("碎片不足：需要%d，当前%d" % [cost, _card_spare_count(card_id)])
		return
	card_counts[card_id] = _card_total_count(card_id) - cost
	card_levels[card_id] = _card_level(card_id) + 1
	detail_pulse_timer = DETAIL_PULSE_SECONDS
	detail_upgrade_motion_timer = DETAIL_UPGRADE_MOTION_SECONDS
	GameAudio.play_sfx("card_upgrade")
	_toast("升级成功 Lv.%d" % _card_level(card_id))


func _reset_battle() -> void:
	animal_skills.shots.clear()
	tiles.clear()
	units.clear()
	effects.clear()
	selected_tile = Vector2i(-99, -99)
	selected_unit_id = -1
	_clear_building_card_preview(true)
	combat_building_keys.clear()
	tower_target_locks.clear()
	gold = STARTING_GOLD
	enemy_gold = STARTING_GOLD
	if battle_mode == BATTLE_MODE_MULTIPLAYER:
		battle_timer = MULTIPLAYER_FREE_FOR_ALL_TIME if multiplayer_free_for_all else MULTIPLAYER_BATTLE_TIME
	else:
		battle_timer = BATTLE_TIME
	income_timer = INCOME_INTERVAL
	enemy_timer = ENEMY_FIRST_UNLOCK_DELAY
	game_over = false
	result_ack_pending = false
	result_ack_delay = 0.0
	local_battle_report_id = Crypto.new().generate_random_bytes(16).hex_encode()
	local_battle_report_submitted = false
	pause_open = false
	battle_reward_given = false
	last_battle_reward_tickets = 0
	last_battle_reward_gold = 0
	result_player_entries.clear()
	result_players_scroll = 0.0
	result_text = ""
	next_unit_id = 1
	board_pointer_down = false
	board_pointer_dragged = false
	board_pointer_started_in_view = false
	board_pointer_distance = 0.0
	multiplayer_placement = 0
	last_multiplayer_star_delta = 0
	room_result = ""
	authority_room_result = ""
	tower_purchase_counts.clear()
	team_spawned_legendary_buildings.clear()
	team_territory_colors.clear()
	team_unlocked_colors.clear()

	if battle_mode == BATTLE_MODE_MULTIPLAYER:
		var requested_seed = room_match_seed if _is_online_match_active() else 0
		if multiplayer_free_for_all:
			room_match_data = MultiplayerRules.create_free_for_all_match(
				_board_cell_type_rows(),
				requested_seed
			)
		else:
			room_match_data = MultiplayerRules.create_match(
				room_players_per_side,
				room_requested_map_id,
				_board_cell_type_rows(),
				requested_seed
			)
		if room_match_data.is_empty():
			if multiplayer_free_for_all:
				room_match_data = MultiplayerRules.create_free_for_all_match([], requested_seed)
			else:
				room_players_per_side = 1
				room_match_data = MultiplayerRules.create_match(
					1,
					"",
					_board_cell_type_rows(),
					requested_seed
				)
		tiles = room_match_data.get("tiles", {})
		room_active_team_ids = room_match_data.get("team_ids", _room_active_teams()).duplicate()
		room_base_keys = room_match_data.get("base_keys", {}).duplicate(true)
		room_map_id = String(room_match_data.get("map_id", ""))
		room_map_name = String(room_match_data.get("map_name", room_map_id))
		room_requested_map_id = room_map_id
		room_match_seed = int(room_match_data.get("match_seed", requested_seed))
		if multiplayer_free_for_all and not _is_online_match_active():
			local_team_id = MultiplayerRules.free_for_all_local_team(room_match_seed)
			room_human_teams.clear()
			room_human_teams[local_team_id] = "我"
		battle_match_seed = room_match_seed
		battle_layout_seed = int(room_match_data.get("layout_seed", 0))
		_initialize_battle_team_colors(battle_match_seed)
		_init_multiplayer_state()
		multiplayer_board_bounds = MultiplayerRules.board_bounds(tiles, Vector2.ZERO, HEX_SIZE)
		_rebuild_ground_navigation()
		_reset_multiplayer_board_pan()
		return

	_reset_classic_map()


func _reset_classic_map() -> void:
	var match_data = MultiplayerRules.create_match(
		1,
		classic_requested_map_id,
		_board_cell_type_rows()
	)
	if match_data.is_empty():
		match_data = MultiplayerRules.create_match(1, "", _board_cell_type_rows())
	match_data = ClassicMapRules.optimize_match(match_data)
	classic_map_id = String(match_data.get("map_id", ""))
	classic_map_name = String(match_data.get("map_name", classic_map_id))
	battle_match_seed = int(match_data.get("match_seed", 0))
	battle_layout_seed = int(match_data.get("layout_seed", 0))
	var generated_base_keys: Dictionary = match_data.get("base_keys", {})
	classic_base_keys = {
		PLAYER: generated_base_keys.get(1, MultiplayerRules.INVALID_KEY),
		ENEMY: generated_base_keys.get(4, MultiplayerRules.INVALID_KEY),
	}
	var generated_tiles: Dictionary = match_data.get("tiles", {})
	for key in generated_tiles.keys():
		var tile: Dictionary = generated_tiles[key].duplicate(true)
		for field in ["team", "occupier", "territory_team"]:
			if int(tile.get(field, NEUTRAL)) == 4:
				tile[field] = ENEMY
		tiles[key] = tile
	_initialize_battle_team_colors(battle_match_seed)
	multiplayer_board_bounds = MultiplayerRules.board_bounds(tiles, Vector2.ZERO, HEX_SIZE)
	_rebuild_ground_navigation()
	_reset_multiplayer_board_pan()


func _init_multiplayer_state() -> void:
	multiplayer_gold.clear()
	multiplayer_ai_timers.clear()
	multiplayer_alive.clear()
	multiplayer_placements.clear()
	multiplayer_team_decks.clear()
	multiplayer_team_card_levels.clear()
	for team in _active_multiplayer_teams():
		multiplayer_gold[team] = STARTING_GOLD
		multiplayer_alive[team] = true
		var roster = _multiplayer_roster_for_team(int(team))
		multiplayer_team_decks[team] = (roster.get("deck", []) as Array).duplicate()
		multiplayer_team_card_levels[team] = (roster.get("card_levels", {}) as Dictionary).duplicate(true)
		if not room_human_teams.has(team):
			multiplayer_ai_timers[team] = ENEMY_FIRST_UNLOCK_DELAY + float(team - 2) * 0.35


func _multiplayer_roster_for_team(team: int) -> Dictionary:
	if team == _local_control_team():
		return {"deck": deck.duplicate(), "card_levels": card_levels.duplicate(true)}
	for slot_value in online_room_slots:
		if typeof(slot_value) != TYPE_DICTIONARY:
			continue
		var slot: Dictionary = slot_value
		if int(slot.get("team_id", NEUTRAL)) != team:
			continue
		var slot_deck = slot.get("deck", [])
		var slot_levels = slot.get("card_levels", {})
		if String(slot.get("kind", "")) == "ai":
			var slot_rank_key = String(slot.get("rank_key", active_match_rank_key)).strip_edges().to_lower()
			return RankAIDecks.validated_ai_roster(
				slot_deck,
				slot_levels,
				slot_rank_key,
				battle_match_seed + team,
				RankMirrorRules.card_rarities_from_cards(cards)
			)
		if typeof(slot_deck) == TYPE_ARRAY and not (slot_deck as Array).is_empty():
			return {
				"deck": (slot_deck as Array).duplicate(),
				"card_levels": (slot_levels as Dictionary).duplicate(true) if typeof(slot_levels) == TYPE_DICTIONARY else {},
			}
	return _rank_ai_roster_for_team(team)


func _rank_ai_roster_for_team(team: int) -> Dictionary:
	var rank_key = active_match_rank_key if active_match_rank_key != "" else _current_rank_key()
	for slot_value in online_room_slots:
		if typeof(slot_value) != TYPE_DICTIONARY:
			continue
		var slot: Dictionary = slot_value
		if int(slot.get("team_id", NEUTRAL)) != team:
			continue
		var slot_rank_key = String(slot.get("rank_key", "")).strip_edges()
		if not slot_rank_key.is_empty():
			rank_key = slot_rank_key
		break
	var mirrors = RankAIDecks.mirrors_for_rank(rank_key)
	if mirrors.is_empty():
		return RankAIDecks.validated_ai_roster([], {}, rank_key, battle_match_seed + team)
	var mirror: Dictionary = mirrors[posmod(battle_match_seed + team, mirrors.size())]
	return RankAIDecks.validated_ai_roster(
		mirror.get("deck", []),
		mirror.get("card_levels", {}),
		rank_key,
		battle_match_seed + team,
		RankMirrorRules.card_rarities_from_cards(cards)
	)


func _board_cell_type_rows() -> Array:
	if not ConfigDB.has_table("board_cells"):
		return []
	var rows = ConfigDB.get_table("board_cells")
	return rows if typeof(rows) == TYPE_ARRAY else []


func _set_building(key: Vector2i, team: int, building: String, card_id: String) -> void:
	if not tiles.has(key):
		return
	var tile = tiles[key]
	var spawn_card_id = card_id if card_id != "" else String(tile.get("site_card", ""))
	tiles[key] = BoardRules.with_building(
		tile,
		team,
		building,
		card_id,
		_building_hp(building, spawn_card_id, team),
		_building_delay(building, team, spawn_card_id)
	)


func _set_empty_tile(key: Vector2i, team: int) -> void:
	if not tiles.has(key):
		return
	tiles[key] = BoardRules.as_unlocked_empty(tiles[key], team)


func _complete_building_unlock(key: Vector2i, team: int, building: String, card_id: String) -> bool:
	if not _can_spawn_building_card(team, card_id):
		_set_empty_tile(key, team)
		return false
	_set_building(key, team, building, card_id)
	_consume_legendary_building_spawn(team, card_id)
	return true


func _mark_occupied_tile(key: Vector2i, team: int) -> void:
	if not tiles.has(key):
		return
	tiles[key] = BoardRules.with_soft_occupation(tiles[key], team)


func _apply_unlock(key: Vector2i, team: int, fallback_card_id: String) -> String:
	if not tiles.has(key):
		return ""
	var tile = tiles[key]
	var unlock_roll = _roll_unlock_result_from_config(key, tile, team)
	var result = String(unlock_roll.get("result", String(tile.get("site", ""))))
	tile = BoardRules.with_unlock_roll(
		tile,
		result,
		String(unlock_roll.get("target_rarity", "")),
		int(unlock_roll.get("roll_seed", 0))
	)
	tiles[key] = tile
	var card_id = String(unlock_roll.get("card_id", String(tile.get("site_card", fallback_card_id))))
	match result:
		"empty":
			_set_empty_tile(key, team)
			return "空地"
		"gold":
			var amount = int(unlock_roll.get("amount", 30))
			_add_gold(team, amount, _hex_center(key) + Vector2(0, -30))
			_set_empty_tile(key, team)
			return "金币 +%d" % amount
		_:
			var site_card_id = ""
			if result == "barracks" or result == "hall":
				site_card_id = card_id
				if site_card_id == "":
					site_card_id = _site_card_for_team(key, tile, team, fallback_card_id)
				if site_card_id == "":
					_set_empty_tile(key, team)
					return "空地"
			elif result == "tower":
				site_card_id = _defense_card_for_team(key, tile, team, card_id)
				if site_card_id == "":
					_set_empty_tile(key, team)
					return _site_name("empty")
			elif result == "mine":
				site_card_id = MINE_CARD_ID
			if not _complete_building_unlock(key, team, result, site_card_id):
				return _site_name("empty")
			return _site_name(result, site_card_id)


func _roll_unlock_result_from_config(key: Vector2i, tile: Dictionary, team: int) -> Dictionary:
	var roll_seed = int(randi())
	var site = String(tile.get("site", ""))
	var reveal_pool_id = _reveal_pool_id_for_site(site)
	var reveal_entry = _roll_config_pool_entry("cell_reveal_pools", reveal_pool_id)
	if reveal_entry.is_empty():
		return {
			"result": _default_unlock_result_for_site(site),
			"target_rarity": "common",
			"roll_seed": roll_seed,
		}

	var entry_type = String(reveal_entry.get("entry_type", "empty"))
	var entry_id = String(reveal_entry.get("entry_id", "empty"))
	var result = "empty"
	var card_id = ""
	var target_rarity = ""
	var amount = _roll_entry_count(reveal_entry)

	match entry_type:
		"empty":
			result = "empty"
		"currency":
			result = entry_id
		"gold_mine":
			result = "mine"
		"unit_pool":
			var unit_pool_id = _card_pool_id_for_reveal_entry(reveal_entry, tile, CARD_KIND_ANIMAL)
			var unit_pick = _roll_card_from_config_pool(unit_pool_id, team, CARD_KIND_ANIMAL, roll_seed)
			card_id = String(unit_pick.get("card_id", ""))
			target_rarity = String(unit_pick.get("rarity", "common"))
			result = _unit_building_result_for_site(site, target_rarity)
		"defense_pool":
			var defense_pool_id = _card_pool_id_for_reveal_entry(reveal_entry, tile, CARD_KIND_DEFENSE)
			var defense_pick = _roll_card_from_config_pool(defense_pool_id, team, CARD_KIND_DEFENSE, roll_seed)
			card_id = String(defense_pick.get("card_id", ""))
			target_rarity = String(defense_pick.get("rarity", "common"))
			result = "tower"
		"fixed":
			result = _default_unlock_result_for_site(site)
		_:
			result = _default_unlock_result_for_site(site)

	if result != "gold":
		amount = 0
	return {
		"result": result,
		"target_rarity": target_rarity,
		"roll_seed": roll_seed,
		"card_id": card_id,
		"amount": amount,
	}


func _reveal_pool_id_for_site(site: String) -> String:
	match site:
		"mystery":
			return "reveal_pool_question"
		"barracks", "hall":
			return "reveal_pool_unit_tile"
		"tower":
			return "reveal_pool_defense_tile"
		"mine":
			return "reveal_pool_gold_mine"
		"base":
			return "reveal_pool_home_base"
		_:
			return ""


func _default_unlock_result_for_site(site: String) -> String:
	match site:
		"mystery":
			return "empty"
		"barracks", "hall", "tower":
			return site
		"mine":
			return "mine"
		_:
			return "empty"


func _unit_building_result_for_site(site: String, target_rarity: String) -> String:
	if site == "hall":
		return "hall"
	if site == "mystery" and _rarity_sort_rank(target_rarity) >= _rarity_sort_rank("epic"):
		return "hall"
	return "barracks"


func _roll_config_pool_entry(table_name: String, pool_id: String) -> Dictionary:
	if pool_id == "" or not ConfigDB.has_table(table_name):
		return {}
	var entries = []
	var total_weight = 0
	var rows = ConfigDB.get_table(table_name)
	if typeof(rows) != TYPE_ARRAY:
		return {}
	for row in rows:
		if typeof(row) != TYPE_DICTIONARY or String(row.get("pool_id", "")) != pool_id:
			continue
		var weight = maxi(0, int(row.get("weight", 0)))
		if weight <= 0:
			continue
		entries.append(row)
		total_weight += weight
	if entries.is_empty() or total_weight <= 0:
		return {}
	var roll = int(randi() % total_weight)
	var cursor = 0
	for entry in entries:
		cursor += maxi(0, int(entry.get("weight", 0)))
		if roll < cursor:
			return entry
	return entries[entries.size() - 1]


func _roll_entry_count(entry: Dictionary) -> int:
	var min_count = int(entry.get("min_count", 0))
	var max_count = int(entry.get("max_count", min_count))
	if max_count <= min_count:
		return min_count
	return min_count + int(randi() % (max_count - min_count + 1))


func _card_pool_id_for_reveal_entry(reveal_entry: Dictionary, tile: Dictionary, required_kind: String) -> String:
	var entry_id = String(reveal_entry.get("entry_id", ""))
	if entry_id != "selected_price_unit_pool" and entry_id != "selected_price_defense_pool":
		return entry_id
	var price_row = _price_pool_row_for_cost(int(tile.get("site_cost", UNIT_LOW_PRICE)))
	if price_row.is_empty():
		return ""
	if required_kind == CARD_KIND_DEFENSE:
		return String(price_row.get("defense_card_pool_id", ""))
	return String(price_row.get("unit_card_pool_id", ""))


func _price_pool_row_for_cost(cost: int) -> Dictionary:
	if not ConfigDB.has_table("cell_price_pools"):
		return {}
	var rows = ConfigDB.get_table("cell_price_pools")
	if typeof(rows) != TYPE_ARRAY:
		return {}
	for row in rows:
		if typeof(row) == TYPE_DICTIONARY and int(row.get("price", 0)) == cost:
			return row
	return {}


func _roll_card_from_config_pool(pool_id: String, team: int, required_kind: String, roll_seed: int) -> Dictionary:
	var entry = _roll_config_pool_entry("card_random_pools", pool_id)
	var target_rarity = String(entry.get("rarity", "common")) if not entry.is_empty() else "common"
	var entry_card_id = String(entry.get("entry_id", "")) if not entry.is_empty() else ""
	var roster = _team_deck(team)
	var card_id = _animal_camp_card_for_target_rarity(roster, target_rarity, roll_seed, team) if required_kind == CARD_KIND_ANIMAL else _deck_card_for_target_rarity(roster, target_rarity, roll_seed, required_kind)
	var resolved_rarity = target_rarity
	if card_id != "":
		resolved_rarity = String(_card_by_id(card_id).get("rarity", target_rarity))
	return {
		"card_id": card_id,
		"rarity": resolved_rarity,
		"entry_id": entry_card_id,
	}


func _can_use_config_card(card_id: String, roster: Array, required_kind: String) -> bool:
	if card_id == "":
		return false
	var card = _card_by_id(card_id)
	if card.is_empty() or (required_kind != "" and _card_kind(card) != required_kind):
		return false
	return roster.has(card_id)


func _update_battle(delta: float) -> void:
	battle_timer = maxf(0.0, battle_timer - delta)
	if battle_timer <= 0.0:
		if battle_mode == BATTLE_MODE_MULTIPLAYER:
			if multiplayer_free_for_all:
				_finish_multiplayer_free_for_all(_multiplayer_timeout_placement())
			else:
				_finish_multiplayer_battle(_multiplayer_timeout_result())
		else:
			var won = _tile_count(PLAYER) >= _tile_count(ENEMY)
			_finish_battle("胜利" if won else "失败")
		return

	income_timer -= delta
	if income_timer <= 0.0:
		income_timer = INCOME_INTERVAL
		_award_periodic_building_income()

	_update_buildings(delta)
	if game_over:
		return
	if battle_mode == BATTLE_MODE_MULTIPLAYER:
		_update_multiplayer_ai(delta)
	else:
		_update_enemy(delta)
	_update_units(delta)
	_update_effects(delta)


func _award_periodic_building_income() -> void:
	for key_value in tiles.keys():
		var key: Vector2i = key_value
		var tile_value = tiles.get(key, {})
		if typeof(tile_value) != TYPE_DICTIONARY:
			continue
		var tile: Dictionary = tile_value
		var amount = _building_income_amount(String(tile.get("building", "")))
		if amount <= 0:
			continue
		var team = int(tile.get("team", NEUTRAL))
		if battle_mode == BATTLE_MODE_MULTIPLAYER:
			if not _is_multiplayer_team_alive(team):
				continue
		elif team != PLAYER and team != ENEMY:
			continue
		_add_gold(team, amount, {
			"pos": _hex_center(key) + Vector2(0, -34),
			"unit_id": -1,
		})


func _building_income_amount(building: String) -> int:
	if building == "base":
		return BASE_INCOME
	if building == "mine":
		return MINE_INCOME
	return 0


func _update_buildings(delta: float) -> void:
	var ready_camps_by_team: Dictionary = {}
	for key in tiles.keys():
		var tile = tiles[key]
		var building = String(tile["building"])
		if building == "" or building == "mine":
			continue
		var team = int(tile["team"])
		if battle_mode == BATTLE_MODE_MULTIPLAYER and not _is_multiplayer_team_alive(team):
			continue
		tile["spawn_timer"] = float(tile.get("spawn_timer", 0.0)) - delta
		if float(tile["spawn_timer"]) <= 0.0:
			if building == "tower" or building == "base":
				tile["spawn_timer"] = _building_delay(building, team, String(tile.get("site_card", "")))
				_tower_attack(key, team)
			elif building == "barracks" or building == "hall":
				if not ready_camps_by_team.has(team):
					ready_camps_by_team[team] = []
				(ready_camps_by_team[team] as Array).append(key)
		# Dictionary timer edits are already in-place. Attack callbacks may replace
		# tiles[key] with destroyed/captured state; never restore this stale tile.
	_spawn_ready_camps(ready_camps_by_team)


func _spawn_ready_camps(ready_camps_by_team: Dictionary) -> void:
	var team_keys = ready_camps_by_team.keys()
	team_keys.sort()
	for raw_team in team_keys:
		var team = int(raw_team)
		var raw_ready_keys = ready_camps_by_team.get(team, [])
		if typeof(raw_ready_keys) != TYPE_ARRAY:
			continue
		var ready_keys: Array = (raw_ready_keys as Array).duplicate()
		ready_keys.sort_custom(Callable(self, "_is_ready_camp_key_before"))
		for raw_key in ready_keys:
			if not _can_spawn_multiplayer_unit(team):
				break
			var key: Vector2i = raw_key
			if not tiles.has(key):
				continue
			var tile: Dictionary = tiles[key]
			var building = String(tile.get("building", ""))
			if building != "barracks" and building != "hall":
				continue
			if float(tile.get("spawn_timer", 0.0)) > 0.0:
				continue
			var spawn_card_id = _spawn_card_for_tile(tile, team)
			if spawn_card_id == "":
				continue
			var units_before = _multiplayer_alive_unit_count(team)
			_spawn_unit(team, key, spawn_card_id)
			if _multiplayer_alive_unit_count(team) <= units_before:
				continue
			tile = tiles[key]
			tile["spawn_timer"] = _building_delay(building, team, spawn_card_id)
			tiles[key] = tile


func _is_ready_camp_key_before(a: Vector2i, b: Vector2i) -> bool:
	var a_tile: Dictionary = tiles.get(a, {})
	var b_tile: Dictionary = tiles.get(b, {})
	var a_attack = _ready_camp_attack(a_tile)
	var b_attack = _ready_camp_attack(b_tile)
	if not is_equal_approx(a_attack, b_attack):
		return a_attack > b_attack
	var a_wait = float(a_tile.get("spawn_timer", 0.0))
	var b_wait = float(b_tile.get("spawn_timer", 0.0))
	if not is_equal_approx(a_wait, b_wait):
		return a_wait < b_wait
	if a.x != b.x:
		return a.x < b.x
	return a.y < b.y


func _ready_camp_attack(tile: Dictionary) -> float:
	if String(tile.get("building", "")) not in ["barracks", "hall"]:
		return 0.0
	var team = int(tile.get("team", NEUTRAL))
	var card_id = _spawn_card_for_tile(tile, team)
	var card = _card_by_id(card_id)
	if card.is_empty():
		return 0.0
	return float(_card_stats_for_team(card, team).get("attack", 0.0))


func _update_enemy(delta: float) -> void:
	enemy_timer -= delta
	if enemy_timer > 0.0:
		return
	enemy_timer = ENEMY_UNLOCK_INTERVAL
	var best_key = Vector2i(-99, -99)
	var best_score = INF
	var target_key = _battle_base_key(PLAYER)
	var target_pos = _hex_center(target_key) if tiles.has(target_key) else Vector2.ZERO
	for key in tiles.keys():
		var cost = _unlock_cost(key, ENEMY)
		if not _can_unlock(key, ENEMY) or cost <= 0 or cost > enemy_gold:
			continue
		var score = _hex_center(key).distance_to(target_pos) + float(cost) * 0.08
		if score < best_score:
			best_score = score
			best_key = key
	if best_key.x == -99:
		return
	var tile = tiles[best_key]
	var cost = _unlock_cost(best_key, ENEMY)
	if not _spend_team_gold(ENEMY, cost):
		return
	var was_direct_tower = String(tile.get("site", "")) == "tower"
	_apply_unlock(best_key, ENEMY, _enemy_deck_card(0))
	_record_tower_purchase_if_built(best_key, ENEMY, was_direct_tower)


func _update_multiplayer_ai(delta: float) -> void:
	for team in _active_multiplayer_teams():
		if room_human_teams.has(team) or not _is_multiplayer_team_alive(team):
			continue
		var timer = float(multiplayer_ai_timers.get(team, ENEMY_FIRST_UNLOCK_DELAY)) - delta
		if timer > 0.0:
			multiplayer_ai_timers[team] = timer
			continue
		multiplayer_ai_timers[team] = MULTIPLAYER_AI_UNLOCK_INTERVAL
		var best_key = MultiplayerRules.INVALID_KEY
		var best_score = INF
		var target_key = _nearest_alive_enemy_base(team)
		var own_base_key = _multiplayer_base_key(team)
		var target_pos = _hex_center(target_key) if tiles.has(target_key) else _hex_center(own_base_key)
		for key in tiles.keys():
			var cost = _unlock_cost(key, team)
			if cost <= 0 or cost > _gold_for_team(team) or not _can_unlock(key, team):
				continue
			var score = _hex_center(key).distance_to(target_pos) + float(cost) * 0.08
			if score < best_score:
				best_score = score
				best_key = key
		if best_key == MultiplayerRules.INVALID_KEY:
			continue
		var cost = _unlock_cost(best_key, team)
		if _spend_team_gold(team, cost):
			var was_direct_tower = String(tiles[best_key].get("site", "")) == "tower"
			_apply_unlock(best_key, team, _team_deck_card(team, 0))
			_record_tower_purchase_if_built(best_key, team, was_direct_tower)


func _can_spawn_multiplayer_unit(team: int) -> bool:
	return _multiplayer_alive_unit_count(team) < _animal_cap_per_living_faction()


func _animal_cap_per_living_faction() -> int:
	return maxi(1, floori(float(BATTLE_TOTAL_ANIMAL_CAP) / float(_living_battle_faction_count())))


func _living_battle_faction_count() -> int:
	if battle_mode == BATTLE_MODE_MULTIPLAYER:
		return maxi(1, _multiplayer_alive_count())
	return 2


func _multiplayer_alive_unit_count(team: int) -> int:
	var count = 0
	for unit in units:
		if int(unit.get("team", NEUTRAL)) == team and float(unit.get("hp", 0.0)) > 0.0:
			count += 1
	return count


func _camp_spawn_state(tile: Dictionary) -> String:
	var building = String(tile.get("building", ""))
	if building != "barracks" and building != "hall":
		return "not_camp"
	if float(tile.get("spawn_timer", 0.0)) > 0.0:
		return "charging"
	if not _can_spawn_multiplayer_unit(int(tile.get("team", NEUTRAL))):
		return "population_full"
	return "ready"


func _nearest_alive_enemy_base(team: int) -> Vector2i:
	var source_key = _multiplayer_base_key(team)
	if source_key == MultiplayerRules.INVALID_KEY:
		return MultiplayerRules.INVALID_KEY
	var source_pos = MultiplayerRules.hex_center(source_key, Vector2.ZERO, HEX_SIZE)
	var best_key = MultiplayerRules.INVALID_KEY
	var best_distance = INF
	for other_team in _active_multiplayer_teams():
		if _are_allies(other_team, team) or not _is_multiplayer_team_alive(other_team):
			continue
		var candidate = _multiplayer_base_key(other_team)
		if candidate == MultiplayerRules.INVALID_KEY:
			continue
		var distance = source_pos.distance_to(MultiplayerRules.hex_center(candidate, Vector2.ZERO, HEX_SIZE))
		if distance < best_distance:
			best_distance = distance
			best_key = candidate
	return best_key


func _update_units(delta: float) -> void:
	_refresh_unit_skill_state(delta)
	_refresh_combat_building_keys()
	_refresh_unit_index_cache()
	for i in range(units.size()):
		if game_over:
			break
		var unit = units[i]
		UnitMotionFeedback.begin_frame(unit, delta)
		units[i] = unit
		if float(unit["hp"]) <= 0.0:
			continue
		var previous_tile = unit.get("tile", _tile_at_world(Vector2(unit["pos"])))
		unit["tile"] = previous_tile
		unit = _ensure_unit_navigation_target(unit)
		units[i] = unit
		if float(unit.get("stun_timer", 0.0)) <= 0 and animal_skills.tick_motion(i, delta):
			continue
		if float(unit.get("stun_timer", 0.0)) > 0.0:
			units[i] = unit
			continue
		var attack_target = _locked_unit_attack_target(unit)
		if attack_target.is_empty():
			unit = _clear_unit_attack_target(unit)
			attack_target = _nearest_attack_target_in_range(unit)
			if not attack_target.is_empty():
				unit = _lock_unit_attack_target(unit, attack_target)
		unit["cooldown"] = maxf(0.0, float(unit.get("cooldown", 0.0)) - delta)
		units[i] = unit
		var attacked = false
		if not attack_target.is_empty():
			var attack_distance = Vector2(unit["pos"]).distance_to(Vector2(attack_target["pos"]))
			if attack_distance <= float(unit["range"]):
				attacked = true
				if float(unit["cooldown"]) <= 0.0:
					_unit_attack_target(i, attack_target, attack_distance)
					if i >= units.size():
						continue
					unit = units[i]
					unit["cooldown"] = _unit_attack_cooldown(unit)
		if not attacked:
			unit = units[i]
			var movement_target: Dictionary = attack_target if bool(unit.get("attack_target_chase", false)) else _unit_navigation_target(unit)
			if not movement_target.is_empty():
				var movement_pos = Vector2(movement_target["pos"])
				if animal_skills.profile(unit).has("charge"):
					continue
				if animal_skills.begin_jump(i, movement_pos):
					continue
				if Vector2(unit["pos"]).distance_to(movement_pos) > 1.0:
					unit = _move_unit_toward_target(unit, movement_target, movement_pos, delta)
		var current_tile = _tile_at_world(Vector2(unit["pos"]))
		if current_tile != previous_tile:
			_try_paint_crossed_tile(previous_tile, int(unit["team"]), i)
			if i < units.size():
				unit = units[i]
			unit["tile"] = current_tile
		units[i] = unit
	var alive = []
	for unit in units:
		if float(unit["hp"]) > 0.0:
			alive.append(unit)
	units = alive
	_refresh_unit_index_cache()
	_clear_selected_unit_if_invalid()


func _move_unit_toward_target(unit: Dictionary, target: Dictionary, target_pos: Vector2, delta: float) -> Dictionary:
	var unit_pos = Vector2(unit.get("pos", Vector2.ZERO))
	var speed = maxf(0.0, float(unit.get("speed", 0.0)))
	if bool(unit.get("flying", false)):
		var flying_direction = unit_pos.direction_to(target_pos)
		unit["pos"] = unit_pos.move_toward(target_pos, speed * delta)
		if flying_direction != Vector2.ZERO:
			UnitMotionFeedback.mark_moving(unit, flying_direction, delta)
		return unit

	var current_tile: Vector2i = unit.get("tile", MultiplayerRules.INVALID_KEY)
	if not tiles.has(current_tile):
		current_tile = _tile_at_world(unit_pos)
	var target_tile: Vector2i = target.get("tile", _tile_at_world(target_pos))
	if not tiles.has(current_tile) or not tiles.has(target_tile):
		return unit
	if current_tile == target_tile:
		var local_direction = unit_pos.direction_to(target_pos)
		var local_pos = unit_pos.move_toward(target_pos, speed * delta)
		if tiles.has(_tile_at_world(local_pos)):
			unit["pos"] = local_pos
			if local_direction != Vector2.ZERO:
				UnitMotionFeedback.mark_moving(unit, local_direction, delta)
		return unit

	var path: PackedVector2Array = unit.get("ground_path", PackedVector2Array())
	var path_index = int(unit.get("ground_path_index", 0))
	var path_target: Vector2i = unit.get("ground_path_target", MultiplayerRules.INVALID_KEY)
	if path_target != target_tile or path.is_empty() or path_index >= path.size():
		path = _ground_path_between(current_tile, target_tile)
		path_index = 0
		# AStar paths include the current hex center as their first waypoint.  On a
		# retarget the unit may already be partway across that hex, so skip that
		# synthetic starting point rather than visibly walking backward to it.
		if path.size() > 1 and Vector2(path[0]).distance_to(_hex_center(current_tile)) <= 0.5:
			path_index = 1
		path_target = target_tile
	if path.is_empty():
		return unit

	var remaining = speed * delta
	var last_direction = Vector2.ZERO
	while remaining > 0.0 and path_index < path.size():
		var waypoint = Vector2(path[path_index])
		var waypoint_distance = unit_pos.distance_to(waypoint)
		if waypoint_distance <= 0.5:
			unit_pos = waypoint
			path_index += 1
			continue
		last_direction = unit_pos.direction_to(waypoint)
		var step = minf(remaining, waypoint_distance)
		unit_pos += last_direction * step
		remaining -= step
		if step >= waypoint_distance - 0.01:
			unit_pos = waypoint
			path_index += 1
		else:
			break
	unit["pos"] = unit_pos
	unit["ground_path"] = path
	unit["ground_path_index"] = path_index
	unit["ground_path_target"] = path_target
	if last_direction != Vector2.ZERO:
		UnitMotionFeedback.mark_moving(unit, last_direction, delta)
	return unit


func _try_paint_crossed_tile(key: Vector2i, team: int, unit_index: int = -1) -> bool:
	if not tiles.has(key):
		return false
	var tile = tiles[key]
	var visual_owner = BoardRules.visual_owner(tile)
	if battle_mode == BATTLE_MODE_MULTIPLAYER:
		if _are_allies(visual_owner, team):
			return false
	else:
		var opponent = ENEMY if team == PLAYER else PLAYER
		if visual_owner != opponent:
			return false
	if String(tile.get("building", "")) != "":
		return false
	if _has_enemy_unit_on_tile(key, team):
		return false
	tiles[key] = BoardRules.with_soft_occupation(tile, team)
	_pulse(_hex_center(key), _team_color(team))
	_play_world_sfx("territory_capture", _hex_center(key), team, -5.0, 0.92)
	if unit_index >= 0:
		_apply_unit_capture_skill(unit_index, key)
	return true


func _has_enemy_unit_on_tile(key: Vector2i, team: int) -> bool:
	for unit in units:
		if _are_allies(int(unit.get("team", NEUTRAL)), team) or float(unit.get("hp", 0.0)) <= 0.0:
			continue
		var unit_key = unit.get("tile", _tile_at_world(Vector2(unit["pos"])))
		if unit_key == key:
			return true
	return false


func _update_effects(delta: float) -> void:
	var kept = []
	for effect in effects:
		if effect.has("visual_id"):
			effect["visual_elapsed"] = float(effect.get("visual_elapsed", 0.0)) + delta
		effect["time"] = float(effect["time"]) - delta
		if float(effect["time"]) > 0.0:
			kept.append(effect)
	effects = kept


func _merge_online_snapshot_effects(snapshot_effects: Array) -> void:
	# Short flights can finish between snapshots. Play each flight/ricochet once
	# with a local clock, retaining it across snapshots instead of teleporting it.
	if online_projectile_visual_match != online_match_id:
		online_projectile_visual_match = online_match_id
		online_projectile_visual_seen.clear()
		online_projectile_visual_highest = 0
		effects = effects.filter(func(e): return not e.has("visual_id"))
	var merged = effects.filter(func(e): return e.has("visual_id") and float(e.get("time", 0)) > 0)
	var highest_before = online_projectile_visual_highest
	var packet_ids = {}
	for incoming in snapshot_effects:
		if not incoming.has("visual_id"):
			merged.append(incoming.duplicate(true))
			continue
		var visual_key = "%s:%s" % [online_match_id, str(incoming.visual_id)]
		var numeric_id = typeof(incoming.visual_id) in [TYPE_INT, TYPE_FLOAT]
		if packet_ids.has(visual_key) or (numeric_id and int(incoming.visual_id) <= highest_before) or online_projectile_visual_seen.has(visual_key):
			continue
		packet_ids[visual_key] = true
		if numeric_id:
			# Authority IDs increase monotonically: one watermark, not an ever-
			# growing history for long high-unit-count battles.
			online_projectile_visual_highest = maxi(online_projectile_visual_highest, int(incoming.visual_id))
			projectile_visual_serial = maxi(projectile_visual_serial, int(incoming.visual_id))
		else:
			online_projectile_visual_seen[visual_key] = true
		var visual = incoming.duplicate(true)
		visual["visual_elapsed"] = 0.0
		visual["time"] = float(visual.get("flight_duration", PROJECTILE_TIME)) + 0.14
		merged.append(visual)
	effects = merged


func _trigger_unit_motion(index: int, kind: String, direction: Vector2 = Vector2.ZERO) -> void:
	if index < 0 or index >= units.size():
		return
	var unit = units[index]
	if kind == UnitMotionFeedback.KIND_ATTACK:
		var jumping = (unit.get("animal_profile", {}) as Dictionary).has("jump")
		unit["contact_lunge"] = clampf(direction.length() - sqrt(3.0) * HEX_SIZE * 0.65 - 8.0, 0.0, 28.0) if jumping and not bool(unit.get("is_ranged", false)) else 0.0
	UnitMotionFeedback.trigger(unit, kind, direction)
	units[index] = unit


func _play_world_sfx(event_id: String, world_pos: Vector2, team: int = NEUTRAL, volume_offset_db: float = 0.0, pitch_override: float = -1.0) -> bool:
	if not _is_world_pos_visible(world_pos, 140.0):
		return false
	var adjusted_volume = volume_offset_db
	var local_team = _local_control_team()
	if team != NEUTRAL and not _are_allies(team, local_team):
		if event_id in ["unit_spawn", "unit_attack", "ranged_attack", "tower_attack", "stat_gain", "power_up"]:
			return false
		adjusted_volume -= 3.0
	elif team != NEUTRAL and team != local_team:
		adjusted_volume -= 2.0
	return GameAudio.play_sfx(event_id, adjusted_volume, pitch_override)


func _unit_hit_direction(index: int, source_index: int, _source_team: int) -> Vector2:
	if index < 0 or index >= units.size():
		return Vector2.RIGHT
	var target_pos = Vector2(units[index].get("pos", Vector2.ZERO))
	if source_index >= 0 and source_index < units.size() and source_index != index:
		var from_source = target_pos - Vector2(units[source_index].get("pos", target_pos))
		if from_source.length_squared() > 0.0001:
			return from_source.normalized()
	var last_direction = Vector2(units[index].get("motion_move_direction", units[index].get("motion_direction", Vector2.ZERO)))
	if last_direction.length_squared() > 0.0001:
		return -last_direction.normalized()
	var target_team = int(units[index].get("team", NEUTRAL))
	return _unit_motion_fallback_direction(target_team)


func _unit_motion_fallback_direction(team: int) -> Vector2:
	var faces_down = team == PLAYER
	if battle_mode == BATTLE_MODE_MULTIPLAYER:
		faces_down = team >= 1 and team <= 3
	return Vector2(0.35, 1.0 if faces_down else -1.0).normalized()


func _queue_unit_death_snapshot(dead: Dictionary, source_index: int = -1, source_team: int = NEUTRAL) -> void:
	var card_id = String(dead.get("card", ""))
	if card_id == "":
		return
	var direction = Vector2.ZERO
	if source_index >= 0 and source_index < units.size():
		direction = Vector2(dead.get("pos", Vector2.ZERO)) - Vector2(units[source_index].get("pos", Vector2.ZERO))
	if direction.length_squared() <= 0.0001:
		var dead_team = int(dead.get("team", NEUTRAL))
		direction = _unit_motion_fallback_direction(dead_team)
		if source_team == NEUTRAL:
			direction.x *= -1.0
	direction = direction.normalized()
	effects.append({
		"kind": UnitMotionFeedback.KIND_DEATH,
		"unit_id": int(dead.get("id", -1)),
		"card_id": card_id,
		"team": int(dead.get("team", NEUTRAL)),
		"pos": Vector2(dead.get("pos", Vector2.ZERO)),
		"tile": dead.get("tile", Vector2i(-99, -99)),
		"direction": direction,
		"duration": UnitMotionFeedback.DEATH_DURATION,
		"time": UnitMotionFeedback.DEATH_DURATION,
	})


func _tower_attack(key: Vector2i, team: int) -> void:
	var center = _hex_center(key)
	var tile = tiles.get(key, {})
	var building = String(tile.get("building", "")) if typeof(tile) == TYPE_DICTIONARY else ""
	var damage = BASE_ATTACK_DAMAGE if building == "base" else TOWER_DAMAGE
	var attack_range = TOWER_RANGE
	var tower_card = _card_by_id(String(tile.get("site_card", ""))) if building == "tower" else {}
	if not tower_card.is_empty() and _card_kind(tower_card) == CARD_KIND_DEFENSE:
		var stats = _card_stats_for_team(tower_card, team)
		damage = float(stats["attack"])
		attack_range = float(stats["attack_range"])
	damage += float(tile.get("animal_attack_bonus", 0))
	if building == "tower" and DefenseTowerRules.uses_global_animal_pulse(tower_card):
		tower_target_locks.erase(key)
		_tower_global_animal_pulse(key, team, tower_card)
		return
	var target = _locked_tower_attack_target(key, team, attack_range, tower_card) if building == "tower" else {}
	if target.is_empty():
		if building == "tower":
			tower_target_locks.erase(key)
		target = _nearest_tower_attack_target(key, team, attack_range, building == "tower", tower_card)
		if building == "tower":
			_lock_tower_attack_target(key, target)
	var target_team = _tower_target_team(target)
	var primary_unit_id = _tower_target_unit_id(target)
	var kill_report: Array = []
	var attacked = false
	if String(target.get("kind", "")) == "unit":
		var target_index = int(target.get("index", -1))
		if target_index < 0 or target_index >= units.size():
			return
		_play_world_sfx("tower_attack", center, team, -3.0)
		_projectile(center, Vector2(target.get("pos", units[target_index].get("pos", center))), team, String(tile.get("site_card", "")))
		attacked = true
		_damage_unit(target_index, damage, -1, team, true, key, true, kill_report, false, true)
	elif String(target.get("kind", "")) == "building":
		var target_key: Vector2i = target.get("key", MultiplayerRules.INVALID_KEY)
		if target_key == MultiplayerRules.INVALID_KEY:
			return
		_play_world_sfx("tower_attack", center, team, -3.0)
		_projectile(center, _hex_center(target_key), team, String(tile.get("site_card", "")))
		attacked = true
		_damage_tile(target_key, team, damage)
	if not attacked or building != "tower" or tower_card.is_empty():
		return
	_tower_apply_plunder(tower_card, team, target_team, center)
	_tower_attack_extra_units(key, team, tower_card, attack_range, damage, primary_unit_id, kill_report)
	_tower_apply_kill_bounty(tower_card, team, center, kill_report)


func _locked_tower_attack_target(key: Vector2i, team: int, attack_range: float, tower_card: Dictionary = {}) -> Dictionary:
	var lock_value = tower_target_locks.get(key, {})
	if typeof(lock_value) != TYPE_DICTIONARY:
		return {}
	var lock: Dictionary = lock_value
	var center = _hex_center(key)
	match String(lock.get("kind", "")):
		"unit":
			var target_index = _unit_index_by_id(int(lock.get("unit_id", -1)))
			if target_index < 0:
				return {}
			var target_unit: Dictionary = units[target_index]
			var target_pos = Vector2(target_unit.get("pos", Vector2.ZERO))
			if not _tower_unit_target_is_valid(target_unit, team, center, attack_range, tower_card):
				return {}
			return {
				"kind": "unit",
				"index": target_index,
				"unit_id": int(target_unit.get("id", -1)),
				"team": int(target_unit.get("team", NEUTRAL)),
				"pos": target_pos,
			}
		"building":
			if DefenseTowerRules.uses_territory_range(tower_card):
				return {}
			var target_key: Vector2i = lock.get("key", MultiplayerRules.INVALID_KEY)
			if not _is_enemy_building_target_valid(target_key, team):
				return {}
			var target_pos = _hex_center(target_key)
			if center.distance_to(target_pos) > attack_range:
				return {}
			return {
				"kind": "building",
				"key": target_key,
				"team": int(tiles[target_key].get("team", NEUTRAL)),
				"pos": target_pos,
			}
	return {}


func _nearest_tower_attack_target(
	key: Vector2i,
	team: int,
	attack_range: float,
	include_buildings: bool,
	tower_card: Dictionary = {}
) -> Dictionary:
	var center = _hex_center(key)
	var best_index = -1
	var best_key = Vector2i(-99, -99)
	var best_kind = ""
	var best_distance = 999999.0
	var best_priority = 999999
	var prefer_ranged = DefenseTowerRules.prioritizes_ranged(tower_card)
	for i in range(units.size()):
		var candidate: Dictionary = units[i]
		if not _tower_unit_target_is_valid(candidate, team, center, attack_range, tower_card):
			continue
		var distance = center.distance_to(Vector2(candidate.get("pos", Vector2.ZERO)))
		var priority = 0 if not prefer_ranged or DefenseTowerRules.is_ranged_unit(candidate, HEX_SIZE) else 1
		if priority < best_priority or (priority == best_priority and distance < best_distance):
			best_priority = priority
			best_distance = distance
			best_index = i
			best_key = Vector2i(-99, -99)
			best_kind = "unit"
	if include_buildings and not DefenseTowerRules.uses_territory_range(tower_card):
		var target_keys = tiles.keys()
		if battle_mode == BATTLE_MODE_MULTIPLAYER:
			var search_radius = ceili(attack_range / (HEX_SIZE * 1.5)) + 1
			target_keys = _keys_in_hex_radius(key, search_radius)
		for target_key in target_keys:
			var target_tile = tiles[target_key]
			var target_team = int(target_tile.get("team", NEUTRAL))
			if target_team == NEUTRAL or _are_allies(target_team, team):
				continue
			if String(target_tile.get("building", "")) == "" or float(target_tile.get("hp", 0.0)) <= 0.0:
				continue
			var distance = center.distance_to(_hex_center(target_key))
			var priority = 1 if prefer_ranged else 0
			if distance <= attack_range and (priority < best_priority or (priority == best_priority and distance < best_distance)):
				best_priority = priority
				best_distance = distance
				best_index = -1
				best_key = target_key
				best_kind = "building"
	if best_kind == "unit" and best_index >= 0:
		return {
			"kind": "unit",
			"index": best_index,
			"unit_id": int(units[best_index].get("id", -1)),
			"team": int(units[best_index].get("team", NEUTRAL)),
			"pos": Vector2(units[best_index].get("pos", center)),
		}
	elif best_kind == "building" and best_key.x != -99:
		return {
			"kind": "building",
			"key": best_key,
			"team": int(tiles[best_key].get("team", NEUTRAL)),
			"pos": _hex_center(best_key),
		}
	return {}


func _tower_unit_target_is_valid(
	unit: Dictionary,
	team: int,
	center: Vector2,
	attack_range: float,
	tower_card: Dictionary
) -> bool:
	if float(unit.get("hp", 0.0)) <= 0.0 or _are_allies(int(unit.get("team", NEUTRAL)), team):
		return false
	var target_pos = Vector2(unit.get("pos", Vector2.ZERO))
	if DefenseTowerRules.uses_territory_range(tower_card):
		return _tower_unit_is_on_allied_territory(unit, team)
	return center.distance_to(target_pos) <= attack_range


func _tower_unit_is_on_allied_territory(unit: Dictionary, tower_team: int) -> bool:
	var target_key = _tile_at_world(Vector2(unit.get("pos", Vector2.ZERO)))
	if not tiles.has(target_key):
		return false
	var owner = BoardRules.visual_owner(tiles[target_key])
	return owner != NEUTRAL and _are_allies(owner, tower_team)


func _tower_target_team(target: Dictionary) -> int:
	var stored_team = int(target.get("team", NEUTRAL))
	if stored_team != NEUTRAL:
		return stored_team
	if String(target.get("kind", "")) == "unit":
		var index = int(target.get("index", -1))
		if index >= 0 and index < units.size():
			return int(units[index].get("team", NEUTRAL))
	elif String(target.get("kind", "")) == "building":
		var key: Vector2i = target.get("key", MultiplayerRules.INVALID_KEY)
		if tiles.has(key):
			return int(tiles[key].get("team", NEUTRAL))
	return NEUTRAL


func _tower_target_unit_id(target: Dictionary) -> int:
	if String(target.get("kind", "")) != "unit":
		return -1
	var stored_id = int(target.get("unit_id", -1))
	if stored_id >= 0:
		return stored_id
	var index = int(target.get("index", -1))
	if index < 0 or index >= units.size():
		return -1
	return int(units[index].get("id", -1))


func _tower_apply_plunder(tower_card: Dictionary, team: int, target_team: int, center: Vector2) -> void:
	if not DefenseTowerRules.plunders_gold(tower_card):
		return
	if target_team == NEUTRAL or _are_allies(target_team, team):
		return
	var requested = DefenseTowerRules.plunder_amount(tower_card)
	var transferred = DefenseTowerRules.transfer_amount(_gold_for_team(target_team), requested)
	if transferred <= 0 or not _spend_team_gold(target_team, transferred):
		return
	_add_gold(team, transferred, center + Vector2(0, -34))


func _tower_attack_extra_units(
	key: Vector2i,
	team: int,
	tower_card: Dictionary,
	attack_range: float,
	damage: float,
	primary_unit_id: int,
	kill_report: Array
) -> void:
	var remaining = DefenseTowerRules.extra_target_count(tower_card)
	if remaining <= 0:
		return
	var center = _hex_center(key)
	var excluded_ids = {primary_unit_id: true} if primary_unit_id >= 0 else {}
	while remaining > 0:
		var best_index = -1
		var best_distance = INF
		for index in range(units.size()):
			var candidate: Dictionary = units[index]
			var candidate_id = int(candidate.get("id", -1))
			if excluded_ids.has(candidate_id) or float(candidate.get("hp", 0.0)) <= 0.0:
				continue
			if _are_allies(int(candidate.get("team", NEUTRAL)), team):
				continue
			var candidate_pos = Vector2(candidate.get("pos", Vector2.ZERO))
			var distance = center.distance_to(candidate_pos)
			if distance <= attack_range and distance < best_distance:
				best_distance = distance
				best_index = index
		if best_index < 0:
			return
		var target_id = int(units[best_index].get("id", -1))
		excluded_ids[target_id] = true
		_projectile(center, Vector2(units[best_index].get("pos", center)), team, String(tower_card.get("id", "")))
		_damage_unit(best_index, damage, -1, team, true, key, true, kill_report, false, true)
		remaining -= 1


func _tower_apply_kill_bounty(tower_card: Dictionary, team: int, center: Vector2, kill_report: Array) -> void:
	var bounty = DefenseTowerRules.bounty_amount(tower_card)
	if bounty <= 0 or kill_report.is_empty():
		return
	_add_gold(team, bounty * kill_report.size(), center + Vector2(0, -34))


func _tower_global_animal_pulse(key: Vector2i, team: int, tower_card: Dictionary) -> void:
	var damage = DefenseTowerRules.pulse_damage(tower_card)
	if damage <= 0.0:
		return
	var snapshot_ids: Array[int] = []
	for unit_value in units:
		if typeof(unit_value) != TYPE_DICTIONARY:
			continue
		var unit: Dictionary = unit_value
		if float(unit.get("hp", 0.0)) > 0.0:
			snapshot_ids.append(int(unit.get("id", -1)))
	var center = _hex_center(key)
	_play_world_sfx("tower_attack", center, team, -2.0)
	_pulse(center, COLOR_PURPLE)
	for unit_id in snapshot_ids:
		var index = _unit_index_by_id(unit_id)
		if index < 0 or index >= units.size() or float(units[index].get("hp", 0.0)) <= 0.0:
			continue
		_damage_unit(index, damage, -1, team, true, key, true, null, true)


func _lock_tower_attack_target(key: Vector2i, target: Dictionary) -> void:
	var kind = String(target.get("kind", ""))
	if kind == "unit":
		var target_index = int(target.get("index", -1))
		if target_index >= 0 and target_index < units.size():
			tower_target_locks[key] = {
				"kind": "unit",
				"unit_id": int(units[target_index].get("id", -1)),
			}
			return
	elif kind == "building":
		var target_key: Vector2i = target.get("key", MultiplayerRules.INVALID_KEY)
		if target_key != MultiplayerRules.INVALID_KEY:
			tower_target_locks[key] = {
				"kind": "building",
				"key": target_key,
			}
			return
	tower_target_locks.erase(key)


func _damage_unit(
	index: int,
	damage: float,
	source_index: int = -1,
	source_team: int = NEUTRAL,
	trigger_reactive: bool = true,
	source_key: Vector2i = MultiplayerRules.INVALID_KEY,
	trigger_retaliation: bool = true,
	kill_report: Variant = null,
	allow_friendly_fire: bool = false,
	is_attack: bool = false
) -> bool:
	if index < 0 or index >= units.size():
		return false
	var unit = units[index]
	if float(unit.get("hp", 0.0)) <= 0.0:
		return false
	if not allow_friendly_fire and source_team != NEUTRAL and _are_allies(int(unit.get("team", NEUTRAL)), source_team):
		return false
	if is_attack and randf() < float(animal_skills.profile(unit).get("dodge", 0)):
		unit["dodge_time"] = 0.3
		animal_skills.feedback(Vector2(unit.pos), "miss", false)
		return false
	if trigger_reactive:
		var guardian_index = _damage_guardian_index(index, source_team)
		if guardian_index >= 0:
			_pulse(Vector2(units[index]["pos"]), COLOR_BLUE)
			_damage_unit(guardian_index, damage, source_index, source_team, false, source_key, true, kill_report, allow_friendly_fire)
			return false
	var final_damage = animal_skills.incoming(index, damage, source_index, source_key) if unit.has("animal_profile") else _incoming_unit_damage(index, damage)
	var impact_damage = final_damage
	var absorbed_damage = 0.0
	var shield = float(unit.get("shield", 0.0))
	if shield > 0.0 and final_damage > 0.0:
		var absorbed = minf(shield, final_damage)
		absorbed_damage = absorbed
		shield -= absorbed
		final_damage -= absorbed
		unit["shield"] = shield
	unit["hp"] = float(unit["hp"]) - final_damage
	units[index] = unit
	if impact_damage > 0.0:
		_trigger_unit_motion(index, UnitMotionFeedback.KIND_HIT, _unit_hit_direction(index, source_index, source_team))
		_play_world_sfx("shield_hit" if absorbed_damage > 0.0 else "unit_hit", Vector2(units[index]["pos"]), int(units[index].get("team", NEUTRAL)), -5.0)
	_pulse(Vector2(units[index]["pos"]), COLOR_YELLOW)
	if trigger_retaliation and final_damage > 0.0 and float(units[index]["hp"]) > 0.0:
		_lock_retaliation_target(index, source_index, source_team, source_key)
	if trigger_reactive and final_damage > 0.0:
		if unit.has("animal_profile"):
			animal_skills.on_damage(index, source_index, source_key)
		elif float(units[index]["hp"]) > 0.0:
			_apply_unit_damage_skill(index, source_index, source_team)
	if float(units[index]["hp"]) <= 0.0 and not bool(units[index].get("death_handled", false)):
		units[index]["death_handled"] = true
		if typeof(kill_report) == TYPE_ARRAY:
			(kill_report as Array).append(int(units[index].get("id", -1)))
		_handle_unit_death(index, source_index, source_team)
		return true
	return false


func _lock_retaliation_target(
	unit_index: int,
	source_index: int,
	source_team: int,
	source_key: Vector2i = MultiplayerRules.INVALID_KEY
) -> void:
	if unit_index < 0 or unit_index >= units.size() or source_team == NEUTRAL:
		return
	var unit: Dictionary = units[unit_index]
	if float(unit.get("hp", 0.0)) <= 0.0 or _are_allies(int(unit.get("team", NEUTRAL)), source_team):
		return
	var unit_pos = Vector2(unit.get("pos", Vector2.ZERO))
	var current_target = _locked_unit_attack_target(unit)
	# A target in range means combat, including the wait between attacks.
	if not current_target.is_empty() and unit_pos.distance_to(Vector2(current_target["pos"])) <= float(unit.get("range", 0.0)):
		return
	if current_target.is_empty():
		current_target = _unit_navigation_target(unit)
	var target: Dictionary = {}
	if source_index >= 0 and source_index < units.size() and source_index != unit_index:
		var source_unit: Dictionary = units[source_index]
		if float(source_unit.get("hp", 0.0)) > 0.0 and not _are_allies(int(unit.get("team", NEUTRAL)), int(source_unit.get("team", NEUTRAL))):
			var source_pos = Vector2(source_unit.get("pos", Vector2.ZERO))
			target = {
				"kind": "unit",
				"index": source_index,
				"pos": source_pos,
				"tile": source_unit.get("tile", _tile_at_world(source_pos)),
			}
	elif source_key != MultiplayerRules.INVALID_KEY and _is_enemy_building_target_valid(source_key, int(unit.get("team", NEUTRAL))):
		target = {
			"kind": "building",
			"key": source_key,
			"pos": _hex_center(source_key),
			"tile": source_key,
		}
	if target.is_empty():
		return
	if not current_target.is_empty():
		var distance_advantage = unit_pos.distance_to(Vector2(current_target["pos"])) - unit_pos.distance_to(Vector2(target["pos"]))
		# One map cell is the center-to-center step between adjacent hexes.
		var one_cell = sqrt(3.0) * HEX_SIZE
		if distance_advantage <= one_cell or is_equal_approx(distance_advantage, one_cell):
			return
	units[unit_index] = _lock_unit_attack_target(unit, target, true)


func _damage_tile(key: Vector2i, attacker: int, damage: float) -> bool:
	if not tiles.has(key):
		return false
	var tile = tiles[key]
	if _are_allies(int(tile["team"]), attacker):
		return false
	if String(tile["building"]) == "":
		return false
	tile["hp"] = float(tile["hp"]) - damage
	if float(tile["hp"]) <= 0.0:
		tower_target_locks.erase(key)
		_play_world_sfx("building_break", _hex_center(key), attacker, -2.0)
		if String(tile["building"]) == "base":
			var base_result_audio_played = false
			if battle_mode == BATTLE_MODE_MULTIPLAYER:
				var original_team = _original_multiplayer_base_team(key)
				base_result_audio_played = _play_base_destroy_result_audio(original_team, attacker)
				tiles[key] = BoardRules.as_captured_base(tile, attacker)
				_pulse(_hex_center(key), _team_color(attacker))
				if original_team != NEUTRAL and _is_multiplayer_team_alive(original_team):
					_eliminate_multiplayer_team(original_team, attacker, key, base_result_audio_played)
			else:
				var defeated_team = int(tile.get("team", NEUTRAL))
				base_result_audio_played = _play_base_destroy_result_audio(defeated_team, attacker)
				tiles[key] = BoardRules.as_captured_base(tile, attacker)
				_clear_eliminated_team_units(defeated_team, attacker)
				_transfer_eliminated_territory(defeated_team, attacker, key)
				_pulse(_hex_center(key), _team_color(attacker))
				_finish_battle("胜利" if attacker == PLAYER else "失败", not base_result_audio_played)
			return true
		tiles[key] = BoardRules.as_destroyed_building(tile, attacker)
		_pulse(_hex_center(key), _team_color(attacker))
		return true
	tiles[key] = tile
	return false


func _spawn_unit(team: int, key: Vector2i, card_id: String, is_extra: bool = false, extra_index: int = 0, spawn_context: Dictionary = {}) -> void:
	if not _can_spawn_multiplayer_unit(team):
		return
	if card_id == "":
		card_id = _team_deck_card(team, 0)
	var card = _card_by_id(card_id)
	if card.is_empty():
		card = _card_by_id(_team_deck_card(team, 0))
	var stats = _card_stats_for_team(card, team)
	var base_pos = _hex_center(key)
	var spawn_pos = base_pos
	if is_extra:
		var angle = float(extra_index) * TAU / 6.0
		spawn_pos += Vector2(cos(angle), sin(angle)) * 12.0
	var skill_cooldown = _card_skill_cooldown(card)
	var skill_timer = randf_range(0.35, maxf(0.45, skill_cooldown)) if _card_uses_interval_skill(card) else 0.0
	var navigation_target = _nearest_enemy_building_target(spawn_pos, team)
	var skill_triggers_enabled = bool(spawn_context.get("skill_triggers_enabled", true))
	var death_summon_lineage: Array = []
	var raw_lineage = spawn_context.get("death_summon_lineage", [])
	if typeof(raw_lineage) == TYPE_ARRAY:
		death_summon_lineage = (raw_lineage as Array).duplicate()
	units.append({
		"id": next_unit_id,
		"team": team,
		"card": String(card.get("id", card_id)),
		"animal_profile": AnimalSkillRules.compile_text(String(card.get("skill_text", ""))),
		"skill_trigger": String(card.get("skill_trigger", "")),
		"skill_effect": String(card.get("skill_effect", "")),
		"skill_power": float(card.get("skill_power", 0.0)),
		"skill_cooldown_sec": float(card.get("skill_cooldown_sec", 0.0)),
		"skill_chance": float(card.get("skill_chance", 1.0)),
		"skill_target": String(card.get("skill_target", "self")),
		"skill_triggers_enabled": skill_triggers_enabled,
		"spawn_origin": String(spawn_context.get("spawn_origin", "ordinary")),
		"death_summon_lineage": death_summon_lineage,
		"pos": spawn_pos,
		"hp": float(stats["max_hp"]),
		"max_hp": float(stats["max_hp"]),
		"base_max_hp": float(stats["max_hp"]),
		"attack": float(stats["attack"]),
		"base_attack": float(stats["attack"]),
		"attack_bonus": 0.0,
		"speed": float(stats["move_speed"]),
		"base_speed": float(stats["move_speed"]),
		"speed_bonus": 0.0,
		"range": float(stats["attack_range"]),
		"base_range": float(stats["attack_range"]),
		"base_card_range": float(card.get("base_attack_range", 0.0)),
		"is_ranged": CardRules.is_ranged_animal(card),
		"shield": 0.0,
		"stun_timer": 0.0,
		"slow_timer": 0.0,
		"poison_timer": 0.0,
		"poison_tick_timer": 0.0,
		"poison_source_index": -1,
		"poison_source_team": NEUTRAL,
		"haste_timer": 0.0,
		"skill_timer": skill_timer,
		"cooldown": 0.0 if _card_has_priority_attack_text(card) else randf_range(0.08, 0.55),
		"tile": key,
		"flying": _card_is_flying(card),
		"navigation_target_kind": String(navigation_target.get("kind", "")),
		"navigation_target_unit_id": int(navigation_target.get("unit_id", -1)),
		"navigation_target_key": navigation_target.get("key", MultiplayerRules.INVALID_KEY),
		"attack_target_kind": "",
		"attack_target_unit_id": -1,
		"attack_target_key": MultiplayerRules.INVALID_KEY,
		"ground_path": PackedVector2Array(),
		"ground_path_index": 0,
		"ground_path_target": MultiplayerRules.INVALID_KEY,
	})
	var spawned_index = units.size() - 1
	next_unit_id += 1
	if skill_triggers_enabled:
		_apply_unit_spawn_skill(spawned_index)
	else:
		# Suppressing a recipient's own skill does not make it immune to allies.
		animal_skills.refresh_auras()
	_pulse(base_pos, Color(0.75, 0.95, 1.0))
	_play_world_sfx("unit_spawn", spawn_pos, team, -7.0 if is_extra else 0.0)
	if not is_extra and skill_triggers_enabled:
		var extra_context = spawn_context.duplicate(true)
		extra_context["spawn_origin"] = "birth_extra"
		for n in range(_card_extra_spawn_count(card)):
			_spawn_unit(team, key, String(card.get("id", card_id)), true, n + 1, extra_context)


func _ensure_unit_navigation_target(unit: Dictionary) -> Dictionary:
	if not _locked_unit_navigation_target(unit).is_empty():
		return unit
	var target = _nearest_enemy_building_target(
		Vector2(unit.get("pos", Vector2.ZERO)),
		int(unit.get("team", NEUTRAL))
	)
	unit["navigation_target_kind"] = String(target.get("kind", ""))
	unit["navigation_target_unit_id"] = int(target.get("unit_id", -1))
	unit["navigation_target_key"] = target.get("key", MultiplayerRules.INVALID_KEY)
	unit["ground_path"] = PackedVector2Array()
	unit["ground_path_index"] = 0
	unit["ground_path_target"] = MultiplayerRules.INVALID_KEY
	return unit


func _unit_navigation_target(unit: Dictionary) -> Dictionary:
	return _locked_unit_navigation_target(unit)


func _locked_unit_navigation_target(unit: Dictionary) -> Dictionary:
	var team = int(unit.get("team", NEUTRAL))
	if String(unit.get("navigation_target_kind", "")) == "building":
		var key: Vector2i = unit.get("navigation_target_key", MultiplayerRules.INVALID_KEY)
		if not _is_enemy_building_target_valid(key, team):
			return {}
		return {
			"kind": "building",
			"key": key,
			"pos": _hex_center(key),
			"tile": key,
		}
	# Compatibility for saves and tests created before navigation_target_kind existed.
	var legacy_key: Vector2i = unit.get("navigation_target_key", MultiplayerRules.INVALID_KEY)
	if _is_enemy_building_target_valid(legacy_key, team):
		return {
			"kind": "building",
			"key": legacy_key,
			"pos": _hex_center(legacy_key),
			"tile": legacy_key,
		}
	return {}


func _nearest_enemy_building_target(pos: Vector2, team: int) -> Dictionary:
	var best = {}
	var best_distance = INF
	for key_value in tiles.keys():
		var key: Vector2i = key_value
		if not _is_enemy_building_target_valid(key, team):
			continue
		var target_pos = _hex_center(key)
		var distance = pos.distance_to(target_pos)
		if distance < best_distance:
			best_distance = distance
			best = {
				"kind": "building",
				"key": key,
				"pos": target_pos,
				"tile": key,
			}
	return best


func _is_enemy_building_target_valid(key: Vector2i, team: int) -> bool:
	if key == MultiplayerRules.INVALID_KEY or not tiles.has(key):
		return false
	var tile: Dictionary = tiles[key]
	return (
		String(tile.get("building", "")) != ""
		and float(tile.get("hp", 0.0)) > 0.0
		and not _are_allies(int(tile.get("team", NEUTRAL)), team)
	)


func _locked_unit_attack_target(unit: Dictionary) -> Dictionary:
	var team = int(unit.get("team", NEUTRAL))
	var unit_pos = Vector2(unit.get("pos", Vector2.ZERO))
	var attack_range = maxf(0.0, float(unit.get("range", 0.0)))
	var chase_until_first_attack = bool(unit.get("attack_target_chase", false))
	match String(unit.get("attack_target_kind", "")):
		"unit":
			var target_index = _unit_index_by_id(int(unit.get("attack_target_unit_id", -1)))
			if target_index < 0:
				return {}
			var target_unit: Dictionary = units[target_index]
			if float(target_unit.get("hp", 0.0)) <= 0.0 or _are_allies(int(target_unit.get("team", NEUTRAL)), team):
				return {}
			var target_pos = Vector2(target_unit.get("pos", Vector2.ZERO))
			if not chase_until_first_attack and unit_pos.distance_to(target_pos) > attack_range:
				return {}
			return {
				"kind": "unit",
				"index": target_index,
				"pos": target_pos,
				"tile": target_unit.get("tile", _tile_at_world(target_pos)),
			}
		"building":
			var key: Vector2i = unit.get("attack_target_key", MultiplayerRules.INVALID_KEY)
			if not _is_enemy_building_target_valid(key, team):
				return {}
			var target_pos = _hex_center(key)
			if not chase_until_first_attack and unit_pos.distance_to(target_pos) > attack_range:
				return {}
			return {
				"kind": "building",
				"key": key,
				"pos": target_pos,
				"tile": key,
			}
	return {}


func _nearest_attack_target_in_range(unit: Dictionary) -> Dictionary:
	var pos = Vector2(unit.get("pos", Vector2.ZERO))
	var team = int(unit.get("team", NEUTRAL))
	var self_id = int(unit.get("id", -1))
	var attack_range = maxf(0.0, float(unit.get("range", 0.0)))
	var best = {}
	var best_score = INF
	for i in range(units.size()):
		var candidate: Dictionary = units[i]
		if int(candidate.get("id", -1)) == self_id or float(candidate.get("hp", 0.0)) <= 0.0:
			continue
		if _are_allies(int(candidate.get("team", NEUTRAL)), team):
			continue
		var candidate_pos = Vector2(candidate.get("pos", Vector2.ZERO))
		var distance = pos.distance_to(candidate_pos)
		if distance > attack_range:
			continue
		var target = {
			"kind": "unit",
			"index": i,
			"pos": candidate_pos,
			"tile": candidate.get("tile", _tile_at_world(candidate_pos)),
		}
		var score = distance + _target_preference_adjustment(self_id, target)
		if score < best_score:
			best_score = score
			best = target
	for key_value in tiles.keys():
		var key: Vector2i = key_value
		if not _is_enemy_building_target_valid(key, team):
			continue
		var candidate_pos = _hex_center(key)
		var distance = pos.distance_to(candidate_pos)
		if distance > attack_range:
			continue
		var target = {
			"kind": "building",
			"key": key,
			"pos": candidate_pos,
			"tile": key,
		}
		var score = distance + _target_preference_adjustment(self_id, target)
		if score < best_score:
			best_score = score
			best = target
	return best


func _lock_unit_attack_target(unit: Dictionary, target: Dictionary, chase_until_first_attack: bool = false) -> Dictionary:
	var kind = String(target.get("kind", ""))
	unit["attack_target_kind"] = kind
	unit["attack_target_unit_id"] = -1
	unit["attack_target_key"] = MultiplayerRules.INVALID_KEY
	unit["attack_target_chase"] = chase_until_first_attack and not kind.is_empty()
	if kind == "unit":
		var index = int(target.get("index", -1))
		if index >= 0 and index < units.size():
			unit["attack_target_unit_id"] = int(units[index].get("id", -1))
	elif kind == "building":
		unit["attack_target_key"] = target.get("key", MultiplayerRules.INVALID_KEY)
	return unit


func _clear_unit_attack_target(unit: Dictionary) -> Dictionary:
	unit["attack_target_kind"] = ""
	unit["attack_target_unit_id"] = -1
	unit["attack_target_key"] = MultiplayerRules.INVALID_KEY
	unit["attack_target_chase"] = false
	return unit


func _nearest_combat_target(pos: Vector2, team: int, self_id: int, can_cross_void: bool = true, attack_range: float = 0.0) -> Dictionary:
	var best = {}
	var best_score = 999999.0
	for i in range(units.size()):
		var unit = units[i]
		if int(unit["id"]) == self_id or _are_allies(int(unit["team"]), team) or float(unit["hp"]) <= 0.0:
			continue
		var unit_pos = Vector2(unit["pos"])
		var unit_tile: Vector2i = unit.get("tile", _tile_at_world(unit_pos))
		if not can_cross_void and not tiles.has(unit_tile) and pos.distance_to(unit_pos) > attack_range:
			continue
		var score = pos.distance_to(unit_pos) - 80.0
		score += _target_preference_adjustment(self_id, {
			"kind": "unit",
			"index": i,
			"pos": unit_pos,
			"tile": unit_tile,
		})
		if score < best_score:
			best_score = score
			best = {
				"kind": "unit",
				"index": i,
				"unit_id": int(unit.get("id", -1)),
				"pos": unit_pos,
				"tile": unit_tile,
			}
	for key in combat_building_keys:
		var tile = tiles[key]
		if _are_allies(int(tile["team"]), team) or String(tile["building"]) == "":
			continue
		var score = pos.distance_to(_hex_center(key))
		if String(tile["building"]) == "base":
			score -= 120.0
		else:
			score -= 60.0
		score += _target_preference_adjustment(self_id, {
			"kind": "building",
			"key": key,
			"pos": _hex_center(key),
			"tile": key,
		})
		if score < best_score:
			best_score = score
			best = {
				"kind": "building",
				"key": key,
				"pos": _hex_center(key),
				"tile": key,
			}
	return best


func _refresh_combat_building_keys() -> void:
	combat_building_keys.clear()
	for key in tiles.keys():
		var tile = tiles[key]
		if String(tile.get("building", "")) != "" and float(tile.get("hp", 0.0)) > 0.0:
			combat_building_keys.append(key)


func _keys_in_hex_radius(center: Vector2i, radius: int) -> Array:
	var result = []
	for delta_q in range(-radius, radius + 1):
		var min_delta_r = maxi(-radius, -delta_q - radius)
		var max_delta_r = mini(radius, -delta_q + radius)
		for delta_r in range(min_delta_r, max_delta_r + 1):
			var key = center + Vector2i(delta_q, delta_r)
			if tiles.has(key):
				result.append(key)
	return result


func _refresh_unit_skill_state(delta: float) -> void:
	if units.is_empty() or units.any(func(u): return u.has("animal_profile")):
		animal_skills.tick(delta)
		return
	for i in range(units.size()):
		var unit = units[i]
		if float(unit.get("hp", 0.0)) <= 0.0:
			continue
		unit["stun_timer"] = maxf(0.0, float(unit.get("stun_timer", 0.0)) - delta)
		unit["slow_timer"] = maxf(0.0, float(unit.get("slow_timer", 0.0)) - delta)
		var poison_damage = 0.0
		if float(unit.get("poison_timer", 0.0)) > 0.0:
			unit["poison_timer"] = maxf(0.0, float(unit.get("poison_timer", 0.0)) - delta)
			unit["poison_tick_timer"] = float(unit.get("poison_tick_timer", 1.0)) - delta
			while float(unit["poison_tick_timer"]) <= 0.0:
				poison_damage += maxf(1.0, float(unit.get("max_hp", 1.0)) * 0.5)
				unit["poison_tick_timer"] = float(unit["poison_tick_timer"]) + 1.0
		unit["haste_timer"] = maxf(0.0, float(unit.get("haste_timer", 0.0)) - delta)
		if _unit_uses_interval_skill(unit):
			unit["skill_timer"] = maxf(0.0, float(unit.get("skill_timer", 0.0)) - delta)
		units[i] = unit
		if poison_damage > 0.0:
			_damage_unit(
				i,
				poison_damage,
				int(unit.get("poison_source_index", -1)),
				int(unit.get("poison_source_team", NEUTRAL)),
				false
			)
	_refresh_unit_aura_bonuses()
	for i in range(units.size()):
		if i >= units.size() or float(units[i].get("hp", 0.0)) <= 0.0:
			continue
		if _unit_uses_interval_skill(units[i]) and float(units[i].get("skill_timer", 0.0)) <= 0.0:
			_apply_unit_interval_skill(i)
			if i < units.size():
				units[i]["skill_timer"] = _unit_skill_cooldown(units[i])


func _refresh_unit_aura_bonuses() -> void:
	if units.any(func(u): return u.has("animal_profile")):
		animal_skills.refresh_auras()
		return
	for i in range(units.size()):
		var unit = units[i]
		if float(unit.get("hp", 0.0)) <= 0.0:
			continue
		var speed_mult = _unit_speed_status_multiplier(unit)
		unit["attack"] = maxf(0.0, float(unit.get("base_attack", unit.get("attack", 0.0))) + float(unit.get("attack_bonus", 0.0)))
		unit["speed"] = (float(unit.get("base_speed", unit.get("speed", 0.0))) + float(unit.get("speed_bonus", 0.0))) * speed_mult
		unit["range"] = float(unit.get("base_range", unit.get("range", HEX_SIZE)))
		unit["max_hp"] = maxf(1.0, float(unit.get("base_max_hp", unit.get("max_hp", 1.0))) + float(unit.get("max_hp_bonus", 0.0)))
		unit["hp"] = minf(float(unit.get("hp", 0.0)), float(unit["max_hp"]))
		units[i] = unit


func _unit_speed_status_multiplier(unit: Dictionary) -> float:
	var speed_mult = 1.0
	if float(unit.get("slow_timer", 0.0)) > 0.0:
		speed_mult *= 0.55
	if float(unit.get("haste_timer", 0.0)) > 0.0:
		speed_mult *= 1.35
	return speed_mult


func _unit_attack_cooldown(unit: Dictionary) -> float:
	var cooldown = UNIT_BASE_ATTACK_COOLDOWN / maxf(0.01, UNIT_ATTACK_SPEED_MULT)
	if _unit_has_priority_attack_text(unit):
		cooldown *= 0.65
	return cooldown


func _card_has_priority_attack_text(card: Dictionary) -> bool:
	var text = String(card.get("skill_text", "")).strip_edges()
	return text.contains("会比敌人优先攻击") or text.contains("比敌人优先攻击")


func _unit_has_priority_attack_text(unit: Dictionary) -> bool:
	return _card_has_priority_attack_text(_unit_card(unit))


func _unit_attack_target(attacker_index: int, target: Dictionary, _distance: float) -> void:
	if attacker_index >= 0 and attacker_index < units.size() and units[attacker_index].has("animal_profile"):
		animal_skills.attack(attacker_index, target)
		return
	if attacker_index < 0 or attacker_index >= units.size():
		return
	var attacker = units[attacker_index]
	if float(attacker.get("hp", 0.0)) <= 0.0:
		return
	var target_pos = Vector2(target.get("pos", Vector2.ZERO))
	_trigger_unit_motion(attacker_index, UnitMotionFeedback.KIND_ATTACK, target_pos - Vector2(attacker["pos"]))
	if bool(attacker.get("is_ranged", float(attacker.get("base_card_range", _unit_card(attacker).get("base_attack_range", 0.0))) > 0.0)):
		_play_world_sfx("ranged_attack", Vector2(attacker["pos"]), int(attacker["team"]), -4.0)
		_projectile(Vector2(attacker["pos"]), target_pos, int(attacker["team"]), String(attacker.get("card", "")))
	else:
		_play_world_sfx("unit_attack", Vector2(attacker["pos"]), int(attacker["team"]), -3.0)
	var killed = false
	var damage = _unit_attack_damage_against_target(attacker_index, target)
	if String(target["kind"]) == "unit":
		var target_index = int(target["index"])
		killed = _damage_unit(target_index, damage, attacker_index, int(attacker["team"]))
	elif String(target["kind"]) == "building":
		var target_key: Vector2i = target["key"]
		killed = _damage_tile(target_key, int(attacker["team"]), damage)
	_apply_unit_attack_skill(attacker_index, target)
	if attacker_index < units.size():
		units[attacker_index]["attack_target_chase"] = false
	if killed:
		_apply_unit_kill_skill(attacker_index, target)


func _unit_attack_damage_against_target(attacker_index: int, target: Dictionary) -> float:
	if attacker_index < 0 or attacker_index >= units.size():
		return 0.0
	var attacker = units[attacker_index]
	var damage = float(attacker.get("attack", 0.0))
	var text = _unit_skill_text(attacker)
	if String(target.get("kind", "")) == "building" and text.contains("对建筑造成双倍伤害"):
		damage *= 2.0
	if String(target.get("kind", "")) == "unit":
		var target_index = int(target.get("index", -1))
		if target_index >= 0 and target_index < units.size():
			var defender = units[target_index]
			if (text.contains("生命低于敌人") or text.contains("生命值低于对方")) and float(attacker.get("hp", 0.0)) < float(defender.get("hp", 0.0)):
				damage *= 2.0
			if text.contains("生命高于对方") and float(attacker.get("hp", 0.0)) > float(defender.get("hp", 0.0)) and text.contains("额外50%"):
				damage *= 1.5
			if text.contains("对远程单位造成双倍伤害") and float(defender.get("range", 0.0)) > HEX_SIZE * 1.45:
				damage *= 2.0
	return maxf(0.0, damage)


func _target_preference_adjustment(self_id: int, target: Dictionary) -> float:
	var attacker_index = _unit_index_by_id(self_id)
	if attacker_index < 0:
		return 0.0
	var unit = units[attacker_index]
	var text = _unit_skill_text(unit)
	var score = 0.0
	if text.contains("优先攻击敌方建筑"):
		score += -220.0 if String(target.get("kind", "")) == "building" else 70.0
	if String(target.get("kind", "")) == "unit":
		var target_index = int(target.get("index", -1))
		if target_index >= 0 and target_index < units.size():
			var target_unit = units[target_index]
			if text.contains("优先攻击远程"):
				score += -180.0 if float(target_unit.get("range", 0.0)) > HEX_SIZE * 1.45 else 40.0
			if text.contains("优先攻击后排"):
				score += -150.0 if float(target_unit.get("range", 0.0)) > HEX_SIZE * 1.45 or float(target_unit.get("max_hp", 1.0)) <= 3.0 else 40.0
			if text.contains("优先攻击前排"):
				score += -150.0 if float(target_unit.get("max_hp", 1.0)) >= 8.0 else 45.0
	return score


func _incoming_unit_damage(index: int, damage: float) -> float:
	var result = maxf(0.0, damage)
	if index < 0 or index >= units.size():
		return result
	var text = _unit_skill_text(units[index])
	if text.contains("受到伤害-2"):
		result = maxf(0.0, result - 2.0)
	elif text.contains("受到伤害-1"):
		result = maxf(0.0, result - 1.0)
	return result


func _damage_guardian_index(target_index: int, source_team: int) -> int:
	if target_index < 0 or target_index >= units.size() or source_team == NEUTRAL:
		return -1
	var target = units[target_index]
	var target_team = int(target.get("team", NEUTRAL))
	var target_guards = animal_skills.profile(target).has("guard") if target.has("animal_profile") else _unit_skill_text(target).contains("承受伤害")
	if _are_allies(source_team, target_team) or target_guards:
		return -1
	var target_pos = Vector2(target.get("pos", Vector2.ZERO))
	var best_index = -1
	var best_distance = 999999.0
	for i in range(units.size()):
		if i == target_index or not _are_allies(int(units[i].get("team", NEUTRAL)), target_team) or float(units[i].get("hp", 0.0)) <= 0.0:
			continue
		var guards = animal_skills.profile(units[i]).has("guard") if units[i].has("animal_profile") else _unit_skill_text(units[i]).contains("承受伤害")
		if not guards:
			continue
		var distance = target_pos.distance_to(Vector2(units[i].get("pos", Vector2.ZERO)))
		if distance <= sqrt(3.0) * HEX_SIZE and distance < best_distance:
			best_distance = distance
			best_index = i
	return best_index


func _lose_unit_hp(index: int, amount: float, source_index: int = -1, source_team: int = NEUTRAL) -> bool:
	if index < 0 or index >= units.size() or amount <= 0.0:
		return false
	if float(units[index].get("hp", 0.0)) <= 0.0:
		return false
	units[index]["hp"] = float(units[index].get("hp", 0.0)) - amount
	_trigger_unit_motion(index, UnitMotionFeedback.KIND_HIT, _unit_hit_direction(index, source_index, source_team))
	_pulse(Vector2(units[index]["pos"]), COLOR_YELLOW)
	if float(units[index]["hp"]) <= 0.0 and not bool(units[index].get("death_handled", false)):
		units[index]["death_handled"] = true
		_handle_unit_death(index, source_index, source_team)
		return true
	return false


func _apply_unit_spawn_skill(index: int) -> void:
	if index >= 0 and index < units.size() and units[index].has("animal_profile"):
		animal_skills.on_spawn(index)
		return
	if index < 0 or index >= units.size():
		return
	var unit = units[index]
	if not _unit_skill_triggers_enabled(unit):
		return
	var text = _unit_skill_text(unit)
	_apply_group_stat_spawn_snapshot(index)
	if text.contains("随机友军") and text.contains("攻击"):
		_buff_random_allies(int(unit["team"]), index, 1, "attack", 1.0)
	if text.contains("随机友军") and text.contains("生命"):
		_buff_random_allies(int(unit["team"]), index, 1, "hp", 2.0)
	if text.contains("护盾"):
		_add_shield_to_unit(index, _unit_shield_amount(unit))
	if text.contains("移速提高"):
		units[index]["haste_timer"] = maxf(float(units[index].get("haste_timer", 0.0)), 3.0)
		_trigger_unit_motion(index, UnitMotionFeedback.KIND_STAT_GAIN)
	if _unit_uses_structured_skill(unit) and String(unit.get("skill_trigger", "")) == "on_spawn":
		match String(unit.get("skill_effect", "")):
			"gold":
				var gold_amount = _unit_gold_skill_amount(unit)
				if gold_amount > 0:
					_award_unit_gold(unit, gold_amount)
			"shield":
				_add_shield_to_unit(index, _unit_shield_amount(unit))
			"buff_attack":
				_buff_nearby_allies(int(unit["team"]), Vector2(unit["pos"]), "attack", _unit_buff_amount(unit, 1.0))
			"buff_hp":
				_buff_nearby_allies(int(unit["team"]), Vector2(unit["pos"]), "hp", _unit_buff_amount(unit, 1.0))
			"buff_speed":
				units[index]["haste_timer"] = maxf(float(units[index].get("haste_timer", 0.0)), 3.0)
				_trigger_unit_motion(index, UnitMotionFeedback.KIND_STAT_GAIN)
			"stun":
				_stun_enemy_units_in_radius(int(unit["team"]), Vector2(unit["pos"]), SKILL_AURA_RADIUS, _unit_stun_seconds(unit))


func _apply_unit_attack_skill(index: int, target: Dictionary) -> void:
	if index < 0 or index >= units.size() or float(units[index].get("hp", 0.0)) <= 0.0:
		return
	var unit = units[index]
	if not _unit_skill_triggers_enabled(unit):
		return
	var text = _unit_skill_text(unit)
	if text.contains("攻击后，攻击+1"):
		_add_attack_bonus(index, 1.0)
	if text.contains("攻击后，50%概率金币+1") and randf() < 0.5:
		_add_gold(int(unit["team"]), 1, _unit_gold_feedback_position(unit))
	if text.contains("攻击后，50%攻击+1") and randf() < 0.5:
		_add_attack_bonus(index, 1.0)
	if text.contains("攻击后提高2攻击") and _target_unit_has_less_hp(index, target):
		_add_attack_bonus(index, 2.0)
	if text.contains("每次攻击造成360°AOE伤害"):
		_damage_enemy_units_in_radius(int(unit["team"]), Vector2(unit["pos"]), SKILL_AOE_RADIUS, maxf(1.0, float(unit["attack"]) * 0.55), index, int(target.get("index", -1)))
	if text.contains("额外攻击2个目标"):
		_attack_extra_targets(index, 2, target)
	elif text.contains("额外攻击1个敌人"):
		_attack_extra_targets(index, 1, target)
	if text.contains("攻击施加剧毒减速"):
		_apply_poison_target(target, index, int(unit["team"]))
	if text.contains("每次攻击降低自身1生命值") and _lose_unit_hp(index, 1.0):
		return
	if _unit_uses_structured_skill(unit) and String(unit.get("skill_trigger", "")) == "on_attack":
		match String(unit.get("skill_effect", "")):
			"gold":
				var gold_amount = _unit_gold_skill_amount(unit)
				if gold_amount > 0:
					_award_unit_gold(unit, gold_amount)
			"slow":
				_slow_target(target, SKILL_SLOW_SECONDS)
			"stun":
				_stun_target(target, _unit_stun_seconds(unit))
			"damage":
				_damage_target(target, _unit_effect_damage(unit), index, int(unit["team"]))
			"shield":
				_add_shield_to_unit(index, _unit_shield_amount(unit))
			"execute":
				_execute_target_if_low(target, index, int(unit["team"]))


func _apply_unit_damage_skill(index: int, source_index: int, source_team: int) -> void:
	if index < 0 or index >= units.size() or float(units[index].get("hp", 0.0)) <= 0.0:
		return
	var unit = units[index]
	if not _unit_skill_triggers_enabled(unit):
		return
	var text = _unit_skill_text(unit)
	if text.contains("受到近战伤害"):
		_apply_melee_thorns_damage(index, source_index)
	if text.contains("受到伤害后，攻击力+1") or (text.contains("受到攻击后") and text.contains("提高1攻击")):
		_add_attack_bonus(index, 1.0)
	if text.contains("受到攻击后") and text.contains("降低1生命值") and _lose_unit_hp(index, 1.0, source_index, source_team):
		return
	if _unit_uses_structured_skill(unit) and String(unit.get("skill_trigger", "")) == "on_damage":
		match String(unit.get("skill_effect", "")):
			"gold":
				var gold_amount = _unit_gold_skill_amount(unit)
				if gold_amount > 0:
					_award_unit_gold(unit, gold_amount, source_team)
			"heal":
				_heal_unit(index, _unit_heal_amount(unit))
			"shield":
				_add_shield_to_unit(index, _unit_shield_amount(unit))
			"thorns":
				_apply_melee_thorns_damage(index, source_index)


func _apply_melee_thorns_damage(index: int, source_index: int) -> void:
	if index < 0 or index >= units.size() or source_index < 0 or source_index >= units.size():
		return
	var source = units[source_index]
	if float(source.get("hp", 0.0)) <= 0.0 or float(source.get("range", 0.0)) > HEX_SIZE * 1.5:
		return
	var defender = units[index]
	_damage_unit(
		source_index,
		_unit_effect_damage(defender),
		index,
		int(defender.get("team", NEUTRAL)),
		false,
		MultiplayerRules.INVALID_KEY,
		false
	)


func _handle_unit_death(index: int, source_index: int, source_team: int) -> void:
	if index < 0 or index >= units.size():
		return
	var dead = units[index].duplicate(true)
	if int(dead.get("id", -1)) == selected_unit_id:
		selected_unit_id = -1
	_queue_unit_death_snapshot(dead, source_index, source_team)
	if dead.has("animal_profile"):
		_play_world_sfx("unit_death", Vector2(dead.pos), int(dead.team), -3)
		animal_skills.on_death(index, source_index, source_team)
		return
	_play_world_sfx("unit_death", Vector2(dead.get("pos", Vector2.ZERO)), int(dead.get("team", NEUTRAL)), -3.0)
	var team = int(dead.get("team", NEUTRAL))
	var text = _unit_skill_text(dead)
	if _unit_skill_triggers_enabled(dead):
		if text.contains("阵亡时，金币+1"):
			_award_unit_gold(dead, 1, source_team)
		if text.contains("阵亡时，击杀者获得5金币"):
			_award_unit_gold(dead, 5, source_team)
		if text.contains("阵亡时，击杀者获得攻击+1/生命+1") and source_index >= 0 and source_index < units.size():
			_add_attack_bonus(source_index, 1.0)
			_add_max_hp_bonus(source_index, 1.0, true)
		if _unit_uses_structured_skill(dead) and String(dead.get("skill_trigger", "")) == "on_death" and String(dead.get("skill_effect", "")) == "gold":
			var gold_amount = _unit_gold_skill_amount(dead)
			if gold_amount > 0:
				_award_unit_gold(dead, gold_amount, source_team)
		if text.contains("阵亡时，我方2只随机动物攻击+1"):
			_buff_random_allies(team, index, 2, "attack", 1.0)
		if text.contains("阵亡时召唤") or (_unit_uses_structured_skill(dead) and String(dead.get("skill_trigger", "")) == "on_death" and String(dead.get("skill_effect", "")) == "summon"):
			var spawn_card_id = _death_summon_card_id(dead)
			var death_summon_lineage: Array = []
			var raw_lineage = dead.get("death_summon_lineage", [])
			if typeof(raw_lineage) == TYPE_ARRAY:
				death_summon_lineage = (raw_lineage as Array).duplicate()
			death_summon_lineage.append(String(dead.get("card", "")))
			var is_cycle = death_summon_lineage.has(spawn_card_id)
			var replacement_has_skills = not is_cycle and not text.contains("无技能")
			var spawn_index = units.size()
			_spawn_unit(
				team,
				dead.get("tile", _tile_at_world(Vector2(dead.get("pos", Vector2.ZERO)))),
				spawn_card_id,
				true,
				1,
				{
					"skill_triggers_enabled": replacement_has_skills,
					"death_summon_lineage": death_summon_lineage,
				}
			)
			if spawn_index < units.size():
				_show_unit_value_feedback(spawn_index, "summon", 1.0)
	_notify_unit_death(dead, index)


func _notify_unit_death(dead: Dictionary, dead_index: int) -> void:
	var dead_team = int(dead.get("team", NEUTRAL))
	for i in range(units.size()):
		if i == dead_index or float(units[i].get("hp", 0.0)) <= 0.0:
			continue
		var observer = units[i]
		if not _unit_skill_triggers_enabled(observer):
			continue
		var text = _unit_skill_text(observer)
		if text.contains("每当有动物死亡时") and text.contains("生命值+1"):
			if not text.contains("25%概率") or randf() < 0.25:
				_add_max_hp_bonus(i, 1.0, true)
		if _are_allies(int(observer.get("team", NEUTRAL)), dead_team) and text.contains("友军阵亡时，获得1金币"):
			_add_gold(int(observer["team"]), 1, _unit_gold_feedback_position(observer))
		if _are_allies(int(observer.get("team", NEUTRAL)), dead_team) and _unit_uses_structured_skill(observer) and String(observer.get("skill_trigger", "")) == "on_ally_death" and String(observer.get("skill_effect", "")) == "gold":
			var gold_amount = _unit_gold_skill_amount(observer)
			if gold_amount > 0:
				_award_unit_gold(observer, gold_amount)


func _apply_unit_kill_skill(index: int, target: Dictionary) -> void:
	if index < 0 or index >= units.size() or float(units[index].get("hp", 0.0)) <= 0.0:
		return
	if not _unit_skill_triggers_enabled(units[index]):
		return
	var attack_before = float(units[index].get("attack", 0.0))
	var max_hp_before = float(units[index].get("max_hp", 0.0))
	var text = _unit_skill_text(units[index])
	if text.contains("击杀远程单位获得5金币"):
		if String(target.get("kind", "")) == "unit":
			var ranged_target_index = int(target.get("index", -1))
			if ranged_target_index >= 0 and ranged_target_index < units.size() and float(units[ranged_target_index].get("range", 0.0)) > HEX_SIZE * 1.45:
				_add_gold(int(units[index]["team"]), 5, _unit_gold_feedback_position(units[index]))
	elif text.contains("击杀") and text.contains("金币"):
		_add_gold(
			int(units[index]["team"]),
			maxi(1, roundi(float(units[index].get("skill_power", 1.0)))),
			_unit_gold_feedback_position(units[index])
		)
	elif _unit_uses_structured_skill(units[index]) and String(units[index].get("skill_trigger", "")) == "on_kill" and String(units[index].get("skill_effect", "")) == "gold":
		_add_gold(
			int(units[index]["team"]),
			maxi(1, roundi(float(units[index].get("skill_power", 1.0)))),
			_unit_gold_feedback_position(units[index])
		)
	if text.contains("击杀后，50%概率攻击+1") and randf() < 0.5:
		_add_attack_bonus(index, 1.0, false)
	if text.contains("击杀后，攻击+1/生命+1"):
		_add_attack_bonus(index, 1.0, false)
		_add_max_hp_bonus(index, 1.0, true, false)
	if text.contains("击杀时，提高3生命"):
		_add_max_hp_bonus(index, 3.0, true, false)
	if text.contains("击杀后，提高最大生命值"):
		var gained = 1.0
		if String(target.get("kind", "")) == "unit":
			var target_index = int(target.get("index", -1))
			if target_index >= 0 and target_index < units.size():
				gained = maxf(1.0, float(units[target_index].get("max_hp", 1.0)))
		_add_max_hp_bonus(index, gained, true, false)
	if index < units.size() and (float(units[index].get("attack", 0.0)) > attack_before or float(units[index].get("max_hp", 0.0)) > max_hp_before):
		_trigger_unit_motion(index, UnitMotionFeedback.KIND_POWER_UP)
		_play_world_sfx("power_up", Vector2(units[index]["pos"]), int(units[index].get("team", NEUTRAL)), -3.0)


func _apply_unit_capture_skill(index: int, key: Vector2i) -> void:
	if index >= 0 and index < units.size() and units[index].has("animal_profile"):
		animal_skills.on_capture(index)
		return
	if index < 0 or index >= units.size():
		return
	var unit = units[index]
	if not _unit_skill_triggers_enabled(unit):
		return
	var text = _unit_skill_text(unit)
	if text.contains("参与占领地块时获得5金币"):
		_add_gold(int(unit["team"]), 5, _unit_gold_feedback_position(unit))
	elif text.contains("参与占领后提供3金币"):
		_add_gold(int(unit["team"]), 3, _unit_gold_feedback_position(unit))
	elif _unit_uses_structured_skill(unit) and String(unit.get("skill_trigger", "")) == "on_capture" and String(unit.get("skill_effect", "")) == "gold":
		var gold_amount = _unit_gold_skill_amount(unit)
		if gold_amount > 0:
			_award_unit_gold(unit, gold_amount)


func _apply_unit_interval_skill(index: int) -> void:
	if index < 0 or index >= units.size() or float(units[index].get("hp", 0.0)) <= 0.0:
		return
	var unit = units[index]
	if not _unit_skill_triggers_enabled(unit):
		return
	if not _unit_uses_structured_skill(unit):
		return
	match String(unit.get("skill_effect", "")):
		"gold":
			var gold_amount = _unit_gold_skill_amount(unit)
			if gold_amount > 0:
				_award_unit_gold(unit, gold_amount)
		"heal":
			_heal_lowest_ally(int(unit["team"]), _unit_heal_amount(unit))
		"shield":
			_shield_nearby_allies(int(unit["team"]), Vector2(unit["pos"]), _unit_shield_amount(unit))
		"repair":
			_repair_nearby_building(int(unit["team"]), Vector2(unit["pos"]), _unit_heal_amount(unit))


func _card_skill_cooldown(card: Dictionary) -> float:
	return maxf(1.0, float(card.get("skill_cooldown_sec", 0.0)))


func _card_uses_interval_skill(card: Dictionary) -> bool:
	return String(card.get("skill_trigger", "")) == "on_interval"


func _unit_uses_interval_skill(unit: Dictionary) -> bool:
	return String(unit.get("skill_trigger", "")) == "on_interval"


func _unit_skill_triggers_enabled(unit: Dictionary) -> bool:
	return bool(unit.get("skill_triggers_enabled", true))


func _unit_uses_structured_skill(unit: Dictionary) -> bool:
	return (
		_unit_skill_triggers_enabled(unit)
		and String(unit.get("skill_trigger", "")) != ""
		and String(unit.get("skill_effect", "")) != ""
		and _unit_skill_text(unit) == ""
	)


func _unit_gold_skill_amount(unit: Dictionary) -> int:
	if String(unit.get("skill_effect", "")) != "gold":
		return 0
	var chance = clampf(float(unit.get("skill_chance", 1.0)), 0.0, 1.0)
	if chance <= 0.0 or randf() > chance:
		return 0
	return maxi(1, roundi(float(unit.get("skill_power", 1.0))))


func _award_unit_gold(unit: Dictionary, amount: int, source_team: int = NEUTRAL) -> void:
	if amount <= 0:
		return
	var recipient = int(unit.get("team", NEUTRAL))
	if String(unit.get("skill_target", "self")) == "enemy":
		recipient = _enemy_gold_skill_recipient(unit, source_team)
	if recipient == NEUTRAL:
		return
	_add_gold(recipient, amount, _unit_gold_feedback_position(unit))


func _enemy_gold_skill_recipient(unit: Dictionary, source_team: int) -> int:
	var owner = int(unit.get("team", NEUTRAL))
	if source_team != NEUTRAL:
		return source_team
	if battle_mode != BATTLE_MODE_MULTIPLAYER:
		return ENEMY if owner == PLAYER else PLAYER
	return NEUTRAL


func _unit_skill_cooldown(unit: Dictionary) -> float:
	return maxf(1.0, float(unit.get("skill_cooldown_sec", 0.0)))


func _unit_card(unit: Dictionary) -> Dictionary:
	return _card_by_id(String(unit.get("card", "")))


func _unit_skill_text(unit: Dictionary) -> String:
	var card = _unit_card(unit)
	if card.is_empty():
		return ""
	return String(card.get("skill_text", "")).strip_edges()


func _card_extra_spawn_count(card: Dictionary) -> int:
	var text = String(card.get("skill_text", ""))
	if text.contains("数量+2"):
		return 2
	if text.contains("数量+1") or text.contains("额外召唤一个"):
		return 1
	return 0


func _unit_index_by_id(unit_id: int) -> int:
	if unit_id < 0:
		return -1
	var cached_index = int(unit_index_cache.get(unit_id, -1))
	if cached_index >= 0 and cached_index < units.size() and int(units[cached_index].get("id", -1)) == unit_id:
		return cached_index
	for i in range(units.size()):
		if int(units[i].get("id", -1)) == unit_id:
			unit_index_cache[unit_id] = i
			return i
	return -1


func _refresh_unit_index_cache() -> void:
	unit_index_cache.clear()
	for i in range(units.size()):
		var unit_id = int(units[i].get("id", -1))
		if unit_id >= 0:
			unit_index_cache[unit_id] = i


func _selected_unit() -> Dictionary:
	var index = _unit_index_by_id(selected_unit_id)
	if index < 0:
		return {}
	var unit: Dictionary = units[index]
	return unit if float(unit.get("hp", 0.0)) > 0.0 else {}


func _clear_selected_unit_if_invalid() -> void:
	if selected_unit_id >= 0 and _selected_unit().is_empty():
		selected_unit_id = -1


func _select_unit_at_canvas(canvas_pos: Vector2) -> bool:
	var index = _unit_index_at_canvas(canvas_pos)
	if index < 0:
		return false
	selected_unit_id = int(units[index].get("id", -1))
	selected_tile = MultiplayerRules.INVALID_KEY
	return selected_unit_id >= 0


func _unit_index_at_canvas(canvas_pos: Vector2) -> int:
	var best_index = -1
	var best_distance = INF
	for index in range(units.size()):
		var unit: Dictionary = units[index]
		if float(unit.get("hp", 0.0)) <= 0.0:
			continue
		var world_pos = Vector2(unit.get("pos", Vector2.ZERO))
		var card = _unit_card(unit)
		var visual_scale = _animal_rarity_visual_scale(card)
		if _uses_axial_battle_map() and not _is_world_pos_visible(world_pos, 54.0 * visual_scale):
			continue
		var camera_zoom = _battle_camera_zoom()
		var center = _world_to_canvas(world_pos) + Vector2(0.0, 14.0 - 22.0 * visual_scale * camera_zoom)
		var distance = canvas_pos.distance_to(center)
		var hit_radius = maxf(24.0, 26.0 * visual_scale * camera_zoom)
		if distance <= hit_radius and distance < best_distance:
			best_distance = distance
			best_index = index
	return best_index


func _add_gold(team: int, amount: int, feedback_anchor: Variant = null) -> void:
	if amount <= 0:
		return
	if team == PLAYER:
		gold += amount
	elif battle_mode == BATTLE_MODE_MULTIPLAYER:
		multiplayer_gold[team] = int(multiplayer_gold.get(team, STARTING_GOLD)) + amount
	else:
		enemy_gold += amount
	if typeof(feedback_anchor) == TYPE_DICTIONARY:
		_show_gold_gain_feedback(feedback_anchor, amount, team)
	elif typeof(feedback_anchor) == TYPE_VECTOR2:
		_show_gold_gain_feedback({"pos": Vector2(feedback_anchor), "unit_id": -1}, amount, team)


func _unit_gold_feedback_position(unit: Dictionary) -> Dictionary:
	return {
		"pos": Vector2(unit.get("pos", Vector2.ZERO)) + Vector2(0, -34),
		"unit_id": int(unit.get("id", -1)),
	}


func _show_gold_gain_feedback(anchor: Dictionary, amount: int, team: int) -> void:
	if amount <= 0:
		return
	var pos = Vector2(anchor.get("pos", Vector2.ZERO))
	var unit_id = int(anchor.get("unit_id", -1))
	for index in range(effects.size() - 1, -1, -1):
		var effect: Dictionary = effects[index]
		if String(effect.get("kind", "")) != "gold_gain" or int(effect.get("team", NEUTRAL)) != team or int(effect.get("unit_id", -1)) != unit_id:
			continue
		var duration = maxf(0.01, float(effect.get("duration", GOLD_GAIN_FEEDBACK_DURATION)))
		var elapsed = duration - float(effect.get("time", 0.0))
		if elapsed > GOLD_GAIN_FEEDBACK_MERGE_WINDOW or (unit_id < 0 and Vector2(effect.get("pos", pos)).distance_to(pos) > 18.0):
			continue
		effect["amount"] = int(effect.get("amount", 0)) + amount
		effect["time"] = duration
		effects[index] = effect
		return
	effects.append({
		"kind": "gold_gain",
		"pos": pos,
		"unit_id": unit_id,
		"team": team,
		"amount": amount,
		"time": GOLD_GAIN_FEEDBACK_DURATION,
		"duration": GOLD_GAIN_FEEDBACK_DURATION,
	})


func _show_unit_value_feedback(index: int, stat: String, amount: float, suffix: String = "") -> void:
	if not _is_unit_value_feedback_visible(stat) or index < 0 or index >= units.size() or is_zero_approx(amount):
		return
	var unit_id = int(units[index].get("id", -1))
	var pos = Vector2(units[index].get("pos", Vector2.ZERO)) + Vector2(0, -34)
	for effect_index in range(effects.size() - 1, -1, -1):
		var effect: Dictionary = effects[effect_index]
		if String(effect.get("kind", "")) != "unit_value" or String(effect.get("stat", "")) != stat or int(effect.get("unit_id", -1)) != unit_id:
			continue
		var duration = maxf(0.01, float(effect.get("duration", UNIT_VALUE_FEEDBACK_DURATION)))
		var elapsed = duration - float(effect.get("time", 0.0))
		if elapsed > UNIT_VALUE_FEEDBACK_MERGE_WINDOW:
			continue
		effect["amount"] = float(effect.get("amount", 0.0)) + amount
		effect["suffix"] = suffix
		effect["time"] = duration
		effects[effect_index] = effect
		return
	effects.append({
		"kind": "unit_value",
		"stat": stat,
		"unit_id": unit_id,
		"pos": pos,
		"amount": amount,
		"suffix": suffix,
		"time": UNIT_VALUE_FEEDBACK_DURATION,
		"duration": UNIT_VALUE_FEEDBACK_DURATION,
	})


func _effect_world_position(effect: Dictionary) -> Vector2:
	var unit_id = int(effect.get("unit_id", -1))
	if unit_id >= 0:
		var index = _unit_index_by_id(unit_id)
		if index >= 0 and index < units.size():
			return Vector2(units[index].get("pos", Vector2.ZERO)) + Vector2(0, -34)
	return Vector2(effect.get("pos", Vector2.ZERO))


func _gold_for_team(team: int) -> int:
	if team == PLAYER:
		return gold
	if battle_mode == BATTLE_MODE_MULTIPLAYER:
		return int(multiplayer_gold.get(team, 0))
	return enemy_gold


func _display_gold() -> int:
	return _gold_for_team(_local_control_team()) if screen == SCREEN_BATTLE and not game_over else wallet_gold


func _spend_team_gold(team: int, amount: int) -> bool:
	if amount < 0 or _gold_for_team(team) < amount:
		return false
	if team == PLAYER:
		gold -= amount
	elif battle_mode == BATTLE_MODE_MULTIPLAYER:
		multiplayer_gold[team] = int(multiplayer_gold.get(team, 0)) - amount
	else:
		enemy_gold -= amount
	return true


func _add_attack_bonus(index: int, amount: float, play_audio: bool = true) -> void:
	if index < 0 or index >= units.size() or amount == 0.0:
		return
	units[index]["attack_bonus"] = float(units[index].get("attack_bonus", 0.0)) + amount
	units[index]["attack"] = maxf(0.0, float(units[index].get("attack", 0.0)) + amount)
	if amount > 0.0:
		_trigger_unit_motion(index, UnitMotionFeedback.KIND_STAT_GAIN)
		_show_unit_value_feedback(index, "attack", amount)
		if play_audio:
			_play_world_sfx("stat_gain", Vector2(units[index]["pos"]), int(units[index].get("team", NEUTRAL)), -6.0)
	_pulse(Vector2(units[index]["pos"]), COLOR_ORANGE)


func _add_max_hp_bonus(index: int, amount: float, heal: bool, play_audio: bool = true) -> void:
	if index < 0 or index >= units.size() or amount == 0.0:
		return
	units[index]["max_hp_bonus"] = float(units[index].get("max_hp_bonus", 0.0)) + amount
	units[index]["max_hp"] = float(units[index].get("max_hp", 1.0)) + amount
	if heal:
		units[index]["hp"] = minf(float(units[index].get("max_hp", 1.0)), float(units[index].get("hp", 0.0)) + amount)
	if amount > 0.0:
		_trigger_unit_motion(index, UnitMotionFeedback.KIND_STAT_GAIN)
		_show_unit_value_feedback(index, "hp", amount)
		if play_audio:
			_play_world_sfx("stat_gain", Vector2(units[index]["pos"]), int(units[index].get("team", NEUTRAL)), -6.0)
	_pulse(Vector2(units[index]["pos"]), COLOR_GREEN)


func _add_move_speed_bonus(index: int, amount: float) -> void:
	if index < 0 or index >= units.size() or amount == 0.0:
		return
	var battle_amount = amount * UNIT_MOVE_SPEED_MULT
	units[index]["speed_bonus"] = float(units[index].get("speed_bonus", 0.0)) + battle_amount
	units[index]["speed"] = (
		float(units[index].get("base_speed", units[index].get("speed", 0.0)))
		+ float(units[index].get("speed_bonus", 0.0))
	) * _unit_speed_status_multiplier(units[index])
	if amount > 0.0:
		_trigger_unit_motion(index, UnitMotionFeedback.KIND_STAT_GAIN)
	_pulse(Vector2(units[index]["pos"]), COLOR_BLUE)


func _add_shield_to_unit(index: int, amount: float) -> void:
	if index < 0 or index >= units.size() or amount <= 0.0:
		return
	units[index]["shield"] = float(units[index].get("shield", 0.0)) + amount
	_trigger_unit_motion(index, UnitMotionFeedback.KIND_STAT_GAIN)
	_show_unit_value_feedback(index, "shield", amount)
	_play_world_sfx("stat_gain", Vector2(units[index]["pos"]), int(units[index].get("team", NEUTRAL)), -6.0)
	_pulse(Vector2(units[index]["pos"]), COLOR_BLUE)


func _heal_unit(index: int, amount: float) -> void:
	if index < 0 or index >= units.size() or amount <= 0.0:
		return
	var hp_before = float(units[index].get("hp", 0.0))
	units[index]["hp"] = minf(float(units[index].get("max_hp", 1.0)), float(units[index].get("hp", 0.0)) + amount)
	if float(units[index].get("hp", 0.0)) > hp_before:
		var healed = float(units[index].get("hp", 0.0)) - hp_before
		_trigger_unit_motion(index, UnitMotionFeedback.KIND_STAT_GAIN)
		_show_unit_value_feedback(index, "heal", healed)
		_play_world_sfx("stat_gain", Vector2(units[index]["pos"]), int(units[index].get("team", NEUTRAL)), -6.0)
	_pulse(Vector2(units[index]["pos"]), COLOR_GREEN)


func _buff_random_allies(team: int, source_index: int, count: int, stat: String, amount: float) -> void:
	var options = []
	for i in range(units.size()):
		if i == source_index or not _are_allies(int(units[i].get("team", NEUTRAL)), team) or float(units[i].get("hp", 0.0)) <= 0.0:
			continue
		options.append(i)
	for n in range(min(count, options.size())):
		var pick_pos = randi() % options.size()
		var target_index = int(options[pick_pos])
		options.remove_at(pick_pos)
		_apply_unit_stat_buff(target_index, stat, amount)


func _apply_group_stat_spawn_snapshot(source_index: int) -> void:
	if source_index < 0 or source_index >= units.size():
		return
	var source = units[source_index]
	var card = _unit_card(source)
	if String(source.get("skill_trigger", "")) != "on_spawn" or not _card_has_tag(card, "group_buff"):
		return
	var stat = ""
	match String(source.get("skill_effect", "")):
		"buff_attack":
			stat = "attack"
		"buff_hp":
			stat = "hp"
		"buff_speed":
			stat = "speed"
		_:
			return
	var amount = maxf(0.0, float(source.get("skill_power", 0.0)))
	if _card_has_tag(card, "speed_scaled"):
		var source_speed = (
			float(source.get("base_speed", 0.0))
			+ float(source.get("speed_bonus", 0.0))
		) / maxf(0.001, UNIT_MOVE_SPEED_MULT)
		amount *= float(maxi(1, floori(source_speed / 20.0)))
	if amount <= 0.0:
		return
	var team = int(source.get("team", NEUTRAL))
	for i in range(units.size()):
		if not _are_allies(int(units[i].get("team", NEUTRAL)), team) or float(units[i].get("hp", 0.0)) <= 0.0:
			continue
		_apply_unit_stat_buff(i, stat, amount)


func _buff_nearby_allies(team: int, pos: Vector2, stat: String, amount: float) -> void:
	for i in range(units.size()):
		if not _are_allies(int(units[i].get("team", NEUTRAL)), team) or float(units[i].get("hp", 0.0)) <= 0.0:
			continue
		if pos.distance_to(Vector2(units[i]["pos"])) <= SKILL_SUPPORT_RADIUS:
			_apply_unit_stat_buff(i, stat, amount)


func _apply_unit_stat_buff(index: int, stat: String, amount: float) -> void:
	match stat:
		"attack":
			_add_attack_bonus(index, amount)
		"hp":
			_add_max_hp_bonus(index, amount, true)
		"speed":
			_add_move_speed_bonus(index, amount)
		"shield":
			_add_shield_to_unit(index, amount)


## One-shot selection helpers retained for regression and capture tooling.
## They persist a snapshot bonus and are never called by the timed refresh loop.
func _add_aura_speed(team: int, pos: Vector2, mult: float, global: bool) -> void:
	if is_equal_approx(mult, 1.0):
		return
	for i in range(units.size()):
		if not _are_allies(int(units[i].get("team", NEUTRAL)), team) or float(units[i].get("hp", 0.0)) <= 0.0:
			continue
		if global or pos.distance_to(Vector2(units[i]["pos"])) <= SKILL_AURA_RADIUS:
			var persistent_battle_speed = (
				float(units[i].get("base_speed", units[i].get("speed", 0.0)))
				+ float(units[i].get("speed_bonus", 0.0))
			)
			var display_amount = persistent_battle_speed * (mult - 1.0) / maxf(0.001, UNIT_MOVE_SPEED_MULT)
			_add_move_speed_bonus(i, display_amount)


func _add_aura_speed_flat(team: int, pos: Vector2, amount: float, global: bool) -> void:
	for i in range(units.size()):
		if not _are_allies(int(units[i].get("team", NEUTRAL)), team) or float(units[i].get("hp", 0.0)) <= 0.0:
			continue
		if global or pos.distance_to(Vector2(units[i]["pos"])) <= SKILL_AURA_RADIUS:
			_add_move_speed_bonus(i, amount)


func _stun_enemy_units_in_radius(team: int, pos: Vector2, radius: float, seconds: float) -> void:
	for i in range(units.size()):
		if _are_allies(int(units[i].get("team", NEUTRAL)), team) or float(units[i].get("hp", 0.0)) <= 0.0:
			continue
		if pos.distance_to(Vector2(units[i]["pos"])) <= radius:
			units[i]["stun_timer"] = maxf(float(units[i].get("stun_timer", 0.0)), seconds)
			_show_unit_value_feedback(i, "stun", seconds, "s")
			_pulse(Vector2(units[i]["pos"]), COLOR_PURPLE)


func _slow_target(target: Dictionary, seconds: float) -> void:
	if String(target.get("kind", "")) != "unit":
		return
	var target_index = int(target.get("index", -1))
	if target_index >= 0 and target_index < units.size():
		units[target_index]["slow_timer"] = maxf(float(units[target_index].get("slow_timer", 0.0)), seconds)
		_show_unit_value_feedback(target_index, "slow", seconds, "s")
		_pulse(Vector2(units[target_index]["pos"]), COLOR_BLUE)


func _apply_poison_target(target: Dictionary, source_index: int, source_team: int) -> void:
	if String(target.get("kind", "")) != "unit":
		return
	var target_index = int(target.get("index", -1))
	if target_index < 0 or target_index >= units.size():
		return
	var poisoned = units[target_index]
	var already_poisoned = float(poisoned.get("poison_timer", 0.0)) > 0.0
	poisoned["slow_timer"] = maxf(float(poisoned.get("slow_timer", 0.0)), SKILL_SLOW_SECONDS)
	poisoned["poison_timer"] = maxf(float(poisoned.get("poison_timer", 0.0)), SKILL_SLOW_SECONDS)
	poisoned["poison_tick_timer"] = minf(maxf(0.01, float(poisoned.get("poison_tick_timer", 1.0))), 1.0) if already_poisoned else 1.0
	poisoned["poison_source_index"] = source_index
	poisoned["poison_source_team"] = source_team
	units[target_index] = poisoned
	_show_unit_value_feedback(target_index, "slow", SKILL_SLOW_SECONDS, "s")
	_pulse(Vector2(poisoned["pos"]), COLOR_BLUE)


func _stun_target(target: Dictionary, seconds: float) -> void:
	if String(target.get("kind", "")) != "unit":
		return
	var target_index = int(target.get("index", -1))
	if target_index >= 0 and target_index < units.size():
		units[target_index]["stun_timer"] = maxf(float(units[target_index].get("stun_timer", 0.0)), seconds)
		_show_unit_value_feedback(target_index, "stun", seconds, "s")
		_pulse(Vector2(units[target_index]["pos"]), COLOR_PURPLE)


func _damage_target(target: Dictionary, damage: float, source_index: int, source_team: int) -> void:
	if damage <= 0.0:
		return
	if String(target.get("kind", "")) == "unit":
		_damage_unit(int(target.get("index", -1)), damage, source_index, source_team)
	elif String(target.get("kind", "")) == "building":
		_damage_tile(target.get("key", Vector2i(-99, -99)), source_team, damage)


func _damage_enemy_units_in_radius(team: int, pos: Vector2, radius: float, damage: float, source_index: int, excluded_index: int = -1) -> void:
	for i in range(units.size()):
		if i == excluded_index or _are_allies(int(units[i].get("team", NEUTRAL)), team) or float(units[i].get("hp", 0.0)) <= 0.0:
			continue
		if pos.distance_to(Vector2(units[i]["pos"])) <= radius:
			_damage_unit(i, damage, source_index, team)


func _attack_extra_targets(index: int, count: int, primary_target: Dictionary) -> void:
	if index < 0 or index >= units.size():
		return
	var unit = units[index]
	var excluded_index = int(primary_target.get("index", -1)) if String(primary_target.get("kind", "")) == "unit" else -1
	var picked = []
	for n in range(count):
		var best_index = -1
		var best_distance = 999999.0
		for i in range(units.size()):
			if i == excluded_index or picked.has(i) or _are_allies(int(units[i].get("team", NEUTRAL)), int(unit["team"])) or float(units[i].get("hp", 0.0)) <= 0.0:
				continue
			var distance = Vector2(unit["pos"]).distance_to(Vector2(units[i]["pos"]))
			if distance <= float(unit["range"]) * 1.35 and distance < best_distance:
				best_distance = distance
				best_index = i
		if best_index < 0:
			return
		picked.append(best_index)
		_projectile(Vector2(unit["pos"]), Vector2(units[best_index]["pos"]), int(unit["team"]), String(unit.get("card", "")))
		_damage_unit(best_index, maxf(1.0, float(unit["attack"]) * 0.75), index, int(unit["team"]))


func _execute_target_if_low(target: Dictionary, source_index: int, source_team: int) -> void:
	if String(target.get("kind", "")) != "unit":
		return
	var target_index = int(target.get("index", -1))
	if target_index < 0 or target_index >= units.size():
		return
	if float(units[target_index].get("hp", 0.0)) <= float(units[target_index].get("max_hp", 1.0)) * 0.25:
		_damage_unit(target_index, float(units[target_index].get("hp", 0.0)) + 999.0, source_index, source_team)


func _heal_lowest_ally(team: int, amount: float) -> void:
	var best_index = -1
	var best_ratio = 2.0
	for i in range(units.size()):
		if not _are_allies(int(units[i].get("team", NEUTRAL)), team) or float(units[i].get("hp", 0.0)) <= 0.0:
			continue
		var ratio = float(units[i].get("hp", 0.0)) / maxf(1.0, float(units[i].get("max_hp", 1.0)))
		if ratio < best_ratio:
			best_ratio = ratio
			best_index = i
	if best_index >= 0:
		_heal_unit(best_index, amount)


func _shield_nearby_allies(team: int, pos: Vector2, amount: float) -> void:
	for i in range(units.size()):
		if not _are_allies(int(units[i].get("team", NEUTRAL)), team) or float(units[i].get("hp", 0.0)) <= 0.0:
			continue
		if pos.distance_to(Vector2(units[i]["pos"])) <= SKILL_SUPPORT_RADIUS:
			_add_shield_to_unit(i, amount)


func _repair_nearby_building(team: int, pos: Vector2, amount: float) -> void:
	var best_key = Vector2i(-99, -99)
	var best_distance = 999999.0
	for key in tiles.keys():
		var tile = tiles[key]
		if not _are_allies(int(tile.get("team", NEUTRAL)), team) or String(tile.get("building", "")) == "":
			continue
		if float(tile.get("hp", 0.0)) >= float(tile.get("max_hp", 0.0)):
			continue
		var distance = pos.distance_to(_hex_center(key))
		if distance < best_distance and distance <= SKILL_SUPPORT_RADIUS:
			best_distance = distance
			best_key = key
	if best_key.x == -99:
		return
	var tile = tiles[best_key]
	tile["hp"] = minf(float(tile.get("max_hp", 1.0)), float(tile.get("hp", 0.0)) + amount)
	tiles[best_key] = tile
	_pulse(_hex_center(best_key), COLOR_GREEN)


func _target_unit_has_less_hp(index: int, target: Dictionary) -> bool:
	if index < 0 or index >= units.size() or String(target.get("kind", "")) != "unit":
		return false
	var target_index = int(target.get("index", -1))
	if target_index < 0 or target_index >= units.size():
		return false
	return float(units[index].get("hp", 0.0)) > float(units[target_index].get("hp", 0.0))


func _death_summon_card_id(unit: Dictionary) -> String:
	var text = _unit_skill_text(unit)
	if (text.contains("大猩猩") or text.contains("猩猩")) and not _card_by_id("gorilla").is_empty():
		return "gorilla"
	return String(unit.get("card", ""))


func _unit_shield_amount(unit: Dictionary) -> float:
	return maxf(1.0, roundf(float(unit.get("skill_power", 12.0)) / 18.0))


func _unit_heal_amount(unit: Dictionary) -> float:
	return maxf(1.0, roundf(float(unit.get("skill_power", 12.0)) / 20.0))


func _unit_buff_amount(unit: Dictionary, fallback: float) -> float:
	return maxf(fallback, minf(3.0, roundf(float(unit.get("skill_power", fallback)))))


func _unit_effect_damage(unit: Dictionary) -> float:
	return maxf(1.0, roundf(float(unit.get("skill_power", 8.0)) / 8.0))


func _unit_stun_seconds(unit: Dictionary) -> float:
	var value = float(unit.get("skill_power", SKILL_STUN_SECONDS))
	if value > 0.0 and value <= 3.0:
		return value
	return SKILL_STUN_SECONDS


func _try_unlock(key: Vector2i) -> bool:
	var team = _local_control_team()
	if not _can_unlock(key, team):
		return false
	if _is_online_match_active():
		if online_room_service == null or not bool(online_room_service.call("is_connected_to_server")):
			_toast("网络已断开，无法执行操作")
			return true
		online_command_sequence += 1
		var sent = bool(online_room_service.call("send_battle_command", {
			"action": "unlock_tile",
			"sequence": online_command_sequence,
			"q": key.x,
			"r": key.y,
		}))
		if sent:
			_pulse(_hex_center(key), _team_color(team).lightened(0.28))
		return true
	return _try_unlock_for_team(key, team, true)


func _try_unlock_for_team(key: Vector2i, team: int, show_feedback: bool = false) -> bool:
	if not _can_unlock(key, team):
		return false
	var tile = tiles[key]
	var cost = _unlock_cost(key, team)
	var available_gold = _gold_for_team(team)
	if available_gold < cost:
		if show_feedback:
			GameAudio.play_sfx("ui_error")
			_toast("金币不足，还差%d" % [cost - available_gold])
		return true
	_spend_team_gold(team, cost)
	var was_direct_tower = String(tile.get("site", "")) == "tower"
	var result_label = _apply_unlock(key, team, String(tile.get("site_card", "")))
	_record_tower_purchase_if_built(key, team, was_direct_tower)
	if show_feedback:
		_show_unlock_card_popup(key)
		GameAudio.play_sfx("unlock")
		_toast("已解锁 " + result_label)
	return true


func _can_unlock(key: Vector2i, team: int) -> bool:
	if battle_mode == BATTLE_MODE_MULTIPLAYER and not _is_multiplayer_team_alive(team):
		return false
	if _uses_axial_battle_map():
		return MultiplayerRules.can_unlock(tiles, key, team)
	return BoardRules.can_unlock(tiles, key, team)


func _unlock_cost(key: Vector2i, team: int) -> int:
	if not tiles.has(key):
		return 0
	var tile: Dictionary = tiles[key]
	if String(tile.get("site", "")) == "tower" and String(tile.get("building", "")) == "":
		return TOWER_BASE_COST + int(tower_purchase_counts.get(team, 0)) * TOWER_COST_STEP
	return int(tile.get("site_cost", 0))


func _record_tower_purchase_if_built(key: Vector2i, team: int, was_direct_tower: bool) -> void:
	if not was_direct_tower or not tiles.has(key):
		return
	if String(tiles[key].get("building", "")) != "tower" or int(tiles[key].get("team", NEUTRAL)) != team:
		return
	tower_purchase_counts[team] = int(tower_purchase_counts.get(team, 0)) + 1


func _resolved_site(tile: Dictionary) -> String:
	return BoardRules.resolved_site(tile)


func _spawn_card_for_tile(tile: Dictionary, team: int) -> String:
	var card_id = String(tile.get("site_card", ""))
	if card_id != "":
		return card_id
	return _team_deck_card(team, 0)


func _site_card_for_team(key: Vector2i, tile: Dictionary, team: int, fallback_card_id: String) -> String:
	var site = _resolved_site(tile)
	if site != "barracks" and site != "hall":
		return fallback_card_id
	var site_seed = int(tile.get("site_roll_seed", BoardRules.site_seed_for_key(key)))
	var target_rarity = String(tile.get("site_target_rarity", ""))
	if target_rarity == "":
		target_rarity = "common"
	var roster = _team_deck(team)
	return _animal_camp_card_for_target_rarity(roster, target_rarity, site_seed, team)


func _defense_card_for_team(key: Vector2i, tile: Dictionary, team: int, _candidate_card_id: String = "") -> String:
	var site_seed = int(tile.get("site_roll_seed", BoardRules.site_seed_for_key(key)))
	var target_rarity = String(tile.get("site_target_rarity", ""))
	if target_rarity == "":
		target_rarity = "common"
	return _defense_card_for_target_rarity(target_rarity, site_seed, team)


func _defense_card_for_target_rarity(target_rarity: String, site_seed: int, team: int) -> String:
	return CardRules.defense_card_id_for_target_rarity(_defense_cards_in_team_deck(team), target_rarity, site_seed)


func _defense_cards_in_team_deck(team: int) -> Array:
	var result = []
	var added = {}
	for card_id in _team_deck(team):
		var id = String(card_id)
		if id == "" or added.has(id):
			continue
		var card = _card_by_id(id)
		if card.is_empty() or _card_kind(card) != CARD_KIND_DEFENSE:
			continue
		if not _can_spawn_building_card(team, id):
			continue
		result.append(card)
		added[id] = true
	return result


func _enemy_card_for_cost(cost: int, site_seed: int) -> String:
	return _deck_card_for_target_rarity(enemy_deck, "common", site_seed + cost, CARD_KIND_ANIMAL)


func _enemy_deck_card(index: int) -> String:
	if enemy_deck.is_empty():
		return "rabbit"
	return String(enemy_deck[index % enemy_deck.size()])


func _card_for_cost(cost: int, site_seed: int = 0) -> String:
	return _deck_card_for_target_rarity(deck, "common", site_seed + cost, CARD_KIND_ANIMAL)


func _card_for_tier_range(min_tier: int, max_tier: int, site_seed: int) -> String:
	return _deck_card_for_target_rarity(deck, _rarity_for_tier(max_tier), site_seed + min_tier * 17 + max_tier * 31, CARD_KIND_ANIMAL)


func _deck_card_for_target_rarity(roster: Array, target_rarity: String, site_seed: int, required_kind: String = "") -> String:
	for rarity in CardRules.rarity_search_order(target_rarity):
		var rank = _rarity_sort_rank(String(rarity))
		var options = []
		for card_id in roster:
			var id = String(card_id)
			if id == "":
				continue
			var card = _card_by_id(id)
			if not card.is_empty() and (required_kind == "" or _card_kind(card) == required_kind) and String(card.get("rarity", "common")) == rarity:
				options.append(id)
		if not options.is_empty():
			var pick_seed = absi(site_seed + rank * 97 + roster.size() * 13)
			return String(options[pick_seed % options.size()])
	return ""


func _all_card_ids_for_kind(kind: String) -> Array:
	var result = []
	for card in _all_cards_for_kind(kind):
		result.append(String(card.get("id", "")))
	return result


func _all_cards_for_kind(kind: String) -> Array:
	var result = []
	for card in cards:
		if _card_kind(card) == kind:
			result.append(card)
	return result


func _card_by_id(card_id: String) -> Dictionary:
	var known = int(card_indices_by_id.get(card_id, -1))
	if known >= 0 and known < cards.size() and cards[known].get("id", "") == card_id:
		return cards[known]
	for i in cards.size():
		var card: Dictionary = cards[i]
		if String(card.get("id", "")) == card_id:
			card_indices_by_id[card_id] = i
			return card
	return {}


func _tile_count(team: int) -> int:
	return BoardRules.tile_count(tiles, team)


func _building_count(team: int, building: String) -> int:
	return BoardRules.building_count(tiles, team, building)


func _building_hp(building: String, card_id: String = "", team: int = PLAYER) -> float:
	if building == "barracks" or building == "hall":
		var card = _card_by_id(card_id)
		if not card.is_empty():
			return float(_card_stats_for_team(card, team)["max_hp"]) * 3.0
	if building == "tower" or building == "mine":
		var card = _card_by_id(card_id)
		if not card.is_empty():
			return float(_card_stats_for_team(card, team)["max_hp"])
	return BoardRules.building_hp(building)


func _building_delay(building: String, team: int, card_id: String) -> float:
	var card_interval = -1.0
	if building == "barracks" or building == "hall" or building == "tower":
		var card = _card_by_id(card_id)
		if not card.is_empty():
			card_interval = float(_card_stats_for_team(card, team)["summon_interval_sec"])
	return BoardRules.building_delay(building, team, card_interval)


func _battle_reward_tickets(text: String) -> int:
	return int(ConfigDB.get_global("classic_win_reward_tickets", BATTLE_WIN_REWARD_TICKETS)) if text == "胜利" else int(ConfigDB.get_global("classic_loss_reward_tickets", BATTLE_LOSS_REWARD_TICKETS))


func _hold_battle_result() -> void:
	if not result_ack_pending:
		result_ack_delay = 0.35
	result_ack_pending = true
	game_over = true
	pause_open = false
	toast_timer = 0.0


func _finish_battle(text: String, play_audio: bool = true) -> void:
	if game_over:
		return
	result_text = text
	game_over = true
	_hold_battle_result()
	pause_open = false
	if play_audio:
		GameAudio.play_result("victory" if text == "胜利" else "defeat")
	_apply_rank_result(text == "胜利")
	_report_completed_battle(
		BattleAnalyticsContract.CLASSIC_RANKED_AI,
		classic_map_id,
		"win" if text == "胜利" else "loss",
		1 if text == "胜利" else 2
	)
	_rebuild_result_player_entries()
	if not battle_reward_given:
		battle_reward_given = true
		last_battle_reward_tickets = _battle_reward_tickets(text)
		gacha_tickets += last_battle_reward_tickets
		last_battle_reward_gold = reward_rng.randi_range(last_battle_reward_tickets * int(ConfigDB.get_global("classic_reward_gold_min_multiplier", 3)), last_battle_reward_tickets * int(ConfigDB.get_global("classic_reward_gold_max_multiplier", 5)))
		wallet_gold += last_battle_reward_gold
		_save_rank_database()
		account_profile_sync_timer = 0.0
		toast_timer = 0.0


func _play_base_destroy_result_audio(defeated_team: int, attacker: int) -> bool:
	var local_team = _local_control_team()
	if attacker == local_team:
		GameAudio.play_result("victory")
		return true
	if defeated_team == local_team:
		GameAudio.play_result("defeat")
		return true
	return false


func _is_multiplayer_team_alive(team: int) -> bool:
	return bool(multiplayer_alive.get(team, false))


func _active_multiplayer_teams() -> Array:
	if not room_active_team_ids.is_empty():
		return room_active_team_ids.duplicate()
	return _room_active_teams()


func _multiplayer_base_key(team: int) -> Vector2i:
	return room_base_keys.get(team, MultiplayerRules.INVALID_KEY)


func _original_multiplayer_base_team(key: Vector2i) -> int:
	for team in room_base_keys.keys():
		if room_base_keys[team] == key:	
			return int(team)
	return NEUTRAL


func _are_allies(team_a: int, team_b: int) -> bool:
	if team_a == NEUTRAL or team_b == NEUTRAL:
		return false
	if team_a == team_b:
		return true
	if battle_mode != BATTLE_MODE_MULTIPLAYER:
		return false
	if multiplayer_free_for_all:
		return false
	return (team_a >= 1 and team_a <= 3 and team_b >= 1 and team_b <= 3) or (team_a >= 4 and team_a <= 6 and team_b >= 4 and team_b <= 6)


func _multiplayer_side_for_team(team: int) -> int:
	if team >= 1 and team <= 3:
		return 0
	if team >= 4 and team <= 6:
		return 1
	return -1


func _multiplayer_alive_count() -> int:
	var count = 0
	for team in _active_multiplayer_teams():
		if _is_multiplayer_team_alive(team):
			count += 1
	return count


func _eliminate_multiplayer_team(defeated_team: int, attacker: int, captured_base_key: Vector2i = MultiplayerRules.INVALID_KEY, suppress_result_audio: bool = false) -> void:
	if battle_mode != BATTLE_MODE_MULTIPLAYER or defeated_team == NEUTRAL or not _is_multiplayer_team_alive(defeated_team):
		return
	if captured_base_key == MultiplayerRules.INVALID_KEY:
		captured_base_key = _multiplayer_base_key(defeated_team)
	multiplayer_alive[defeated_team] = false
	_clear_eliminated_team_units(defeated_team, attacker)
	_transfer_eliminated_territory(defeated_team, attacker, captured_base_key)
	if multiplayer_free_for_all:
		if defeated_team == _local_control_team():
			_toast("你已淘汰，等待结算")
		else:
			_toast("%d号玩家被淘汰" % defeated_team)
		if _multiplayer_alive_count() == 1:
			_finish_multiplayer_free_for_all(_multiplayer_timeout_placement(), not suppress_result_audio)
		return
	_toast("%d号玩家被淘汰" % defeated_team)
	var side_a_alive = _multiplayer_side_alive(0)
	var side_b_alive = _multiplayer_side_alive(1)
	if not side_a_alive and not side_b_alive:
		_finish_multiplayer_battle("draw", not suppress_result_audio)
	elif not side_a_alive:
		_finish_multiplayer_battle("loss", not suppress_result_audio)
	elif not side_b_alive:
		_finish_multiplayer_battle("win", not suppress_result_audio)


func _clear_eliminated_team_units(defeated_team: int, attacker: int) -> void:
	for i in range(units.size()):
		if int(units[i].get("team", NEUTRAL)) != defeated_team:
			continue
		if float(units[i].get("hp", 0.0)) > 0.0:
			_queue_unit_death_snapshot(units[i].duplicate(true), -1, attacker)
		units[i]["hp"] = 0.0
		units[i]["death_handled"] = true


func _transfer_eliminated_territory(defeated_team: int, attacker: int, captured_base_key: Vector2i) -> void:
	for key in tiles.keys():
		var tile: Dictionary = tiles[key]
		if key == captured_base_key:
			tiles[key] = BoardRules.as_captured_base(tile, attacker)
			continue
		var tile_team = int(tile.get("team", NEUTRAL))
		var is_defeated_locked_territory = tile_team == NEUTRAL and BoardRules.visual_owner(tile) == defeated_team
		if tile_team != defeated_team and not is_defeated_locked_territory:
			continue
		tiles[key] = BoardRules.as_conquered_locked(tile, attacker, _conquered_territory_site(key, tile))


func _conquered_territory_site(key: Vector2i, tile: Dictionary) -> Dictionary:
	var existing_site = String(tile.get("site", ""))
	var existing_cost = int(tile.get("site_cost", 0))
	if existing_site != "" and existing_cost > 0:
		return BoardRules.site_payload(existing_site, existing_cost)
	match String(tile.get("starting_resource", "")):
		"mine":
			return BoardRules.mine_site()
		"camp":
			return BoardRules.camp_site_for_cost(UNIT_LOW_PRICE)
	var regenerated_site = BoardRules.site_for_key(key, _board_cell_type_rows(), battle_layout_seed)
	if not regenerated_site.is_empty():
		return regenerated_site
	return BoardRules.site_payload("mystery", BoardRules.QUESTION_PRICE)


func _multiplayer_side_alive(side: int) -> bool:
	for team in _active_multiplayer_teams():
		if _multiplayer_side_for_team(int(team)) == side and _is_multiplayer_team_alive(int(team)):
			return true
	return false


func _multiplayer_side_alive_count(side: int) -> int:
	var count = 0
	for team in _active_multiplayer_teams():
		if _multiplayer_side_for_team(int(team)) == side and _is_multiplayer_team_alive(int(team)):
			count += 1
	return count


func _finish_multiplayer_battle(outcome: String, play_audio: bool = true) -> void:
	if game_over:
		return
	if not outcome in ["win", "draw", "loss"]:
		outcome = "draw"
	authority_room_result = outcome
	var local_outcome = _local_outcome_for_authority_result(outcome)
	room_result = local_outcome
	multiplayer_placement = 1 if local_outcome == "win" else (2 if local_outcome == "draw" else 3)
	result_text = "胜利" if local_outcome == "win" else ("平局" if local_outcome == "draw" else "失败")
	game_over = true
	_hold_battle_result()
	pause_open = false
	if play_audio:
		GameAudio.play_result("victory" if local_outcome == "win" else ("draw" if local_outcome == "draw" else "defeat"))
	if not _is_online_match_active():
		_report_completed_battle(
			BattleAnalyticsContract.multiplayer_type(room_players_per_side),
			room_map_id,
			local_outcome,
			multiplayer_placement
		)
	var reward = _room_result_rewards(local_outcome)
	last_multiplayer_star_delta = int(reward.get("star_delta", -1))
	last_battle_reward_tickets = int(reward.get("gacha_tickets", 1))
	if not battle_reward_given:
		battle_reward_given = true
		gacha_tickets += last_battle_reward_tickets
		_apply_multiplayer_rank_result(local_outcome, last_multiplayer_star_delta)
		_rebuild_result_player_entries()
		toast_timer = 0.0


func _finish_multiplayer_free_for_all(placement: int, play_audio: bool = true) -> void:
	if game_over:
		return
	multiplayer_placement = clampi(placement, 1, MultiplayerRules.TEAM_IDS.size())
	multiplayer_placements[_local_control_team()] = multiplayer_placement
	room_result = ""
	result_text = "第%d名" % multiplayer_placement
	game_over = true
	_hold_battle_result()
	pause_open = false
	if play_audio:
		GameAudio.play_result("victory" if multiplayer_placement == 1 else "defeat")
	if not _is_online_match_active():
		_report_completed_battle(
			BattleAnalyticsContract.FREE_FOR_ALL_6,
			room_map_id,
			"win" if multiplayer_placement == 1 else "loss",
			multiplayer_placement
		)
	var reward = MultiplayerRules.placement_rewards(multiplayer_placement)
	last_multiplayer_star_delta = int(reward.get("star_delta", -1))
	last_battle_reward_tickets = int(reward.get("gacha_tickets", 1))
	if not battle_reward_given:
		battle_reward_given = true
		gacha_tickets += last_battle_reward_tickets
		_apply_multiplayer_rank_result("win" if multiplayer_placement == 1 else "loss", last_multiplayer_star_delta)
		_rebuild_result_player_entries()
		toast_timer = 0.0


func _room_result_rewards(outcome: String) -> Dictionary:
	if outcome == "win":
		return {"star_delta": 3, "gacha_tickets": 5}
	if outcome == "draw":
		return {"star_delta": 0, "gacha_tickets": 2}
	return {"star_delta": -1, "gacha_tickets": 1}


func _report_completed_battle(
	battle_type: String,
	map_id: String,
	outcome: String,
	placement: int
) -> void:
	if local_battle_report_submitted or local_battle_report_id.is_empty():
		return
	if online_room_service == null or not bool(online_room_service.call("is_connected_to_server")):
		return
	if not online_room_service.has_method("report_completed_local_battle"):
		return
	local_battle_report_submitted = bool(online_room_service.call(
		"report_completed_local_battle",
		battle_type,
		map_id,
		outcome,
		placement,
		local_battle_report_id
	))


func _apply_multiplayer_rank_result(outcome: String, star_delta: int) -> void:
	var profile = RankingRules.normalize_profile(_player_profile())
	if active_match_rank_key == "":
		var match_rank_state = RankingRules.rank_state_for_profile(profile)
		active_match_rank_key = String(match_rank_state["key"])
		active_match_player_stars = int(match_rank_state["stars"])
	var result = RankingRules.star_result_for_delta(String(profile["rank_key"]), int(profile["stars"]), star_delta)
	profile["rank_key"] = String(result["new_rank"]["key"])
	profile["stars"] = int(result["new_rank"]["stars"])
	profile["matches"] = int(profile.get("matches", 0)) + 1
	if outcome == "win":
		profile["wins"] = int(profile.get("wins", 0)) + 1
	elif outcome == "loss":
		profile["losses"] = int(profile.get("losses", 0)) + 1
	rank_db["player"] = profile
	last_rank_result = result
	if outcome == "win":
		_record_victory_mirror(active_match_rank_key, active_match_player_stars)
	_save_rank_database()


func _rebuild_result_player_entries() -> void:
	result_player_entries.clear()
	result_players_scroll = 0.0
	if battle_mode == BATTLE_MODE_CLASSIC:
		_build_classic_result_entries()
		return
	var local_team = _local_control_team()
	var fallback_rank = RankingRules.rank_state_for_key_and_stars(
		active_match_rank_key if active_match_rank_key != "" else String(_player_rank_state()["key"]),
		active_match_player_stars if active_match_rank_key != "" else int(_player_rank_state()["stars"])
	)
	var live_ranking = _multiplayer_live_ranking()
	for live_entry in live_ranking:
		var team = int(live_entry.get("team", NEUTRAL))
		if not multiplayer_placements.has(team):
			multiplayer_placements[team] = int(live_entry.get("rank", result_player_entries.size() + 1))
	if multiplayer_free_for_all:
		multiplayer_placements[local_team] = multiplayer_placement
	for team_value in _active_multiplayer_teams():
		var team = int(team_value)
		var placement = int(multiplayer_placements.get(team, _multiplayer_team_rank(team)))
		var team_outcome = _result_outcome_for_team(team, local_team)
		var star_delta = int(MultiplayerRules.placement_rewards(placement).get("star_delta", -1)) if multiplayer_free_for_all else int(_room_result_rewards(team_outcome).get("star_delta", -1))
		var old_rank = _result_rank_state_for_team(team, fallback_rank)
		var new_rank = RankingRules.star_result_for_delta(String(old_rank["key"]), int(old_rank["stars"]), star_delta)["new_rank"]
		if team == local_team and not last_rank_result.is_empty():
			old_rank = last_rank_result.get("old_rank", old_rank)
			new_rank = last_rank_result.get("new_rank", new_rank)
		result_player_entries.append(_result_player_entry(
			team,
			placement,
			_result_player_name_for_team(team),
			team == local_team,
			old_rank,
			new_rank,
			star_delta
		))
	result_player_entries.sort_custom(func(a: Dictionary, b: Dictionary): return int(a.get("placement", 99)) < int(b.get("placement", 99)))


func _build_classic_result_entries() -> void:
	var local_won = result_text == "胜利"
	var local_old = last_rank_result.get("old_rank", RankingRules.rank_state_for_key_and_stars(active_match_rank_key, active_match_player_stars))
	var local_new = last_rank_result.get("new_rank", local_old)
	result_player_entries.append(_result_player_entry(PLAYER, 1 if local_won else 2, _online_player_name(), true, local_old, local_new, 1 if local_won else -1))
	var opponent_old = RankingRules.rank_state_for_key_and_stars(
		String(active_match_mirror.get("rank_key", active_match_rank_key)),
		int(active_match_mirror.get("stars", active_match_player_stars))
	)
	var opponent_delta = -1 if local_won else 1
	var opponent_new = RankingRules.star_result_for_delta(String(opponent_old["key"]), int(opponent_old["stars"]), opponent_delta)["new_rank"]
	result_player_entries.append(_result_player_entry(ENEMY, 2 if local_won else 1, String(active_match_mirror.get("name", "对手")), false, opponent_old, opponent_new, opponent_delta))
	result_player_entries.sort_custom(func(a: Dictionary, b: Dictionary): return int(a.get("placement", 99)) < int(b.get("placement", 99)))


func _result_outcome_for_team(team: int, local_team: int) -> String:
	if multiplayer_free_for_all:
		return "win" if int(multiplayer_placements.get(team, 99)) == 1 else "loss"
	var same_side = _multiplayer_side_for_team(team) == _multiplayer_side_for_team(local_team)
	if room_result == "draw":
		return "draw"
	if same_side:
		return room_result
	return "loss" if room_result == "win" else "win"


func _result_player_name_for_team(team: int) -> String:
	for slot_value in online_room_slots:
		if typeof(slot_value) == TYPE_DICTIONARY and int((slot_value as Dictionary).get("team_id", NEUTRAL)) == team:
			var slot_name = String((slot_value as Dictionary).get("display_name", "")).strip_edges()
			if slot_name != "":
				return _room_human_display_name(slot_value) if String(slot_value.get("kind", "")) == "human" else PlayerDisplayName.resolve(slot_name)
	if room_human_teams.has(team):
		return String(room_human_teams[team])
	return _automated_player_name_for_team(team)


func _automated_player_name_for_team(team: int) -> String:
	return PlayerNameLibrary.name_for_index(battle_match_seed + team)


func _result_rank_state_for_team(team: int, fallback_rank: Dictionary) -> Dictionary:
	for slot_value in online_room_slots:
		if typeof(slot_value) != TYPE_DICTIONARY:
			continue
		var slot: Dictionary = slot_value
		if int(slot.get("team_id", NEUTRAL)) != team:
			continue
		return RankingRules.rank_state_for_key_and_stars(
			String(slot.get("rank_key", fallback_rank.get("key", "bronze"))),
			int(slot.get("rank_stars", fallback_rank.get("stars", 1)))
		)
	return fallback_rank


func _result_player_entry(team: int, placement: int, player_name: String, is_local: bool, old_rank: Dictionary, new_rank: Dictionary, star_delta: int) -> Dictionary:
	return {
		"team": team,
		"placement": maxi(1, placement),
		"name": PlayerDisplayName.resolve(player_name),
		"is_local": is_local,
		"old_rank_display": String(old_rank.get("display", RankingRules.display_for_key_and_stars(String(old_rank.get("key", "bronze")), int(old_rank.get("stars", 1))))),
		"new_rank_display": String(new_rank.get("display", RankingRules.display_for_key_and_stars(String(new_rank.get("key", "bronze")), int(new_rank.get("stars", 1))))),
		"star_delta": star_delta,
	}


func _result_other_entries() -> Array:
	var others = []
	for entry in result_player_entries:
		if not bool(entry.get("is_local", false)):
			others.append(entry)
	return others


func _result_other_players_rect() -> Rect2:
	return Rect2(92, 468, 536, 276)


func _result_reward_rect() -> Rect2:
	return Rect2(92, 764, 536, 116)


func _result_return_rect() -> Rect2:
	return Rect2(190, 900, 340, 64)


func _result_players_max_scroll() -> float:
	var content_height = float(_result_other_entries().size()) * (RESULT_PLAYER_ROW_HEIGHT + RESULT_PLAYER_ROW_GAP) - RESULT_PLAYER_ROW_GAP
	return maxf(0.0, content_height - _result_other_players_rect().size.y)


func _scroll_result_players(delta: float) -> void:
	result_players_scroll = clampf(result_players_scroll + delta, 0.0, _result_players_max_scroll())


func _multiplayer_timeout_result() -> String:
	var comparison = _compare_multiplayer_side_scores(
		_multiplayer_side_score(0),
		_multiplayer_side_score(1)
	)
	if comparison > 0:
		return "win"
	if comparison < 0:
		return "loss"
	return "draw"


func _multiplayer_timeout_placement() -> int:
	var scores = _multiplayer_live_ranking()
	multiplayer_placements.clear()
	var local_placement = maxi(1, _active_multiplayer_teams().size())
	for index in range(scores.size()):
		var team = int(scores[index].get("team", NEUTRAL))
		multiplayer_placements[team] = index + 1
		if team == _local_control_team():
			local_placement = index + 1
	return local_placement


func _multiplayer_live_ranking() -> Array:
	var owned = {}
	for key in tiles:
		var team = BoardRules.visual_owner(tiles[key])
		owned[team] = int(owned.get(team, 0)) + 1
	var scores = []
	for team in _active_multiplayer_teams():
		var alive = _is_multiplayer_team_alive(int(team))
		scores.append({
			"team": int(team),
			"alive": alive,
			"tiles": int(owned.get(int(team), 0)) if alive else 0,
		})
	scores.sort_custom(Callable(self, "_is_multiplayer_tile_score_before"))
	for index in range(scores.size()):
		scores[index]["rank"] = index + 1
	return scores


func _multiplayer_tile_score(team: int) -> int:
	if not _is_multiplayer_team_alive(team):
		return 0
	var count = 0
	for key in tiles:
		if BoardRules.visual_owner(tiles[key]) == team:
			count += 1
	return count


func _multiplayer_side_visual_tile_count(side: int) -> int:
	if side not in [0, 1]:
		return 0
	var count = 0
	for tile_value in tiles.values():
		if typeof(tile_value) != TYPE_DICTIONARY:
			continue
		var tile: Dictionary = tile_value
		if _multiplayer_side_for_team(BoardRules.visual_owner(tile)) == side:
			count += 1
	return count


func _multiplayer_side_team_ids(side: int) -> Array:
	var team_ids = []
	for team in _active_multiplayer_teams():
		if _multiplayer_side_for_team(int(team)) == side:
			team_ids.append(int(team))
	return team_ids


func _multiplayer_team_scoreboard_entries() -> Array:
	var local_side = _multiplayer_side_for_team(_local_control_team())
	var entries = []
	for side in [0, 1]:
		var team_ids = _multiplayer_side_team_ids(side)
		var team_colors = []
		for team in team_ids:
			team_colors.append(_team_color(int(team)))
		entries.append({
			"side": side,
			"team_ids": team_ids,
			"team_colors": team_colors,
			"tiles": _multiplayer_side_visual_tile_count(side),
			"is_local": side == local_side,
		})
	return entries


func _multiplayer_side_scoreboard_accent(side: int) -> Color:
	var team_ids = _multiplayer_side_team_ids(side)
	if team_ids.is_empty():
		return COLOR_RED if side == 0 else COLOR_BLUE
	var total = Color(0.0, 0.0, 0.0)
	for team in team_ids:
		var color = _team_color(int(team))
		total.r += color.r
		total.g += color.g
		total.b += color.b
	return Color(total.r / team_ids.size(), total.g / team_ids.size(), total.b / team_ids.size())


func _multiplayer_team_rank(team: int, ranking: Array = []) -> int:
	for entry in (_multiplayer_live_ranking() if ranking.is_empty() else ranking):
		if int(entry.get("team", NEUTRAL)) == team:
			return int(entry.get("rank", 0))
	return 0


func _is_multiplayer_tile_score_before(a: Dictionary, b: Dictionary) -> bool:
	if int(a.get("tiles", 0)) != int(b.get("tiles", 0)):
		return int(a.get("tiles", 0)) > int(b.get("tiles", 0))
	return int(a.get("team", 99)) < int(b.get("team", 99))


func _multiplayer_side_score(side: int) -> Dictionary:
	var score = {"alive_bases": 0, "base_hp": 0.0, "tiles": 0, "buildings": 0}
	for team in _active_multiplayer_teams():
		if _multiplayer_side_for_team(int(team)) != side:
			continue
		if _is_multiplayer_team_alive(int(team)):
			score["alive_bases"] = int(score["alive_bases"]) + 1
		score["base_hp"] = float(score["base_hp"]) + _original_base_hp(int(team))
		score["tiles"] = int(score["tiles"]) + _tile_count(int(team))
		for building in ["base", "mine", "tower", "barracks", "hall"]:
			score["buildings"] = int(score["buildings"]) + _building_count(int(team), building)
	return score


func _original_base_hp(team: int) -> float:
	var base_tile = tiles.get(_multiplayer_base_key(team), {})
	if typeof(base_tile) != TYPE_DICTIONARY:
		return 0.0
	if int(base_tile.get("team", NEUTRAL)) != team or String(base_tile.get("building", "")) != "base":
		return 0.0
	return maxf(0.0, float(base_tile.get("hp", 0.0)))


func _compare_multiplayer_side_scores(side_a: Dictionary, side_b: Dictionary) -> int:
	for key in ["alive_bases", "base_hp", "tiles", "buildings"]:
		var a_value = float(side_a.get(key, 0.0))
		var b_value = float(side_b.get(key, 0.0))
		if is_equal_approx(a_value, b_value):
			continue
		return 1 if a_value > b_value else -1
	return 0


func _apply_rank_result(won: bool) -> void:
	var profile = RankingRules.normalize_profile(_player_profile())
	if active_match_rank_key == "":
		var match_rank_state = RankingRules.rank_state_for_profile(profile)
		active_match_rank_key = String(match_rank_state["key"])
		active_match_player_stars = int(match_rank_state["stars"])
	if active_match_mirror.is_empty():
		active_match_mirror = _generated_match_mirror(active_match_rank_key)
	var result = RankingRules.star_result(String(profile["rank_key"]), int(profile["stars"]), won)
	profile["rank_key"] = String(result["new_rank"]["key"])
	profile["stars"] = int(result["new_rank"]["stars"])
	profile["matches"] = int(profile.get("matches", 0)) + 1
	if won:
		profile["wins"] = int(profile.get("wins", 0)) + 1
	else:
		profile["losses"] = int(profile.get("losses", 0)) + 1
	rank_db["player"] = profile
	last_rank_result = result
	if won:
		_record_victory_mirror(active_match_rank_key, active_match_player_stars)
	_save_rank_database()


func _record_victory_mirror(rank_key: String, match_stars: int) -> void:
	_ensure_rank_database_shape()
	var deck_snapshot = _snapshot_deck()
	var card_rarities = RankMirrorRules.card_rarities_from_cards(cards)
	if not RankMirrorRules.should_record_deck(deck_snapshot, card_rarities, rank_key):
		return
	var mirrors = rank_db["mirrors"]
	if not mirrors.has(rank_key) or typeof(mirrors[rank_key]) != TYPE_ARRAY:
		mirrors[rank_key] = []
	var signature = RankAIDecks.deck_signature(deck_snapshot)
	if signature.is_empty():
		return
	var rank_state = RankingRules.rank_state_for_key_and_stars(rank_key, match_stars)
	var profile = _player_profile()
	var now = int(Time.get_unix_time_from_system())
	var mirror = {
		"mirror_id": "local_%d_%d" % [now, randi()],
		"player_id": String(profile.get("player_id", "local_player")),
		"name": String(profile.get("name", "玩家")) + "镜像",
		"rank_key": rank_key,
		"rank_display": String(rank_state["display"]),
		"stars": int(rank_state["stars"]),
		"elo": int(rank_state["elo"]),
		"deck": deck_snapshot,
		"card_levels": _snapshot_card_levels(),
		"created_at_unix": now,
	}
	for index in range(mirrors[rank_key].size()):
		var candidate = mirrors[rank_key][index]
		if typeof(candidate) != TYPE_DICTIONARY or RankAIDecks.deck_signature(candidate.get("deck", [])) != signature:
			continue
		mirror["mirror_id"] = String(candidate.get("mirror_id", mirror["mirror_id"]))
		mirrors[rank_key][index] = mirror
		rank_db["mirrors"] = mirrors
		return
	mirrors[rank_key].append(mirror)
	while mirrors[rank_key].size() > MIRROR_LIMIT_PER_RANK:
		mirrors[rank_key].remove_at(0)
	rank_db["mirrors"] = mirrors


func _snapshot_deck() -> Array:
	var result = []
	for card_id in deck:
		var id = String(card_id)
		if id != "":
			result.append(id)
	return result


func _snapshot_card_levels() -> Dictionary:
	var result = {}
	for card_id in deck:
		var id = String(card_id)
		if id != "":
			result[id] = _card_level(id)
	return result


func _roll_gacha() -> Dictionary:
	var card = GachaService.roll(cards, CardRules.GACHA_RATES, randf() * 100.0, randi())
	if card.is_empty():
		return {}
	var card_id = String(card["id"])
	if _card_total_count(card_id) == 0 and _card_kind(card) == CARD_KIND_ANIMAL:
		gacha_new_card_ids[card_id] = true
	var inventory = GachaService.apply_reward(card_counts, card_levels, card)
	card_counts = inventory["counts"]
	card_levels = inventory["levels"]
	_ensure_deck_valid()
	return card


func _roll_rarity() -> String:
	return CardRules.roll_rarity(randf() * 100.0)


func _ensure_gacha():
	if gacha_view == null:
		gacha_view = GachaView.new(self)
	return gacha_view


func _handle_gacha_tap(pos: Vector2) -> void:
	_ensure_gacha().tap(pos)


func _draw_gacha_rewards(count: int) -> void:
	if count <= 0 or _is_gacha_animating(): return
	if gacha_tickets < count:
		GameAudio.play_sfx("ui_error")
		_toast("抽卡券不足")
		return
	gacha_tickets -= count
	gacha_detail_card_id = ""
	last_gacha_cards.clear()
	gacha_pending_cards.clear()
	gacha_card_flip_timers.clear()
	gacha_new_card_ids.clear()
	for i in range(count):
		var card = _roll_gacha()
		if card.is_empty():
			continue
		gacha_pending_cards.append(String(card["id"]))
		selected_card_id = String(card["id"])
	if gacha_pending_cards.is_empty():
		return
	GameAudio.play_sfx("gacha_open")
	_ensure_gacha().begin_draw(gacha_pending_cards)
	gacha_fx_timer = GACHA_FX_SECONDS
	gacha_reveal_timer = 0.0


func _is_gacha_animating() -> bool:
	return _new_hero_reveal_active() or gacha_fx_timer > 0.0 or not gacha_pending_cards.is_empty() or _has_active_gacha_flip()


func _new_hero_reveal_active() -> bool:
	return gacha_hero_reveal != null and gacha_hero_reveal.active()


func _has_active_gacha_flip() -> bool:
	for timer in gacha_card_flip_timers:
		if float(timer) > 0.0:
			return true
	return false


func _update_gacha_animation(delta: float) -> void:
	if _new_hero_reveal_active():
		gacha_hero_reveal.update(delta)
		return
	for i in range(gacha_card_flip_timers.size()):
		gacha_card_flip_timers[i] = maxf(0.0, float(gacha_card_flip_timers[i]) - delta)
	if gacha_fx_timer > 0.0:
		gacha_fx_timer = maxf(0.0, gacha_fx_timer - delta)
		if gacha_fx_timer <= 0.0:
			_reveal_next_gacha_card()
		return
	if gacha_pending_cards.is_empty():
		return
	gacha_reveal_timer -= delta
	if gacha_reveal_timer <= 0.0:
		_reveal_next_gacha_card()


func _reveal_next_gacha_card() -> void:
	if gacha_pending_cards.is_empty():
		return
	var card_id = String(gacha_pending_cards.pop_front())
	last_gacha_cards.append(card_id)
	GameAudio.play_sfx("gacha_reveal")
	gacha_card_flip_timers.append(GACHA_CARD_FLIP_SECONDS)
	selected_card_id = card_id
	var first_animal = gacha_new_card_ids.has(card_id)
	var card = _card_by_id(card_id)
	var single_animal = gacha_pending_cards.is_empty() and last_gacha_cards.size() == 1 and CardRules.is_animal_card(card)
	if first_animal or single_animal:
		gacha_new_card_ids.erase(card_id)
		if gacha_hero_reveal == null:
			gacha_hero_reveal = GachaNewHeroReveal.new(self)
			gacha_hero_reveal.hero_revealed.connect(_on_gacha_new_hero_revealed)
		if first_animal:
			gacha_hero_reveal.enqueue(card)
		else:
			gacha_card_flip_timers[0] = 0.0
			gacha_hero_reveal.show_repeat(card)
	if gacha_pending_cards.is_empty():
		_toast("获得%d张卡牌" % last_gacha_cards.size())
	else:
		gacha_reveal_timer = GACHA_CARD_REVEAL_INTERVAL


func _on_gacha_new_hero_revealed(_card: Dictionary) -> void:
	# Both the two-second reveal and a player tap emit this single transition.
	GameAudio.play_sfx("gacha_new_hero")


func _handle_deck_tap(pos: Vector2) -> void:
	if _animal_motion_gallery_button_rect().has_point(pos):
		_open_animal_motion_gallery()
		return
	for i in range(DECK_SIZE):
		if _deck_slot_rect(i).has_point(pos):
			if pending_equip_card_id != "":
				_equip_pending_card_to_slot(i)
			else:
				selected_slot = i
				_show_card_detail(String(deck[i]))
			return

	if _equip_button_rect().has_point(pos) and _can_show_equip_button(selected_card_id):
		_start_equip_selected_card()
		return

	if _upgrade_button_rect().has_point(pos):
		_try_upgrade_selected_card()
		return

	var card = _collection_card_at(pos)
	if card.is_empty():
		return
	var card_id = String(card["id"])
	selected_slot = -1
	_show_card_detail(card_id)
	if _card_total_count(card_id) <= 0:
		_toast("尚未拥有该卡牌")


func _show_card_detail(card_id: String) -> void:
	selected_card_id = card_id
	pending_equip_card_id = ""
	detail_pulse_timer = DETAIL_PULSE_SECONDS
	GameAudio.play_sfx("card_select")


func _start_equip_selected_card() -> void:
	var card_id = selected_card_id
	if card_id == "":
		return
	if _card_total_count(card_id) <= 0:
		GameAudio.play_sfx("ui_error")
		_toast("尚未拥有该卡牌")
		return
	if _is_card_in_deck(card_id):
		GameAudio.play_sfx("ui_error")
		_toast("已在出战编组")
		return
	pending_equip_card_id = card_id
	detail_pulse_timer = DETAIL_PULSE_SECONDS
	GameAudio.play_sfx("ui_confirm")
	_toast("选择要替换的出战动物")


func _equip_pending_card_to_slot(slot_index: int) -> void:
	if pending_equip_card_id == "" or slot_index < 0 or slot_index >= deck.size():
		return
	var card_id = pending_equip_card_id
	var candidate_deck = deck.duplicate()
	candidate_deck[slot_index] = card_id
	if not _deck_meets_required_cards(candidate_deck):
		GameAudio.play_sfx("ui_error")
		if not _deck_has_mine(candidate_deck):
			_toast("编组必须保留金矿卡")
		else:
			_toast("绿色防御塔必须在卡组中，否则会变成空地")
		return
	deck[slot_index] = card_id
	selected_slot = slot_index
	selected_card_id = card_id
	pending_equip_card_id = ""
	detail_pulse_timer = DETAIL_PULSE_SECONDS
	GameAudio.play_sfx("ui_confirm")
	_toast("已加入出战编组")


func _handle_nav(pos: Vector2) -> bool:
	if screen == SCREEN_GACHA and _is_gacha_animating():
		for index in range(NAV_ITEMS.size()):
			if _nav_rect(index).has_point(pos): return true
	for i in range(NAV_ITEMS.size()):
		if not _nav_rect(i).has_point(pos):
			continue
		var item = NAV_ITEMS[i]
		if bool(item.get("locked", false)):
			GameAudio.play_sfx("ui_error")
			_toast(String(item["label"]) + "暂未开放")
			return true
		var id = String(item["id"])
		if id != SCREEN_ROOM:
			_release_online_room_code_focus()
		var route = page_router.go_to(id)
		if not bool(route.get("ok", false)):
			GameAudio.play_sfx("ui_error")
			return true
		if id == SCREEN_HOME:
			screen = SCREEN_HOME
			_ensure_home().enter()
		elif id == SCREEN_DECK:
			screen = SCREEN_DECK
		elif id == SCREEN_GACHA:
			screen = SCREEN_GACHA
			_ensure_gacha().enter()
			gacha_detail_card_id = ""
			pending_equip_card_id = ""
		elif id == SCREEN_LOBBY:
			screen = SCREEN_LOBBY
			pending_equip_card_id = ""
		elif id == SCREEN_ROOM:
			screen = SCREEN_ROOM
			pending_equip_card_id = ""
			_ensure_online_room_connection()
		GameAudio.play_sfx("ui_click")
		return true
	return false


func _handle_room_tap(pos: Vector2) -> void:
	for players_per_side in range(1, 4):
		if _room_mode_rect(players_per_side).has_point(pos):
			_set_room_size(players_per_side)
			return
	if not online_room_active:
		if _room_online_create_rect().has_point(pos):
			_request_online_create_room()
			return
		if _room_online_code_input_rect().has_point(pos):
			GameAudio.play_sfx("ui_click")
			_focus_online_room_code_input()
			return
		if _room_online_join_rect().has_point(pos):
			_request_online_join()
			return
		if _room_online_retry_rect().has_point(pos):
			online_connection_state = "offline"
			_ensure_online_room_connection()
			return
		if _room_entry_ai_fill_rect().has_point(pos):
			room_fill_with_ai = not room_fill_with_ai
			GameAudio.play_sfx("ui_click")
			return
		return
	if _room_code_copy_rect().has_point(pos):
		DisplayServer.clipboard_set(room_invite_code)
		GameAudio.play_sfx("ui_confirm")
		_toast("房间码已复制")
		return
	if _room_leave_rect().has_point(pos):
		online_room_service.call("leave_room")
		return
	for side_index in range(2):
		for slot_index in range(3):
			var team = (1 if side_index == 0 else 4) + slot_index
			if _room_slot_rect(side_index, slot_index).has_point(pos):
				if room_active_team_ids.has(team) and team != local_team_id:
					online_room_service.call("move_to_slot", team)
				return
	if _room_ai_fill_rect().has_point(pos):
		if not online_room_is_host:
			_toast("只有房主可以设置随机补位")
			return
		online_room_service.call("update_room_options", {
			"players_per_side": room_players_per_side,
			"fill_with_ai": not room_fill_with_ai,
		})
		return
	if _room_primary_action_rect().has_point(pos):
		if not online_room_pending_action.is_empty():
			return
		if online_room_is_host:
			if not _room_can_start():
				_toast(_room_start_block_message())
				return
			if _online_room_host_ready_sync_needed():
				if not bool(online_room_service.call("set_ready", true)):
					_toast("房主准备状态同步失败，请重试")
					return
			if bool(online_room_service.call("start_room")):
				_begin_online_room_action("start_room")
				GameAudio.play_sfx("ui_click")
			return
		if bool(online_room_service.call("set_ready", not online_room_ready)):
			_begin_online_room_action("set_ready")
			GameAudio.play_sfx("ui_click")
		return


func _ensure_deck_valid() -> void:
	var owned = _owned_card_ids()
	if owned.is_empty():
		return
	var required_owned = []
	for required_id in _mandatory_card_ids():
		if _card_total_count(required_id) > 0:
			required_owned.append(required_id)
	deck = DeckService.normalize(deck, owned, DECK_SIZE, required_owned, true)


func _force_card_into_deck(card_id: String) -> void:
	if deck.is_empty():
		return
	for i in range(deck.size() - 1, -1, -1):
		var current_id = String(deck[i])
		if current_id == card_id:
			return
		if current_id == MINE_CARD_ID:
			continue
		if _is_defense_card_id(current_id) and not _is_defense_card_id(card_id) and _deck_defense_count(deck) <= 1:
			continue
		deck[i] = card_id
		return


func _scroll_deck(amount: float) -> void:
	deck_scroll = clampf(deck_scroll + amount, 0.0, _collection_max_scroll_for_count(_available_collection_cards().size()))


func _collection_view_rect() -> Rect2:
	var frame = _collection_frame_rect()
	return Rect2(frame.position + Vector2(20, 14), frame.size - Vector2(40, 28))

func _collection_frame_rect() -> Rect2:
	return Rect2(34, 714, 652, 414)


func _collection_content_height(count: int) -> float:
	if count <= 0:
		return 0.0
	var rows = ceili(float(count) / float(COLLECTION_COLUMNS))
	return COLLECTION_CARD_SIZE.y + float(rows - 1) * (COLLECTION_CARD_SIZE.y + COLLECTION_CARD_GAP.y)


func _collection_max_scroll_for_count(count: int) -> float:
	return maxf(0.0, _collection_content_height(count) - _collection_view_rect().size.y)


func _collection_card_rect(index: int, origin: Vector2) -> Rect2:
	var col = index % COLLECTION_COLUMNS
	var row = floori(float(index) / float(COLLECTION_COLUMNS))
	var step = COLLECTION_CARD_SIZE + COLLECTION_CARD_GAP
	return Rect2(origin + Vector2(float(col) * step.x, float(row) * step.y), COLLECTION_CARD_SIZE)


func _collection_card_at(pos: Vector2) -> Dictionary:
	var collection_view = _collection_view_rect()
	if not collection_view.has_point(pos):
		return {}
	var collection_cards = _available_collection_cards()
	var origin = Vector2(collection_view.position.x, collection_view.position.y - deck_scroll)
	for i in range(collection_cards.size()):
		var rect = _collection_card_rect(i, origin)
		if rect.has_point(pos):
			return collection_cards[i]
	return {}


func _draw_lobby_screen() -> void:
	_draw_top_bar()
	_draw_text_center("丛林法则", Rect2(40, 66, 640, 64), 46, HanddrawnSkin.INK)
	var scene_rect = Rect2(58, 144, 604, 680)
	draw_style_box(HanddrawnSkin.panel(HanddrawnSkin.INK), scene_rect)
	_draw_forest(scene_rect.grow(-4))
	_draw_rank_castle(Rect2(224, 218, 272, 280))
	_draw_lobby_deck_animals(scene_rect.grow(-34))
	_draw_rank_panel(Rect2(58, 842, 604, 92))
	_cta(_start_rect(), "单人对战", true)
	_draw_lobby_multiplayer_button()


func _setup_account_fields() -> void:
	account_username_field = LineEdit.new()
	account_username_field.name = "AccountUsernameField"
	account_username_field.placeholder_text = "输入用户名（2-16位）"
	account_username_field.max_length = AccountIdentityRules.USERNAME_MAX_LENGTH
	account_username_field.focus_mode = Control.FOCUS_ALL
	account_username_field.mouse_filter = Control.MOUSE_FILTER_STOP
	account_username_field.virtual_keyboard_enabled = true
	account_username_field.virtual_keyboard_show_on_focus = true
	account_username_field.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_DEFAULT
	account_username_field.add_theme_font_size_override("font_size", 22)
	account_username_field.text_submitted.connect(_on_account_username_text_submitted)
	add_child(account_username_field)
	account_name_field = LineEdit.new()
	account_name_field.name = "AccountNameField"
	account_name_field.placeholder_text = "输入账号（3-32位）"
	account_name_field.max_length = 32
	account_name_field.focus_mode = Control.FOCUS_ALL
	account_name_field.mouse_filter = Control.MOUSE_FILTER_STOP
	account_name_field.virtual_keyboard_enabled = true
	account_name_field.virtual_keyboard_show_on_focus = true
	account_name_field.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_DEFAULT
	account_name_field.add_theme_font_size_override("font_size", 22)
	account_name_field.text_submitted.connect(_on_account_name_text_submitted)
	add_child(account_name_field)
	account_password_field = LineEdit.new()
	account_password_field.name = "AccountPasswordField"
	account_password_field.placeholder_text = "输入密码（8-72位）"
	account_password_field.max_length = 72
	account_password_field.secret = true
	account_password_field.focus_mode = Control.FOCUS_ALL
	account_password_field.mouse_filter = Control.MOUSE_FILTER_STOP
	account_password_field.virtual_keyboard_enabled = true
	account_password_field.virtual_keyboard_show_on_focus = true
	account_password_field.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_PASSWORD
	account_password_field.add_theme_font_size_override("font_size", 22)
	account_password_field.text_submitted.connect(_on_account_password_text_submitted)
	add_child(account_password_field)
	for field in [account_username_field, account_name_field, account_password_field]:
		_apply_handdrawn_input_theme(field)
	_set_account_fields_visible(false)


func _apply_handdrawn_input_theme(field: LineEdit) -> void:
	var normal = HanddrawnSkin.panel(Color("ede7d8"), 9, false).duplicate()
	normal.set_border_width_all(2)
	normal.content_margin_left = 12
	normal.content_margin_right = 12
	var focus = normal.duplicate()
	focus.bg_color = HanddrawnSkin.RAISED
	focus.border_color = Color("b78321")
	focus.set_border_width_all(3)
	field.add_theme_stylebox_override("normal", normal)
	field.add_theme_stylebox_override("read_only", normal)
	field.add_theme_stylebox_override("focus", focus)
	field.add_theme_font_override("font", font)
	field.add_theme_color_override("font_color", HanddrawnSkin.INK)
	field.add_theme_color_override("font_uneditable_color", Color("675e51"))
	field.add_theme_color_override("caret_color", HanddrawnSkin.INK)
	field.add_theme_color_override("font_placeholder_color", Color("675e51"))


func _on_account_username_text_submitted(_value: String) -> void:
	_submit_account_identity()


func _on_account_name_text_submitted(_value: String) -> void:
	_focus_account_field(account_password_field)


func _on_account_password_text_submitted(_value: String) -> void:
	_submit_account_login(false)


func _focus_account_field(field: LineEdit) -> void:
	if field == null or not field.visible:
		return
	_update_account_fields_layout()
	field.grab_focus()
	field.caret_column = field.text.length()


func _release_account_field_focus() -> void:
	for field in [account_username_field, account_name_field, account_password_field]:
		if field != null and field.has_focus():
			field.release_focus()
	if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
		DisplayServer.virtual_keyboard_hide()


func _setup_online_room_code_field() -> void:
	online_room_code_field = LineEdit.new()
	online_room_code_field.name = "OnlineRoomCodeField"
	online_room_code_field.placeholder_text = "点击输入6位数字"
	online_room_code_field.max_length = ONLINE_ROOM_CODE_LENGTH
	online_room_code_field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	online_room_code_field.focus_mode = Control.FOCUS_ALL
	online_room_code_field.mouse_filter = Control.MOUSE_FILTER_STOP
	online_room_code_field.virtual_keyboard_enabled = true
	online_room_code_field.virtual_keyboard_show_on_focus = true
	online_room_code_field.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	online_room_code_field.add_theme_color_override("font_color", COLOR_PURPLE)
	online_room_code_field.add_theme_color_override("caret_color", COLOR_PURPLE)
	online_room_code_field.add_theme_color_override("font_placeholder_color", Color(COLOR_PURPLE, 0.78))
	var normal_style = StyleBoxFlat.new()
	normal_style.bg_color = Color(1.0, 0.96, 0.83)
	normal_style.border_color = COLOR_LINE
	normal_style.set_border_width_all(4)
	normal_style.set_corner_radius_all(2)
	normal_style.content_margin_left = 12.0
	normal_style.content_margin_right = 12.0
	var focus_style = normal_style.duplicate()
	focus_style.border_color = COLOR_ORANGE
	focus_style.set_border_width_all(5)
	online_room_code_field.add_theme_stylebox_override("normal", normal_style)
	online_room_code_field.add_theme_stylebox_override("focus", focus_style)
	_apply_handdrawn_input_theme(online_room_code_field)
	online_room_code_field.text_changed.connect(_on_online_room_code_text_changed)
	online_room_code_field.text_submitted.connect(_on_online_room_code_text_submitted)
	add_child(online_room_code_field)
	_update_online_room_code_field_layout()


func _online_room_code_field_should_show() -> bool:
	return screen == SCREEN_ROOM and not online_room_active and not account_center_open


func _update_online_room_code_field_layout() -> void:
	if online_room_code_field == null:
		return
	var should_show = _online_room_code_field_should_show()
	if not should_show:
		if online_room_code_field.has_focus():
			_release_online_room_code_focus()
		online_room_code_field.visible = false
		return
	online_room_code_field.visible = true
	_set_line_edit_canvas_rect(online_room_code_field, _room_online_code_input_rect())
	online_room_code_field.add_theme_font_size_override("font_size", maxi(18, roundi(24.0 * canvas_scale)))
	if online_room_code_field.text != online_room_join_code:
		_set_online_room_code(online_room_join_code)


func _focus_online_room_code_input() -> void:
	if online_room_code_field == null or not _online_room_code_field_should_show():
		return
	_update_online_room_code_field_layout()
	online_room_code_field.grab_focus()
	online_room_code_field.caret_column = online_room_code_field.text.length()


func _release_online_room_code_focus() -> void:
	if online_room_code_field == null or not online_room_code_field.has_focus():
		return
	online_room_code_field.release_focus()
	DisplayServer.virtual_keyboard_hide()


func _set_account_fields_visible(visible: bool) -> void:
	var panel_fields_visible = visible and account_center_open and not player_agreement_open and not account_switch_open
	var show_login_fields = panel_fields_visible and (
		OnlineRoom.current_user_id == "" or account_manual_login_open
	)
	var show_identity_field = panel_fields_visible and not OnlineRoom.current_user_id.is_empty() and not account_manual_login_open
	if account_username_field != null:
		account_username_field.visible = show_identity_field
	if account_name_field != null:
		account_name_field.visible = show_login_fields
	if account_password_field != null:
		account_password_field.visible = show_login_fields
	if not show_login_fields and not show_identity_field:
		_release_account_field_focus()


func _update_account_fields_layout() -> void:
	if account_username_field == null or account_name_field == null or account_password_field == null:
		return
	if not account_username_field.visible and not account_name_field.visible and not account_password_field.visible:
		return
	if account_username_field.visible:
		_set_line_edit_canvas_rect(account_username_field, _account_username_input_rect())
	if account_name_field.visible:
		_set_line_edit_canvas_rect(account_name_field, _account_name_input_rect())
	if account_password_field.visible:
		_set_line_edit_canvas_rect(account_password_field, _account_password_input_rect())


func _set_line_edit_canvas_rect(field: LineEdit, rect: Rect2) -> void:
	field.position = canvas_offset + rect.position * canvas_scale
	field.size = rect.size * canvas_scale
	field.add_theme_font_size_override("font_size", maxi(16, roundi(22.0 * canvas_scale)))


func _submit_account_login(register_new: bool) -> void:
	if account_name_field == null or account_password_field == null:
		return
	var account = account_name_field.text.strip_edges()
	var password = account_password_field.text
	if account.length() < 3 or account.length() > 32:
		_toast("账号长度需为 3-32 个字符")
		GameAudio.play_sfx("ui_error")
		return
	if password.length() < 8 or password.length() > 72:
		_toast("密码长度需为 8-72 个字符")
		GameAudio.play_sfx("ui_error")
		return
	if not _ensure_online_room_connection():
		_toast("正在连接服务器，请稍后重试")
		return
	account_pending_auth_name = account
	account_pending_auth_password = password
	var requested = false
	if register_new:
		requested = OnlineRoom.register_account(account, password)
	else:
		requested = OnlineRoom.login_account(account, password)
	if not requested:
		_clear_pending_account_auth()


func _submit_account_identity() -> void:
	if account_identity_saving or OnlineRoom.current_user_id.is_empty() or account_username_field == null:
		return
	var username = AccountIdentityRules.normalize_username(account_username_field.text)
	var username_error = AccountIdentityRules.username_error(username)
	if not username_error.is_empty():
		_toast(_online_error_message("update_account_identity", username_error))
		GameAudio.play_sfx("ui_error")
		return
	var avatar_definition = AccountIdentityRules.avatar_definition(account_selected_avatar_id, cards)
	if avatar_definition.is_empty():
		_toast("该头像暂未开放")
		GameAudio.play_sfx("ui_error")
		return
	if not AccountIdentityRules.avatar_is_unlocked(account_selected_avatar_id, card_counts, OnlineRoom.current_avatar_id):
		_toast(AccountIdentityRules.avatar_unlock_hint(avatar_definition))
		GameAudio.play_sfx("ui_error")
		return
	if not _ensure_online_room_connection():
		_toast("正在连接服务器，请稍后重试")
		return
	account_identity_saving = OnlineRoom.update_account_identity(
		username,
		account_selected_avatar_id,
		OnlineRoom.current_identity_revision
	)
	if account_identity_saving:
		_release_account_field_focus()
		_toast("正在保存用户名与头像…")


func _sync_account_identity_editor(force: bool = false) -> void:
	if account_username_field != null and (force or not account_username_field.has_focus()):
		account_username_field.text = OnlineRoom.current_username
	account_selected_avatar_id = AccountIdentityRules.normalized_avatar_id(OnlineRoom.current_avatar_id, cards)


func _remember_account_password(account: String, password: String) -> void:
	account_session_auth_name = account.strip_edges()
	account_session_password = password
	account_password_revealed = false
	account_password_reveal_timer = 0.0


func _clear_pending_account_auth() -> void:
	account_pending_auth_name = ""
	account_pending_auth_password = ""


func _clear_session_account_password() -> void:
	account_session_auth_name = ""
	account_session_password = ""
	account_password_revealed = false
	account_password_reveal_timer = 0.0


func _clear_all_account_password_memory() -> void:
	_clear_pending_account_auth()
	_clear_session_account_password()
	if account_password_field != null:
		account_password_field.clear()


func _current_account_password_for_view() -> String:
	if (
		not account_session_password.is_empty()
		and account_session_auth_name.to_lower() == OnlineRoom.current_account_name.to_lower()
	):
		return account_session_password
	return OnlineRoom.current_generated_account_password()


func _account_password_available_for_view() -> bool:
	return (
		not OnlineRoom.current_user_id.is_empty()
		and OnlineRoom.current_account_has_password
		and not OnlineRoom.current_account_name.is_empty()
		and not _current_account_password_for_view().is_empty()
	)


func _account_credential_clipboard_text() -> String:
	if not _account_password_available_for_view():
		return ""
	var account = OnlineRoom.current_account_name.strip_edges()
	var password = _current_account_password_for_view()
	if account.is_empty() or password.is_empty():
		return ""
	return "账号ID：%s\n密码：%s" % [account, password]


func _copy_account_payload_to_clipboard(payload: String) -> bool:
	if payload.is_empty() or not DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
		return false
	DisplayServer.clipboard_set(payload)
	account_clipboard_payload = payload
	account_clipboard_clear_timer = ACCOUNT_CREDENTIAL_CLIPBOARD_SECONDS
	return true


func _copy_account_credentials_to_clipboard() -> bool:
	return _copy_account_payload_to_clipboard(_account_credential_clipboard_text())


func _account_avatar_catalog() -> Array:
	return AccountIdentityRules.runtime_avatar_catalog(cards)


func _account_avatar_definition(avatar_id: String) -> Dictionary:
	return AccountIdentityRules.avatar_definition(avatar_id, cards)


func _ensure_account_avatar_picker():
	if is_instance_valid(account_avatar_picker):
		return account_avatar_picker
	account_avatar_picker = AccountAvatarPicker.new()
	account_avatar_picker.name = "AccountAvatarPicker"
	account_avatar_picker.connect("avatar_selected", Callable(self, "_on_account_avatar_selected"))
	account_avatar_picker.connect("locked_avatar_pressed", Callable(self, "_on_locked_account_avatar_pressed"))
	account_avatar_picker.connect("panel_closed", Callable(self, "_on_account_avatar_picker_closed"))
	add_child(account_avatar_picker)
	return account_avatar_picker


func _open_account_avatar_picker() -> void:
	if OnlineRoom.current_user_id.is_empty() or account_manual_login_open:
		return
	var picker = _ensure_account_avatar_picker()
	if picker == null:
		return
	_release_account_field_focus()
	picker.call(
		"show_picker",
		_account_avatar_catalog(),
		card_counts,
		account_selected_avatar_id,
		OnlineRoom.current_avatar_id
	)


func _close_account_avatar_picker() -> void:
	if is_instance_valid(account_avatar_picker) and bool(account_avatar_picker.call("is_panel_open")):
		account_avatar_picker.call("hide_panel")


func _is_account_avatar_picker_open() -> bool:
	return is_instance_valid(account_avatar_picker) and bool(account_avatar_picker.call("is_panel_open"))


func _on_account_avatar_selected(avatar_id: String) -> void:
	account_selected_avatar_id = AccountIdentityRules.normalized_avatar_id(avatar_id, cards)
	queue_redraw()
	GameAudio.play_sfx("ui_confirm")


func _on_locked_account_avatar_pressed(_display_name: String, unlock_hint: String) -> void:
	_toast(unlock_hint)
	GameAudio.play_sfx("ui_click")


func _on_account_avatar_picker_closed() -> void:
	queue_redraw()


func _animal_motion_gallery_button_rect() -> Rect2:
	return Rect2(530, 76, 150, 48)


func _open_animal_motion_gallery() -> void:
	if not is_instance_valid(animal_motion_gallery):
		var scene = load(ANIMAL_MOTION_GALLERY_PATH) as PackedScene
		if scene == null:
			_toast("动作预览暂不可用")
			return
		animal_motion_gallery = scene.instantiate()
		animal_motion_gallery.connect("panel_closed", Callable(self, "queue_redraw"))
		add_child(animal_motion_gallery)
	_release_account_field_focus()
	board_pointer_down = false
	board_pointer_started_in_view = false
	animal_motion_gallery.call("show_gallery", cards, selected_card_id)
	GameAudio.play_sfx("ui_click")


func _close_animal_motion_gallery() -> void:
	if _is_animal_motion_gallery_open():
		animal_motion_gallery.call("hide_panel")


func _is_animal_motion_gallery_open() -> bool:
	return is_instance_valid(animal_motion_gallery) and bool(animal_motion_gallery.call("is_panel_open"))


func _update_account_clipboard_expiry(delta: float) -> void:
	if account_clipboard_clear_timer <= 0.0:
		return
	account_clipboard_clear_timer = maxf(0.0, account_clipboard_clear_timer - delta)
	if account_clipboard_clear_timer <= 0.0:
		_clear_account_clipboard_if_unchanged()


func _clear_account_clipboard_if_unchanged() -> void:
	if account_clipboard_payload.is_empty():
		return
	if (
		DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD)
		and _clipboard_payload_matches_tracked(DisplayServer.clipboard_get())
	):
		DisplayServer.clipboard_set("")
	account_clipboard_payload = ""
	account_clipboard_clear_timer = 0.0


func _clipboard_payload_matches_tracked(current_clipboard: String) -> bool:
	return (
		not account_clipboard_payload.is_empty()
		and current_clipboard.replace("\r\n", "\n") == account_clipboard_payload.replace("\r\n", "\n")
	)


func _open_account_manual_login() -> void:
	account_switch_open = false
	account_manual_login_open = true
	if account_name_field != null and not OnlineRoom.current_account_name.is_empty():
		account_name_field.text = OnlineRoom.current_account_name
	_set_account_fields_visible(true)
	if account_password_field != null:
		call_deferred("_focus_account_field", account_password_field)


func _server_profile_snapshot() -> Dictionary:
	var profile = RankingRules.normalize_profile(_player_profile())
	_ensure_rank_database_shape()
	return {
		"card_counts": card_counts.duplicate(true),
		"card_levels": card_levels.duplicate(true),
		"deck": deck.duplicate(),
		"gacha_tickets": gacha_tickets,
		"wallet_gold": wallet_gold,
		"home": home_view.state.duplicate(true) if home_view != null and home_view.available else (account_confirmed_profile.get("home", {}) as Dictionary).duplicate(true),
		"rank_stars": int(profile.get("stars", RankingRules.INITIAL_STARS)),
		"rank_key": String(profile.get("rank_key", RankingRules.INITIAL_RANK_KEY)),
		"elo": int(profile.get("elo", RankingRules.INITIAL_ELO)),
		"rank_mirrors": (rank_db.get("mirrors", {}) as Dictionary).duplicate(true),
		"rank_mirror_policy_version": RankMirrorRules.POLICY_VERSION,
	}


func _apply_server_profile(value: Variant) -> void:
	if typeof(value) != TYPE_DICTIONARY:
		return
	var previous_selected_card_id = selected_card_id
	var profile: Dictionary = value
	var remote_card_counts = profile.get("card_counts", {})
	card_counts = (remote_card_counts as Dictionary).duplicate(true) if typeof(remote_card_counts) == TYPE_DICTIONARY else {}
	var remote_card_levels = profile.get("card_levels", {})
	card_levels = (remote_card_levels as Dictionary).duplicate(true) if typeof(remote_card_levels) == TYPE_DICTIONARY else {}
	var remote_deck = profile.get("deck", [])
	deck = (remote_deck as Array).duplicate() if typeof(remote_deck) == TYPE_ARRAY else []
	gacha_tickets = maxi(0, int(profile.get("gacha_tickets", STARTING_GACHA_TICKETS)))
	wallet_gold = maxi(0, int(profile.get("wallet_gold", wallet_gold)))
	if typeof(profile.get("home")) == TYPE_DICTIONARY and not profile.home.is_empty():
		_ensure_home().state = HomeRules.normalize_state(profile.home)
		_ensure_home().refresh()
	var rank_profile = RankingRules.normalize_profile(_player_profile())
	rank_profile["player_id"] = OnlineRoom.current_user_id
	rank_profile["rank_key"] = String(profile.get("rank_key", rank_profile["rank_key"]))
	rank_profile["stars"] = int(profile.get("rank_stars", rank_profile["stars"]))
	rank_profile["elo"] = int(profile.get("elo", rank_profile["elo"]))
	rank_db["player"] = RankingRules.normalize_profile(rank_profile)
	var remote_rank_mirrors = profile.get("rank_mirrors", {})
	var remote_mirror_policy_version = maxi(0, int(profile.get("rank_mirror_policy_version", 0)))
	rank_db["mirrors"] = RankMirrorRules.migrate_legacy_mirrors(remote_rank_mirrors, remote_mirror_policy_version)
	rank_db["mirror_policy_version"] = RankMirrorRules.POLICY_VERSION
	_ensure_deck_valid()
	if not previous_selected_card_id.is_empty() and _card_total_count(previous_selected_card_id) > 0:
		selected_card_id = previous_selected_card_id
	else:
		selected_card_id = String(deck[0]) if not deck.is_empty() else ""
	_save_rank_database()


func _update_server_profile_sync(delta: float) -> void:
	if home_preview or not home_inflight_baseline.is_empty():
		return
	if OnlineRoom.current_user_id == "" or online_room_service == null:
		return
	if not account_pending_profile.is_empty():
		return
	account_profile_sync_timer -= delta
	if account_profile_sync_timer > 0.0:
		return
	account_profile_sync_timer = 1.0
	var snapshot = _server_profile_snapshot()
	var signature = JSON.stringify(snapshot)
	if signature != account_profile_signature and bool(online_room_service.call("is_connected_to_server")):
		account_pending_profile = snapshot.duplicate(true)
		if not OnlineRoom.save_player_profile(snapshot):
			account_pending_profile.clear()


func _ensure_home():
	if home_view == null:
		home_view = HomeView.new(self)
		home_view.preview = home_preview
	return home_view


func _home_reset_account() -> void:
	home_pending_action.clear()
	home_inflight_baseline.clear()
	if home_view == null: return
	home_view.state = HomeRules.initial_state(HomeRules.day_key())
	home_view.snapshot.clear()
	home_view.available = false
	home_view.busy = false
	home_view.modal = ""
	home_view.status = "正在连接家园"
	home_view.simulation.signature = ""
	home_view.simulation.residents.clear()
	home_view.refresh()


func _home_connection_lost() -> void:
	if home_view == null or home_preview: return
	home_pending_action.clear()
	home_inflight_baseline.clear()
	home_view.busy = false
	home_view.available = false
	home_view.status = "连接已断开，重新连接后继续"


func _home_request(action: String, id: String = "") -> void:
	var view = _ensure_home()
	if view.busy: return
	if not home_inflight_baseline.is_empty():
		view.status = "上次操作仍在确认，请稍后重试"
		return
	if home_preview:
		_home_preview_action(action, id)
		return
	if OnlineRoom.current_user_id.is_empty():
		view.available = false
		view.status = "登录账户后可领取和建设"
		_ensure_online_room_connection()
		return
	if not OnlineRoom.server_home_rpc_supported:
		view.available = false
		view.status = "家园服务待更新，稍后重试"
		return
	view.busy = true
	home_pending_action = {"action": action, "id": id, "sent": false}
	home_request_elapsed = 0.0
	account_profile_sync_timer = 0.0


func _home_update_request(delta: float) -> void:
	if home_pending_action.is_empty() or home_view == null: return
	home_request_elapsed += delta
	if home_request_elapsed > 15.0:
		_home_operation_failed("request_timeout")
		return
	if bool(home_pending_action.get("sent", false)): return
	if not account_pending_profile.is_empty(): return
	if JSON.stringify(_server_profile_snapshot()) != account_profile_signature:
		_update_server_profile_sync(1.0)
		return
	home_pending_action.sent = true
	home_inflight_baseline = _server_profile_snapshot().duplicate(true)
	var action = String(home_pending_action.action)
	var sent = _dispatch_home_action(action, String(home_pending_action.id), int(home_view.snapshot.get("day", -1)))
	if not sent and home_view.busy: _home_operation_failed("request_failed")


func _dispatch_home_action(action: String, id: String, day: int) -> bool:
	if action == "state": return OnlineRoom.request_home_state()
	if action == "unlock": return OnlineRoom.unlock_home_plot(id)
	if action == "claim": return OnlineRoom.claim_home_daily(day)
	return false


func _home_operation_completed(operation: String, result: Dictionary) -> void:
	var view = _ensure_home()
	view.busy = false
	home_pending_action.clear()
	home_inflight_baseline.clear()
	if typeof(result.get("profile")) == TYPE_DICTIONARY:
		var profile: Dictionary = result.profile
		if typeof(profile.get("home")) == TYPE_DICTIONARY:
			view.state = HomeRules.normalize_state(profile.home)
	view.accept_snapshot(result.get("home_snapshot", {}), screen == SCREEN_HOME)
	if bool(result.get("conflict", false)):
		_toast("账户已更新，请再次操作")
		return
	if operation == "home_unlock":
		GameAudio.play_sfx("ui_confirm")
		_toast("建筑已解锁，获得 1 张抽卡券")
	elif operation == "home_claim":
		view.reward = result.get("reward", {}).duplicate(true)
		view.modal = "result" if screen == SCREEN_HOME else ""
		GameAudio.play_sfx("gacha_reveal")


func _home_operation_failed(error: String) -> void:
	var view = _ensure_home()
	view.busy = false
	home_pending_action.clear()
	# A timeout is an uncertain result, not cancellation of the server request.
	# Keep the exact dispatch baseline until a reply or transport teardown.
	if error != "request_timeout": home_inflight_baseline.clear()
	var message = {
		"home_unavailable": "家园服务待更新，稍后重试",
		"request_timeout": "连接超时，请重试；收益不会重复发放",
		"request_failed": "连接未就绪，请稍后重试",
		"insufficient_gold": "金币不足",
		"already_claimed": "今天的收益已领取",
		"already_unlocked": "地块已经解锁",
		"plot_not_adjacent": "请先解锁相邻地块",
		"storage_error": "保存失败，请重试",
		"stale_home_day": "新的一天到了，请重新打开收益面板",
		"profile_conflict": "账户已更新，请重试",
	}.get(error, "家园连接失败，请重试")
	view.status = message
	if error in ["home_unavailable", "request_timeout", "request_failed"]: view.available = false
	_toast(message)


func _home_load_preview() -> void:
	var view = _ensure_home()
	view.preview = true
	view.state = HomeRules.initial_state(HomeRules.day_key())
	wallet_gold = 600
	gacha_tickets = 10
	if FileAccess.file_exists(home_preview_save_path):
		var value: Variant = JSON.parse_string(FileAccess.get_file_as_string(home_preview_save_path))
		if typeof(value) == TYPE_DICTIONARY and value.has("home"):
			view.state = HomeRules.normalize_state(value.home)
			wallet_gold = maxi(0, int(value.get("wallet_gold", 600)))
			gacha_tickets = maxi(0, int(value.get("gacha_tickets", 10)))
	view.accept_snapshot(HomeRules.daily_snapshot(view.state, HomeRules.day_key()), false)


func _home_save_preview(candidate: Dictionary) -> bool:
	var temp_path = home_preview_save_path + ".tmp"
	var file = FileAccess.open(temp_path, FileAccess.WRITE)
	if file == null: return false
	file.store_string(JSON.stringify(candidate))
	file.flush()
	var saved = file.get_error() == OK
	file.close()
	if not saved: return false
	return DirAccess.rename_absolute(temp_path, home_preview_save_path) == OK


func _home_preview_action(action: String, id: String) -> void:
	var view = _ensure_home()
	var day = HomeRules.day_key()
	if action == "state":
		view.accept_snapshot(HomeRules.daily_snapshot(view.state, day), screen == SCREEN_HOME)
		return
	var result: Dictionary
	if action == "unlock":
		result = HomeRules.unlock(view.state, id, wallet_gold, gacha_tickets, day)
	else:
		result = HomeRules.settle_daily(view.state, day, reward_rng)
		if bool(result.get("ok", false)):
			result.wallet_gold = wallet_gold + int(result.reward.gold)
			result.gacha_tickets = gacha_tickets + int(result.reward.tickets)
	if not bool(result.get("ok", false)):
		_home_operation_failed(String(result.get("error", "")))
		return
	var candidate = {"home": result.home, "wallet_gold": result.wallet_gold, "gacha_tickets": result.gacha_tickets}
	if not _home_save_preview(candidate):
		_home_operation_failed("storage_error")
		return
	view.state = result.home
	wallet_gold = int(result.wallet_gold)
	gacha_tickets = int(result.gacha_tickets)
	_home_operation_completed("home_" + action, {"home_snapshot": HomeRules.daily_snapshot(view.state, day), "reward": result.reward})


func _handle_account_center_tap(pos: Vector2) -> void:
	if player_agreement_open:
		if _account_close_rect().has_point(pos) or _agreement_back_rect().has_point(pos):
			player_agreement_open = false
			_set_account_fields_visible(true)
			GameAudio.play_sfx("ui_click")
		return
	if _account_close_rect().has_point(pos):
		account_center_open = false
		account_switch_open = false
		account_manual_login_open = false
		_clear_pending_account_auth()
		if account_password_field != null:
			account_password_field.clear()
		_set_account_fields_visible(false)
		GameAudio.play_sfx("ui_click")
	elif account_switch_open:
		if _account_bind_rect().has_point(pos):
			_open_account_manual_login()
			_toast("请输入账号和密码")
			GameAudio.play_sfx("ui_click")
			return
		if _account_new_rect().has_point(pos):
			if OnlineRoom.create_new_account():
				_clear_session_account_password()
				account_switch_loading = true
				_toast("正在创建新的游戏账号…")
				GameAudio.play_sfx("ui_confirm")
			return
		for index in range(account_switch_entries.size()):
			if not _account_switch_row_rect(index).has_point(pos):
				continue
			var entry_value = account_switch_entries[index]
			if typeof(entry_value) != TYPE_DICTIONARY:
				return
			var entry: Dictionary = entry_value
			var target_user_id = String(entry.get("user_id", ""))
			if target_user_id == OnlineRoom.current_user_id:
				_toast("当前已使用该账号")
				GameAudio.play_sfx("ui_click")
			elif OnlineRoom.switch_account(target_user_id):
				_clear_session_account_password()
				account_switch_loading = true
				_toast("正在切换账号…")
				GameAudio.play_sfx("ui_confirm")
			return
	elif (OnlineRoom.current_user_id == "" or account_manual_login_open) and _account_login_rect().has_point(pos):
		_submit_account_login(false)
	elif (OnlineRoom.current_user_id == "" or account_manual_login_open) and _account_register_rect().has_point(pos):
		_submit_account_login(true)
	elif not OnlineRoom.current_user_id.is_empty() and not account_manual_login_open and _account_identity_save_rect().has_point(pos):
		_submit_account_identity()
	elif not OnlineRoom.current_user_id.is_empty() and not account_manual_login_open and _account_credentials_copy_rect().has_point(pos):
		if _copy_account_credentials_to_clipboard():
			_toast("账号与密码已复制，剪贴板将在 60 秒后清除")
			GameAudio.play_sfx("ui_confirm")
		else:
			_open_account_manual_login()
			_toast("请重新登录验证后复制账号与密码")
			GameAudio.play_sfx("ui_click")
	elif not OnlineRoom.current_user_id.is_empty() and not account_manual_login_open and _account_password_view_rect().has_point(pos):
		if _account_password_available_for_view():
			account_password_revealed = not account_password_revealed
			account_password_reveal_timer = ACCOUNT_PASSWORD_REVEAL_SECONDS if account_password_revealed else 0.0
			_toast("密码将在 10 秒后重新隐藏" if account_password_revealed else "密码已隐藏")
		else:
			_open_account_manual_login()
			_toast("请重新登录后查看密码")
		GameAudio.play_sfx("ui_click")
	elif not OnlineRoom.current_user_id.is_empty() and not account_manual_login_open and _account_avatar_entry_rect().has_point(pos):
		_open_account_avatar_picker()
		GameAudio.play_sfx("ui_click")
	elif not OnlineRoom.current_user_id.is_empty() and _account_bind_rect().has_point(pos):
		_open_account_manual_login()
		_toast("请输入账号和密码")
		GameAudio.play_sfx("ui_click")
	elif not OnlineRoom.current_user_id.is_empty() and _account_switch_rect().has_point(pos):
		account_switch_open = true
		account_manual_login_open = false
		_set_account_fields_visible(false)
		account_switch_loading = OnlineRoom.request_account_summaries()
		if account_switch_loading:
			_toast("正在读取账号列表…")
		GameAudio.play_sfx("ui_confirm")
	elif _account_agreement_rect().has_point(pos):
		player_agreement_open = true
		_set_account_fields_visible(false)
		GameAudio.play_sfx("ui_click")
	elif _account_music_rect().has_point(pos):
		GameAudio.set_music_enabled(not GameAudio.music_enabled)
		GameAudio.play_sfx("ui_click")
	elif _account_sfx_rect().has_point(pos):
		GameAudio.set_sfx_enabled(not GameAudio.sfx_enabled)
		if GameAudio.sfx_enabled:
			GameAudio.play_sfx("ui_click")


func _draw_account_center() -> void:
	draw_rect(Rect2(0, 0, DESIGN_SIZE.x, DESIGN_SIZE.y), Color(0.03, 0.04, 0.05, 0.64))
	var panel = _account_panel_rect()
	_box(panel, HanddrawnSkin.SURFACE, COLOR_LINE, 4)
	_draw_text_center("玩家协议" if player_agreement_open else "设置与账号", _account_title_rect(), 34, COLOR_LINE)
	_cta(_account_close_rect(), "关闭", false)
	draw_line(Vector2(92, 264), Vector2(628, 264), Color("b8b2a1"), 2.0)
	if player_agreement_open:
		_draw_paragraph("欢迎使用《丛林法则》。请文明游戏并妥善保管账号。游戏进度由服务器保存；禁止利用漏洞、外挂或干扰其他玩家。我们仅处理提供账号与游戏服务所需的数据。账号中心可切换本机拥有的档案；新建账号会从全新进度开始。", Rect2(108, 294, 504, 468), 24, COLOR_LINE)
		_cta(_agreement_back_rect(), "返回账号中心", true)
		return
	if account_switch_open:
		_draw_account_switcher()
		return
	var user_id = OnlineRoom.current_user_id
	_draw_text_fit("账号登录" if user_id.is_empty() else "账号信息", Rect2(104, 284, 120, 32), 22, COLOR_LINE)
	draw_line(Vector2(230, 301), Vector2(616, 301), Color("b8b2a1"), 2.0)
	if user_id.is_empty() or account_manual_login_open:
		_draw_text_fit("账号", Rect2(104, 334, 80, 58), 21, COLOR_LINE)
		_draw_text_fit("密码", Rect2(104, 416, 80, 58), 21, COLOR_LINE)
		_cta(_account_login_rect(), "登录", true)
		_cta(_account_register_rect(), "注册", false)
		_draw_text_fit("连接状态：" + online_connection_state, Rect2(104, 570, 512, 30), 17, COLOR_LINE)
	else:
		_box(Rect2(104, 318, 512, 264), HanddrawnSkin.RAISED, COLOR_LINE, 3)
		var avatar_frame = Rect2(116, 340, 96, 96)
		var avatar_definition = _account_avatar_definition(account_selected_avatar_id)
		var avatar_rarity = String(avatar_definition.get("rarity", "common"))
		var avatar_rarity_color = _rarity_color(avatar_rarity)
		var avatar_style = HanddrawnSkin.panel(HanddrawnSkin.SAGE.lightened(0.25), 11, false).duplicate()
		avatar_style.border_color = avatar_rarity_color
		avatar_style.set_border_width_all(4)
		draw_style_box(avatar_style, avatar_frame)
		_draw_account_avatar(account_selected_avatar_id, avatar_frame.grow(-7.0))
		_draw_text_center(_account_avatar_rarity_label(avatar_rarity), Rect2(116, 442, 96, 25), 16, avatar_rarity_color.darkened(0.18))
		_draw_text_center("点击更换", Rect2(116, 470, 96, 24), 15, COLOR_PURPLE)
		_draw_text_fit("用户名", Rect2(226, 318, 108, 28), 19, COLOR_PURPLE)
		var account_name = OnlineRoom.current_account_name.strip_edges()
		_draw_text_fit("账号ID", Rect2(226, 414, 86, 26), 18, COLOR_PURPLE)
		_draw_text_fit(account_name if not account_name.is_empty() else "等待生成", Rect2(314, 412, 280, 28), 18, COLOR_LINE)
		_draw_text_fit("UserID", Rect2(226, 450, 86, 26), 18, COLOR_PURPLE)
		_draw_text_fit(user_id, Rect2(314, 448, 280, 28), 17, COLOR_LINE)
		_draw_text_fit("密码", Rect2(226, 488, 86, 28), 18, COLOR_PURPLE)
		var password_text = "未设置"
		if OnlineRoom.current_account_has_password:
			password_text = _current_account_password_for_view() if account_password_revealed and _account_password_available_for_view() else "••••••••"
		_draw_text_fit(password_text, Rect2(314, 486, 154, 30), 19, COLOR_LINE)
		var credential_button_label = "查看" if _account_password_available_for_view() else "重新登录"
		if account_password_revealed and _account_password_available_for_view():
			credential_button_label = "隐藏"
		# Missing credentials still offer an actionable re-login path.
		_cta(_account_password_view_rect(), credential_button_label, _account_password_available_for_view())
		_cta(_account_credentials_copy_rect(), "复制", _account_password_available_for_view())
		_cta(_account_identity_save_rect(), "保存用户名与头像" if OnlineRoom.current_identity_complete else "完成注册", true, not account_identity_saving)
		_draw_text_center("保存中…" if account_identity_saving else "点击头像选择全部动物；用户名允许重名", Rect2(104, 686, 512, 20), 15, Color(0.35, 0.29, 0.22))
	_cta(_account_agreement_rect(), "玩家协议", false)
	_draw_text_fit("声音设置", Rect2(104, 806, 120, 32), 22, COLOR_LINE)
	draw_line(Vector2(230, 823), Vector2(616, 823), Color("b8b2a1"), 2.0)
	_cta(_account_music_rect(), "音乐：开" if GameAudio.music_enabled else "音乐：关", false)
	_cta(_account_sfx_rect(), "音效：开" if GameAudio.sfx_enabled else "音效：关", false)
	if not user_id.is_empty() and not account_manual_login_open:
		_cta(_account_switch_rect(), "切换账号", true)
		_cta(_account_bind_rect(), "重新登录/绑定", false)


func _draw_account_switcher() -> void:
	_draw_text_fit("选择要使用的账号", Rect2(104, 284, 512, 30), 22, COLOR_LINE)
	draw_line(Vector2(104, 320), Vector2(616, 320), Color("b8b2a1"), 2.0)
	if account_switch_entries.is_empty():
		_draw_text_center("正在读取账号列表…" if account_switch_loading else "暂无可切换账号", Rect2(104, 382, 512, 54), 22, COLOR_LINE)
	else:
		for index in range(account_switch_entries.size()):
			var entry_value = account_switch_entries[index]
			if typeof(entry_value) != TYPE_DICTIONARY:
				continue
			var entry: Dictionary = entry_value
			var row = _account_switch_row_rect(index)
			var is_active = bool(entry.get("is_active", false))
			_box(row, Color("fff0b2") if is_active else HanddrawnSkin.SURFACE, COLOR_LINE, 3)
			_draw_account_avatar(String(entry.get("avatar_id", AccountIdentityRules.DEFAULT_AVATAR_ID)), Rect2(row.position + Vector2(7, 6), Vector2(40, 40)))
			var entry_account = String(entry.get("account", "")).strip_edges()
			var entry_username = String(entry.get("username", "")).strip_edges()
			if entry_username.is_empty():
				entry_username = AccountIdentityRules.default_username(entry.get("user_id", ""), entry_account, bool(entry.get("auto_generated", false)))
			_draw_text_fit(entry_username, Rect2(row.position + Vector2(56, 5), Vector2(300, 23)), 18, COLOR_LINE)
			var account_hint = entry_account if not entry_account.is_empty() else String(entry.get("user_id", ""))
			var summary = "%s · %s" % [account_hint, String(entry.get("rank_display", "青铜 1星"))]
			_draw_text_fit(summary, Rect2(row.position + Vector2(56, 29), Vector2(320, 18)), 14, Color(0.27, 0.22, 0.18))
			_draw_text_right("当前" if is_active else "切换", Rect2(row.position + Vector2(372, 13), Vector2(120, 28)), 18, COLOR_GREEN.darkened(0.35) if is_active else COLOR_PURPLE)
	var create_rect = _account_new_rect()
	_box(create_rect, COLOR_YELLOW, COLOR_LINE, 5)
	_draw_text_center("新建账号", create_rect, 26, COLOR_LINE)
	_draw_text_center("创建后立即开始全新游戏", Rect2(create_rect.position.x, create_rect.end.y + 8, create_rect.size.x, 24), 16, COLOR_LINE)
	_cta(_account_bind_rect(), "绑定/登录账号", false)


func _draw_lobby_multiplayer_button() -> void:
	var rect = _multiplayer_start_rect()
	_box(rect, HanddrawnSkin.PROMOTED, COLOR_LINE, 0)
	_draw_text_center("多人对战", _multiplayer_button_title_rect(), 26, HanddrawnSkin.INK)
	_draw_multiplayer_hot_badge()


func _draw_multiplayer_hot_badge() -> void:
	var rect = _multiplayer_hot_badge_rect()
	draw_style_box(HanddrawnSkin.panel(Color("c43a39"), 7), rect)
	_draw_text_center(MULTIPLAYER_HOT_BADGE_TEXT, rect.grow(-2.0), 15, Color.WHITE)


func _draw_room_screen() -> void:
	_draw_top_bar()
	_draw_text_center("互联网房间", Rect2(40, 68, 640, 58), 42, Color.WHITE)
	_draw_text_center("选择双方人数", Rect2(52, 128, 616, 32), 22, Color.WHITE)
	for players_per_side in range(1, 4):
		var mode_rect = _room_mode_rect(players_per_side)
		var selected = players_per_side == room_players_per_side
		_box(mode_rect, HanddrawnSkin.PROMOTED if selected else HanddrawnSkin.NAVY, COLOR_LINE, 0)
		_draw_text_center("%dV%d" % [players_per_side, players_per_side], mode_rect, 24, HanddrawnSkin.INK if selected else Color.WHITE)
	if not online_room_active:
		_draw_online_room_entry()
		return

	var code_panel = Rect2(48, 232, 624, 82)
	_box(code_panel, HanddrawnSkin.SURFACE, COLOR_LINE, 4)
	_draw_text_fit("房间码", Rect2(70, 248, 108, 28), 21, COLOR_LINE)
	_draw_text_center(room_invite_code, Rect2(172, 244, 250, 38), 30, COLOR_PURPLE)
	_cta(_room_code_copy_rect(), "复制", true)
	_draw_text_fit("已连公网服务器 · 其他玩家输入此码即可加入", Rect2(70, 284, 550, 22), 15, Color(0.25, 0.22, 0.27))

	_draw_room_team_panel(0, "A方·暖色", Color(0.94, 0.30, 0.10))
	_draw_room_team_panel(1, "B方·冷色", Color(0.38, 0.56, 0.70))

	var fill_rect = _room_ai_fill_rect()
	_box(fill_rect, HanddrawnSkin.SURFACE, COLOR_LINE, 4)
	_draw_text_fit("随机玩家补位", Rect2(fill_rect.position + Vector2(20, 13), Vector2(190, 32)), 24, COLOR_LINE)
	var toggle_rect = Rect2(fill_rect.position + Vector2(fill_rect.size.x - 92, 12), Vector2(72, 36))
	draw_style_box(HanddrawnSkin.panel(HanddrawnSkin.SAGE if room_fill_with_ai else HanddrawnSkin.LOCKED, 18, false), toggle_rect)
	var knob_x = toggle_rect.position.x + (toggle_rect.size.x - 18.0 if room_fill_with_ai else 18.0)
	draw_circle(Vector2(knob_x, toggle_rect.get_center().y), 13, Color.WHITE)

	_cta(_room_leave_rect(), "离开房间", false)
	var action = _room_primary_action_state()
	_cta(_room_primary_action_rect(), String(action["label"]), true, bool(action["enabled"]))


func _draw_online_room_entry() -> void:
	var panel = Rect2(48, 240, 624, 650)
	_box(panel, HanddrawnSkin.SURFACE, COLOR_LINE, 0)
	var status_text = "正在连接服务器…"
	var status_color = HanddrawnSkin.INK
	if online_connection_state == "connected":
		status_text = "服务器已连接 · UDP %s:%d" % [
			String(online_room_service.get("server_host")),
			int(online_room_service.get("server_port")),
		]
		status_color = Color("2a7f3d")
	elif online_connection_state == "error" or online_connection_state == "unavailable":
		status_text = "服务器连接失败，请检查地址或公网服务"
		status_color = COLOR_RED
	elif online_connection_state == "offline":
		status_text = "尚未连接互联网房间服务器"
	_draw_text_center(status_text, Rect2(72, 264, 576, 34), 19, status_color)

	_cta(_room_online_create_rect(), "创建 %dV%d 房间" % [room_players_per_side, room_players_per_side], true, online_connection_state == "connected")
	_draw_text_center("或输入房主分享的6位房间码", Rect2(72, 418, 576, 30), 18, HanddrawnSkin.INK)
	if online_room_code_field == null:
		_box(_room_online_code_input_rect(), Color(1.0, 0.96, 0.83), COLOR_LINE, 4)
		var code_text = online_room_join_code
		if code_text == "":
			code_text = "点击后直接输入数字"
		_draw_text_center(code_text, _room_online_code_input_rect(), 28 if online_room_join_code != "" else 17, COLOR_PURPLE)
	_cta(_room_online_join_rect(), "加入房间", true, online_connection_state == "connected" and online_room_join_code.length() == ONLINE_ROOM_CODE_LENGTH)

	var fill_rect = _room_entry_ai_fill_rect()
	_box(fill_rect, HanddrawnSkin.SURFACE, COLOR_LINE, 4)
	_draw_text_fit("创建时随机补位", Rect2(fill_rect.position + Vector2(20, 12), Vector2(250, 32)), 22, COLOR_LINE)
	var toggle_rect = Rect2(fill_rect.position + Vector2(fill_rect.size.x - 92, 10), Vector2(72, 36))
	draw_style_box(HanddrawnSkin.panel(HanddrawnSkin.SAGE if room_fill_with_ai else HanddrawnSkin.LOCKED, 18, false), toggle_rect)
	var knob_x = toggle_rect.position.x + (toggle_rect.size.x - 18.0 if room_fill_with_ai else 18.0)
	draw_circle(Vector2(knob_x, toggle_rect.get_center().y), 13, Color.WHITE)
	_cta(_room_online_retry_rect(), "重新连接", false)
	_draw_text_center("客户端只需出站连接；公网服务器需开放 UDP 24567", Rect2(72, 836, 576, 28), 16, HanddrawnSkin.DISABLED_INK)


func _draw_room_team_panel(side_index: int, title: String, accent: Color) -> void:
	var panel_rect = _room_team_panel_rect(side_index)
	_box(panel_rect, accent.darkened(0.18), COLOR_LINE, 4)
	_draw_text_center(title, Rect2(panel_rect.position + Vector2(0, 12), Vector2(panel_rect.size.x, 34)), 26, Color.WHITE)
	for slot_index in range(3):
		var team = (1 if side_index == 0 else 4) + slot_index
		_draw_room_slot(_room_slot_rect(side_index, slot_index), team, slot_index < room_players_per_side)


func _draw_room_slot(rect: Rect2, team: int, active: bool) -> void:
	var fill = Color(0.33, 0.34, 0.40)
	var title = "%d号 · 未启用" % team
	var detail = "切换更大规模后开放"
	if active and online_room_active:
		var slot = _online_slot_for_team(team)
		var kind = String(slot.get("kind", "empty"))
		if kind == "human":
			var is_host = bool(slot.get("is_host", false))
			var ready = _room_slot_ready_for_display(slot)
			fill = Color("6ac86a") if ready else HanddrawnSkin.PROMOTED
			title = "%d号 · %s" % [team, _room_human_display_name(slot)]
			var tags = []
			if is_host:
				tags.append("房主")
			if bool(slot.get("is_local", false)):
				tags.append("本机")
			if not is_host:
				tags.append("已准备" if ready else "未准备")
			detail = " · ".join(tags)
		elif kind == "ai":
			fill = Color(0.30, 0.52, 0.78)
			title = "%d号 · %s" % [team, String(slot.get("display_name", _automated_player_name_for_team(team)))]
			detail = "已准备"
		else:
			fill = Color(0.48, 0.40, 0.63)
			title = "%d号 · 等待玩家" % team
			detail = "点击可移动到此槽位"
	elif active:
		if room_human_teams.has(team):
			fill = Color("6ac86a")
			title = "%d号 · %s" % [team, String(room_human_teams[team])]
			detail = "房主 · 本机" if team == PLAYER else "玩家已加入"
		elif room_pending_invites.has(team):
			fill = Color(0.90, 0.65, 0.18)
			title = "%d号 · 等待加入" % team
			detail = "再次点击可复制房间码"
		elif room_fill_with_ai:
			fill = Color(0.30, 0.52, 0.78)
			title = "%d号 · %s" % [team, _automated_player_name_for_team(team)]
			detail = "已准备"
		else:
			fill = Color(0.48, 0.40, 0.63)
			title = "%d号 · 空位" % team
			detail = "点击复制邀请"
	_box(rect, fill, COLOR_LINE, 3)
	var name_lines = _split_text_for_width(title, rect.size.x - 28, 20, 2)
	for line_index in range(name_lines.size()):
		_draw_text_native(String(name_lines[line_index]), Rect2(rect.position + Vector2(14, 10 + line_index * 26), Vector2(rect.size.x - 28, 26)), 20, HanddrawnSkin.INK, HORIZONTAL_ALIGNMENT_LEFT)
	_draw_text_fit(detail, Rect2(rect.position + Vector2(14, 16 + name_lines.size() * 26), Vector2(rect.size.x - 28, 22)), 18, HanddrawnSkin.INK)


func _online_slot_for_team(team: int) -> Dictionary:
	for slot_value in online_room_slots:
		if typeof(slot_value) == TYPE_DICTIONARY and int(slot_value.get("team_id", NEUTRAL)) == team:
			return slot_value
	return {}


func _room_slot_ready_for_display(slot: Dictionary) -> bool:
	return bool(slot.get("is_host", false)) or bool(slot.get("ready", false))


func _room_human_display_name(slot: Dictionary) -> String:
	if bool(slot.get("is_local", false)):
		return _online_player_name()
	var nickname = String(slot.get("username", slot.get("display_name", "")))
	return PlayerDisplayName.resolve(nickname, String(slot.get("account", "")), String(slot.get("user_id", "")))


func _draw_lobby_deck_animals(area: Rect2) -> void:
	if deck.is_empty():
		return
	var points = [
		Vector2(0.28, 0.68), Vector2(0.50, 0.70), Vector2(0.72, 0.68), Vector2(0.38, 0.56),
		Vector2(0.62, 0.56), Vector2(0.22, 0.82), Vector2(0.50, 0.84), Vector2(0.78, 0.82)
	]
	for i in range(min(deck.size(), points.size())):
		var card = _card_by_id(String(deck[i]))
		if card.is_empty():
			continue
		_draw_lobby_animal(area, card, points[i], i)


func _draw_lobby_animal(area: Rect2, card: Dictionary, anchor: Vector2, index: int) -> void:
	var card_id = String(card.get("id", ""))
	var motion_seed = float(absi(hash(card_id)) % 1000) / 1000.0
	var phase = ui_time * (0.75 + motion_seed * 0.35) + motion_seed * TAU
	var wander = Vector2(cos(phase * 1.17), sin(phase * 0.91)) * 18.0
	var bob = sin(phase * 2.2) * 5.0
	var base_pos = area.position + Vector2(area.size.x * anchor.x, area.size.y * anchor.y)
	if _has_animal_rig(card):
		var rig_pos = base_pos + wander
		var rig_size = Vector2(103, 103) * 0.92
		draw_circle(rig_pos + Vector2(0, rig_size.y * 0.35), rig_size.x * 0.26, Color(0, 0, 0, 0.16))
		if _draw_animal_rig_in_rect(card, Rect2(rig_pos - rig_size * 0.5, rig_size), "move", ui_time + motion_seed * 7.0):
			return
	var pos = base_pos + wander + Vector2(0, bob)
	var size = Vector2(103, 103) * (0.92 + 0.06 * sin(phase + float(index)))
	draw_circle(pos + Vector2(0, size.y * 0.35), size.x * 0.26, Color(0, 0, 0, 0.16))
	_draw_animal_art_in_rect(card, Rect2(pos - size * 0.5, size))


func _draw_rank_panel(rect: Rect2) -> void:
	var state = _player_rank_state()
	var visual = RankingRules.visual_for_key(String(state["key"]))
	var panel_color = HanddrawnSkin.SURFACE
	var accent_color = Color.from_string(String(visual.get("accent_color", "")), COLOR_YELLOW)
	var text_color = HanddrawnSkin.INK
	_box(rect, panel_color, COLOR_LINE, 4)
	_draw_text_fit(String(state["display"]), Rect2(rect.position + Vector2(22, 10), Vector2(260, 34)), 28, text_color)
	_draw_text_right("段位赛", Rect2(rect.position + Vector2(350, 12), Vector2(228, 28)), 20, text_color)
	_draw_star_track(Rect2(rect.position + Vector2(22, 52), Vector2(176, 20)), int(state["stars"]), int(state["max_stars"]), accent_color, panel_color.darkened(0.10))
	var profile = _player_profile()
	_draw_text_fit("胜 %d  负 %d" % [int(profile.get("wins", 0)), int(profile.get("losses", 0))], Rect2(rect.position + Vector2(224, 52), Vector2(160, 24)), 18, text_color)


func _draw_rank_castle(rect: Rect2) -> void:
	var state = _player_rank_state()
	var visual = RankingRules.visual_for_key(String(state["key"]))
	var castle_key = String(visual.get("castle_key", RankingRules.INITIAL_RANK_KEY))
	var texture = RANK_CASTLE_ART.get(castle_key, RANK_CASTLE_ART[RankingRules.INITIAL_RANK_KEY]) as Texture2D
	_draw_texture_contained(texture, rect)


func _draw_texture_contained(texture: Texture2D, rect: Rect2) -> void:
	if texture == null:
		return
	var texture_size = texture.get_size()
	if texture_size.x <= 0.0 or texture_size.y <= 0.0:
		return
	var scale_factor = minf(rect.size.x / texture_size.x, rect.size.y / texture_size.y)
	var draw_size = texture_size * scale_factor
	var draw_rect = Rect2(rect.position + (rect.size - draw_size) * 0.5, draw_size)
	draw_texture_rect(texture, draw_rect, false)


func _draw_account_avatar(avatar_id: String, rect: Rect2) -> void:
	var texture = _account_avatar_texture(avatar_id)
	if texture == null:
		_draw_text_center("?", rect, 28, COLOR_PURPLE)
		return
	var zoomed_size = rect.size * 1.45
	var zoomed_rect = Rect2(rect.get_center() - zoomed_size * 0.5, zoomed_size)
	_draw_texture_rect_clipped(texture, zoomed_rect, rect)


func _draw_star_track(rect: Rect2, stars: int, max_stars: int, filled_color: Color = COLOR_YELLOW, empty_color: Color = Color(0.35, 0.34, 0.48)) -> void:
	if max_stars <= 0:
		_draw_text_fit("王者星数 " + str(stars), rect, 18, filled_color)
		return
	var gap = clampf(rect.size.x / float(max_stars * 3), 2.0, 10.0)
	var radius = minf(7.5, (rect.size.x - gap * float(max_stars - 1)) / float(max_stars * 2))
	radius = maxf(2.0, radius)
	for i in range(max_stars):
		var center = rect.position + Vector2(radius + float(i) * (radius * 2.0 + gap), rect.size.y * 0.5)
		draw_texture_rect(HanddrawnSkin.STAR, Rect2(center - Vector2.ONE * (radius + 2), Vector2.ONE * (radius + 2) * 2), false, Color.WHITE if i < stars else Color(0.46, 0.47, 0.5, 0.85))


func _draw_gacha_screen() -> void:
	_ensure_gacha().draw()


func _draw_gacha_reward_card(index: int, card: Dictionary, count: int) -> void:
	var rect = _gacha_reward_card_rect(index, count)
	var flip_timer = float(gacha_card_flip_timers[index]) if index < gacha_card_flip_timers.size() else 0.0
	if flip_timer > 0.0:
		var progress = 1.0 - flip_timer / GACHA_CARD_FLIP_SECONDS
		var single_animal = count == 1 and CardRules.is_animal_card(card)
		if single_animal and progress >= 0.5:
			GachaEffects.draw_single_reward_light(self, rect, HanddrawnSkin.rarity(String(card.get("rarity", "common"))), progress)
		var width_scale = maxf(0.08, absf(cos(progress * PI)))
		# Rotate the complete resting card; never reflow its portrait into a thin rectangle.
		_set_tracked_draw_transform(canvas_offset + Vector2(rect.get_center().x * (1.0 - width_scale), 0) * canvas_scale, 0.0, Vector2(width_scale, 1.0) * canvas_scale)
		if progress < 0.5:
			_draw_gacha_card_back(rect, index)
		else:
			_draw_gacha_showcase_card(rect, card)
		_set_tracked_draw_transform(canvas_offset, 0.0, Vector2.ONE * canvas_scale)
		if not single_animal and progress >= 0.5: _draw_gacha_card_glow(rect, progress)
		return
	_draw_gacha_showcase_card(rect, card)


func _draw_gacha_showcase_card(rect: Rect2, card: Dictionary) -> void:
	var rarity = String(card.get("rarity", "common"))
	_box(rect, _rarity_color(rarity), COLOR_LINE, 0)
	var large = rect.size.y > 200
	var name_height = 44.0 if large else 34.0
	var art_rect = Rect2(rect.position + Vector2(6, 6), Vector2(rect.size.x - 12, rect.size.y - name_height - 18))
	var texture = _card_texture(card)
	var visible = _animal_texture_visible_rect(texture)
	var visible_size = visible.size * texture.get_size()
	if visible_size.x > 0 and visible_size.y > 0:
		# Fit visible pixels uniformly, preserving the source aspect and removing transparent padding.
		var fit = minf(art_rect.size.x / visible_size.x, art_rect.size.y / visible_size.y)
		if _card_kind(card) == CARD_KIND_ANIMAL:
			fit *= 0.78
		var full_size = texture.get_size() * fit
		var full_position = art_rect.get_center() - (visible.position + visible.size * 0.5) * full_size
		var center = full_position + full_size * 0.5
		var helper_size = full_size / maxf(0.001, _animal_art_display_scale(card))
		var rig_drawn = false
		if large and _card_kind(card) == CARD_KIND_ANIMAL:
			var visible_frame = Rect2(art_rect.get_center() - visible_size * fit * 0.5, visible_size * fit)
			rig_drawn = _draw_animal_rig_visible(card, visible_frame, "idle", ui_time)
		if not rig_drawn:
			_draw_animal_art_in_rect(card, Rect2(center - helper_size * 0.5, helper_size), Color.WHITE)
	# Text appears when the face is open; it is never squeezed during rotation.
	if text_draw_scale.x < canvas_scale * 0.9: return
	var name_rect = Rect2(rect.position.x + 6, rect.end.y - name_height - 6, rect.size.x - 12, name_height)
	_draw_text_native(String(card.get("name", "")), name_rect, 32 if large else 24, COLOR_LINE, HORIZONTAL_ALIGNMENT_CENTER)


func _gacha_reward_card_rect(index: int, count: int) -> Rect2:
	count = max(1, count)
	if count == 1:
		return Rect2(228, 460, COLLECTION_CARD_SIZE.x * 2, COLLECTION_CARD_SIZE.y * 2)
	var row_counts = [2, 3, 3, 2] if count == 10 else []
	if row_counts.is_empty():
		var remaining = count
		while remaining > 0:
			var columns = mini(3, remaining)
			row_counts.append(columns)
			remaining -= columns
	var card_size = COLLECTION_CARD_SIZE
	var gap = Vector2(40, 28)
	var row = 0
	var col = clampi(index, 0, count - 1)
	while col >= row_counts[row]:
		col -= row_counts[row]
		row += 1
	var row_count = row_counts[row]
	var row_width = float(row_count) * card_size.x + float(row_count - 1) * gap.x
	var start_x = (DESIGN_SIZE.x - row_width) * 0.5
	if count == 10 and row in [1, 2]:
		start_x += -12.0 if row == 1 else 12.0
	var group_height = row_counts.size() * card_size.y + (row_counts.size() - 1) * gap.y
	var start_y = 298.0 + (716.0 - group_height) * 0.5
	return Rect2(Vector2(start_x + float(col) * (card_size.x + gap.x), start_y + float(row) * (card_size.y + gap.y)), card_size)


func _draw_gacha_fx(panel: Rect2) -> void:
	var progress = 1.0 - gacha_fx_timer / GACHA_FX_SECONDS
	var center = panel.get_center() + Vector2(0, 16)
	var pulse = sin(progress * PI)
	var ring_radius = 56.0 + progress * 150.0
	draw_circle(center, 58.0 + pulse * 22.0, Color(1.0, 0.70, 0.15, 0.16 + pulse * 0.10))
	draw_arc(center, ring_radius, 0.0, TAU, 72, Color(1.0, 0.88, 0.25, 0.95 - progress * 0.65), 7.0, true)
	draw_arc(center, 34.0 + pulse * 46.0, ui_time * 4.0, ui_time * 4.0 + TAU * 0.82, 48, COLOR_BLUE, 8.0, true)
	for i in range(12):
		var angle = float(i) / 12.0 * TAU + ui_time * 1.5
		var distance = 38.0 + progress * 190.0 + sin(ui_time * 5.0 + float(i)) * 8.0
		var pos = center + Vector2(cos(angle), sin(angle)) * distance
		var size = 5.0 + float(i % 3) * 2.0
		draw_circle(pos, size, COLOR_YELLOW if i % 2 == 0 else COLOR_ORANGE)
		draw_arc(pos, size + 1.5, 0.0, TAU, 12, COLOR_LINE, 1.2, true)
	_draw_gacha_star(center, 28.0 + pulse * 14.0, Color.WHITE)


func _draw_gacha_card_back(rect: Rect2, index: int) -> void:
	_box(rect, Color("304f76"), HanddrawnSkin.INK, 4)
	var inner = rect.grow(-12)
	draw_style_box(_ensure_gacha().card_back_frame(), inner)
	var star_size = minf(rect.size.x, rect.size.y) * 0.40
	draw_texture_rect(HanddrawnSkin.STAR, Rect2(rect.get_center() - Vector2.ONE * star_size * 0.5, Vector2.ONE * star_size), false)


func _draw_gacha_card_glow(rect: Rect2, progress: float) -> void:
	var alpha = maxf(0.0, 1.0 - progress)
	draw_rect(rect.grow(8.0), Color(COLOR_YELLOW.r, COLOR_YELLOW.g, COLOR_YELLOW.b, alpha * 0.22))
	draw_rect(rect.grow(8.0), Color(COLOR_YELLOW.r, COLOR_YELLOW.g, COLOR_YELLOW.b, alpha * 0.75), false, 4)


func _draw_gacha_star(center: Vector2, radius: float, color: Color) -> void:
	var points = PackedVector2Array()
	var colors = PackedColorArray()
	for i in range(10):
		var r = radius if i % 2 == 0 else radius * 0.45
		var angle = -PI * 0.5 + float(i) / 10.0 * TAU
		points.append(center + Vector2(cos(angle), sin(angle)) * r)
		colors.append(color)
	draw_polygon(points, colors)


func _draw_deck_screen() -> void:
	_draw_top_bar()
	_draw_card_frame(Rect2(220, 68, 280, 58), Color("bd8652"))
	_draw_text_center("出战编组", Rect2(40, 68, 640, 58), 42, HanddrawnSkin.INK)
	_cta(_animal_motion_gallery_button_rect(), "动作预览", false)
	_draw_card_frame(Rect2(34, 140, 652, 360))
	for i in range(DECK_SIZE):
		var slot_rect = _deck_slot_rect(i)
		var card_id = String(deck[i])
		_draw_card(slot_rect, _card_by_id(card_id), pending_equip_card_id == "" and card_id == selected_card_id)
		if pending_equip_card_id != "":
			_draw_deck_slot_breath(slot_rect, i)
	_draw_card_detail(Rect2(34, 520, 652, 128))
	_draw_card_frame(Rect2(220, 663, 280, 56), Color("bd8652"))
	_draw_text_center("所有卡牌", Rect2(0, 670, DESIGN_SIZE.x, 42), 34, HanddrawnSkin.INK)
	var collection_frame = _collection_frame_rect()
	_draw_card_frame(collection_frame)
	var collection_view = _collection_view_rect()
	var collection_cards = _available_collection_cards()
	deck_scroll = clampf(deck_scroll, 0.0, _collection_max_scroll_for_count(collection_cards.size()))
	var origin = Vector2(collection_view.position.x, collection_view.position.y - deck_scroll)
	for i in range(collection_cards.size()):
		var rect = _collection_card_rect(i, origin)
		if not rect.intersects(collection_view, true):
			continue
		var card = collection_cards[i]
		_draw_card_clipped(rect, card, String(card["id"]) == selected_card_id, collection_view)


func _draw_deck_slot_breath(rect: Rect2, index: int) -> void:
	var wave = (sin(ui_time * TAU * 1.25 + float(index) * 0.45) + 1.0) * 0.5
	var glow = rect.grow(5.0 + wave * 4.0)
	var line = Color(COLOR_YELLOW.r, COLOR_YELLOW.g, COLOR_YELLOW.b, 0.55 + wave * 0.30)
	line.a = snappedf(line.a, 0.05)
	var key = "equip-rim:" + line.to_html()
	if not deck_visual_styles.has(key):
		var style = StyleBoxFlat.new()
		style.bg_color = Color.TRANSPARENT
		style.border_color = line
		style.set_border_width_all(3)
		style.set_corner_radius_all(14)
		deck_visual_styles[key] = style
	draw_style_box(deck_visual_styles[key], glow)


func _draw_battle_screen() -> void:
	drawing_battle_world = true
	BattleWoodland.draw(self, _battle_view_rect(), _world_to_canvas(Vector2.ZERO), _battle_camera_zoom())
	var axial = _uses_axial_battle_map()
	battle_ground.draw(self, tiles, axial, Vector2.ZERO if axial else board_origin, _battle_camera_zoom(), battle_mode == BATTLE_MODE_MULTIPLAYER and not multiplayer_free_for_all, battle_match_seed)
	var local_team = _local_control_team()
	var purchasable_centers = PackedVector2Array()
	var purchasable_prices = PackedInt32Array()
	var view = _battle_view_rect().grow(HEX_SIZE * 1.5 * _battle_camera_zoom())
	for key in tiles:
		var tile: Dictionary = tiles[key]
		var center = _world_to_canvas(_hex_center(key))
		if axial and not view.has_point(center):
			continue
		var can_buy = _can_unlock(key, local_team)
		if can_buy:
			var price = _unlock_cost(key, local_team)
			_draw_world_tile_content(center, tile, true, price)
			purchasable_centers.append(center)
			purchasable_prices.append(price)
		elif not String(tile["building"]).is_empty():
			_draw_world_tile_content(center, tile, false, 0)
	_draw_unlockable_tile_borders(purchasable_centers, purchasable_prices, _gold_for_team(local_team))
	for unit in units:
		_draw_unit(unit)
	for effect in effects:
		_draw_effect(effect)
	drawing_battle_world = false
	_draw_top_bar()
	var ranked_ffa = battle_mode == BATTLE_MODE_MULTIPLAYER and multiplayer_free_for_all
	var ranking = _multiplayer_live_ranking() if ranked_ffa else []
	_draw_match_status(ranking)
	if _should_draw_3v3_team_scoreboard():
		_draw_3v3_team_scoreboard()
	if ranked_ffa:
		_draw_multiplayer_leaderboard(ranking)
	_draw_selection_panel()
	_draw_pause_button()
	if pause_open:
		_draw_pause_overlay()
	elif game_over:
		_draw_result_overlay()


func _draw_background() -> void:
	_draw_forest(Rect2(Vector2.ZERO, DESIGN_SIZE))


func _draw_top_bar() -> void:
	_resource(Rect2(46, 18, 186, 44), "金币", str(_display_gold()), COLOR_YELLOW)
	_resource(Rect2(488, 18, 186, 44), "券", str(gacha_tickets), COLOR_BLUE)


func _draw_match_status(ranking: Array = []) -> void:
	if battle_mode == BATTLE_MODE_MULTIPLAYER and not multiplayer_free_for_all:
		return
	var rect = Rect2(250, 18, 220, 44)
	_box(rect, HanddrawnSkin.NAVY, COLOR_LINE, 3)
	_draw_text_center(_match_status_text(ranking), rect, 19, Color.WHITE)


func _should_draw_3v3_team_scoreboard() -> bool:
	return (
		battle_mode == BATTLE_MODE_MULTIPLAYER
		and not multiplayer_free_for_all
		and room_players_per_side == MultiplayerRules.MAX_PLAYERS_PER_SIDE
	)


func _multiplayer_team_scoreboard_rect(side: int) -> Rect2:
	return Rect2(46.0 if side == 0 else 374.0, 70.0, 300.0, 34.0)


func _draw_3v3_team_scoreboard() -> void:
	for entry_value in _multiplayer_team_scoreboard_entries():
		if typeof(entry_value) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = entry_value
		var side = int(entry.get("side", -1))
		var rect = _multiplayer_team_scoreboard_rect(side)
		var fill = HanddrawnSkin.NAVY
		_box(rect, fill, COLOR_LINE, 2.0)
		var is_local = bool(entry.get("is_local", false))
		if is_local:
			draw_rect(rect.grow(2.0), COLOR_YELLOW, false, 2.5)
		var raw_colors = entry.get("team_colors", [])
		if typeof(raw_colors) == TYPE_ARRAY:
			for index in range(mini((raw_colors as Array).size(), 3)):
				var color_value = (raw_colors as Array)[index]
				if typeof(color_value) != TYPE_COLOR:
					continue
				var team_color: Color = color_value
				var center = rect.position + Vector2(16.0 + float(index) * 15.0, rect.size.y * 0.5)
				draw_circle(center, 5.0, team_color)
				draw_circle(center, 5.0, COLOR_LINE, false, 1.0)
		var label = "%s方 · %s" % ["A" if side == 0 else "B", "我方" if is_local else "敌方"]
		_draw_text_fit(label, Rect2(rect.position + Vector2(64, 7), Vector2(126, 20)), 18, Color.WHITE)
		_draw_text_right("%d 格" % int(entry.get("tiles", 0)), Rect2(rect.position + Vector2(194, 4), Vector2(94, 26)), 20, Color.WHITE)


func _draw_multiplayer_leaderboard(ranking: Array) -> void:
	var panel = Rect2(500, 148, 148, 184)
	_box(panel, HanddrawnSkin.NAVY, Color(0.05, 0.06, 0.08, 0.95), 3.0)
	_draw_text_center("地块排名", Rect2(panel.position + Vector2(8, 5), Vector2(panel.size.x - 16, 28)), 17, Color.WHITE)
	for index in range(ranking.size()):
		var entry: Dictionary = ranking[index]
		var team = int(entry.get("team", NEUTRAL))
		var alive = bool(entry.get("alive", false))
		var row = Rect2(panel.position + Vector2(7, 34 + index * 24), Vector2(panel.size.x - 14, 22))
		if team == _local_control_team():
			draw_rect(row, Color(1.0, 0.82, 0.28, 0.18))
			draw_rect(row, Color(1.0, 0.82, 0.28, 0.72), false, 1.5)
		var team_color = _team_color(team) if alive else Color(0.50, 0.52, 0.55)
		draw_circle(row.position + Vector2(10, 11), 5.0, team_color)
		var text_color = Color.WHITE if alive else Color(0.68, 0.70, 0.73)
		_draw_text_fit("%d  %d号" % [index + 1, team], Rect2(row.position + Vector2(20, 0), Vector2(64, row.size.y)), 14, text_color)
		_draw_text_right("%d格" % int(entry.get("tiles", 0)), Rect2(row.position + Vector2(82, 0), Vector2(row.size.x - 86, row.size.y)), 14, text_color)


func _match_status_text(ranking: Array = []) -> String:
	if battle_mode == BATTLE_MODE_MULTIPLAYER and multiplayer_free_for_all:
		return "%s  第%d/6" % [_countdown_text(battle_timer), maxi(1, _multiplayer_team_rank(_local_control_team(), ranking))]
	return _legacy_match_status_text()


func _countdown_text(seconds: float) -> String:
	var total_seconds = maxi(0, ceili(seconds))
	return "%02d:%02d" % [int(total_seconds / 60), total_seconds % 60]


func _legacy_match_status_text() -> String:
	if battle_mode == BATTLE_MODE_MULTIPLAYER:
		if multiplayer_free_for_all:
			return "自由混战  存活 %d/%d" % [_multiplayer_alive_count(), MultiplayerRules.TEAM_IDS.size()]
		var local_side = _multiplayer_side_for_team(_local_control_team())
		var enemy_side = 1 if local_side == 0 else 0
		return "%dV%d  我%d-敌%d" % [
			room_players_per_side,
			room_players_per_side,
			_multiplayer_side_alive_count(local_side),
			_multiplayer_side_alive_count(enemy_side),
		]
	var player_rank = String(_player_rank_state()["display"])
	if active_match_rank_key != "":
		player_rank = RankingRules.display_for_key_and_stars(active_match_rank_key, active_match_player_stars)
	var opponent_rank = String(active_match_mirror.get("rank_display", player_rank))
	return "%s  VS  %s" % [player_rank, opponent_rank]


func _rank_result_text() -> String:
	if last_rank_result.is_empty():
		return "当前段位 " + String(_player_rank_state()["display"])
	var fallback_rank = _player_rank_state()
	var rank_state = last_rank_result.get("new_rank", fallback_rank)
	return "当前段位 " + String(rank_state.get("display", fallback_rank["display"]))


func _draw_nav() -> void:
	for i in range(NAV_ITEMS.size()):
		var item = NAV_ITEMS[i]
		var rect = _nav_rect(i)
		var id = String(item["id"])
		var active = (screen == id) or (screen == SCREEN_LOBBY and id == SCREEN_LOBBY)
		_box(rect, HanddrawnSkin.PRIMARY if active else HanddrawnSkin.NAV_IDLE, COLOR_LINE, 0)
		_draw_nav_icon(rect, i, bool(item.get("locked", false)))
		_draw_text_center(String(item["label"]), Rect2(rect.position + Vector2(0, 84), Vector2(rect.size.x, 34)), 24, HanddrawnSkin.INK if active else Color.WHITE)
		if id == SCREEN_HOME and home_view != null and home_view.has_dot():
			draw_circle(rect.position + Vector2(rect.size.x - 8, 8), 9, HanddrawnSkin.UPGRADE_DOT)


func _draw_nav_icon(rect: Rect2, index: int, locked: bool) -> void:
	var size = Vector2(74, 74)
	var pos = rect.position + Vector2((rect.size.x - size.x) * 0.5, 7)
	draw_texture_rect(HanddrawnSkin.NAV_ICONS[index], Rect2(pos, size), false)
	if locked:
		_draw_lock(pos + Vector2(69, 8))


func _draw_board_frame() -> void:
	pass # Compatibility hook: terrain is the full-page backdrop, never framed.


func _draw_board_view_mask() -> void:
	pass # Viewport edges provide clipping; no board-sized UI mask.


func _draw_world_tile_content(center: Vector2, tile: Dictionary, can_unlock: bool, unlock_cost: int) -> void:
	var camera_zoom = _battle_camera_zoom()
	if not is_equal_approx(camera_zoom, 1.0):
		_set_tracked_draw_transform(
			canvas_offset + center * canvas_scale,
			0.0,
			Vector2.ONE * canvas_scale * camera_zoom
		)
		center = Vector2.ZERO
	if String(tile["building"]) != "":
		_draw_building(center, tile)
	elif can_unlock:
		_draw_site(center, tile, unlock_cost)
	if not is_equal_approx(camera_zoom, 1.0):
		_set_tracked_draw_transform(canvas_offset, 0.0, Vector2(canvas_scale, canvas_scale))


func _draw_unlockable_tile_borders(centers: PackedVector2Array, prices: PackedInt32Array, gold: int) -> void:
	for i in centers.size():
		var points = _closed_points(_hex_points(centers[i]))
		if gold >= prices[i]:
			# A narrow gold under-stroke keeps bright yellow readable on yellow land.
			draw_polyline(points, HanddrawnSkin.TILE_READY_EDGE, 6.0, true)
			draw_polyline(points, HanddrawnSkin.TILE_READY, 3.5, true)
		else:
			draw_polyline(points, HanddrawnSkin.TILE_UNAVAILABLE, 4.0, true)


func _draw_site(center: Vector2, tile: Dictionary, cost: int) -> void:
	_draw_site_icon(center + Vector2(0, -11), tile)
	var affordable = _gold_for_team(_local_control_team()) >= cost
	_draw_site_cost(center + Vector2(0, 18), cost, affordable)


func _draw_site_icon(center: Vector2, tile: Dictionary) -> void:
	var site = String(tile.get("site", ""))
	var ink = Color(0.07, 0.09, 0.14, 0.88)
	var shadow = Color(0, 0, 0, 0.16)
	match site:
		"mystery":
			_draw_mystery_site_icon(center, ink, shadow)
		"tower":
			_draw_quality_tower(center, _tile_visual_rarity(tile), false)
		"mine":
			_draw_mine_site_icon(center, ink, shadow)
		_:
			_draw_quality_camp(center, _tile_visual_rarity(tile), false)


func _draw_site_cost(center: Vector2, cost: int, affordable: bool) -> void:
	var tint = Color.WHITE if affordable else Color("a4a6a8")
	draw_texture_rect(HanddrawnSkin.COIN, Rect2(center + Vector2(-25, -10), Vector2(20, 20)), false, tint)
	_draw_text_center(str(cost), Rect2(center + Vector2(-7, -13), Vector2(41, 26)), 17, HanddrawnSkin.INK)



func _draw_mystery_site_icon(center: Vector2, ink: Color, shadow: Color) -> void:
	_draw_text_center("?", Rect2(center + Vector2(-16, -22), Vector2(32, 38)), 31, shadow)
	_draw_text_center("?", Rect2(center + Vector2(-16, -24), Vector2(32, 38)), 31, ink)
	draw_rect(Rect2(center + Vector2(-3, 13), Vector2(6, 5)), ink)


func _draw_mine_site_icon(center: Vector2, ink: Color, shadow: Color) -> void:
	_draw_mine_icon(center, Color("686874"), ink, Color("aaa69c"))


func _draw_quality_camp(center: Vector2, rarity: String, unlocked: bool) -> void:
	var main = _rarity_color(rarity) if unlocked else Color("71583f")
	var outline = COLOR_LINE if unlocked else Color(0.04, 0.05, 0.08, 0.95)
	var accent = main.lightened(0.30) if unlocked else Color(0.26, 0.28, 0.33, 0.90)
	_draw_camp_icon(center, main, outline, accent)


func _draw_quality_tower(center: Vector2, rarity: String, unlocked: bool) -> void:
	var main = _rarity_color(rarity) if unlocked else Color("566071")
	var outline = COLOR_LINE if unlocked else Color(0.04, 0.05, 0.08, 0.95)
	var accent = main.lightened(0.34) if unlocked else Color(0.26, 0.28, 0.33, 0.90)
	_draw_tower_icon(center, main, outline, accent)


func _draw_quality_mine(center: Vector2, unlocked: bool) -> void:
	var main = _rarity_color("epic") if unlocked else Color(0.07, 0.09, 0.14, 0.88)
	var outline = COLOR_LINE if unlocked else Color(0.04, 0.05, 0.08, 0.95)
	var accent = COLOR_GOLD if unlocked else Color(0.26, 0.28, 0.33, 0.90)
	_draw_mine_icon(center, main, outline, accent)


func _draw_camp_icon(center: Vector2, fill: Color, line: Color, accent: Color) -> void:
	var c = center + Vector2(0, 5)
	var body = Rect2(c + Vector2(-17, -4), Vector2(34, 22))
	draw_rect(Rect2(body.position + Vector2(0, 4), body.size), Color(0, 0, 0, 0.18))
	_draw_shape([
		c + Vector2(-22, -4),
		c + Vector2(0, -22),
		c + Vector2(22, -4),
	], fill, line, 3.0)
	draw_rect(body, fill.darkened(0.16))
	draw_rect(body, line, false, 3.0)
	draw_rect(Rect2(c + Vector2(-5, 5), Vector2(10, 13)), Color(0.06, 0.07, 0.10, 0.92))
	draw_line(c + Vector2(-14, 0), c + Vector2(14, 0), accent, 2.2, true)


func _draw_tower_icon(center: Vector2, fill: Color, line: Color, accent: Color) -> void:
	var c = center + Vector2(0, 4)
	draw_rect(Rect2(c + Vector2(-11, 21), Vector2(22, 5)), Color(0, 0, 0, 0.18))
	_draw_shape([
		c + Vector2(-10, 21),
		c + Vector2(-7, -13),
		c + Vector2(0, -24),
		c + Vector2(7, -13),
		c + Vector2(10, 21),
	], fill.darkened(0.10), line, 3.0)
	draw_rect(Rect2(c + Vector2(-5, -5), Vector2(10, 19)), fill)
	draw_rect(Rect2(c + Vector2(-5, -5), Vector2(10, 19)), line, false, 2.0)
	draw_line(c + Vector2(-14, -12), c + Vector2(14, -12), accent, 2.4, true)
	draw_circle(c + Vector2(0, -20), 4.2, accent)
	draw_circle(c + Vector2(0, -20), 4.2, line, false, 1.6)


func _draw_mine_icon(center: Vector2, fill: Color, line: Color, accent: Color) -> void:
	var c = center + Vector2(0, 5)
	draw_rect(Rect2(c + Vector2(-21, 17), Vector2(42, 5)), Color(0, 0, 0, 0.18))
	_draw_shape([
		c + Vector2(-23, 17),
		c + Vector2(-10, -9),
		c + Vector2(0, 4),
		c + Vector2(11, -17),
		c + Vector2(24, 17),
	], fill, line, 3.0)
	draw_line(c + Vector2(-12, 9), c + Vector2(-4, -3), accent, 3.0, true)
	draw_line(c + Vector2(3, 7), c + Vector2(12, -9), accent, 3.0, true)


func _draw_simple_site_symbol(center: Vector2, symbol: String, ink: Color, shadow: Color) -> void:
	_draw_text_center(symbol, Rect2(center + Vector2(-17, -21), Vector2(34, 38)), 28, shadow)
	_draw_text_center(symbol, Rect2(center + Vector2(-17, -23), Vector2(34, 38)), 28, ink)
	draw_rect(Rect2(center + Vector2(-4, 12), Vector2(8, 5)), ink)


func _draw_simple_building_symbol(center: Vector2, symbol: String, rarity: String, unlocked: bool) -> void:
	if not unlocked:
		_draw_simple_site_symbol(center, symbol, Color(0.07, 0.09, 0.14, 0.88), Color(0, 0, 0, 0.16))
		return
	var rank = _rarity_sort_rank(rarity)
	var main = COLOR_GOLD if symbol == "矿" else _rarity_color(rarity)
	var radius = 17.0 + float(rank) * 2.5
	var c = center + Vector2(0, -2.0 - float(rank) * 0.7)
	draw_circle(c + Vector2(0, 4), radius, Color(0, 0, 0, 0.18))
	draw_circle(c, radius, main.darkened(0.05))
	draw_arc(c, radius + 1.0, 0.0, TAU, 28, COLOR_LINE, 3.0, true)
	_draw_text_center(symbol, Rect2(c + Vector2(-18, -22), Vector2(36, 40)), 26 + rank, Color.WHITE)


func _draw_building(center: Vector2, tile: Dictionary) -> void:
	var building = String(tile["building"])
	if building == "barracks" or building == "hall":
		_draw_quality_camp(center + Vector2(0, -7), _building_visual_rarity(tile), true)
	elif building == "tower":
		var tower_texture = _tower_card_texture(tile)
		if tower_texture != null:
			_draw_texture_contained(tower_texture, _tower_art_rect(center, _building_visual_rarity(tile)))
		else:
			_draw_quality_tower(center + Vector2(0, -7), _building_visual_rarity(tile), true)
	elif building == "mine":
		_draw_quality_mine(center + Vector2(0, -7), true)
	else:
		var size = Vector2(66, 66)
		if building == "base":
			size = Vector2(78, 78)
		draw_texture_rect(_building_texture(building), Rect2(center - size * 0.5 + Vector2(0, -8), size), false)
	if building == "barracks" or building == "hall":
		_draw_building_summon_progress(center, tile)
	elif building == "base" or building == "mine":
		_draw_building_income_progress(center)
	_draw_building_health_bar(center, tile)


func _tower_art_rect(center: Vector2, rarity: String) -> Rect2:
	# The caller already applies camera zoom to building content.
	var size = float({"common": 56.0, "rare": 66.0, "epic": 76.0, "legendary": 84.0}.get(rarity, 56.0))
	return Rect2(center + Vector2(-size * 0.5, 20.0 - size), Vector2.ONE * size)


func _draw_building_summon_progress(center: Vector2, tile: Dictionary) -> void:
	var building = String(tile.get("building", ""))
	var delay = _building_delay(building, int(tile.get("team", PLAYER)), String(tile.get("site_card", "")))
	if delay <= 0.0:
		return
	var remaining = clampf(float(tile.get("spawn_timer", 0.0)), 0.0, delay)
	var pct = clampf(1.0 - remaining / delay, 0.0, 1.0)
	var spawn_state = _camp_spawn_state(tile)
	var bar_color = COLOR_ORANGE if spawn_state == "population_full" else COLOR_YELLOW
	_draw_compact_bar(Rect2(center + Vector2(-21, 19), Vector2(42, 5)), pct, bar_color)
	if spawn_state == "population_full":
		_draw_camp_capacity_badge(center)


func _draw_building_income_progress(center: Vector2) -> void:
	_draw_compact_bar(Rect2(center + Vector2(-21, 19), Vector2(42, 5)), _building_income_progress(), COLOR_YELLOW)


func _building_income_progress() -> float:
	var remaining = clampf(income_timer, 0.0, INCOME_INTERVAL)
	return clampf(1.0 - remaining / INCOME_INTERVAL, 0.0, 1.0)


func _draw_camp_capacity_badge(center: Vector2) -> void:
	var badge_rect = Rect2(center + Vector2(-30, 11), Vector2(16, 14))
	draw_rect(badge_rect, COLOR_ORANGE)
	draw_rect(badge_rect, COLOR_LINE, false, 1.2)
	_draw_text_center("满", Rect2(badge_rect.position + Vector2(0, -1), badge_rect.size), 10, COLOR_LINE)


func _draw_building_health_bar(center: Vector2, tile: Dictionary) -> void:
	var max_hp = float(tile.get("max_hp", 0.0))
	var team = int(tile["team"])
	if battle_mode == BATTLE_MODE_MULTIPLAYER:
		_draw_team_marker(center + Vector2(29, 29), team)
	if not _should_draw_building_health_bar(tile):
		return
	var hp = float(tile.get("hp", 0.0))
	var pct = clampf(hp / max_hp, 0.0, 1.0)
	_draw_compact_bar(Rect2(center + Vector2(-23, 27), Vector2(46, 5)), pct, _team_health_color(team), 3.0)


func _should_draw_building_health_bar(tile: Dictionary) -> bool:
	var max_hp = float(tile.get("max_hp", 0.0))
	return max_hp > 0.0 and float(tile.get("hp", 0.0)) < max_hp - 0.001


func _draw_compact_bar(rect: Rect2, pct: float, fill: Color, min_fill_width: float = 0.0) -> void:
	var clamped_pct = clampf(pct, 0.0, 1.0)
	draw_rect(rect, Color(0.04, 0.05, 0.08, 0.78))
	if clamped_pct > 0.0:
		var inner_width = maxf(0.0, rect.size.x - 2.0)
		var fill_width = minf(inner_width, maxf(inner_width * clamped_pct, min_fill_width))
		draw_rect(Rect2(rect.position + Vector2(1, 1), Vector2(fill_width, rect.size.y - 2.0)), fill)
	draw_rect(rect, COLOR_LINE, false, 1.0)


func _building_visual_rarity(tile: Dictionary) -> String:
	var building = String(tile.get("building", ""))
	if building == "barracks" or building == "hall" or building == "tower":
		var card = _card_by_id(String(tile.get("site_card", "")))
		if not card.is_empty():
			return String(card.get("rarity", "common"))
	var target = String(tile.get("site_target_rarity", ""))
	return target if target != "" else "common"


func _tile_visual_rarity(tile: Dictionary) -> String:
	var target = String(tile.get("site_target_rarity", ""))
	return target if target != "" else "common"


func _draw_shape(points: Array, fill: Color, line: Color, width: float) -> void:
	var polygon = PackedVector2Array()
	var colors = PackedColorArray()
	for point in points:
		polygon.append(point)
		colors.append(fill)
	draw_polygon(polygon, colors)
	if width > 0.0:
		draw_polyline(_closed_points(polygon), line, width)


func _draw_unit(unit: Dictionary) -> void:
	var world_pos = Vector2(unit["pos"])
	var card = _unit_card(unit)
	var card_id = String(card.get("id", ""))
	var visual_scale = _animal_rarity_visual_scale(card)
	var camera_zoom = _battle_camera_zoom()
	var art_visual_scale = visual_scale * _animal_art_display_scale(card) * camera_zoom
	var pos = _world_to_canvas(world_pos)
	if _uses_axial_battle_map() and not _battle_view_rect().grow(54.0 * art_visual_scale).has_point(pos):
		return
	var team = int(unit["team"])
	if int(unit.get("id", -1)) == selected_unit_id:
		var selection_center = pos + Vector2(0.0, 14.0 - 22.0 * visual_scale)
		var selection_color = _team_color(team).lightened(0.20)
		selection_color.a = 0.94
		draw_circle(selection_center, maxf(28.0, 30.0 * visual_scale), selection_color, false, 2.4, true)
	draw_circle(pos + Vector2(0, 14), 17.0 * visual_scale * camera_zoom, Color(0, 0, 0, 0.18))
	var aura = String(animal_skills.profile(unit).get("aura", ""))
	if aura != "":
		var aura_color = {"stats": Color("75df9f"), "critical": Color("efbe57"), "jump": Color("87cbef")}.get(aura, Color.WHITE)
		var foot = pos + Vector2(0, 14)
		var phase = Time.get_ticks_msec() * 0.0007
		draw_arc(foot, 23 * camera_zoom, phase, phase + TAU, 32, Color(aura_color, 0.75), 2, true)
		draw_arc(foot, 18 * camera_zoom, -phase, -phase + PI * 1.6, 24, Color(aura_color, 0.48), 2, true)
		for n in range(4):
			var direction = Vector2.from_angle(phase + n * PI * 0.5)
			draw_line(foot + direction * 20 * camera_zoom, foot + direction * 26 * camera_zoom, aura_color, 2, true)
	if unit.has("charge_windup"):
		var charge_dir = _battle_view_vector(world_pos.direction_to(Vector2(unit.get("charge_finish", world_pos))))
		draw_line(pos, pos + charge_dir * 38, Color("e58c39"), 3, true)
		draw_arc(pos + Vector2(0, 14), 23, -PI * 0.5, -PI * 0.5 + TAU * (1 - float(unit.charge_windup) / 2), 30, Color("ffce50"), 3, true)
	var texture = _card_texture(card)
	var visual_unit = unit.duplicate()
	for direction_key in ["motion_direction", "motion_move_direction", "motion_pending_direction"]:
		if visual_unit.has(direction_key):
			visual_unit[direction_key] = _battle_view_vector(Vector2(visual_unit[direction_key]))
	var pose: Dictionary
	var bottom_padding_ratio = _animal_art_bottom_padding_ratio(card)
	var source_rect = Rect2()
	var rig_drawn = false
	if _has_animal_rig(card):
		var rig_state = _animal_rig_unit_state(card, visual_unit, camera_zoom)
		rig_drawn = _draw_animal_rig_at_foot(card, pos + Vector2(0, 14), Vector2(44, 44), rig_state["pose"], art_visual_scale, bottom_padding_ratio, String(rig_state["action"]), float(rig_state["time"]))
		if rig_drawn:
			pose = rig_state["pose"]
	if not rig_drawn:
		pose = UnitMotionFeedback.pose(visual_unit)
		pose["offset"] = Vector2(pose.get("offset", Vector2.ZERO)) + Vector2(sin(float(unit.get("dodge_time", 0)) / 0.3 * PI) * 18, -float(unit.get("jump_height", 0)))
		# Existing fox sequences remain the first fallback when no usable rig exists.
		var sequence_sample = UnitSequenceAnimation.sample_for_unit(card_id, unit, Time.get_ticks_msec() * 0.001)
		if not sequence_sample.is_empty():
			texture = sequence_sample["texture"]
			source_rect = sequence_sample["source_rect"]
			bottom_padding_ratio = float(sequence_sample["bottom_padding_ratio"])
			if String(sequence_sample.get("embedded_motion", "")) != "":
				pose = {"offset": Vector2.ZERO, "scale": Vector2.ONE, "rotation": 0.0}
		pose["offset"] = Vector2(pose.get("offset", Vector2.ZERO)) + _jump_contact_visual_offset(unit, camera_zoom)
		_draw_animal_texture_at_foot(texture, pos + Vector2(0, 14), Vector2(44, 44), pose, art_visual_scale, bottom_padding_ratio, source_rect)
	var pct = clampf(float(unit["hp"]) / float(unit["max_hp"]), 0.0, 1.0)
	var visible_rect = _animal_texture_visible_rect(texture, source_rect)
	var art_bounds = _animal_texture_canvas_bounds(pos + Vector2(0, 14), Vector2(44, 44), pose, art_visual_scale, bottom_padding_ratio, visible_rect)
	var health_rect = _animal_head_health_rect(art_bounds, camera_zoom)
	_draw_compact_bar(health_rect, pct, _team_health_color(team))
	if battle_mode == BATTLE_MODE_MULTIPLAYER:
		_draw_team_marker(Vector2(health_rect.end.x + 10, health_rect.get_center().y), team)


func _jump_contact_visual_offset(unit: Dictionary, zoom: float) -> Vector2:
	if UnitMotionFeedback.current_kind(unit) != UnitMotionFeedback.KIND_ATTACK:
		return Vector2.ZERO
	var progress = clampf(1.0 - float(unit.get("motion_time", 0.0)) / maxf(0.001, float(unit.get("motion_duration", 0.24))), 0.0, 1.0)
	return _battle_view_vector(Vector2(unit.get("motion_direction", Vector2.RIGHT))).normalized() * float(unit.get("contact_lunge", 0.0)) * zoom * sin(progress * PI)


func _animal_rig_unit_state(card: Dictionary, visual_unit: Dictionary, zoom: float) -> Dictionary:
	var kind = UnitMotionFeedback.current_kind(visual_unit)
	var action = "idle"
	var action_time = ui_time + float(int(visual_unit.get("id", 0)) % 97) * 0.173
	var pose = {"offset": Vector2.ZERO, "scale": Vector2.ONE, "rotation": 0.0}
	if kind == UnitMotionFeedback.KIND_ATTACK:
		action = "attack"
		var progress = clampf(1.0 - float(visual_unit.get("motion_time", 0.0)) / maxf(0.001, float(visual_unit.get("motion_duration", 0.24))), 0.0, 1.0)
		action_time = progress * _animal_rig_duration(card, action)
	elif kind != "":
		# Hit and stat/death reactions have no authored clip: keep the gameplay reaction,
		# sampling a still rig so a second idle sway cannot compound the body transform.
		pose = UnitMotionFeedback.pose(visual_unit)
		action_time = 0.0
	elif bool(visual_unit.get("motion_moving", false)):
		action = "move"
	pose["offset"] = Vector2(pose.get("offset", Vector2.ZERO)) + Vector2(sin(float(visual_unit.get("dodge_time", 0)) / 0.3 * PI) * 18, -float(visual_unit.get("jump_height", 0)))
	# visual_unit directions have already been projected into the battle camera.
	if kind == UnitMotionFeedback.KIND_ATTACK:
		var progress = clampf(1.0 - float(visual_unit.get("motion_time", 0.0)) / maxf(0.001, float(visual_unit.get("motion_duration", 0.24))), 0.0, 1.0)
		pose["offset"] += Vector2(visual_unit.get("motion_direction", Vector2.RIGHT)).normalized() * float(visual_unit.get("contact_lunge", 0.0)) * zoom * sin(progress * PI)
	return {"action": action, "time": action_time, "pose": pose}


func _animal_rig() -> Script:
	if animal_rig_renderer == null and ResourceLoader.exists(ANIMAL_RIG_RENDERER_PATH):
		animal_rig_renderer = load(ANIMAL_RIG_RENDERER_PATH) as Script
	return animal_rig_renderer


func _has_animal_rig(card: Dictionary) -> bool:
	if not CardRules.is_animal_card(card):
		return false
	var renderer = _animal_rig()
	return renderer != null and renderer.has_rig(String(card.get("id", "")))


func _animal_rig_duration(card: Dictionary, action: String) -> float:
	var renderer = _animal_rig()
	return maxf(0.001, float(renderer.duration(String(card.get("id", "")), action))) if renderer != null else 1.0


func _draw_animal_rig_visible(card: Dictionary, target: Rect2, action: String, time_seconds: float, tint: Color = Color.WHITE, flip_h: bool = false) -> bool:
	if not target.has_area() or not _has_animal_rig(card):
		return false
	return bool(_animal_rig().draw(self, String(card.get("id", "")), action, time_seconds, target, tint, flip_h))


func _draw_animal_rig_in_rect(card: Dictionary, rect: Rect2, action: String, time_seconds: float, tint: Color = Color.WHITE, flip_h: bool = false) -> bool:
	if not _has_animal_rig(card):
		return false
	var size = rect.size * _animal_art_display_scale(card)
	var full = Rect2(rect.get_center() - size * 0.5, size)
	var visible = _animal_texture_visible_rect(_card_texture(card))
	var target = Rect2(full.position + full.size * visible.position, full.size * visible.size)
	return _draw_animal_rig_visible(card, target, action, time_seconds, tint, flip_h)


func _draw_animal_rig_at_foot(card: Dictionary, foot: Vector2, size: Vector2, pose: Dictionary, visual_scale: float, bottom_padding_ratio: float, action: String, time_seconds: float) -> bool:
	if not _has_animal_rig(card):
		return false
	var full = _animal_texture_foot_rect(size, bottom_padding_ratio)
	var visible = _animal_texture_visible_rect(_card_texture(card))
	var target = Rect2(full.position + full.size * visible.position, full.size * visible.size)
	_set_tracked_draw_transform(canvas_offset + (foot + Vector2(pose.get("offset", Vector2.ZERO))) * canvas_scale, float(pose.get("rotation", 0.0)), _animal_texture_draw_scale(pose, visual_scale) * canvas_scale)
	var drawn = _draw_animal_rig_visible(card, target, action, time_seconds)
	_set_tracked_draw_transform(canvas_offset, 0.0, Vector2.ONE * canvas_scale)
	return drawn


func _animal_texture_visible_rect(texture: Texture2D, source_rect: Rect2 = Rect2()) -> Rect2:
	var full = Rect2(0, 0, 1, 1)
	if texture == null: return full
	var texture_id = texture.get_instance_id()
	var cache = animal_texture_visible_rect_cache
	var cache_key: Variant = texture_id
	if source_rect.has_area():
		if not animal_region_visible_rect_cache.has(texture_id):
			animal_region_visible_rect_cache[texture_id] = {}
		cache = animal_region_visible_rect_cache[texture_id]
		cache_key = source_rect
	if cache.has(cache_key):
		return cache[cache_key]
	var image = texture.get_image()
	if image == null: return full
	if image.is_compressed(): image.decompress()
	var region = Rect2i(source_rect) if source_rect.has_area() else Rect2i(Vector2i.ZERO, image.get_size())
	region = region.intersection(Rect2i(Vector2i.ZERO, image.get_size()))
	var visible = full
	if region.has_area():
		var used = image.get_region(region).get_used_rect()
		if used.has_area():
			visible = Rect2(Vector2(used.position) / Vector2(region.size), Vector2(used.size) / Vector2(region.size))
	cache[cache_key] = visible
	return visible


func _animal_texture_canvas_bounds(foot: Vector2, size: Vector2, pose: Dictionary, visual_scale: float, bottom_padding_ratio: float, visible_rect: Rect2 = Rect2(0, 0, 1, 1)) -> Rect2:
	var rect = _animal_texture_foot_rect(size, bottom_padding_ratio)
	# Transparent sprite padding is not the animal's head. Cache alpha bounds,
	# then transform that rectangle with exactly the same pose as the artwork.
	rect = Rect2(rect.position + rect.size * visible_rect.position, rect.size * visible_rect.size)
	var scale = _animal_texture_draw_scale(pose, visual_scale)
	var origin = foot + Vector2(pose.get("offset", Vector2.ZERO))
	var rotation = float(pose.get("rotation", 0.0))
	if rotation == 0.0 and scale.x >= 0.0 and scale.y >= 0.0:
		return Rect2(origin + rect.position * scale, rect.size * scale)
	var points = [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]
	var bounds = Rect2(origin + (Vector2(points[0]) * scale).rotated(rotation), Vector2.ZERO)
	for point in points:
		bounds = bounds.expand(origin + (Vector2(point) * scale).rotated(rotation))
	return bounds


func _animal_head_health_rect(art_bounds: Rect2, zoom: float) -> Rect2:
	var width = clampf(36.0 * zoom, 36.0, 52.0)
	return Rect2(Vector2(art_bounds.get_center().x - width * 0.5, art_bounds.position.y - 14), Vector2(width, 6))


func _animal_rarity_visual_scale(card: Dictionary) -> float:
	var rarity = String(card.get("rarity", "common")).to_lower()
	return float(ANIMAL_RARITY_VISUAL_SCALES.get(rarity, 1.0))


func _animal_art_display_scale(card: Dictionary) -> float:
	var card_id = String(card.get("id", ""))
	return INTEGRATED_ANIMAL_ART_DISPLAY_SCALE if INTEGRATED_ANIMAL_ART_CARD_IDS.has(card_id) else 1.0


func _animal_art_bottom_padding_ratio(card: Dictionary) -> float:
	return float(INTEGRATED_ANIMAL_ART_CARD_IDS.get(String(card.get("id", "")), 0.0))


func _animal_art_visual_scale(card: Dictionary) -> float:
	return _animal_rarity_visual_scale(card) * _animal_art_display_scale(card)


func _battle_animal_art_visual_scale(card: Dictionary) -> float:
	return _animal_art_visual_scale(card) * _battle_camera_zoom()


func _animal_texture_draw_scale(pose: Dictionary, visual_scale: float) -> Vector2:
	return Vector2(pose.get("scale", Vector2.ONE)) * visual_scale


func _draw_animal_art_in_rect(card: Dictionary, rect: Rect2, tint: Color = Color.WHITE, external_clip: Rect2 = Rect2()) -> void:
	var display_scale = _animal_art_display_scale(card)
	var draw_size = rect.size * display_scale
	var draw_rect = Rect2(rect.get_center() - draw_size * 0.5, draw_size)
	if _rect_has_area(external_clip):
		_draw_texture_rect_clipped(_card_texture(card), draw_rect, external_clip, tint)
	else:
		draw_texture_rect(_card_texture(card), draw_rect, false, tint)


func _animal_texture_foot_rect(size: Vector2, bottom_padding_ratio: float = 0.0) -> Rect2:
	var padding = size.y * clampf(bottom_padding_ratio, 0.0, 1.0)
	return Rect2(Vector2(-size.x * 0.5, -size.y + padding), size)


func _draw_animal_texture_at_foot(texture: Texture2D, foot: Vector2, size: Vector2, pose: Dictionary, visual_scale: float = 1.0, bottom_padding_ratio: float = 0.0, source_rect: Rect2 = Rect2()) -> void:
	var offset = Vector2(pose.get("offset", Vector2.ZERO))
	var draw_scale = _animal_texture_draw_scale(pose, visual_scale)
	var rotation = float(pose.get("rotation", 0.0))
	draw_set_transform(canvas_offset + (foot + offset) * canvas_scale, rotation, draw_scale * canvas_scale)
	var draw_rect = _animal_texture_foot_rect(size, bottom_padding_ratio)
	if source_rect.size.x > 0.0 and source_rect.size.y > 0.0:
		draw_texture_rect_region(texture, draw_rect, source_rect)
	else:
		draw_texture_rect(texture, draw_rect, false)
	draw_set_transform(canvas_offset, 0.0, Vector2(canvas_scale, canvas_scale))


func _team_health_color(team: int) -> Color:
	return _team_color(team)


func _initialize_battle_team_colors(match_seed: int) -> void:
	team_territory_colors.clear()
	team_unlocked_colors.clear()
	var random = RandomNumberGenerator.new()
	random.seed = posmod(hash("%d:team_palette" % match_seed), 2147483646) + 1
	if battle_mode == BATTLE_MODE_MULTIPLAYER and not multiplayer_free_for_all:
		var warm_rotation = random.randi_range(0, ROOM_WARM_HUES.size() - 1)
		var cool_rotation = random.randi_range(0, ROOM_COOL_HUES.size() - 1)
		for index in range(3):
			var warm_hue = float(ROOM_WARM_HUES[(index + warm_rotation) % ROOM_WARM_HUES.size()])
			var cool_hue = float(ROOM_COOL_HUES[(index + cool_rotation) % ROOM_COOL_HUES.size()])
			_set_team_palette(index + 1, warm_hue + random.randf_range(-0.012, 0.012), random)
			_set_team_palette(index + 4, cool_hue + random.randf_range(-0.012, 0.012), random)
		return
	var teams = MultiplayerRules.TEAM_IDS.duplicate() if battle_mode == BATTLE_MODE_MULTIPLAYER else [PLAYER, ENEMY]
	var hue_offset = random.randf()
	var hue_step = 1.0 / float(teams.size())
	for index in range(teams.size()):
		var hue = hue_offset + float(index) * hue_step + random.randf_range(-0.015, 0.015)
		_set_team_palette(int(teams[index]), hue, random)


func _set_team_palette(team: int, _hue: float, random: RandomNumberGenerator) -> void:
	# Keep RNG consumption stable; palette changes must not perturb gameplay seeds.
	random.randf_range(0.30, 0.36)
	random.randf_range(0.78, 0.84)
	var terrain_id = HanddrawnSkin.terrain_index(team, battle_mode == BATTLE_MODE_MULTIPLAYER and not multiplayer_free_for_all, battle_match_seed)
	var team_color: Color = HanddrawnSkin.TERRAIN_COLORS[terrain_id]
	team_territory_colors[team] = team_color
	team_unlocked_colors[team] = team_color


func _team_color(team: int) -> Color:
	if team_unlocked_colors.has(team):
		return team_unlocked_colors[team]
	if battle_mode != BATTLE_MODE_MULTIPLAYER:
		if team == PLAYER:
			return COLOR_GREEN
		if team == ENEMY:
			return COLOR_RED
		return COLOR_YELLOW
	match team:
		1:
			return Color(0.96, 0.22, 0.12)
		2:
			return Color(1.00, 0.50, 0.05)
		3:
			return Color(0.96, 0.76, 0.06)
		4:
			return Color(0.36, 0.54, 0.70)
		5:
			return Color(0.34, 0.59, 0.57)
		6:
			return Color(0.51, 0.47, 0.65)
		_:
			return Color(0.70, 0.70, 0.64)


func _team_territory_color(team: int) -> Color:
	return _team_color(team)


func _team_unlocked_color(team: int) -> Color:
	if team_unlocked_colors.has(team):
		return team_unlocked_colors[team]
	return _team_color(team)


func _draw_team_marker(center: Vector2, team: int) -> void:
	draw_circle(center, 8.0, Color(0.04, 0.05, 0.08, 0.92))
	draw_circle(center, 6.2, _team_color(team))
	var number_color = COLOR_LINE if battle_mode == BATTLE_MODE_MULTIPLAYER and team in [2, 3] else Color.WHITE
	_draw_text_center(str(team), Rect2(center + Vector2(-6, -7), Vector2(12, 12)), 10, number_color)


func _is_world_pos_visible(pos: Vector2, margin: float = 0.0) -> bool:
	return _battle_view_rect().grow(margin * _battle_camera_zoom()).has_point(_world_to_canvas(pos))


func _tile_display_card(tile: Dictionary) -> Dictionary:
	var building = String(tile.get("building", ""))
	if building == "mine":
		var mine_card_id = String(tile.get("site_card", MINE_CARD_ID))
		var mine_card = _card_by_id(mine_card_id if mine_card_id != "" else MINE_CARD_ID)
		return mine_card if _card_kind(mine_card) == CARD_KIND_MINE else {}
	if building == "barracks" or building == "hall":
		var animal_card = _card_by_id(String(tile.get("site_card", "")))
		return animal_card if _card_kind(animal_card) == CARD_KIND_ANIMAL else {}
	if building == "tower":
		var defense_card = _card_by_id(String(tile.get("site_card", "")))
		return defense_card if _card_kind(defense_card) == CARD_KIND_DEFENSE else {}
	return {}


func _tower_card_texture(tile: Dictionary) -> Texture2D:
	var card = _tile_display_card(tile)
	if card.is_empty() or _card_kind(card) != CARD_KIND_DEFENSE:
		return null
	return _card_art_texture_or_null(card)


func _tile_animal_card(tile: Dictionary) -> Dictionary:
	var building = String(tile.get("building", ""))
	if building != "barracks" and building != "hall":
		return {}
	var card = _card_by_id(String(tile.get("site_card", "")))
	if card.is_empty() or _card_kind(card) != CARD_KIND_ANIMAL:
		return {}
	return card


func _show_building_card_preview(tile: Dictionary, tile_key: Vector2i = MultiplayerRules.INVALID_KEY) -> bool:
	var card = _tile_display_card(tile)
	var kind = _card_kind(card) if not card.is_empty() else ""
	if card.is_empty() or kind not in [CARD_KIND_ANIMAL, CARD_KIND_DEFENSE]:
		return false
	selected_building_card_id = String(card.get("id", ""))
	selected_building_card_team = int(tile.get("team", NEUTRAL))
	selected_building_card_timer = BUILDING_CARD_PREVIEW_SECONDS
	selected_building_card_key = tile_key
	if _card_skill_text(card) != "":
		GameAudio.play_card_skill_voice(selected_building_card_id)
	else:
		GameAudio.stop_card_skill_voice()
	return true


func _clear_building_card_preview(stop_voice: bool = true) -> void:
	selected_building_card_id = ""
	selected_building_card_team = NEUTRAL
	selected_building_card_timer = 0.0
	selected_building_card_key = MultiplayerRules.INVALID_KEY
	if stop_voice:
		GameAudio.stop_card_skill_voice()


func _update_building_card_preview(delta: float) -> void:
	if selected_building_card_timer <= 0.0:
		return
	if not _is_building_card_preview_current():
		_clear_building_card_preview(true)
		return
	selected_building_card_timer = maxf(0.0, selected_building_card_timer - delta)
	if selected_building_card_timer <= 0.0:
		# The card panel has a strict three-second lifetime. Voice playback is
		# independent and may finish naturally after the visual panel closes.
		_clear_building_card_preview(false)


func _is_building_card_preview_current() -> bool:
	if selected_building_card_id == "" or selected_building_card_key == MultiplayerRules.INVALID_KEY:
		return true
	if not tiles.has(selected_building_card_key):
		return false
	var tile: Dictionary = tiles[selected_building_card_key]
	var card = _tile_display_card(tile)
	var kind = _card_kind(card) if not card.is_empty() else ""
	return (
		not card.is_empty()
		and kind in [CARD_KIND_ANIMAL, CARD_KIND_DEFENSE]
		and String(card.get("id", "")) == selected_building_card_id
		and int(tile.get("team", NEUTRAL)) == selected_building_card_team
	)


func _draw_effect(effect: Dictionary) -> void:
	var kind = String(effect.get("kind", "pulse"))
	if effect.has("visual_id"):
		_draw_projectile_visual(effect)
		return
	if kind in ["combat_text", "skill_splash", "combat_projectile"]:
		var point = _world_to_canvas(Vector2(effect.get("pos", Vector2.ZERO)))
		var progress = 1 - float(effect.time) / maxf(0.01, float(effect.get("duration", 1)))
		if kind == "combat_text":
			var critical = bool(effect.get("critical", false))
			var color = Color("ed403f") if critical else Color("f8f4df")
			color.a = minf(1, float(effect.time) * 3)
			var box = Rect2(point + Vector2(-45, -112 - progress * 28), Vector2(90, 40))
			draw_style_box(HanddrawnSkin.panel(Color(0.15, 0.12, 0.10, color.a * 0.88), 8), Rect2(box.position + Vector2(8, 4), box.size - Vector2(16, 8)))
			_draw_text_center(String(effect.text), box, 29 if critical else 24, color)
		elif kind == "skill_splash":
			draw_circle(point, sqrt(3.0) * HEX_SIZE * _battle_camera_zoom() * progress, Color(1, 0.72, 0.22, (1 - progress) * 0.22))
			draw_arc(point, sqrt(3.0) * HEX_SIZE * _battle_camera_zoom() * progress, 0, TAU, 32, Color(1, 0.88, 0.46, 1 - progress), 3, true)
		else:
			point -= Vector2(0, 18 * _battle_camera_zoom())
			var start = _world_to_canvas(Vector2(effect.get("from", effect.pos))) - Vector2(0, 18 * _battle_camera_zoom())
			var direction = start.direction_to(point)
			ProjectileVisualRules.draw_body(self, point, direction, ProjectileVisualRules.profile_for(String(effect.get("source_card", ""))), _battle_camera_zoom(), 1.0 - progress)
		return
	if _uses_axial_battle_map():
		if kind == "projectile":
			if not _is_world_pos_visible(Vector2(effect.get("from", Vector2.ZERO)), 80.0) and not _is_world_pos_visible(Vector2(effect.get("to", Vector2.ZERO)), 80.0):
				return
		elif effect.has("pos") and not _is_world_pos_visible(_effect_world_position(effect), 120.0):
			return
	if kind == UnitMotionFeedback.KIND_DEATH:
		var visual_effect = effect.duplicate()
		visual_effect["direction"] = _battle_view_vector(Vector2(effect.get("direction", Vector2.RIGHT)))
		var dead_card = _card_by_id(String(effect.get("card_id", "")))
		if dead_card.is_empty():
			return
		var dead_pos = _world_to_canvas(Vector2(effect.get("pos", Vector2.ZERO)))
		if _draw_animal_rig_at_foot(dead_card, dead_pos + Vector2(0, 14), Vector2(44, 44), UnitMotionFeedback.death_pose(visual_effect), _battle_animal_art_visual_scale(dead_card), _animal_art_bottom_padding_ratio(dead_card), "idle", 0.0):
			return
		var dead_texture = _card_texture(dead_card)
		var dead_bottom_padding = _animal_art_bottom_padding_ratio(dead_card)
		var dead_source_rect = Rect2()
		var dead_sample = UnitSequenceAnimation.idle_sample(
			String(dead_card.get("id", "")),
			0.0,
			int(effect.get("unit_id", 0))
		)
		if not dead_sample.is_empty():
			dead_texture = dead_sample["texture"]
			dead_bottom_padding = float(dead_sample["bottom_padding_ratio"])
			dead_source_rect = dead_sample["source_rect"]
		_draw_animal_texture_at_foot(
			dead_texture,
			dead_pos + Vector2(0, 14),
			Vector2(44, 44),
			UnitMotionFeedback.death_pose(visual_effect),
			_battle_animal_art_visual_scale(dead_card),
			dead_bottom_padding,
			dead_source_rect
		)
		return
	if kind == "card_popup":
		var duration = maxf(0.01, float(effect.get("duration", UNLOCK_CARD_POPUP_SECONDS)))
		var progress = clampf(1.0 - float(effect["time"]) / duration, 0.0, 1.0)
		var card = _card_by_id(String(effect.get("card_id", "")))
		if card.is_empty():
			return
		var popup_scale = 1.0 + sin(progress * PI) * 0.12
		var size = Vector2(88, 108) * popup_scale
		var pos = _world_to_canvas(Vector2(effect["pos"])) + Vector2(0, -18.0 * progress)
		_draw_card(Rect2(pos - size * 0.5, size), card, true)
		return
	if kind == "gold_gain":
		var duration = maxf(0.01, float(effect.get("duration", GOLD_GAIN_FEEDBACK_DURATION)))
		var progress = clampf(1.0 - float(effect.get("time", 0.0)) / duration, 0.0, 1.0)
		var alpha = clampf(float(effect.get("time", 0.0)) / (duration * 0.34), 0.0, 1.0)
		var rise = GOLD_GAIN_FEEDBACK_RISE * (1.0 - pow(1.0 - progress, 2.0))
		var pos = _world_to_canvas(_effect_world_position(effect)) + Vector2(0, -rise)
		var pop = 1.0 + 0.18 * sin(minf(progress / 0.24, 1.0) * PI)
		var coin_center = pos + Vector2(-19, 0)
		var coin_radius = 7.0 * pop
		var shadow = Color(0.04, 0.05, 0.07, 0.34 * alpha)
		var coin = Color(COLOR_GOLD, alpha)
		var highlight = Color(1.0, 0.90, 0.42, alpha)
		var ink = Color(COLOR_LINE, alpha)
		draw_circle(coin_center + Vector2(0, 2), coin_radius + 1.5, shadow)
		draw_circle(coin_center, coin_radius, coin)
		draw_circle(coin_center + Vector2(-2, -2), coin_radius * 0.32, highlight)
		draw_arc(coin_center, coin_radius + 0.8, 0.0, TAU, 18, ink, 1.5, true)
		var amount_rect = Rect2(pos + Vector2(-8, -13), Vector2(58, 25))
		_draw_text_center(
			"+%d" % int(effect.get("amount", 0)),
			Rect2(amount_rect.position + Vector2(1.5, 2.0), amount_rect.size),
			17,
			shadow
		)
		_draw_text_center("+%d" % int(effect.get("amount", 0)), amount_rect, 17, Color(1.0, 0.88, 0.30, alpha))
		return
	if kind == "unit_value":
		var duration = maxf(0.01, float(effect.get("duration", UNIT_VALUE_FEEDBACK_DURATION)))
		var progress = clampf(1.0 - float(effect.get("time", 0.0)) / duration, 0.0, 1.0)
		var alpha = clampf(float(effect.get("time", 0.0)) / (duration * 0.34), 0.0, 1.0)
		var rise = UNIT_VALUE_FEEDBACK_RISE * (1.0 - pow(1.0 - progress, 2.0))
		var pos = _world_to_canvas(_effect_world_position(effect)) + Vector2(0, -rise)
		var stat = String(effect.get("stat", "attack"))
		if not _is_unit_value_feedback_visible(stat):
			return
		var color = _unit_value_feedback_color(stat)
		color.a = alpha
		var shadow = Color(0.04, 0.05, 0.07, 0.38 * alpha)
		_draw_unit_value_icon(pos + Vector2(-19, 0), stat, color, shadow)
		var value_rect = Rect2(pos + Vector2(-8, -13), Vector2(64, 25))
		var value_text = _unit_value_feedback_text(stat, float(effect.get("amount", 0.0)), String(effect.get("suffix", "")))
		_draw_text_center(value_text, Rect2(value_rect.position + Vector2(1.5, 2.0), value_rect.size), 17, shadow)
		_draw_text_center(value_text, value_rect, 17, color)
		return
	if kind == "projectile":
		_draw_projectile_visual(effect)
		return
	var t = clampf(float(effect["time"]) / 0.45, 0.0, 1.0)
	var pulse_color = effect["color"]
	pulse_color.a = t * 0.55
	draw_circle(_world_to_canvas(Vector2(effect["pos"])), 8.0 + 30.0 * (1.0 - t), pulse_color)


func _draw_projectile_visual(effect: Dictionary) -> void:
	var duration = maxf(0.01, float(effect.get("flight_duration", effect.get("duration", PROJECTILE_TIME))))
	var elapsed = float(effect.get("visual_elapsed", duration - float(effect.get("time", 0.0))))
	var progress = clampf(elapsed / duration, 0.0, 1.0)
	var world_start = Vector2(effect.get("from", Vector2.ZERO))
	var world_end = Vector2(effect.get("to", effect.get("pos", Vector2.ZERO)))
	if _uses_axial_battle_map() and not _is_world_pos_visible(world_start.lerp(world_end, progress), 48.0):
		return
	var lift = Vector2(0, 22 * _battle_camera_zoom())
	var start = _world_to_canvas(world_start) - lift
	var end = _world_to_canvas(world_end) - lift
	var head = start.lerp(end, progress)
	var direction = start.direction_to(end)
	var profile = ProjectileVisualRules.profile_for(String(effect.get("source_card", "")))
	if elapsed > duration:
		var fade = clampf(1.0 - (elapsed - duration) / 0.08, 0.0, 1.0)
		if fade <= 0.0: return
		ProjectileVisualRules.draw_body(self, head, direction, profile, _battle_camera_zoom() * lerpf(0.5, 1.0, fade), fade)
		return
	ProjectileVisualRules.draw_body(self, head, direction, profile, _battle_camera_zoom())


func _unit_value_feedback_text(stat: String, amount: float, suffix: String) -> String:
	var magnitude = str(roundi(absf(amount))) if is_equal_approx(absf(amount), float(roundi(absf(amount)))) else "%.1f" % absf(amount)
	var sign_text = "-" if amount < 0.0 or stat in ["slow", "stun"] else "+"
	return "%s%s%s" % [sign_text, magnitude, suffix]


func _is_unit_value_feedback_visible(stat: String) -> bool:
	return stat != "speed"


func _unit_value_feedback_color(stat: String) -> Color:
	match stat:
		"attack":
			return Color(1.0, 0.54, 0.20)
		"hp", "heal":
			return Color(0.42, 0.92, 0.48)
		"shield":
			return Color(0.32, 0.68, 1.0)
		"speed":
			return Color(1.0, 0.86, 0.28)
		"slow":
			return Color(0.40, 0.76, 1.0)
		"stun":
			return Color(0.74, 0.50, 1.0)
		"summon":
			return Color(0.96, 0.78, 0.30)
	return Color.WHITE


func _draw_unit_value_icon(center: Vector2, stat: String, color: Color, shadow: Color) -> void:
	draw_circle(center + Vector2(0, 2), 9.0, shadow)
	match stat:
		"attack":
			_draw_paw_icon(center, color)
		"hp", "heal":
			_draw_heart_icon(center, color)
		"shield":
			draw_colored_polygon(PackedVector2Array([center + Vector2(-7, -7), center + Vector2(7, -7), center + Vector2(6, 2), center + Vector2(0, 8), center + Vector2(-6, 2)]), color)
		"speed", "slow":
			var direction = -1.0 if stat == "slow" else 1.0
			for offset in [-4.0, 2.0]:
				draw_line(center + Vector2(offset - 3.0 * direction, -5), center + Vector2(offset + 3.0 * direction, 0), color, 2.5, true)
				draw_line(center + Vector2(offset + 3.0 * direction, 0), center + Vector2(offset - 3.0 * direction, 5), color, 2.5, true)
		"stun":
			for angle in range(0, 360, 72):
				var direction = Vector2.RIGHT.rotated(deg_to_rad(float(angle)))
				draw_line(center + direction * 3.0, center + direction * 8.0, color, 2.5, true)
			draw_circle(center, 3.5, color)
		"summon":
			draw_circle(center, 7.0, color, false, 2.5, true)
			draw_line(center + Vector2(-4, 0), center + Vector2(4, 0), color, 2.5, true)
			draw_line(center + Vector2(0, -4), center + Vector2(0, 4), color, 2.5, true)


func _draw_selection_panel() -> void:
	var rect = Rect2(26, 1132, 668, 118)
	_box(rect, HanddrawnSkin.SURFACE, Color(0.30, 0.28, 0.62), 4)
	if _draw_selected_unit_card_panel(rect):
		return
	if _draw_selected_building_card_panel(rect):
		return
	var title = "点击与己方地块接壤的卡牌地块解锁"
	var detail = "可解锁地块只显示类型和价格，品质会在解锁时随机。"
	if battle_mode == BATTLE_MODE_MULTIPLAYER:
		title = "拖动查看地图，点击地块查看信息"
		detail = "单位自动选择最近敌人；点击己方可连接地块可购买。"
	elif _uses_axial_battle_map():
		title = "%s · 拖动查看地图" % classic_map_name
		detail = "点击己方可连接地块购买；防御塔价格随本局购买次数递增。"
	var local_team = _local_control_team()
	var local_gold = _gold_for_team(local_team)
	if tiles.has(selected_tile):
		var tile = tiles[selected_tile]
		if String(tile["building"]) != "":
			pass
		elif int(tile["team"]) == local_team:
			title = "空地"
			detail = "已解锁区域，可作为继续扩张的连接点。"
		elif battle_mode == BATTLE_MODE_MULTIPLAYER and BoardRules.visual_owner(tile) != local_team:
			var owner = BoardRules.visual_owner(tile)
			title = "中立争夺区域" if owner == NEUTRAL else "%d号玩家区域" % owner
			detail = "单位会自动推进并占领。"
		elif int(tile["team"]) == ENEMY:
			title = "敌方区域"
			detail = "派出单位推进后可占领。"
		elif _can_unlock(selected_tile, local_team):
			var site = String(tile.get("site", ""))
			var unlock_cost = _unlock_cost(selected_tile, local_team)
			title = "可解锁：%s  价格 %d" % [_locked_site_name(site), unlock_cost]
			if local_gold < unlock_cost:
				detail = "金币不足，还差%d。" % [unlock_cost - local_gold]
			elif site == "mystery":
				detail = "问号地块购买后翻开，可能为空地或高级单位建筑。"
			else:
				detail = "购买后才随机品质并变为己方区域。"
		else:
			title = "未连接地块"
			detail = "先扩张到相邻地块。"
	_draw_text_fit(title, Rect2(rect.position + Vector2(24, 14), Vector2(620, 32)), 24, HanddrawnSkin.INK)
	_draw_text_fit(detail, Rect2(rect.position + Vector2(24, 52), Vector2(620, 26)), 19, HanddrawnSkin.INK)


func _draw_selected_unit_card_panel(rect: Rect2) -> bool:
	var unit = _selected_unit()
	if unit.is_empty():
		return false
	var card = _unit_card(unit)
	if card.is_empty():
		return false
	var card_rect = Rect2(rect.position + Vector2(18, 10), Vector2(92, 98))
	_draw_card(card_rect, card, true, false, false)
	_draw_unit_card_summary(Rect2(rect.position + Vector2(128, 14), Vector2(512, 88)), unit, card)
	return true


func _draw_unit_card_summary(rect: Rect2, unit: Dictionary, card: Dictionary) -> void:
	var team = int(unit.get("team", NEUTRAL))
	var title = _unit_card_summary_title(unit, card)
	var status_text = _unit_status_text(unit)
	var team_color = _team_color(team)
	draw_circle(rect.position + Vector2(7, 14), 6.0, team_color)
	draw_circle(rect.position + Vector2(7, 14), 6.0, COLOR_LINE, false, 1.0)
	_draw_text_fit(title, Rect2(rect.position + Vector2(18, 0), Vector2(rect.size.x - 18, 28)), 23, HanddrawnSkin.INK)
	_draw_detail_stat_icon_value(rect.position + Vector2(0, 31), "attack", str(int(roundi(float(unit.get("attack", 0.0))))), COLOR_ORANGE, HanddrawnSkin.INK, 66.0)
	_draw_detail_stat_icon_value(rect.position + Vector2(102, 31), "hp", "%d/%d" % [int(roundi(float(unit.get("hp", 0.0)))), int(roundi(float(unit.get("max_hp", 0.0))))], COLOR_RED, HanddrawnSkin.INK, 104.0)
	if status_text != "":
		_draw_text_fit(status_text, Rect2(rect.position + Vector2(252, 34), Vector2(rect.size.x - 252, 24)), 17, HanddrawnSkin.INK)
	var skill_text = _card_ui_skill_text(card)
	if skill_text != "":
		_draw_text_fit("技能：" + skill_text, Rect2(rect.position + Vector2(0, 62), Vector2(rect.size.x, 24)), 17, HanddrawnSkin.NAVY)


func _unit_card_summary_title(unit: Dictionary, card: Dictionary) -> String:
	var team = int(unit.get("team", NEUTRAL))
	var card_id = String(card.get("id", ""))
	return "%s · %s Lv.%d" % [
		_unit_owner_label(team),
		String(card.get("name", "动物")),
		_card_level_for_team(card_id, team),
	]


func _unit_owner_label(team: int) -> String:
	if battle_mode != BATTLE_MODE_MULTIPLAYER:
		return "我方" if team == PLAYER else "敌方"
	var local_team = _local_control_team()
	var relation = "我方" if team == local_team else ("友方" if _are_allies(team, local_team) else "敌方")
	return "%s·%d号 %s" % [relation, team, _result_player_name_for_team(team)]


func _unit_status_text(unit: Dictionary) -> String:
	var states = []
	var shield = float(unit.get("shield", 0.0))
	if shield > 0.001:
		states.append("盾%d" % int(roundi(shield)))
	var stun_time = float(unit.get("stun_timer", 0.0))
	if stun_time > 0.001:
		states.append("晕%.1fs" % stun_time)
	var slow_time = float(unit.get("slow_timer", 0.0))
	if slow_time > 0.001:
		states.append("缓%.1fs" % slow_time)
	var poison_time = float(unit.get("poison_timer", 0.0))
	if poison_time > 0.001:
		states.append("毒%.1fs" % poison_time)
	var haste_time = float(unit.get("haste_timer", 0.0))
	if haste_time > 0.001:
		states.append("快%.1fs" % haste_time)
	return " ".join(states)


func _draw_selected_building_card_panel(rect: Rect2) -> bool:
	if selected_building_card_timer <= 0.0 or selected_building_card_id == "":
		return false
	var card = _card_by_id(selected_building_card_id)
	var kind = _card_kind(card) if not card.is_empty() else ""
	if card.is_empty() or kind not in [CARD_KIND_ANIMAL, CARD_KIND_DEFENSE]:
		return false
	var card_rect = Rect2(rect.position + Vector2(18, 10), Vector2(92, 98))
	_draw_card(card_rect, card, true, false, false)
	_draw_building_card_summary(Rect2(rect.position + Vector2(128, 14), Vector2(512, 88)), card, selected_building_card_team)
	return true


func _draw_building_card_summary(rect: Rect2, card: Dictionary, team: int) -> void:
	var stats = _card_stats_for_team(card, team)
	var team_color = _team_color(team)
	draw_circle(rect.position + Vector2(7, 14), 6.0, team_color)
	draw_circle(rect.position + Vector2(7, 14), 6.0, COLOR_LINE, false, 1.0)
	_draw_text_fit(_building_card_summary_title(card, team), Rect2(rect.position + Vector2(18, 0), Vector2(rect.size.x - 18, 28)), 23, HanddrawnSkin.INK)
	var is_defense = _card_kind(card) == CARD_KIND_DEFENSE
	var attack_x = 158.0 if is_defense else 0.0
	var hp_x = 260.0 if is_defense else 92.0
	_draw_detail_stat_icon_value(rect.position + Vector2(attack_x, 31), "attack", str(int(stats["attack"])), COLOR_ORANGE, HanddrawnSkin.INK, 54.0)
	_draw_detail_stat_icon_value(rect.position + Vector2(hp_x, 31), "hp", str(int(stats["max_hp"])), COLOR_RED, HanddrawnSkin.INK, 58.0)
	var skill_text = _card_ui_skill_text(card)
	if skill_text != "":
		_draw_text_center_wrapped("技能：" + skill_text, Rect2(rect.position + Vector2(0, 59), Vector2(rect.size.x, 31)), 14 if is_defense else 17, HanddrawnSkin.NAVY, 2)


func _building_card_summary_title(card: Dictionary, team: int) -> String:
	var card_id = String(card.get("id", ""))
	return "%s Lv.%d" % [
		String(card.get("name", "卡牌")),
		_card_level_for_team(card_id, team),
	]


func _draw_pause_button() -> void:
	var rect = _pause_button_rect()
	_box(rect, HanddrawnSkin.NAVY, COLOR_LINE, 3)
	draw_rect(Rect2(rect.position + Vector2(19, 15), Vector2(8, 26)), Color.WHITE)
	draw_rect(Rect2(rect.position + Vector2(35, 15), Vector2(8, 26)), Color.WHITE)


func _draw_pause_overlay() -> void:
	draw_rect(_battle_view_rect(), Color(0, 0, 0, 0.48))
	var panel = Rect2(120, 430, 480, 330)
	_box(panel, HanddrawnSkin.SURFACE, COLOR_LINE, 5)
	_draw_text_center("战斗暂停", Rect2(panel.position + Vector2(0, 38), Vector2(panel.size.x, 52)), 38, COLOR_LINE)
	_cta(_pause_continue_rect(), "继续战斗", true)
	_cta(_pause_exit_rect(), "退出战斗", false)


func _draw_result_overlay() -> void:
	draw_rect(_battle_view_rect(), Color(0, 0, 0, 0.42))
	var panel = Rect2(60, 176, 600, 824)
	_box(panel, HanddrawnSkin.SURFACE, COLOR_LINE, 5)
	_box(Rect2(panel.position, Vector2(panel.size.x, 82)), HanddrawnSkin.NAVY, COLOR_LINE, 3)
	var result_color = COLOR_YELLOW if result_text == "胜利" else (COLOR_BLUE if result_text == "平局" else COLOR_RED)
	if battle_mode == BATTLE_MODE_MULTIPLAYER and multiplayer_free_for_all:
		result_color = COLOR_YELLOW if multiplayer_placement == 1 else (COLOR_BLUE if multiplayer_placement <= 3 else COLOR_RED)
	_draw_text_center(result_text, Rect2(panel.position + Vector2(0, 24), Vector2(panel.size.x, 56)), 42, result_color)
	_draw_text_center("我的结算", Rect2(92, 264, 536, 28), 20, COLOR_PURPLE)
	var local_entry = {}
	for entry in result_player_entries:
		if bool(entry.get("is_local", false)):
			local_entry = entry
			break
	if not local_entry.is_empty():
		_draw_result_player_row(Rect2(92, 298, 536, 112), local_entry, true)
	_draw_text_fit("其他玩家（上下滑动查看）", Rect2(92, 426, 536, 30), 20, COLOR_LINE)
	var other_rect = _result_other_players_rect()
	draw_rect(other_rect, Color(0.20, 0.17, 0.28, 0.08))
	var others = _result_other_entries()
	result_players_scroll = clampf(result_players_scroll, 0.0, _result_players_max_scroll())
	for index in range(others.size()):
		var row = Rect2(other_rect.position + Vector2(0, float(index) * (RESULT_PLAYER_ROW_HEIGHT + RESULT_PLAYER_ROW_GAP) - result_players_scroll), Vector2(other_rect.size.x - (12.0 if _result_players_max_scroll() > 0.0 else 0.0), RESULT_PLAYER_ROW_HEIGHT))
		if row.position.y < other_rect.position.y or row.end.y > other_rect.end.y:
			continue
		_draw_result_player_row(row, others[index], false)
	if _result_players_max_scroll() > 0.0:
		var track = Rect2(other_rect.end.x - 7, other_rect.position.y + 4, 4, other_rect.size.y - 8)
		draw_rect(track, Color(0.18, 0.16, 0.25, 0.20))
		var thumb_height = maxf(42.0, track.size.y * other_rect.size.y / (other_rect.size.y + _result_players_max_scroll()))
		var thumb_y = track.position.y + (track.size.y - thumb_height) * result_players_scroll / _result_players_max_scroll()
		draw_rect(Rect2(track.position.x, thumb_y, track.size.x, thumb_height), COLOR_PURPLE)
	_draw_result_rewards()
	_cta(_result_return_rect(), "关闭", true, result_ack_delay <= 0.0)


func _draw_result_rewards() -> void:
	var area = _result_reward_rect()
	_box(area, HanddrawnSkin.RAISED, COLOR_LINE, 0)
	_draw_text_center("本场奖励", Rect2(area.position + Vector2(16, 10), Vector2(area.size.x - 32, 28)), 20, COLOR_LINE)
	var left = Rect2(area.position + Vector2(84, 52), Vector2(164, 44))
	var right = Rect2(area.position + Vector2(288, 52), Vector2(164, 44))
	var reward_tickets = last_battle_reward_tickets if last_battle_reward_tickets > 0 else _battle_reward_tickets(result_text)
	if battle_mode == BATTLE_MODE_MULTIPLAYER:
		var star_text = ("+" if last_multiplayer_star_delta > 0 else "") + str(last_multiplayer_star_delta)
		_resource(left, "星", star_text, COLOR_GOLD)
	else:
		_resource(left, "金币", "+%d" % last_battle_reward_gold, COLOR_YELLOW)
	_resource(right, "券", "+%d" % reward_tickets, COLOR_BLUE)


func _draw_result_player_row(rect: Rect2, entry: Dictionary, is_local: bool) -> void:
	var fill = Color("f7edcf") if is_local else HanddrawnSkin.RAISED
	var line = COLOR_GOLD if is_local else Color(0.20, 0.18, 0.28, 0.46)
	_box(rect, fill, line, 4 if is_local else 2)
	var placement = int(entry.get("placement", 0))
	draw_circle(rect.position + Vector2(32, rect.size.y * 0.5), 20.0, HanddrawnSkin.PRIMARY if placement == 1 else HanddrawnSkin.LILAC)
	_draw_text_center(str(placement), Rect2(rect.position + Vector2(12, rect.size.y * 0.5 - 20), Vector2(40, 40)), 22, Color.WHITE)
	var badge = "  自己" if is_local else ""
	_draw_text_fit("第%d名  %s%s" % [placement, String(entry.get("name", "玩家")), badge], Rect2(rect.position + Vector2(66, 8), Vector2(rect.size.x - 82, 28)), 20, COLOR_LINE)
	var delta = int(entry.get("star_delta", 0))
	var delta_text = ("+" if delta > 0 else "") + str(delta)
	var delta_color = COLOR_GREEN if delta > 0 else (COLOR_RED if delta < 0 else COLOR_BLUE)
	_draw_text_fit("%s  →  %s" % [String(entry.get("old_rank_display", "")), String(entry.get("new_rank_display", ""))], Rect2(rect.position + Vector2(66, rect.size.y - 34), Vector2(rect.size.x - 150, 26)), 17, COLOR_PURPLE)
	_draw_resource_icon(rect.position + Vector2(rect.size.x - 74, rect.size.y * 0.5), "星", COLOR_GOLD)
	_draw_text_right(delta_text, Rect2(rect.end.x - 58, rect.position.y + rect.size.y * 0.5 - 13, 44, 26), 19, delta_color)


func _draw_card_frame(rect: Rect2, fill: Color = HanddrawnSkin.SURFACE) -> void:
	# These frames are deck-only. Keep the original wood marks as a quiet wash,
	# with a thin single contour and no stacked panel shadow around the cards.
	var key = "deck-frame:" + fill.to_html()
	if not deck_visual_styles.has(key):
		var surface = StyleBoxFlat.new()
		surface.bg_color = fill.lerp(HanddrawnSkin.PAPER, 0.82)
		surface.border_color = Color("92775b")
		surface.set_border_width_all(1)
		surface.set_corner_radius_all(14)
		var wood = StyleBoxTexture.new()
		wood.texture = preload("res://assets/ui/approved/pages/deck_wood_frame.png")
		wood.texture_margin_left = 20
		wood.texture_margin_top = 20
		wood.texture_margin_right = 20
		wood.texture_margin_bottom = 20
		wood.modulate_color = Color(1, 1, 1, 0.24)
		deck_visual_styles[key] = [surface, wood]
	var layers: Array = deck_visual_styles[key]
	draw_style_box(layers[0], rect)
	draw_style_box(layers[1], rect)


func _draw_card_surface(rect: Rect2, fill: Color, selected: bool) -> void:
	# Battle selection highlights the rim without replacing the rarity face.
	var surface_fill = fill if screen == SCREEN_DECK or screen == SCREEN_BATTLE else (HanddrawnSkin.GOLD if selected else fill)
	var style = HanddrawnSkin.panel(surface_fill, 12, false).duplicate()
	style.border_color = Color("f2ad1e") if selected else fill.darkened(0.28)
	style.set_border_width_all(3 if selected else 2)
	draw_style_box(style, rect)
	if selected:
		var rim = style.duplicate()
		rim.bg_color = Color.TRANSPARENT
		rim.border_color = Color.WHITE
		rim.set_border_width_all(2)
		draw_style_box(rim, rect.grow(-4))


func _draw_card(rect: Rect2, card: Dictionary, selected: bool, show_collection_state: bool = true, show_name: bool = true) -> void:
	if card.is_empty():
		_box(rect, Color(0.35, 0.36, 0.40), COLOR_LINE, 4)
		_draw_text_center("空", rect, 18, Color.WHITE)
		return
	var owned = not show_collection_state or _card_total_count(String(card.get("id", ""))) > 0
	var fill = _rarity_color(String(card.get("rarity", "common")))
	if selected:
		_box(rect.grow(5), HanddrawnSkin.RAISED, Color.TRANSPARENT, 0)
		if screen == SCREEN_DECK:
			var tip = rect.end + Vector2(-rect.size.x * 0.5, 7)
			draw_colored_polygon(PackedVector2Array([tip + Vector2(-8, 0), tip + Vector2(8, 0), tip + Vector2(0, 8)]), Color("b78121"))
	_draw_card_surface(rect, fill if owned else HanddrawnSkin.LOCKED, selected)
	var tint = Color.WHITE if owned else Color(0.35, 0.35, 0.35, 0.85)
	var card_id = String(card.get("id", ""))
	var name_rect = Rect2(rect.position + Vector2(8, rect.size.y - 48), Vector2(rect.size.x - 16, 22))
	var progress_rect = Rect2(rect.position + Vector2(34, rect.size.y - 24), Vector2(rect.size.x - 42, 20))
	var art_top = rect.position.y + 8.0
	var art_bottom = name_rect.position.y if show_name else rect.end.y - 8.0
	var art_size = minf(rect.size.x - 20.0, maxf(44.0, art_bottom - art_top))
	var art_rect = Rect2(Vector2(rect.position.x + (rect.size.x - art_size) * 0.5, art_top), Vector2(art_size, art_size))
	_draw_animal_art_in_rect(card, art_rect, tint)
	if not show_name:
		return
	if not show_collection_state:
		_draw_text_center(String(card.get("name", "")), name_rect, 15, HanddrawnSkin.INK)
	elif owned:
		_draw_text_center(String(card.get("name", "")), name_rect, 16, HanddrawnSkin.INK)
		_draw_upgrade_progress(progress_rect, card_id, true)
		_draw_card_level_badge(Rect2(rect.position + Vector2(4, rect.size.y - 30), Vector2(28, 28)), card_id)
		_draw_card_upgrade_dot(rect, card_id, rect.grow(5.0))
	else:
		_draw_lock(art_rect.get_center())
		_draw_text_center(String(card.get("name", "")), name_rect, 15, HanddrawnSkin.INK)
		_draw_empty_progress(progress_rect)


func _draw_card_clipped(rect: Rect2, card: Dictionary, selected: bool, clip_rect: Rect2) -> void:
	if not rect.intersects(clip_rect, true):
		return
	if card.is_empty():
		_box_clipped(rect, Color(0.35, 0.36, 0.40), COLOR_LINE, 4, clip_rect)
		_draw_text_center_clipped("空", rect, 18, Color.WHITE, clip_rect)
		return
	var owned = _card_total_count(String(card.get("id", ""))) > 0
	var fill = _rarity_color(String(card.get("rarity", "common")))
	if selected:
		_box_clipped(rect.grow(5), HanddrawnSkin.RAISED, Color.TRANSPARENT, 0, clip_rect)
	if clip_rect.encloses(rect):
		_draw_card_surface(rect, fill if owned else HanddrawnSkin.LOCKED, selected)
	else:
		_box_clipped(rect, fill if owned else HanddrawnSkin.LOCKED, COLOR_LINE, 0, clip_rect)
		if selected:
			_draw_rect_outline_clipped(rect, Color("f2ad1e"), 3, clip_rect)
			_draw_rect_outline_clipped(rect.grow(-4), Color.WHITE, 2, clip_rect)
	var tint = Color.WHITE if owned else Color(0.35, 0.35, 0.35, 0.85)
	var card_id = String(card.get("id", ""))
	var name_rect = Rect2(rect.position + Vector2(8, rect.size.y - 48), Vector2(rect.size.x - 16, 22))
	var progress_rect = Rect2(rect.position + Vector2(34, rect.size.y - 24), Vector2(rect.size.x - 42, 20))
	var art_top = rect.position.y + 8.0
	var art_bottom = name_rect.position.y
	var art_size = minf(rect.size.x - 20.0, maxf(44.0, art_bottom - art_top))
	var art_rect = Rect2(Vector2(rect.position.x + (rect.size.x - art_size) * 0.5, art_top), Vector2(art_size, art_size))
	_draw_animal_art_in_rect(card, art_rect, tint, clip_rect)
	if owned:
		_draw_text_center_clipped(String(card.get("name", "")), name_rect, 16, HanddrawnSkin.INK, clip_rect)
		_draw_upgrade_progress_clipped(progress_rect, card_id, true, clip_rect)
		var badge = Rect2(rect.position + Vector2(4, rect.size.y - 30), Vector2(28, 28))
		if clip_rect.encloses(badge): _draw_card_level_badge(badge, card_id)
		# Let the rim badge use 5 px of the existing panel padding, not clip to the card.
		_draw_card_upgrade_dot(rect, card_id, clip_rect.grow(5.0))
	else:
		if clip_rect.encloses(art_rect): _draw_lock(art_rect.get_center())
		_draw_text_center_clipped(String(card.get("name", "")), name_rect, 15, HanddrawnSkin.INK, clip_rect)
		_draw_empty_progress_clipped(progress_rect, clip_rect)


func _card_upgrade_dot_rect(rect: Rect2) -> Rect2:
	# Center sits on the rounded top-right rim; 5 px overhang on both edges.
	return Rect2(Vector2(rect.end.x - 13.0, rect.position.y - 5.0), Vector2(18, 18))


func _draw_card_upgrade_dot(rect: Rect2, card_id: String, clip_rect: Rect2) -> void:
	if not _card_upgrade_dot_visible(card_id):
		return
	var dot = _card_upgrade_dot_rect(rect)
	# Fully clip the notification while a row enters/leaves the collection.
	if not clip_rect.encloses(dot):
		return
	draw_circle(dot.get_center(), 9.0, HanddrawnSkin.RAISED, true, -1.0, true)
	draw_circle(dot.get_center(), 7.0, HanddrawnSkin.UPGRADE_DOT, true, -1.0, true)


func _card_upgrade_dot_visible(card_id: String) -> bool:
	return screen == SCREEN_DECK and _card_can_upgrade(card_id)


func _draw_card_level_badge(rect: Rect2, card_id: String) -> void:
	draw_style_box(HanddrawnSkin.panel(HanddrawnSkin.GOLD, 10, false), rect)
	_draw_text_center(str(_card_level(card_id)), rect, 18, HanddrawnSkin.INK)


func _draw_card_detail(rect: Rect2, detail_card_id: String = "") -> void:
	var card = _card_by_id(detail_card_id if not detail_card_id.is_empty() else selected_card_id)
	var pop = 0.0
	var detail_motion_progress = -1.0
	if detail_upgrade_motion_timer > 0.0:
		detail_motion_progress = 1.0 - detail_upgrade_motion_timer / DETAIL_UPGRADE_MOTION_SECONDS
	if detail_pulse_timer > 0.0:
		var progress = 1.0 - detail_pulse_timer / DETAIL_PULSE_SECONDS
		pop = sin(progress * PI) * 6.0
	if screen == SCREEN_DECK:
		_draw_card_frame(rect.grow(pop))
	else:
		_box(rect.grow(pop), HanddrawnSkin.SURFACE, COLOR_LINE, 3)
	if card.is_empty():
		return
	var card_id = String(card["id"])
	var stats = _card_stats(card)
	var rarity_fill = _rarity_color(String(card.get("rarity", "common")))
	var art_rect = Rect2(rect.position + Vector2(20, 12), Vector2(88, 78))
	var name_rect = Rect2(rect.position + Vector2(10, 90), Vector2(124, 32))
	if _card_kind(card) == CARD_KIND_DEFENSE:
		_draw_texture_contained(_card_texture(card), Rect2(art_rect.position + Vector2(5, 0), Vector2(78, 78)))
	else:
		var action = "reveal" if detail_motion_progress >= 0.0 else "idle"
		var action_time = detail_motion_progress * _animal_rig_duration(card, action) if detail_motion_progress >= 0.0 else ui_time
		if not _draw_animal_rig_in_rect(card, art_rect, action, action_time):
			if detail_motion_progress >= 0.0:
				_draw_animal_texture_at_foot(_card_texture(card), Vector2(art_rect.get_center().x, art_rect.end.y), art_rect.size, UnitMotionFeedback.power_up_pose(detail_motion_progress), _animal_art_display_scale(card))
			else:
				_draw_animal_art_in_rect(card, art_rect)
	_box(name_rect, rarity_fill, Color(1, 1, 1, 0.18), 1)
	# Keep the complete tower/animal name, including long names, at normal type size.
	_draw_card_level_badge(Rect2(name_rect.position, Vector2(26, name_rect.size.y)), card_id)
	_draw_text_center(String(card.get("name", "")), Rect2(name_rect.position + Vector2(28, 0), Vector2(name_rect.size.x - 28, name_rect.size.y)), 15, HanddrawnSkin.INK)
	var kind = _card_kind(card)
	if kind == CARD_KIND_MINE:
		_draw_detail_stat_icon_value(rect.position + Vector2(170, 18), "hp", str(int(stats["max_hp"])), COLOR_RED)
		_draw_detail_stat_icon_value(rect.position + Vector2(270, 18), "gold", "+%d" % MINE_INCOME, COLOR_GOLD)
		_draw_text_center("%d秒" % int(INCOME_INTERVAL), Rect2(rect.position + Vector2(370, 20), Vector2(72, 28)), 18, COLOR_LINE)
	elif kind == CARD_KIND_DEFENSE:
		_draw_detail_stat_icon_value(rect.position + Vector2(213, 18), "attack", str(int(stats["attack"])), COLOR_ORANGE)
		_draw_detail_stat_icon_value(rect.position + Vector2(313, 18), "hp", str(int(stats["max_hp"])), COLOR_RED)
	else:
		_draw_detail_stat_icon_value(rect.position + Vector2(213, 18), "attack", str(int(stats["attack"])), COLOR_ORANGE)
		_draw_detail_stat_icon_value(rect.position + Vector2(313, 18), "hp", str(int(stats["max_hp"])), COLOR_RED)
	var skill_text = _card_detail_skill_text(card)
	if skill_text != "":
		_draw_text_center_wrapped(skill_text, Rect2(rect.position + Vector2(138, 48), Vector2(336, 42)), 16, COLOR_PURPLE, 2)
	_draw_upgrade_progress(Rect2(rect.position + Vector2(138, 92), Vector2(336, 22)), card_id, true)
	if _can_show_equip_button(card_id):
		_cta(_equip_button_rect(), "选择中" if pending_equip_card_id == card_id else "上阵", true)
	_cta(_upgrade_button_rect(), "升级", true, _card_can_upgrade(card_id))


func _card_detail_skill_text(card: Dictionary) -> String:
	return _card_ui_skill_text(card)


func _can_show_equip_button(card_id: String) -> bool:
	return card_id != "" and _card_total_count(card_id) > 0 and not _is_card_in_deck(card_id)


func _draw_detail_stat_icon_value(pos: Vector2, icon: String, value: String, color: Color, value_color: Color = COLOR_LINE, value_width: float = 54.0) -> void:
	var center = pos + Vector2(14, 14)
	match icon:
		"attack":
			_draw_paw_icon(center, color)
		"hp":
			_draw_heart_icon(center, color)
		"speed":
			_draw_boot_icon(center, color)
		"gold":
			_draw_coin_icon(center, color)
	_draw_text_fit(value, Rect2(pos + Vector2(32, 0), Vector2(value_width, 28)), 18, value_color)


func _draw_paw_icon(center: Vector2, color: Color) -> void:
	draw_texture_rect(HanddrawnSkin.PAW, Rect2(center - Vector2(14, 14), Vector2(28, 28)), false)


func _draw_heart_icon(center: Vector2, color: Color) -> void:
	draw_texture_rect(HanddrawnSkin.HEART, Rect2(center - Vector2(14, 14), Vector2(28, 28)), false)


func _draw_boot_icon(center: Vector2, color: Color) -> void:
	var points = PackedVector2Array([
		center + Vector2(-8, -9),
		center + Vector2(2, -9),
		center + Vector2(4, 1),
		center + Vector2(12, 4),
		center + Vector2(11, 9),
		center + Vector2(-9, 9),
		center + Vector2(-5, 3),
	])
	draw_polygon(points, PackedColorArray([color, color, color, color, color, color, color]))
	draw_line(center + Vector2(-4, -4), center + Vector2(3, -4), Color.WHITE, 2.0)


func _draw_coin_icon(center: Vector2, color: Color) -> void:
	draw_texture_rect(HanddrawnSkin.COIN, Rect2(center - Vector2(14, 14), Vector2(28, 28)), false)


func _draw_upgrade_progress(rect: Rect2, card_id: String, show_label: bool) -> void:
	var spare = _card_spare_count(card_id)
	var cost = _next_upgrade_cost(card_id)
	var max_value = max(1, cost)
	var pct = 1.0 if cost < 0 else clampf(float(spare) / float(max_value), 0.0, 1.0)
	var fill = Color("99c3a8") if _card_can_upgrade(card_id) else HanddrawnSkin.BLUE
	if cost < 0:
		fill = COLOR_GOLD
	draw_style_box(HanddrawnSkin.panel(HanddrawnSkin.SURFACE.darkened(0.12), 4, false), rect)
	var inner = rect
	if inner.size.x > 0.0 and inner.size.y > 0.0:
		draw_style_box(HanddrawnSkin.panel(fill, 4, false), Rect2(inner.position, Vector2(inner.size.x * pct, inner.size.y)))
	if show_label:
		var label = "满级" if cost < 0 else "%d/%d" % [spare, cost]
		var label_size = 13 if rect.size.y <= 18.0 else 16
		_draw_text_center(label, rect, label_size, Color.WHITE)


func _draw_empty_progress(rect: Rect2) -> void:
	draw_style_box(HanddrawnSkin.panel(HanddrawnSkin.SURFACE.darkened(0.12), 4, false), rect)


func _draw_upgrade_progress_clipped(rect: Rect2, card_id: String, show_label: bool, clip_rect: Rect2) -> void:
	var spare = _card_spare_count(card_id)
	var cost = _next_upgrade_cost(card_id)
	var max_value = max(1, cost)
	var pct = 1.0 if cost < 0 else clampf(float(spare) / float(max_value), 0.0, 1.0)
	var fill = Color("99c3a8") if _card_can_upgrade(card_id) else HanddrawnSkin.BLUE
	if cost < 0:
		fill = COLOR_GOLD
	_draw_rect_clipped(rect, HanddrawnSkin.SURFACE.darkened(0.12), clip_rect)
	var inner = rect
	if inner.size.x > 0.0 and inner.size.y > 0.0:
		_draw_rect_clipped(Rect2(inner.position, Vector2(inner.size.x * pct, inner.size.y)), fill, clip_rect)
	if show_label:
		var label = "满级" if cost < 0 else "%d/%d" % [spare, cost]
		var label_size = 13 if rect.size.y <= 18.0 else 16
		_draw_text_center_clipped(label, rect, label_size, Color.WHITE, clip_rect)


func _draw_empty_progress_clipped(rect: Rect2, clip_rect: Rect2) -> void:
	_draw_rect_clipped(rect, HanddrawnSkin.SURFACE.darkened(0.12), clip_rect)


func _box_clipped(rect: Rect2, fill: Color, line: Color, width: float, clip_rect: Rect2) -> void:
	if clip_rect.encloses(rect):
		_box(rect, fill, line, width)
	else:
		# Preserve actual scrolling clipping; no blurred/faded collection mask.
		_draw_rect_clipped(rect, HanddrawnSkin.surface_color(fill), clip_rect)


func _draw_texture_rect_clipped(texture: Texture2D, rect: Rect2, clip_rect: Rect2, tint: Color = Color.WHITE) -> void:
	if texture == null or rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return
	var clipped = _rect_intersection(rect, clip_rect)
	if not _rect_has_area(clipped):
		return
	var texture_size = texture.get_size()
	if texture_size.x <= 0.0 or texture_size.y <= 0.0:
		return
	var src_pos = Vector2(
		(clipped.position.x - rect.position.x) / rect.size.x * texture_size.x,
		(clipped.position.y - rect.position.y) / rect.size.y * texture_size.y
	)
	var src_size = Vector2(
		clipped.size.x / rect.size.x * texture_size.x,
		clipped.size.y / rect.size.y * texture_size.y
	)
	draw_texture_rect_region(texture, clipped, Rect2(src_pos, src_size), tint)


func _draw_text_center_clipped(text: String, rect: Rect2, size: int, color: Color, clip_rect: Rect2) -> void:
	if not _rect_contains_rect(clip_rect, rect):
		return
	_draw_text_center(text, rect, size, color)


func _draw_rect_clipped(rect: Rect2, color: Color, clip_rect: Rect2) -> void:
	var clipped = _rect_intersection(rect, clip_rect)
	if _rect_has_area(clipped):
		draw_rect(clipped, color)


func _draw_rect_outline_clipped(rect: Rect2, color: Color, width: float, clip_rect: Rect2) -> void:
	if width <= 0.0 or color.a <= 0.0:
		return
	_draw_rect_clipped(Rect2(rect.position, Vector2(rect.size.x, width)), color, clip_rect)
	_draw_rect_clipped(Rect2(rect.position + Vector2(0, rect.size.y - width), Vector2(rect.size.x, width)), color, clip_rect)
	_draw_rect_clipped(Rect2(rect.position, Vector2(width, rect.size.y)), color, clip_rect)
	_draw_rect_clipped(Rect2(rect.position + Vector2(rect.size.x - width, 0), Vector2(width, rect.size.y)), color, clip_rect)


func _rect_intersection(a: Rect2, b: Rect2) -> Rect2:
	var left = maxf(a.position.x, b.position.x)
	var top = maxf(a.position.y, b.position.y)
	var right = minf(a.position.x + a.size.x, b.position.x + b.size.x)
	var bottom = minf(a.position.y + a.size.y, b.position.y + b.size.y)
	if right <= left or bottom <= top:
		return Rect2(Vector2.ZERO, Vector2.ZERO)
	return Rect2(Vector2(left, top), Vector2(right - left, bottom - top))


func _rect_has_area(rect: Rect2) -> bool:
	return rect.size.x > 0.0 and rect.size.y > 0.0


func _rect_contains_rect(outer: Rect2, inner: Rect2) -> bool:
	return inner.position.x >= outer.position.x and inner.position.y >= outer.position.y and inner.position.x + inner.size.x <= outer.position.x + outer.size.x and inner.position.y + inner.size.y <= outer.position.y + outer.size.y


func _draw_toast() -> void:
	if toast_timer <= 0.0:
		return
	if _new_hero_reveal_active() or (screen == SCREEN_HOME and home_view != null and not home_view.modal.is_empty()): return
	if screen == SCREEN_GACHA and gacha_view != null and gacha_view.history_open: return
	var alpha = clampf(toast_timer / 1.4, 0.0, 1.0)
	var rect = Rect2(130, 1018, 460, 58)
	if screen == SCREEN_GACHA and (gacha_fx_timer > 0.0 or last_gacha_cards.size() + gacha_pending_cards.size() <= 1): rect = Rect2(130, 966, 460, 62)
	if screen == SCREEN_HOME: rect = Rect2(90, 274, 540, 58)
	_box(rect, Color(0.05, 0.06, 0.10, 0.82 * alpha), Color(1, 1, 1, 0.18 * alpha), 2)
	_draw_text_center(toast_text, rect, 23, Color(1, 1, 1, alpha))


func _resource(rect: Rect2, label: String, value: String, color: Color) -> void:
	draw_style_box(HanddrawnSkin.panel(HanddrawnSkin.NAVY, 14), rect)
	var icon_size = rect.size.y + 26.0
	var icon_rect = Rect2(rect.position + Vector2(-23, (rect.size.y - icon_size) * 0.5), Vector2.ONE * icon_size)
	draw_texture_rect(_resource_texture(label), icon_rect, false)
	var text_rect = Rect2(rect.position + Vector2(icon_size - 17, 0), Vector2(rect.size.x - icon_size + 7, rect.size.y))
	_draw_text_right(value, text_rect, 28, Color.WHITE)


func _resource_texture(label: String) -> Texture2D:
	if label.contains("券"):
		return HanddrawnSkin.TICKET
	if label == "星":
		return HanddrawnSkin.STAR
	return HanddrawnSkin.COIN


func _draw_resource_icon(center: Vector2, label: String, color: Color) -> void:
	draw_texture_rect(_resource_texture(label), Rect2(center - Vector2(18, 18), Vector2(36, 36)), false)


func _cta(rect: Rect2, label: String, primary: bool, enabled: bool = true) -> void:
	# Secondary is an action, not a disabled primary or an information panel.
	_box(rect, HanddrawnSkin.action_fill(primary, enabled), COLOR_LINE, 0)
	_draw_text_center(label, rect, 26, (HanddrawnSkin.INK if primary else Color.WHITE) if enabled else HanddrawnSkin.DISABLED_INK)


func _box(rect: Rect2, fill: Color, _line: Color, _width: float) -> void:
	draw_style_box(HanddrawnSkin.panel(HanddrawnSkin.surface_color(fill), minf(14.0, rect.size.y * 0.22)), rect)


func _draw_text_fit(text: String, rect: Rect2, size: int, color: Color) -> void:
	var label = _fit_text(text, rect.size.x, size)
	_draw_text_native(label, rect, size, color, HORIZONTAL_ALIGNMENT_LEFT)


func _draw_text_right(text: String, rect: Rect2, size: int, color: Color) -> void:
	var label = _fit_text(text, rect.size.x, size)
	_draw_text_native(label, rect, size, color, HORIZONTAL_ALIGNMENT_RIGHT)


func _draw_text_center(text: String, rect: Rect2, size: int, color: Color) -> void:
	var label = _fit_text(text, rect.size.x, size)
	_draw_text_native(label, rect, size, color, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_paragraph(text: String, rect: Rect2, size: int, color: Color) -> void:
	var line = ""
	var row = 0
	for character in text:
		if font.get_string_size(line + character, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > rect.size.x:
			_draw_text_native(line, Rect2(rect.position + Vector2(0, row * size * 1.65), Vector2(rect.size.x, size * 1.65)), size, color, HORIZONTAL_ALIGNMENT_LEFT)
			row += 1
			line = ""
		line += character
	if not line.is_empty():
		_draw_text_native(line, Rect2(rect.position + Vector2(0, row * size * 1.65), Vector2(rect.size.x, size * 1.65)), size, color, HORIZONTAL_ALIGNMENT_LEFT)


func _draw_text_center_wrapped(
	text: String,
	rect: Rect2,
	size: int,
	color: Color,
	max_lines: int = 2
) -> void:
	var lines = _split_text_for_width(text, rect.size.x, size, max_lines)
	if lines.is_empty():
		return
	var line_height = rect.size.y / float(lines.size())
	for index in range(lines.size()):
		_draw_text_center(
			String(lines[index]),
			Rect2(rect.position + Vector2(0, line_height * float(index)), Vector2(rect.size.x, line_height)),
			size,
			color
		)


func _split_text_for_width(text: String, max_width: float, size: int, max_lines: int = 2) -> Array[String]:
	if text == "":
		return []
	if max_lines <= 1 or font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= max_width:
		return [text]
	var best_split = -1
	var best_score = INF
	for split_index in range(1, text.length()):
		var first = text.substr(0, split_index).strip_edges()
		var second = text.substr(split_index).strip_edges()
		var first_width = font.get_string_size(first, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		var second_width = font.get_string_size(second, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		if first_width > max_width or second_width > max_width:
			continue
		var score = absf(first_width - second_width)
		if first.ends_with("，") or first.ends_with("；") or first.ends_with("。"):
			score -= float(size) * 0.8
		if score < best_score:
			best_score = score
			best_split = split_index
	if best_split > 0:
		return [
			text.substr(0, best_split).strip_edges(),
			text.substr(best_split).strip_edges(),
		]
	var midpoint = maxi(1, text.length() / 2)
	return [
		_fit_text(text.substr(0, midpoint).strip_edges(), max_width, size),
		_fit_text(text.substr(midpoint).strip_edges(), max_width, size),
	]


func _draw_text_native(label: String, rect: Rect2, size: int, color: Color, alignment: HorizontalAlignment) -> void:
	var outline = color.v > 0.80 and color.s < 0.28
	var screen_rect = _text_screen_rect(rect)
	var native_size = _native_font_size_for_scale(size, _effective_text_scale())
	var restore_origin = text_draw_origin
	var restore_rotation = text_draw_rotation
	var restore_scale = text_draw_scale
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if alignment == HORIZONTAL_ALIGNMENT_CENTER:
		var native_text_size = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, native_size)
		var position = screen_rect.position + Vector2(
			(screen_rect.size.x - native_text_size.x) * 0.5,
			(screen_rect.size.y + native_text_size.y * 0.55) * 0.5
		)
		if outline:
			draw_string_outline(font, position, label, HORIZONTAL_ALIGNMENT_LEFT, -1, native_size, maxi(2, roundi(native_size * 0.13)), Color(HanddrawnSkin.INK, color.a))
		draw_string(font, position, label, HORIZONTAL_ALIGNMENT_LEFT, -1, native_size, color)
	else:
		var baseline_y = screen_rect.position.y + screen_rect.size.y * 0.5 + float(native_size) * 0.36
		if outline:
			draw_string_outline(font, Vector2(screen_rect.position.x, baseline_y), label, alignment, screen_rect.size.x, native_size, maxi(2, roundi(native_size * 0.13)), Color(HanddrawnSkin.INK, color.a))
		draw_string(font, Vector2(screen_rect.position.x, baseline_y), label, alignment, screen_rect.size.x, native_size, color)
	draw_set_transform(restore_origin, restore_rotation, restore_scale)


func _text_screen_rect(rect: Rect2) -> Rect2:
	var scaled_position = rect.position * text_draw_scale
	var scaled_size = rect.size * Vector2(absf(text_draw_scale.x), absf(text_draw_scale.y))
	return Rect2(text_draw_origin + scaled_position, scaled_size)


func _effective_text_scale() -> float:
	return maxf(0.001, minf(absf(text_draw_scale.x), absf(text_draw_scale.y)))


func _native_font_size_for_scale(logical_size: int, scale: float) -> int:
	return maxi(1, roundi(float(logical_size) * maxf(0.001, scale)))


func _fit_text(text: String, max_width: float, size: int) -> String:
	if text == "" or max_width <= 0.0:
		return ""
	if font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= max_width:
		return text
	var clipped = text
	while clipped.length() > 0:
		var candidate = clipped + "..."
		if font.get_string_size(candidate, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= max_width:
			return candidate
		clipped = clipped.substr(0, clipped.length() - 1)
	return "..."


func _grass(pos: Vector2) -> void:
	var c = Color(0.28, 0.58, 0.25, 0.55)
	draw_line(pos, pos + Vector2(-4, -10), c, 2.0, true)
	draw_line(pos + Vector2(3, 0), pos + Vector2(3, -9), c, 2.0, true)
	draw_line(pos + Vector2(6, 0), pos + Vector2(10, -10), c, 2.0, true)


func _draw_lock(center: Vector2) -> void:
	draw_style_box(HanddrawnSkin.panel(HanddrawnSkin.INK, 3), Rect2(center + Vector2(-10, -1), Vector2(20, 17)))
	draw_arc(center + Vector2(0, -1), 8, PI, TAU, 18, HanddrawnSkin.INK, 4, true)
	draw_circle(center + Vector2(0, 5), 2, HanddrawnSkin.RAISED)


func _hex_center(key: Vector2i) -> Vector2:
	if _uses_axial_battle_map():
		return MultiplayerRules.hex_center(key, Vector2.ZERO, HEX_SIZE)
	return BoardRules.hex_center(key, board_origin, HEX_SIZE)


func _multiplayer_camera_offset() -> Vector2:
	return _battle_view_rect().get_center() + board_pan


func _world_to_canvas(pos: Vector2) -> Vector2:
	if _uses_axial_battle_map():
		return _battle_view_vector(pos) * _battle_camera_zoom() + _multiplayer_camera_offset()
	var center = _battle_view_rect().get_center()
	return center + _battle_view_vector(pos - center)


func _canvas_to_world(pos: Vector2) -> Vector2:
	if _uses_axial_battle_map():
		var projected = (pos - _multiplayer_camera_offset()) / _battle_camera_zoom()
		return Vector2(-projected.y, projected.x)
	var center = _battle_view_rect().get_center()
	var projected = pos - center
	return center + Vector2(-projected.y, projected.x)


func _battle_view_vector(value: Vector2) -> Vector2:
	# Quarter-turn presentation only: authority, navigation and distances stay
	# in the original world coordinates, compatible with online snapshots.
	return Vector2(value.y, -value.x)


func _battle_view_bounds(bounds: Rect2) -> Rect2:
	return Rect2(Vector2(bounds.position.y, -bounds.end.x), Vector2(bounds.size.y, bounds.size.x))


func _hex_points(center: Vector2) -> PackedVector2Array:
	var points = PackedVector2Array()
	for point in BoardRules.hex_points(Vector2.ZERO, HEX_SIZE * _battle_camera_zoom()):
		points.append(center + _battle_view_vector(point))
	return points


func _terrain_hex_points(center: Vector2) -> PackedVector2Array:
	var points = _hex_points(center)
	for i in range(points.size()):
		points[i] = center + (points[i] - center) * 0.96
	return points


func _closed_points(points: PackedVector2Array) -> PackedVector2Array:
	var closed = PackedVector2Array(points)
	if not points.is_empty():
		closed.append(points[0])
	return closed


func _draw_filled_polygon(points: Array, color: Color) -> void:
	if points.size() < 3:
		return
	var polygon = PackedVector2Array()
	var colors = PackedColorArray()
	for point in points:
		polygon.append(point)
		colors.append(color)
	draw_polygon(polygon, colors)


func _neighbors(key: Vector2i) -> Array:
	if _uses_axial_battle_map():
		return MultiplayerRules.neighbors(tiles, key)
	return BoardRules.neighbors(key)


func _rebuild_ground_navigation() -> void:
	ground_navigation.clear()
	ground_navigation_ids.clear()
	var tile_keys = tiles.keys()
	tile_keys.sort_custom(Callable(self, "_is_tile_key_before"))
	for index in range(tile_keys.size()):
		var key: Vector2i = tile_keys[index]
		var point_id = index + 1
		ground_navigation_ids[key] = point_id
		ground_navigation.add_point(point_id, _hex_center(key))
	for key in tile_keys:
		var point_id = int(ground_navigation_ids[key])
		for neighbor in _neighbors(key):
			var neighbor_id = int(ground_navigation_ids.get(neighbor, 0))
			if neighbor_id > point_id:
				ground_navigation.connect_points(point_id, neighbor_id, true)


func _ground_path_between(start_key: Vector2i, target_key: Vector2i) -> PackedVector2Array:
	var start_id = int(ground_navigation_ids.get(start_key, 0))
	var target_id = int(ground_navigation_ids.get(target_key, 0))
	if start_id <= 0 or target_id <= 0:
		return PackedVector2Array()
	return ground_navigation.get_point_path(start_id, target_id)


func _is_tile_key_before(a: Vector2i, b: Vector2i) -> bool:
	if a.y != b.y:
		return a.y < b.y
	return a.x < b.x


func _tile_at_world(pos: Vector2) -> Vector2i:
	if _uses_axial_battle_map():
		return MultiplayerRules.tile_at(tiles, pos, Vector2.ZERO, HEX_SIZE)
	return BoardRules.tile_at(tiles, pos, board_origin, HEX_SIZE)


func _tile_at_canvas(pos: Vector2) -> Vector2i:
	return _tile_at_world(_canvas_to_world(pos))


func _deck_slot_rect(index: int) -> Rect2:
	var col = index % 4
	var row = floori(float(index) / 4.0)
	return Rect2(64 + col * 150.0, 202 + row * 142.0, 124, 132)


func _start_rect() -> Rect2:
	return Rect2(190, 950, 340, 68)


func _multiplayer_start_rect() -> Rect2:
	return Rect2(190, 1030, 340, 68)


func _multiplayer_button_title_rect() -> Rect2:
	var button = _multiplayer_start_rect()
	return Rect2(button.position + Vector2(18.0, 0.0), Vector2(button.size.x - 36.0, button.size.y))


func _multiplayer_hot_badge_rect() -> Rect2:
	var button = _multiplayer_start_rect()
	return Rect2(button.end.x - 58.0, button.position.y - 12.0, 62.0, 30.0)


func _lobby_base_rect() -> Rect2:
	return main_page_layout.rect_for("lobby_base", Rect2(230, 228, 260, 286))


func _account_panel_rect() -> Rect2:
	return Rect2(62, 156, 596, 1004)


func _account_title_rect() -> Rect2:
	return Rect2(96, 188, 420, 56)


func _account_close_rect() -> Rect2:
	return Rect2(532, 194, 96, 46)


func _account_agreement_rect() -> Rect2:
	return Rect2(104, 728, 512, 60)


func _account_music_rect() -> Rect2:
	return Rect2(104, 838, 246, 60)


func _account_sfx_rect() -> Rect2:
	return Rect2(370, 838, 246, 60)


func _account_username_input_rect() -> Rect2:
	return Rect2(226, 350, 370, 54)


func _account_name_input_rect() -> Rect2:
	return Rect2(190, 334, 426, 58)


func _account_password_input_rect() -> Rect2:
	return Rect2(190, 416, 426, 58)


func _account_login_rect() -> Rect2:
	return Rect2(104, 494, 246, 64)


func _account_register_rect() -> Rect2:
	return Rect2(370, 494, 246, 64)


func _account_password_view_rect() -> Rect2:
	return Rect2(476, 480, 120, 40)


func _account_credentials_copy_rect() -> Rect2:
	return Rect2(116, 526, 488, 48)


func _account_avatar_entry_rect() -> Rect2:
	return Rect2(110, 334, 108, 166)


func _account_identity_save_rect() -> Rect2:
	return Rect2(104, 612, 512, 64)


func _account_switch_rect() -> Rect2:
	return Rect2(104, 926, 246, 64)


func _account_bind_rect() -> Rect2:
	return Rect2(370, 926, 246, 64) if not account_switch_open else Rect2(154, 1002, 412, 62)


func _account_switch_row_rect(index: int) -> Rect2:
	return Rect2(104, 334 + float(index) * 58.0, 512, 52)


func _account_new_rect() -> Rect2:
	return Rect2(154, 824, 412, 62)


func _agreement_back_rect() -> Rect2:
	return Rect2(154, 1064, 412, 64)


func _room_mode_rect(players_per_side: int) -> Rect2:
	return Rect2(72.0 + float(players_per_side - 1) * 200.0, 168, 176, 52)


func _room_code_copy_rect() -> Rect2:
	return Rect2(506, 246, 92, 48)


func _room_code_refresh_rect() -> Rect2:
	return Rect2(608, 246, 44, 48)


func _room_online_create_rect() -> Rect2:
	return Rect2(120, 326, 480, 72)


func _room_online_code_input_rect() -> Rect2:
	return Rect2(92, 466, 356, 64)


func _room_online_join_rect() -> Rect2:
	return Rect2(464, 466, 164, 64)


func _room_entry_ai_fill_rect() -> Rect2:
	return Rect2(92, 574, 536, 58)


func _room_online_retry_rect() -> Rect2:
	return Rect2(230, 690, 260, 60)


func _room_team_panel_rect(side_index: int) -> Rect2:
	return Rect2(48.0 + float(side_index) * 322.0, 334, 302, 470)


func _room_slot_rect(side_index: int, slot_index: int) -> Rect2:
	var panel = _room_team_panel_rect(side_index)
	return Rect2(panel.position + Vector2(16, 60 + float(slot_index) * 126.0), Vector2(panel.size.x - 32, 106))


func _room_ai_fill_rect() -> Rect2:
	return Rect2(48, 824, 624, 62)


func _room_leave_rect() -> Rect2:
	return Rect2(48, 900, 300, 54)


func _room_primary_action_rect() -> Rect2:
	return Rect2(372, 900, 300, 54)


func _gacha_draw_rect() -> Rect2:
	return Rect2(104, 1050, 240, 76)


func _gacha_ten_draw_rect() -> Rect2:
	return Rect2(376, 1050, 240, 76)


func _upgrade_button_rect() -> Rect2:
	if screen == SCREEN_GACHA:
		return Rect2(_gacha_detail_rect().position + Vector2(488, 82), Vector2(116, 36))
	return Rect2(522, 602, 116, 36)


func _equip_button_rect() -> Rect2:
	if screen == SCREEN_GACHA:
		return Rect2(_gacha_detail_rect().position + Vector2(488, 40), Vector2(116, 34))
	return Rect2(522, 560, 116, 34)


func _gacha_detail_rect() -> Rect2:
	return Rect2(34, 958, 652, 128)


func _pause_button_rect() -> Rect2:
	return Rect2(610, 116 if _should_draw_3v3_team_scoreboard() else 78, 62, 56)


func _pause_continue_rect() -> Rect2:
	return Rect2(184, 552, 352, 68)


func _pause_exit_rect() -> Rect2:
	return Rect2(184, 644, 352, 68)


func _nav_rect(index: int) -> Rect2:
	return main_page_layout.navigation_rect(index, NAV_ITEMS.size())


func _card_art_texture_or_null(card: Dictionary) -> Texture2D:
	var path = String(card.get("art_path", ""))
	if path == "":
		return null
	if texture_cache.has(path):
		return texture_cache[path] as Texture2D
	if not ResourceLoader.exists(path):
		texture_cache[path] = null
		return null
	var texture = load(path) as Texture2D
	texture_cache[path] = texture
	return texture


func _card_texture(card: Dictionary) -> Texture2D:
	var texture = _card_art_texture_or_null(card)
	if texture != null:
		return texture
	if _card_kind(card) == CARD_KIND_DEFENSE:
		return BUILDING_ART["tower"]
	return UNIT_ART["rabbit"]


func _prewarm_defense_tower_art() -> void:
	for card in cards:
		if _card_kind(card) == CARD_KIND_DEFENSE:
			_card_art_texture_or_null(card)


func _account_avatar_texture(avatar_id: String) -> Texture2D:
	var path = AccountIdentityRules.avatar_texture_path(avatar_id, cards)
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	if texture_cache.has(path):
		return texture_cache[path]
	var texture = load(path) as Texture2D
	if texture != null:
		texture_cache[path] = texture
	return texture


func _building_texture(building: String) -> Texture2D:
	return BUILDING_ART.get(building, BUILDING_ART["barracks"])


func _rarity_color(rarity: String) -> Color:
	return HanddrawnSkin.rarity(rarity)


func _rarity_sort_rank(rarity: String) -> int:
	return CardRules.rarity_sort_rank(rarity)


func _rarity_label(rarity: String) -> String:
	return CardRules.rarity_label(rarity)


func _account_avatar_rarity_label(rarity: String) -> String:
	match rarity:
		"legendary":
			return "传说"
		"epic":
			return "史诗"
		"rare":
			return "稀有"
		_:
			return "普通"


func _locked_site_name(site: String) -> String:
	if site == "barracks" or site == "hall":
		return "动物营地"
	return _site_name(site, "")


func _site_name(building: String, card_id: String = "") -> String:
	match building:
		"base":
			return "基地"
		"mystery":
			return "问号地块"
		"empty":
			return "空地"
		"gold":
			return "金币"
		"barracks":
			return _unit_name(card_id) + "营地"
		"hall":
			return _unit_name(card_id) + "大厅"
		"tower":
			return "防御塔"
		"mine":
			return "金矿"
		_:
			return building


func _unit_name(card_id: String) -> String:
	var card = _card_by_id(card_id)
	if card.is_empty():
		return "动物"
	return String(card.get("name", "动物"))


func _format_time(value: float) -> String:
	var seconds = int(ceil(value))
	return "%d:%02d" % [floori(float(seconds) / 60.0), seconds % 60]


func _toast(text: String) -> void:
	toast_text = text
	toast_timer = 1.4


func _pulse(pos: Vector2, color: Color) -> void:
	effects.append({
		"kind": "pulse",
		"pos": pos,
		"color": color,
		"time": 0.45,
	})


func _show_unlock_card_popup(key: Vector2i) -> void:
	if not tiles.has(key):
		return
	var card = _tile_display_card(tiles[key])
	if card.is_empty():
		return
	effects.append({
		"kind": "card_popup",
		"pos": _hex_center(key) + Vector2(0, -74),
		"card_id": String(card.get("id", "")),
		"time": UNLOCK_CARD_POPUP_SECONDS,
		"duration": UNLOCK_CARD_POPUP_SECONDS,
	})


func _projectile(start: Vector2, end: Vector2, team: int, source_card: String = "") -> void:
	var visual = _new_projectile_visual(start, end, team, source_card)
	visual["kind"] = "projectile"


func _new_projectile_visual(start: Vector2, end: Vector2, team: int, source_card: String = "") -> Dictionary:
	projectile_visual_serial += 1
	var flight = maxf(0.16, start.distance_to(end) / (sqrt(3.0) * HEX_SIZE * 8.0))
	var visual = {"kind": "combat_projectile", "visual_id": projectile_visual_serial, "from": start, "to": end, "pos": start, "team": team, "visual_elapsed": 0.0, "flight_duration": flight, "time": flight + 0.4, "duration": flight + 0.4}
	visual["source_card"] = source_card
	effects.append(visual)
	return visual
