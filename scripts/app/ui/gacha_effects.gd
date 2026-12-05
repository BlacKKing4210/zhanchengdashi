extends RefCounted
## Approved reveal lighting: cached radial bloom, finite beams and sparse sparks.
## Draw before the subject. Never changes gameplay or runs a second timeline.
static var _bloom: GradientTexture2D
static var _spark: GradientTexture2D
static var _action_scrim: GradientTexture2D
static var _woodland_halo: GradientTexture2D


static func _reveal_halo() -> GradientTexture2D:
	if _woodland_halo == null:
		_woodland_halo = _radial(PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)]), PackedFloat32Array([0, 0.46, 1]))
	return _woodland_halo


static func draw_woodland_reveal(app, center: Vector2, hue: Color, energy: float, charge: float, burst_age: float) -> void:
	var burst = 1.0 - clampf(burst_age / 0.62, 0, 1)
	var radius = 186.0 + 103.0 * charge + 320.0 * burst * (1.0 - burst) + burst * 72.0 * energy
	var glow = hue.lerp(Color("fff4c9"), 0.34 + 0.37 * burst)
	glow.a = 0.30 + 0.25 * charge + 0.26 * burst * energy
	app.draw_texture_rect(_reveal_halo(), Rect2(center - Vector2.ONE * radius, Vector2.ONE * radius * 2.0), false, glow)
	if burst <= 0.0:
		if charge > 0.10:
			_draw_leaf_sparks(app, center, hue, charge, 0.0, energy)
		return
	var ray_alpha = pow(burst, 1.45) * (0.27 + 0.59 * energy)
	for i in range(9):
		var angle = -PI * 0.94 + float(i) * PI / 8.1
		var tip = 246.0 + 140.0 * (1.0 - burst) + 66.0 * energy + 34.0 * float(i % 3)
		var spread = 0.067 + 0.025 * float(i % 3)
		var base = center + Vector2.from_angle(angle) * 46.0
		var left = center + Vector2.from_angle(angle - spread) * tip
		var right = center + Vector2.from_angle(angle + spread) * tip
		var warm = hue.lerp(Color("fff6ce"), 0.72)
		app.draw_polygon(PackedVector2Array([base, left, right]), PackedColorArray([Color(warm, ray_alpha), Color(warm, 0.0), Color(warm, 0.0)]))
	_draw_leaf_sparks(app, center, hue, charge, burst_age, energy)


static func _draw_leaf_sparks(app, center: Vector2, hue: Color, charge: float, burst_age: float, energy: float) -> void:
	var travel = clampf(burst_age / 0.62, 0, 1)
	var count = roundi(7.0 + energy * 7.0)
	for i in range(count):
		var angle = TAU * float(i) / float(count) + 0.19 * sin(i * 2.1)
		var direction = Vector2.from_angle(angle)
		var side = direction.orthogonal()
		var distance = 170.0 + 56.0 * float(i % 3) + 105.0 * travel - charge * 94.0
		var point = center + direction * distance + Vector2(0, travel * travel * 55.0)
		var length = (8.0 + float(i % 4) * 3.0 + 7.0 * energy) * (1.0 - 0.35 * travel)
		var tone = hue.lerp(Color("ffefad"), 0.62 if i % 2 == 0 else 0.24)
		tone.a = lerpf(0.25, 0.89, maxf(charge, travel)) * (1.0 - travel * travel)
		app.draw_colored_polygon(PackedVector2Array([point + direction * length, point + side * length * 0.36, point - direction * length * 0.58, point - side * length * 0.28]), tone)


static func draw_woodland_landing(app, foot: Vector2, hue: Color, age: float, energy: float) -> void:
	var travel = clampf(age / 0.46, 0, 1)
	var radius = 34.0 + travel * (130.0 + 41.0 * energy)
	var points = PackedVector2Array()
	for i in range(65):
		var angle = TAU * float(i) / 64.0
		points.append(foot + Vector2(cos(angle), sin(angle) * 0.24) * radius)
	app.draw_polyline(points, Color(hue.lerp(Color("fff4c9"), 0.68), (1.0 - travel) * 0.73), 3.0, true)


static func draw_single_reward_light(app, rect: Rect2, hue: Color, progress: float) -> void:
	var age = clampf((progress - 0.5) * 2.0, 0, 1)
	var envelope = sin(age * PI)
	if envelope <= 0.0:
		return
	var flare = rect.grow(24.0 + 39.0 * age)
	app.draw_texture_rect(_reveal_halo(), flare, false, Color(hue.lerp(Color("fff3b5"), 0.58), envelope * 0.84))
	var accent = Color(hue.lerp(Color("fff4cf"), 0.72), envelope * 0.86)
	for direction in [-1.0, 1.0]:
		var p = rect.get_center() + Vector2((rect.size.x * 0.5 + 15.0 + age * 32.0) * direction, -52.0 - 48.0 * age)
		app.draw_line(p - Vector2(4, 11), p + Vector2(4, 11), accent, 3.0, true)
		app.draw_line(p - Vector2(8, -3), p + Vector2(8, -3), accent, 3.0, true)


static func draw_action_scrim(app) -> void:
	if _action_scrim == null:
		var gradient = Gradient.new()
		gradient.offsets = PackedFloat32Array([0, 0.25, 1])
		gradient.colors = PackedColorArray([Color(0.027, 0.125, 0.133, 0), Color(0.035, 0.14, 0.15, 0.8), Color(0.035, 0.114, 0.145, 0.98)])
		_action_scrim = GradientTexture2D.new()
		_action_scrim.width = 4
		_action_scrim.height = 256
		_action_scrim.fill_from = Vector2.ZERO
		_action_scrim.fill_to = Vector2(0, 1)
		_action_scrim.gradient = gradient
	app.draw_texture_rect(_action_scrim, Rect2(0, 954, 720, 194), false)


static func _radial(colors: PackedColorArray, offsets: PackedFloat32Array) -> GradientTexture2D:
	var gradient = Gradient.new()
	gradient.colors = colors
	gradient.offsets = offsets
	var texture = GradientTexture2D.new()
	texture.width = 512
	texture.height = 512
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1, 0.5)
	texture.gradient = gradient
	return texture


static func draw(app, center: Vector2, radius: float, clock: float, opening: bool = false) -> void:
	if _bloom == null:
		_bloom = _radial(PackedColorArray([
			Color(1, 0.984, 0.855, 0.98), Color(1, 0.925, 0.612, 0.84),
			Color(0.925, 0.925, 0.596, 0.52), Color(0.71, 0.867, 0.55, 0.22), Color(0.54, 0.77, 0.44, 0)
		]), PackedFloat32Array([0, 0.26, 0.52, 0.76, 1]))
	var pulse = 1.0 + sin(clock * 1.8) * 0.018
	var r = radius * pulse
	app.draw_texture_rect(_bloom, Rect2(center - Vector2.ONE * r, Vector2.ONE * r * 2), false)
	var angles = [-2.7, -2.12, -1.53, -0.88, -0.25, 0.45, 1.1, 2.32]
	var lengths = [0.86, 0.98, 1.0, 0.86, 0.92, 0.8, 0.77, 0.94]
	for i in range(angles.size()):
		var angle = float(angles[i]) + sin(clock * 0.4) * 0.018
		var length = r * float(lengths[i])
		var wide = 0.08 + float(i % 3) * 0.022
		var inner = center + Vector2.from_angle(angle) * 36
		var left = center + Vector2.from_angle(angle - wide) * length
		var right = center + Vector2.from_angle(angle + wide) * length
		app.draw_polygon(PackedVector2Array([inner, left, right]), PackedColorArray([Color(1, 0.98, 0.86, 0.38), Color(1, 0.96, 0.78, 0), Color(1, 0.96, 0.78, 0)]))
	if opening:
		for ring in range(4):
			var points = PackedVector2Array()
			var ring_radius = 151.0 + ring * 3.0
			for point in range(73):
				var angle = TAU * float(point) / 72.0
				points.append(center + Vector2(cos(angle) * ring_radius, 158 + sin(angle) * ring_radius * 0.27))
			app.draw_polyline(points, Color(1, 0.95, 0.67, 0.18 if ring != 2 else 0.55), 2.0, true)
	var sparks = [Vector3(149, 418, 9), Vector3(570, 448, 11), Vector3(185, 810, 9), Vector3(541, 797, 8), Vector3(487, 365, 7)] if opening else [Vector3(132, 344, 11), Vector3(578, 421, 9), Vector3(491, 245, 7), Vector3(132, 695, 8), Vector3(568, 748, 12)]
	for point in sparks:
		_draw_spark(app, Vector2(point.x, point.y), point.z * (0.94 + sin(clock * 1.2 + point.x) * 0.06))


static func _draw_spark(app, center: Vector2, radius: float) -> void:
	if _spark == null:
		_spark = _radial(PackedColorArray([Color(1, 0.96, 0.72, 0.6), Color(1, 0.9, 0.51, 0)]), PackedFloat32Array([0, 1]))
	app.draw_texture_rect(_spark, Rect2(center - Vector2.ONE * radius * 2.8, Vector2.ONE * radius * 5.6), false)
	var points = PackedVector2Array()
	for i in range(8):
		points.append(center + Vector2.from_angle(-PI * 0.5 + i * PI * 0.25) * (radius if i % 2 == 0 else radius * 0.22))
	app.draw_colored_polygon(points, Color("fff5be"))
