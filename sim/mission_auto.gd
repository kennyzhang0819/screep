extends RefCounted
## What troops do by themselves: they gather before their line, set out together on the beat of M.WAVE, and march down the
## land at whatever is there, healers, the unarmed and heroes behind them, guns
## set up where the fight is, and everybody who can cast something does. Both sides are led by this same hand. A unit the
## player has given an order (`led`, only with M.MICRO) is left alone. `sim` is one side of a match (mission.gd); it is untyped
## because that preloads this file.

const D := preload("res://sim/squad_defs.gd")
const M := preload("res://sim/mission_defs.gd")
const Casters := preload("res://sim/kit_casters.gd")

const THINK := 10 # ticks between two looks of one unit at what it should do
const BEHIND := 2.5 # tiles healers keep behind the first of the army
const APART := 1.3 # tiles between two who wait for the wave
const PACK_UP := 2.5 # seconds without a target before a gun that has set up moves on
const REST := {"low": 0.35, "high": 0.9} # shares of health at which a kind that only rests underground digs in and comes out
const HOP_AT := 0.5 # share of health under which one that can leaps back
const LEAST := 3 # enemies together that are worth an ability
const BAR := 1.5 # what a cast has to be worth at first, in enemies it takes out of the fight for 50 energy
const EASE := 0.15 # by how much less it does with every look at which it had something, but nothing worth it
const FLOOR := 0.1 # and what it always has to


static func act(sim: RefCounted) -> void:
	var lead := _first(sim) if _somebody_follows(sim) else {}
	for u: Dictionary in sim.units.duplicate():
		if (sim.tick + u.id) % THINK != 0 or u.hp <= 0.0 or u.has("led") or u.shift > 0.0 or u.has("reel"):
			continue
		_step_over(sim, u)
		_cast(sim, u)
		if sim.busy(u) or not u.has("sham") and _set_up(sim, u) or sim.rooted_by_mode(u):
			continue
		if _leads(sim, u) and not (sim.alone and lead.is_empty()):
			_follow(sim, u, lead, "attack_move")
		elif fights(u) and not sim.alone and not out(sim, u):
			_gather(sim, u)
		elif not u.cargo.is_empty() or D.stats(u.kind).get("passive", {}).has("drones"):
			_carry_on(sim, u)
		elif fights(u):
			_go_on(sim, u)
		else:
			_follow(sim, u, lead)


## Whether anybody who thinks this tick goes behind the first of the army.
static func _somebody_follows(sim: RefCounted) -> bool:
	var tick: int = sim.tick
	for u: Dictionary in sim.units:
		if (tick + u.id) % THINK == 0 and (not fights(u) or _leads(sim, u)):
			return true
	return false


## The first of the army: of those who fight and are on their way, the one with the least left to go.
static func _first(sim: RefCounted) -> Dictionary:
	var front := INF
	var lead := {}
	var goal: Vector2 = sim.theirs()
	for u: Dictionary in sim.units:
		if fights(u) and not _leads(sim, u) and (sim.alone or out(sim, u)):
			var left: float = u.pos.distance_squared_to(goal)
			if left < front:
				front = left
				lead = u
	return lead


## Buildings may stand anywhere, so a town can shut its own troops in. Whoever is caught inside steps over the houses.
static func _step_over(sim: RefCounted, u: Dictionary) -> void:
	var c := Vector2i(u.pos.floor())
	if u.air or not sim.own_ground(c) or (sim.tick + u.id) % (THINK * 6) != 0 or sim._open_cell(c) and sim.leads_out(c):
		return
	u.pos = sim.way_out(u.pos)
	u.was = u.pos
	u.last = u.pos
	u.erase("trail")


## Whether a unit is on its way: it went with a wave, was made for the moment, or is far from home already.
static func out(sim: RefCounted, u: Dictionary) -> bool:
	return u.has("gone") or u.has("expires") or (u.pos.x - sim.spot(sim.plan.home.gather).x) * sim.ahead.x > 8.0


## A place of its own among those who wait for the wave, seven abreast.
static func _gather(sim: RefCounted, u: Dictionary) -> void:
	if u.has("waited"):
		return
	u.waited = true
	var i: int = sim.sent + u.id
	var at: Vector2 = sim.spot(sim.plan.home.gather) + Vector2(-sim.ahead.x * (i / 7 % 4), i % 7 - 3) * APART
	sim.order([u.id], "attack_move", sim.room_point(0, at))


const NOBODY := []
static var _fighters := {} # kind -> fights


## Whether a unit goes in front: it has a weapon, now or once it has set up, or drones that are one, or it carries somebody who has.
static func fights(u: Dictionary) -> bool:
	var got: Variant = _fighters.get(u.kind)
	if got == null:
		var s := D.stats(u.kind)
		got = D.armed(s) or s.role != "heal" and D.armed(D.stats(u.kind, true)) or s.get("passive", {}).has("drones")
		_fighters[u.kind] = got
	return got or not u.get("cargo", NOBODY).is_empty()


## A carrier has no weapon that would stop it: it stands while its drones or riders have somebody, and goes for the enemy else.
static func _carry_on(sim: RefCounted, u: Dictionary) -> void:
	if u.target != -1:
		if u.order.type != "stop":
			sim.order([u.id], "stop")
	else:
		_go_on(sim, u)


## Off toward the enemy. In the rounds (`alone`) after whoever is nearest now, not after where somebody was.
static func _go_on(sim: RefCounted, u: Dictionary) -> void:
	var fresh: bool = u.order.type == "stop" or u.has("waited")
	if not fresh and (not sim.alone or sim.marching or u.target != -1 or u.order.type != "attack_move"):
		return
	u.erase("waited")
	var to: Vector2 = sim.goal(u)
	if fresh or sim.room_point(0, to).distance_to(u.order.at) > 1.5:
		sim.order([u.id], "attack_move", to)


## Whether this is the commander's hero, who never goes alone.
static func _leads(sim: RefCounted, u: Dictionary) -> bool:
	return sim.who.has("hero") and u.kind == sim.who.hero.kind


## Behind the first of the army, or at home while there is none.
static func _follow(sim: RefCounted, u: Dictionary, lead: Dictionary, how := "move") -> void:
	var to: Vector2 = sim.follow_at(u, lead) if not lead.is_empty() else sim.left_alone(u)
	if u.pos.distance_to(to) > 1.5 and (u.order.type == "stop" or u.order.at.distance_to(to) > 1.5):
		sim.order([u.id], how, sim.room_point(0, to))


## Changes a unit's mode where that helps; true while it has nothing else to do.
static func _set_up(sim: RefCounted, u: Dictionary) -> bool:
	var plain := D.stats(u.kind)
	if not plain.has("mode"):
		return false
	if D.rests(u.kind):
		if u.hp > u.max_hp * REST.high if u.moded else u.hp < u.max_hp * REST.low:
			sim.set_mode(u.id, not u.moded)
		return u.moded
	var there := D.stats(u.kind, true)
	var ring: Dictionary = plain.mode.get("circle", {})
	if not D.armed(there):
		return false
	var foe := {}
	if ring.is_empty():
		foe = _nearest(sim, u, there, there.range + there.r - (0.0 if u.moded else 1.0), there.get("min", 0.0))
	else:
		var at := crowd(sim, u.pos, ring.reach, ring.radius, 1, true)
		if at != Vector2.INF:
			u.idle = 0.0
			if not u.moded or sim.near(u.mark, ring.radius).is_empty():
				sim.set_mode(u.id, true, at)
			return true
	if not foe.is_empty():
		u.idle = 0.0
		if not u.moded:
			sim.set_mode(u.id, true)
		return true
	u.idle = u.get("idle", 0.0) + THINK * D.DT
	if u.moded and u.idle >= PACK_UP:
		sim.set_mode(u.id, false)
	return u.moded


static func _nearest(sim: RefCounted, u: Dictionary, s: Dictionary, far: float, least: float) -> Dictionary:
	var best := {}
	var bd := INF
	for b: Dictionary in sim.near(u.pos, far):
		var d: float = b.pos.distance_to(u.pos)
		if d < bd and d >= least and D.can_hit(s, D.BUGS[b.kind].get("air", false)):
			bd = d
			best = b
	return best


## The place within `reach` of `mid` with the most enemies round it, INF under `least`; with `low` only those on the ground. Bosses do
## not count for what only `stops`.
static func crowd(sim: RefCounted, mid: Vector2, reach: float, r: float, least: int, low := false, stops := false) -> Vector2:
	var foes: Array = sim.near(mid, reach)
	if low:
		foes = sim._low(foes)
	var best := Vector2.INF
	var most := least - 1
	for i in range(0, foes.size(), maxi(1, foes.size() / 10)):
		var n: int = _stoppable(sim, foes[i].pos, r) if stops else sim.near(foes[i].pos, r).size()
		if n > most and foes[i].pos.distance_to(mid) <= reach:
			most = n
			best = foes[i].pos
	return best


static func _stoppable(sim: RefCounted, at: Vector2, r: float) -> int:
	return sim.near(at, r).filter(func(b: Dictionary) -> bool: return not sim.unbowed(b.kind)).size()


# --- abilities ---

## Uses the ability that is worth most for its energy, if it is worth enough. The longer a unit has had something to cast at, the
## less that takes, so nobody waits for ever.
static func _cast(sim: RefCounted, u: Dictionary) -> void:
	var list := D.spells(sim.ustats(u))
	if list.is_empty() or u.get("holding", -1) != -1 or sim.silenced(u):
		return
	var best := -1
	var most := -INF
	var to := Vector2.INF
	var whom := -1
	for i in list.size():
		var a: Dictionary = list[i]
		if a.get("auto", false) or not sim.can_use(u, i):
			continue
		var id := -1
		var at := Vector2.INF
		var worth := INF # an ability without a choice goes off as soon as there is somebody for it
		if a.name in Casters.PLANNED:
			var got := Casters.advise(sim, u, a)
			at = got.get("at", Vector2.INF)
			worth = got.get("worth", 0.0)
			id = got.get("id", -1)
		else:
			at = _aim(sim, u, a)
			if list.size() > 1 and at != Vector2.INF:
				worth = Casters.worth(sim, u, a, at)
		if at != Vector2.INF and worth > most:
			best = i
			most = worth
			to = at
			whom = id
	if best == -1:
		return
	if most < maxf(FLOOR, BAR - EASE * u.get("urge", 0)):
		u.urge = u.get("urge", 0) + 1
		return
	u.urge = 0
	sim.cast(u.id, to, whom, best)


## Where to use an ability now, INF for not yet.
static func _aim(sim: RefCounted, u: Dictionary, a: Dictionary) -> Vector2:
	match a.name:
		"harpoon":
			var at := crowd(sim, u.pos, a.reach, a.radius, LEAST, true)
			return at if at == Vector2.INF or at.distance_to(u.pos) >= 1.5 else Vector2.INF
		"oil":
			var at := crowd(sim, u.pos, a.reach, a.radius, LEAST, true)
			for z: Dictionary in sim.zones:
				if z.kind == "oil" and at != Vector2.INF and z.pos.distance_to(at) < z.radius + a.radius * 0.5:
					return Vector2.INF
			return at
		"barrage", "meteor", "volley", "charge", "timewarp", "nova_ball":
			return crowd(sim, u.pos, a.reach, a.radius, LEAST)
		"dominate", "yamato", "lift":
			return _strongest(sim, u, a, 150.0)
		"fuse_bomb":
			return _strongest(sim, u, a, 100.0)
		"nova", "quake":
			return u.pos if sim.near(u.pos, a.radius).size() >= LEAST else Vector2.INF
		"fear":
			return u.pos if _stoppable(sim, u.pos, a.radius) >= LEAST else Vector2.INF
		"shield":
			# For those round him, once the enemy is close enough to shoot at them.
			var friends: Array = sim.units.filter(func(v: Dictionary) -> bool: return v.pos.distance_to(u.pos) <= a.radius)
			return u.pos if friends.size() >= 2 and not sim.near(u.pos, a.radius + 4.0).is_empty() else Vector2.INF
		"stasis":
			var at := crowd(sim, u.pos, a.reach, a.radius, LEAST, true, true)
			return Vector2.INF if sim.zones.any(func(z: Dictionary) -> bool: return z.kind == "stasis" and z.pos.distance_to(at) < z.radius * 2.0) else at
		"changeling":
			return u.pos if not sim.near(u.pos, 10.0).is_empty() else Vector2.INF
		"cloak":
			return u.pos if not u.get("cloaked", false) and not sim.near(u.pos, sim.ustats(u).range + 1.5).is_empty() else Vector2.INF
		"align":
			return u.pos if sim.near(u.pos, sim.ustats(u).range + 1.0).any(func(b: Dictionary) -> bool: return D.BUGS[b.kind].weight == "heavy") else Vector2.INF
		"rampart":
			var foes: Array = sim.near(u.pos, a.reach).filter(func(b: Dictionary) -> bool: return b.body.has("rank"))
			return u.pos.lerp(foes[0].pos, 0.6) if foes.size() >= LEAST else Vector2.INF
		"build":
			var at: Vector2 = u.pos + sim.ahead * 1.5
			if a.has("near"): # thrown at the nearest it can hit, to land so far short of him
				var foe := _nearest_for(sim, u, a)
				if foe.is_empty():
					return Vector2.INF
				at = foe.pos.move_toward(u.pos, a.near)
			var c: Vector2i = sim._build_spot(u, at)
			return at if c.x >= 0 and sim._open_cell(c) and not sim.near(at, D.TURRETS[a.turret].range).is_empty() else Vector2.INF
		"hop":
			# The hurt leap back out of it, onto open floor.
			var to: Vector2 = u.pos - sim.ahead * a.range
			return to if u.hp < u.max_hp * HOP_AT and sim._open_cell(Vector2i(to.floor())) and not sim.near(u.pos, 1.5).is_empty() else Vector2.INF
	for kit: GDScript in sim.MORE:
		var got: Dictionary = kit.advise(sim, u, a)
		if not got.is_empty():
			return got.at
	return Vector2.INF


## The nearest enemy in reach of a builder that its gun can hit.
static func _nearest_for(sim: RefCounted, u: Dictionary, a: Dictionary) -> Dictionary:
	var foes: Array = sim.near(u.pos, a.reach)
	if D.TURRETS[a.turret].get("hits", "") == "ground":
		foes = sim._low(foes)
	var best := {}
	var bd := INF
	for b: Dictionary in foes:
		var d: float = b.pos.distance_to(u.pos)
		if d < bd:
			bd = d
			best = b
	return best


## Whoever in reach has the most health left, over `least`, that the ability can take.
static func _strongest(sim: RefCounted, u: Dictionary, a: Dictionary, least: float) -> Vector2:
	var best := {}
	for b: Dictionary in sim.near(u.pos, a.reach):
		if b.body.has("rank") and b.hp > best.get("hp", least) and sim.can_take(u, a, b):
			best = b
	return best.get("pos", Vector2.INF)
