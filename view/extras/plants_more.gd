extends RefCounted
## How the units of sim/kit_plants_more.gd look beyond their sprites and attacks. View only: it reads the sim through
## `v` (the squad view) and never writes to it. view/kits.gd calls the hooks.

const Pix := preload("res://view/pix.gd")
const Rich := preload("res://view/rich.gd")
const D := preload("res://sim/squad_defs.gd")
const Card := preload("res://view/card.gd")
const Words := preload("res://view/words.gd")
const TILE := 48.0
const T := Pix.T
const SWALLOW := 0.26 # seconds a zombie takes to go down
const WIND := 0.6 # seconds the twins take to wind together
const MOSS := Color("5f8070")
const PALE := Color("c9d8ba")
const GLASS := Color("6bdcec")
const EMBER := Color("f56a24")
const ROSE := Color("f886aa")

var v: Node2D
var _time := 0.0
var _falls: Array = [] # {body, id, from, to (board px), t}
var _twins: Array = [] # {kind, a, b, p (board px), t}
var _lit := {} # marked bug id -> how long it has been lit


func clear() -> void:
	_falls.clear()
	_twins.clear()
	_lit.clear()


func tick(dt: float) -> void:
	_time += dt
	for l: Array in [_falls, _twins]:
		for x: Dictionary in l:
			x.t += dt
	_falls = _falls.filter(func(x: Dictionary) -> bool: return x.t < SWALLOW)
	_twins = _twins.filter(func(x: Dictionary) -> bool: return x.t < WIND)
	var now := {}
	for u: Dictionary in v.sim.units:
		if u.get("ember", -1) != -1:
			now[u.ember] = _lit.get(u.ember, 0.0) + dt
	_lit = now
	if not Rich.on:
		return
	var room: float = minf(1.0, v.atk._room())
	for id: int in _lit:
		var b: Dictionary = v.sim.find(id)
		if b.has("stun") and randf() < 9.0 * dt * room and v.atk._seen(v.stands(b)):
			v.atk.dust(v._middle(b, v._bug_air(b)), "fire", 1, 16.0, {"life": 0.6, "lift": -60.0, "wide": 12.0})
	for z: Dictionary in v.sim.zones:
		var c: Vector2 = v.px(z.pos)
		if z.kind == "hush" and randf() < 8.0 * dt * room and v.atk._seen(c):
			v.atk.dust(c + Vector2.from_angle(randf() * TAU) * z.radius * TILE * sqrt(randf()), "leaf", 1, 5.0, {"life": 1.1, "lift": 14.0, "drag": 0.4})
		elif z.kind == "gourd" and randf() < 40.0 * dt * room and v.atk._seen(c):
			v.atk.dust(c + Vector2(randf_range(-6, 6), 5 * T), "leather", 1, 40.0, {"life": 0.4, "lift": -20.0, "s": 1})


## True when the look of this event is done here.
func event(e: Dictionary) -> bool:
	var at: Vector2 = v.px(e.pos) if e.has("pos") else Vector2.ZERO
	match e.type:
		"cast":
			match e.ability:
				"gulp":
					_gulp(e, at)
					return true
				"hush":
					if Rich.on:
						v.atk.star(v.px(e.from) - Vector2(0, 8 * T), "leaf", true)
						v.atk.dust(at, "leaf", 26, 260.0, {"life": 0.7, "drag": 4.0})
					v.fx.ring(at, PALE, 8.0, D.spell(D.stats(e.kind), e.ability).radius * TILE, 0.35, 3.0)
					return true
				"twine":
					return true # the event of that name shows it
		"twine":
			_twins.append({"kind": e.from, "a": v.px(e.a), "b": v.px(e.b), "p": at, "id": e.id, "t": 0.0})
			if Rich.on:
				v.atk._fxs("column", at, 0.5, {"name": "gold", "s": 7.0, "delay": WIND * 0.7})
				v.atk._fxs("pop", at, 0.34, {"name": "pink", "delay": WIND * 0.75})
				v.atk.dust(at, "pink", 34, 240.0, {"life": 0.8, "g": 160.0, "lift": -80.0, "delay": WIND * 0.75})
				v.atk.dust(at, "gold", 14, 150.0, {"life": 0.9, "lift": -40.0, "delay": WIND * 0.75})
			v.fx.ring(at, ROSE, 6.0, TILE * 1.6, 0.6, 3.0)
			return true
		"replant":
			if Rich.on:
				v.atk._dig(v.px(e.from))
				v.atk._dig(at)
				v.atk.dust(at, "leaf", 12, 150.0, {"life": 0.6, "g": 260.0, "lift": -110.0})
			return true
		"ember":
			if Rich.on:
				var u: Dictionary = v.sim.find(e.id)
				var a: Vector2 = v.kits.tip(u, "wick_tip") if u.has("face") else at
				var b: Vector2 = v.px(e.to)
				for i in 12:
					v.atk.dust(a.lerp(b, i / 12.0), "fire", 1, 18.0, {"life": 0.4, "delay": i * 0.012})
				v.atk.star(b, "fire", true)
			return true
		"boom":
			if e.kind == "gourd" and Rich.on:
				var r: float = e.radius * TILE
				v.atk.blast(at, r, "fire")
				v.atk._quake(at + Vector2(0, TILE * 0.2), r)
				v.atk.dust(at, "orange", 26, r * 4.4, {"life": 0.8, "g": 420.0, "lift": -150.0})
				v.atk.dust(at, "leaf", 10, r * 3.4, {"life": 0.7, "g": 380.0, "lift": -120.0})
				return true
	return false


func _gulp(e: Dictionary, out: Vector2) -> void:
	var pit: Dictionary = v.sim.find(e.id)
	var mouth: Vector2 = v.px(pit.pos) if pit.has("pos") else v.px(e.from)
	_falls.append({"body": Rich.look(e.body, e.look) if Rich.on else e.body, "id": e.bug, "from": v.px(e.from), "to": mouth, "t": 0.0})
	if Rich.on:
		v.atk.dust(mouth, "gold", 10, 150.0, {"life": 0.5, "g": 380.0, "lift": -110.0, "delay": SWALLOW * 0.8})
		if Rich.has_fx("grave_open"):
			v.atk.sheet("grave_open", out + Vector2(0, 6 * T), 0.9)
		v.atk._dig(out)
		v.atk._fxs("pop", out, 0.26, {"name": "red"})
	v.fx.ring(out, Color("f26d64"), 4.0, TILE * 0.9, 0.35, 2.0)


## True when the zone is one of these units'.
func draw_zone(ci: CanvasItem, z: Dictionary) -> bool:
	var c: Vector2 = v.px(z.pos)
	match z.kind:
		"hush":
			var r: float = z.radius * TILE
			if v.atk.view.grow(r).has_point(c):
				var k := _spread(z)
				Pix.disc(ci, c, r * k, Color(0.1, 0.22, 0.16, 0.34))
				Pix.ring(ci, c, r * k, Color(PALE, 0.55))
			return true
		"gourd":
			# Its shadow, the track behind it and the ring where it is bound.
			var back := Vector2.from_angle(z.way) * minf(z.gone * TILE, TILE * 1.3)
			Pix.line(ci, c - back + Vector2(0, 6 * T), c + Vector2(0, 6 * T), Color(0, 0, 0, 0.22), 3)
			Pix.oval(ci, c + Vector2(0, 7 * T), 7 * T, 2 * T, Color(0, 0, 0, 0.4))
			Pix.ring(ci, v.px(z.to), z.radius * TILE, Color(EMBER, 0.35))
			return true
	return false


## How far a web has unrolled, 0 to 1, and drawn in again at its end.
static func _spread(z: Dictionary) -> float:
	return clampf(minf((z.time - z.t) / 0.25, z.t / 0.3), 0.05, 1.0)


## Under every body, over them on the ground, and over the flyers.
func draw_floor(ci: CanvasItem) -> void:
	for u: Dictionary in v.sim.units:
		var p: Dictionary = D.stats(u.kind).get("passive", {})
		if not u.id in v.selected:
			continue
		if p.has("link"):
			Pix.ring(ci, v.px(u.pos), p.link.radius * TILE, Color(GLASS, 0.4))
		elif p.has("ember"):
			Pix.ring(ci, v.px(u.pos), p.ember.radius * TILE, Color(EMBER, 0.3))
	for id: int in _lit:
		var b: Dictionary = v.sim.find(id)
		if b.has("stun"):
			var d: Vector2 = v._bug_dims(b)
			var feet: Vector2 = v.stands(b) + Vector2(0, d.y * 0.5 - 2 * T)
			var r := d.x * 0.5 + (2.0 + 5.0 * maxf(0.0, 1.0 - _lit[id] * 3.0)) * T
			Pix.oval(ci, feet, r, r * 0.45, Color(EMBER, 0.25))
			Pix.ring(ci, feet, r, Color("ffa55a"), 1, 0.45)


func draw_over(ci: CanvasItem) -> void:
	for u: Dictionary in v.sim.units:
		for id: int in u.get("links", []):
			if id < u.id:
				_link(ci, u, v.sim.find(id))
		if u.get("ember", -1) != -1:
			var b: Dictionary = v.sim.find(u.ember)
			if b.has("stun"):
				# A thread of heat from the wick, a spark running along it.
				var a: Vector2 = v.kits.tip(u, "wick_tip")
				var to: Vector2 = v._middle(b, v._bug_air(b))
				Pix.line(ci, a, to, Color(EMBER, 0.28))
				Pix.dot(ci, a.lerp(to, fmod(_time * 1.6 + u.id * 0.3, 1.0)), 2, Color("ffe3b0"))
	for z: Dictionary in v.sim.zones:
		if z.kind == "gourd":
			_gourd(ci, z)
		elif z.kind == "hush":
			_web(ci, z)
	for f: Dictionary in _falls:
		var k: float = f.t / SWALLOW
		var p: Vector2 = (f.from as Vector2).lerp(f.to, minf(1.0, k * 1.5)) - Vector2(0, sin(k * PI) * 5 * T) + Vector2(0, k * 4 * T)
		_small(ci, f.body, "walk", int(_time * 16.0), p, 1.0 - 0.8 * k * k, false)
	for t: Dictionary in _twins:
		# Round each other and in, each time faster.
		var k: float = t.t / WIND
		var u: Dictionary = v.sim.find(t.id)
		var mid: Vector2 = v.stands(u) if u.has("face") else t.p
		for i in 2:
			var from: Vector2 = (t.a if i == 0 else t.b) - t.p
			var a := from.angle() + k * k * TAU * 1.5
			var p: Vector2 = mid + Vector2.from_angle(a) * Vector2(1.0, 0.6) * from.length() * (1.0 - k) - Vector2(0, k * 6 * T)
			_small(ci, t.kind, "walk", int(_time * 20.0), p, 1.0 - 0.45 * k, cos(a) > 0.0)
			Pix.dot(ci, p - Vector2(0, 4 * T), 2, Color(ROSE, 0.9))


## A body drawn `size` times its own about its middle.
func _small(ci: CanvasItem, kind: String, anim: String, frame: int, p: Vector2, size: float, flip: bool) -> void:
	var base: Transform2D = v.fx.base * Transform2D(Vector2(size, 0), Vector2(0, size), p * (1.0 - size))
	if Rich.has(kind):
		Rich.draw(ci, kind, anim if Rich.count(kind, anim) > 0 else "idle", frame, p, flip, base)
	else:
		v.Sprites.draw(ci, kind, 0, p, TILE * 1.3, PI if flip else 0.0, base)
	ci.draw_set_transform_matrix(v.fx.base)


## Light from one crystal to another, brighter the moment either fires.
func _link(ci: CanvasItem, u: Dictionary, o: Dictionary) -> void:
	if not o.has("links"):
		return
	var a: Vector2 = v.kits.tip(u, "link_tip")
	var b: Vector2 = v.kits.tip(o, "link_tip")
	if not (v.atk.view.has_point(a) or v.atk.view.has_point(b)):
		return
	var hot := 0.45 + 0.12 * sin(_time * 5.0 + u.id)
	if u.target != -1 or o.target != -1:
		hot += 0.25
	Pix.line(ci, a, b, Color("17638c", hot), 3)
	Pix.line(ci, a, b, Color("c2f8f7", hot + 0.1))
	var k := fmod(_time * 1.3 + u.id * 0.37, 1.0)
	Pix.dot(ci, a.lerp(b, k), 2, Color.WHITE)
	Pix.dot(ci, b.lerp(a, k), 2, GLASS)


func _gourd(ci: CanvasItem, z: Dictionary) -> void:
	var c: Vector2 = v.px(z.pos)
	var u: Dictionary = v.sim.find(z.owner)
	var hop := absf(sin(z.gone * 3.4)) * 2.5 * T
	var p := c - Vector2(0, hop)
	if u.has("face"):
		# It drops from the gullet to the floor over its first tile.
		p = p.lerp(v.atk.unit_tip(u), clampf(1.0 - z.gone, 0.0, 1.0))
	if not v.atk.view.has_point(p):
		return
	if Rich.has_fx("gourd_roll"):
		Rich.fx(ci, "gourd_roll", 0, posmod(int(z.gone * TILE / (6.4 * T) / TAU * 12.0 * 1.6), 12), p, v.fx.base, cos(z.way) < 0.0)
	else:
		Pix.disc(ci, p, 6 * T, EMBER)


## The web over the heads of whoever is under it: strands from rim to rim, moss hanging off them.
func _web(ci: CanvasItem, z: Dictionary) -> void:
	var c: Vector2 = v.px(z.pos)
	var r: float = z.radius * TILE
	if not v.atk.view.grow(r).has_point(c):
		return
	var k := _spread(z)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(z.pos.x * 97.0 + z.pos.y * 131.0)
	var n := 9
	var rim := PackedVector2Array()
	for i in n:
		rim.append(Vector2.from_angle((i + rng.randf_range(-0.25, 0.25)) * TAU / n) * r * k)
	for i in n:
		Pix.line(ci, c, c + rim[i], Color(PALE, 0.55))
		for s: float in [0.45, 0.75]:
			Pix.line(ci, c + rim[i] * s, c + rim[(i + 1) % n] * (s + rng.randf_range(-0.08, 0.08)), Color(PALE, 0.5))
	if not Rich.has_fx("hush_tuft"):
		return
	for i in n + 4:
		# Long ones hang from the far rim, short ones from the near rim and the rungs, so whoever is under it stays in sight.
		var spot := rim[i] if i < n else rim[(i * 2) % n] * 0.6
		var full := 3 if spot.y < -r * 0.25 else 1
		Rich.fx(ci, "hush_tuft", rng.randi() % 4, clampi(int(k * 4.0), 0, full), c + spot + Vector2(0, 5 * T + sin(_time * 1.7 + i) * T * 0.5), v.fx.base, rng.randf() < 0.5)


func draw_air(_ci: CanvasItem) -> void:
	pass


## Over the head of whoever cannot attack for a hush: a speech bubble struck out in red, clear of its bars.
func _silenced(ci: CanvasItem, at: Vector2) -> void:
	var ink := Color("1e1218")
	Pix.box(ci, Rect2(at - Vector2(9, 7) * T, Vector2(18, 14) * T), 2, ink)
	Pix.box(ci, Rect2(at + Vector2(-3, 6) * T, Vector2(5, 4) * T), 1, ink)
	Pix.box(ci, Rect2(at - Vector2(8, 6) * T, Vector2(16, 12) * T), 2, Color("f2ede6"))
	Pix.box(ci, Rect2(at + Vector2(-2, 5) * T, Vector2(3, 4) * T), 0, Color("f2ede6"))
	for i in 3:
		Pix.dot(ci, at + Vector2((i - 1) * 4, 0) * T, 2, ink)
	Pix.line(ci, at + Vector2(-9, 7) * T, at + Vector2(9, -7) * T, ink, 5)
	Pix.line(ci, at + Vector2(-9, 7) * T, at + Vector2(9, -7) * T, Color("e5342f"), 3)


## Marks on one bug whose body is drawn at `c` (board px).
func on_bug(ci: CanvasItem, b: Dictionary, c: Vector2) -> void:
	if b.get("hush", -1) >= v.sim.tick: # not 0: that is the tick a town stands at
		_silenced(ci, c - Vector2(0, v._bug_dims(b).y * 0.5 + (16.0 + 1.5 * sin(_time * 4.0 + b.id)) * T))
	if _lit.has(b.id):
		var p: Vector2 = c - Vector2(0, v._bug_dims(b).y * 0.5) - Vector2(0, (7.0 + 14.0 * maxf(0.0, 1.0 - _lit[b.id] * 3.5)) * T)
		if Rich.has_fx("ember_mark"):
			Rich.fx(ci, "ember_mark", 0, int(_time * 10.0) % 8, p, v.fx.base)
		else:
			Pix.disc(ci, p, 4 * T, EMBER)


## More chips for a unit's card: Card._fx(name, tip, good, left, strong) dictionaries.
func on_card(u: Dictionary) -> Array:
	var out: Array = []
	var p: Dictionary = D.stats(u.kind).get("passive", {})
	if p.has("link") and u.get("linked", 0.0) > 0.0:
		var more := "+%d%%" % roundi(u.linked * 100.0)
		out.append(Card._fx("Linked", "+%s attack speed." % more.trim_prefix("+"), 1, -1.0, more))
	if p.has("gulp") and u.get("maw", 0.0) > 0.0:
		out.append(Card._fx("Swallowing", "Reloading.", 0, u.maw))
	if u.has("grow"):
		out.append(Card._fx("Growing", "Cannot attack.", 0, u.grow.t))
	if "m" in v and v.m != null and v.m.rival.shades.get(u.id, {}).get("hush", -1) >= v.sim.tick:
		out.append(Card._fx("Silenced", "Cannot attack.", -1))
	if p.has("ember") and not v.sim.find(u.get("ember", -1)).is_empty():
		out.append(Card._fx("Marking", "Allies in this room: +%s range vs the marked enemy." % Words.num(p.ember.more), 1))
	return out
