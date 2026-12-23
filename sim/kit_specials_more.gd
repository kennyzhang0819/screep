extends RefCounted
## Specials, the rest of the units that belong to no faction: what only these units do. Squad calls the hooks (docs/units/kits.md).
## `sim` is the Squad; it is untyped because Squad preloads this file.

const D := preload("res://sim/squad_defs.gd")
const TICKS := ["rewind", "lodestone", "fate"] # the pack, passives and abilities `tick` is for
const DT := D.DT
const HZ := float(D.TICK_HZ)
const SAMPLE := 8 # ticks between two looks a clock takes at its room
const NUDGE := 0.3 # an ally that would go back less than this, and gain no health, is not worth a cast
const LOOK := 3 # ticks between two looks a lodestone takes round itself
const PROGRESS := 0.4 # tiles nearer the hive a dragged bug must get within a lodestone's `patience`
const RINGING := "last_bell_ring" # the sprites a bell wears while it rings
const CRACKED := "last_bell_spent" # and for the rest of the round
const LUCK := {"speed": "luck_speed", "rate": "luck_rate", "dmg": "luck_dmg"} # a boon's key, and where the part of it that is a die's is kept
## What each face of a fate die is called, from 1.
const FATES := ["Bad Luck", "Kind Hand", "Cold Door", "Quick Hands", "New Friend", "Thunderclap"]


## False refuses a cast before anything is paid for it.
static func can_use(sim: RefCounted, u: Dictionary, a: Dictionary, _at: Vector2) -> bool:
	match a.name:
		"rewind":
			return _returns(sim, u, a).any(func(r: Dictionary) -> bool: return r.gain >= 1.0 or r.from.distance_to(r.to) > NUDGE)
		"last_toll":
			return sim.state == "wave" and fresh(sim, u) and room_of(sim, u) >= 0
	return true


## Does a paid cast of one of this file's own abilities.
static func use(sim: RefCounted, u: Dictionary, a: Dictionary, _at: Vector2, _power: float) -> void:
	match a.name:
		"rewind":
			_rewind(sim, u, a)
		"last_toll":
			_toll(sim, u, a, false)


## Once a tick for every unit; `p` is its passive traits.
static func tick(sim: RefCounted, u: Dictionary, s: Dictionary, p: Dictionary) -> void:
	if u.has("fated") or u.has("boon") and LUCK.values().any(func(k: String) -> bool: return u.boon.has(k)):
		_wear_off(u)
	if s.get("ability", {}).get("name", "") == "rewind" and sim.tick % SAMPLE == 0:
		_remember(sim, u, s.ability)
	if u.has("tolled") and fresh(sim, u):
		u.erase("tolled")
		u.erase("look")
	if p.has("lodestone"):
		_drag(sim, u, p.lodestone)
	if p.has("fate"):
		_roll(sim, u, p.fate)


## Once per blow, after the wind-up. True when it was handled here.
static func attack(_sim: RefCounted, _u: Dictionary, _s: Dictionary, _foe: Dictionary, _dmg: float) -> bool:
	return false


## A shot arriving; `target` is empty if its bug is gone.
static func landed(_sim: RefCounted, _shot: Dictionary, _target: Dictionary) -> void:
	pass


## Once a tick for every zone. True when the kind is this file's own (Squad then leaves it alone).
static func zone(sim: RefCounted, z: Dictionary) -> bool:
	match z.kind:
		"toll":
			_spare(sim, z.room)
			if z.t <= 0.0 and not sim.find(z.owner).is_empty():
				sim.find(z.owner).look = CRACKED
		"fate_cold":
			if (sim.tick + int(z.by)) % 2 == 0:
				for b: Dictionary in sim.bugs:
					if b.get("chilled", -1) != z.by and b.hp > 0.0 and sim.room_at(b.pos) == z.room:
						b.chilled = z.by
						b.stasis = maxf(b.get("stasis", 0.0), z.freeze)
						b.stun = maxf(b.stun, z.freeze)
						b.biting = false
						sim.events.append({"type": "fate_chill", "id": b.id, "pos": b.pos})
		"fate_friend":
			# Lands from here, not from the die's own turn, so the list of units is not changed while it is walked.
			for i in D.stats(z.friend).get("brood", 1):
				sim._add_unit(z.friend, sim.landing(z.room), 1, z.room)
			z.t = 0.0
		"fate_clap":
			var foes: Array = sim.bugs.filter(func(b: Dictionary) -> bool: return b.hp > 0.0 and sim.room_at(b.pos) == z.room)
			if foes.size() >= int(z.crowd) or z.t <= 0.0:
				z.t = 0.0
				for b: Dictionary in foes:
					sim._hurt_bug(b, z.dmg)
				sim.events.append({"type": "fate_clap", "room": z.room, "pos": z.pos, "hits": foes.map(func(b: Dictionary) -> Vector2: return b.pos)})
		_:
			return false
	return true


## Once a tick for every bug with a `spell` (any value a kit has put on it). True when the bug's whole turn is done here.
static func spelled(_sim: RefCounted, _b: Dictionary, _s: Dictionary) -> bool:
	return false


## What is left of a bite on a unit, before its armor.
static func soften(sim: RefCounted, u: Dictionary, dmg: float, _from: Dictionary) -> float:
	if dmg <= 0.0:
		return dmg # another kit has taken all of it
	if u.get("spared", -1) < sim.tick:
		if u.has("expires") or not _kills(sim, u, dmg):
			return dmg
		var bell := _bell_for(sim, u)
		if bell.is_empty():
			return dmg
		_toll(sim, bell, D.stats(bell.kind).ability, true)
	var room: float = u.hp - 1.0 + (u.bark if u.max_bark > 0.0 else 0.0) + (u.ward if u.ward_t > 0.0 else 0.0)
	return minf(dmg, room + _armor(sim, u)) if room >= 1.0 else 0.0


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
static func advise(sim: RefCounted, u: Dictionary, a: Dictionary) -> Dictionary:
	match a.name:
		"rewind":
			var gain := 0.0
			for r: Dictionary in _returns(sim, u, a):
				gain += r.gain
			if gain >= 250.0:
				return {"at": u.pos, "worth": gain}
		"last_toll":
			var low: int = sim.units.filter(func(v: Dictionary) -> bool: return room_of(sim, v) == room_of(sim, u) and v.hp < v.max_hp * 0.3 and not v.has("expires")).size()
			if fresh(sim, u) and low >= 3:
				return {"at": u.pos, "worth": low * 150.0}
	return {}


## The room a unit counts for: a flyer's is the one under it, -1 over none.
static func room_of(sim: RefCounted, u: Dictionary) -> int:
	return sim.room_at(u.pos) if u.air else u.room


# --- the rewind clock ---

## Writes down where every ally in the clock's room is and how it does, in `u.past`, newest last.
static func _remember(sim: RefCounted, u: Dictionary, a: Dictionary) -> void:
	var r := room_of(sim, u)
	if r < 0:
		return
	for v: Dictionary in sim.units:
		if v.hp <= 0.0 or room_of(sim, v) != r:
			continue
		if not v.has("past"):
			v.past = []
		if not v.past.is_empty() and v.past[-1].tick == sim.tick:
			continue # another clock has just done it
		v.past.append({"tick": sim.tick, "pos": v.pos, "hp": v.hp, "bark": v.bark, "room": r, "air": v.air})
		while v.past[0].tick < sim.tick - a.back * HZ:
			v.past.pop_front()


## Where each ally in the clock's room would go back to, {id, from, to, gain, bark, way}. Only an unbroken
## stay in this room counts: not what was before it came in, rode something or went underground.
static func _returns(sim: RefCounted, u: Dictionary, a: Dictionary) -> Array:
	var out: Array = []
	var r := room_of(sim, u)
	if r < 0:
		return out
	for v: Dictionary in sim.units:
		if v.hp <= 0.0 or not v.has("past") or room_of(sim, v) != r:
			continue
		var next: int = sim.tick
		var then := {}
		var way := PackedVector2Array([v.pos])
		for i in range(v.past.size() - 1, -1, -1):
			var q: Dictionary = v.past[i]
			if q.room != r or next - q.tick > SAMPLE + 1 or q.tick < sim.tick - a.back * HZ - 1.0:
				break
			next = q.tick
			then = q
			way.append(q.pos)
		if then.is_empty():
			continue
		var to: Vector2 = then.pos
		if sim.rooted_by_mode(v) or v.shift > 0.0 or then.air != v.air or D.stats(v.kind).speed <= 0.0:
			to = v.pos
		elif not v.air and (sim.room_at(to) != r or not sim.walkable(Vector2i(to.floor()))):
			to = sim.room_point(r, to)
		out.append({"id": v.id, "kind": v.kind, "from": v.pos, "to": to, "gain": maxf(0.0, minf(then.hp, v.max_hp) - v.hp), "bark": then.bark, "way": way})
	return out


static func _rewind(sim: RefCounted, u: Dictionary, a: Dictionary) -> void:
	var back := _returns(sim, u, a)
	for r: Dictionary in back:
		var v: Dictionary = sim.find(r.id)
		v.hp += r.gain
		v.bark = clampf(r.bark, v.bark, v.max_bark)
		v.erase("past") # time already turned back is not there to turn back again
		if r.from == r.to:
			continue
		v.pos = r.to
		v.was = r.to
		v.last = r.to
		v.creep_at = r.to
		v.way = Vector2.INF
		v.wind = 0.0
		v.dash = 0.0
		v.out = 0.0
		v.stuck = 0.0
		v.best = INF
		v.since = 0.0
		v.returning = false
		v.erase("shade")
		if v.order.type in ["stop", "hold"]:
			v.order.at = r.to
	sim.events.append({"type": "rewind", "id": u.id, "kind": u.kind, "pos": u.pos, "room": room_of(sim, u), "back": back})


# --- the last bell ---

## Whether a bell has yet to ring this round.
static func fresh(sim: RefCounted, u: Dictionary) -> bool:
	return u.get("tolled", -1) != sim.round


## A bell that can ring for `u` by itself.
static func _bell_for(sim: RefCounted, u: Dictionary) -> Dictionary:
	if sim.state != "wave":
		return {}
	var r := room_of(sim, u)
	for v: Dictionary in sim.units:
		if v.hp > 0.0 and D.stats(v.kind).get("ability", {}).get("name", "") == "last_toll" and r >= 0 and room_of(sim, v) == r and fresh(sim, v):
			return v
	return {}


static func _toll(sim: RefCounted, u: Dictionary, a: Dictionary, auto: bool) -> void:
	var r := room_of(sim, u)
	u.tolled = sim.round
	u.look = RINGING
	u.ab = float(a.cd)
	sim.zones.append({"kind": "toll", "room": r, "owner": u.id, "pos": u.pos, "t": float(a.time), "time": float(a.time)})
	_spare(sim, r)
	sim.events.append({"type": "toll", "id": u.id, "kind": u.kind, "pos": u.pos, "room": r, "time": a.time, "auto": auto})


## Nobody in the room can die until the end of the next tick.
static func _spare(sim: RefCounted, room: int) -> void:
	for v: Dictionary in sim.units:
		if room_of(sim, v) == room:
			v.spared = sim.tick + 1


## Whether a bite would be a unit's last, reckoned as Squad._hurt_squad does.
static func _kills(sim: RefCounted, u: Dictionary, dmg: float) -> bool:
	if maxf(1.0, dmg) < u.hp:
		return false
	var p: Dictionary = sim.ustats(u).get("passive", {})
	var left := maxf(1.0, dmg - _armor(sim, u))
	if p.has("barrier") and u.ward_cd <= 0.0:
		left -= p.barrier.soak * pow(D.RANK_MULT, u.rank - 1)
	elif u.ward_t > 0.0:
		left -= u.ward
	return left - (u.bark if u.max_bark > 0.0 else 0.0) >= u.hp


static func _armor(sim: RefCounted, u: Dictionary) -> float:
	return sim.ustats(u).get("passive", {}).get("armor", 0.0) + u.aura_armor + sim.boon(u, "armor")


# --- the lodestone ---

## Looks for bugs to drag now and then, and eases them a little nearer every tick. A bug keeps its own way:
## the pull is always less than its own steps, and it lets go of one that gets nowhere.
static func _drag(sim: RefCounted, u: Dictionary, p: Dictionary) -> void:
	if (sim.tick + u.id) % LOOK == 0 or not u.has("hauls"):
		u.hauls = []
		for b: Dictionary in sim.near(u.pos, p.radius):
			if not D.BUGS[b.kind].get("air", false) and b.pos.distance_to(u.pos) <= p.radius and _keeps_up(sim, b, p) and sim._clear_line(b.pos, u.pos):
				u.hauls.append(b.id)
	for id: int in u.hauls:
		var b: Dictionary = sim.find(id)
		if b.is_empty() or b.hp <= 0.0 or b.get("hauled", -1) == sim.tick or not _loose(b):
			continue
		var s: Dictionary = D.BUGS[b.kind]
		var gap: float = b.pos.distance_to(u.pos) - s.r - D.stats(u.kind).r
		if gap <= 0.1:
			continue
		b.hauled = sim.tick
		var pull: float = minf(p.pull * (p.heavy if s.weight == "heavy" else 1.0), p.most * sim.bug_speed(b))
		b.pos = sim._slide(b.pos, b.pos + (u.pos - b.pos).normalized() * minf(gap, pull * DT), s.r, true)


## Whether nothing else has hold of a bug and it is on its feet and walking.
static func _loose(b: Dictionary) -> bool:
	return not b.biting and b.stun <= 0.0 and b.get("lift", 0.0) <= 0.0 and b.get("pin", 0.0) <= 0.0 and b.get("fear", 0.0) <= 0.0 and not b.get("stuck", false)


## False while a bug is let go: it has come no nearer the hive for `patience` seconds of being dragged.
static func _keeps_up(sim: RefCounted, b: Dictionary, p: Dictionary) -> bool:
	if sim.tick < b.get("freed", 0):
		return false
	var left: float = sim.flow_at(b.pos)
	if not b.has("led") or sim.tick - b.led.seen > HZ:
		b.led = {"left": left, "since": sim.tick, "seen": sim.tick}
	b.led.seen = sim.tick
	if left < b.led.left - PROGRESS:
		b.led.left = left
		b.led.since = sim.tick
	elif sim.tick - b.led.since > p.patience * HZ:
		b.freed = sim.tick + int(p.rest * HZ)
		b.erase("led")
		return false
	return true


# --- the fate die ---

## A die rolls when a wave is called, and does what it shows once it lies still. `u.fate` {face, t, wave}.
static func _roll(sim: RefCounted, u: Dictionary, p: Dictionary) -> void:
	if not u.has("fate"):
		# One that joins as a wave is called rolls for it; later it waits for the next.
		u.fate = {"face": 0, "t": 0.0, "wave": 0 if sim._wave_t > D.WAVE_EVERY - 2.0 * DT else sim.wave}
	var f: Dictionary = u.fate
	if sim.state != "wave":
		f.wave = 0
		return
	if f.wave != sim.wave:
		f.wave = sim.wave
		f.face = sim.rng.randi_range(1, 6)
		f.t = float(p.roll)
		u.look = "fate_die_roll"
		sim.events.append({"type": "fate_roll", "id": u.id, "kind": u.kind, "pos": u.pos, "face": f.face, "time": f.t})
	if f.t > 0.0:
		f.t -= DT
		if f.t <= 0.0:
			u.look = "fate_die_%d" % f.face
			if room_of(sim, u) >= 0:
				_befall(sim, u, p, f.face)


static func _befall(sim: RefCounted, u: Dictionary, p: Dictionary, face: int) -> void:
	var r := room_of(sim, u)
	var ours: Array = sim.units.filter(func(v: Dictionary) -> bool: return v.hp > 0.0 and room_of(sim, v) == r)
	var power: float = pow(D.RANK_MULT, u.rank - 1) * (1.0 + sim.buffs.dmg)
	var e := {"type": "fate", "id": u.id, "kind": u.kind, "pos": u.pos, "room": r, "face": face, "name": FATES[face - 1]}
	match face:
		1:
			for v: Dictionary in ours:
				_gift(v, "speed", -p.slow, p.slow_time)
		2:
			for v: Dictionary in ours:
				v.hp = minf(v.max_hp, v.hp + v.max_hp * p.heal)
		3:
			sim.zones.append({"kind": "fate_cold", "by": sim._id(), "room": r, "pos": sim.rooms[r].centre, "t": float(p.cold_time), "time": float(p.cold_time), "freeze": float(p.freeze)})
		4:
			for v: Dictionary in ours:
				# Flames, rays and healing hands have no pace of their own: they do as much more instead.
				_gift(v, "dmg" if D.stats(v.kind).role in ["cone", "beam", "heal"] else "rate", p.rate, p.rate_time)
		5:
			var kinds: Array = D.basics().filter(func(k: String) -> bool: return sim.allows(k) and D.stats(k).pack != D.stats(u.kind).pack)
			e.friend = kinds[sim.rng.randi_range(0, kinds.size() - 1)] if not kinds.is_empty() else "guard"
			sim.zones.append({"kind": "fate_friend", "room": r, "pos": sim.rooms[r].centre, "t": 1.0, "friend": e.friend})
		6:
			sim.zones.append({"kind": "fate_clap", "by": u.id, "room": r, "pos": sim.rooms[r].centre, "t": float(p.wait), "time": float(p.wait), "crowd": int(p.crowd), "dmg": p.blast * power})
	sim.events.append(e)


## A share of `key` a unit has for a while: `u.fated` [{key, k, t}]. It is carried in the unit's boon, which
## also keeps the sums under the names in LUCK, so a body that was copied with its boon alone gives them back.
static func _gift(v: Dictionary, key: String, k: float, time: float) -> void:
	if not v.has("fated"):
		v.fated = []
	v.fated.append({"key": key, "k": k, "t": time})
	_weigh(v)


static func _wear_off(v: Dictionary) -> void:
	for g: Dictionary in v.get("fated", []):
		g.t -= DT
	if not v.has("fated") or v.fated.any(func(g: Dictionary) -> bool: return g.t <= 0.0):
		v.fated = v.get("fated", []).filter(func(g: Dictionary) -> bool: return g.t > 0.0)
		_weigh(v)
		if v.fated.is_empty():
			v.erase("fated")


## Brings a unit's boon in line with what is left in `fated`.
static func _weigh(v: Dictionary) -> void:
	if not v.has("boon"):
		v.boon = {}
	var now := {}
	for g: Dictionary in v.fated:
		now[g.key] = now.get(g.key, 0.0) + g.k
	for key: String in LUCK:
		var mark: String = LUCK[key]
		if v.boon.has(mark) or now.has(key):
			v.boon[key] = v.boon.get(key, 0.0) - v.boon.get(mark, 0.0) + now.get(key, 0.0)
			v.boon[mark] = now.get(key, 0.0)
			for k: String in [key, mark]:
				if absf(v.boon[k]) < 1e-6:
					v.boon.erase(k)
