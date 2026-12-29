extends RefCounted
## The arrow from a unit to where it would go: pieces along a curve, bigger towards a head, after Slay the Spire's. It is aimed anew in every frame
## it is wanted. The tip springs after what it points at and the curve swings after the tip; the pieces flow, and a new colour runs from the head
## back to the tail. With less motion it only stands there. docs/motion.md, Touch.

const Ui := preload("res://view/ui.gd")
const Motion := preload("res://view/motion.gd")

## What it points at says its colour.
const TONES := {"": Color("d8cfc2"), "free": Color("62d17c"), "swap": Color("8fb7f2"), "merge": Color("f2b533"), "level": Color("ffe773"), "eat": Color("f08ac0"), "freeze": Color("7fe0f0"), "sell": Color("ee8a4e"), "bad": Color("a8504a")}
const TIP := [52.0, 0.66] # how its tip follows
const BEND := [17.0, 0.4] # and its middle, which comes late and swings
const BOW := 0.2 # how far it bends upwards, for its length
const PIECE := 25.0 # HUD units, the one next to the head
const HEAD := 46.0
const LAST := 0.5 # how much smaller the first is
const APART := 0.78 # from one to the next, for its size
const FLOW := 1.5 # pieces a second that come out of the unit
const RUNS := 0.13 # seconds a colour takes from the head to the tail
const GOES := 0.15 # and all of it to be gone

## The shapes, pointing right, in a cell from -1 to 1.
const CHEVRON := [Vector2(-0.62, -0.62), Vector2(0.02, -0.62), Vector2(0.62, 0.0), Vector2(0.02, 0.62), Vector2(-0.62, 0.62), Vector2(-0.06, 0.0)]
const POINT := [Vector2(-0.66, -0.74), Vector2(0.78, 0.0), Vector2(-0.66, 0.74), Vector2(-0.3, 0.0)]
const CELL := 72

static var _art: ImageTexture

var tone := "" # what it says now
var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _tip := Vector2.ZERO # where the springs are
var _mid := Vector2.ZERO
var _seen := -INF # when it was last aimed
var _over := {} # how it went: {t, hit}, while it is on its way out
var _old := Color.WHITE # the colour before this one
var _turned := -INF # and when it went


func up() -> bool:
	return Motion.now - _seen < Motion.BREAK


## Points it from `from` to `to`, for this frame.
func aim(from: Vector2, to: Vector2, says := "") -> void:
	if not up():
		tone = says
		_old = TONES[says]
		_turned = -INF
		for k: Array in [["x", from.x], ["y", from.y]]:
			Motion.put(["arrow", k[0]], k[1])
			Motion.put(["arrow mid", k[0]], k[1])
		Motion.put("arrow head", 0.0)
	if says != tone:
		_old = _colour(1.0)
		tone = says
		_turned = Motion.now
		if says != "":
			Motion.kick("arrow head", 3.0 if says == "bad" else 9.0 if says == "level" else 6.0)
	_over = {}
	_seen = Motion.now
	_from = from
	_to = to
	var mid := _middle(from, to)
	if Motion.full():
		_tip = Vector2(Motion.to(["arrow", "x"], to.x, TIP), Motion.to(["arrow", "y"], to.y, TIP))
		_mid = Vector2(Motion.to(["arrow mid", "x"], mid.x, BEND), Motion.to(["arrow mid", "y"], mid.y, BEND))
	else:
		_tip = to
		_mid = mid


## Ends it: into what it pointed at if that took the unit, else back to where it came from.
func let_go(hit: bool) -> void:
	if up():
		_over = {"t": Motion.now, "hit": hit}
		_seen = -INF


## What it bends towards: over the middle, less so the steeper it goes, so that it never jumps from one side to the other.
func _middle(a: Vector2, b: Vector2) -> Vector2:
	var d := b - a
	var far := maxf(1.0, d.length())
	return (a + b) / 2.0 + Vector2(d.y, -d.x) / far * (d.x / far) * far * BOW


func _colour(u: float) -> Color:
	var t := (Motion.now - _turned) / RUNS
	return _old.lerp(TONES[tone], clampf((t - (1.0 - u) * 0.7) / 0.3, 0.0, 1.0)) if Motion.full() else TONES[tone]


func draw(ci: CanvasItem) -> void:
	var from := 0.0 # how much of it, from the tail, is gone
	var seen := 1.0
	var tip := _tip
	var mid := _mid
	if not up():
		if _over.is_empty():
			return
		var k: float = (Motion.now - float(_over.t)) / GOES
		if k >= 1.0 or not Motion.full():
			_over = {}
			return
		k = 1.0 - pow(1.0 - k, 2.0)
		if _over.hit:
			from = k
			tip = tip.lerp(_to, k)
		else:
			tip = tip.lerp(_from, k)
			mid = mid.lerp(_from, k)
			seen = 1.0 - k
	_draw_curve(ci, _from, mid, tip, from, seen)


func _draw_curve(ci: CanvasItem, a: Vector2, c: Vector2, b: Vector2, gone: float, seen: float) -> void:
	# The curve in short straight ends, to walk along it by length.
	var at := PackedVector2Array()
	var far := PackedFloat32Array([0.0])
	for i in 25:
		var t := i / 24.0
		at.append(a.lerp(c, t).lerp(c.lerp(b, t), t))
		if i > 0:
			far.append(far[-1] + at[i].distance_to(at[i - 1]))
	var long := far[-1]
	var big := clampf(long / 90.0, 0.0, 1.0) * (1.0 if Ui.low else 1.06)
	if big < 0.05:
		return
	var head := HEAD * big * (1.0 + Motion.to("arrow head", 0.0, [24.0, 0.32]) + (0.05 * sin(Motion.now * 11.0) * Motion.amount() if tone == "level" else 0.0)) * (0.86 if tone == "bad" else 1.0)
	var flow := fposmod(Motion.now * FLOW, 1.0) if Motion.full() else 0.0
	var pieces: Array = []
	# They stand closer the smaller they are. How far the `n`th is from the tail is worked out for any n, or they would jerk as they flow.
	var least := PIECE * big * LAST
	var more := PIECE * big * (1.0 - LAST)
	var end := long - head * 0.42
	for i in 60:
		var n := i + 1.0 - flow
		var d := long * ((least + more * end / long) * exp(-more * APART / long * n) - least) / more
		if d < 4.0:
			break
		var u := d / long
		# A new one fades in at the tail, one that has arrived goes under the head.
		pieces.append([d, least + more * u, clampf(d / 34.0, 0.0, 1.0) * clampf((end - d) / 9.0, 0.0, 1.0) * clampf((u - gone) * 8.0, 0.0, 1.0)])
	pieces.reverse()
	for p: Array in pieces:
		if p[2] > 0.01:
			_put(ci, _along(at, far, p[0]), p[1], 0, Color(_colour(p[0] / long), p[2] * seen))
	var last := _along(at, far, maxf(0.0, long - head * 0.39))
	# The head looks where the end of the curve goes, not only its last bit.
	last[1] = (b - _along(at, far, maxf(0.0, long - head))[0]).angle()
	_put(ci, last, head, 1, Color(_colour(1.0), seen * clampf((1.0 - gone) * 4.0, 0.0, 1.0)))


## Where the curve is after `d`, and which way it goes there.
func _along(at: PackedVector2Array, far: PackedFloat32Array, d: float) -> Array:
	var i := clampi(far.bsearch(d), 1, far.size() - 1)
	var bit := maxf(0.001, far[i] - far[i - 1])
	return [at[i - 1].lerp(at[i], (d - far[i - 1]) / bit), (at[i] - at[i - 1]).angle()]


func _put(ci: CanvasItem, where: Array, size: float, shape: int, col: Color) -> void:
	ready()
	Ui.push(ci, Transform2D(where[1], where[0]))
	ci.draw_texture_rect_region(_art, Rect2(-Vector2.ONE * size / 2.0, Vector2.ONE * size), Rect2(shape * CELL, 0, CELL, CELL), col)
	Ui.pop(ci)


# --- its shapes ---

static func ready() -> void:
	if _art == null:
		_art = _paint()


## Both shapes side by side, white in an ink rim: the colour they are drawn in leaves the ink dark. All pieces come out of one picture, so they are
## one call to the card.
static func _paint() -> ImageTexture:
	var img := Image.create_empty(CELL * 2, CELL, false, Image.FORMAT_RGBA8)
	var px := 2.0 / CELL
	for shape in 2:
		var points: Array = [CHEVRON, POINT][shape]
		var rim: float = [0.17, 0.12][shape]
		var fat: float = [0.1, 0.08][shape] # how round its corners are
		for y in CELL:
			for x in CELL:
				var p := Vector2((x + 0.5) * px - 1.0, (y + 0.5) * px - 1.0)
				var d := _far_from(p, points) - fat
				var fill := clampf(0.5 - d / px, 0.0, 1.0)
				var ink := clampf(0.5 - (d - rim) / px, 0.0, 1.0)
				# Its lower half is a shade darker: flat, but not dull.
				var col := Ui.INK.lerp(Color.WHITE if p.y < 0.0 else Color(0.86, 0.86, 0.86), fill)
				img.set_pixel(shape * CELL + x, y, Color(col, ink))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## How far `p` is outside a polygon, less than 0 inside.
static func _far_from(p: Vector2, points: Array) -> float:
	var best := INF
	var inside := false
	for i in points.size():
		var a: Vector2 = points[i]
		var b: Vector2 = points[i - 1]
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)))
		if (a.y > p.y) != (b.y > p.y) and p.x < (b.x - a.x) * (p.y - a.y) / (b.y - a.y) + a.x:
			inside = not inside
	return -best if inside else best
