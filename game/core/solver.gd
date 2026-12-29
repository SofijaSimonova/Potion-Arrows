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
##   "color_short":   not enough arrows left for a bottle color ("color")
##   "blocked_pair":  two arrows ("cells") point at each other and can never leave
##   "order":         none of the above; the bottle order can no longer be met
func explain(board: Board) -> Dictionary:
	if board.capacity_left() == 0 and board.arrow_count() > 0:
		return {"code": "unused_fusion"}
	var have := [0, 0, 0, 0, 0, 0]
	var need := [0, 0, 0, 0, 0, 0]
	for i in board.cells.size():
		if board.cells[i] != Board.EMPTY:
			have[board.color_at(i)] += 1
	for i in board.bottles.size():
		if not (board.filled >> i) & 1 and board.bottles[i].x != Board.BLANK:
			need[board.bottles[i].x] += board.bottles[i].y
	for color in 6:
		var reachable: int = have[color]
		for a in 3:  # mixed colors can still be made from two primaries
			for b in range(a + 1, 3):
				if Board.mix(a, b) == color:
					var spare := mini(maxi(board.fusions_left(), 0), _pairs(board, color))
					reachable += mini(spare, mini(have[a], have[b]))
		if need[color] > reachable:
			return {"code": "color_short", "color": color}
	for a in board.cells.size():
		for b in range(a + 1, board.cells.size()):
			if _facing(board, a, b) and _stuck(board, a) and _stuck(board, b):
				return {"code": "blocked_pair", "cells": [a, b]}
	return {"code": "order"}


## Every way to step from a winnable position into a lost one, counted by the reason
## shown. Stops at the first vague one. Empty if there are too many positions to check.
func loss_reasons(start: Board, max_states := 4000) -> Dictionary:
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
				if code == "order":
					return reasons
	return reasons


## Neighbors that could still fuse into `color`. Arrows never move, so no new pairs appear.
func _pairs(board: Board, color: int) -> int:
	var total := 0
	for i in board.cells.size():
		for j in range(i + 1, board.cells.size()):
			if board.mixable(i, j) and Board.mix(board.color_at(i), board.color_at(j)) == color:
				total += 1
	return total


func _facing(board: Board, a: int, b: int) -> bool:
	if board.cells[a] == Board.EMPTY or board.cells[b] == Board.EMPTY:
		return false
	var p := board.pos(a)
	var q := board.pos(b)  # b comes after a, so it is to the right or below
	if p.y == q.y:
		return Board.DIRS[board.dir_at(a)] == ">" and Board.DIRS[board.dir_at(b)] == "<"
	return p.x == q.x and Board.DIRS[board.dir_at(a)] == "v" and Board.DIRS[board.dir_at(b)] == "^"


## True if no fusion can ever empty this cell.
func _stuck(board: Board, i: int) -> bool:
	if board.fusions_left() <= 0:
		return true
	for step in Board.STEPS:
		var p := board.pos(i) + step
		if board.inside(p) and board.mixable(i, p.y * board.width + p.x):
			return false
	return true


func _search(board: Board) -> bool:
	if board.is_won():
		return true
	# Arrows only ever disappear, so too few for the bottles is a dead end.
	if board.arrow_count() < board.capacity_left():
		return false
	var key := [board.cells, board.filled]
	if _lost.has(key):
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
