extends RefCounted
## The mission's small map, bottom left: the ground once as a picture, and everybody on it as dots.

const Ui := preload("res://view/ui.gd")
const Works := preload("res://sim/mission_works.gd")

const ROCK := Color("1c1a18")
const OURS := Color("4ade80")
const WORKER := Color("2f9e6b")
const HOUSE := Color("7dd3fc")
const THEIRS := Color("ef4444")
const ASLEEP := Color("8a3b57")
const CHIPS := Color("f98d2b")
const OIL := Color("2f93a4")
const FIRE := Color("ffdd5c")
const RIFT := Color("a855f7")

var v: Node2D
var rect := Rect2() # where the map itself was last drawn, HUD units
var _ground: Texture2D


## The ground of a new mission, painted with its land (view/land.gd).
func paint(_sim: RefCounted, picture: Texture2D) -> void:
	_ground = picture


## The tile under a point of the HUD.
func tile_at(p: Vector2) -> Vector2:
	return (p - rect.position) / rect.size * Vector2(v.sim.size)


func draw(ui: Node2D, box: Rect2) -> void:
	var sim = v.sim
	Ui.slot(ui, box, Ui.INK, ROCK)
	var room := box.grow(-2.0)
	var k := Vector2.ONE * minf(room.size.x / sim.size.x, room.size.y / sim.size.y)
	rect = Rect2(room.get_center() - Vector2(sim.size) * k / 2.0, Vector2(sim.size) * k)
	if _ground != null:
		ui.draw_texture_rect(_ground, rect, false)
	var dot := func(p: Vector2, n: float, col: Color) -> void:
		ui.draw_rect(Rect2(rect.position + p * k - Vector2.ONE * n / 2.0, Vector2.ONE * n), col)
	for l: Array in sim.lights():
		_disc(ui, rect.position + l[0] * k, l[1] * k.x, Color(FIRE, 0.13))
	for s: Dictionary in sim.seams:
		if s.left > 0:
			dot.call(s.pos, 2.5, CHIPS if s.what == "chips" else OIL)
	for g: String in sim.gates:
		dot.call(sim.gates[g], 5.0 if g == "wound" else 3.0, RIFT)
	for b: Dictionary in sim.bugs:
		dot.call(b.pos, 2.0 if b.has("asleep") else 2.6, ASLEEP if b.has("asleep") else THEIRS)
	for u: Dictionary in sim.units:
		var w: bool = u.kind == sim.who.worker.kind
		dot.call(u.pos, 2.0 if w else 3.0, WORKER if w else OURS)
	for t: Dictionary in sim.turrets:
		if t.get("of", "") != "lantern":
			dot.call(t.pos, {"core": 8.0, "works": 5.0}.get(t.get("of", ""), 3.0), HOUSE)
	for b: Dictionary in sim.beacons:
		dot.call(b.pos, 5.0, FIRE if b.lit else Color("6b635a"))
	var blink: bool = fmod(v._time, 0.6) < 0.35
	for b: Dictionary in sim.bonuses:
		if b.state == "open" and blink:
			_disc(ui, rect.position + sim._spot(b.at) * k, 5.0, FIRE, true)
	dot.call(sim.lantern.pos, 8.0, Ui.INK)
	dot.call(sim.lantern.pos, 6.0, FIRE)
	# Where a raid is about to come up, and where the fighting is.
	for r: Dictionary in sim.raids:
		var p: Vector2 = rect.position + sim.gates[r.gate] * k
		var q: float = 1.0 - fmod(v._time, 0.9) / 0.9
		_ring(ui, p, 4.0 + 12.0 * q, THEIRS)
		if blink:
			dot.call(sim.gates[r.gate], 6.0, THEIRS)
	for a: Dictionary in v.alarms:
		var q: float = fmod(a.t, 0.8) / 0.8
		_ring(ui, rect.position + a.pos * k, 14.0 * (1.0 - q) + 3.0, Color(THEIRS, 1.0 - a.t / 4.0))
	# What the screen shows.
	var a: Vector2 = rect.position + v.board_at(v._open_view().position) * k
	var b: Vector2 = rect.position + v.board_at(v._open_view().end) * k
	Ui.frame(ui, Rect2(a, b - a).intersection(rect), Color(Ui.TEXT, 0.9))


## A filled circle in whole UI pixels, or a square on its corner.
func _disc(ui: Node2D, c: Vector2, r: float, col: Color, corner := false) -> void:
	var n := maxi(1, roundi(r / Ui.P))
	c = Ui.snap(c)
	for y in range(-n, n + 1):
		var w := n - absi(y) if corner else roundi(sqrt(n * n - y * y))
		ui.draw_rect(Rect2(c + Vector2(-w - 0.5, y - 0.5) * Ui.P, Vector2(2 * w + 1, 1) * Ui.P), col)


## A circle's outline in whole UI pixels.
func _ring(ui: Node2D, c: Vector2, r: float, col: Color) -> void:
	c = Ui.snap(c)
	var seen := {}
	for i in ceili(r * 4.0):
		var p := (Vector2.from_angle(i * TAU / ceili(r * 4.0)) * r / Ui.P).round()
		if not seen.has(p):
			seen[p] = true
			ui.draw_rect(Rect2(c + (p - Vector2(0.5, 0.5)) * Ui.P, Vector2.ONE * Ui.P), col)
