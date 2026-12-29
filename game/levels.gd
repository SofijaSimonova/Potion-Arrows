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
]
