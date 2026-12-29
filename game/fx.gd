## Drawn effects for the queue bottles: liquid, bubbles, glow and sparks. Nothing here
## keeps game state; every effect is a function of the time passed in.

const COLUMNS := 32

static var _profiles := {}  # liquid mask -> [x, top, bottom] per column, in mask pixels
static var _glow: GradientTexture2D


## The inside of a bottle as vertical slices, read once from its liquid mask.
static func profile(mask: Texture2D) -> Array:
	if not _profiles.has(mask):
		var image := mask.get_image()
		var used := image.get_used_rect()
		var columns := []
		for i in COLUMNS + 1:
			var x := int(lerpf(used.position.x + 1, used.end.x - 2, i / float(COLUMNS)))
			var top := -1
			var bottom := -1
			for y in range(used.position.y, used.end.y):
				if image.get_pixel(x, y).a > 0.5:
					top = y if top < 0 else top
					bottom = y
			if top >= 0:
				columns.append(Vector3(x, top, bottom))
		_profiles[mask] = columns
	return _profiles[mask]


## Height of the liquid's surface in the middle of the bottle, on screen.
static func surface_y(mask: Texture2D, box: Rect2, level: float) -> float:
	var used_top := INF
	var used_bottom := 0.0
	for column: Vector3 in profile(mask):
		used_top = minf(used_top, column.y)
		used_bottom = maxf(used_bottom, column.z)
	return box.position.y + lerpf(used_bottom, used_top, level) * box.size.y / mask.get_height()


## Liquid up to `level` (0 to 1) with a curved, slightly moving surface.
static func liquid(on: CanvasItem, mask: Texture2D, box: Rect2, level: float, color: Color, time: float) -> void:
	if level <= 0.0:
		return
	var scale := box.size / mask.get_size()
	var base := surface_y(mask, box, level)
	var ripple := box.size.x * 0.018 * clampf((1.0 - level) * 4.0, 0.25, 1.0)
	var columns := profile(mask)
	var surface := PackedVector2Array()
	var floor_line := PackedVector2Array()
	for i in columns.size():
		var column: Vector3 = columns[i]
		var u := i / float(columns.size() - 1)
		var x := box.position.x + column.x * scale.x
		# Higher against the glass than in the middle, like a real surface.
		var curve := box.size.x * 0.05 * (1.0 - pow(2.0 * u - 1.0, 2.0) - 0.6)
		var y := base + curve + sin(u * 7.0 + time * 9.0) * ripple
		var top := box.position.y + column.y * scale.y
		var bottom := box.position.y + column.z * scale.y
		surface.append(Vector2(x, clampf(y, top, bottom)))
		floor_line.append(Vector2(x, bottom))
	var light := Color(color.lightened(0.18), color.a)
	var deep := Color(color.darkened(0.18), color.a)
	for i in surface.size() - 1:
		if floor_line[i].y - surface[i].y < 0.5 and floor_line[i + 1].y - surface[i + 1].y < 0.5:
			continue
		on.draw_primitive(PackedVector2Array([surface[i], surface[i + 1], floor_line[i + 1], floor_line[i]]),
				PackedColorArray([light, light, deep, deep]), PackedVector2Array())
	on.draw_polyline(surface, Color(color.lightened(0.6), color.a), maxf(3.0, box.size.x * 0.022), true)


## Small bubbles rising through the liquid. `strength` fades them all.
static func bubbles(on: CanvasItem, mask: Texture2D, box: Rect2, level: float, time: float, strength: float) -> void:
	var surface := surface_y(mask, box, level) + box.size.x * 0.07
	var bottom := surface_y(mask, box, 0.0) - box.size.x * 0.06
	if strength <= 0.0 or bottom - surface < box.size.x * 0.08:
		return
	for i in 7:
		var across := fmod(i * 0.618 + 0.13, 1.0)
		var rise := fmod(time * (0.8 + 0.15 * (i % 3)) + i * 0.37, 1.0)
		var at := Vector2(box.get_center().x + (across - 0.5) * box.size.x * 0.46, lerpf(bottom, surface, rise))
		var radius := box.size.x * (0.018 + 0.008 * (i % 3))
		on.draw_circle(at, radius, Color(1, 1, 1, 0.25 * strength))
		on.draw_arc(at, radius, 0.0, TAU, 12, Color(1, 1, 1, 0.75 * strength), 2.0, true)


## A soft round light behind something.
static func glow(on: CanvasItem, rect: Rect2, color: Color) -> void:
	if _glow == null:
		var fade := Gradient.new()
		fade.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		fade.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)])
		_glow = GradientTexture2D.new()
		_glow.gradient = fade
		_glow.fill = GradientTexture2D.FILL_RADIAL
		_glow.fill_from = Vector2(0.5, 0.5)
		_glow.fill_to = Vector2(1.0, 0.5)
	on.draw_texture_rect(_glow, rect, false, color)


## A burst of little stars flying out of `from`; `t` runs from 0 to 1.
static func sparks(on: CanvasItem, from: Vector2, reach: float, color: Color, t: float) -> void:
	if t <= 0.0 or t >= 1.0:
		return
	var out := 1.0 - pow(1.0 - t, 3.0)
	for i in 16:
		var angle := i * 2.39996
		var far := reach * (0.45 + 0.55 * fmod(i * 0.37, 1.0))
		var at := from + Vector2(cos(angle), sin(angle)) * far * out + Vector2(0, reach * 0.35 * t * t)
		var arm := reach * (0.1 + 0.05 * (i % 3)) * (1.0 - t)
		if arm < 2.0:
			continue
		var pinch := arm * 0.2
		var tint := Color(Color.WHITE if i % 3 == 0 else color.lightened(0.45), 1.0 - t * t)
		on.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -arm), at + Vector2(pinch, -pinch),
				at + Vector2(arm, 0), at + Vector2(pinch, pinch), at + Vector2(0, arm), at + Vector2(-pinch, pinch),
				at + Vector2(-arm, 0), at + Vector2(-pinch, -pinch)]), tint)
