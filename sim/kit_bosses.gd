extends RefCounted
## Bosses and the dead of the zombie run (docs/enemy-design.md). Bosses are units of a side like all others: some hang together of `parts`, each a unit with a place on
## the body, and nobody of the other side knows of the body while one of them lives; `twin`s get each other up again; and some leave the `next` form
## of themselves where they fall. Whoever `returns` gets up by himself, once. What is to get up is a husk of the side (mission_knacks.gd). `sim` is a clash_side.gd.

const D := preload("res://sim/squad_defs.gd")


static func _passive(kind: String) -> Dictionary:
	return D.stats(kind).get("passive", {})


## Puts everybody's parts on him, as the army is set up.
static func open(sim: RefCounted) -> void:
	for u: Dictionary in sim.units.duplicate():
		for p: Dictionary in _passive(u.kind).get("parts", []):
			var x: Dictionary = sim._add_like(u, p.kind, u.pos, u.rank)
			x.limb = u.id
			x.limb_at = Vector2(p.at[0] * sim.ahead.x, p.at[1])
			for k: String in ["pos", "was", "last"]:
				x[k] = u.pos + x.limb_at


## Once everybody has moved, parts are where their body is.
static func hang(sim: RefCounted) -> void:
	for x: Dictionary in sim.units:
		if x.has("limb"):
			var u: Dictionary = sim._ids.get(x.limb, {})
			if not u.is_empty():
				x.pos = u.pos + x.limb_at
				x.last = x.pos


## Whether nothing can be done to `u`, for a part of him lives.
static func sealed(sim: RefCounted, u: Dictionary) -> bool:
	return u.has("rank") and _passive(u.kind).has("parts") and sim.units.any(func(x: Dictionary) -> bool: return x.get("limb", -1) == u.id and x.hp > 0.0)


static func lives(sim: RefCounted, kind: String) -> bool:
	return sim.units.any(func(x: Dictionary) -> bool: return x.kind == kind and x.hp > 0.0)


## Somebody has fallen for good: what is to come of him.
static func fell(sim: RefCounted, u: Dictionary) -> void:
	var p := _passive(u.kind)
	if u.has("expires") or u.has("eaten"):
		return
	if p.has("twin") and lives(sim, p.twin.kind):
		_leave(sim, u, u.kind, p.twin.time, p.twin.hp)
		sim.husks[-1].twin = p.twin.kind
	elif p.has("next"):
		_leave(sim, u, p.next.kind, p.next.time, 1.0)
	elif p.has("returns") and not u.has("relit"):
		_leave(sim, u, u.kind, p.returns.time, p.returns.hp)


static func _leave(sim: RefCounted, u: Dictionary, kind: String, time: float, hp: float) -> void:
	sim.husks.append({"kind": kind, "pos": sim.room_point(0, u.pos), "face": u.face, "rank": u.rank, "bulk": u.get("bulk", 1.0), "t": time, "time": time, "hp": hp})


## Whether a husk stays down for good, as nobody is left to get him up.
static func cold(sim: RefCounted, h: Dictionary) -> bool:
	return h.has("twin") and not lives(sim, h.twin)


## The health of all forms still to come, of who stands and of what lies there.
static func coming(sim: RefCounted) -> float:
	var out := 0.0
	for u: Dictionary in sim.units:
		if u.hp > 0.0 and not u.has("expires"):
			out += _later(sim, u.kind, u)
	for h: Dictionary in sim.husks:
		if h.has("hp") and not h.has("twin"):
			out += sim.evened(D.stats(h.kind).hp * sim.rank_power(h)) + _later(sim, h.kind, h)
	return out


static func _later(sim: RefCounted, kind: String, of: Dictionary) -> float:
	var out := 0.0
	var p := _passive(kind)
	while p.has("next"):
		var k: String = p.next.kind
		out += sim.evened(D.stats(k).hp * sim.rank_power({"kind": k, "rank": of.rank, "bulk": of.get("bulk", 1.0)}))
		p = _passive(k)
	return out
