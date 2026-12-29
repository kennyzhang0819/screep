extends RefCounted
## What ranks do in a fight of rounds, for armies whose pack has them (`ranks`): sim/clash_side.gd asks for all of it. How a house comes by
## a rank is in sim/rounds.gd, and the 15% health and damage of each are its `grown` and `honed` like anybody's (docs/rounds.md, "Ranks").

const D := preload("res://sim/squad_defs.gd")
const Works := preload("res://sim/mission_works.gd")


static func _of_houses(sim: RefCounted) -> Array:
	return sim.town.houses.map(func(h: Dictionary) -> int: return sim.vet({"grown": int(h.get("grown", 0))}))


## The highest rank in the army.
static func best(sim: RefCounted) -> int:
	return _of_houses(sim).reduce(func(a: int, b: int) -> int: return maxi(a, b), 0)


## One of ours who has just come: attack speed for his own rank (`drilled`), or for those of every house (`hails`).
static func enlist(sim: RefCounted, u: Dictionary) -> void:
	var p: Dictionary = D.stats(u.kind).get("passive", {})
	var more := 0.0
	if p.has("drilled"):
		more = p.drilled.rate * sim.vet(u)
	elif p.has("hails"):
		more = p.hails.rate * _of_houses(sim).reduce(func(a: int, b: int) -> int: return a + b, 0)
	if more > 0.0:
		Works._boost(u, {"rate": more})


## Once a tick: allies near one who `honors` deal more damage for each rank they have.
static func honor(sim: RefCounted) -> void:
	for u: Dictionary in sim.units:
		var p: Dictionary = D.stats(u.kind).get("passive", {}).get("honors", {})
		if p.is_empty() or u.hp <= 0.0:
			continue
		for v: Dictionary in sim.units:
			var n: int = sim.vet(v)
			if n > 0 and v.pos.distance_to(u.pos) <= p.radius:
				v.aura_dmg = maxf(v.aura_dmg, p.dmg * n)
