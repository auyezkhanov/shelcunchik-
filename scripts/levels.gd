class_name Levels
extends RefCounted
## Per-level settings: the mini-game ("mode", see scripts/modes), the look of the location
## ("look" overrides Stage.BASE_LOOK: sky, key light, ambient, haze),
## and tuning. For the snowball battle, waves are lists of mouse counts and the King comes
## after the last wave; with no waves the King comes at once (the final boss fight).

const DATA := [
	{"look": {"top": Color(0.16, 0.1, 0.35), "horizon": Color(0.95, 0.55, 0.7), "key": Color(1.0, 0.9, 0.86), "key_energy": 0.8, "ambient": Color(0.62, 0.5, 0.95), "ambient_energy": 0.31, "fog": Color(0.55, 0.4, 0.7), "aurora": Color(0.9, 0.3, 0.6)},
		"mode": "battle", "ground": Color(0.86, 0.55, 0.63), "ground2": Color(0.98, 0.86, 0.9), "tint": Color(0.78, 0.8, 0.98),
		"coverage": 0.62, "regen": 0.012, "waves": [3, 4, 4], "mouse_hp": 2.0, "mouse_speed": 85.0, "king_hp": 12.0, "prop": "lollipop"},
	{"look": {"top": Color(0.0, 0.04, 0.1), "horizon": Color(0.08, 0.3, 0.4), "key": Color(0.86, 0.95, 1.0), "key_energy": 0.9, "ambient": Color(0.3, 0.6, 0.85), "fog": Color(0.08, 0.22, 0.32), "aurora": Color(0.1, 1.0, 0.5)},
		"mode": "bowling", "cam": {"offset": Vector3(0, 9.5, 15.0), "fov": 40.0}, "fence": "fir",
		 "ground": Color(0.22, 0.42, 0.32), "ground2": Color(0.3, 0.52, 0.38), "tint": Color(0.72, 0.78, 0.95),
		"coverage": 0.58, "regen": 0.012, "waves": [4, 4, 5], "mouse_hp": 2.0, "mouse_speed": 95.0, "king_hp": 16.0, "prop": "fir",
		"hint": "hint_roll"},
	{"look": {"top": Color(0.14, 0.12, 0.38), "horizon": Color(1.0, 0.55, 0.25), "key": Color(1.0, 0.82, 0.6), "key_rot": Vector3(-38, -52, 0), "ambient": Color(0.5, 0.5, 0.95), "fog": Color(0.75, 0.45, 0.4), "aurora": Color(0, 0, 0)},
		"mode": "crossing", "cam": {"offset": Vector3(0, 16.5, 8.5), "fov": 42.0}, "fence": "rock",
		 "ground": Color(0.95, 0.58, 0.22), "ground2": Color(1.0, 0.75, 0.4), "tint": Color(0.8, 0.76, 0.92),
		"coverage": 0.55, "regen": 0.011, "waves": [5, 6, 4], "mouse_hp": 2.0, "mouse_speed": 100.0, "king_hp": 18.0, "prop": "orange",
		"hint": "hint_melt", "candle": 0.4},
	{"look": {"top": Color(0.1, 0.3, 0.55), "horizon": Color(1.0, 0.92, 0.6), "key": Color(1.0, 0.95, 0.82), "key_energy": 0.78, "ambient": Color(0.4, 0.62, 1.0), "ambient_energy": 0.28, "fog": Color(0.3, 0.5, 0.68), "aurora": Color(0, 0, 0)},
		"mode": "rink", "cam": {"offset": Vector3(0, 15.0, 10.0), "fov": 44.0}, "fence": "none",
		 "ground": Color(0.95, 0.9, 0.45), "ground2": Color(0.85, 0.95, 0.6), "tint": Color(0.74, 0.8, 0.96),
		"coverage": 0.55, "regen": 0.011, "waves": [5, 7, 5], "mouse_hp": 2.0, "mouse_speed": 100.0, "king_hp": 20.0, "prop": "lemon",
		"hint": "hint_ice", "candle": 0.5},
	{"look": {"top": Color(0.05, 0.03, 0.14), "horizon": Color(0.55, 0.28, 0.3), "key": Color(1.0, 0.85, 0.68), "key_energy": 0.85, "ambient": Color(0.5, 0.42, 0.8), "fog": Color(0.3, 0.2, 0.32)},
		"mode": "fortress", "cam": {"offset": Vector3(0, 11.5, 13.5), "fov": 43.0}, "fence": "present",
		 "ground": Color(0.62, 0.38, 0.2), "ground2": Color(0.75, 0.5, 0.3), "tint": Color(0.76, 0.75, 0.92),
		"coverage": 0.52, "regen": 0.01, "waves": [6, 7, 6], "mouse_hp": 2.0, "mouse_speed": 105.0, "king_hp": 22.0, "prop": "ginger",
		"hint": "hint_wall", "candle": 0.35},
	{"look": {"top": Color(0.12, 0.04, 0.3), "horizon": Color(0.8, 0.4, 0.85), "key": Color(1.0, 0.88, 0.96), "key_energy": 0.82, "ambient": Color(0.62, 0.45, 0.95), "ambient_energy": 0.31, "fog": Color(0.5, 0.3, 0.62), "aurora": Color(0.9, 0.3, 0.9)},
		"mode": "sled", "cam": {"offset": Vector3(0, 10.0, 14.0), "fov": 48.0}, "fence": "none",
		 "ground": Color(0.68, 0.42, 0.75), "ground2": Color(0.85, 0.6, 0.9), "tint": Color(0.75, 0.72, 0.94),
		"coverage": 0.5, "regen": 0.01, "waves": [7, 8, 8], "mouse_hp": 3.0, "mouse_speed": 110.0, "king_hp": 25.0, "prop": "candy",
		"hint": "hint_combo", "candle": 0.4},
	{"look": {"top": Color(0.03, 0.0, 0.07), "horizon": Color(0.45, 0.1, 0.18), "key": Color(0.82, 0.86, 1.0), "key_energy": 0.85, "ambient": Color(0.55, 0.3, 0.6), "ambient_energy": 0.4, "fog": Color(0.25, 0.08, 0.16), "aurora": Color(1.0, 0.15, 0.2)},
		"mode": "battle", "cam": {"offset": Vector3(0, 12.0, 13.5), "fov": 46.0}, "fence": "rock",
		"ground": Color(0.5, 0.2, 0.28), "ground2": Color(0.62, 0.3, 0.36), "tint": Color(0.7, 0.7, 0.92),
		"coverage": 0.5, "regen": 0.01, "waves": [], "mouse_hp": 2.0, "mouse_speed": 110.0, "king_hp": 32.0, "prop": "castle",
		"hint": "hint_final", "candle": 0.45, "summon": 10.0},
]


static func get_level(n: int) -> Dictionary:
	return DATA[clampi(n - 1, 0, DATA.size() - 1)]
