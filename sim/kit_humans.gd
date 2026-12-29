extends RefCounted
## Humans: the abilities and traits only this pack has. Squad calls every kit's hooks (docs/units/kits.md).
## `sim` is the Squad; it is untyped because Squad preloads this file.

const D := preload("res://sim/squad_defs.gd")
const TICKS := ["humans"] # the pack, passives and abilities `tick` is for
const DT := D.DT
const VOLLEY_GAP := 0.09 # seconds between the shots of a salvo
const TOSS_SPEED := 8.0
const YAMATO_SPEED := 24.0
const YAMATO_SEEK := 3.0 # how far from a lost target the next one may be


## False refuses a cast before anything is paid for it.
static func can_use(sim: RefCounted, u: Dictionary, a: Dictionary, at: Vector2) -> bool:
	match a.name:
		"build":
			return not a.has("max") or sim.turrets.filter(func(t: Dictionary) -> bool: return t.get("owner", -1) == u.id).size() < int(a.max)
		"yamato":
			return not _charging(sim, u) and not _toughest(sim, at, D.PICK, true).is_empty()
	return true


## Does a paid cast of one of this pack's own abilities.
static func use(sim: RefCounted, u: Dictionary, a: Dictionary, at: Vector2, power: float) -> void:
	match a.name:
		"cloak":
			u.cloaked = true
			u.veil = maxf(u.veil, 0.1)
		"nuke":
			# Squad sets it off like any blast with a fuse.
			sim.zones.append({"kind": "nuke", "owner": u.id, "pos": at, "radius": a.radius, "dmg": a.dmg * power, "t": a.fuse, "fuse": a.fuse, "stun": 0.0, "spell": true})
		"yamato":
			var b := _toughest(sim, at, D.PICK, true)
			u.queue.clear()
			u.order = sim._rest(u.pos)
			sim.zones.append({"kind": "yamato", "owner": u.id, "target": b.id, "from": u.pos, "pos": b.pos, "radius": 0.5, "dmg": a.dmg * power,
				"t": a.charge, "charge": a.charge, "energy": a.energy})


## Once a tick for every unit; `p` is its passive traits.
static func tick(sim: RefCounted, u: Dictionary, s: Dictionary, p: Dictionary) -> void:
	if u.get("cloaked", false):
		# Energy also refills each tick; what is left over is the drain.
		u.energy -= (float(D.spell(s, "cloak").get("drain", 0.0)) + D.ENERGY.regen) * DT
		if u.energy <= 0.0:
			u.energy = 0.0
			uncloak(sim, u)
		else:
			u.veil = maxf(u.veil, 0.1)
	if s.get("pack", "") != "humans":
		return
	if u.air:
		var r: int = sim.room_at(u.pos)
		if r >= 0:
			u.room = r
	if p.has("rest_regen"):
		if u.hp < u.get("rest_hp", u.hp):
			u.rest = 0.0
		u.rest = u.get("rest", 0.0) + DT
		if u.rest >= p.rest_regen.after and u.hp < u.max_hp:
			u.hp = minf(u.max_hp, u.hp + p.rest_regen.hp * DT)
		u.rest_hp = u.hp
	if p.has("toss"):
		u.toss_cd = u.get("toss_cd", 0.0) - DT
		if u.toss_cd <= 0.0 and not sim.bugs.is_empty() and u.order.type != "move" and (sim.tick + u.id) % 3 == 0:
			_toss(sim, u, s, p.toss)


## Once per blow, after the wind-up. True when it was handled here.
static func attack(sim: RefCounted, u: Dictionary, s: Dictionary, foe: Dictionary, dmg: float) -> bool:
	if not D.spell(s, "yamato").is_empty() and _charging(sim, u):
		return true
	var n := int(s.get("passive", {}).get("salvo", 0))
	if n <= 0:
		return false
	var side := Vector2.from_angle(u.aim).orthogonal() * 0.18
	for i in n:
		sim._fire(u, s, foe, dmg)
		var shot: Dictionary = sim.shots[-1]
		shot.from += side * (i - (n - 1) / 2.0)
		shot.pos = shot.from
		shot.flight += i * VOLLEY_GAP
	sim.events.append({"type": "shoot", "id": u.id, "kind": u.kind, "pos": u.pos, "dir": u.aim})
	return true


## A shot arriving; `target` is empty if its bug is gone.
static func landed(sim: RefCounted, shot: Dictionary, target: Dictionary) -> void:
	if shot.has("toss"):
		var push: float = shot.toss.push
		var out: Vector2 = (shot.to - shot.from).normalized() * shot.splash
		for b: Dictionary in sim.within(D.stats(shot.kind), shot.to, shot.splash):
			sim._hurt_bug(b, shot.dmg, 1.0, true)
			if b.hp > 0.0 and b.get("lift", 0.0) <= 0.0:
				var far := push * (0.5 if D.BUGS[b.kind].weight == "heavy" else 1.0)
				sim.fling(b, b.pos + (b.pos - shot.to + out).normalized() * far)
		sim.events.append({"type": "boom", "pos": shot.to, "radius": shot.splash, "kind": shot.kind})
		# Done here: Squad would look for the bugs where they no longer are.
		shot.splash = 0.0
	elif shot.get("yamato", false):
		if target.is_empty():
			var b := _toughest(sim, shot.to, YAMATO_SEEK)
			if not b.is_empty():
				sim._hurt_bug(b, shot.dmg, 1.0, true)
		sim.events.append({"type": "boom", "pos": shot.to, "radius": 1.2, "kind": "yamato"})


## Once a tick for every zone. True when the kind is this pack's own (Squad then leaves it alone).
static func zone(sim: RefCounted, z: Dictionary) -> bool:
	if z.kind != "yamato":
		return false
	var u: Dictionary = sim._unit(z.owner)
	if u.is_empty() or u.hp <= 0.0:
		z.t = 0.0
		return true
	var b: Dictionary = sim.find(z.target)
	if b.is_empty() or b.hp <= 0.0:
		b = _toughest(sim, z.pos, YAMATO_SEEK)
		if b.is_empty():
			u.energy = minf(D.ENERGY.max, u.energy + z.energy)
			z.t = 0.0
			return true
		z.target = b.id
	z.from = u.pos
	z.pos = b.pos
	u.aim = (b.pos - u.pos).angle()
	u.face = u.aim
	if z.t <= 0.0:
		sim.shots.append({"kind": u.kind, "yamato": true, "pos": u.pos, "from": u.pos, "to": b.pos, "target": b.id, "dmg": z.dmg,
			"splash": 0.0, "t": 0.0, "flight": maxf(0.12, u.pos.distance_to(b.pos) / YAMATO_SPEED), "lob": false})
		sim.events.append({"type": "yamato", "id": u.id, "kind": u.kind, "pos": u.pos, "to": b.pos})
	return true


static func uncloak(sim: RefCounted, u: Dictionary) -> void:
	u.cloaked = false
	sim.events.append({"type": "uncloak", "id": u.id, "kind": u.kind, "pos": u.pos})


static func _charging(sim: RefCounted, u: Dictionary) -> bool:
	return sim.zones.any(func(z: Dictionary) -> bool: return z.kind == "yamato" and z.owner == u.id)


## The bug with the most health left within `r` of `at`, or with `closest` the one nearest it.
static func _toughest(sim: RefCounted, at: Vector2, r: float, closest := false) -> Dictionary:
	if sim.aimed_at != -1:
		return sim.find(sim.aimed_at)
	var best := {}
	var top := -INF
	for b: Dictionary in sim.near(at, r):
		var score: float = D.BUGS[b.kind].r - b.pos.distance_to(at) if closest else b.hp
		if score > top:
			top = score
			best = b
	return best


## Lobs a charge at the nearest bug.
static func _toss(sim: RefCounted, u: Dictionary, s: Dictionary, p: Dictionary) -> void:
	var foe := {}
	var bd := INF
	for b: Dictionary in sim.within(s, u.pos, p.range + s.r):
		var d: float = b.pos.distance_to(u.pos)
		if d < bd and b.get("lift", 0.0) <= 0.0:
			bd = d
			foe = b
	if foe.is_empty():
		return
	u.toss_cd = p.every
	if p.has("pays"):
		sim._bleed(u, p.pays * sim.rank_power(u))
	sim.shots.append({"kind": u.kind, "toss": p, "pos": u.pos, "from": u.pos, "to": foe.pos, "target": -1, "dmg": p.dmg * sim.unit_stat(u, "dmg") / s.dmg,
		"splash": p.radius, "t": 0.0, "flight": maxf(0.3, bd / TOSS_SPEED), "lob": true})
	sim.events.append({"type": "toss", "id": u.id, "kind": u.kind, "pos": u.pos, "to": foe.pos})
