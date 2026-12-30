extends Node2D
## View and touch input. All rules live in core/. Art: ChatGPT, sliced by art_source/prepare.py.

const GameState := preload("res://core/game_state.gd")
const Board := preload("res://core/board.gd")
const Levels := preload("res://levels.gd")
const Solver := preload("res://core/solver.gd")
const Fx := preload("res://fx.gd")
const Sfx := preload("res://sfx.gd")
const FONT := preload("res://assets/fonts/Almendra-Bold.ttf")
const GOLD := Color("e9b95c")
const INK := Color("140f2e")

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
const BOTTLE_OPEN: Array[Texture2D] = [preload("res://assets/sprites/bottle_1_open.png"),
		preload("res://assets/sprites/bottle_2_open.png"), preload("res://assets/sprites/bottle_3_open.png")]
const BOTTLE_CORKS: Array[Texture2D] = [preload("res://assets/sprites/bottle_1_cork.png"),
		preload("res://assets/sprites/bottle_2_cork.png"), preload("res://assets/sprites/bottle_3_cork.png")]
const TALLEST := 478.0  # size 3: any taller and neighbouring bottles would touch
const LABEL_HEIGHT := 96.0
# The next bottle waits in the right corner, faded, with a third of it past the edge.
const PREVIEW_ALPHA := 0.55
const PREVIEW_TEXT_SCALE := 0.75  # so what the label says fits in its visible part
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
const FILL_TIME := 0.7
const HOLD_TIME := 0.7  # full: cork back in, glow, cork pops off
const CORK_BACK := 0.18  # after filling, the cork drops back into the neck
const POP_AT := 0.35  # after filling, it pops off with a burst of sparks
const MOVE_TIME := 0.35
const SWAP_TIME := POUR_AT + FILL_TIME + HOLD_TIME + MOVE_TIME * 2.0

var game := GameState.new()
var level_index := 0
var selected: Array[int] = []  # cells picked for the next pour
var slots: Array[int] = []  # queue index shown in each slot, -1 = empty
var message := ""
var why := {}  # Solver.explain() result while the level is lost
var press_cell := -1
var press_at := Vector2.ZERO
var finger := Vector2.ZERO
var pressing := false
var dragging := false
var pop_cell := -1  # freshly fused cell, for a short bounce
var pop_time := 0.0
var sounds := {}  # name -> AudioStreamPlayer
var popup := ""  # "won" or "lost" once a level ends
var popup_time := 0.0  # starts below zero, so the last move is seen first
var _liquid_bounds := {}  # mask texture -> the rows and columns it covers
var demo_time := 0.0
var bump := {}  # a tapped blocked potion: {"cell", "blocker", "time"}
var swaps := {}  # slot -> {"info": filled bottle, "liquid": Color, "minis": Array, "time": float}


func _ready() -> void:
	get_viewport().size_changed.connect(queue_redraw)
	for sound in [["pour", Sfx.pour(), -4.0], ["pop", Sfx.pop(), -2.0], ["chime", Sfx.chime(), -6.0], ["fuse", Sfx.fuse(), -4.0]]:
		var player := AudioStreamPlayer.new()
		player.stream = sound[1]
		player.volume_db = sound[2]
		player.max_polyphony = 3  # several bottles can be filling at once
		add_child(player)
		sounds[sound[0]] = player
	load_level(0)


func load_level(index: int) -> void:
	level_index = index
	game.start(Levels.LEVELS[index])
	selected.clear()
	_cancel_pours()
	why = {}
	pressing = false
	dragging = false
	pop_cell = -1
	demo_time = 0.0
	bump = {}
	popup = ""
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
	if popup != "":
		popup_time += delta
		queue_redraw()
	if pop_cell >= 0:
		pop_time += delta
		if pop_time >= POP_TIME:
			pop_cell = -1
		queue_redraw()
	if swaps.is_empty():
		return
	for s in swaps.keys():
		var before: float = swaps[s]["time"]
		swaps[s]["time"] += delta
		_play_due(before, swaps[s]["time"])
		if swaps[s]["time"] >= SWAP_TIME:
			swaps.erase(s)
	if swaps.is_empty():
		_check_end()
	queue_redraw()


## Plays the sounds whose moment in the pour was passed between `before` and `now`.
func _play_due(before: float, now: float) -> void:
	for cue in [["pour", POUR_AT], ["chime", POUR_AT + FILL_TIME], ["pop", POUR_AT + FILL_TIME + POP_AT]]:
		if before < cue[1] and now >= cue[1]:
			sounds[cue[0]].play()


## Drops any pour in progress, with its sound.
func _cancel_pours() -> void:
	swaps.clear()
	for player: AudioStreamPlayer in sounds.values():
		player.stop()


func _check_end(pause := 0.15) -> void:
	if popup != "" or not (game.board.is_won() or game.lost):
		return
	popup = "won" if game.board.is_won() else "lost"
	popup_time = -pause
	message = ""
	why = {} if popup == "won" else game.loss
	queue_redraw()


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
			return "Potions were left over: more of them\nhad to be fused."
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
	sounds["fuse"].play()
	if swaps.is_empty():
		_check_end(0.7)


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
	_cancel_pours()
	selected.clear()
	why = {}
	popup = ""
	pop_cell = -1
	bump = {}
	_sync_slots()
	message = "Move undone."


func tap(at: Vector2) -> void:
	if popup != "":
		_tap_popup(at)
		queue_redraw()
		return
	if restart_rect().has_point(at):
		load_level(level_index)
		return
	if undo_rect().has_point(at):
		undo()
		queue_redraw()
		return
	if game.lost or game.board.is_won():
		return  # the popup is on its way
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


## Height of the size 3 bottle: as tall as fits between the board and its label.
func tallest_bottle() -> float:
	var board_bottom := cell_rect(0).position.y + game.board.height * cell_size() + 14.0
	var bottle_bottom := get_viewport_rect().size.y - 250.0
	return minf(TALLEST, bottle_bottom - board_bottom - 4.0)


## A queue bottle and the label under it; also its tap area.
func slot_rect(s: int) -> Rect2:
	var size := get_viewport_rect().size
	var height := maxf(400.0, tallest_bottle() + LABEL_HEIGHT - 16.0)
	return Rect2(size.x / 2.0 - 345.0 + s * 230.0, size.y - 170.0 - height, 230.0, height)


func undo_rect() -> Rect2:
	return Rect2(36.0, 45.0, 130.0, 130.0)


func restart_rect() -> Rect2:
	return Rect2(get_viewport_rect().size.x - 166.0, 45.0, 130.0, 130.0)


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


## Where a waiting bottle of that size stands: two thirds of its width on screen.
func preview_rect(takes := 2) -> Rect2:
	var rect := slot_rect(0)
	var width := _bottle_box(rect, takes).size.x
	rect.position.x = get_viewport_rect().size.x - width / 6.0 - rect.size.x / 2.0
	return rect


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
	_draw_undo_button()
	_draw_restart_button()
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
	_draw_popup()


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


## A round brass-rimmed button for the icon drawn on top of it.
func _draw_medallion(rect: Rect2, fill: Color, rim: Color) -> void:
	var center := rect.get_center()
	var radius := rect.size.x / 2.0
	draw_circle(center + Vector2(0, 7), radius, Color(0, 0, 0, 0.4))
	draw_circle(center, radius, INK)
	draw_circle(center, radius - 5.0, rim)
	draw_circle(center, radius - 13.0, fill.darkened(0.25))
	draw_circle(center - Vector2(0, 4), radius - 20.0, fill)
	draw_arc(center, radius - 24.0, PI * 1.15, PI * 1.85, 24, Color(1, 1, 1, 0.3), 5.0, true)


## A thick curved arrow from angle `from` to angle `to`, head at the `to` end.
func _draw_curved_arrow(center: Vector2, radius: float, from: float, to: float, color: Color, width: float) -> void:
	var way := signf(to - from)
	draw_arc(center, radius, from, to - way * 0.25, 32, color, width, true)
	var end := center + Vector2.from_angle(to - way * 0.25) * radius
	var ahead := Vector2.from_angle(to - way * 0.25 + way * PI / 2.0)
	var side := ahead.orthogonal()
	draw_colored_polygon(PackedVector2Array([end + ahead * width * 1.9, end + side * width * 1.35,
			end - side * width * 1.35]), color)


func _draw_undo_button() -> void:
	var rect := undo_rect()
	var live := game.can_undo() and popup == ""
	_draw_medallion(rect, Color("5b3f96") if live else Color("34304a"), GOLD if live else Color("6f6682"))
	var tint := Color("fff3d6") if live else Color("8a829c")
	# A hooked arrow that turns back to the left.
	var center := rect.get_center() + Vector2(4, 6)
	_draw_curved_arrow(center, 29.0, PI * 0.75, -PI * 0.55, tint, 13.0)
	var badge := rect.get_center() + Vector2(46, 46)
	draw_circle(badge, 27.0, INK)
	draw_circle(badge, 22.0, GOLD if live else Color("6f6682"))
	_text(str(game.undos_left), badge + Vector2(-30, 12), 60.0, 36, 1.0, INK, 0)


func _draw_restart_button() -> void:
	var rect := restart_rect()
	_draw_medallion(rect, Color("1f7a74"), GOLD)
	# Two arrows chasing each other round.
	for turn in 2:
		_draw_curved_arrow(rect.get_center() - Vector2(0, 3), 29.0, PI * turn + 0.45, PI * turn + PI * 1.0,
				Color("fff3d6"), 12.0)


# --- the end-of-level popup ---

func popup_panel() -> Rect2:
	var size := get_viewport_rect().size
	return Rect2(size.x / 2.0 - 440.0, size.y / 2.0 - 430.0, 880.0, 860.0)


func popup_button() -> Rect2:
	var panel := popup_panel()
	return Rect2(panel.get_center().x - 270.0, panel.end.y - 270.0, 540.0, 140.0)


## Undo is offered only when the loss was announced on the move that caused it.
func popup_undo_rect() -> Rect2:
	if popup != "lost" or game.told_late or not game.can_undo():
		return Rect2()
	var button := popup_button()
	return Rect2(button.position.x + 80.0, button.end.y + 24.0, 380.0, 84.0)


func popup_title() -> String:
	return "Level Complete!" if popup == "won" else "Potion Spoiled!"


func popup_text() -> String:
	if popup == "lost":
		return _reason()
	return "Every bottle is filled." if level_index + 1 < Levels.LEVELS.size() else "You brewed every potion!"


func _popup_button_label() -> String:
	if popup == "lost":
		return "Try Again"
	return "Next Level" if level_index + 1 < Levels.LEVELS.size() else "Play Again"


func _tap_popup(at: Vector2) -> void:
	if popup_time < 0.25:
		return  # not there yet; a hurried tap shouldn't skip it
	if popup_button().has_point(at):
		load_level(level_index if popup == "lost" else (level_index + 1) % Levels.LEVELS.size())
	elif popup_undo_rect().has_point(at):
		undo()


func _draw_popup() -> void:
	if popup == "" or popup_time < 0.0:
		return
	var won := popup == "won"
	var shown := clampf(popup_time / 0.3, 0.0, 1.0)
	draw_rect(Rect2(Vector2.ZERO, get_viewport_rect().size), Color(0.03, 0.02, 0.08, 0.7 * shown))
	# Rises into place with a small overshoot.
	var drop := (1.0 - shown) * (1.0 - shown * 2.0) * 120.0
	draw_set_transform(Vector2(0, drop))
	var panel := popup_panel()
	var middle := panel.get_center().x
	var accent := GOLD if won else Color("e07a7a")
	_draw_plate(panel.grow(12.0), INK, INK)
	_draw_plate(panel, Color("2a1c52"), accent)
	_draw_plate(panel.grow(-18.0), Color("33215f"), Color(accent, 0.45))
	draw_set_transform(Vector2.ZERO)
	var crest := Vector2(middle, panel.position.y + 210.0 + drop)
	Fx.glow(self, Rect2(crest - Vector2(230, 200), Vector2(460, 400)), Color(accent, 0.55 * shown))
	if won:  # three potions, the middle one raised
		for k in 3:
			var at := crest + Vector2((k - 1) * 170.0, 0.0 if k == 1 else 40.0)
			_draw_mini(at, 210.0 if k == 1 else 170.0, COLORS[k], Board.STEPS.find(Vector2i.UP), (k - 1) * 0.25)
		Fx.sparks(self, crest, 380.0, GOLD, fmod(popup_time, 1.6) / 1.2)
	else:  # one potion, gone grey and toppled
		_draw_mini(crest + Vector2(0, 10), 230.0, Color("5d5a6e"), Board.STEPS.find(Vector2i.UP), 1.9)
	_text(popup_title(), Vector2(panel.position.x, panel.position.y + 440.0 + drop), panel.size.x, 88, 1.0,
			accent.lightened(0.25))
	_text(popup_text(), Vector2(panel.position.x + 60.0, panel.position.y + 525.0 + drop), panel.size.x - 120.0, 44)
	var button := popup_button()
	button.position.y += drop
	_draw_plate(Rect2(button.position + Vector2(0, 8), button.size), Color(0, 0, 0, 0.4), Color(0, 0, 0, 0.0))
	_draw_plate(button, Color("2f9e62") if won else Color("b4552d"), GOLD)
	_text(_popup_button_label(), button.position + Vector2(0, 90), button.size.x, 60)
	var second := popup_undo_rect()
	if second.has_area():
		second.position.y += drop
		_draw_plate(second, Color("3a2d66"), Color(GOLD, 0.6))
		_text("Undo last move (%d)" % game.undos_left, second.position + Vector2(0, 55), second.size.x, 36)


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
			var takes: int = game.board.bottles[maxi(preview_bottle(), 0)].y
			var box := _bottle_box(preview_rect(takes), takes)
			draw_rect(Rect2(box.position.x - 14.0, box.position.y - 10.0, edge - box.position.x + 30.0,
					box.size.y + LABEL_HEIGHT + 24.0), WARNING, false, 12.0)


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
			var box := _bottle_box(rect, swap["info"].y)
			var into := Vector2(mouth.x, Fx.surface_y(BOTTLE_LIQUIDS[swap["info"].y - 1], box, _fill_level(time)))
			draw_line(tip, mouth + Vector2(0, 20.0), swap["liquid"], 16.0)
			draw_line(mouth + Vector2(0, 20.0), into, Color(swap["liquid"], 0.8), 10.0)
		_draw_mini(at, width, swap["liquid"], potion["dir"], tilt)


func _fill_level(time: float) -> float:
	return smoothstep(0.0, 1.0, (time - POUR_AT) / FILL_TIME)


## Where the cork is during a pour: {} while it sits in the neck. "at" is in bottle sizes.
func _cork_at(time: float) -> Dictionary:
	var since_full := time - POUR_AT - FILL_TIME
	var aside := Vector2(0.4, -0.08)  # lifted beside the mouth while pouring
	if time < EXIT_TIME:
		return {}
	if since_full < 0.0:
		var t := smoothstep(0.0, 1.0, (time - EXIT_TIME) / FLY_TIME)
		return {"at": aside * t, "angle": 0.45 * t, "alpha": 1.0}
	if since_full < CORK_BACK:
		var t := pow(since_full / CORK_BACK, 2.0)
		return {"at": aside * (1.0 - t), "angle": 0.45 * (1.0 - t), "alpha": 1.0}
	if since_full < POP_AT:
		return {}
	var t := (since_full - POP_AT) / 0.6
	var up := 1.0 - pow(1.0 - minf(t, 1.0), 3.0)
	return {"at": Vector2(0.3 * t, -0.3 * up), "angle": 3.5 * up, "alpha": clampf(2.0 - t * 2.0, 0.0, 1.0)}


## The filled bottle: it fills, glows, pops its cork and drops off the screen.
func _draw_swap(s: int) -> void:
	var swap: Dictionary = swaps[s]
	var time: float = swap["time"]
	var rect := slot_rect(s)
	var takes: int = swap["info"].y
	var home := _bottle_box(rect, takes)
	var since_full := time - POUR_AT - FILL_TIME
	var mouth := Vector2(home.get_center().x, home.position.y + home.size.y * 0.06)
	if time < SLIDE_AT + MOVE_TIME:
		if since_full > 0.0 and time < SLIDE_AT:
			var light := sin(PI * clampf(since_full / HOLD_TIME, 0.0, 1.0))
			Fx.glow(self, home.grow(home.size.x * 0.55), Color(swap["liquid"].lightened(0.35), light))
		var out := clampf((time - SLIDE_AT) / MOVE_TIME, 0.0, 1.0)
		var below := get_viewport_rect().size.y - rect.position.y  # just off the screen
		rect.position.y += below * out * out - 30.0 * sin(PI * minf(out * 3.0, 1.0))  # a hop, then down
		_draw_bottle(rect, swap["info"], _fill_level(time), swap["liquid"], 0.0, _cork_at(time), time)
	elif since_full >= POP_AT:
		_draw_cork(home, takes, _cork_at(time))  # the cork is still in the air
	Fx.sparks(self, mouth, home.size.x * 1.1, swap["liquid"], (since_full - POP_AT) / 0.55)


func _draw_cork(box: Rect2, takes: int, cork: Dictionary) -> void:
	if cork["alpha"] <= 0.0:
		return
	var pivot := Vector2(box.get_center().x, box.position.y + box.size.y * 0.07)
	draw_set_transform(pivot + cork["at"] * box.size, cork["angle"])
	draw_texture_rect(BOTTLE_CORKS[takes - 1], Rect2(box.position - pivot, box.size), false,
			Color(1, 1, 1, cork["alpha"]))
	draw_set_transform(Vector2.ZERO)


## The preview bottle on its way into slot s.
func _draw_arrival(s: int) -> void:
	var time: float = swaps[s]["time"]
	if time < SLIDE_AT or slots[s] < 0:
		return
	var t := smoothstep(0.0, 1.0, (time - SLIDE_AT) / SLIDE_TIME)
	var info: Vector2i = game.board.bottles[slots[s]]
	var rect := slot_rect(s)
	rect.position.x = lerpf(preview_rect(info.y).position.x, rect.position.x, t)
	_draw_bottle(rect, info, 0.0, BLANK_COLOR, 1.0 - t)


func _draw_preview() -> void:
	var next := preview_bottle()
	if next < 0:
		return
	var info: Vector2i = game.board.bottles[next]
	var rect := preview_rect(info.y)
	# A new one comes in from off screen while the previous one slides away.
	for s: int in swaps:
		var time: float = swaps[s]["time"]
		if time >= SLIDE_AT:
			rect.position.x += 240.0 * (1.0 - smoothstep(0.0, 1.0, (time - SLIDE_AT) / SLIDE_TIME))
			break
	_draw_bottle(rect, info, 0.0, BLANK_COLOR, 1.0)


## Where the glass goes inside a slot: standing on its label.
func _bottle_box(rect: Rect2, takes: int) -> Rect2:
	var size := BOTTLES[takes - 1].get_size() * (tallest_bottle() / BOTTLES[2].get_height())
	return Rect2(Vector2(rect.get_center().x - size.x / 2.0, rect.end.y - LABEL_HEIGHT + 16.0 - size.y), size)


## `level` is how full the bottle is, 0 to 1. The label says what goes in it. `waiting` 1
## is the bottle in the corner: faded, with a label as wide as the glass so that the
## screen edge cuts both in the same place.
func _draw_bottle(rect: Rect2, info: Vector2i, level := 0.0, liquid := BLANK_COLOR, waiting := 0.0,
		cork := {}, time := 0.0) -> void:
	var color := BLANK_COLOR if info.x == Board.BLANK else COLORS[info.x]
	var box := _bottle_box(rect, info.y)
	var alpha := lerpf(1.0, PREVIEW_ALPHA, waiting)
	var glass := BOTTLES if cork.is_empty() else BOTTLE_OPEN
	draw_texture_rect(glass[info.y - 1], box, false, Color(1, 1, 1, alpha))
	if level > 0.0:
		var mask := BOTTLE_LIQUIDS[info.y - 1]
		Fx.liquid(self, mask, box, level, Color(liquid, 0.85 * alpha), time)
		Fx.bubbles(self, mask, box, level, time, clampf((POUR_AT + FILL_TIME + HOLD_TIME - time) * 3.0, 0.0, 1.0))
	if not cork.is_empty():
		_draw_cork(box, info.y, cork)
	var width := lerpf(180.0, box.size.x, waiting)
	var label := Rect2(rect.get_center().x - width / 2.0, rect.end.y - LABEL_HEIGHT + 22.0, width, LABEL_HEIGHT)
	_draw_plate(label, Color(color.darkened(0.3), alpha), Color(color.lightened(0.45), alpha))
	# The words and dots move into the part of a waiting label that is on screen.
	var middle := label.get_center() - Vector2(box.size.x / 6.0 * waiting, 0)
	var shrink := lerpf(1.0, PREVIEW_TEXT_SCALE, waiting)
	draw_set_transform(middle, 0.0, Vector2(shrink, shrink))
	var dots_at := Vector2.ZERO
	if info.x == Board.BLANK:
		_text("ANY", Vector2(-90.0, -6.0), 180.0, 40, alpha)
		dots_at.y += 24.0
	elif info.x >= 3:
		_draw_recipe(Vector2(0, -20.0), info.x, alpha)
		dots_at.y += 26.0
	# One dot per potion the bottle takes.
	for n in info.y:
		var at := dots_at + Vector2((n - (info.y - 1) / 2.0) * 40.0, 0)
		draw_circle(at, 15.0, Color(Color("140f2e"), alpha))
		draw_circle(at, 11.0, Color(1, 1, 1, alpha))
	draw_set_transform(Vector2.ZERO)
	if level >= 1.0:  # full: a tick on the glass
		var at := box.get_center() + Vector2(0, box.size.y * 0.12)
		var tick := PackedVector2Array([at + Vector2(-34, 0), at + Vector2(-8, 28), at + Vector2(38, -28)])
		draw_polyline(tick, Color("140f2e"), 22.0)
		draw_polyline(tick, Color.WHITE, 12.0)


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
func _draw_recipe(center: Vector2, color: int, alpha := 1.0) -> void:
	for a in 3:
		for b in range(a + 1, 3):
			if Board.mix(a, b) != color:
				continue
			for pair in [[a, -36.0], [b, 36.0]]:
				var at := center + Vector2(pair[1], 0)
				draw_circle(at, 20.0, Color(1, 1, 1, alpha))
				draw_circle(at, 16.0, Color(COLORS[pair[0]], alpha))
			draw_line(center + Vector2(-9, 0), center + Vector2(9, 0), Color(1, 1, 1, alpha), 6.0)
			draw_line(center + Vector2(0, -9), center + Vector2(0, 9), Color(1, 1, 1, alpha), 6.0)


func _text(text: String, at: Vector2, width: float, font_size: int, alpha := 1.0, color := Color.WHITE,
		outline := 10) -> void:
	if outline > 0:
		draw_multiline_string_outline(FONT, at, text, HORIZONTAL_ALIGNMENT_CENTER, width, font_size,
				-1, outline, Color(0.05, 0.04, 0.1, alpha))
	draw_multiline_string(FONT, at, text, HORIZONTAL_ALIGNMENT_CENTER, width, font_size,
			-1, Color(color, alpha))
