extends SceneTree
## Run: godot --headless --path game -s tests/run_tests.gd

const Board := preload("res://core/board.gd")
const Solver := preload("res://core/solver.gd")
const GameState := preload("res://core/game_state.gd")
const Levels := preload("res://levels.gd")

var failures := 0


func _init() -> void:
	# The deadlock example: -> and <- block each other until the left pair fuses.
	var deadlock := {"grid": ["R> . B<", "B> . ."], "bottles": ["B1", "P1"]}
	check("fusion breaks a deadlock", solves(deadlock))
	check("facing pair alone is unwinnable", not solves({"grid": ["R> . B<"], "bottles": ["R1", "B1"]}))
	check("batch must be free beforehand", not solves({"grid": ["R> R>"], "bottles": ["R2"]}))
	check("one at a time works", solves({"grid": ["R> R>"], "bottles": ["R1", "R1"]}))
	check("batch of 3", solves({"grid": ["R^ R^ R^"], "bottles": ["R3"]}))
	check("blank bottle takes any color", solves({"grid": ["Y^ Y^"], "bottles": ["?2"]}))
	check("blank bottle never mixes colors", not solves({"grid": ["R^ B^"], "bottles": ["?2"]}))
	check("no spare arrow for fusion is unwinnable", not solves({"grid": ["R^ B^"], "bottles": ["P1", "R1"]}))
	check("one spare arrow pays for one fusion", solves({"grid": ["R^ B^ R^"], "bottles": ["P1", "R1"]}))
	check("board must be empty to win", not solves({"grid": ["R^ R^"], "bottles": ["R1"]}))

	var board := make({"grid": ["R> .", "B> ."], "bottles": ["P1"]})
	board.fuse(0, 2)
	check("second tap keeps the arrow", board.cells[0] == Board.EMPTY and board.color_at(2) == 3 and board.dir_at(2) == 3)

	check("horizontal fusion", make({"grid": ["R^ Y^"], "bottles": ["O1"]}).can_fuse(0, 1))
	check("different directions don't fuse", not make({"grid": ["R^ Yv"], "bottles": ["O1"]}).can_fuse(0, 1))
	check("same color doesn't fuse", not make({"grid": ["R^ R^"], "bottles": ["R2"]}).can_fuse(0, 1))
	check("mixed colors don't fuse again", not make({"grid": ["P^ Y^"], "bottles": ["P1"]}).can_fuse(0, 1))
	check("diagonals don't fuse", not make({"grid": ["R^ .", ". B^"], "bottles": ["P1"]}).can_fuse(0, 3))

	var queue := make({"grid": ["R^ R^ R^ R^"], "bottles": ["R1", "R1", "R1", "R1"]})
	check("only 3 slots are active", queue.active_bottles() == [0, 1, 2])
	queue.fill(1, [0])
	check("next bottle moves in", queue.active_bottles() == [0, 2, 3])

	var budget := make(deadlock)
	check("counter starts at the required fusions", budget.fusions_left() == 1)
	var before := budget.copy() as Board
	budget.fuse(3, 0)  # wrong way round: keeps the cell that blocks
	check("fusion uses the counter", budget.fusions_left() == 0)
	check("wrong cell is detected at once", not wins(budget))
	var why := Solver.new().explain(budget)
	check("reason: blocked pair", why["code"] == "blocked_pair" and why["cells"] == [0, 2])
	check("take back restores a winnable board", wins(before) and before.fusions_left() == 1)

	var spent := make({"grid": ["R^ B^ Y^"], "bottles": ["?1", "?1", "?1"]})
	check("no fusion at 0 left", spent.mixable(0, 1) and not spent.can_fuse(0, 1))
	spent.fill(0, [0])
	check("filling keeps the counter", spent.fusions_left() == 0)

	var short := make({"grid": ["R^ B^ R^"], "bottles": ["R2"]})
	short.fuse(0, 1)
	why = Solver.new().explain(short)
	check("reason: color short", why["code"] == "color_short" and why["color"] == 0)

	var unused := make({"grid": ["R^ B^ R^"], "bottles": ["?1", "?1"]})
	unused.fill(0, [0])
	unused.fill(1, [1])
	check("reason: unused fusion", Solver.new().explain(unused)["code"] == "unused_fusion")

	var game := GameState.new()
	game.start(deadlock)
	check("nothing to undo at the start", not game.undo() and game.undos_left == 2)
	check("losing move is flagged", game.play({"from": 3, "to": 0}) and game.lost)
	check("no moves once lost", not game.play({"bottle": 0, "cells": [2]}))
	check("undo restores board and counter", game.undo() and not game.lost \
			and game.board.cells == make(deadlock).cells and game.board.fusions_left() == 1)
	check("undo costs one use", game.undos_left == 1)
	game.play({"from": 0, "to": 3})
	game.play({"bottle": 0, "cells": [2]})
	check("undo restores a filled bottle", game.undo() and game.board.filled == 0 and game.undos_left == 0)
	check("no third undo", not game.can_undo() and not game.undo())
	game.restart()
	check("restart gives both undos back", game.undos_left == 2 and game.board.cells == make(deadlock).cells)
	game.play({"from": 0, "to": 3})
	game.play({"bottle": 0, "cells": [2]})
	game.play({"bottle": 1, "cells": [3]})
	check("no undo after winning", game.board.is_won() and not game.can_undo())

	for i in Levels.LEVELS.size():
		check("level %d is winnable" % (i + 1), solves(Levels.LEVELS[i]))

	for i in 2:  # no Restart or Undo on screen yet
		check("level %d can never be lost" % (i + 1), never_lost(make(Levels.LEVELS[i])))

	var third := make(Levels.LEVELS[2])
	for way in [[4, 5], [5, 4]]:
		var fused := third.copy() as Board
		fused.fuse(way[0], way[1])
		check("level 3 wins after dragging %d onto %d" % way, wins(fused))
	var wasted := third.copy() as Board
	wasted.fill(2, [0, 13])
	wasted.fill(0, [4])
	why = Solver.new().explain(wasted)
	check("level 3: pouring the needed red loses", not wins(wasted))
	check("reason: no way to make purple", why["code"] == "color_short" and why["color"] == 3)

	var fifth := Solver.new().loss_reasons(make(Levels.LEVELS[4]), 20000)
	print("      level 5 ways to lose: ", fifth)
	check("level 5: every loss has a clear reason", not fifth.is_empty() and not fifth.has("order"))
	print("      level 4 ways to lose: ", Solver.new().loss_reasons(make(Levels.LEVELS[3])))

	print("FAILED: %d" % failures if failures else "ALL TESTS PASSED")
	quit(1 if failures else 0)


## True if every position reachable from here can still be won.
func never_lost(board: Board) -> bool:
	if not wins(board):
		return false
	for move in board.legal_moves():
		var next := board.copy() as Board
		next.apply(move)
		if not never_lost(next):
			return false
	return true


func wins(board: Board) -> bool:
	return Solver.new().solve_board(board)["solvable"]


func make(level: Dictionary) -> Board:
	var board := Board.new()
	board.load_level(level)
	return board


## Solves, then replays the moves to make sure they really win.
func solves(level: Dictionary) -> bool:
	var result := Solver.new().solve(level)
	check("search finished", result["proven"])
	if not result["solvable"]:
		return false
	var board := make(level)
	for move in result["moves"]:
		board.apply(move)
	return board.is_won()


func check(label: String, ok: bool) -> void:
	if not ok:
		failures += 1
		print("FAIL  " + label)
	elif label != "search finished":
		print("ok    " + label)
