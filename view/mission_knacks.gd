extends RefCounted
## What only some commanders have, on screen (sim/mission_knacks.gd): the shells his machines leave, the light that
## holds a web together, the roots of whoever stands still. `v` is the match's view.

const Knacks := preload("res://sim/mission_knacks.gd")
const Pix := preload("res://view/pix.gd")
const Rich := preload("res://view/rich.gd")
const Ui := preload("res://view/ui.gd")
const Risen := preload("res://view/extras/zombies.gd")

const T := Pix.T
const TILE := 48.0
const COLD := Color(0.36, 0.33, 0.35) # a shell whose fire is out
const EMBERS := [Color("ffcb3c"), Color("f78d1b"), Color("bd440b")]
const WEB := [Color("e4609f"), Color("76e9f0")]
const BARK := [Color("1e1218"), Color("926340"), Color("c0935a")]
const LEAF := Color("55a763")

var v: Node2D


## On the ground, before anybody is drawn.
func under(base: Transform2D) -> void:
	for h: Dictionary in v.m.husks:
		if v.atk.view.has_point(v.px(h.pos)):
			_husk(h, base)
	if v.m.knack.has("roots"):
		for u: Dictionary in v.m.units:
			if u.get("stand", 0.0) > 0.0 and Knacks.rooted(v.m, u) and v._on_screen(u):
				_roots(u)


## Over everybody.
func over() -> void:
	for w: Array in v.m.threads:
		_thread(v.m.find(w[0]), v.m.find(w[1]))


## A machine with its fire out. Its embers come back as the time nears for it to get up.
func _husk(h: Dictionary, base: Transform2D) -> void:
	if Rich.has(h.kind) and Rich.count(h.kind, "fall") > 0: # it lies over those on the ground: view/extras/dragons.gd
		return
	if Rich.on and h.has("hp") and Risen.returns(h.kind):
		return
	var at: Vector2 = v.px(h.pos) - Vector2(0, v.rise(h) - 2 * T)
	var left: float = h.t / h.time
	Pix.oval(v, v.px(h.pos) + Vector2(0, 5 * T), 9 * T, 3 * T, Color(0, 0, 0, 0.3))
	Rich.draw(v, h.kind, "idle", 0, at, Rich.left(h.face), base, COLD if left > 0.15 or fmod(v._time, 0.4) < 0.2 else COLD.lightened(0.4))
	if h.has("hp"): # a boss, who gets up again when it is full
		v._hp_bar(at - Vector2(0, Rich.dims(h.kind).y * 0.3), Rich.dims(h.kind).x * 0.5, 1.0 - left, v.AMBER)
	var n: float = Rich.dims(h.kind).x / T
	for i in 2 + int(n / 14.0):
		var beat := sin(v._time * (2.2 + i * 0.7) + i * 2.1 + h.pos.x)
		if beat > 1.7 * left - 0.7:
			var off := Vector2(fposmod(i * 7.3 + h.pos.x * 3.1, n * 0.5) - n * 0.25, fposmod(i * 4.7 + h.pos.y * 2.3, n * 0.28) - n * 0.06)
			Pix.dot(v, at + off * T, 1, EMBERS[i % 3])


## A thread of light between two bodies, a spark running down it.
func _thread(a: Dictionary, b: Dictionary) -> void:
	if a.is_empty() or b.is_empty():
		return
	var p := _heart(a)
	var q := _heart(b)
	if not v.atk.view.has_point(p) and not v.atk.view.has_point(q):
		return
	var k: float = Knacks.lit(v.m, a) / v.m.knack.web.cap
	var tone: Color = WEB[(a.id + b.id) % 2]
	Pix.line(v, p, q, Color(tone, 0.3 + 0.35 * k), 3)
	Pix.line(v, p, q, Color(tone.lightened(0.6), 0.55 + 0.4 * k), 1)
	Pix.dot(v, p.lerp(q, fposmod(v._time * 0.9 + (a.id * 7 + b.id) * 0.13, 1.0)), 3, Color.WHITE)


func _heart(x: Dictionary) -> Vector2:
	return v.stands(x) if x.has("rank") else v.px(x.pos) - Vector2(0, 2 * T)


## Roots run out from its foot as it takes hold.
func _roots(u: Dictionary) -> void:
	var foot: Vector2 = v.atk._feet(u) - Vector2(0, T)
	var k := clampf((u.stand - v.m.knack.roots.after) / 0.4, 0.0, 1.0)
	var wide: float = clampf(Rich.dims(u.kind).x / T * 0.42, 6.0, 20.0)
	for i in 6:
		var a: float = i * TAU / 6.0 + fposmod(u.id * 0.7, 1.0)
		var far := Vector2(cos(a), sin(a) * 0.42) * (wide + fposmod(i * 3.7 + u.id, 4.0)) * T * k
		var bend := foot + far * 0.55 + Vector2(0, 1.5 * T * signf(sin(a * 2.0 + u.id)))
		for w: Array in [[4, BARK[0]], [2, BARK[1 + i % 2]]]:
			Pix.line(v, foot + far * 0.15, bend, w[1], w[0])
			Pix.line(v, bend, foot + far, w[1], maxi(1, w[0] - 1))
		if k >= 1.0 and i % 2 == 0:
			Pix.dot(v, foot + far, 2, LEAF)


## What happened, that nobody else shows. True when it was one of these.
func event(e: Dictionary) -> bool:
	var at: Vector2 = v.px(e.pos) if e.has("pos") else Vector2.ZERO
	match e.type:
		"relit":
			if Rich.on and (Risen.returns(e.kind) or Rich.has(e.kind) and Rich.count(e.kind, "rise") > 0): # view/extras/dragons.gd or zombies.gd tells it
				return false
			if Rich.on:
				v.atk.blast(at, TILE * 0.9, "fire")
				v.atk.dust(at, "fire", 14, 170.0, {"life": 0.6, "lift": -120.0})
			v.fx.ring(at, EMBERS[1], 6.0, TILE * 1.2, 0.35, 4.0)
		_:
			return false
	return true


## The marks these rules put on a unit's card.
func on_card(u: Dictionary, chip: Callable) -> Array:
	var out: Array = []
	var web: int = u.get("web", 1)
	if web > 1 and v.m.knack.has("web"):
		out.append(chip.call("Web of %d" % web, "+%d%% damage." % roundi(Knacks.lit(v.m, u) * 100.0), 1))
	if v.m.knack.has("roots") and Knacks.rooted(v.m, u):
		var r: Dictionary = v.m.knack.roots
		var far := Knacks.reach(v.m, u, v.m.ustats(u))
		out.append(chip.call("Rooted", "+%.1f%% health/s%s while not moving." % [r.heal * 100.0,
			", +%s range" % str(far) if far > 0.0 else ""], 1))
	if Knacks.dug_in(v.m, u):
		out.append(chip.call("Fortified", "-%d%% damage taken while not moving." % roundi(v.m.knack.dig_in.cut * 100.0), 1))
	return out
