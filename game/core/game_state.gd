extends RefCounted
## One attempt at a level: the board, its move history and the limited undos.

const Board := preload("res://core/board.gd")
const Solver := preload("res://core/solver.gd")

const UNDOS_PER_LEVEL := 2

var board: Board
var undos_left := UNDOS_PER_LEVEL
var lost := false  # proven unwinnable: only undo or restart from here

var _level: Dictionary
var _history: Array[Board] = []  # the board before each move


func start(level: Dictionary) -> void:
	_level = level
	restart()


func restart() -> void:
	board = Board.new()
	board.load_level(_level)
	undos_left = UNDOS_PER_LEVEL
	lost = false
	_history.clear()


## Plays a move shaped like Board.legal_moves(). Returns false if it isn't allowed.
func play(move: Dictionary) -> bool:
	if lost or board.is_won():
		return false
	var legal: bool = board.can_fill(move["bottle"], move["cells"]) if move.has("bottle") \
			else board.can_fuse(move["from"], move["to"])
	if not legal:
		return false
	_history.append(board.copy() as Board)
	board.apply(move)
	var result := Solver.new().solve_board(board)
	# If the search gave up, say nothing rather than guess.
	lost = result["proven"] and not result["solvable"]
	return true


func can_undo() -> bool:
	return undos_left > 0 and not _history.is_empty() and not board.is_won()


## Reverses the last move, including the bottles and the fusion counter.
func undo() -> bool:
	if not can_undo():
		return false
	board = _history.pop_back()
	undos_left -= 1
	lost = false  # moves stop once lost, so the previous board was still winnable
	return true
