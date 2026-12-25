extends RefCounted
## A mission's land on screen: the picture tools/maps/ painted, a small one for the minimap, and the decorations
## that stand among the troops. What they are and where comes with the mission's plan.

const Rich := preload("res://view/rich.gd")

const N := 16 # art pixels to a tile
const T := 3.0 # board units per art pixel
const TILE := 48.0
const VOID := Color("0c0b0d")
## How far a decoration shines at night, in tiles, and how high over its foot.
const SHINES := {"lamp": [2.7, 1.5], "brazier": [2.4, 0.8], "furnace": [2.6, 0.5], "wayside": [1.8, 0.9], "candles": [1.4, 0.3], "signal": [1.2, 1.5], "mushrooms": [1.1, 0.4], "blight_sac": [1.5, 0.7]}
const SLOW := {"grass_a": 2.2, "grass_b": 2.0, "reeds": 2.2, "mushrooms": 3.0, "blight_sac": 5.0, "banner": 6.0, "signal": 3.0, "crane": 4.0} # frames a second; the rest play at 8

var deck: Texture2D
var mini: Texture2D
var moves: Texture2D # the mask for view/shimmer.gd
var pad := 0 # tiles of wilds painted round the map
var things: Array = [] # {kind, at (its middle, board units), low (how far down it stands, tiles), flip, fps, from, box}
var lamps: Array = [] # [where, how far] in tiles


func open(plan: Dictionary) -> void:
	var name: String = plan.map
	deck = Rich._load("maps/%s.png" % name)
	mini = Rich._load("maps/%s_mini.png" % name)
	moves = Rich._load("maps/%s_moves.png" % name)
	pad = int(plan.pad)
	things.clear()
	lamps.clear()
	for i in plan.decor.size():
		var d: Array = plan.decor[i]
		var foot := (Vector2(d[1], d[2]) * N).round() * T
		if SHINES.has(d[0]):
			lamps.append([Vector2(d[1], d[2] - SHINES[d[0]][1]), SHINES[d[0]][0]])
		if not Rich.has(d[0]):
			continue
		var e: Dictionary = Rich._info[d[0]]
		var at := foot - Vector2(0.0, (float(e.n) / 2.0 - 1.0) * T)
		things.append({"kind": d[0], "at": at, "low": d[2] - 0.4, "flip": d[3] == 1, "fps": SLOW.get(d[0], 8.0), "from": float(i * 7 % 24), "box": Rect2(at - Vector2.ONE * e.cell * T / 2.0, Vector2.ONE * e.cell * T)})


func draw(ci: CanvasItem, d: Dictionary, time: float, base: Transform2D) -> void:
	Rich.draw(ci, d.kind, "idle", int(time * d.fps + d.from), d.at, d.flip, base)
