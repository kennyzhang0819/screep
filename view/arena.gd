extends RefCounted
## The looks of a round's land (tools/maps/arenas.py): one ground, six arenas, in turn. What moves in them
## is drawn here; it is only for show.

const Pix := preload("res://view/pix.gd")

const T := Pix.T
const ALL := ["grove", "basalt", "snow", "strand", "autumn", "geode"]
const VOID := {"grove": Color("0a100b"), "basalt": Color("0e0b0c"), "snow": Color("0b1018"), "strand": Color("07141a"), "autumn": Color("120c0a"), "geode": Color("0d0914")}
## name -> [how many, their colours, tiles a second across, and down]
const MOTES := {
	"grove": [34, [Color("d9f08a"), Color("8fc46a")], 0.25, 0.08],
	"basalt": [26, [Color("e8803a"), Color("8a4a34")], 0.12, -0.35],
	"snow": [70, [Color("eef7ff"), Color("a9c0d2")], 0.22, 0.75],
	"strand": [34, [Color("cfe8e0"), Color("7fb8b0")], 0.6, 0.12],
	"autumn": [30, [Color("e08a34"), Color("b8481f")], 0.45, 0.4],
	"geode": [28, [Color("e4ccf6"), Color("9a78c4")], 0.06, -0.08],
}


static func of_round(n: int) -> String:
	return ALL[(n - 1) % ALL.size()]


## Fireflies, embers, snow, spray, leaves or dust over a land of `size` tiles, and the same again on every side of it as far as `view` (board units) shows.
static func draw(ci: CanvasItem, name: String, size: Vector2, tile: float, time: float, view: Rect2) -> void:
	var m: Array = MOTES[name]
	var room := size + Vector2(8, 10)
	for i in int(m[0]):
		var h := absi(hash(i * 7919 + 13))
		var from := Vector2(h % 1000 / 1000.0 * room.x, h / 1000 % 1000 / 1000.0 * room.y)
		var fast := 0.6 + h / 7 % 100 / 120.0
		var p := from + Vector2(m[2], m[3]) * time * fast + Vector2(sin(time * 0.9 * fast + i), cos(time * 0.7 * fast + i * 2.0)) * 0.35
		p = Vector2(fposmod(p.x, room.x), fposmod(p.y, room.y)) - Vector2(4, 6)
		var glow := 0.5 + 0.5 * sin(time * (1.3 + fast) + i * 1.7)
		var col := Color(m[1][i % 2], 0.15 + 0.55 * glow)
		var lo := ((view.position / tile - p) / room).ceil()
		var hi := ((view.end / tile - p) / room).floor()
		for y in range(int(lo.y), int(hi.y) + 1):
			for x in range(int(lo.x), int(hi.x) + 1):
				Pix.dot(ci, (p + Vector2(x, y) * room) * tile, 1, col)
