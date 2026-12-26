extends RefCounted
## The small map of a match, bottom left: the land as a strip, and everybody on it as dots.

const Ui := preload("res://view/ui.gd")

const ROCK := Color("1c1a18")
const OURS := Color("4ade80")
const THEIRS := Color("ef4444")

var v: Node2D
var rect := Rect2() # where the map itself was last drawn, HUD units
var _ground: Texture2D


## The ground of a new mission, painted with its land (view/land.gd).
func paint(_sim: RefCounted, picture: Texture2D) -> void:
	_ground = picture


## The tile under a point of the HUD.
func tile_at(p: Vector2) -> Vector2:
	return (p - rect.position) / rect.size * Vector2(v.sim.size)


## How high it is drawn at this width.
func high(wide: float) -> float:
	return roundf((wide - 4.0) * v.sim.size.y / v.sim.size.x) + 4.0


func draw(ui: Node2D, box: Rect2) -> void:
	var m = v.m
	Ui.slot(ui, box, Ui.INK, ROCK)
	var room := box.grow(-2.0)
	var k := Vector2.ONE * minf(room.size.x / m.size.x, room.size.y / m.size.y)
	rect = Rect2(room.get_center() - Vector2(m.size) * k / 2.0, Vector2(m.size) * k)
	if _ground != null:
		ui.draw_texture_rect(_ground, rect, false)
	var dot := func(p: Vector2, n: float, col: Color) -> void:
		ui.draw_rect(Rect2(rect.position + p * k - Vector2.ONE * n / 2.0, Vector2.ONE * n), col)
	for s in [m, m.rival]:
		var col: Color = OURS if s == m else THEIRS
		for t: Dictionary in s.turrets:
			dot.call(t.pos, {"core": 8.0, "bunker": 6.0, "house": 5.0}.get(t.get("of", ""), 2.6), col.darkened(0.35))
	# Theirs as far as we see them.
	for b: Dictionary in m.bugs:
		if b.body.has("rank"):
			dot.call(b.pos, 3.0, THEIRS)
	for u: Dictionary in m.units:
		dot.call(u.pos, 3.0, OURS)
	for a: Dictionary in v.alarms:
		var q: float = fmod(a.t, 0.8) / 0.8
		_ring(ui, rect.position + a.pos * k, 14.0 * (1.0 - q) + 3.0, Color(THEIRS, 1.0 - a.t / 4.0))
	# What the screen shows.
	var a: Vector2 = rect.position + v.board_at(v._open_view().position) * k
	var b: Vector2 = rect.position + v.board_at(v._open_view().end) * k
	Ui.frame(ui, Rect2(a, b - a).intersection(rect), Color(Ui.TEXT, 0.9))


## A circle's outline in whole UI pixels.
func _ring(ui: Node2D, c: Vector2, r: float, col: Color) -> void:
	c = Ui.snap(c)
	var seen := {}
	for i in ceili(r * 4.0):
		var p := (Vector2.from_angle(i * TAU / ceili(r * 4.0)) * r / Ui.P).round()
		if not seen.has(p):
			seen[p] = true
			ui.draw_rect(Rect2(c + (p - Vector2(0.5, 0.5)) * Ui.P, Vector2.ONE * Ui.P), col)
