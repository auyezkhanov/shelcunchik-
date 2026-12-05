class_name Levels
extends RefCounted
## Per-level tuning. Waves are lists of mouse counts; the king comes after the last wave.

const DATA := [
	{"ground": Color(0.86, 0.55, 0.63), "ground2": Color(0.98, 0.86, 0.9), "tint": Color(0.78, 0.8, 0.98),
		"coverage": 0.62, "regen": 0.012, "waves": [3, 4, 4], "mouse_hp": 2.0, "mouse_speed": 85.0, "king_hp": 12.0, "prop": "lollipop"},
	{"ground": Color(0.22, 0.42, 0.32), "ground2": Color(0.3, 0.52, 0.38), "tint": Color(0.72, 0.78, 0.95),
		"coverage": 0.58, "regen": 0.012, "waves": [4, 4, 5], "mouse_hp": 2.0, "mouse_speed": 95.0, "king_hp": 16.0, "prop": "fir",
		"hint": "hint_roll"},
	{"ground": Color(0.95, 0.58, 0.22), "ground2": Color(1.0, 0.75, 0.4), "tint": Color(0.8, 0.76, 0.92),
		"coverage": 0.55, "regen": 0.011, "waves": [5, 6, 4], "mouse_hp": 2.0, "mouse_speed": 100.0, "king_hp": 18.0, "prop": "orange",
		"hint": "hint_melt", "candle": 0.4},
	{"ground": Color(0.95, 0.9, 0.45), "ground2": Color(0.85, 0.95, 0.6), "tint": Color(0.74, 0.8, 0.96),
		"coverage": 0.55, "regen": 0.011, "waves": [5, 7, 5], "mouse_hp": 2.0, "mouse_speed": 100.0, "king_hp": 20.0, "prop": "lemon",
		"hint": "hint_ice", "candle": 0.5},
	{"ground": Color(0.62, 0.38, 0.2), "ground2": Color(0.75, 0.5, 0.3), "tint": Color(0.76, 0.75, 0.92),
		"coverage": 0.52, "regen": 0.01, "waves": [6, 7, 6], "mouse_hp": 3.0, "mouse_speed": 105.0, "king_hp": 22.0, "prop": "ginger",
		"hint": "hint_wall", "candle": 0.35},
	{"ground": Color(0.68, 0.42, 0.75), "ground2": Color(0.85, 0.6, 0.9), "tint": Color(0.75, 0.72, 0.94),
		"coverage": 0.5, "regen": 0.01, "waves": [7, 8, 8], "mouse_hp": 3.0, "mouse_speed": 110.0, "king_hp": 25.0, "prop": "candy",
		"hint": "hint_combo", "candle": 0.4},
	{"ground": Color(0.94, 0.84, 0.68), "ground2": Color(0.98, 0.92, 0.8), "tint": Color(0.7, 0.7, 0.92),
		"coverage": 0.5, "regen": 0.01, "waves": [8, 9, 10], "mouse_hp": 3.0, "mouse_speed": 115.0, "king_hp": 30.0, "prop": "castle",
		"hint": "hint_final", "candle": 0.45},
]


static func get_level(n: int) -> Dictionary:
	return DATA[clampi(n - 1, 0, DATA.size() - 1)]
