extends RefCounted
## How the units of sim/kit_beasts_heroes.gd look beyond their sprites and attacks. View only: it reads the sim through
## `v` (the squad view) and never writes to it. view/kits.gd calls the hooks.

const Pix := preload("res://view/pix.gd")
const Rich := preload("res://view/rich.gd")
const D := preload("res://sim/squad_defs.gd")
const Card := preload("res://view/card.gd")
const Words := preload("res://view/words.gd")
const Ui := preload("res://view/ui.gd")
const TILE := 48.0
const T := Pix.T
const GULP := 0.3 # seconds a swallowed zombie takes to go down
const SCRAP := 0.5 # seconds a scrap flies
const THREAD := 0.55 # seconds the thread shows
const FURY := Color("ff7e40")
const EMBER := Color("ffb236")
const BLOOD := Color("d63c30")
const BONE := Color("faf0d4")
## A trick on the Devourer's card: its name, and what it does, filled from its stats while it lasts.
const TRICKS := {
	"basic": ["Fresh Meat", "Heals {passive.regen} health a second."],
	"runner": ["Runner's Legs", "Walks {speed} tiles a second and bites {rate} times a second."],
	"brute": ["Brute's Shell", "Armor {passive.armor}."],
	"slinger": ["Slinger's Hooks", "Throws hooks up to {range} tiles, at flyers too: {dmg!} damage."],
	"spitter": ["Spitter's Acid", "Spits up to {range} tiles: {dmg!} damage within {splash} tiles."],
	"bloater": ["Bloater's Bile", "The next bite bursts for {passive.bloat.dmg} damage within {passive.bloat.radius} tiles."],
	"seer": ["Seer's Eye", "Zombies within {passive.sight.radius} tiles take {passive.sight.more%} more damage."],
	"ghoul": ["Ghoul's Wings", "Flies over walls, into any room, and bites flyers."],
	"caller": ["Caller's Crown", "Raises {passive.calls.n} fallen zombies on your side every {passive.calls.every} s, for {passive.calls.time} s."],
	"hulk": ["Hulk's Fists", "Huge. {dmg!} damage to all within {cleave} tiles of the target, armor {passive.armor}."],
}
const GLOW := {"basic": "red", "runner": "orange", "brute": "stone", "slinger": "steel", "spitter": "gold", "bloater": "pink", "seer": "white", "ghoul": "red", "caller": "white", "hulk": "leather"}

var v: Node2D
var _time := 0.0
var _gulps: Array = [] # {id, look, from (board px), t, flip}
var _scraps: Array = [] # {id, from, t, life, row, turn, off}
var _threads: Array = [] # {a, b (unit ids), t}


func clear() -> void:
	_gulps.clear()
	_scraps.clear()
	_threads.clear()


func tick(dt: float) -> void:
	_time += dt
	for list: Array in [_gulps, _scraps, _threads]:
		for g: Dictionary in list:
			g.t += dt
	_gulps = _gulps.filter(func(g: Dictionary) -> bool: return g.t < GULP)
	_scraps = _scraps.filter(func(g: Dictionary) -> bool: return g.t < g.life)
	_threads = _threads.filter(func(g: Dictionary) -> bool: return g.t < THREAD)


func _mid(u: Dictionary) -> Vector2:
	return v.px(v._unit_drawn(u))


## The top of a unit's body as drawn, whatever its size.
func _top(u: Dictionary) -> Vector2:
	return _mid(u) - Vector2(0, v._unit_dims(u).y * (u.get("size", 1.0) - 0.5) + v.HEADROOM.get(u.get("look", u.kind), 0) * T)


## Shows a unit's blow without one having landed.
func _strike(id: int, dir: float) -> void:
	v.anim._act[id] = {"t": 0.0, "dir": dir, "ranged": true}


## True when the look of this event is done here.
func event(e: Dictionary) -> bool:
	var at: Vector2 = v.px(e.pos) if e.has("pos") else Vector2.ZERO
	match e.type:
		"cast":
			if e.ability == "toss_young":
				_strike(e.id, (e.pos - e.from).angle())
			return e.ability in ["devour", "sew", "toss_young"]
		"join":
			var u: Dictionary = v.sim.find(e.id)
			return e.kind == "puffer" and (u.is_empty() or u.has("tossed")) or u.has("husk")
		"swallow":
			_gulps.append({"id": e.id, "look": Rich.look(e.bug, e.look) if Rich.on else e.bug, "from": at, "t": 0.0})
			_strike(e.id, (e.pos - e.to).angle())
			if Rich.on:
				v.atk.dust(at, "red", 8, 120.0, {"life": 0.4, "g": 260.0, "lift": -60.0})
				v.atk._fxs("pop", v.px(e.to), 0.3, {"name": "red", "delay": GULP * 0.8})
				v.atk.dust(v.px(e.to), GLOW.get(e.bug, "red"), 22, 170.0, {"life": 0.6, "g": 200.0, "lift": -80.0, "wide": 14.0, "delay": GULP * 0.7})
			v._shake = maxf(v._shake, 3.0)
			return true
		"forget":
			if Rich.on:
				v.atk.dust(at, "leather", 14, 130.0, {"life": 0.5, "g": 300.0, "lift": -80.0, "wide": 14.0})
				v.atk.puffs(at, 4, 70.0, {"col": "leather", "small": true, "wide": 14.0, "life": 0.5})
			return true
		"scrap":
			for i in mini(int(e.n), 4):
				_scraps.append({"id": e.id, "from": at + Vector2(randf_range(-10, 10), randf_range(-10, 6)), "t": -0.06 * i, "life": SCRAP * randf_range(0.85, 1.2), "row": randi() % 2, "turn": randi() % 4, "off": randf_range(0.6, 1.4)})
			return true
		"sew":
			_threads.append({"a": e.id, "b": e.target, "t": 0.0})
			_strike(e.id, (e.to - e.pos).angle())
			if Rich.on:
				var to: Vector2 = v.px(e.to)
				v.atk.star(to, "red", true)
				v.atk.dust(to, "red", 16, 150.0, {"life": 0.5, "wide": 12.0})
				v.atk._fxs("pop", to, 0.3, {"name": "red"})
			return true
		"husk":
			if Rich.on:
				v.atk.dust(at + Vector2(0, 16), "gold", 14, 120.0, {"life": 0.6, "g": -60.0, "lift": -70.0, "wide": 10.0})
				v.atk.puffs(at + Vector2(0, 18), 3, 60.0, {"col": "leather", "small": true, "wide": 10.0, "life": 0.5})
				var by: Dictionary = v.sim.find(e.by)
				if by.get("kind", "") == "husk_shepherd":
					v.atk.star(v.atk.unit_tip(by), "gold")
			return true
		"boom":
			if e.kind == "husk":
				if Rich.on:
					v.atk._burst(at, e.radius * TILE, "gold")
					v.atk.dust(at, "rot", 14, 200.0, {"life": 0.6, "g": 380.0, "lift": -110.0})
				v.fx.ring(at, EMBER, 6.0, e.radius * TILE, 0.3, 3.0)
				return Rich.on
			if e.kind == "bloat":
				if Rich.on:
					v.atk._burst(at, e.radius * TILE, "red")
					v.atk.blast(at, e.radius * TILE * 0.6, "fire")
				v.fx.ring(at, FURY, 6.0, e.radius * TILE, 0.35, 4.0)
				v._shake = maxf(v._shake, 6.0)
				return Rich.on
		"frenzy":
			_strike(e.id, v.sim.find(e.id).get("face", 0.0))
			v.fx.ring(at, FURY, 10.0, TILE * 5.0, 0.55, 5.0)
			v.fx.ring(at, Color.WHITE, 6.0, TILE * 3.0, 0.35, 3.0)
			v._shake = maxf(v._shake, 5.0)
			if Rich.on:
				v.atk.star(at - Vector2(0, TILE), "red", true)
				v.atk.dust(at, "fire", 30, 330.0, {"life": 0.6, "drag": 3.0})
				for u: Dictionary in v.sim.units:
					if u.has("frenzy"):
						v.atk.dust(_mid(u), "fire", 5, 90.0, {"life": 0.5, "lift": -50.0, "wide": 12.0})
			return true
	return false


## True when the zone is one of these units'.
func draw_zone(ci: CanvasItem, z: Dictionary) -> bool:
	if z.kind == "young":
		# Where it comes down.
		var c: Vector2 = v.px(z.to)
		var k := clampf(1.0 - z.t / z.time, 0.0, 1.0)
		Pix.ring(ci, c + Vector2(0, 5 * T), (12.0 - 7.0 * k) * T, Color(FURY, 0.3 + 0.5 * k), 1, 0.5)
		Pix.oval(ci, v.px(z.pos) + Vector2(0, 6 * T), 5 * T, 2.5 * T, Color(0, 0, 0, 0.3))
		return true
	return z.kind in ["husk", "bloat"]


## Under every body, over them on the ground, and over the flyers.
func draw_floor(ci: CanvasItem) -> void:
	for u: Dictionary in v.sim.units:
		if not (u.has("frenzy") or u.has("blast") or u.has("trick")):
			continue
		var c: Vector2 = v.stands(u)
		if not v.atk.view.has_point(c):
			continue
		var d: Vector2 = v._unit_dims(u)
		var feet := c + Vector2(0, d.y * 0.5 - 2 * T)
		var rx := maxf(6 * T, d.x * 0.45)
		if u.has("frenzy"):
			var beat := 0.5 + 0.5 * sin(_time * 14.0 + u.id)
			Pix.ring(ci, feet, rx + (1.0 + beat) * T, Color(FURY, 0.35 + 0.4 * beat), 1, 0.5)
		if u.has("blast"):
			Pix.oval(ci, feet, rx, rx * 0.5, Color(EMBER, 0.28))
			Pix.ring(ci, feet, rx, Color(EMBER, 0.85), 1, 0.5)


func draw_over(ci: CanvasItem) -> void:
	_bodies(ci, false)
	for z: Dictionary in v.sim.zones:
		if z.kind == "young":
			var k := clampf(1.0 - z.t / z.time, 0.0, 1.0)
			var from: Vector2 = v.px(z.from) - Vector2(0, TILE * 0.6)
			var p := from.lerp(v.px(z.to), k) - Vector2(0, sin(PI * k) * (TILE + from.distance_to(v.px(z.to)) * 0.3))
			if Rich.has(z.young):
				Rich.draw(ci, z.young, "walk", int(_time * 22.0), p, z.to.x < z.from.x, v.fx.base)
			else:
				Pix.disc(ci, p, 5 * T, FURY)
	for g: Dictionary in _gulps:
		_gulp(ci, g)
	for g: Dictionary in _threads:
		_thread(ci, g)


func draw_air(ci: CanvasItem) -> void:
	_bodies(ci, true)
	for g: Dictionary in _scraps:
		var u: Dictionary = v.sim.find(g.id)
		if g.t < 0.0 or not u.has("rank"):
			continue
		var k: float = g.t / g.life
		var to: Vector2 = _mid(u) - Vector2(6 * T, -2 * T) # its bag
		var p: Vector2 = g.from.lerp(to, k * k) - Vector2(0, sin(PI * k) * TILE * g.off)
		if Rich.has_fx("bh_bits"):
			Rich.fx(ci, "bh_bits", g.row, posmod(g.turn + int(g.t * 16.0), 4), p, v.fx.base)
		else:
			Pix.dot(ci, p, 3, BLOOD)


## What units wear over their sprites: patches, bells, a count of scraps, a trick's time.
func _bodies(ci: CanvasItem, air: bool) -> void:
	for u: Dictionary in v.sim.units:
		var bag: bool = u.get("scraps", 0) > 0
		if not (bag or u.has("sewn") or u.has("husk") or u.has("frenzy") or u.has("trick")) or (v.kits.high(u) > 0.0) != air:
			continue
		var c := _mid(u)
		if not v.atk.view.has_point(c):
			continue
		var top := _top(u) - Vector2(0, 5 * T)
		if u.get("sewn", 0) > 0 and Rich.has_fx("bh_bits"):
			# One patch for every third of what it can carry, sewn where the body is.
			var d: Vector2 = v._unit_dims(u) * u.get("size", 1.0)
			var mid := c + Vector2(0, v._unit_dims(u).y * 0.5 - d.y * 0.42)
			var side := -1.0 if Rich.left(u.face) else 1.0
			for i in mini(3, 1 + int(u.sewn) / 9):
				Rich.fx(ci, "bh_bits", 2, (i + u.id) % 4, mid + Vector2([-0.18, 0.1, -0.05][i] * d.x * side, [0.02, 0.16, -0.16][i] * d.y), v.fx.base, side < 0.0)
		if u.has("husk"):
			# A bell over it, and the last second counted down in light.
			var left: float = u.expires
			var hot := left < 1.2 and fmod(_time, 0.2) < 0.1
			if hot:
				Pix.disc(ci, c, v._unit_dims(u).x * 0.32, Color(EMBER, 0.45))
			if Rich.has_fx("bh_bits"):
				Rich.fx(ci, "bh_bits", 3, posmod(int(_time * (16.0 if left < 1.2 else 5.0)) + u.id, 4), top - Vector2(0, 2 * T), v.fx.base)
			_span(ci, top + Vector2(0, 4 * T), 8, left / u.husk_time, EMBER)
		if u.has("trick"):
			_span(ci, top - Vector2(0, T), 16, u.trick.t / u.trick.time, EMBER)
		if u.has("frenzy"):
			# Two chevrons climbing beside it.
			var w: float = v._unit_dims(u).x * 0.5 + 2 * T
			for i in 2:
				var k := fmod(_time * 1.8 + i * 0.5 + u.id * 0.17, 1.0)
				var p := c + Vector2(w, 5 * T - k * 11 * T)
				var col := Color(FURY, 0.95 if k < 0.7 else 0.4)
				Pix.line(ci, p + Vector2(-2 * T, 2 * T), p, col)
				Pix.line(ci, p, p + Vector2(2 * T, 2 * T), col)
		if bag:
			var said := str(int(u.scraps))
			if Rich.has_fx("bh_bits"):
				Rich.fx(ci, "bh_bits", 0, 1, top - Vector2(4 * T, 4 * T), v.fx.base)
			Ui.text_sharp(ci, top + Vector2(4 * T, -4 * T), said, Ui.HEAD, FURY if u.scraps >= D.stats(u.kind).get("passive", {}).get("scraps", {}).get("max", 99) else BONE, v.zoom, v.fx.base)


## A bar of time left, `n` art pixels long.
func _span(ci: CanvasItem, c: Vector2, n: int, k: float, col: Color) -> void:
	var r := Rect2(c - Vector2(n * T * 0.5, 0), Vector2(n * T, T))
	ci.draw_rect(r.grow(T * 0.5), Color(0, 0, 0, 0.6))
	ci.draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(k, 0.0, 1.0), T)), col)


## The zombie dragged off its feet on a tongue, smaller and smaller, into the jaws.
func _gulp(ci: CanvasItem, g: Dictionary) -> void:
	var u: Dictionary = v.sim.find(g.id)
	if not u.has("face"):
		return
	var mouth: Vector2 = v.atk.unit_tip(u) if Rich.on else _mid(u)
	var k := clampf((g.t - 0.06) / (GULP - 0.06), 0.0, 1.0)
	var p: Vector2 = g.from.lerp(mouth, k * k)
	Pix.line(ci, mouth, p, Color("77172f"), 4)
	Pix.line(ci, mouth, p, Color("ea5a47"), 2)
	if Rich.has(g.look):
		var s := 1.0 - 0.75 * k
		var base: Transform2D = v.fx.base * Transform2D(0.0, Vector2.ONE * s, 0.0, p)
		ci.draw_set_transform_matrix(base)
		Rich.draw(ci, g.look, "idle", 0, Vector2.ZERO, mouth.x > g.from.x, base)
		ci.draw_set_transform_matrix(v.fx.base)


## Red thread to and fro between the tailor and its work, pulled tight.
func _thread(ci: CanvasItem, g: Dictionary) -> void:
	var a: Dictionary = v.sim.find(g.a)
	var b: Dictionary = v.sim.find(g.b)
	if not a.has("face") or not b.has("face"):
		return
	var k: float = g.t / THREAD
	var from: Vector2 = v.atk.unit_tip(a) if Rich.on else _mid(a)
	var to := _mid(b)
	var side := (to - from).orthogonal().normalized() * 9.0 * (1.0 - k)
	for i in 2:
		var pts := PackedVector2Array()
		for j in 9:
			var q := j / 8.0
			pts.append(from.lerp(to, minf(q, k * 3.0)) + side * sin(q * PI * 3.0 + i * PI + _time * 20.0))
		Pix.polyline(ci, pts, Color("77172f") if i == 0 else Color("ff7a50"))


## Marks on one bug whose body is drawn at `c` (board px).
func on_bug(_ci: CanvasItem, _b: Dictionary, _c: Vector2) -> void:
	pass


## More chips for a unit's card: Card._fx(name, tip, good, left, strong) dictionaries.
func on_card(u: Dictionary) -> Array:
	var out: Array = []
	if u.has("trick"):
		var said: Array = TRICKS[u.trick.kind]
		out.append(Card._fx(said[0], Words.fill(said[1], u.form), 1, u.trick.t))
	var p: Dictionary = v.sim.ustats(u).get("passive", {})
	if p.has("scraps"):
		var n: int = u.get("scraps", 0)
		out.append(Card._fx("Scraps", "Zombies that fall near it leave scraps, %d at most. Q sews them all onto one ally." % int(p.scraps.max), 1 if n > 0 else 0, -1.0, str(n)))
	if u.get("sewn", 0) > 0:
		out.append(Card._fx("Sewn Up", "+%s health and +%s damage from %d scraps." % [Words.num(u.boon.get("hp", 0.0)), Card._pct(u.boon.get("dmg", 0.0) - u.get("spur", {}).get("dmg", 0.0)), u.sewn], 1, -1.0, str(u.sewn)))
	if u.has("husk"):
		var said := "One of the dead, up again on your side."
		if u.has("blast"):
			said += " Then it bursts for %s damage within %s tiles." % [Words.num(u.blast.dmg), Words.num(u.blast.radius)]
		out.append(Card._fx("Husk", said, 1, u.expires))
	if u.has("frenzy"):
		out.append(Card._fx("Frenzy", "Attacks %s faster and walks %s faster." % [Card._pct(u.spur.get("rate", u.spur.get("dmg", 0.0))), Card._pct(u.spur.speed)], 1, u.frenzy))
	return out
