extends RefCounted
## Attack animations, view only. A body's pose for this frame (lean back while winding up, lunge
## on the hit, flinch and flash when struck), plus what is drawn over bodies: sword sweeps with
## a slash crescent (just the crescent for pixel art, which holds its own blade), and claw
## streaks where a zombie lands a smack. Fed by sim events, aged by
## frame time; the sim never reads any of it.

const Pix := preload("res://view/pix.gd")

const STRIKE := 0.1 # seconds a sweep or lunge takes to land
const RECOVER := 0.26 # seconds to settle back
const FLINCH := 0.16
const CLAW := 0.22
const SWORD := {"guard": 1.0, "warden": 1.3} # melee kinds that carry a blade, by blade size
const STEEL := Color("e2e8f0")
const STEEL_DARK := Color("64748b")
const GRIP := Color("7c2d12")
const GOLD := Color("fbbf24")

var _act := {} # attacker id -> {t, dir, ranged}
var _hurt := {} # body id -> {t, dir}
var _claws: Array = [] # {pos (pixels), dir, t}


func event(e: Dictionary, at_px: Vector2, to_px: Vector2) -> void:
	match e.type:
		"strike":
			_act[e.id] = {"t": 0.0, "dir": e.dir, "ranged": false}
			if e.get("target", -1) >= 0:
				_hurt[e.target] = {"t": 0.0, "dir": e.dir}
		"bite":
			if not e.has("id"):
				return
			var d: float = (to_px - at_px).angle()
			_act[e.id] = {"t": 0.0, "dir": d, "ranged": e.ranged}
			if not e.ranged:
				_claws.append({"pos": to_px, "dir": d, "t": 0.0})
			if e.get("target", -1) >= 0:
				_hurt[e.target] = {"t": 0.0, "dir": d}
		"shoot":
			if e.has("id"):
				_act[e.id] = {"t": 0.0, "dir": e.dir, "ranged": true}


func advance(dt: float) -> void:
	for id: int in _act.keys():
		_act[id].t += dt
		if _act[id].t > STRIKE + RECOVER:
			_act.erase(id)
	for id: int in _hurt.keys():
		_hurt[id].t += dt
		if _hurt[id].t > FLINCH:
			_hurt.erase(id)
	for c: Dictionary in _claws:
		c.t += dt
	_claws = _claws.filter(func(c: Dictionary) -> bool: return c.t < CLAW)


func clear() -> void:
	_act.clear()
	_hurt.clear()
	_claws.clear()


## How far into its swing a body is: negative while winding up (-1 fully drawn back), 0..1 while
## the blow lands, 1..2 while it recovers, 2 at rest. `ready` is the sim's wind-up share, 0..1.
func phase(id: int, ready: float) -> float:
	if _act.has(id):
		var t: float = _act[id].t
		return t / STRIKE if t < STRIKE else 1.0 + (t - STRIKE) / RECOVER
	return -ready if ready > 0.0 else 2.0


## Offset (pixels), tilt (radians) and tint for a body this frame; `tile` is one tile in pixels.
func pose(id: int, aim: float, ready: float, tile: float) -> Dictionary:
	var off := Vector2.ZERO
	var tilt := 0.0
	var dir := Vector2.from_angle(aim)
	var lean := signf(cos(aim)) if absf(cos(aim)) > 0.1 else 1.0
	if _act.has(id):
		var a: Dictionary = _act[id]
		var p := phase(id, 0.0)
		var d := Vector2.from_angle(a.dir)
		if a.ranged:
			off -= d * tile * 0.08 * (1.0 - clampf(p, 0.0, 2.0) / 2.0)
		else:
			# Snap forward on the blow, ease back over the recovery.
			var k := _ease_out(p) if p < 1.0 else 1.0 - _ease_in_out(p - 1.0)
			off += d * tile * 0.16 * k
			tilt += lean * 0.22 * k
	elif ready > 0.0:
		off -= dir * tile * 0.07 * ready
		tilt -= lean * 0.16 * ready
	var tint := Color.WHITE
	if _hurt.has(id):
		var h: Dictionary = _hurt[id]
		var k: float = 1.0 - h.t / FLINCH
		off += Vector2.from_angle(h.dir) * tile * 0.07 * k
		tint = Color.WHITE.lerp(Color(1.0, 0.45, 0.45), k * 0.8)
	return {"off": off, "tilt": tilt, "tint": tint}


## The blade of a sword-carrying unit: held low and forward at rest, raised behind while winding
## up, swept through the target on the blow with a slash crescent, then lowered again.
func draw_sword(ci: CanvasItem, id: int, kind: String, c: Vector2, r: float, aim: float, ready: float) -> void:
	var size: float = SWORD.get(kind, 1.0)
	var p := phase(id, ready)
	var rest := aim + 0.75
	var back := aim - 1.5
	var through := aim + 1.05
	var a: float
	if p < 0.0:
		a = lerp_angle(rest, back, _ease_in_out(-p))
	elif p < 1.0:
		a = lerp_angle(back, through, _ease_out(p))
	else:
		a = lerp_angle(through, rest, _ease_in_out(minf(p - 1.0, 1.0)))
	var hand := c + Vector2.from_angle(aim) * r * 0.45 + Vector2(0, r * 0.1)
	var reach := r * 1.35 * size
	if p > 0.0 and p < 1.45:
		var fade := 1.0 if p < 1.0 else 1.0 - (p - 1.0) / 0.45
		var end_a := a if p < 1.0 else through
		_slash(ci, hand, back, end_a, reach * 1.05, fade, size)
	var v := Vector2.from_angle(a)
	var n := v.orthogonal()
	var tip := hand + v * reach
	var root := hand + v * reach * 0.18
	var w := r * 0.09 * size
	ci.draw_line(hand - v * r * 0.18, root, GRIP, w * 1.6, true)
	ci.draw_colored_polygon(PackedVector2Array([root + n * w, tip - v * w * 1.5 + n * w * 0.35, tip, tip - v * w * 1.5 - n * w * 0.35, root - n * w]), STEEL)
	ci.draw_line(root, tip - v * w, Color(1, 1, 1, 0.9), maxf(1.0, w * 0.45), true)
	ci.draw_polyline(PackedVector2Array([root + n * w, tip, root - n * w]), STEEL_DARK, 1.2, true)
	ci.draw_line(root + n * w * 2.6, root - n * w * 2.6, GOLD if kind == "warden" else STEEL_DARK, w * 1.3, true)


## A crescent of light over the swept arc, thick at the leading edge and thin at the tail.
func _slash(ci: CanvasItem, at: Vector2, from: float, to: float, reach: float, fade: float, size: float) -> void:
	var sweep := angle_difference(from, to)
	if absf(sweep) < 0.05 or fade <= 0.0:
		return
	var n := 14
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	for i in n + 1:
		var k := float(i) / n
		var ang := from + sweep * k
		var thick := reach * 0.28 * size * k * k
		outer.append(at + Vector2.from_angle(ang) * reach)
		inner.append(at + Vector2.from_angle(ang) * (reach - thick))
	inner.reverse()
	var pts := outer + inner
	ci.draw_colored_polygon(pts, Color(1, 1, 1, 0.55 * fade))
	ci.draw_polyline(outer, Color(0.85, 0.95, 1.0, 0.9 * fade), 2.0, true)


## Pixel art carries its own blade, so only the sweep shows: a crescent of art pixels over the
## swept arc while the blow lands, thicker at its leading edge.
func draw_slash_px(ci: CanvasItem, id: int, kind: String, c: Vector2, r: float, aim: float, ready: float) -> void:
	var p := phase(id, ready)
	if p <= 0.0 or p >= 1.45:
		return
	var size: float = SWORD.get(kind, 1.0)
	var back := aim - 1.5
	var through := aim + 1.05
	var to := lerp_angle(back, through, _ease_out(p)) if p < 1.0 else through
	var fade := 1.0 if p < 1.0 else 1.0 - (p - 1.0) / 0.45
	var sweep := angle_difference(back, to)
	var reach := r * 1.5 * size
	Pix.arc(ci, c, reach, back + sweep * 0.45, sweep * 0.55, Color(1, 1, 1, 0.9 * fade), 2 if size > 1.0 else 1)
	Pix.arc(ci, c, reach - Pix.T, back, sweep, Color(0.85, 0.95, 1.0, 0.7 * fade))


## Three raking streaks of art pixels where a smack landed.
func draw_claws(ci: CanvasItem, tile: float) -> void:
	for c: Dictionary in _claws:
		var k: float = c.t / CLAW
		var grow := minf(1.0, c.t / 0.05)
		var v := Vector2.from_angle(c.dir + 1.1)
		var side := v.orthogonal()
		for i in 3:
			var mid: Vector2 = c.pos + side * (i - 1) * tile * 0.13 + Vector2.from_angle(c.dir) * tile * -0.1
			var half := tile * 0.28 * (1.0 - absf(i - 1) * 0.25)
			var a := mid - v * half
			var b := mid - v * half + v * half * 2.0 * grow
			Pix.line(ci, a, b, Color(0.55, 0.05, 0.05, 0.85 * (1.0 - k)), 2 if k < 0.5 else 1)
			Pix.line(ci, a, b, Color(1, 0.9, 0.9, 0.9 * (1.0 - k)))


static func _ease_out(k: float) -> float:
	k = clampf(k, 0.0, 1.0)
	return 1.0 - (1.0 - k) * (1.0 - k)


static func _ease_in_out(k: float) -> float:
	k = clampf(k, 0.0, 1.0)
	return k * k * (3.0 - 2.0 * k)
