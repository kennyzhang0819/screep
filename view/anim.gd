extends RefCounted
## Attack animations, view only. A body's pose for this frame (lean back while winding up, lunge
## on the hit, flinch and flash when struck), plus what is drawn over bodies: sword sweeps with
## a slash crescent (just the crescent for pixel art, which holds its own blade), and claw
## streaks where a zombie lands a smack. Fed by sim events, aged by
## frame time; the sim never reads any of it.

const Pix := preload("res://view/pix.gd")
const Rich := preload("res://view/rich.gd")
const D := preload("res://sim/squad_defs.gd")

const HIVE_ID := -7 # the hive fires without an id of its own
const STRIKE := 0.1 # seconds a sweep or lunge takes to land
const RECOVER := 0.26 # seconds to settle back
const FLINCH := 0.16
const CLAW := 0.22
const SWORD := {"guard": 1.0, "bulwark": 1.0, "berserker": 1.25, "warden": 1.3} # melee kinds that carry a blade, by blade size
const STEEL := Color("e2e8f0")
const STEEL_DARK := Color("64748b")
const GRIP := Color("7c2d12")
const GOLD := Color("fbbf24")
const CAST := 0.16 # seconds an unarmed caster winds up before its throw shows
const PLANT := 0.24 # seconds of the stomp when a unit takes up Hold
const SETTLE := 0.8 # seconds the fresh crack takes to fade to the lasting stance mark

const SHOW := {"cast": 0.56, "call": 0.6} # seconds of a clip that is played once, over whatever else a body does: an ability, a war cry
const LANDS := 0.14 # seconds into a cast at which its fifth frame comes: the foot is down
var _shows := {} # body id -> {clip, t}
var _act := {} # attacker id -> {t, dir, ranged}
var _hurt := {} # body id -> {t, dir}
var _claws: Array = [] # {pos (pixels), dir, t}
var _held := {} # unit id -> {t, side}: how long it has stood on Hold, and the side it planted toward


var painter: RefCounted # RustPaint, if it draws: it is told of every blow, and ages them as advance() does
var seat := 0 # whose blows these are, for it


func begin(id: int, dir: float, ranged: bool, t := 0.0, wind_only := false) -> void:
	_act[id] = {"t": t, "dir": dir, "ranged": ranged}
	if wind_only:
		_act[id].wind_only = true
	if painter != null:
		painter.act(seat, id, t, dir, ranged, wind_only)


## Plays a clip of SHOW once, if the kind has it, until its foot is down in `lands` seconds.
func play(id: int, kind: String, clip_: String, lands := LANDS) -> bool:
	if not Rich.has(kind) or Rich.count(kind, clip_) == 0:
		return false
	_shows[id] = {"clip": clip_, "t": 0.0, "pace": LANDS / lands}
	if painter != null:
		painter.play(seat, id, clip_ == "call", LANDS / lands)
	return true


## Which frame of `n` a clip of SHOW is at.
static func shown(clip_: String, t: float, n: int) -> int:
	if clip_ == "cast" and n > 4:
		return mini(3, int(t / LANDS * 4.0)) if t < LANDS else mini(n - 1, 4 + int((t - LANDS) / (SHOW.cast - LANDS) * (n - 4)))
	return mini(n - 1, int(t / SHOW[clip_] * n))


func stop(id: int) -> void:
	if _act.erase(id) and painter != null:
		painter.stop(seat, id)


func _wince(id: int, dir: float) -> void:
	_hurt[id] = {"t": 0.0, "dir": dir}
	if painter != null:
		painter.hurt(seat, id, dir)


func event(e: Dictionary, at_px: Vector2, to_px: Vector2) -> void:
	match e.type:
		"strike":
			begin(e.id, e.dir, false)
			if e.get("target", -1) >= 0:
				_wince(e.target, e.dir)
		"bite":
			if not e.has("id"):
				return
			var d: float = (to_px - at_px).angle()
			begin(e.id, d, e.ranged)
			if not e.ranged:
				_claws.append({"pos": to_px, "dir": d, "t": 0.0})
			if e.get("target", -1) >= 0:
				_wince(e.target, d)
		"cast":
			if play(e.id, e.kind, "cast", e.get("lands", LANDS)):
				return
			# Units with no gun keep their blow for casting.
			if Rich.has(e.kind) and D.UNITS.has(e.kind) and D.UNITS[e.kind].get("dmg", 0.0) <= 0.0 and Rich.count(e.kind, "hit") > 0:
				# An abductor only winds up: its blow has a tongue drawn in, and the real one is drawn by kits.gd.
				begin(e.id, (e.pos - e.from).angle(), true, -CAST, e.ability == "abduct")
		"shoot":
			if e.get("drone", false):
				return
			if e.has("id"):
				begin(e.id, e.dir, true)
			elif e.kind == "hive":
				_act[HIVE_ID] = {"t": 0.0, "dir": e.dir, "ranged": true}
		"sweep":
			if e.has("id"):
				begin(e.id, ((e.a + e.b) / 2.0 - e.pos).angle(), true)
		"zap", "laser", "line", "yamato":
			begin(e.id, (e.to - e.pos).angle(), true)


func advance(dt: float) -> void:
	if painter != null and seat == 0: # it ages those of both sides
		painter.age(dt)
	for id: int in _act.keys():
		_act[id].t += dt
		if _act[id].t > STRIKE + RECOVER or _act[id].t >= 0.0 and _act[id].get("wind_only", false):
			_act.erase(id)
	for id: int in _hurt.keys():
		_hurt[id].t += dt
		if _hurt[id].t > FLINCH:
			_hurt.erase(id)
	for id: int in _shows.keys():
		_shows[id].t += dt * (_shows[id].pace if _shows[id].t < LANDS else 1.0)
		if _shows[id].t >= SHOW[_shows[id].clip]:
			_shows.erase(id)
	for c: Dictionary in _claws:
		c.t += dt
	_claws = _claws.filter(func(c: Dictionary) -> bool: return c.t < CLAW)
	for h: Dictionary in _held.values():
		h.t += dt


func clear() -> void:
	if painter != null:
		painter.calm(seat)
	_act.clear()
	_shows.clear()
	_hurt.clear()
	_claws.clear()
	_held.clear()


## How far into its swing a body is: negative while winding up (-1 fully drawn back), 0..1 while
## the blow lands, 1..2 while it recovers, 2 at rest. `ready` is the sim's wind-up share, 0..1.
func phase(id: int, ready: float) -> float:
	if _act.has(id):
		var t: float = _act[id].t
		return t / STRIKE if t < STRIKE else 1.0 + (t - STRIKE) / RECOVER
	return -ready if ready > 0.0 else 2.0


## Which attack pose a body's sprite shows: 2 the wind-up, 1 the blow (from the hit until half
## its recovery, or all along while `busy`: streaming, healing, holding aim between shots), else 0.
func attack_pose(id: int, ready: float, busy: bool) -> int:
	var p := phase(id, ready)
	if p < 0.0:
		return 2
	if p < 1.5 or busy:
		return 1
	return 0


const LIFTS := 0.4 # how far through its rest a heavy weapon (a kind with a clip `lift`) begins to go up
const LOADS := 4 # frames a wind-up needs to show a whole reload
const HIT_AT := [0.045, 0.1, 0.19] # seconds into a blow at which each of its frames gives way to the next


## Strides a walking body has taken, whole cycles: feet and their dust keep step by it. Long legs take fewer.
static func gait(kind: String, id: int, time: float, speed: float) -> float:
	return time * speed * 0.62 / Rich.grown(kind) + id * 0.37


static func lifted(load: float, n: int) -> int:
	return mini(n - 1, int((load - LIFTS) / (1.0 - LIFTS) * n))


## Which animation of a rich sheet a body shows, and its frame. `o`: face, ready (the sim's wind-up
## share), walking, busy (holding aim between shots), loop (streaming or healing), sieged, time, speed, turn (how far
## it is from its plain form to its other one while it changes over), load (how far a slow gun has reloaded),
## rush (how many times its speed it charges with, 0 when it does not), call (how far it is through letting somebody out,
## below 0 when it is not).
func clip(kind: String, id: int, o: Dictionary) -> Array:
	var pre: bool = o.get("sieged", false) and Rich.count(kind, "s_idle") > 0
	var aim := Rich.aim(o.face)
	var time: float = o.time
	if o.get("loop", false):
		var c := _clip(kind, "loop", aim, pre)
		if c[1] > 0:
			return [c[0], int(time * 14.0)]
	var turn: float = o.get("turn", -1.0)
	if turn >= 0.0:
		var turning := Rich.count(kind, "set")
		if turning > 0:
			return ["set", mini(turning - 1, int(turn * turning))]
		pre = turn > 0.5 and Rich.count(kind, "s_idle") > 0
	var call: float = o.get("call", -1.0)
	if call >= 0.0 and not pre and Rich.count(kind, "call") > 0:
		return ["call", int(call * Rich.count(kind, "call"))]
	if _shows.has(id) and not pre:
		var show: Dictionary = _shows[id]
		return [show.clip, shown(show.clip, show.t, Rich.count(kind, show.clip))]
	if _act.has(id):
		var t: float = _act[id].t
		var draw := _clip(kind, "wind", aim, pre) if t < 0.0 else []
		if t < 0.0 and draw[1] > 0:
			return [draw[0], mini(draw[1] - 1, int((1.0 + t / CAST) * draw[1]))]
		var hit := _clip(kind, "hit", aim, pre)
		for i: int in hit[1]:
			if t < HIT_AT[mini(i, 2)]:
				return [hit[0], i]
		var rest := _clip(kind, "rest", aim, pre)
		if rest[1] > 0:
			return [rest[0], mini(rest[1] - 1, int((t - HIT_AT[2]) / (STRIKE + RECOVER - HIT_AT[2]) * rest[1]))]
	var ready: float = o.get("ready", 0.0)
	if ready > 0.0:
		var wind := _clip(kind, "wind", aim, pre)
		if wind[1] > 0:
			return [wind[0], mini(wind[1] - 1, int(ready * wind[1]))]
	if o.get("walking", false):
		var rush: float = o.get("rush", 0.0)
		var runs := rush > 0.0 and Rich.count(kind, "run") > 0
		var walk := "s_walk" if pre and Rich.count(kind, "s_walk") > 0 else "run" if runs else "walk"
		var n := Rich.count(kind, walk)
		if n > 0:
			return [walk, int(gait(kind, id, time, o.get("speed", 3.0) * (rush if runs else 1.0)) * n)]
	var load: float = o.get("load", 0.0)
	if load > LIFTS and Rich.count(kind, "lift") > 0:
		return ["lift", lifted(load, Rich.count(kind, "lift"))]
	if load > 0.0:
		var full := _clip(kind, "wind", aim, pre)
		if full[1] >= LOADS:
			return [full[0], mini(full[1] - 1, int(load * full[1]))]
	if o.get("busy", false):
		var hold := _clip(kind, "hold", aim, pre)
		if hold[1] > 0:
			return [hold[0], int(time * 6.0 + id)]
	var idle := "s_idle" if pre else "idle"
	return [idle, int(time * (14.0 if o.get("flying", false) else 5.0 if Rich.count(kind, idle) > 2 else 1.8) / Rich.grown(kind) + id * 0.37)]


## The same for a body that is calm, not sieged and does nothing in particular: it walks, reloads, aims or stands.
func plain(kind: String, id: int, face: float, walking: bool, load: float, busy: bool, flying: bool, time: float, speed: float) -> Array:
	if walking:
		var n := Rich.count(kind, "walk")
		if n > 0:
			return ["walk", int(gait(kind, id, time, speed) * n)]
	if load > LIFTS and Rich.count(kind, "lift") > 0:
		return ["lift", lifted(load, Rich.count(kind, "lift"))]
	if load > 0.0:
		var full := _clip(kind, "wind", Rich.aim(face), false)
		if full[1] >= LOADS:
			return [full[0], mini(full[1] - 1, int(load * full[1]))]
	if busy:
		var hold := _clip(kind, "hold", Rich.aim(face), false)
		if hold[1] > 0:
			return [hold[0], int(time * 6.0 + id)]
	return ["idle", int(time * (14.0 if flying else 5.0 if Rich.count(kind, "idle") > 2 else 1.8) / Rich.grown(kind) + id * 0.37)]


static var _clips := {} # kind -> {clip name -> per aim, then per aim while sieged: [the name in its sheet, frames]}


## The clip `name` of a kind as it is turned: the one for its aim if it has one.
static func _clip(kind: String, name: String, aim: int, sieged: bool) -> Array:
	kind = Rich.art(kind)
	if not _clips.has(kind):
		_clips[kind] = {}
	var of: Dictionary = _clips[kind]
	if not of.has(name):
		var all: Array = []
		for i in Rich.AIMS.size() * 2:
			var turned := "%s@%d" % [name, i]
			var n := "s_" + name if i >= Rich.AIMS.size() else turned if Rich.count(kind, turned) > 0 else name
			all.append([n, Rich.count(kind, n)])
		of[name] = all
	return of[name][aim + (Rich.AIMS.size() if sieged else 0)]


## Whether a body is neither striking, flinching nor taking a stance: it only stands or walks.
func calm(id: int) -> bool:
	return not (_act.has(id) or _shows.has(id) or _hurt.has(id) or _held.has(id))


## Offset (pixels), tilt (radians) and tint for a body this frame; `tile` is one tile in pixels.
func pose(id: int, aim: float, ready: float, tile: float) -> Dictionary:
	if ready <= 0.0 and calm(id):
		return {"off": Vector2.ZERO, "tilt": 0.0, "tint": Color.WHITE}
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
	if _held.has(id) and _held[id].t < PLANT:
		# Plant: up one art pixel, then down one, then back.
		var k: float = _held[id].t / PLANT
		off.y += Pix.T * (-sin(k / 0.3 * PI) if k < 0.3 else sin((k - 0.3) / 0.7 * PI))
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


## Tracks which ground units stand on Hold (a sieged unit has its plate instead); returns the
## ones that have just taken it up.
func holds(units: Array) -> Array:
	var now := {}
	var fresh: Array = []
	for u: Dictionary in units:
		if u.order.type != "hold" or u.air or u.moded or u.shift > 0.0:
			continue
		if _held.has(u.id):
			now[u.id] = _held[u.id]
		else:
			now[u.id] = {"t": 0.0, "side": side(u.face)}
			fresh.append(u)
	_held = now
	return fresh


## Which way a body faces as drawn: 1 right, -1 left.
static func side(face: float) -> float:
	return signf(cos(face)) if absf(cos(face)) > 0.1 else 1.0


## The ground under a unit on Hold, in art pixels from its front toe (x ahead, y down): a groove
## where the foot (or shield) bit in, a wedge of cracks running ahead, dirt scuffed up behind.
const CRACK := [Vector2i(-1, 0), Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, -1), Vector2i(3, -1), Vector2i(4, -2), Vector2i(5, -2),
	Vector2i(2, 1), Vector2i(3, 1), Vector2i(4, 2)]
const CHIPS := [Vector2i(7, -3), Vector2i(6, 1), Vector2i(5, 3)]
const SCUFF := [Vector2i(-2, 0), Vector2i(-4, -1), Vector2i(-5, 1)]


## The stance mark: fresh and dark as the unit plants, the cracks running out over a few frames,
## then settled into a faint lasting mark. `feet` and `rx` are its shadow's centre and half width.
func holds_out(id: int) -> bool:
	return _held.has(id)


func draw_stance(ci: CanvasItem, id: int, feet: Vector2, rx: float) -> void:
	if not _held.has(id):
		return
	var h: Dictionary = _held[id]
	var grow := clampf((h.t - PLANT * 0.3) / 0.1, 0.0, 1.0)
	if grow <= 0.0:
		return
	var k := clampf((h.t - PLANT) / SETTLE, 0.0, 1.0)
	var a := lerpf(0.85, 0.5, k)
	var s := int(h.side)
	var toe := Pix.snap(feet) + Vector2(s * roundi(rx * 0.75 / Pix.T), 1) * Pix.T
	var back := toe - Vector2(s * roundi(rx * 1.5 / Pix.T), 0) * Pix.T
	for q: Vector2i in CRACK:
		if q.x <= grow * 5.0:
			_px(ci, toe, q, s, Color(0, 0, 0, a))
	if grow >= 1.0:
		for q: Vector2i in CHIPS:
			_px(ci, toe, q, s, Color(0, 0, 0, a * 0.55))
	for q: Vector2i in SCUFF:
		_px(ci, back, q, s, Color(0, 0, 0, a * 0.6))


func _px(ci: CanvasItem, at: Vector2, q: Vector2i, s: int, col: Color) -> void:
	ci.draw_rect(Rect2(at + Vector2(q.x if s > 0 else -q.x - 1, q.y) * Pix.T, Vector2.ONE * Pix.T), col)


static func _ease_out(k: float) -> float:
	k = clampf(k, 0.0, 1.0)
	return 1.0 - (1.0 - k) * (1.0 - k)


static func _ease_in_out(k: float) -> float:
	k = clampf(k, 0.0, 1.0)
	return k * k * (3.0 - 2.0 * k)
