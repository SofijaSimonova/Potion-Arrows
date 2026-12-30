extends RefCounted
## One attempt at a level: the board, its move history and the limited undos.

const Board := preload("res://core/board.gd")
const Solver := preload("res://core/solver.gd")

const UNDOS_PER_LEVEL := 2

var board: Board
var undos_left := UNDOS_PER_LEVEL
var loss := {}  # why the level can no longer be won (Solver.explain); empty while it can
var lost := false  # the player has been told: only undo or restart from here
var told_late := false  # the level was already lost before the player could see why

var _level: Dictionary
var _history: Array = []  # [board, loss] as they were before each move


func start(level: Dictionary) -> void:
	_level = level
	restart()


func restart() -> void:
	board = Board.new()
	board.load_level(_level)
	undos_left = UNDOS_PER_LEVEL
	loss = {}
	lost = false
	told_late = false
	_history.clear()


## Plays a move shaped like Board.legal_moves(). Returns false if it isn't allowed.
func play(move: Dictionary) -> bool:
	if lost or board.is_won():
		return false
	var legal: bool = board.can_fill(move["bottle"], move["cells"]) if move.has("bottle") \
			else board.can_fuse(move["from"], move["to"])
	if not legal:
		return false
	_history.append([board.copy(), loss])
	board.apply(move)
	var already := not loss.is_empty()
	if not already:
		var solver := Solver.new()
		var result := solver.solve_board(board)
		# If the search gave up, say nothing rather than guess.
		if result["proven"] and not result["solvable"]:
			loss = solver.explain(board)
	lost = not loss.is_empty() and _can_tell()
	told_late = lost and already
	return true


## A shortage for a bottle that hasn't arrived yet isn't announced, so the queue isn't
## spoiled: it waits until such a bottle is in a slot, or until no move is left.
func _can_tell() -> bool:
	var wanted: int
	match loss["code"]:
		"color_short":
			wanted = loss["color"]
		"any_short":
			wanted = Board.BLANK
		_:
			return true
	for bottle in board.active_bottles():
		if board.bottles[bottle].x == wanted:
			return true
	return board.legal_moves().is_empty()


func can_undo() -> bool:
	return undos_left > 0 and not _history.is_empty() and not board.is_won()


## Reverses the last move, including the bottles and the fusion counter.
func undo() -> bool:
	if not can_undo():
		return false
	var before: Array = _history.pop_back()
	board = before[0]
	loss = before[1]
	undos_left -= 1
	lost = false  # moves stop once the player is told, so they didn't know back then
	told_late = false
	return true
