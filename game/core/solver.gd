extends RefCounted
## Depth-first search over every move, remembering positions already proven lost.

const Board := preload("res://core/board.gd")

var node_limit := 500000
var nodes := 0
var gave_up := false  # true = hit the limit, so "no solution" is not proven

var any_colors := {}  # filled by loss_reasons: colors an "any" bottle can take and still win
var _lost := {}
var _path: Array[Dictionary] = []


## Returns {"solvable": bool, "proven": bool, "moves": Array, "nodes": int}.
func solve(level: Dictionary) -> Dictionary:
	var board := Board.new()
	board.load_level(level)
	return solve_board(board)


## Same, from any position in play. The board passed in is not changed.
func solve_board(start: Board) -> Dictionary:
	var board: Board = start.copy()
	nodes = 0
	gave_up = false
	_lost.clear()
	_path.clear()
	var found := _search(board)
	return {"solvable": found, "proven": found or not gave_up, "moves": _path.duplicate(), "nodes": nodes}


## Why a position already proven unwinnable is lost, in terms a player can see:
##   "unused_fusion": bottles are full but arrows remain
##   "color_short":   no choice of fusions gives enough of a bottle color ("color")
##   "any_short":     no single color is left in the amount an "any" bottle takes
##   "blocked_pair":  potions ("cells") block each other and can never leave
##   "order":         none of the above; the bottle order can no longer be met
func explain(board: Board) -> Dictionary:
	if board.capacity_left() == 0 and board.arrow_count() > 0:
		return {"code": "unused_fusion"}
	var colors := _color_problem(board)
	if not colors.is_empty():
		return colors
	var stuck := _stuck_cells(board)
	if not stuck.is_empty():
		return {"code": "blocked_pair", "cells": stuck}
	return {"code": "order"}


## Counting only: tries every way to spend the remaining fusions on disjoint pairs and
## checks the resulting colors against the bottles. Empty if some way works.
func _color_problem(board: Board) -> Dictionary:
	var have := [0, 0, 0, 0, 0, 0]
	var pairs: Array = []
	for i in board.cells.size():
		if board.cells[i] == Board.EMPTY:
			continue
		have[board.color_at(i)] += 1
		for j in range(i + 1, board.cells.size()):
			if board.mixable(i, j):
				pairs.append([i, j, board.color_at(i), board.color_at(j)])
	var need := [0, 0, 0, 0, 0, 0]
	var any: Array[int] = []
	for i in board.bottles.size():
		if not (board.filled >> i) & 1:
			if board.bottles[i].x == Board.BLANK:
				any.append(board.bottles[i].y)
			else:
				need[board.bottles[i].x] += board.bottles[i].y
	var best := {"short": 1000, "color": -1, "works": false}
	_recipes(pairs, 0, {}, have, maxi(board.fusions_left(), 0), need, any, best)
	if best["works"]:
		return {}
	if best["color"] >= 0:
		return {"code": "color_short", "color": best["color"]}
	return {"code": "any_short"} if not any.is_empty() else {}


func _recipes(pairs: Array, start: int, used: Dictionary, counts: Array, spare: int,
		need: Array, any: Array[int], best: Dictionary) -> void:
	if best["works"]:
		return
	var short := 0
	var worst := -1
	var left := [0, 0, 0, 0, 0, 0]
	for color in 6:
		left[color] = counts[color] - need[color]
		if left[color] < 0:
			short -= left[color]
			if worst < 0 or left[color] < left[worst]:
				worst = color
	if short == 0 and spare == 0 and _fits(left, any, 0):
		best["works"] = true
		return
	if short < best["short"]:
		best["short"] = short
		best["color"] = worst
	if spare == 0:
		return
	for n in range(start, pairs.size()):
		var pair: Array = pairs[n]
		if used.has(pair[0]) or used.has(pair[1]):
			continue
		var next := counts.duplicate()
		next[pair[2]] -= 1
		next[pair[3]] -= 1
		next[Board.mix(pair[2], pair[3])] += 1
		var taken := used.duplicate()
		taken[pair[0]] = true
		taken[pair[1]] = true
		_recipes(pairs, n + 1, taken, next, spare - 1, need, any, best)


## Can each "any" bottle get one color in the amount it takes?
func _fits(left: Array, any: Array[int], index: int) -> bool:
	if index == any.size():
		return true
	for color in 6:
		if left[color] >= any[index]:
			left[color] -= any[index]
			var ok := _fits(left, any, index + 1)
			left[color] += any[index]
			if ok:
				return true
	return false


## Potions that can never leave: they can't be fused away, and their path holds a potion
## that can never leave either. Covers two facing potions and longer rings.
func _stuck_cells(board: Board) -> Array:
	var gone := {}  # cells that could still be emptied
	var changed := true
	while changed:
		changed = false
		for i in board.cells.size():
			if board.cells[i] == Board.EMPTY or gone.has(i):
				continue
			var can := false
			if board.fusions_left() > 0:
				for step in Board.STEPS:
					var p := board.pos(i) + step
					can = can or (board.inside(p) and board.mixable(i, p.y * board.width + p.x))
			if not can:
				can = true
				var at := board.pos(i) + Board.STEPS[board.dir_at(i)]
				while board.inside(at):
					var cell := at.y * board.width + at.x
					can = can and (board.cells[cell] == Board.EMPTY or gone.has(cell))
					at += Board.STEPS[board.dir_at(i)]
			if can:
				gone[i] = true
				changed = true
	var stuck := []
	for i in board.cells.size():
		if board.cells[i] != Board.EMPTY and not gone.has(i):
			stuck.append(i)
	return stuck


## Every way to step from a winnable position into a lost one, counted by the reason
## shown. Stops at the first vague one. Empty if there are too many positions to check.
func loss_reasons(start: Board, max_states := 4000, stop_at_vague := true) -> Dictionary:
	var reasons := {}
	var seen := {}
	var queue: Array[Board] = [start]
	while not queue.is_empty():
		var board: Board = queue.pop_back()
		for move in board.legal_moves():
			var next := board.copy() as Board
			next.apply(move)
			var key := [next.cells, next.filled]
			var into_any: bool = move.has("bottle") and board.bottles[move["bottle"]].x == Board.BLANK
			if seen.has(key) and not into_any:
				continue
			var new := not seen.has(key)
			seen[key] = true
			if seen.size() > max_states:
				return {}
			if solve_board(next)["solvable"]:
				if into_any:
					any_colors[board.color_at(move["cells"][0])] = true
				if new:
					queue.append(next)
			elif new:
				var code: String = explain(next)["code"]
				reasons[code] = reasons.get(code, 0) + 1
				if code == "order" and stop_at_vague:
					return reasons
	return reasons


func _search(board: Board) -> bool:
	if board.is_won():
		return true
	# Arrows only ever disappear, so too few for the bottles is a dead end.
	if board.arrow_count() < board.capacity_left():
		return false
	var key := [board.cells, board.filled]
	if _lost.has(key):
		return false
	if not _color_problem(board).is_empty():  # no fusions can give the colors needed
		_lost[key.duplicate(true)] = true
		return false
	nodes += 1
	if nodes > node_limit:
		gave_up = true
		return false
	var cells := board.cells.duplicate()
	var filled := board.filled
	for move in board.legal_moves():
		board.apply(move)
		_path.append(move)
		if _search(board):
			return true
		_path.pop_back()
		board.cells = cells.duplicate()
		board.filled = filled
	if not gave_up:
		_lost[[cells, filled]] = true
	return false
