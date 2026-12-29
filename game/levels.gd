extends RefCounted
## Handmade levels. tests/run_tests.gd proves each one winnable. Format: core/board.gd.

const LEVELS: Array[Dictionary] = [
	{
		# Escape and color match; no order of moves can get stuck. Chain: red up -> yellow left -> blue down -> red right.
		"hint": "Tap a potion, then its bottle.",
		"demo": "tap",
		"grid": [
			"R> .  .  Bv",
			".  .  .  .",
			".  R^ .  Y<",
			"B< .  Y> .",
		],
		"bottles": ["R1", "B1", "Y1", "Y1", "B1", "R1"],
	},
	{
		# Batches of 2 and 3; no order of moves can get stuck. Red unlocks blue, blue
		# unlocks the third yellow, yellow unlocks the last two reds.
		"hint": "Pick as many potions as the dots.",
		"demo": "tap",
		"grid": [
			".  .  R> Y^",
			"B> R^ .  .",
			"R< .  Yv R^",
			".  B^ .  Y<",
		],
		"bottles": ["R2", "B2", "Y3", "R2"],
	},
	{
		# First fusion. Either drag direction wins. Pouring the upward red into the red
		# bottle loses: no red is left next to the blue to make purple.
		"hint": "Drag to mix: red + blue = purple.",
		"demo": [4, 5],  # drag cell 4 onto cell 5
		"grid": [
			"Y< .  .  .",
			"R^ B^ .  R<",
			".  .  .  .",
			".  Y> .  .",
		],
		"bottles": ["R1", "P1", "Y2"],
	},
	{
		# Two deadlocks that only fusion can break, and only if the right cell survives.
		# The left blue can make purple or green: spending it on green is a trap.
		"hint": "Choose which potion stays.",
		"grid": [
			".  .  Yv .  .",
			"B> Y> .  .  Rv",
			"R> .  .  .  Y<",
			".  .  .  .  .",
			"R> .  B^ Y^ .",
		],
		"bottles": ["Y1", "P1", "G1", "Y2", "R2"],
	},
	{
		# Whole queue on screen. Five fusions are possible, three are right: purple twice
		# and green once. One blue can go to purple or green, and the only yellow can make
		# green or a useless orange. No vague losses. Found by tools/generate_level.gd.
		"hint": "An ANY bottle takes one color you choose.",
		"grid": [
			".  B< R^ .  .",
			"Rv Bv R> .  .",
			".  B< .  .  .",
			".  .  .  B< Y<",
			"B^ .  B< R< R<",
		],
		"bottles": ["P2", "?3", "G1", "B3"],
	},
]
