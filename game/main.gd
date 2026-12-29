extends Node2D
## View and touch input. All rules live in core/. Art: ChatGPT, sliced by art_source/prepare.py.

const GameState := preload("res://core/game_state.gd")
const Board := preload("res://core/board.gd")
const Levels := preload("res://levels.gd")
const Solver := preload("res://core/solver.gd")

const COLORS: Array[Color] = [
	Color("e5484d"), Color("3b82f6"), Color("f5c518"),  # red, blue, yellow
	Color("9b59d0"), Color("30a46c"), Color("f2802e"),  # purple, green, orange
]
const BLANK_COLOR := Color("8b93a7")
const POTION := preload("res://assets/sprites/potion.png")
const POTION_LIQUID := preload("res://assets/sprites/potion_liquid.png")
const ARROW := preload("res://assets/sprites/arrow.png")
const BOTTLES: Array[Texture2D] = [preload("res://assets/sprites/bottle_1.png"),
		preload("res://assets/sprites/bottle_2.png"), preload("res://assets/sprites/bottle_3.png")]
const BOTTLE_LIQUIDS: Array[Texture2D] = [preload("res://assets/sprites/bottle_1_liquid.png"),
		preload("res://assets/sprites/bottle_2_liquid.png"), preload("res://assets/sprites/bottle_3_liquid.png")]
const BOTTLE_LABELS: Array[Texture2D] = [preload("res://assets/sprites/bottle_1_label.png"),
		preload("res://assets/sprites/bottle_2_label.png"), preload("res://assets/sprites/bottle_3_label.png")]
const BOTTLE_FROSTED: Array[Texture2D] = [preload("res://assets/sprites/bottle_1_frosted.png"),
		preload("res://assets/sprites/bottle_2_frosted.png"), preload("res://assets/sprites/bottle_3_frosted.png")]
# Where the waiting bottle's label sits, as a fraction of its height (see art_source/prepare.py).
const LABEL_MIDDLE: Array[float] = [0.695, 0.665, 0.645]
const TALLEST := 455.0  # the size 3 bottle, when the screen has room for it
const SLOT_WIDTH := 270.0
const LABEL_HEIGHT := 96.0
# The next bottle peeks in from the right edge: its center, measured from that edge.
const PREVIEW_INSET := 35.0
const SLIDE_AT := POUR_AT + FILL_TIME + HOLD_TIME  # the filled bottle starts to leave
const SLIDE_TIME := MOVE_TIME * 2.0
const COLOR_NAMES: Array[String] = ["red", "blue", "yellow", "purple", "green", "orange"]
const WARNING := Color("ff6b6b")
const POP_TIME := 0.25
const BUMP_TIME := 0.7
const BEAT := 0.9  # seconds per tap in the hand demo

# A pour: minis leave the board, fly over and tip in while the liquid rises; the full
# bottle holds with a tick and leaves; then the next one arrives.
const EXIT_TIME := 0.25
const FLY_TIME := 0.3
const POUR_AT := EXIT_TIME + FLY_TIME
const POUR_TILT := 2.2  # radians: neck pointing down and right
const FILL_TIME := 0.45
const HOLD_TIME := 0.35
const MOVE_TIME := 0.35
const SWAP_TIME := POUR_AT + FILL_TIME + HOLD_TIME + MOVE_TIME * 2.0

var game := GameState.new()
var level_index := 0
var selected: Array[int] = []  # cells picked for the next pour
var slots: Array[int] = []  # queue index shown in each slot, -1 = empty
var message := ""
var why := {}  # Solver.explain() result while the level is lost
var show_counter := false  # only on levels that need fusions
var press_cell := -1
var press_at := Vector2.ZERO
var finger := Vector2.ZERO
var pressing := false
var dragging := false
var pop_cell := -1  # freshly fused cell, for a short bounce
var pop_time := 0.0
var _liquid_bounds := {}  # mask texture -> the rows and columns it covers
var demo_time := 0.0
var bump := {}  # a tapped blocked potion: {"cell", "blocker", "time"}
var swaps := {}  # slot -> {"info": filled bottle, "liquid": Color, "minis": Array, "time": float}


func _ready() -> void:
	get_viewport().size_changed.connect(queue_redraw)
	load_level(0)


func load_level(index: int) -> void:
	level_index = index
	game.start(Levels.LEVELS[index])
	selected.clear()
	swaps.clear()
	why = {}
	pressing = false
	dragging = false
	pop_cell = -1
	demo_time = 0.0
	bump = {}
	show_counter = game.board.fusions_left() > 0
	slots.assign([-1, -1, -1])
	message = Levels.LEVELS[index]["hint"]
	_sync_slots()
	queue_redraw()


func _process(delta: float) -> void:
	if not tutorial().is_empty():
		demo_time += delta
		queue_redraw()
	if not bump.is_empty():
		bump["time"] += delta
		if bump["time"] >= BUMP_TIME:
			bump = {}
		queue_redraw()
	if pop_cell >= 0:
		pop_time += delta
		if pop_time >= POP_TIME:
			pop_cell = -1
		queue_redraw()
	if swaps.is_empty():
		return
	for s in swaps.keys():
		swaps[s]["time"] += delta
		if swaps[s]["time"] >= SWAP_TIME:
			swaps.erase(s)
	if swaps.is_empty():
		_check_end()
	queue_redraw()


func _check_end() -> void:
	if game.board.is_won():
		message = "Level complete!\n" + ("Tap for the next level." if level_index + 1 < Levels.LEVELS.size() \
				else "Tap to play from the start.")
	elif game.lost:
		why = Solver.new().explain(game.board)
		message = _reason() + "\n" + ("Tap Undo or Restart." if game.can_undo() else "Tap Restart.")


func _reason() -> String:
	match why["code"]:
		"blocked_pair":
			return "These potions block each other for good."
		"color_short":
			var color: int = why["color"]
			if color >= 3:
				return "No way left to make %s." % COLOR_NAMES[color]
			return "Not enough %s left for the bottles." % COLOR_NAMES[color]
		"any_short":
			return "Not enough of one color for the ANY bottle."
		"unused_fusion":
			return "A fusion was still needed."
	return "The bottles can't be filled in this order anymore."


## What the hand should show now; empty once the player has made the move.
##   {"tap": [points]}  or  {"drag": [from cell, to cell]}
func tutorial() -> Dictionary:
	var demo: Variant = Levels.LEVELS[level_index].get("demo")
	var board: Board = game.board
	if demo == null or pressing or game.lost or not swaps.is_empty():
		return {}
	if demo is Array:
		return {"drag": demo} if board.can_fuse(demo[0], demo[1]) else {}
	if board.filled != 0:
		return {}
	# First try to finish what the player has picked; otherwise start over.
	for picked: Array in [selected, []]:
		for s in slots.size():
			if slots[s] < 0:
				continue
			var info: Vector2i = board.bottles[slots[s]]
			var points: Array[Vector2] = []
			var fits := picked.size() <= info.y
			for i: int in picked:
				fits = fits and board.color_at(i) == info.x
			if not fits:
				continue
			for i in board.cells.size():
				if picked.size() + points.size() < info.y and i not in picked \
						and board.is_free(i) and board.color_at(i) == info.x:
					points.append(cell_rect(i).get_center())
			if picked.size() + points.size() == info.y:
				points.append(slot_rect(s).get_center())  # the bottle comes last
				return {"tap": points}
	return {}


## Keeps each bottle in its place; a new one takes the slot of a filled one.
func _sync_slots() -> void:
	var active: Array[int] = game.board.active_bottles()
	for s in slots.size():
		if slots[s] not in active:
			slots[s] = -1
	for bottle in active:
		if bottle not in slots:
			slots[slots.find(-1)] = bottle


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.index == 0:
		if event.pressed:
			pressing = true
			press_at = event.position
			finger = press_at
			press_cell = cell_at(press_at)
		elif pressing:
			pressing = false
			if dragging:
				dragging = false
				drop(event.position)
			else:
				tap(press_at)
		queue_redraw()
	elif event is InputEventScreenDrag and event.index == 0 and pressing:
		finger = event.position
		if press_cell >= 0 and game.board.cells[press_cell] != Board.EMPTY and not game.lost \
				and finger.distance_to(press_at) > cell_size() * 0.3:
			dragging = true
		queue_redraw()


func cell_at(at: Vector2) -> int:
	for i in game.board.cells.size():
		if cell_rect(i).has_point(at):
			return i
	return -1


## The end of a drag: fuse the dragged potion into the one under the finger.
func drop(at: Vector2) -> void:
	var to := cell_at(at)
	if to < 0 or to == press_cell or game.board.cells[to] == Board.EMPTY:
		return
	if not game.play({"from": press_cell, "to": to}):
		message = _why_no_fuse(press_cell, to)
		return
	selected.clear()
	bump = {}
	pop_cell = to
	pop_time = 0.0
	message = ""
	if swaps.is_empty():
		_check_end()


func _why_no_fuse(from: int, to: int) -> String:
	var board: Board = game.board
	var gap := board.pos(from) - board.pos(to)
	if absi(gap.x) + absi(gap.y) != 1:
		return "Only side-by-side potions can fuse."
	if board.dir_at(from) != board.dir_at(to):
		return "Both arrows must point the same way."
	if Board.mix(board.color_at(from), board.color_at(to)) == Board.EMPTY:
		return "Only two different colors out of\nred, blue and yellow can mix."
	return "No fusions left: every potion\nis needed for a bottle."


func undo() -> void:
	if not game.undo():
		return
	swaps.clear()
	selected.clear()
	why = {}
	pop_cell = -1
	bump = {}
	_sync_slots()
	message = "Move undone."


func tap(at: Vector2) -> void:
	if restart_rect().has_point(at):
		load_level(level_index)
		return
	if undo_rect().has_point(at):
		undo()
		queue_redraw()
		return
	if game.lost:
		return
	if game.board.is_won():
		if swaps.is_empty():  # let the last bottle leave first
			load_level((level_index + 1) % Levels.LEVELS.size())
		return
	for i in game.board.cells.size():
		if cell_rect(i).has_point(at):
			_tap_cell(i)
	for s in slots.size():
		if slot_rect(s).has_point(at) and slots[s] >= 0 and not swaps.has(s):
			_tap_bottle(s)
	queue_redraw()


func _tap_cell(i: int) -> void:
	var board: Board = game.board
	if board.cells[i] == Board.EMPTY:
		return
	if i in selected:
		selected.erase(i)
	elif not board.is_free(i):
		message = "That arrow is blocked."
		bump = {"cell": i, "blocker": _blocker(i), "time": 0.0}
		return
	else:
		# One color per pour, and no bottle holds more than 3.
		if not selected.is_empty() and board.color_at(selected[0]) != board.color_at(i):
			selected.clear()
		if selected.size() < 3:
			selected.append(i)
	demo_time = 0.0
	message = "" if selected.is_empty() else "%d picked. Match the bottle's dots." % selected.size()


func _tap_bottle(s: int) -> void:
	var bottle := slots[s]
	var info: Vector2i = game.board.bottles[bottle]
	if selected.is_empty():
		message = "Pick an arrow first."
		return
	if selected.size() != info.y:
		message = "This bottle takes exactly %d, you picked %d." % [info.y, selected.size()]
		return
	var liquid := COLORS[game.board.color_at(selected[0])]
	var minis: Array[Dictionary] = []  # read before the move empties the cells
	for i in selected:
		minis.append({"from": cell_rect(i).get_center(), "exit": _exit_point(i), "dir": game.board.dir_at(i)})
	if not game.play({"bottle": bottle, "cells": selected.duplicate()}):
		message = "That color doesn't go in this bottle."
		return
	bump = {}
	swaps[s] = {"info": info, "liquid": liquid, "minis": minis, "time": 0.0}
	selected.clear()
	_sync_slots()
	message = ""


# --- layout: everything is placed from the viewport size, so tall phones work ---

func cell_size() -> float:
	var size := get_viewport_rect().size
	return minf((size.x - 80.0) / game.board.width, size.y * 0.48 / game.board.height)


func cell_rect(i: int) -> Rect2:
	var side := cell_size()
	var origin := Vector2((get_viewport_rect().size.x - side * game.board.width) / 2.0, 400.0)
	return Rect2(origin + Vector2(game.board.pos(i)) * side, Vector2(side, side))


## Height of the size 3 bottle: as tall as fits between the board and the labels.
func tallest_bottle() -> float:
	var board_bottom := cell_rect(0).position.y + game.board.height * cell_size() + 14.0
	return minf(TALLEST, get_viewport_rect().size.y - board_bottom - 125.0)


## A queue bottle and the label under it; also its tap area.
func slot_rect(s: int) -> Rect2:
	var size := get_viewport_rect().size
	var height := tallest_bottle() + LABEL_HEIGHT - 16.0
	var center := size.x / 2.0 - 380.0 + s * SLOT_WIDTH
	return Rect2(center - SLOT_WIDTH / 2.0, size.y - 35.0 - height, SLOT_WIDTH, height)


func undo_rect() -> Rect2:
	return Rect2(30.0, 50.0, 240.0, 100.0)


func restart_rect() -> Rect2:
	return Rect2(get_viewport_rect().size.x - 270.0, 50.0, 240.0, 100.0)


## The first potion standing in the way of the one in cell i.
func _blocker(i: int) -> int:
	var board: Board = game.board
	var at := board.pos(i) + Board.STEPS[board.dir_at(i)]
	while board.inside(at):
		var cell := at.y * board.width + at.x
		if board.cells[cell] != Board.EMPTY:
			return cell
		at += Board.STEPS[board.dir_at(i)]
	return -1


func preview_rect() -> Rect2:
	var slot := slot_rect(0)
	slot.position.x = get_viewport_rect().size.x - PREVIEW_INSET - slot.size.x / 2.0
	return slot


## The queue index waiting at the edge, or -1. A bottle already promised to a slot stays
## there on screen until the filled one starts to leave.
func preview_bottle() -> int:
	var waiting := -1
	for s: int in swaps:
		if swaps[s]["time"] < SLIDE_AT and slots[s] >= 0 and (waiting < 0 or slots[s] < waiting):
			waiting = slots[s]
	if waiting >= 0:
		return waiting
	for i in game.board.bottles.size():
		if i not in slots and not (game.board.filled >> i) & 1:
			return i
	return -1


## Just past the board edge the arrow in cell i points to.
func _exit_point(i: int) -> Vector2:
	var step: Vector2i = Board.STEPS[game.board.dir_at(i)]
	var at: Vector2i = game.board.pos(i)
	var cells := 0
	while game.board.inside(at):
		at += step
		cells += 1
	return cell_rect(i).get_center() + Vector2(step) * (cells - 0.2) * cell_size()


# --- drawing ---

func _draw() -> void:
	var size := get_viewport_rect().size
	_draw_board_panel()
	_text("Level %d" % (level_index + 1), Vector2(0, 130), size.x, 72)
	_text(message, Vector2(0, 220), size.x, 44)
	_draw_button(undo_rect(), "Undo (%d)" % game.undos_left, game.can_undo())
	_draw_button(restart_rect(), "Restart", true)
	if show_counter:
		var alarm: bool = why.get("code", "") == "unused_fusion"
		_text("Fusions left: %d  (use them all)" % game.board.fusions_left(), Vector2(0, 375), size.x, 40)
		if alarm:
			draw_rect(Rect2(size.x / 2.0 - 330.0, 328, 660, 62), WARNING, false, 8.0)
	for i in game.board.cells.size():
		_draw_cell(i)
	_draw_bump()
	_draw_preview()
	for s in slots.size():
		if swaps.has(s):
			_draw_swap(s)
		elif slots[s] >= 0:
			_draw_bottle(slot_rect(s), game.board.bottles[slots[s]])
	for s in swaps:
		_draw_arrival(s)  # in front of the bottles it passes
	for s in swaps:
		_draw_pour(s)  # on top of everything
	_draw_loss()
	_draw_tutorial()
	if dragging:
		_draw_mini(finger, cell_size() * 1.1, COLORS[game.board.color_at(press_cell)], game.board.dir_at(press_cell))


func _draw_tutorial() -> void:
	var demo := tutorial()
	if demo.is_empty():
		return
	if demo.has("drag"):
		var from := cell_rect(demo["drag"][0]).get_center()
		var to := cell_rect(demo["drag"][1]).get_center()
		var t := fmod(demo_time, 2.4)
		var at := from.lerp(to, smoothstep(0.6, 1.6, t))
		if t > 0.5 and t < 1.7:  # a see-through copy travels with the finger
			var cell: int = demo["drag"][0]
			_draw_mini(at, cell_size(), Color(COLORS[game.board.color_at(cell)], 0.75), game.board.dir_at(cell))
		if t > 1.6:
			_draw_ripple(to, (t - 1.6) / 0.5)
		_draw_hand(at, t > 0.4 and t < 1.6)
		return
	# One beat per tap: travel there, then press. Potions stay lit, as real picks do.
	var points: Array = demo["tap"]
	var t := fmod(demo_time, points.size() * BEAT + 0.6)
	var k := mini(int(t / BEAT), points.size() - 1)
	var local := t - k * BEAT
	var at: Vector2 = points[k]
	if k > 0:
		at = (points[k - 1] as Vector2).lerp(at, smoothstep(0.0, 0.4, local))
	for j in points.size() - 1:
		if t > j * BEAT + 0.5:
			var side := cell_size() - 16.0
			var lit := Rect2((points[j] as Vector2) - Vector2(side, side) / 2.0, Vector2(side, side))
			draw_rect(lit, Color(1, 1, 1, 0.18))
			draw_rect(lit, Color.WHITE, false, 12.0)
	_draw_ripple(points[k], (local - 0.45) / 0.4)
	_draw_hand(at, local > 0.45 and local < 0.75)


## A ring spreading from a tap; `age` runs 0 to 1.
func _draw_ripple(at: Vector2, age: float) -> void:
	if age > 0.0 and age < 1.0:
		draw_arc(at, 30.0 + 90.0 * age, 0.0, TAU, 48, Color(1, 1, 1, 1.0 - age), 12.0)


## A pointing hand whose fingertip is at `tip`.
func _draw_hand(tip: Vector2, down: bool) -> void:
	draw_set_transform(tip, -0.5, Vector2.ONE * (0.88 if down else 1.05))
	for pass_data in [[Color("1d2233"), 12.0], [Color.WHITE, 0.0]]:
		var color: Color = pass_data[0]
		var grow: float = pass_data[1]
		for part in [[Vector2(0, 28), Vector2(0, 130), 28.0], [Vector2(38, 112), Vector2(38, 140), 24.0],
				[Vector2(74, 124), Vector2(74, 148), 22.0], [Vector2(-50, 122), Vector2(-14, 168), 22.0],
				[Vector2(12, 160), Vector2(52, 168), 46.0]]:
			var radius: float = part[2] + grow
			draw_circle(part[0], radius, color)
			draw_circle(part[1], radius, color)
			draw_line(part[0], part[1], color, radius * 2.0)
	draw_set_transform(Vector2.ZERO)


## The blocked potion lunges the way it wants to go and shakes; what's in the way flashes.
func _draw_bump() -> void:
	if bump.is_empty():
		return
	var cell: int = bump["cell"]
	var time: float = bump["time"]
	var flash := 0.55 - 0.45 * cos(time * TAU / 0.35)  # two pulses, peaking on impact
	var in_the_way := cell_rect(bump["blocker"]).grow(-8.0)
	draw_rect(in_the_way, Color(WARNING, 0.55 * flash))
	draw_rect(in_the_way, Color(WARNING, flash), false, 14.0)
	var forward := Vector2(Board.STEPS[game.board.dir_at(cell)])
	var lunge := sin(PI * minf(time / 0.3, 1.0)) * 0.3
	var shake := sin(time * 60.0) * 0.07 * maxf(0.0, 1.0 - time / 0.5) if time > 0.15 else 0.0
	var offset := (forward * lunge + forward.orthogonal() * shake) * cell_size()
	_draw_mini(cell_rect(cell).get_center() + offset, cell_size(),
			COLORS[game.board.color_at(cell)], game.board.dir_at(cell))
	# The flash stays visible on top of the potion in the way.
	draw_rect(in_the_way, Color(WARNING, 0.35 * flash))


func _draw_button(rect: Rect2, label: String, enabled: bool) -> void:
	draw_rect(rect, Color("39425f") if enabled else Color("262c40"))
	draw_string(ThemeDB.fallback_font, rect.position + Vector2(0, 66), label, HORIZONTAL_ALIGNMENT_CENTER,
			rect.size.x, 42, Color.WHITE if enabled else Color("6b7390"))


## Outlines whatever the loss message is talking about.
func _draw_loss() -> void:
	if why.get("code", "") == "blocked_pair":
		for i: int in why["cells"]:
			draw_rect(cell_rect(i).grow(-8.0), WARNING, false, 14.0)
	elif why.get("code", "") in ["color_short", "any_short"]:
		var shown := false
		for s in slots.size():
			if slots[s] >= 0 and game.board.bottles[slots[s]].x == why.get("color", Board.BLANK):
				draw_rect(slot_rect(s).grow(14.0), WARNING, false, 12.0)
				shown = true
		if not shown:  # the bottle that falls short is still the next one
			var edge := get_viewport_rect().size.x
			var slot := slot_rect(0)
			draw_rect(Rect2(edge - 165.0, slot.position.y, 180.0, slot.size.y + 25.0), WARNING, false, 12.0)


func _draw_cell(i: int) -> void:
	var rect := cell_rect(i).grow(-8.0)
	draw_rect(rect, Color(1, 1, 1, 0.08))
	if game.board.cells[i] == Board.EMPTY:
		return
	if i in selected:
		draw_rect(rect, Color(1, 1, 1, 0.18))
		draw_rect(rect, Color.WHITE, false, 12.0)
	if dragging and i == press_cell:
		return  # it is under the finger
	if not bump.is_empty() and i == bump["cell"]:
		return  # drawn on the move, above the other cells
	if dragging and game.board.can_fuse(press_cell, i):
		draw_rect(rect, Color("7ee787"), false, 14.0)
	var size := cell_size()
	if i == pop_cell:
		size *= 1.0 + 0.25 * sin(PI * pop_time / POP_TIME)
	_draw_mini(rect.get_center(), size, COLORS[game.board.color_at(i)], game.board.dir_at(i))


## A little potion bottle with its escape direction on the front.
func _draw_mini(center: Vector2, size: float, color: Color, dir: int, tilt := 0.0) -> void:
	var height := size * 0.96
	var width := height * POTION.get_width() / POTION.get_height()
	var box := Rect2(-width / 2.0, -height / 2.0, width, height)
	draw_set_transform(center, tilt)
	draw_texture_rect(POTION, box, false, Color(1, 1, 1, color.a))
	# Over the glass but inside its outline, so the color stays strong.
	_draw_liquid(POTION_LIQUID, box, 0.86, Color(color, color.a * 0.85))
	# The arrow sits on the belly and turns with the bottle.
	var side := width * 0.56
	var turn := Vector2.UP.angle_to(Vector2(Board.STEPS[dir]))
	draw_set_transform(center + Vector2(0, height * 0.17).rotated(tilt), tilt + turn)
	draw_texture_rect(ARROW, Rect2(-side / 2.0, -side / 2.0, side, side), false, Color(1, 1, 1, color.a))
	draw_set_transform(Vector2.ZERO)


## Draws the lower part (`level` 0 to 1) of a bottle's inside, tinted.
func _draw_liquid(mask: Texture2D, box: Rect2, level: float, color: Color) -> void:
	if level <= 0.0:
		return
	if not _liquid_bounds.has(mask):
		_liquid_bounds[mask] = mask.get_image().get_used_rect()
	var used: Rect2i = _liquid_bounds[mask]
	var rows := used.size.y * minf(level, 1.0)
	var source := Rect2(0, used.end.y - rows, mask.get_width(), rows)
	var scale := box.size / mask.get_size()
	draw_texture_rect_region(mask, Rect2(box.position + source.position * scale, source.size * scale), source, color)


## The mini bottles on their way into slot s, and the stream while they pour.
func _draw_pour(s: int) -> void:
	var swap: Dictionary = swaps[s]
	var time: float = swap["time"]
	if time >= POUR_AT + FILL_TIME:
		return
	var rect := slot_rect(s)
	var mouth := Vector2(rect.get_center().x, _bottle_box(rect, swap["info"].y).position.y)
	var count: int = swap["minis"].size()
	var size := cell_size() * (0.8 if count == 1 else 0.6)
	for n in count:
		var potion: Dictionary = swap["minis"][n]
		# The neck tip of the tilted mini sits just above the big bottle's mouth.
		# A batch fans out around the mouth so every potion can be seen.
		var lean := POUR_TILT if count == 1 else wrapf(lerpf(POUR_TILT, TAU - POUR_TILT, n / (count - 1.0)), -PI, PI)
		var tip := mouth + Vector2((n - (count - 1) / 2.0) * 40.0, -30.0)
		var pouring_from := tip - Vector2(0, -0.45 * size).rotated(lean)
		var at: Vector2 = potion["from"]
		var width := cell_size()
		var tilt := 0.0
		if time < EXIT_TIME:
			at = at.lerp(potion["exit"], time / EXIT_TIME)
		elif time < POUR_AT:
			var t := smoothstep(0.0, 1.0, (time - EXIT_TIME) / FLY_TIME)
			var exit: Vector2 = potion["exit"]
			at = exit.lerp(pouring_from, t)
			width = lerpf(cell_size(), size, t)
			tilt = lean * t
		else:
			at = pouring_from
			width = size
			tilt = lean
			draw_line(tip, mouth + Vector2(0, 70.0), swap["liquid"], 16.0)
		_draw_mini(at, width, swap["liquid"], potion["dir"], tilt)


## The filled bottle: it fills, holds with its tick, then drops off the screen.
func _draw_swap(s: int) -> void:
	var swap: Dictionary = swaps[s]
	var time: float = swap["time"]
	if time >= SLIDE_AT + MOVE_TIME:
		return
	var rect := slot_rect(s)
	var below := get_viewport_rect().size.y - rect.position.y  # just off the screen
	var out := clampf((time - SLIDE_AT) / MOVE_TIME, 0.0, 1.0)
	rect.position.y += below * out * out
	_draw_bottle(rect, swap["info"], clampf((time - POUR_AT) / FILL_TIME, 0.0, 1.0), swap["liquid"])


## The preview bottle on its way into slot s, clearing up as it arrives.
func _draw_arrival(s: int) -> void:
	var time: float = swaps[s]["time"]
	if time < SLIDE_AT or slots[s] < 0:
		return
	var t := smoothstep(0.0, 1.0, (time - SLIDE_AT) / SLIDE_TIME)
	var rect := slot_rect(s)
	rect.position.x = lerpf(preview_rect().position.x, rect.position.x, t)
	_draw_bottle(rect, game.board.bottles[slots[s]], 0.0, BLANK_COLOR, 1.0 - t)


func _draw_preview() -> void:
	var next := preview_bottle()
	if next < 0:
		return
	var rect := preview_rect()
	# A new one comes in from off screen while the previous one slides away.
	for s: int in swaps:
		var time: float = swaps[s]["time"]
		if time >= SLIDE_AT:
			rect.position.x += 260.0 * (1.0 - smoothstep(0.0, 1.0, (time - SLIDE_AT) / SLIDE_TIME))
			break
	_draw_bottle(rect, game.board.bottles[next], 0.0, BLANK_COLOR, 1.0)


## Where the glass goes inside a slot: standing on its label.
func _bottle_box(rect: Rect2, takes: int) -> Rect2:
	var size := BOTTLES[takes - 1].get_size() * (tallest_bottle() / BOTTLES[2].get_height())
	return Rect2(Vector2(rect.get_center().x - size.x / 2.0, rect.end.y - LABEL_HEIGHT + 16.0 - size.y), size)


## `level` is how full the bottle is, 0 to 1. The label says what goes in it. `frost` 1 is
## the bottle waiting in line: frosted, with its label wrapped round the glass.
func _draw_bottle(rect: Rect2, info: Vector2i, level := 0.0, liquid := BLANK_COLOR, frost := 0.0) -> void:
	var color := BLANK_COLOR if info.x == Board.BLANK else COLORS[info.x]
	var box := _bottle_box(rect, info.y)
	var kind := info.y - 1
	if frost < 1.0:
		draw_texture_rect(BOTTLES[kind], box, false)
	if frost > 0.0:
		draw_texture_rect(BOTTLE_FROSTED[kind], box, false, Color(1, 1, 1, frost))
	_draw_liquid(BOTTLE_LIQUIDS[kind], box, level, Color(liquid, 0.85))
	var center := rect.get_center().x
	if frost < 1.0:  # the flat label under an active bottle
		var label := Rect2(center - 90.0, rect.end.y - LABEL_HEIGHT + 22.0, 180.0, LABEL_HEIGHT)
		_draw_plate(label, Color(color.darkened(0.3), 1.0 - frost), Color(color.lightened(0.45), 1.0 - frost))
		_draw_label_text(label.get_center(), info, 1.0 - frost)
	if frost > 0.0:
		draw_texture_rect(BOTTLE_LABELS[kind], box, false, Color(color.darkened(0.2), frost))
		# A third of the bottle is off screen, so what the label says sits left of center.
		var middle := Vector2(center - (box.size.x / 2.0 - PREVIEW_INSET) / 2.0,
				box.position.y + box.size.y * (LABEL_MIDDLE[kind] + 0.01))
		_draw_label_text(middle, info, frost)
	if level >= 1.0:  # full: a tick on the glass
		var at := box.get_center() + Vector2(0, box.size.y * 0.12)
		var tick := PackedVector2Array([at + Vector2(-34, 0), at + Vector2(-8, 28), at + Vector2(38, -28)])
		draw_polyline(tick, Color("140f2e"), 22.0)
		draw_polyline(tick, Color.WHITE, 12.0)


## "ANY" or the mix recipe, above one dot per potion the bottle takes.
func _draw_label_text(middle: Vector2, info: Vector2i, alpha: float) -> void:
	var dots_at := middle
	if info.x == Board.BLANK:
		_text("ANY", middle + Vector2(-90.0, -6.0), 180.0, 40)
		dots_at.y += 24.0
	elif info.x >= 3:
		_draw_recipe(middle - Vector2(0, 20.0), info.x)
		dots_at.y += 26.0
	for n in info.y:
		var at := dots_at + Vector2((n - (info.y - 1) / 2.0) * 40.0, 0)
		draw_circle(at, 15.0, Color(Color("140f2e"), alpha))
		draw_circle(at, 11.0, Color(1, 1, 1, alpha))


func _draw_plate(rect: Rect2, fill: Color, edge: Color) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(5)
	style.set_corner_radius_all(22)
	draw_style_box(style, rect)


## A soft dark panel so the board stands out from the room behind it.
func _draw_board_panel() -> void:
	var board := Rect2(cell_rect(0).position, Vector2(game.board.width, game.board.height) * cell_size())
	_draw_plate(board.grow(14.0), Color(0.06, 0.05, 0.13, 0.7), Color(0.55, 0.45, 0.85, 0.45))


## The two colors that make a mixed one, as "dot + dot" on its bottle.
func _draw_recipe(center: Vector2, color: int) -> void:
	for a in 3:
		for b in range(a + 1, 3):
			if Board.mix(a, b) != color:
				continue
			for pair in [[a, -36.0], [b, 36.0]]:
				var at := center + Vector2(pair[1], 0)
				draw_circle(at, 20.0, Color.WHITE)
				draw_circle(at, 16.0, COLORS[pair[0]])
			draw_line(center + Vector2(-9, 0), center + Vector2(9, 0), Color.WHITE, 6.0)
			draw_line(center + Vector2(0, -9), center + Vector2(0, 9), Color.WHITE, 6.0)


func _text(text: String, at: Vector2, width: float, font_size: int) -> void:
	draw_multiline_string_outline(ThemeDB.fallback_font, at, text, HORIZONTAL_ALIGNMENT_CENTER, width, font_size,
			-1, 10, Color(0.05, 0.04, 0.1))
	draw_multiline_string(ThemeDB.fallback_font, at, text, HORIZONTAL_ALIGNMENT_CENTER, width, font_size)
