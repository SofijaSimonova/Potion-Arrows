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

	touch(main, main.cell_rect(0).get_center())  # red right, blocked at the start
	check("blocked arrow can't be picked", main.selected.is_empty() and main.message == "That arrow is blocked.")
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
	touch(main, Vector2(540, 960))
	check("tap after winning restarts", main.game.board.arrow_count() == 6)

	print("FAILED: %d" % failures if failures else "ALL TESTS PASSED")
	quit(1 if failures else 0)


func touch(main: Node, at: Vector2) -> void:
	var event := InputEventScreenTouch.new()
	event.pressed = true
	event.position = at
	main._unhandled_input(event)


func check(label: String, ok: bool) -> void:
	if not ok:
		failures += 1
	print(("ok    " if ok else "FAIL  ") + label)
