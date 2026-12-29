extends RefCounted
## Humans, the second batch of troops: what only these units do. Squad calls the hooks (docs/units/kits.md).
## `sim` is the Squad; it is untyped because Squad preloads this file.

const D := preload("res://sim/squad_defs.gd")
const TICKS := ["mantle", "battery"] # the pack, passives and abilities `tick` is for
const DT := D.DT
const SEATS := [0.9, 0.2, -0.5, -1.2] # tiles ahead of a bus's middle its riders stand, the first to board in front
const DECK := -0.32 # and how far up they are drawn, which is where their shots start
const SIP := 5 # ticks between two servings of a pot

static var _aboard := {} # kind -> {of, girth, s}: its stats with the reach of the bus round it


## False refuses a cast before anything is paid for it.
static func can_use(_sim: RefCounted, _u: Dictionary, _a: Dictionary, _at: Vector2) -> bool:
	return true


## Does a paid cast of one of this file's own abilities.
static func use(_sim: RefCounted, _u: Dictionary, _a: Dictionary, _at: Vector2, _power: float) -> void:
	pass


## Once a tick for every unit; `p` is its passive traits.
static func tick(sim: RefCounted, u: Dictionary, _s: Dictionary, p: Dictionary) -> void:
	if p.has("mantle"):
		_mantle(sim, u, p.mantle)
	if p.has("battery"):
		# Every gun of the army is quicker for as long as he is there, and for two of him no more than for one.
		for t: Dictionary in sim.turrets:
			if t.has("owner"):
				t.haste = maxf(p.battery.more, t.haste if t.get("hasty", -1) == sim.tick else t.get("tended", 0.0))
				t.hasty = sim.tick


## Once per blow, after the wind-up. True when it was handled here.
static func attack(_sim: RefCounted, _u: Dictionary, _s: Dictionary, _foe: Dictionary, _dmg: float) -> bool:
	return false


## A shot arriving; `target` is empty if its bug is gone.
static func landed(_sim: RefCounted, _shot: Dictionary, _target: Dictionary) -> void:
	pass


## Once a tick for every zone. True when the kind is this file's own (Squad then leaves it alone).
static func zone(_sim: RefCounted, _z: Dictionary) -> bool:
	return false


## Once a tick for every bug with a `spell` (any value a kit has put on it). True when the bug's whole turn is done here.
static func spelled(_sim: RefCounted, _b: Dictionary, _s: Dictionary) -> bool:
	return false


## What is left of a bite on a unit, before its armor.
static func soften(sim: RefCounted, u: Dictionary, dmg: float, from: Dictionary) -> float:
	var s: Dictionary = sim.ustats(u)
	if s.get("passive", {}).has("jolt") and (not from.is_empty() or s.passive.jolt.has("heeds")) and sim.tick >= u.get("jolt_at", 0):
		_jolt(sim, u, s, s.passive.jolt)
	return dmg


## A bug that has just died, before it is taken off the board.
static func felled(_sim: RefCounted, _b: Dictionary) -> void:
	pass


## A unit out of health. True when it lives on (its `hp` must then be above 0).
static func fallen(_sim: RefCounted, _u: Dictionary) -> bool:
	return false


## Chips a living unit pays as its round ends, on top of what carries over.
static func dues(_sim: RefCounted, _u: Dictionary) -> int:
	return 0


## Where the scripted player should cast `a` now and how much it is worth, as {at, worth}, or {} for not now.
static func advise(_sim: RefCounted, _u: Dictionary, _a: Dictionary) -> Dictionary:
	return {}


## A prowler's frame lets go of its charge into every bug round it.
static func _jolt(sim: RefCounted, u: Dictionary, s: Dictionary, j: Dictionary) -> void:
	u.jolt_at = sim.tick + roundi(j.every / DT)
	var hit: Array = sim.within(s, u.pos, j.radius)
	var dmg: float = j.dmg * sim.unit_stat(u, "dmg") / s.dmg
	for b: Dictionary in hit:
		sim._hurt_bug(b, dmg)
	sim.events.append({"type": "jolt", "id": u.id, "kind": u.kind, "pos": u.pos, "radius": j.radius, "to": hit.map(func(b: Dictionary) -> Vector2: return b.pos)})


## Every so often a science balloon shields the ally near it that is hurt most and has no shield; with none hurt it waits.
static func _mantle(sim: RefCounted, u: Dictionary, m: Dictionary) -> void:
	u.mantle_cd = maxf(0.0, u.get("mantle_cd", 0.0) - DT)
	if u.mantle_cd > 0.0 or (sim.tick + u.id) % 3 != 0:
		return
	var best := {}
	var low := 0.999
	for v: Dictionary in sim.units:
		var k: float = v.hp / v.max_hp
		if k < low and v.hp > 0.0 and v.id != u.id and v.ward_t <= 0.0 and v.pos.distance_to(u.pos) <= m.radius:
			low = k
			best = v
	if best.is_empty():
		return
	u.mantle_cd = float(m.every)
	u.aim = (best.pos - u.pos).angle()
	best.ward = m.soak * sim.rank_power(u)
	best.ward_t = float(m.time)
	sim.events.append({"type": "cast", "id": u.id, "kind": u.kind, "ability": "mantle", "pos": best.pos, "from": u.pos, "target": best.id})


## A pot serves everyone in reach whom no healer is at work on; it never claims them, so a healer can
## always take over, and of two pots only one feeds a unit.
static func simmer(sim: RefCounted, t: Dictionary, s: Dictionary) -> void:
	t.firing = sim.tick < t.get("served", 0)
	if (sim.tick + t.id) % SIP != 0:
		return
	for v: Dictionary in sim.units:
		if v.hp <= 0.0 or v.hp >= v.max_hp or v.pos.distance_to(t.pos) > s.range or sim._tended(v, t):
			continue
		if v.get("fed_by", -1) != t.id and v.get("fed_tick", -99) >= sim.tick - SIP:
			continue
		v.fed_by = t.id
		v.fed_tick = sim.tick
		v.hp = minf(v.max_hp, v.hp + s.heal * t.get("power", 1.0) * SIP * DT)
		sim._cured(v, s.heal * t.get("power", 1.0) * SIP * DT)
		t.served = sim.tick + SIP + 1


## The riders of a bus with `ports` fight from its deck, after everyone has moved: each with its own
## weapon, its reach measured from the side of the bus. Whom they shoot at is the bus's target, which stands meanwhile (mission_auto.gd).
static func ride(sim: RefCounted, u: Dictionary) -> void:
	if not sim.ustats(u).get("passive", {}).get("ports", false):
		return
	var side := -1.0 if cos(u.face) < -0.05 else 1.0
	var idle: bool = sim.silenced(u)
	var lifts := {} # rider's kind -> [damage, attack speed] of auras for the whole army
	u.target = -1
	for i in u.cargo.size():
		var p: Dictionary = u.cargo[i]
		p.rides = u.id
		var s := _from_deck(p.kind, D.stats(u.kind).r)
		var seat: Vector2 = u.pos + Vector2(SEATS[i % SEATS.size()] * side, DECK)
		p.pos = u.pos
		p.was = u.pos
		p.room = u.room
		p.firing = false
		p.walking = false
		p.order = {"type": "hold", "at": u.pos, "target": -1}
		if not lifts.has(p.kind):
			lifts[p.kind] = _lift(sim, p)
		p.aura_dmg = maxf(u.aura_dmg, lifts[p.kind][0])
		p.aura_rate = maxf(u.aura_rate, lifts[p.kind][1])
		for k: String in ["cd", "ab", "stim"]:
			p[k] -= DT
		p.energy = minf(D.ENERGY.max, p.energy + D.ENERGY.regen * DT)
		if idle:
			p.wind = 0.0
			p.aim = u.face
		elif s.role == "heal":
			if not sim._heal(p, s):
				p.aim = u.face
		else:
			var foe: Dictionary = sim._unit_target(p, s, p.order) if D.armed(s) else {}
			if foe.is_empty() or u.pos.distance_to(foe.pos) - s.r - D.BUGS[foe.kind].r > sim.reach(p, s) + sim.ember_reach(p, s, foe):
				p.wind = 0.0
				p.aim = u.face
			else:
				p.pos = seat
				p.aim = (foe.pos - seat).angle()
				u.target = foe.id
				sim._attack(p, s, foe)
		p.pos = seat
		p.face = rotate_toward(p.face, p.aim, D.TURN * DT)


## An aura for the whole army reaches those inside as well.
static func _lift(sim: RefCounted, p: Dictionary) -> Array:
	var out := [0.0, 0.0]
	for v: Dictionary in sim.units:
		var a: Dictionary = D.stats(v.kind).get("passive", {}).get("aura", {})
		if a.get("army", false) and (not a.has("for") or sim.lifts(v, a["for"], p)):
			out = [maxf(out[0], a.get("dmg", 0.0)), maxf(out[1], a.get("rate", 0.0))]
	return out


## A rider's stats, its body as wide as the bus.
static func _from_deck(kind: String, girth: float) -> Dictionary:
	var of: Dictionary = D.stats(kind)
	var kept: Dictionary = _aboard.get(kind, {})
	if kept.is_empty() or kept.girth != girth or not is_same(kept.of, of):
		var s := of.duplicate()
		s.r = girth
		kept = {"of": of, "girth": girth, "s": s}
		_aboard[kind] = kept
	return kept.s
