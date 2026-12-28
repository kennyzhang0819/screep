extends RefCounted
## Beasts, the second batch of heroes: what only these units do. Squad calls the hooks (docs/units/kits.md).
## `sim` is the Squad; it is untyped because Squad preloads this file.
## Devourer: `u.trick` {kind, t, time} while it lasts, with its stats in `u.form` and its sprites in `u.look`.
## Flesh Tailor: `u.scraps`; on whoever it has sewn at, `u.sewn` scraps. Husks: `u.husk` is their shepherd's id.
## Brood Matron: `u.frenzy` seconds left of a frenzy, and `u.spur`, what it added to the unit's boon.

const D := preload("res://sim/squad_defs.gd")
const TICKS := ["calls", "frenzy"] # the pack, passives and abilities `tick` is for
const DT := D.DT
const LOOK := 10 # ticks between two looks round for a big fight
const FLIGHT := 11.0 # tiles a second young are lobbed at
const TOUCH := 1.0 # how near a zombie must be for a landing puffer to burst at once
const ANEW := 2.0 # seconds left of a trick at which a scripted player looks for the next meal
## What a scripted player makes of each trick.
const TASTE := {"hulk": 9.0, "brute": 5.0, "caller": 4.0, "bloater": 4.0, "seer": 3.0, "ghoul": 2.0, "slinger": 3.0, "runner": 2.0, "basic": 1.0}

static var _forms := {} # kind + trick -> its stats with that trick


## False refuses a cast before anything is paid for it.
static func can_use(sim: RefCounted, u: Dictionary, a: Dictionary, at: Vector2) -> bool:
	match a.name:
		"devour":
			return not _morsel(sim, u, a, at).is_empty()
		"sew":
			return u.get("scraps", 0) > 0 and not _patient(sim, u, a, at).is_empty()
	return true


## Does a paid cast of one of this file's own abilities.
static func use(sim: RefCounted, u: Dictionary, a: Dictionary, at: Vector2, _power: float) -> void:
	match a.name:
		"devour":
			_swallow(sim, u, a, _morsel(sim, u, a, at))
		"sew":
			var v := _patient(sim, u, a, at)
			var n := mini(u.scraps, int(a.max) - v.get("sewn", 0))
			u.scraps -= n
			_sew(sim, v, n, a)
			sim.events.append({"type": "sew", "id": u.id, "kind": u.kind, "pos": u.pos, "to": v.pos, "target": v.id, "n": n})
		"toss_young":
			for i in int(a.n):
				var to: Vector2 = at + Vector2.from_angle(i * 2.4 + u.id) * (a.radius * sqrt((i + 0.5) / a.n))
				for k in 10:
					if sim.walkable(Vector2i(to.floor())):
						break
					to = to.lerp(u.pos, 0.1 * (k + 1))
				var time: float = maxf(0.45, u.pos.distance_to(to) / FLIGHT) + i * 0.07
				sim.zones.append({"kind": "young", "from": u.pos, "pos": u.pos, "to": to, "radius": 0.0, "t": time, "time": time, "young": a.kind, "life": a.life, "rank": u.rank})


## Once a tick for every unit; `p` is its passive traits.
static func tick(sim: RefCounted, u: Dictionary, _s: Dictionary, p: Dictionary) -> void:
	if u.has("trick"):
		u.trick.t -= DT
		if u.trick.t <= 0.0:
			_forget(sim, u)
	if u.has("frenzy"):
		u.frenzy -= DT
		if u.frenzy <= 0.0:
			_calm(u)
	if u.hp <= 0.0:
		return
	if p.has("calls"):
		_call_up(sim, u, p.calls)
	if p.has("frenzy") and sim.state == "wave":
		u.whip = u.get("whip", p.frenzy.first) - DT
		if u.whip <= 0.0 and (sim.tick + u.id) % LOOK == 0 and sim.near(u.pos, p.frenzy.look).size() >= int(p.frenzy.crowd):
			u.whip = p.frenzy.every
			for v: Dictionary in sim.units:
				_spur(sim, v, p.frenzy)
			sim.events.append({"type": "frenzy", "id": u.id, "kind": u.kind, "pos": u.pos, "time": p.frenzy.time})


## Once per blow, after the wind-up. True when it was handled here.
static func attack(sim: RefCounted, u: Dictionary, s: Dictionary, foe: Dictionary, dmg: float) -> bool:
	if not u.has("trick"):
		return false
	if s.passive.has("bloat"):
		# The one big bite: the trick goes with it.
		var b: Dictionary = s.passive.bloat
		sim.zones.append({"kind": "bloat", "pos": foe.pos, "radius": b.radius, "dmg": b.dmg * sim.rank_power(u) * (1.0 + sim.buffs.dmg), "t": 0.02, "stun": 0.0, "low": true})
		_forget(sim, u)
		return false
	if s.role != "ranged":
		return false
	sim._fire(u, s, foe, dmg)
	sim.shots[-1].kind = u.look
	sim.events.append({"type": "shoot", "id": u.id, "kind": u.look, "pos": u.pos, "dir": u.aim})
	return true


## A shot arriving; `target` is empty if its bug is gone.
static func landed(_sim: RefCounted, _shot: Dictionary, _target: Dictionary) -> void:
	pass


## Once a tick for every zone. True when the kind is this file's own (Squad then leaves it alone).
static func zone(sim: RefCounted, z: Dictionary) -> bool:
	if z.kind != "young":
		return false
	z.pos = z.from.lerp(z.to, clampf(1.0 - z.t / z.time, 0.0, 1.0))
	if z.t <= 0.0:
		var y: Dictionary = sim._add_unit(z.young, z.to, z.rank, sim.room_at(z.to))
		for k: String in ["pos", "was", "last"]:
			y[k] = z.to
		y.order = sim._rest(z.to)
		y.expires = float(z.life)
		y.tossed = true
		if not sim.near(z.to, TOUCH).is_empty():
			sim._hurt_squad(y, INF)
	return true


## Once a tick for every bug with a `spell` (any value a kit has put on it). True when the bug's whole turn is done here.
static func spelled(_sim: RefCounted, _b: Dictionary, _s: Dictionary) -> bool:
	return false


## What is left of a bite on a unit, before its armor.
static func soften(_sim: RefCounted, _u: Dictionary, dmg: float, _from: Dictionary) -> float:
	return dmg


## A bug that has just died, before it is taken off the board.
static func felled(sim: RefCounted, b: Dictionary) -> void:
	var herder := {}
	var bd := INF
	for u: Dictionary in sim.units:
		var kind: String = u.kind
		if u.hp <= 0.0 or kind != "flesh_tailor" and kind != "husk_shepherd" or "rival" in sim and kind == "flesh_tailor": # there it gathers its own (`gather`)
			continue
		var p: Dictionary = sim.ustats(u).passive
		var d: float = u.pos.distance_to(b.pos)
		if p.has("scraps") and d <= p.scraps.radius and u.get("scraps", 0) < int(p.scraps.max):
			var n: int = int(p.scraps.heavy) if D.BUGS[b.kind].weight == "heavy" else 1
			u.scraps = mini(u.get("scraps", 0) + n, int(p.scraps.max))
			sim.events.append({"type": "scrap", "id": u.id, "kind": u.kind, "pos": b.pos, "n": n})
		# What has burst leaves nothing to get up.
		if p.has("herd") and d <= p.herd.radius and d < bd and not b.get("burst", false):
			if sim.units.reduce(func(n: int, v: Dictionary) -> int: return n + int(v.get("husk", -1) == u.id), 0) < int(p.herd.max):
				bd = d
				herder = u
	if not herder.is_empty():
		var h: Dictionary = sim.ustats(herder).passive.herd
		var husk := _get_up(sim, herder, D.BUGS[b.kind].thrall, b.pos, h)
		husk.blast = {"radius": h.blast, "dmg": h.dmg * sim.rank_power(herder) * (1.0 + sim.buffs.dmg)}


## A match's Flesh Tailors take up what is left of one of their own side, but nothing of who was there only for a while, or was eaten.
static func gather(sim: RefCounted, x: Dictionary) -> void:
	if x.has("expires") or x.has("eaten"):
		return
	for u: Dictionary in sim.units:
		var p: Dictionary = sim.ustats(u).get("passive", {}).get("scraps", {})
		if p.is_empty() or u.hp <= 0.0 or u.get("scraps", 0) >= int(p.max) or u.pos.distance_to(x.pos) > p.radius:
			continue
		var n: int = int(p.heavy) if D.stats(x.kind).weight == "heavy" else 1
		u.scraps = mini(u.get("scraps", 0) + n, int(p.max))
		sim.events.append({"type": "scrap", "id": u.id, "kind": u.kind, "pos": x.pos, "n": n})


## A unit out of health. True when it lives on (its `hp` must then be above 0).
static func fallen(sim: RefCounted, u: Dictionary) -> bool:
	if "rival" in sim:
		gather(sim, u)
	if u.has("blast"):
		sim.zones.append({"kind": "husk", "pos": u.pos, "radius": u.blast.radius, "dmg": u.blast.dmg, "t": 0.02, "stun": 0.0})
	return false


## Chips a living unit pays as its round ends, on top of what carries over.
static func dues(_sim: RefCounted, _u: Dictionary) -> int:
	return 0


## Where the scripted player should cast `a` now and how much it is worth, as {at, worth}, or {} for not now.
static func advise(sim: RefCounted, u: Dictionary, a: Dictionary) -> Dictionary:
	match a.name:
		"devour":
			if u.has("trick") and u.trick.t > ANEW:
				return {}
			var best := {}
			for b: Dictionary in sim.near(u.pos, a.reach):
				if sim.can_take(u, a, b):
					var worth: float = b.hp if "rival" in sim else TASTE.get(b.kind, 1.0) * 60.0 + minf(b.hp, 400.0)
					if worth > best.get("worth", 0.0):
						best = {"at": b.pos, "worth": worth}
			return best
		"sew":
			if u.get("scraps", 0) < int(a.max) / 3:
				return {}
			# The toughest fighter gains the most from getting tougher.
			var best := {}
			for v: Dictionary in sim.units:
				if sim.can_take(u, a, v) and D.armed(sim.ustats(v)) and v.max_hp > best.get("max_hp", 0.0):
					best = v
			return {} if best.is_empty() else {"at": best.pos, "worth": 40.0 * u.scraps}
		"toss_young":
			var foes: Array = sim.near(u.pos, a.reach)
			if foes.size() < 5:
				return {}
			var best := {}
			for i in range(0, foes.size(), maxi(1, foes.size() / 8)):
				var n: int = sim.near(foes[i].pos, a.radius).size()
				if foes[i].pos.distance_to(u.pos) <= a.reach and n * 90.0 > best.get("worth", 0.0):
					best = {"at": foes[i].pos, "worth": n * 90.0}
			return best
	return {}


# --- Devourer ---

## The zombie a swallow aimed at `at` takes: the nearest that will go down.
static func _morsel(sim: RefCounted, u: Dictionary, a: Dictionary, at: Vector2) -> Dictionary:
	if sim.aimed_at != -1:
		return sim.find(sim.aimed_at)
	var best := {}
	var bd := INF
	for b: Dictionary in sim.near(at, D.PICK):
		var d: float = b.pos.distance_to(at)
		if d < bd and sim.can_take(u, a, b):
			bd = d
			best = b
	return best


## The zombie is gone, body and all: it neither bursts nor can be raised.
static func _swallow(sim: RefCounted, u: Dictionary, a: Dictionary, b: Dictionary) -> void:
	b.hp = 0.0
	if b.has("body"): # one of the other side's: his own side takes him off the land
		b.body.hp = -INF # nothing that heals in this tick brings him back
		b.body.eaten = true
	else:
		sim.bugs.erase(b)
		sim._ids.erase(b.id)
		sim.kills += 1
	sim.events.append({"type": "swallow", "id": u.id, "kind": u.kind, "pos": b.pos, "to": u.pos, "bug": b.kind, "look": b.look})
	u.hp = minf(u.max_hp, u.hp + a.heal * sim.rank_power(u))
	if u.has("trick"):
		_forget(sim, u, false)
	if not a.tricks.has(b.kind):
		return
	var set: Dictionary = a.tricks[b.kind]
	var key: String = u.kind + "_" + b.kind
	if not _forms.has(key):
		_forms[key] = D._merge(D.stats(u.kind), set)
	u.trick = {"kind": b.kind, "t": float(a.time), "time": float(a.time)}
	u.form = _forms[key]
	u.look = key
	u.size = u.get("size", 1.0) * set.get("size", 1.0)
	u.wind = 0.0
	sim._refit(u)


## The trick wears off; a flyer comes down in the nearest room.
static func _forget(sim: RefCounted, u: Dictionary, tell := true) -> void:
	var was: Dictionary = u.form
	for k: String in ["trick", "form", "look"]:
		u.erase(k)
	u.size = u.get("size", 1.0) / was.get("size", 1.0)
	u.wind = 0.0
	sim._refit(u)
	if was.get("air", false):
		u.order = sim._rest(u.pos)
		u.queue.clear()
	if tell:
		sim.events.append({"type": "forget", "id": u.id, "kind": u.kind, "pos": u.pos})


## A caller's trick: the nearest fallen in reach get up on our side for a while.
static func _call_up(sim: RefCounted, u: Dictionary, c: Dictionary) -> void:
	u.call_cd = u.get("call_cd", 0.5) - DT
	if u.call_cd > 0.0 or sim.graves.is_empty():
		return
	var near: Array = sim.graves.filter(func(g: Dictionary) -> bool: return g.pos.distance_to(u.pos) <= c.reach)
	if near.is_empty():
		return
	u.call_cd = c.every
	for g: Dictionary in near.slice(0, int(c.n)):
		_get_up(sim, u, "thrall", g.pos, c)


# --- husks ---

## One of the dead on our side for `h.time` seconds, with the share `h.hp` of its health. It goes at the zombies by itself.
static func _get_up(sim: RefCounted, u: Dictionary, kind: String, at: Vector2, h: Dictionary) -> Dictionary:
	for i in range(sim.graves.size() - 1, -1, -1):
		if sim.graves[i].pos == at:
			sim.graves.remove_at(i)
			break
	var t: Dictionary = sim._add_unit(kind, at, u.rank, sim.room_at(at))
	for k: String in ["pos", "was", "last"]:
		t[k] = at
	t.max_hp *= h.hp
	t.hp = t.max_hp
	t.expires = float(h.time)
	t.husk = u.id
	t.husk_time = float(h.time)
	sim._send_out(t)
	sim.events.append({"type": "husk", "id": t.id, "kind": kind, "pos": at, "from": u.pos, "by": u.id})
	return t


# --- Flesh Tailor ---

## The ally a needle aimed at `at` goes for.
static func _patient(sim: RefCounted, u: Dictionary, a: Dictionary, at: Vector2) -> Dictionary:
	if sim.aimed_at != -1:
		return sim.find(sim.aimed_at)
	var best := {}
	var bd := D.PICK
	for v: Dictionary in sim.units:
		var d: float = v.pos.distance_to(at) - sim.ustats(v).r
		if d < bd and sim.can_take(u, a, v):
			bd = d
			best = v
	return best


static func _sew(_sim: RefCounted, v: Dictionary, n: int, a: Dictionary) -> void:
	var had: int = v.get("sewn", 0)
	v.sewn = had + n
	_boost(v, "hp", a.hp * n)
	_boost(v, "dmg", a.dmg * n)
	v.max_hp += a.hp * n
	v.hp += a.hp * n
	v.size = v.get("size", 1.0) * (1.0 + a.size * v.sewn) / (1.0 + a.size * had)


## Adds `by` to one of a unit's boons; one that comes back to nothing is dropped.
static func _boost(v: Dictionary, key: String, by: float) -> void:
	if not v.has("boon"):
		v.boon = {}
	v.boon[key] = v.boon.get(key, 0.0) + by
	if absf(v.boon[key]) < 1e-6:
		v.boon.erase(key)


# --- Brood Matron ---

## A new frenzy on top of a running one only starts its time again.
static func _spur(sim: RefCounted, v: Dictionary, f: Dictionary) -> void:
	if not v.has("frenzy"):
		# What streams, burns or heals has no blows to quicken: it does more a second instead.
		v.spur = {"dmg" if sim.ustats(v).role in ["cone", "beam", "heal"] else "rate": f.rate, "speed": f.speed}
		for k: String in v.spur:
			_boost(v, k, v.spur[k])
	v.frenzy = f.time


static func _calm(v: Dictionary) -> void:
	for k: String in v.spur:
		_boost(v, k, -v.spur[k])
	v.erase("frenzy")
	v.erase("spur")
