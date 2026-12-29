extends Node2D
## Grey-box view and touch input. All rules live in core/.

const GameState := preload("res://core/game_state.gd")
const Board := preload("res://core/board.gd")
const Levels := preload("res://levels.gd")

const COLORS: Array[Color] = [
	Color("e5484d"), Color("3b82f6"), Color("f5c518"),  # red, blue, yellow
	Color("9b59d0"), Color("30a46c"), Color("f2802e"),  # purple, green, orange
]
const BLANK_COLOR := Color("8b93a7")

# A filled bottle: liquid rises, holds with a tick, leaves; then the next one arrives.
const FILL_TIME := 0.45
const HOLD_TIME := 0.35
const MOVE_TIME := 0.35
const SWAP_TIME := FILL_TIME + HOLD_TIME + MOVE_TIME * 2.0

var game := GameState.new()
var level_index := 0
var selected: Array[int] = []  # cells picked for the next pour
var slots: Array[int] = []  # queue index shown in each slot, -1 = empty
var message := ""
var swaps := {}  # slot -> {"info": filled bottle, "liquid": Color, "time": float}


func _ready() -> void:
	get_viewport().size_changed.connect(queue_redraw)
	load_level(0)


func load_level(index: int) -> void:
	level_index = index
	game.start(Levels.LEVELS[index])
	selected.clear()
	swaps.clear()
	slots.assign([-1, -1, -1])
	message = Levels.LEVELS[index]["hint"]
	_sync_slots()
	queue_redraw()


func _process(delta: float) -> void:
	if swaps.is_empty():
		return
	for s in swaps.keys():
		swaps[s]["time"] += delta
		if swaps[s]["time"] >= SWAP_TIME:
			swaps.erase(s)
	if swaps.is_empty() and game.board.is_won():
		message = "Level complete!\nTap to play again."
	queue_redraw()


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
	if event is InputEventScreenTouch and event.pressed:
		tap(event.position)


func tap(at: Vector2) -> void:
	if game.board.is_won():
		if swaps.is_empty():  # let the last bottle leave first
			load_level(level_index)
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
		return
	else:
		# One color per pour, and no bottle holds more than 3.
		if not selected.is_empty() and board.color_at(selected[0]) != board.color_at(i):
			selected.clear()
		if selected.size() < 3:
			selected.append(i)
	message = "" if selected.is_empty() else "Now tap a bottle."


func _tap_bottle(s: int) -> void:
	var bottle := slots[s]
	var info: Vector2i = game.board.bottles[bottle]
	if selected.is_empty():
		message = "Pick an arrow first."
	elif selected.size() != info.y:
		message = "This bottle takes exactly %d." % info.y
	else:
		var liquid := COLORS[game.board.color_at(selected[0])]
		if not game.play({"bottle": bottle, "cells": selected.duplicate()}):
			message = "That color doesn't go in this bottle."
			return
		swaps[s] = {"info": info, "liquid": liquid, "time": 0.0}
		selected.clear()
		_sync_slots()
		message = ""


# --- layout: everything is placed from the viewport size, so tall phones work ---

func cell_size() -> float:
	var size := get_viewport_rect().size
	return minf((size.x - 80.0) / game.board.width, size.y * 0.48 / game.board.height)


func cell_rect(i: int) -> Rect2:
	var side := cell_size()
	var origin := Vector2((get_viewport_rect().size.x - side * game.board.width) / 2.0, 330.0)
	return Rect2(origin + Vector2(game.board.pos(i)) * side, Vector2(side, side))


func slot_rect(s: int) -> Rect2:
	var size := get_viewport_rect().size
	return Rect2(size.x / 2.0 - 330.0 + s * 230.0, size.y - 470.0, 200.0, 300.0)


# --- drawing ---

func _draw() -> void:
	var size := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, size), Color("1d2233"))
	_text("Level %d" % (level_index + 1), Vector2(0, 130), size.x, 72)
	_text(message, Vector2(0, 220), size.x, 44)
	for i in game.board.cells.size():
		_draw_cell(i)
	_draw_next()
	for s in slots.size():
		if swaps.has(s):
			_draw_swap(s)
		elif slots[s] >= 0:
			_draw_bottle(slot_rect(s), game.board.bottles[slots[s]])


func _draw_cell(i: int) -> void:
	var rect := cell_rect(i).grow(-8.0)
	draw_rect(rect, Color("2a3148"))
	if game.board.cells[i] == Board.EMPTY:
		return
	draw_rect(rect.grow(-6.0), COLORS[game.board.color_at(i)])
	if i in selected:
		draw_rect(rect, Color.WHITE, false, 12.0)
	var forward := Vector2(Board.STEPS[game.board.dir_at(i)])
	var side := forward.orthogonal()
	var middle := rect.get_center()
	var reach := rect.size.x * 0.3
	draw_colored_polygon(PackedVector2Array([
		middle + forward * reach,
		middle - forward * reach * 0.6 + side * reach * 0.8,
		middle - forward * reach * 0.6 - side * reach * 0.8,
	]), Color.WHITE)


func _draw_swap(s: int) -> void:
	var swap: Dictionary = swaps[s]
	var time: float = swap["time"]
	var rect := slot_rect(s)
	var below := get_viewport_rect().size.y - rect.position.y  # just off the screen
	var leave_at := FILL_TIME + HOLD_TIME
	if time < leave_at + MOVE_TIME:
		var out := clampf((time - leave_at) / MOVE_TIME, 0.0, 1.0)
		rect.position.y += below * out * out
		_draw_bottle(rect, swap["info"], clampf(time / FILL_TIME, 0.0, 1.0), swap["liquid"])
	elif slots[s] >= 0:
		var left := 1.0 - clampf((time - leave_at - MOVE_TIME) / MOVE_TIME, 0.0, 1.0)
		rect.position.y += below * left * left
		_draw_bottle(rect, game.board.bottles[slots[s]])


## `level` is how full the bottle is, 0 to 1.
func _draw_bottle(rect: Rect2, info: Vector2i, level := 0.0, liquid := BLANK_COLOR) -> void:
	var color := BLANK_COLOR if info.x == Board.BLANK else COLORS[info.x]
	var neck := Rect2(rect.position.x + 60.0, rect.position.y, 80.0, 60.0)
	var body := Rect2(rect.position.x, rect.position.y + 60.0, rect.size.x, rect.size.y - 60.0)
	draw_rect(neck, color, false, 10.0)
	draw_rect(body, Color(color, 0.25))
	var height := body.size.y * level
	draw_rect(Rect2(body.position.x, body.end.y - height, body.size.x, height), liquid)
	draw_rect(body, color, false, 10.0)
	if level >= 1.0:  # full: a tick replaces the dots
		var middle := body.get_center()
		draw_polyline(PackedVector2Array([middle + Vector2(-50, 0), middle + Vector2(-12, 40),
				middle + Vector2(55, -40)]), Color.WHITE, 18.0)
		return
	if info.x == Board.BLANK:
		_text("ANY", Vector2(body.position.x, body.position.y + 80.0), body.size.x, 48)
	# One dot per arrow the bottle takes.
	for n in info.y:
		draw_circle(body.get_center() + Vector2((n - (info.y - 1) / 2.0) * 56.0, 50.0), 20.0, Color.WHITE)


func _draw_next() -> void:
	var board: Board = game.board
	for i in board.bottles.size():
		if i not in slots and not (board.filled >> i) & 1:
			var size := get_viewport_rect().size
			var info := board.bottles[i]
			var color_name: String = "any" if info.x == Board.BLANK \
					else ["red", "blue", "yellow", "purple", "green", "orange"][info.x]
			_text("Next bottle: %s, takes %d" % [color_name, info.y], Vector2(0, size.y - 100.0), size.x, 40)
			return


func _text(text: String, at: Vector2, width: float, font_size: int) -> void:
	draw_multiline_string(ThemeDB.fallback_font, at, text, HORIZONTAL_ALIGNMENT_CENTER, width, font_size)
