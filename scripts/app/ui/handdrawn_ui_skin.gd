extends RefCounted
## Shared colors and separated artwork from the approved forest presentation.
const PAPER = Color("fbf5e6")
const SURFACE = Color("fbf5e6")
const RAISED = Color("fffaf0")
const INK = Color("10172c")
const NAVY = Color("1d2e4c")
const PRIMARY = Color("8bec38")
const PROMOTED = Color("ffd331")
const SECONDARY = NAVY
const NAV_IDLE = NAVY
const DISABLED = Color("c5c6c8")
const DISABLED_INK = Color("505761")
const GOLD = Color("ffd331")
const UPGRADE_DOT = Color("ee4753")
const TILE_READY = Color("fff03c")
const TILE_READY_EDGE = Color("9d721b")
const TILE_UNAVAILABLE = Color("bab5a9")
const SAGE = Color("bad68f")
const BLUE = Color("85cae9")
const LILAC = Color("c6a8d4")
const PEACH = Color("eabca5")
const PROGRESS = Color("83da41")
const LOCKED = Color("c5c6c8")
const FOREST = preload("res://assets/ui/approved/forest.webp")
const COIN = preload("res://assets/ui/approved/coin.svg")
const TICKET = preload("res://assets/ui/approved/ticket.svg")
const STAR = preload("res://assets/ui/approved/star.svg")
const HEART = preload("res://assets/ui/approved/heart.svg")
const PAW = preload("res://assets/ui/approved/paw.svg")
const NAV_ICONS = [
	preload("res://assets/ui/approved/nav_home.svg"),
	preload("res://assets/ui/approved/nav_deck.svg"),
	preload("res://assets/ui/approved/nav_battle.svg"),
	preload("res://assets/ui/approved/nav_gacha.svg"),
	preload("res://assets/ui/approved/nav_room.svg"),
]
const TERRAIN_COLORS = [Color("dcbe70"), Color("6fb1c7"), Color("b192c4"), Color("959696"), Color("9abb75"), Color("e7a477"), Color("de8fa3"), Color("f1dfbb")]
const TERRAIN = [
	preload("res://assets/art/terrain/handdrawn/yellow.png"),
	preload("res://assets/art/terrain/handdrawn/blue.png"),
	preload("res://assets/art/terrain/handdrawn/lilac.png"),
	preload("res://assets/art/terrain/handdrawn/gray.png"),
	preload("res://assets/art/terrain/handdrawn/lime.png"),
	preload("res://assets/art/terrain/handdrawn/orange.png"),
	preload("res://assets/art/terrain/handdrawn/pink.png"),
	preload("res://assets/art/terrain/handdrawn/cream.png"),
]
static var _styles: Dictionary = {}


static func panel(fill: Color, radius: float = 12.0, shadow: bool = true) -> StyleBoxFlat:
	# Animated opacity must not grow the style cache indefinitely.
	fill.a = snappedf(fill.a, 0.05)
	var key = "%s:%s:%s" % [fill.to_html(), radius, shadow]
	if not _styles.has(key):
		var style = StyleBoxFlat.new()
		style.bg_color = fill
		style.set_corner_radius_all(int(radius))
		style.anti_aliasing = true
		style.set_border_width_all(3 if radius >= 8 else 1)
		style.border_color = Color(INK, fill.a)
		if shadow:
			style.shadow_color = Color(INK, 0.40 * fill.a)
			style.shadow_size = 3
			style.shadow_offset = Vector2(0, 3)
		_styles[key] = style
	return _styles[key]


static func surface_color(fill: Color) -> Color:
	return fill


static func rarity(rarity_id: String) -> Color:
	match rarity_id:
		"common": return SAGE
		"rare": return BLUE
		"epic": return LILAC
		"legendary": return GOLD
	return SURFACE


static func action_fill(primary: bool, enabled: bool) -> Color:
	if not enabled: return DISABLED
	return PRIMARY if primary else SECONDARY


static func terrain_index(team: int, team_mode: bool, seed_value: int) -> int:
	if team == 0: return 7
	# Classic battles use -1 for the enemy; this is not a neutral tile.
	if team == -1: team = 2
	if team < 1: return 7
	if team_mode:
		return [0, 5, 6, 1, 2, 4][posmod(team - 1, 6)]
	return [4, 2, 1, 5, 6, 0][posmod(team - 1 + posmod(seed_value, 6), 6)]
