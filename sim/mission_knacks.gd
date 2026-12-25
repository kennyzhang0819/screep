extends RefCounted
## What only some commanders do. The Stoker's machines leave shells that can be lit again (`husks` in his file), the
## Architect's hit harder the more of them hang together (`web`), the Gardener's take root where they stand still (`roots`).
## And the powers that go with it. `sim` is the Mission; it is untyped because Mission preloads this file.

const D := preload("res://sim/squad_defs.gd")
const M := preload("res://sim/mission_defs.gd")
const DT := D.DT
const RULES := ["husks", "web", "roots"]
const WEAVE := 8 # ticks between two looks at who hangs together
const STEP := 0.04 # square of how far a body may be nudged without being torn out
const FEED := 8.0 # tiles round a Heartwood within which it feeds bark: a mission is one single room
const PIECE := 0.6 # tiles from one piece of a hedge to the next
const HUNT := 9.0 # tiles at which a pillar of light goes for somebody


static func open(sim: RefCounted) -> void:
	sim.husks.clear()
	sim.threads.clear()
	sim.lances.clear()
	_learn(sim)


## The commander's rules with what he knows by now laid over them.
static func _learn(sim: RefCounted) -> void:
	sim.knack.clear()
	for what: String in RULES:
		if sim.who.has(what):
			var out: Dictionary = sim.who[what]
			for id: String in sim.known:
				out = out.merged(M.upgrade(sim.who, id).get(what, {}), true)
			sim.knack[what] = out


## Once a tick, after the auras and before anybody moves.
static func tick(sim: RefCounted) -> void:
	_learn(sim)
	if sim.knack.has("web"):
		_hang_together(sim, sim.knack.web)
	if sim.knack.has("roots"):
		_take_root(sim, sim.knack.roots)
	sim.feeders.clear()
	if not sim.roots.is_empty(): # somebody in the land is a Heartwood
		for u: Dictionary in sim.units:
			if sim.has_trait(sim.ustats(u), "root"):
				sim.feeders.append(u.pos)
	for h: Dictionary in sim.husks:
		h.t -= DT
	sim.husks = sim.husks.filter(func(h: Dictionary) -> bool: return h.t > 0.0)
	for l: Dictionary in sim.lances:
		_walk_light(sim, l)
	sim.lances = sim.lances.filter(func(l: Dictionary) -> bool: return l.t > 0.0)


static func _is_worker(sim: RefCounted, x: Dictionary) -> bool:
	return x.kind == sim.who.worker.kind


# --- the Stoker: shells ---

## What a machine leaves where it fell: {kind, pos, face, rank, t, time, chips (what lighting it again costs)}.
static func fell(sim: RefCounted, u: Dictionary) -> void:
	var e: Dictionary = sim.knack.get("husks", {})
	var r := M.roster(sim.who, u.kind)
	if e.is_empty() or r.is_empty() or u.has("leaves") or u.has("expires"):
		return
	sim.husks.append({"kind": u.kind, "pos": sim.room_point(0, u.pos), "face": u.face, "rank": u.rank, "t": float(e.time), "time": float(e.time), "chips": roundi(r.chips * e.share / r.get("n", 1))})
	if e.has("burst"):
		for b: Dictionary in sim.near(u.pos, e.wide):
			sim._hurt_bug(b, e.burst)
		sim.events.append({"type": "boom", "pos": u.pos, "radius": float(e.wide), "kind": "shell"})


## The shells within reach of `at`, the nearest first.
static func husks_at(sim: RefCounted, at: Vector2, r: float) -> Array:
	var out: Array = sim.husks.filter(func(h: Dictionary) -> bool: return h.pos.distance_to(at) <= r)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.pos.distance_squared_to(at) < b.pos.distance_squared_to(at))
	return out


static func _relight(sim: RefCounted, p: Dictionary, at: Vector2) -> bool:
	var n := 0
	for h: Dictionary in husks_at(sim, at, p.radius):
		if h.chips > sim.chips:
			continue
		sim.chips -= h.chips
		sim.husks.erase(h)
		var u: Dictionary = sim._add_unit(h.kind, h.pos, h.rank)
		u.hp = u.max_hp * sim.knack.husks.hp
		u.face = h.face
		sim.events.append({"type": "relit", "id": u.id, "kind": u.kind, "pos": u.pos})
		n += 1
	return n > 0


## A shell of slag that has come down leaves the ground burning.
static func spill(sim: RefCounted, s: Dictionary) -> void:
	sim.zones.append({"kind": "napalm", "pos": s.pos, "radius": float(s.pool.radius), "dps": float(s.pool.dps), "t": float(s.pool.time)})


# --- the Architect: webs ---

## Everybody within `radius` of somebody in a web is in it too. `threads` are the shortest lines that hold it together,
## pairs of ids, and `web` on a body is how many hang in its own.
static func _hang_together(sim: RefCounted, w: Dictionary) -> void:
	if sim.tick % WEAVE == 0:
		sim.threads.clear()
		var all: Array = sim.units.filter(func(u: Dictionary) -> bool: return u.hp > 0.0 and not _is_worker(sim, u))
		all += sim.turrets.filter(func(t: Dictionary) -> bool: return t.get("of", "") in ["gun", "core"] and t.built >= 1.0 and t.hp > 0.0)
		var n := all.size()
		var wide := PackedFloat32Array() # the base counts from its walls
		var at := PackedVector2Array()
		var far := PackedFloat32Array() # from each to the web that is being joined
		var by := PackedInt32Array()
		var left := range(n)
		at.resize(n)
		far.resize(n)
		by.resize(n)
		wide.resize(n)
		far.fill(INF)
		for i in n:
			at[i] = all[i].pos
			wide[i] = all[i].get("wide", 0.0)
		var web: Array = []
		while not left.is_empty():
			var next := 0
			for k in left.size():
				if far[left[k]] < far[left[next]]:
					next = k
			var i: int = left[next]
			left.remove_at(next)
			if far[i] == INF:
				_count(web)
				web.clear()
			else:
				sim.threads.append([all[by[i]].id, all[i].id])
			web.append(all[i])
			for j: int in left:
				var d := at[i].distance_to(at[j]) - wide[i] - wide[j]
				if d <= w.radius and d < far[j]:
					far[j] = d
					by[j] = i
		_count(web)
	for u: Dictionary in sim.units:
		if u.get("web", 0) > 1:
			u.aura_dmg += lit(sim, u)
			if w.glow > 0.0 and u.bark < u.max_bark:
				u.bark = minf(u.max_bark, u.bark + u.max_bark * w.glow * DT)


static func _count(web: Array) -> void:
	for x: Dictionary in web:
		x.web = web.size()


## How much harder a body hits for the web it hangs in.
static func lit(sim: RefCounted, x: Dictionary) -> float:
	var w: Dictionary = sim.knack.get("web", {})
	return minf(w.cap, w.more * (x.get("web", 1) - 1)) if not w.is_empty() else 0.0


## A pillar of light goes for whoever is nearest, and burns all it stands on.
static func _walk_light(sim: RefCounted, l: Dictionary) -> void:
	l.t -= DT
	var foe := {}
	var bd := INF
	for b: Dictionary in sim.near(l.pos, HUNT):
		var d: float = b.pos.distance_squared_to(l.pos)
		if d < bd and not b.has("asleep"):
			bd = d
			foe = b
	if not foe.is_empty():
		l.pos = l.pos.move_toward(foe.pos, l.speed * DT)
	for b: Dictionary in sim.near(l.pos, l.radius):
		sim._hurt_bug(b, l.dps * DT, DT)


# --- the Gardener: roots ---

## `stood` is where a plant has stood still since, `stand` for how long. What flies has nothing to root with.
static func _take_root(sim: RefCounted, r: Dictionary) -> void:
	for u: Dictionary in sim.units:
		if u.air or _is_worker(sim, u):
			continue
		if not u.has("stood") or u.pos.distance_squared_to(u.stood) > STEP:
			u.stood = u.pos
			u.stand = 0.0
			continue
		u.stand += DT
		if u.stand >= r.after and u.hp < u.max_hp:
			u.hp = minf(u.max_hp, u.hp + u.max_hp * r.heal * DT)


static func rooted(sim: RefCounted, u: Dictionary) -> bool:
	return u.get("stand", 0.0) >= sim.knack.get("roots", {}).get("after", INF)


## How much farther `u` shoots for having taken root.
static func reach(sim: RefCounted, u: Dictionary, s: Dictionary) -> float:
	return float(sim.knack.roots.range) if u.get("stand", 0.0) > 0.0 and rooted(sim, u) and s.role != "melee" and s.range > 1.0 else 0.0


## The share of a hit it does not feel for that.
static func cut(sim: RefCounted, x: Dictionary) -> float:
	return float(sim.knack.roots.cut) if x.has("stand") and rooted(sim, x) else 0.0


## Whether a Heartwood is near enough to feed a plant.
static func fed(sim: RefCounted, u: Dictionary) -> bool:
	for at: Vector2 in sim.feeders:
		if at.distance_squared_to(u.pos) <= FEED * FEED:
			return true
	return false


# --- powers ---

## Uses one of these commanders' powers; false when it finds nothing to do there.
static func use(sim: RefCounted, p: Dictionary, at: Vector2) -> bool:
	match p.id:
		"relight":
			return _relight(sim, p, at)
		"slag":
			for k in int(p.n):
				var q: Vector2 = at + Vector2.from_angle(k * 2.4) * (p.radius * sqrt((k + 0.3) / p.n))
				sim.shells.append({"pos": q, "t": 0.5 + p.time * k / p.n, "dmg": float(p.dmg), "splash": float(p.splash), "pool": p.pool})
		"lance":
			sim.lances.append({"pos": at, "t": float(p.time), "time": float(p.time), "radius": float(p.radius), "dps": float(p.dps), "speed": float(p.speed)})
		"still":
			for b: Dictionary in sim.near(at, p.radius):
				b.stasis = maxf(b.get("stasis", 0.0), p.time)
				b.stun = maxf(b.stun, p.time)
				b.biting = false
			sim.events.append({"type": "boom", "pos": at, "radius": float(p.radius), "kind": "stasis"})
		"hedge":
			var across: Vector2 = sim._flow_dir(at).orthogonal()
			var n := int(p.len / PIECE)
			for i in n + 1:
				var q: Vector2 = at + across * (i - n / 2.0) * PIECE
				if sim.walkable(Vector2i(q.floor())) and q.distance_to(sim.lantern.pos) > sim.lantern.wide + 0.4:
					sim.turrets.append({"id": sim._id(), "kind": "stone", "maker": "bulb", "pos": q, "hp": float(p.hp) / (n + 1), "max_hp": float(p.hp) / (n + 1), "cd": 0.0, "life": float(p.time), "whole": float(p.time), "aim": 0.0, "firing": false, "room": 0})
			sim._index()
		"spring":
			var here: Array = sim.units.filter(func(u: Dictionary) -> bool: return u.pos.distance_to(at) <= p.radius)
			if here.is_empty():
				return false
			for u: Dictionary in here:
				u.hp = minf(u.max_hp, u.hp + u.max_hp * p.heal)
				u.bark = u.max_bark
				sim.events.append({"type": "sprung", "id": u.id, "kind": u.kind, "pos": u.pos})
		_:
			return false
	return true
