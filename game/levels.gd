extends RefCounted
## Handmade levels. tests/run_tests.gd proves each one winnable. Format: core/board.gd.

const LEVELS: Array[Dictionary] = [
	{
		# Escape only. Chain: red up -> yellow left -> blue down -> red right.
		"hint": "Tap an arrow with a clear path,\nthen tap a bottle.",
		"grid": [
			"R> .  .  Bv",
			".  .  .  .",
			".  R^ .  Y<",
			"B< .  Y> .",
		],
		"bottles": ["?1", "?1", "?1", "?1", "?1", "?1"],
	},
]
