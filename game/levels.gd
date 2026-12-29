extends RefCounted
## Handmade levels. tests/run_tests.gd proves each one winnable. Format: core/board.gd.

const LEVELS: Array[Dictionary] = [
	{
		# Escape and color match; no order of moves can get stuck. Chain: red up -> yellow left -> blue down -> red right.
		"hint": "Tap an arrow with a clear path,\nthen the bottle of its color.",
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
		"hint": "Bigger bottles: pick 2 or 3 potions\nof one color, then tap the bottle.",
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
		"hint": "Drag a potion onto its neighbor to fuse.\nRed + blue = purple.",
		"grid": [
			"Y< .  .  .",
			"R^ B^ .  R<",
			".  .  .  .",
			".  Y> .  .",
		],
		"bottles": ["R1", "P1", "Y2"],
	},
]
