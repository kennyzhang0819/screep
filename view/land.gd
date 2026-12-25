extends RefCounted
## A mission's land on screen: the picture tools/maps/ painted, a small one for the minimap, and the lamps that stand
## among the troops and shine at night. Where they are comes with the mission's plan.

const Rich := preload("res://view/rich.gd")

const N := 16 # art pixels to a tile
const T := 3.0 # board units per art pixel
const TILE := 48.0
const VOID := Color("11100f") # as the void in tools/maps/terrain.py
const SHINES := {"lamp": [2.7, 1.5], "torch": [1.4, 0.0]} # how far a light shines at night, and how high over its foot, in tiles; a torch is part of the picture

var deck: Texture2D
var mini: Texture2D
var pad := 0 # tiles of void painted round the map
var things: Array = [] # {kind, at (its middle, board units), low (how far down it stands, tiles), from, box}
var lamps: Array = [] # [where, how far] in tiles


func open(plan: Dictionary) -> void:
	deck = Rich._load("maps/%s.png" % plan.map)
	mini = Rich._load("maps/%s_mini.png" % plan.map)
	pad = int(plan.pad)
	things.clear()
	lamps.clear()
	for d: Array in plan.decor:
		if SHINES.has(d[0]):
			lamps.append([Vector2(d[1], d[2] - SHINES[d[0]][1]), SHINES[d[0]][0]])
		if not Rich.has(d[0]):
			continue
		var e: Dictionary = Rich._info[d[0]]
		var at := (Vector2(d[1], d[2]) * N).round() * T - Vector2(0.0, (float(e.n) / 2.0 - 1.0) * T)
		things.append({"kind": d[0], "at": at, "low": d[2] - 0.4, "from": things.size() * 7 % 24, "box": Rect2(at - Vector2.ONE * e.cell * T / 2.0, Vector2.ONE * e.cell * T)})


func draw(ci: CanvasItem, d: Dictionary, time: float, base: Transform2D) -> void:
	Rich.draw(ci, d.kind, "idle", int(time * 8.0) + d.from, d.at, false, base)
