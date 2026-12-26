extends RefCounted
## The formation: a row of slots, each with a kind in it, that comes in as one wave every so many seconds, for nothing.
## What is built decides the rest: a house opens a slot and lets its kinds into the row, a hall changes slots. `sim` is the
## Mission; it is untyped because Mission preloads this file.
## The base has `slots`, every one there could ever be, {kind, charge (part of a troop saved up), age (waves it has had this
## kind)}, `wave`, seconds until the next one, and `waves`, how many there were. What a commander's row does is under `slots`
## in his file, and halls lay theirs over it:
##   start, max, every    slots at first and at most, seconds between two waves
##   mods                 [{slot (from 1, or last or all), power, more, up}]: stronger, more of them, ranks higher
##   breed                how many more come from a slot for each neighbour with the same kind (the Shepherd)
##   fuel                 how much stronger a slot is when the next one is left empty (the Stoker)
##   chain, chain_cap     how much stronger for every slot before it in a line of kinds that change (the Architect)
##   grow, grow_cap       how many more come for every wave a slot keeps its kind (the Gardener)
##   lessons              waves in a slot until an outlaw goes up a rank, one for each rank (the Fence)

const D := preload("res://sim/squad_defs.gd")
const M := preload("res://sim/mission_defs.gd")
const Works := preload("res://sim/mission_works.gd")
const DT := D.DT
const JOB := "job" # what the Fence can put in a slot that is nobody


static func open(sim: RefCounted) -> void:
	sim.off_duty.clear()
	sim.core.slots = []
	var first: Array = sim.who.slots.first
	for i in int(sim.who.slots.max):
		sim.core.slots.append({"kind": first[i] if i < first.size() else "", "charge": 0.0, "age": 0})
	sim.core.wave = float(M.FIRST_WAVE)
	sim.core.waves = 0


# --- what the town makes of the row ---

## The rules of the row with all standing halls laid over them.
static func rules(sim: RefCounted) -> Dictionary:
	var out: Dictionary = sim.who.slots.duplicate()
	out.mods = out.get("mods", []).duplicate()
	for t: Dictionary in Works.standing(sim, "hall"):
		var by: Dictionary = M.setup(sim.who, t.kind).get("slots", {})
		for k: String in by:
			if k == "mods":
				out.mods.append_array(by.mods)
			else:
				out[k] = by[k]
	return out


## How many slots are open.
static func count(sim: RefCounted) -> int:
	var n := int(sim.who.slots.start)
	for t: Dictionary in Works.standing(sim, "house"):
		n += Works.opens(sim, t.kind, t.lift.more)
	return mini(n, sim.core.slots.size())


## Every kind that can go into a slot now.
static func allowed(sim: RefCounted) -> Array:
	var out: Array = sim.who.faces.duplicate()
	for t: Dictionary in Works.standing(sim, "house"):
		for k: String in M.setup(sim.who, t.kind).get("faces", []):
			if not k in out:
				out.append(k)
	return out


## Every kind there could be: the commander's troops, and the job of one who has it.
static func kinds(sim: RefCounted) -> Array:
	var out: Array = sim.who.roster.map(func(r: Dictionary) -> String: return r.kind)
	return out + ([JOB] if sim.who.has("job") else [])


## The house that lets a kind in, or "".
static func house_of(sim: RefCounted, kind: String) -> String:
	for h: String in M.setups(sim.who, "house"):
		if kind in M.setup(sim.who, h).get("faces", []):
			return h
	return ""


## How many more of a kind come for the houses of it past the first one.
static func bonus(sim: RefCounted, kind: String) -> float:
	var h := house_of(sim, kind)
	if h == "" or sim.who.has("gang"):
		return 0.0
	var n: int = Works.standing(sim, "house").filter(func(t: Dictionary) -> bool: return t.kind == h).size()
	return maxf(0.0, n - 1) * M.CROWD


## The open slots as they are now, each {kind, n (how many come in a wave, with what is over saved up), more, power, up,
## shut (the house of its kind is gone: nobody comes), why: [[what it is for, which of those three, how much], ...]}.
static func row(sim: RefCounted) -> Array:
	var r := rules(sim)
	var list: Array = sim.core.slots
	var open_now := count(sim)
	var out: Array = []
	var can := allowed(sim)
	var chain := 0
	for i in open_now:
		var s: Dictionary = list[i]
		var o := {"kind": s.kind, "n": 0.0, "more": 0.0, "power": 0.0, "up": 0, "why": [], "shut": s.kind != "" and not s.kind in can}
		out.append(o)
		var before: String = list[i - 1].kind if i > 0 else ""
		var after: String = list[i + 1].kind if i + 1 < open_now else "-"
		chain = chain + 1 if s.kind != "" and before != "" and before != s.kind else 0
		if s.kind == "":
			continue
		for m: Dictionary in r.mods:
			if str(m.slot) == "all" or str(m.slot) == "last" and i == open_now - 1 or str(m.slot) == str(i + 1):
				for what: String in ["more", "power", "up"]:
					if m.has(what):
						_add(o, "slot", what, m[what])
		if r.has("breed"):
			_add(o, "breed", "more", r.breed * (int(before == s.kind) + int(after == s.kind)))
		if r.has("fuel") and after == "":
			_add(o, "fuel", "power", r.fuel)
		if r.has("chain"):
			_add(o, "chain", "power", minf(r.chain_cap, r.chain * chain))
		if r.has("grow"):
			_add(o, "grow", "more", minf(r.grow_cap, r.grow * s.age))
		_add(o, "house", "more", bonus(sim, s.kind))
		o.n = M.roster(sim.who, s.kind).get("rate", 1.0) * (1.0 + o.more) if not o.shut else 0.0
	return out


static func _add(o: Dictionary, why: String, what: String, by: float) -> void:
	if by > 0.0:
		o[what] += by
		o.why.append([why, what, by])


# --- commands ---

## Why this kind cannot go into slot `i`: "" when it can, else none or locked. An empty kind clears the slot.
static func bar(sim: RefCounted, i: int, kind: String) -> String:
	if sim.over() or i < 0 or i >= count(sim) or kind != "" and not kind in kinds(sim):
		return "none"
	return "" if kind == "" or kind in allowed(sim) else "locked"


## Puts a kind into slot `i`, for all waves from the next one on. There is only one of every outlaw: one who is in another
## slot changes places with whoever is in this.
static func fill(sim: RefCounted, i: int, kind: String) -> bool:
	if bar(sim, i, kind) != "":
		return false
	var list: Array = sim.core.slots
	if list[i].kind == kind:
		return true
	if sim.who.has("gang") and kind != "":
		for s: Dictionary in list:
			if s.kind == kind:
				s.kind = list[i].kind
	list[i].kind = kind
	list[i].age = 0
	return true


# --- waves ---

static func every(sim: RefCounted) -> float:
	return float(rules(sim).every)


static func tick(sim: RefCounted) -> void:
	var c: Dictionary = sim.core
	c.wave -= DT
	if c.wave > 0.0:
		return
	c.wave += every(sim)
	c.waves += 1
	if sim.who.has("gang"):
		_crew(sim)
	else:
		_troops(sim)


static func _troops(sim: RefCounted) -> void:
	var comers: Array = []
	var now := row(sim)
	var free := room(sim)
	for i in now.size():
		var s: Dictionary = sim.core.slots[i]
		if s.kind == "" or now[i].shut:
			continue
		s.charge += now[i].n
		s.age += 1
		var n := mini(int(s.charge + 1e-4), free)
		free -= n
		s.charge = clampf(s.charge - n, 0.0, 1.0)
		var from := _doors(sim, s.kind)
		for k in n:
			comers.append({"kind": s.kind, "rank": mini(M.MAX_RANK, 1 + int(now[i].up)), "power": now[i].power, "from": from[(sim.core.waves + k) % from.size()]})
	if not comers.is_empty():
		Works.send_in(sim, comers)
	sim.events.append({"type": "wave", "n": comers.size(), "pos": sim.core.pos})


## How many more the army takes.
static func room(sim: RefCounted) -> int:
	return maxi(0, M.ARMY - sim.units.filter(func(u: Dictionary) -> bool: return not u.has("expires") and not u.has("leaves")).size())


## The houses a kind comes out of, or the base (-1).
static func _doors(sim: RefCounted, kind: String) -> Array:
	var out := Works.standing(sim, "house").filter(func(t: Dictionary) -> bool: return kind in M.setup(sim.who, t.kind).get("faces", [])).map(func(t: Dictionary) -> int: return t.id)
	return out if not out.is_empty() else [-1]


## The Fence's wave: whoever is new in the row comes, whoever is out of it goes, and the rest learn.
static func _crew(sim: RefCounted) -> void:
	var now := row(sim)
	var on: Array = now.map(func(o: Dictionary) -> String: return o.kind)
	for g: Dictionary in sim.gang.duplicate():
		if not g.kind in on:
			var u: Dictionary = sim._unit(g.id)
			if not u.is_empty():
				sim.events.append({"type": "gone_home", "pos": u.pos})
				sim.units.erase(u)
				sim._ids.erase(u.id)
			sim.gang.erase(g)
			sim.off_duty[g.kind] = g
			g.id = -1
			g.back = 0.0
	for o: Dictionary in now:
		if o.kind == JOB:
			_work(sim, 1.0 + o.more)
		if o.kind in ["", JOB]:
			continue
		var g := Works.outlaw(sim, o.kind)
		if g.is_empty():
			sim.gang.append(sim.off_duty.get(o.kind, {"kind": o.kind, "id": -1, "rank": 1, "back": 0.0, "xp": 0.0})) # walks out of the door in Works._come_back
			sim.off_duty.erase(o.kind)
			continue
		g.xp = g.get("xp", 0.0) + 1.0 + o.more
		var need := lesson(sim, g)
		if need > 0.0 and g.xp >= need:
			g.xp -= need
			Works.promote(sim, g)
	sim.events.append({"type": "wave", "n": 0, "pos": sim.core.pos})


## How many waves an outlaw needs to the next rank or the gear, 0 when there is nothing left.
static func lesson(sim: RefCounted, g: Dictionary) -> float:
	return 0.0 if g.get("gear", false) else float(rules(sim).lessons[mini(g.rank, sim.who.ranks + 1) - 1])


## A job goes one way or another.
static func _work(sim: RefCounted, times: float) -> void:
	var j: Dictionary = sim.who.job
	var ways: Array = j.odds.keys()
	var what: String = ways[sim.rng.rand_weighted(PackedFloat32Array(j.odds.values()))]
	var won := {"copper": 0, "oil": 0}
	if won.has(what):
		won[what] = int(j.pays[what] * times)
	elif what == "ready":
		sim.waits.fill(0.0)
	sim.copper += won.copper
	sim.oil += won.oil
	sim.events.append({"type": "job", "what": what, "copper": won.copper, "oil": won.oil, "pos": sim.core.pos})
