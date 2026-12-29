extends RefCounted
## Game rules only, no visuals, so levels can be tested headlessly. See docs/SPEC.md.
##
## Level format:
##   {"grid": ["R> .  B<", "B> .  ."], "bottles": ["B1", "P1"]}
##   Arrow = color (R B Y P G O) + direction (^ v < >). "." = empty.
##   Bottle = color, or "?" for blank, + size 1-3.

const COLORS := "RBYPGO"
const DIRS := "^v<>"
const STEPS: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]
const EMPTY := -1
const BLANK := -1
const SLOTS := 3

var width := 0
var height := 0
var cells := PackedInt32Array()  # EMPTY, or color * 4 + direction
var bottles: Array[Vector2i] = []  # x = color or BLANK, y = size
var filled := 0  # bit i set = bottle i of the queue is filled


func load_level(level: Dictionary) -> void:
	var rows: Array = level["grid"]
	height = rows.size()
	width = String(rows[0]).split(" ", false).size()
	cells.clear()
	bottles.clear()
	filled = 0
	for row in rows:
		var tokens := String(row).split(" ", false)
		assert(tokens.size() == width, "All rows need the same length")
		for token in tokens:
			if token == ".":
				cells.append(EMPTY)
			else:
				assert(token.length() == 2 and token[0] in COLORS and token[1] in DIRS, "Bad arrow: " + token)
				cells.append(COLORS.find(token[0]) * 4 + DIRS.find(token[1]))
	for text in level["bottles"]:
		var code := String(text)
		assert(code.length() == 2 and code[0] in COLORS + "?" and code[1] in "123", "Bad bottle: " + code)
		bottles.append(Vector2i(BLANK if code[0] == "?" else COLORS.find(code[0]), code[1].to_int()))


func color_at(i: int) -> int:
	return EMPTY if cells[i] == EMPTY else cells[i] >> 2


func dir_at(i: int) -> int:
	return cells[i] & 3


func pos(i: int) -> Vector2i:
	return Vector2i(i % width, i / width)


func inside(p: Vector2i) -> bool:
	return p.x >= 0 and p.y >= 0 and p.x < width and p.y < height


func is_free(i: int) -> bool:
	if cells[i] == EMPTY:
		return false
	var step := STEPS[dir_at(i)]
	var p := pos(i) + step
	while inside(p):
		if cells[p.y * width + p.x] != EMPTY:
			return false
		p += step
	return true


## Queue indices of the bottles currently in the slots.
func active_bottles() -> Array[int]:
	var done := 0
	for i in bottles.size():
		done += (filled >> i) & 1
	var result: Array[int] = []
	for i in mini(bottles.size(), SLOTS + done):
		if not (filled >> i) & 1:
			result.append(i)
	return result


func arrow_count() -> int:
	return cells.size() - cells.count(EMPTY)


func capacity_left() -> int:
	var total := 0
	for i in bottles.size():
		if not (filled >> i) & 1:
			total += bottles[i].y
	return total


func is_won() -> bool:
	return arrow_count() == 0 and capacity_left() == 0


func can_fill(bottle: int, picked: Array) -> bool:
	if bottle not in active_bottles() or picked.size() != bottles[bottle].y:
		return false
	var color := color_at(picked[0])
	if bottles[bottle].x != BLANK and bottles[bottle].x != color:
		return false
	var seen := {}
	for i in picked:
		if seen.has(i) or not is_free(i) or color_at(i) != color:
			return false
		seen[i] = true
	return true


func fill(bottle: int, picked: Array) -> void:
	assert(can_fill(bottle, picked))
	for i in picked:
		cells[i] = EMPTY
	filled |= 1 << bottle


## The color made from two different primaries, or EMPTY if they don't mix.
static func mix(a: int, b: int) -> int:
	match [mini(a, b), maxi(a, b)]:
		[0, 1]: return 3  # red + blue = purple
		[1, 2]: return 4  # blue + yellow = green
		[0, 2]: return 5  # red + yellow = orange
	return EMPTY


## Spare arrows the bottles can't hold. Filling never changes it, each fusion lowers it
## by one, and it must be 0 to clear the board.
func fusions_left() -> int:
	return arrow_count() - capacity_left()


## `from` is dragged and empties; `to` keeps the fused arrow.
func can_fuse(from: int, to: int) -> bool:
	return fusions_left() > 0 and mixable(from, to)


## Whether the two arrows fit the fusion shape, ignoring the budget.
func mixable(from: int, to: int) -> bool:
	if cells[from] == EMPTY or cells[to] == EMPTY:
		return false
	var gap := pos(from) - pos(to)
	return absi(gap.x) + absi(gap.y) == 1 and dir_at(from) == dir_at(to) \
			and mix(color_at(from), color_at(to)) != EMPTY


func fuse(from: int, to: int) -> void:
	assert(can_fuse(from, to))
	cells[to] = mix(color_at(from), color_at(to)) * 4 + dir_at(to)
	cells[from] = EMPTY


## Every legal move: {"bottle": i, "cells": [...]} or {"from": a, "to": b}.
func legal_moves() -> Array[Dictionary]:
	var moves: Array[Dictionary] = []
	var free_by_color := {}
	for i in cells.size():
		if is_free(i):
			free_by_color.get_or_add(color_at(i), []).append(i)
	var tried := {}
	for b in active_bottles():
		if tried.has(bottles[b]):
			continue  # an identical bottle in another slot gives the same outcomes
		tried[bottles[b]] = true
		for color in free_by_color:
			if bottles[b].x == BLANK or bottles[b].x == color:
				for group in _groups(free_by_color[color], bottles[b].y):
					moves.append({"bottle": b, "cells": group})
	for from in cells.size():
		for step in STEPS:
			var p := pos(from) + step
			if inside(p) and can_fuse(from, p.y * width + p.x):
				moves.append({"from": from, "to": p.y * width + p.x})
	return moves


func copy() -> RefCounted:
	var other: RefCounted = get_script().new()
	other.width = width
	other.height = height
	other.cells = cells.duplicate()
	other.bottles = bottles.duplicate()
	other.filled = filled
	return other


func apply(move: Dictionary) -> void:
	if move.has("bottle"):
		fill(move["bottle"], move["cells"])
	else:
		fuse(move["from"], move["to"])


func _groups(items: Array, size: int, start := 0) -> Array:
	if size == 0:
		return [[]]
	var result := []
	for i in range(start, items.size() - size + 1):
		for rest in _groups(items, size - 1, i + 1):
			result.append([items[i]] + rest)
	return result
