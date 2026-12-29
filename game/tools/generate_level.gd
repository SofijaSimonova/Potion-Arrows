extends SceneTree
## Level search by small changes: start from a random board, change one thing, and keep
## the change if the level gets closer to the targets. Targets: orange, purple, green and
## "any" bottles, one mixed color needed twice (so four fusions), potions contested
## between fusions, harder than Level 4, and a named reason for every possible loss.
## Run: godot --headless --path game -s tools/generate_level.gd -- <seed> <seconds> [near.json]

const Board := preload("res://core/board.gd")
const Solver := preload("res://core/solver.gd")

const SIDE := 5
const ARROWS := 13
const CAPACITY := 9
const BOTTLES := 5  # 3 slots, and the preview lists the other two
const PLAYOUTS := 300
const STALL := 600  # changes without progress before starting again

var rng := RandomNumberGenerator.new()


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	rng.seed = int(args[0])
	var stop_at := Time.get_ticks_msec() + int(args[1]) * 1000
	var best := 1e9
	var near := {}
	if args.size() > 2:
		near = JSON.parse_string(FileAccess.get_file_as_string(args[2]))["level"]
	while Time.get_ticks_msec() < stop_at:
		var genome := random_genome()
		if not near.is_empty() and rng.randf() < 0.5:
			genome = from_level(near)
			while genome["cells"].size() < ARROWS:
				var at := rng.randi_range(0, SIDE * SIDE - 1)
				if not genome["cells"].has(at):
					genome["cells"][at] = [rng.randi_range(0, 2), rng.randi_range(0, 3)]
		var score: float = judge(genome)["penalty"]
		var stalled := 0
		while stalled < STALL and Time.get_ticks_msec() < stop_at:
			var changed := mutate(genome)
			var result := judge(changed)
			stalled += 1
			if result["penalty"] <= score:
				if result["penalty"] < score:
					stalled = 0
				genome = changed
				score = result["penalty"]
			if score < best:
				best = score
				print("penalty %.2f %s" % [score, JSON.stringify(result)])
			if result["penalty"] == 0.0:
				print("FOUND %s" % JSON.stringify(result))
				break
	quit()


## cells: {index: [color, direction]}, bottles: codes like "P2". Sizes add up to 9, so
## 12 arrows always means three fusions. Colors are built to add up: each mixed unit gets
## an adjacent pair of its two primaries, facing the same way.
func random_genome() -> Dictionary:
	while true:
		var spare := rng.randi_range(0, 2)  # what the "any" bottle is built for
		var plain := rng.randi_range(0, 2)
		var double := rng.randi_range(3, 5)  # the mixed color that is needed twice
		var needs: Array = [3, 4, 5, double, spare, spare, plain, plain, plain]
		var cells := {}
		for color: int in needs:
			var dir := rng.randi_range(0, 3)
			var parts := [color]
			for a in 3:
				for c in range(a + 1, 3):
					if Board.mix(a, c) == color:
						parts = [a, c]
			for tries in 50:
				var at := rng.randi_range(0, SIDE * SIDE - 1)
				var near: int = at + [-SIDE, SIDE, -1, 1][rng.randi_range(0, 3)]
				var beside := near >= 0 and near < SIDE * SIDE and (absi(near - at) == SIDE or near / SIDE == at / SIDE)
				if not cells.has(at) and (parts.size() == 1 or (beside and not cells.has(near))):
					cells[at] = [parts[0], dir]
					if parts.size() == 2:
						cells[near] = [parts[1], dir]
					break
		if cells.size() != ARROWS:
			continue
		var bottles: Array = ["P1", "G1", "O1", "?2", Board.COLORS[plain] + "3"]
		bottles[double - 3] = Board.COLORS[double] + "2"
		for i in range(BOTTLES - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var swap: String = bottles[i]
			bottles[i] = bottles[j]
			bottles[j] = swap
		return {"cells": cells, "bottles": bottles}
	return {}


## A saved level as a genome, to keep improving a near miss.
func from_level(level: Dictionary) -> Dictionary:
	var cells := {}
	for y in SIDE:
		var row: PackedStringArray = String(level["grid"][y]).split(" ", false)
		for x in SIDE:
			if row[x] != ".":
				cells[y * SIDE + x] = [Board.COLORS.find(row[x][0]), Board.DIRS.find(row[x][1])]
	return {"cells": cells, "bottles": Array(level["bottles"]).duplicate()}


func mutate(genome: Dictionary) -> Dictionary:
	var next := genome.duplicate(true)
	var cells: Dictionary = next["cells"]
	var bottles: Array = next["bottles"]
	for n in rng.randi_range(1, 2):
		var from: int = cells.keys()[rng.randi_range(0, cells.size() - 1)]
		var a := rng.randi_range(0, BOTTLES - 1)
		var b := rng.randi_range(0, BOTTLES - 1)
		match rng.randi_range(0, 4):
			0:  # move an arrow
				var to := rng.randi_range(0, SIDE * SIDE - 1)
				if not cells.has(to):
					cells[to] = cells[from]
					cells.erase(from)
			1:  # copy a neighbor's direction, which makes fusions possible
				var near: int = from + [-SIDE, SIDE, -1, 1][rng.randi_range(0, 3)]
				if cells.has(near):
					cells[from][1] = cells[near][1]
			2:
				cells[from][1] = rng.randi_range(0, 3)
			3:
				cells[from][0] = rng.randi_range(0, 2)
			4:  # reorder the queue
				var swap: String = bottles[a]
				bottles[a] = bottles[b]
				bottles[b] = swap
	return next


func to_level(genome: Dictionary) -> Dictionary:
	var grid: Array[String] = []
	for y in SIDE:
		var row: Array[String] = []
		for x in SIDE:
			var cell: Variant = genome["cells"].get(y * SIDE + x)
			row.append("." if cell == null else Board.COLORS[cell[0]] + Board.DIRS[cell[1]])
		grid.append(" ".join(row))
	return {"grid": grid, "bottles": genome["bottles"]}


## Penalty 0 means every target is met. Cheap checks come first.
func judge(genome: Dictionary) -> Dictionary:
	var level := to_level(genome)
	var info := {"level": level}
	var mixed := {}
	var any := 0
	for code: String in level["bottles"]:
		if code[0] in "PGO":
			mixed[code[0]] = true
		any += int(code[0] == "?")
	var start := Board.new()
	start.load_level(level)
	var penalty := maxi(0, 3 - mixed.size()) * 20.0 + absi(any - 1) * 20.0 + maxi(0, 2 - contested(start)) * 10.0
	if penalty > 0.0:
		return info.merged({"penalty": 1000.0 + penalty})
	var solver := Solver.new()
	solver.node_limit = 4000
	if not solver.solve_board(start)["solvable"]:
		return info.merged({"penalty": 500.0})
	var rate := random_wins(start)
	penalty = maxf(0.0, 0.003 - rate) * 1000.0 + maxf(0.0, rate - 0.025) * 100.0
	var openings := start.legal_moves()
	var safe := 0
	for move in openings:
		var next := start.copy() as Board
		next.apply(move)
		safe += int(solver.solve_board(next)["solvable"])
	var share := float(safe) / openings.size()
	penalty += (maxf(0.0, 0.2 - share) + maxf(0.0, share - 0.5)) * 20.0
	info.merge({"random_win": rate, "safe": safe, "openings": openings.size(), "contested": contested(start)})
	if penalty > 3.0:  # not worth the exhaustive check yet
		return info.merged({"penalty": 100.0 + penalty})
	var explorer := Solver.new()
	var reasons := explorer.loss_reasons(start, 20000, false)
	if reasons.is_empty():
		return info.merged({"penalty": 60.0 + penalty})
	if reasons.has("order"):  # fewer vague losses is progress
		var total := 0
		for count: int in reasons.values():
			total += count
		penalty += 2.0 + 40.0 * reasons["order"] / total
	penalty += 3.0 if not reasons.has("color_short") else 0.0
	return info.merged({"penalty": penalty, "reasons": reasons, "any_colors": explorer.any_colors.keys()})


func random_wins(start: Board) -> float:
	var wins := 0
	for n in PLAYOUTS:
		var board := start.copy() as Board
		while true:
			var moves := board.legal_moves()
			if moves.is_empty():
				break
			board.apply(moves[rng.randi_range(0, moves.size() - 1)])
		wins += int(board.is_won())
	return float(wins) / PLAYOUTS


## Potions that could fuse into either of two different colors.
func contested(board: Board) -> int:
	var total := 0
	for i in board.cells.size():
		var results := {}
		for j in board.cells.size():
			if board.mixable(i, j):
				results[Board.mix(board.color_at(i), board.color_at(j))] = true
		total += int(results.size() > 1)
	return total
