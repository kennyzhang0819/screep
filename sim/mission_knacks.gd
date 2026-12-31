extends RefCounted
## What only some commanders do. The Marshal's troops dig in where they fight (`dig_in` in his file), the Stoker's machines
## leave shells that get up again (`husks`), the Architect's hit harder the more of them hang together (`web`), the
## Gardener's take root where they stand still (`roots`). `sim` is his side of the match (mission.gd); it is untyped because
## that preloads this file.

const D := preload("res://sim/squad_defs.gd")
const M := preload("res://sim/mission_defs.gd")
const Works := preload("res://sim/mission_works.gd")
const Bosses := preload("res://sim/kit_bosses.gd")
const DT := D.DT
const RULES := ["dig_in", "husks", "web", "roots"]
const WEAVE := 8 # ticks between two looks at who hangs together
const STEP := 0.04 # square of how far a body may be nudged without being torn out
const FEED := 8.0 # tiles round a Heartwood within which it feeds bark: the land is one single room


static func open(sim: RefCounted) -> void:
	for what: String in RULES:
		if sim.who.has(what):
			sim.knack[what] = sim.who[what]


## Once a tick, after the auras and before anybody moves.
static func tick(sim: RefCounted) -> void:
	if sim.knack.has("dig_in"):
		for u: Dictionary in sim.units:
			u.firm = 0.0 if u.walking else u.get("firm", 0.0) + DT
	if sim.knack.has("web"):
		_hang_together(sim, sim.knack.web)
	if sim.knack.has("roots"):
		_take_root(sim, sim.knack.roots)
	sim.feeders.clear()
	if not sim.roots.is_empty(): # somebody in the land is a Heartwood
		for u: Dictionary in sim.units:
			if sim.has_trait(sim.ustats(u), "root"):
				sim.feeders.append(u.pos)
	if sim.husks.any(func(h: Dictionary) -> bool: return h.has("twin")):
		sim.husks = sim.husks.filter(func(h: Dictionary) -> bool: return not Bosses.cold(sim, h))
	for h: Dictionary in sim.husks.duplicate():
		h.t -= DT
		if h.t <= 0.0:
			sim.husks.erase(h)
			_relight(sim, h)


# --- the Marshal: digging in ---

static func dug_in(sim: RefCounted, u: Dictionary) -> bool:
	return sim.knack.has("dig_in") and u.get("firm", 0.0) >= sim.knack.dig_in.after


# --- the Stoker: shells ---

## What a machine leaves where it fell, once: {kind, pos, face, rank, bulk, t, time}.
static func fell(sim: RefCounted, u: Dictionary) -> void:
	var e: Dictionary = sim.knack.get("husks", {})
	if e.is_empty() or M.roster(sim.who, u.kind).is_empty() or u.has("expires") or u.has("relit") or u.has("eaten") or D.stats(u.kind).weight != e.get("weight", D.stats(u.kind).weight):
		return
	sim.husks.append({"kind": u.kind, "pos": sim.room_point(0, u.pos), "face": u.face, "rank": u.rank, "bulk": u.get("bulk", 1.0), "t": float(e.time), "time": float(e.time)})
	for key: String in ["grown", "honed"]:
		if u.has(key):
			sim.husks[-1][key] = u[key]


static func _relight(sim: RefCounted, h: Dictionary) -> void:
	var u: Dictionary = sim._add_like(h, h.kind, h.pos, h.rank)
	u.face = h.face
	if h.has("wave"):
		sim.join(u)
		sim.events.append({"type": "hatch", "id": u.id, "kind": u.kind, "pos": u.pos})
		return
	u.relit = true
	if h.has("life"):
		u.expires = h.life
	u.hp = u.max_hp * (h.hp if h.has("hp") else sim.knack.husks.hp)
	sim.events.append({"type": "relit", "id": u.id, "kind": u.kind, "pos": u.pos})


# --- the Architect: webs ---

## Everybody within `radius` of somebody in a web is in it too. `threads` are the shortest lines that hold it together,
## pairs of ids, and `web` on a body is how many hang in its own.
static func _hang_together(sim: RefCounted, w: Dictionary) -> void:
	if sim.tick % WEAVE == 0:
		sim.threads.clear()
		var all: Array = sim.units.filter(func(u: Dictionary) -> bool: return u.hp > 0.0)
		all += sim.turrets.filter(func(t: Dictionary) -> bool: return t.get("of", "") == "core" and t.hp > 0.0)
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


static func _count(web: Array) -> void:
	for x: Dictionary in web:
		x.web = web.size()


## How much harder a body hits for the web it hangs in.
static func lit(sim: RefCounted, x: Dictionary) -> float:
	var w: Dictionary = sim.knack.get("web", {})
	return minf(w.cap, w.more * (x.get("web", 1) - 1)) if not w.is_empty() else 0.0


# --- the Gardener: roots ---

## `stood` is where a plant has stood still since, `stand` for how long. What flies has nothing to root with.
static func _take_root(sim: RefCounted, r: Dictionary) -> void:
	for u: Dictionary in sim.units:
		if u.air:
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


## The share of a hit it does not feel for standing firm.
static func cut(sim: RefCounted, x: Dictionary) -> float:
	return float(sim.knack.dig_in.cut) if dug_in(sim, x) else 0.0


## Whether a Heartwood is near enough to feed a plant.
static func fed(sim: RefCounted, u: Dictionary) -> bool:
	for at: Vector2 in sim.feeders:
		if at.distance_squared_to(u.pos) <= FEED * FEED:
			return true
	return false
