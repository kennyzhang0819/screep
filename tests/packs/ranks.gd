extends RefCounted
## What ranks do in a fight (sim/kit_humans_ranks.gd); how a house comes by them is in tests/rounds_gains.gd. `t` is tests/rounds_check.gd.

const D := preload("res://sim/squad_defs.gd")
const R := preload("res://sim/rounds_defs.gd")
const Clash := preload("res://sim/clash.gd")
const Wild := preload("res://tests/packs/wild.gd")


## A fight of ours, [plot, kind, rank], against one Howitzer.
static func _with(t: SceneTree, ours: Array, pack := "humans") -> Clash:
	var a: Dictionary = t.a_town("stoker", ours.map(func(h: Array) -> Array: return [h[0], h[1]]))
	a.pack = pack
	for i in ours.size():
		a.houses[i].grown = ours[i][2] * R.RANK
		a.houses[i].honed = ours[i][2] * R.RANK
	var c := Clash.new()
	c.open(a, t.a_town("marshal", [[0, "howitzer"]]), 1)
	return c


static func _one(c: Clash, kind: String) -> Dictionary:
	return c.sides[0].units.filter(func(u: Dictionary) -> bool: return u.kind == kind)[0]


static func run(t: SceneTree) -> void:
	var stats := func(k: String) -> Dictionary: return D.stats(k).passive
	# Archer: for its own rank.
	var c: Clash = _with(t, [[4, "archer", 2]])
	var s: RefCounted = c.sides[0]
	var u := _one(c, "archer")
	t.expect(s.vet(u) == 2 and is_equal_approx(s.boon(u, "rate"), 2 * stats.call("archer").drilled.rate) and is_equal_approx(s.boon(u, "dmg"), 0.3), "an Archer attacks faster for each rank")
	c = _with(t, [[4, "archer", 2]], "beasts")
	t.expect(c.sides[0].vet(_one(c, "archer")) == 0 and c.sides[0].boon(_one(c, "archer"), "rate") == 0.0, "but not among Beasts")
	# Walker: for those of all.
	c = _with(t, [[4, "walker", 0], [5, "guard", 3], [6, "archer", 1]])
	t.expect(is_equal_approx(c.sides[0].boon(_one(c, "walker"), "rate"), 4 * stats.call("walker").hails.rate), "a Walker for those of all houses")
	# Battle Bus: its Archers have the highest there is.
	c = _with(t, [[4, "battle_bus", 1], [5, "guard", 3]])
	var bus := _one(c, "battle_bus")
	t.expect(bus.grown == R.RANK and bus.cargo.all(func(p: Dictionary) -> bool: return p.grown == 3 * R.RANK and p.honed == 3 * R.RANK), "the Archers in a Battle Bus have the highest rank there is")
	# Herald: more damage for who has a rank and is near.
	c = _with(t, [[4, "herald", 0], [5, "guard", 3], [6, "raider", 0], [8, "rover", 1]])
	s = c.sides[0]
	var h := _one(c, "herald")
	Wild._put(_one(c, "guard"), h.pos + Vector2(2, 0))
	Wild._put(_one(c, "raider"), h.pos + Vector2(0, 2))
	Wild._put(_one(c, "rover"), h.pos + Vector2(stats.call("herald").honors.radius + 2.0, 0))
	s._passives()
	t.expect(["guard", "raider", "rover"].map(func(k: String) -> float: return snappedf(_one(c, k).aura_dmg, 0.001)) == [snappedf(3 * stats.call("herald").honors.dmg, 0.001), 0.0, 0.0], "a Herald lets those near it hit harder for each rank")
	# Marksman: an ability for each.
	for n in R.RANKS + 1:
		c = _with(t, [[4, "marksman", n]])
		u = _one(c, "marksman")
		u.energy = 100.0
		u.ab = 0.0
		u.waits = [0.0, 0.0]
		var can: Array = range(3).filter(func(i: int) -> bool: return c.sides[0].can_use(u, i)).map(func(i: int) -> String: return D.spells(D.stats("marksman"))[i].name)
		can.sort()
		t.expect(can == [[], ["blackout"], ["blackout", "deadeye"], ["blackout", "deadeye", "nuke"]][n], "a Marksman of rank %d can %s" % [n, can])
	c = _with(t, [[4, "marksman", 0]], "beasts")
	u = _one(c, "marksman")
	u.energy = 100.0
	u.ab = 0.0
	t.expect(c.sides[0].can_use(u, 0), "a stolen one all of it")
	# Who still stands at the end.
	c = _with(t, [[4, "archer", 0], [5, "guard", 0], [6, "battle_bus", 0]])
	s = c.sides[0]
	s.units = s.units.filter(func(x: Dictionary) -> bool: return x.kind != "archer")
	_one(c, "battle_bus").hp = 0.0
	t.expect(s.standing() == [5, 6], "those of a house stand while one of them does, in a bus too (%s)" % [s.standing()])
	t.expect(s.honored(1) == [5, 6] and s.honored(0) == [5, 6] and s.honored(-1) == [5], "all of them gain by a fight that was won, by a lost one the one in front")
	# Nobody is left: whose last unit fell last, of two at once the one in front.
	c = _with(t, [[4, "raider", 0], [9, "guard", 0], [1, "archer", 0], [10, "rover", 0]])
	s = c.sides[0]
	for some: Array in [["raider"], ["guard", "archer", "rover"]]:
		for x: Dictionary in s.units:
			if x.kind in some:
				x.hp = 0.0
		s._reap()
	t.expect(s.units.is_empty() and s.honored(-1) == [9], "a house that lasted longest gains though the fight is lost (%s)" % [s.honored(-1)])
