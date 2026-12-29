extends SceneTree
## Level search for a hard but readable level: the whole bottle queue is on screen, and
## every possible losing move has a reason the game can name.
## Run: godot --headless --path game -s tools/generate_level.gd -- <seed> <seconds>

const Board := preload("res://core/board.gd")
const Solver := preload("res://core/solver.gd")

const SIDE := 5
const PAIRS := [[0, 1], [1, 2], [0, 2]]  # purple, green, orange
const FUSIONS := 3
const BOTTLES := 4  # 3 slots and the next one
const MAX_STATES := 4000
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
	found.sort_custom(func(a, b): return a["random_win"] < b["random_win"])
	print("tried %d, kept %d" % [tried, found.size()])
	for score in found.slice(0, 3):
		print(JSON.stringify(score))
	quit()


func random_level() -> Dictionary:
	var cells := {}  # index -> [color, direction]
	var counts := [0, 0, 0, 0, 0, 0]
	for n in FUSIONS:
		var pair: Array = PAIRS[rng.randi_range(0, 2)]
		var a := rng.randi_range(0, SIDE * SIDE - 1)
		var b := a + (1 if rng.randf() < 0.5 else SIDE)
		if b >= SIDE * SIDE or (b == a + 1 and b % SIDE == 0) or cells.has(a) or cells.has(b):
			return {}
		var dir := rng.randi_range(0, 3)
		cells[a] = [pair[0], dir]
		cells[b] = [pair[1], dir]
		counts[Board.mix(pair[0], pair[1])] += 1
	while cells.size() < FUSIONS * 2 + EXTRAS:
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
	if bottles.size() != BOTTLES or primary.is_empty():
		return {}
	var pick: int = primary[rng.randi_range(0, primary.size() - 1)]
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
	if rate < 0.01 or rate > 0.08:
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
	if safe * 2 < openings.size() or safe == openings.size():
		return {}
	var reasons := Solver.new().loss_reasons(start, MAX_STATES)
	# Readable: nothing vague, and the "any" bottle and the fusions can both go wrong.
	if reasons.is_empty() or reasons.has("order") or not reasons.has("color_short") \
			or not reasons.has("blocked_pair"):
		return {}
	return {"level": level, "random_win": rate, "openings": openings.size(), "safe": safe, "reasons": reasons}


func has_deadlock(board: Board) -> bool:
	var solver := Solver.new()
	for a in board.cells.size():
		for b in range(a + 1, board.cells.size()):
			if solver._facing(board, a, b):
				return true
	return false
