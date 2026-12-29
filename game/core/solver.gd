extends RefCounted
## Depth-first search over every move, remembering positions already proven lost.

const Board := preload("res://core/board.gd")

var node_limit := 500000
var nodes := 0
var gave_up := false  # true = hit the limit, so "no solution" is not proven

var _lost := {}
var _path: Array[Dictionary] = []


## Returns {"solvable": bool, "proven": bool, "moves": Array, "nodes": int}.
func solve(level: Dictionary) -> Dictionary:
	var board := Board.new()
	board.load_level(level)
	nodes = 0
	gave_up = false
	_lost.clear()
	_path.clear()
	var found := _search(board)
	return {"solvable": found, "proven": found or not gave_up, "moves": _path.duplicate(), "nodes": nodes}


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
