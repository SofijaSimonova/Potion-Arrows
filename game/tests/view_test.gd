extends SceneTree
## Plays Level 1 through real touch events.
## Run: godot --headless --path game -s tests/view_test.gd

var failures := 0


func _init() -> void:
	run.call_deferred()


func run() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame

	var demo: Dictionary = main.tutorial()
	check("level 1 shows potion then bottle", demo.get("tap", []) == [main.cell_rect(9).get_center(), main.slot_rect(0).get_center()])
	touch(main, main.cell_rect(9).get_center())
	check("after picking, hand points at the bottle", main.tutorial().get("tap", []) == [main.slot_rect(0).get_center()])
	touch(main, main.cell_rect(9).get_center())

	touch(main, main.cell_rect(0).get_center())  # red right, blocked at the start
	check("blocked arrow can't be picked", main.selected.is_empty() and main.message == "That arrow is blocked.")
	check("blocked potion bumps, blocker flashes", main.bump.get("cell") == 0 and main.bump.get("blocker") == 3)
	main._process(main.BUMP_TIME)
	check("bump ends", main.bump.is_empty())
	touch(main, main.slot_rect(0).get_center())
	check("bottle without an arrow does nothing", main.game.board.arrow_count() == 6)
	touch(main, main.cell_rect(9).get_center())
	touch(main, main.slot_rect(1).get_center())  # red arrow, blue bottle
	check("wrong color is refused", main.game.board.arrow_count() == 6)
	touch(main, main.cell_rect(9).get_center())

	touch(main, main.cell_rect(9).get_center())
	touch(main, main.cell_rect(12).get_center())  # another color replaces the pick
	check("one color per pour", main.selected == [12])
	touch(main, main.cell_rect(12).get_center())
	check("second tap unpicks", main.selected.is_empty())

	# red up, yellow left, blue down, red right, then the two along the bottom
	for cell in [9, 11, 3, 0, 12, 14]:
		touch(main, main.cell_rect(cell).get_center())
		var slot := 0  # the slot holding this arrow's color
		while slot < 2 and (main.slots[slot] < 0 \
				or main.game.board.bottles[main.slots[slot]].x != main.game.board.color_at(cell)):
			slot += 1
		var old_bottle: int = main.slots[slot]
		touch(main, main.slot_rect(slot).get_center())
		check("cell %d leaves" % cell, main.game.board.cells[cell] == -1)
		check("filled bottle animates out", main.swaps.has(slot) and main.slots[slot] != old_bottle)
		if cell == 9:
			touch(main, main.cell_rect(11).get_center())
			touch(main, main.slot_rect(slot).get_center())
			check("a moving bottle can't be filled", main.game.board.cells[11] != -1)
			touch(main, main.cell_rect(11).get_center())
		if cell == 14:
			touch(main, Vector2(540, 960))
			check("no restart while the last bottle leaves", main.game.board.is_won())
		main._process(main.SWAP_TIME)
		check("animation finishes", main.swaps.is_empty())
	check("level is won", main.game.board.is_won())
	check("hand gone after playing", main.tutorial().is_empty())
	check("win popup opens", main.popup == "won" and main.popup_title() == "Level Complete!")
	touch(main, main.popup_button().get_center())
	check("a hurried tap doesn't skip it", main.level_index == 0)
	main._process(1.0)
	touch(main, Vector2(540, 100))
	check("only the button continues", main.level_index == 0)
	next(main)
	check("button opens level 2", main.level_index == 1 and main.game.board.arrow_count() == 9)

	var at := func(cell: int) -> Vector2: return main.cell_rect(cell).get_center()
	var red: Vector2 = main.slot_rect(0).get_center()
	check("level 2 shows two picks then the bottle", main.tutorial().get("tap", []) == [at.call(5), at.call(8), red])
	touch(main, at.call(8))
	check("after one pick, the other then the bottle", main.tutorial().get("tap", []) == [at.call(5), red])
	touch(main, at.call(5))
	check("after both, only the bottle", main.tutorial().get("tap", []) == [red])
	touch(main, at.call(5))
	touch(main, at.call(8))
	touch(main, at.call(3))  # a yellow can't fill anything yet
	check("wrong start shows the red demo again", main.tutorial().get("tap", []) == [at.call(5), at.call(8), red])
	touch(main, at.call(3))

	pour(main, [5], 0)  # one red into a bottle of 2
	check("too few potions is refused", main.game.board.arrow_count() == 9 and main.message.begins_with("This bottle takes exactly 2"))
	touch(main, main.cell_rect(5).get_center())
	check("fourth bottle waits at the edge", main.preview_bottle() == 3
			and main.preview_rect().get_center().x > main.slot_rect(2).end.x)
	pour(main, [5, 8], 0)  # red 2
	check("it stays at the edge while the pour plays", main.preview_bottle() == 3 and main.slots[0] == 3)
	main._process(main.SLIDE_AT)
	check("then it leaves for the queue", main.preview_bottle() == -1)
	check("batch of 2 leaves together", main.game.board.arrow_count() == 7 and main.swaps[0]["minis"].size() == 2)
	main._process(main.SWAP_TIME)
	pour(main, [4, 13], 1)  # blue 2
	main._process(main.SWAP_TIME)
	pour(main, [3, 10, 15], 2)  # yellow 3
	check("batch of 3 leaves together", main.game.board.arrow_count() == 2)
	main._process(main.SWAP_TIME)
	pour(main, [2, 11], 0)  # the queued red 2 took slot 0
	main._process(main.SWAP_TIME)
	check("level 2 is won", main.game.board.is_won())
	next(main)
	check("level 3 follows", main.level_index == 2 and main.popup == "")
	check("level 3 shows the drag", main.tutorial().get("drag", []) == [4, 5])

	drag(main, 4, 13)
	check("far potions don't fuse", main.game.board.arrow_count() == 5 and main.message.begins_with("Only side-by-side"))
	pour(main, [0, 13], 2)
	main._process(main.SWAP_TIME)
	pour(main, [4], 0)  # spends the red that purple needs
	main._process(main.SWAP_TIME)
	check("loss is explained", main.game.lost and main.popup == "lost"
			and main.popup_text() == "No way left to make purple.")
	touch(main, main.cell_rect(5).get_center())
	check("no picking once lost", main.selected.is_empty())
	main._process(1.0)
	touch(main, main.popup_undo_rect().get_center())
	check("undo brings the red back", not main.game.lost and main.game.board.cells[4] != -1 and main.game.undos_left == 1)
	check("undo restores the red bottle", main.slots[0] == 0)

	drag(main, 4, 5)
	check("drag fuses into purple", main.game.board.cells[4] == -1 and main.game.board.color_at(5) == 3
			and main.game.board.fusions_left() == 0)
	check("drag demo gone after fusing", main.tutorial().is_empty())
	touch(main, main.restart_rect().get_center())
	check("restart resets board and undos", main.game.board.arrow_count() == 5 and main.game.undos_left == 2)

	drag(main, 5, 4)
	pour(main, [0, 13], 2)
	main._process(main.SWAP_TIME)
	pour(main, [4], 1)
	main._process(main.SWAP_TIME)
	pour(main, [7], 0)
	main._process(main.SWAP_TIME)
	check("level 3 is won", main.game.board.is_won())
	next(main)
	check("level 4 follows", main.level_index == 3 and main.game.board.fusions_left() == 2)

	drag(main, 23, 22)  # keeps the cell that blocks the yellow above it
	check("wrong survivor loses at once", main.game.lost and main.why["code"] == "blocked_pair")
	main._process(1.0)
	touch(main, main.popup_undo_rect().get_center())
	drag(main, 10, 5)
	pour(main, [14], main.slots.find(0))
	main._process(main.SWAP_TIME)
	drag(main, 22, 23)
	for step in [[[23], 2], [[9, 20], 4], [[2, 6], 3], [[5], 1]]:  # cells, queue index
		pour(main, step[0], main.slots.find(step[1]))
		main._process(main.SWAP_TIME)
	check("level 4 is won", main.game.board.is_won())
	next(main)
	check("level 5 follows", main.level_index == 4 and main.game.board.fusions_left() == 4)
	var solution: Array = load("res://core/solver.gd").new().solve_board(main.game.board)["moves"]
	for move: Dictionary in solution:
		if move.has("bottle"):
			pour(main, move["cells"], main.slots.find(move["bottle"]))
			main._process(main.SWAP_TIME)
		else:
			drag(main, move["from"], move["to"])
	check("level 5 is won by touch", main.game.board.is_won())
	next(main)
	check("last level loops to level 1", main.level_index == 0)

	main.load_level(4)
	drag(main, 23, 18)  # red and blue fused: the green bottle, still in the queue, can't be made
	check("a hidden shortage isn't announced", not main.game.lost and main.popup == ""
			and main.game.loss.get("code") == "color_short" and main.game.loss.get("color") == 4)
	while not main.game.lost:
		var move: Dictionary = {}
		for candidate: Dictionary in main.game.board.legal_moves():
			if candidate.has("bottle"):
				move = candidate
				break
		if move.is_empty():
			move = main.game.board.legal_moves()[0]
			drag(main, move["from"], move["to"])
		else:
			pour(main, move["cells"], main.slots.find(move["bottle"]))
			main._process(main.SWAP_TIME)
	var green_active := false
	for bottle: int in main.game.board.active_bottles():
		green_active = green_active or main.game.board.bottles[bottle].x == 4
	print("      announced with green active: ", green_active)
	check("announced later, with only Try Again", main.popup == "lost" and main.game.told_late
			and not main.popup_undo_rect().has_area())
	main._process(1.0)
	touch(main, main.popup_button().get_center())
	check("Try Again restarts the level", main.popup == "" and main.level_index == 4
			and main.game.board.arrow_count() == 13 and main.game.loss.is_empty())

	print("FAILED: %d" % failures if failures else "ALL TESTS PASSED")
	quit(1 if failures else 0)


## Presses the popup's button once it has risen into place.
func next(main: Node) -> void:
	main._process(1.0)
	touch(main, main.popup_button().get_center())


func pour(main: Node, cells: Array, slot: int) -> void:
	for cell in cells:
		touch(main, main.cell_rect(cell).get_center())
	touch(main, main.slot_rect(slot).get_center())


func touch(main: Node, at: Vector2) -> void:
	var event := InputEventScreenTouch.new()
	event.pressed = true
	event.position = at
	main._unhandled_input(event)
	var release := InputEventScreenTouch.new()
	release.position = at
	main._unhandled_input(release)


func drag(main: Node, from: int, to: int) -> void:
	var press := InputEventScreenTouch.new()
	press.pressed = true
	press.position = main.cell_rect(from).get_center()
	main._unhandled_input(press)
	var move := InputEventScreenDrag.new()
	move.position = main.cell_rect(to).get_center()
	main._unhandled_input(move)
	var release := InputEventScreenTouch.new()
	release.position = move.position
	main._unhandled_input(release)


func check(label: String, ok: bool) -> void:
	if not ok:
		failures += 1
	print(("ok    " if ok else "FAIL  ") + label)
