extends SceneTree
## Level search: random boards, kept only if the solver and the difficulty checks agree.
## Run: godot --headless --path game -s tools/generate_level.gd -- <seed> <seconds>

const Board := preload("res://core/board.gd")
const Solver := preload("res://core/solver.gd")

const SIDE := 5
const PAIRS := [[0, 1], [1, 2], [0, 2]]  # one fusion each: purple, green, orange
const EXTRAS := 6
const PLAYOUTS := 300

var rng := RandomNumberGenerator.new()


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	rng.seed = int(args[0])
	var stop_at := Time.get_ticks_msec() + int(args[1]) * 1000
	var found: Array[Dictionary] = []
	var tried := 0
	while Time.get_ticks_msec() < stop_at:
		tried += 1
		var level := random_level()
		if level.is_empty():
			continue
		var score := judge(level)
		if not score.is_empty():
			found.append(score)
	found.sort_custom(func(a, b): return a["explained"] > b["explained"])
	print("tried %d, kept %d" % [tried, found.size()])
	for score in found.slice(0, 3):
		print(JSON.stringify(score))
	quit()


func random_level() -> Dictionary:
	var cells := {}  # index -> [color, direction]
	var counts := [0, 0, 0, 0, 0, 0]
	for pair: Array in PAIRS:
		var a := rng.randi_range(0, SIDE * SIDE - 1)
		var b := a + (1 if rng.randf() < 0.5 else SIDE)
		if b >= SIDE * SIDE or (b == a + 1 and b % SIDE == 0) or cells.has(a) or cells.has(b):
			return {}
		var dir := rng.randi_range(0, 3)
		cells[a] = [pair[0], dir]
		cells[b] = [pair[1], dir]
		counts[Board.mix(pair[0], pair[1])] += 1
	while cells.size() < PAIRS.size() * 2 + EXTRAS:
		var i := rng.randi_range(0, SIDE * SIDE - 1)
		if not cells.has(i):
			cells[i] = [rng.randi_range(0, 2), rng.randi_range(0, 3)]
			counts[cells[i][0]] += 1
	var bottles: Array[String] = []
	var primary: Array[int] = []  # indices that may become "any" bottles
	for color in 6:
		var left: int = counts[color]
		while left > 0:
			var size := mini(left, rng.randi_range(1, 3))
			if color < 3:
				primary.append(bottles.size())
			bottles.append(Board.COLORS[color] + str(size))
			left -= size
	if primary.size() < 2:
		return {}
	for n in 2:
		var pick: int = primary.pop_at(rng.randi_range(0, primary.size() - 1))
		bottles[pick] = "?" + bottles[pick][1]
	for i in range(bottles.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swap := bottles[i]
		bottles[i] = bottles[j]
		bottles[j] = swap
	var grid: Array[String] = []
	for y in SIDE:
		var row: Array[String] = []
		for x in SIDE:
			var i := y * SIDE + x
			row.append(Board.COLORS[cells[i][0]] + Board.DIRS[cells[i][1]] if cells.has(i) else ".")
		grid.append(" ".join(row))
	return {"grid": grid, "bottles": bottles}


## Empty if the level misses a target, else its measurements.
func judge(level: Dictionary) -> Dictionary:
	var start := Board.new()
	start.load_level(level)
	if not has_deadlock(start):
		return {}
	# Cheap filter first: how often does careless play win?
	var wins := 0
	for n in PLAYOUTS:
		var board := start.copy() as Board
		while true:
			var moves := board.legal_moves()
			if moves.is_empty():
				break
			board.apply(moves[rng.randi_range(0, moves.size() - 1)])
		wins += int(board.is_won())
	var rate := float(wins) / PLAYOUTS
	if rate < 0.003 or rate > 0.04:
		return {}
	var solver := Solver.new()
	solver.node_limit = 20000
	var result := solver.solve_board(start)
	if not result["solvable"]:
		return {}
	var openings := start.legal_moves()
	var safe := 0
	for move in openings:
		var next := start.copy() as Board
		next.apply(move)
		safe += int(solver.solve_board(next)["solvable"])
	if safe < 2 or safe * 2 > openings.size():
		return {}
	# Along the solution: can the wrong color in an "any" bottle lose the level?
	var any_trap := false
	var board := start.copy() as Board
	for step: Dictionary in result["moves"]:
		for move in board.legal_moves():
			if not any_trap and move.has("bottle") and board.bottles[move["bottle"]].x == Board.BLANK:
				var next := board.copy() as Board
				next.apply(move)
				var check := solver.solve_board(next)
				any_trap = check["proven"] and not check["solvable"]
		board.apply(step)
	if not any_trap:
		return {}
	# Sample losing positions: how many get a specific reason, and how slow is the check?
	var losses := 0
	var explained := 0
	var slowest := 0
	for n in 60:
		var game := start.copy() as Board
		while not game.is_won():
			var moves := game.legal_moves()
			if moves.is_empty():
				break
			game.apply(moves[rng.randi_range(0, moves.size() - 1)])
			var before := Time.get_ticks_usec()
			var check := solver.solve_board(game)
			slowest = maxi(slowest, Time.get_ticks_usec() - before)
			if not check["solvable"]:
				losses += 1
				explained += int(solver.explain(game)["code"] != "order")
				break
	if slowest > 60000:
		return {}
	return {"level": level, "random_win": rate, "openings": openings.size(), "safe": safe,
			"explained": float(explained) / maxi(losses, 1), "slowest_ms": slowest / 1000.0}


func has_deadlock(board: Board) -> bool:
	var solver := Solver.new()
	for a in board.cells.size():
		for b in range(a + 1, board.cells.size()):
			if solver._facing(board, a, b):
				return true
	return false
