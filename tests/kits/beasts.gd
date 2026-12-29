extends RefCounted
## Every gimmick of the beasts in docs/units/kits.md. `t` is squad_check.gd: its expect, empty, a_bug and run.

const Squad := preload("res://sim/squad.gd")
const D := preload("res://sim/squad_defs.gd")
const Pro := preload("res://sim/squad_pro.gd")


static func check(t: SceneTree) -> void:
	_puffer(t)
	_sporecap(t)
	_gazer(t)
	_changeling(t)
	_moth(t)
	_blightwing(t)
	_mosquito(t)
	_nurse(t)
	_snapper(t)
	_croc(t)
	_pro(t)


## A wave in which nothing comes up by itself.
static func _wave(t: SceneTree) -> Squad:
	var sim: Squad = t.empty()
	sim.state = "wave"
	sim._queue = ["basic"]
	sim._spawn_t = 1e6
	sim._wave_t = 1e6
	return sim


## A unit exactly at `at`, on Hold as in any wave.
static func _put(sim: Squad, kind: String, at: Vector2, room := 2) -> Dictionary:
	var u := sim._add_unit(kind, at, 1, room)
	for k: String in ["pos", "was", "last", "mark"]:
		u[k] = at
	u.order = sim._rest(at)
	return u


static func _bug(t: SceneTree, sim: Squad, at: Vector2, kind := "basic", hp := 1e6) -> Dictionary:
	var b: Dictionary = t.a_bug(sim, at, hp)
	b.kind = kind
	return b


## A bug that stands still.
static func _still(t: SceneTree, sim: Squad, at: Vector2, kind := "basic", hp := 1e6) -> Dictionary:
	var b := _bug(t, sim, at, kind, hp)
	b.stun = 1e6
	return b


## Steps for `seconds`, gathering the events of one type.
static func _watch(sim: Squad, seconds: float, type: String) -> Array:
	var out: Array = []
	for i in int(seconds * Squad.TICK_HZ):
		sim.events.clear()
		sim.step()
		out.append_array(sim.events.filter(func(e: Dictionary) -> bool: return e.type == type))
	return out


static func _puffer(t: SceneTree) -> void:
	var s: Dictionary = D.stats("puffer")
	var acid: Dictionary = s.passive.death
	var sim: Squad = t.empty()
	sim.chips = 1000
	sim.menu = ["puffer"]
	sim.buy("puffer")
	t.expect(sim.units.size() == sim.rooms.size() * 3, "one buy of puffers gives every room three")
	sim = _wave(t)
	var c: Vector2 = sim.rooms[2].centre
	var runner := sim._add_unit("puffer", c, 1, 2)
	t.a_bug(sim, runner.pos + Vector2(2.5, 0)).stun = 99.0
	sim.order([runner.id], "move", c + Vector2(-3, 0))
	t.run(sim, 0.5)
	t.expect(runner.hp > 0.0 and runner.pos.x < c.x, "a puffer told to move goes there instead of rolling at bugs")
	sim = _wave(t)
	var p := _put(sim, "puffer", c)
	var far := _still(t, sim, c + Vector2(s.passive.charge.range + 2.0, 0))
	t.run(sim, 1.0)
	t.expect(p.pos == c, "a puffer waits while bugs are far")
	far.hp = 0.0
	var foe := _still(t, sim, c + Vector2(4.0, 0))
	var mate := _still(t, sim, c + Vector2(4.0, 1.1))
	var big := _still(t, sim, c + Vector2(4.4, -1.2), "brute")
	var clear := _still(t, sim, c + Vector2(4.0, 3.4))
	var booms := _watch(sim, 2.0, "boom")
	t.expect(not sim.units.has(p) and booms.size() == 1 and booms[0].kind == acid.kind and booms[0].pos.distance_to(foe.pos) < 1.3, "it rolls out by itself and bursts once, on the bug it touches")
	t.expect(is_equal_approx(1e6 - mate.hp, acid.dmg + acid.bonus.light) and is_equal_approx(1e6 - big.hp, acid.dmg - D.BUGS.brute.armor), "acid burns light bugs far more than heavy ones (%s, %s)" % [1e6 - mate.hp, 1e6 - big.hp])
	t.expect(foe.hp < mate.hp and mate.hp - foe.hp < 10.0 and clear.hp == 1e6, "the splash is what kills, and only close by")
	# Killed.
	sim = _wave(t)
	p = _put(sim, "puffer", c)
	var grave := _put(sim, "grave_bloom", c + Vector2(-2, 0))
	foe = _still(t, sim, c + Vector2(1.6, 0))
	p.roll_wait = 1e6
	sim._hurt_squad(p, 1e4)
	sim._hurt_squad(p, 1e4)
	booms = _watch(sim, 1.0, "boom")
	t.expect(booms.size() == 1 and foe.hp < 1e6 and not sim.units.has(p) and grave.energy >= D.ENERGY.start, "a killed one bursts too, once, and is not stood up to burst again")
	# Through its friends.
	sim = _wave(t)
	for i in 9:
		_put(sim, "guard", c + Vector2(1.5, (i - 4) * 0.85)).order.at = c + Vector2(1.5, (i - 4) * 0.85)
	p = _put(sim, "puffer", c)
	foe = _still(t, sim, c + Vector2(4.5, 0))
	booms = _watch(sim, 2.0, "boom")
	t.expect(booms.size() == 1 and foe.hp < 1e6, "it slips through a closed line of its own")
	# At the edge of its area, and against a wall.
	sim = _wave(t)
	var edge: float = sim.rooms[2].hi.x
	p = _put(sim, "puffer", Vector2(edge - 2.0, c.y))
	foe = _still(t, sim, Vector2(edge + 2.5, c.y))
	t.run(sim, 3.0)
	t.expect(sim.units.has(p) and p.pos.x == edge - 2.0, "it does not start for a bug it could not touch from its area")
	sim = _wave(t)
	p = _put(sim, "puffer", c)
	foe = _still(t, sim, c + Vector2(5, 0))
	for y in range(int(sim.rooms[2].lo.y), int(sim.rooms[2].hi.y) + 1):
		for k in 2:
			sim.turrets.append({"id": sim._id(), "kind": "stone", "maker": "warden", "pos": Vector2(c.x + 2.0, y + k * 0.5), "hp": 1e6, "max_hp": 1e6, "cd": 0.0, "life": 1e6, "aim": 0.0, "firing": false})
	sim._index()
	var way := 0.0
	for i in 8 * Squad.TICK_HZ:
		var was: Vector2 = p.pos
		sim.step()
		way += was.distance_to(p.pos)
	t.expect(sim.units.has(p) and way < p.pos.distance_to(c) + 1.5, "walled off, it waits at the wall instead of rolling back and forth (%.1f)" % way)
	# A whole horde.
	sim = _wave(t)
	var pack: Array = []
	for i in 6:
		pack.append(_put(sim, "puffer", c + Vector2(-1, i - 2.5)))
	for i in 24:
		_bug(t, sim, Vector2(edge + 1.5 + i / 3, c.y - 1.0 + i % 3), "basic", 150.0)
	var out := false
	booms.clear()
	for i in 12 * Squad.TICK_HZ:
		sim.events.clear()
		sim.step()
		booms.append_array(sim.events.filter(func(e: Dictionary) -> bool: return e.type == "boom"))
		for u: Dictionary in pack:
			out = out or (sim.units.has(u) and sim.room_at(u.pos) != 2)
	t.expect(not out and booms.size() == 6 and not pack.any(func(u: Dictionary) -> bool: return sim.units.has(u)) and sim.bugs.size() < 24, "six meet a horde: each bursts once, none leaves the area (%d booms, %d bugs left)" % [booms.size(), sim.bugs.size()])


static func _sporecap(t: SceneTree) -> void:
	var a: Dictionary = D.stats("sporecap").ability
	var sim := _wave(t)
	var c: Vector2 = sim.rooms[2].centre
	var cap := _put(sim, "sporecap", c + Vector2(-3, -4))
	var g := _put(sim, "guard", c + Vector2(0, 0))
	g.hp = 1e5
	g.max_hp = 1e5
	var biter := _bug(t, sim, c + Vector2(1.05, 0))
	biter.cd = 0.0
	var held: Array = [biter]
	for i in 4:
		held.append(_bug(t, sim, c + Vector2(2.2 + (i / 2) * 0.95, -0.9 + (i % 2) * 1.8)))
	var pack: Array = []
	for i in 9:
		pack.append(_bug(t, sim, c + Vector2(4.6 + (i / 3), i % 3 - 1.0)))
	var free := _bug(t, sim, c + Vector2(-1.5, 3.5))
	t.run(sim, 0.05)
	cap.energy = a.energy - 1.0
	t.expect(not sim.cast(cap.id, c + Vector2(2, 0)), "fungus needs its energy")
	cap.energy = a.energy
	t.expect(sim.cast(cap.id, c + Vector2(2, 0)) and cap.energy < 1.0 and sim.zones[-1].kind == "fungus", "a sporecap grows fungus on a spot")
	t.run(sim, 0.05)
	var at: Array = held.map(func(b: Dictionary) -> Vector2: return b.pos)
	var ghp: float = g.hp
	var fp: Vector2 = free.pos
	t.run(sim, a.time - 0.2)
	var moved := 0.0
	for i in held.size():
		moved = maxf(moved, held[i].pos.distance_to(at[i]))
	t.expect(moved < 0.01 and held.all(func(b: Dictionary) -> bool: return b.pin > 0.0), "every bug in it is rooted, however hard the ones behind push (%.2f)" % moved)
	t.expect(free.pos.distance_to(fp) > 1.0, "and one beside it walks on")
	t.expect(g.hp < ghp, "rooted bugs still bite what is in reach")
	var half: float = 1e6 - held[2].hp
	sim.units.erase(g)
	t.run(sim, 1.5)
	t.expect(half < a.dmg - 2.0 and absf(1e6 - held[2].hp - a.dmg) < 2.0 and free.hp == 1e6, "it hurts them over its whole time (%s, %s, %s)" % [half, 1e6 - held[2].hp, 1e6 - free.hp])
	t.expect(sim.zones.is_empty() and held[2].pos.distance_to(at[2]) > 0.5, "then lets go")
	t.expect(D.stats("sporecap").dmg == 0.0, "a sporecap has no other attack")


static func _gazer(t: SceneTree) -> void:
	var sight: Dictionary = D.stats("gazer").passive.sight
	var sim := _wave(t)
	var c: Vector2 = sim.rooms[2].centre
	var eye := _put(sim, "gazer", c)
	var seen := _still(t, sim, c + Vector2(3, 0))
	var not_seen := _still(t, sim, c + Vector2(sight.radius + 1.5, 0))
	t.run(sim, 0.2)
	sim._hurt_bug(seen, 100.0)
	sim._hurt_bug(not_seen, 100.0)
	t.expect(is_equal_approx(1e6 - seen.hp, 100.0 * (1.0 + sight.more)) and 1e6 - not_seen.hp == 100.0, "bugs a gazer sees take more from everyone")
	t.run(sim, 3.0)
	t.expect(seen.expose_t > 0.0 and is_equal_approx(1e6 - seen.hp, 100.0 * (1.0 + sight.more)), "as long as it sees them, and it never attacks")
	eye.pos = c + Vector2(-6, 0)
	eye.order.at = eye.pos
	t.run(sim, 1.0)
	t.expect(seen.expose_t <= 0.0, "and not for long after")
	sim.expose(seen, 0.5, 0.3)
	sim.expose(seen, 0.2, 5.0)
	t.expect(seen.expose == 0.5 and seen.expose_t < 0.4, "a weaker mark does not keep a stronger one going")


static func _changeling(t: SceneTree) -> void:
	var a: Dictionary = D.stats("gazer").ability
	var ends: Array = []
	for with: bool in [false, true]:
		var sim := _wave(t)
		var c: Vector2 = sim.rooms[2].centre
		var eye := _put(sim, "gazer", c + Vector2(-5, 3))
		var pack: Array = []
		for i in 12:
			pack.append(_bug(t, sim, c + Vector2(4.0 + i / 3, i % 3 - 1.0)))
		var y := {}
		if with:
			t.expect(sim.cast(eye.id) and is_equal_approx(eye.energy, D.ENERGY.start - a.energy), "a gazer sends out a changeling, for energy")
			y = sim.units[-1]
			t.expect(y.kind == "changeling" and y.has("expires"), "that will not last")
		var picked := false
		var close := INF
		var seen := 0
		for i in 3 * Squad.TICK_HZ:
			sim.step()
			sim.events.clear()
			if with:
				picked = picked or pack.any(func(b: Dictionary) -> bool: return b.target == y.id)
				for b: Dictionary in pack:
					close = minf(close, b.pos.distance_to(y.pos))
				seen = maxi(seen, pack.filter(func(b: Dictionary) -> bool: return b.get("expose_t", 0.0) > 0.0 and b.pos.distance_to(eye.pos) > D.stats("gazer").passive.sight.radius + 1.0).size())
		ends.append(pack.map(func(b: Dictionary) -> Vector2: return b.pos))
		if with:
			t.expect(close < 0.7 and not picked and y.hp == y.max_hp, "it walks in among the bugs, and none goes for it (closest %.2f)" % close)
			t.expect(seen > 0, "the ones round it are exposed (%d)" % seen)
			t.expect(pack.all(func(b: Dictionary) -> bool: return b.hp == 1e6), "it never attacks")
			t.expect(sim.room_at(y.pos) == y.room, "it keeps to its area")
			t.run(sim, a.life)
			t.expect(not sim.units.has(y), "and is gone when its time is up")
	t.expect(ends[0] == ends[1], "a changeling among them does not hold the horde up at all")


static func _moth(t: SceneTree) -> void:
	var s: Dictionary = D.stats("moth")
	var sow: Dictionary = s.passive.sow
	var sim := _wave(t)
	var c: Vector2 = sim.rooms[2].centre
	var m := _put(sim, "moth", c + Vector2(-4, 0))
	var foe := _still(t, sim, m.pos + Vector2(9.0, 0))
	var young := func(of: Squad) -> Array: return of.units.filter(func(u: Dictionary) -> bool: return u.kind == sow.kind)
	for i in 6 * Squad.TICK_HZ:
		if young.call(sim).is_empty():
			sim.step()
	t.expect(young.call(sim).size() == 1 and foe.hp < 1e6, "a moth's shot hurts its far bug and leaves a mothling")
	var y: Dictionary = young.call(sim)[0]
	t.expect(y.pos.distance_to(foe.pos) < 1.2 and sim.walkable(Vector2i(y.pos.floor())), "where it lands")
	m.cd = 1e6
	sim.shots.clear()
	var hp: float = foe.hp
	t.run(sim, 2.0)
	t.expect(foe.hp < hp, "which fights on by itself")
	t.run(sim, sow.life)
	t.expect(young.call(sim).is_empty(), "for a few seconds")
	m.cd = 0.0
	var most := 0
	for i in 20 * Squad.TICK_HZ:
		m.cd = minf(m.cd, 0.3)
		sim.step()
		most = maxi(most, young.call(sim).size())
	t.expect(most == int(sow.max), "never more than %d of one moth (%d)" % [sow.max, most])
	# In the hall between two areas.
	sim = _wave(t)
	var edge: float = sim.rooms[2].hi.x
	m = _put(sim, "moth", Vector2(edge - 5.0, c.y))
	foe = _still(t, sim, Vector2(edge + 2.0, c.y))
	t.run(sim, 5.0)
	var lost: Array = young.call(sim).filter(func(u: Dictionary) -> bool: return u.pos.distance_to(foe.pos) > 2.0 or not sim.walkable(Vector2i(u.pos.floor())))
	t.expect(sim.room_at(foe.pos) == -1 and not young.call(sim).is_empty() and lost.is_empty(), "outside every area they fight where they land too")
	foe.hp = 0.0
	var next := _still(t, sim, Vector2(edge + 0.2, c.y))
	hp = next.hp
	m.cd = 1e6
	sim.shots.clear()
	t.run(sim, 1.5)
	t.expect(next.hp < hp, "and go for the next one")


static func _blightwing(t: SceneTree) -> void:
	var s: Dictionary = D.stats("blightwing")
	var sim := _wave(t)
	var c: Vector2 = sim.rooms[2].centre
	var w := _put(sim, "blightwing", c)
	var near := _still(t, sim, c + Vector2(2, 0))
	var big := _still(t, sim, c + Vector2(5, 0), "brute")
	t.run(sim, 1.0)
	t.expect(big.hp < 1e6 and near.hp == 1e6, "a blightwing goes for the heavy one behind the light one")
	t.expect(big.get("expose_t", 0.0) > 0.0 and big.expose == s.passive.corrupt.more, "and corrupts it")
	var hp: float = big.hp
	sim._hurt_bug(big, 104.0)
	t.expect(is_equal_approx(hp - big.hp, 104.0 * (1.0 + s.passive.corrupt.more) - D.BUGS.brute.armor), "so it takes more from everyone")
	big.hp = 0.0
	w.cd = 0.0
	t.run(sim, 1.0)
	t.expect(near.hp < 1e6 and near.expose_t > 0.0, "with nothing heavy about it takes what there is")
	var light: float = D.edge(s, "light")
	t.expect(D.edge(s, "heavy") > light * 2.0, "its spit is made for heavy ones")
	sim.units.clear()
	sim.shots.clear()
	t.run(sim, s.passive.corrupt.time)
	t.expect(near.expose_t <= 0.0, "the mark wears off")


static func _mosquito(t: SceneTree) -> void:
	var s: Dictionary = D.stats("mosquito")
	var a: Dictionary = s.ability
	var sim := _wave(t)
	var c: Vector2 = sim.rooms[2].centre
	var m := _put(sim, "mosquito", c + Vector2(-4, 0))
	var wall: Array = []
	for x in 3:
		for y in 7:
			wall.append(_still(t, sim, c + Vector2(x, y - 3.0)))
	var big := _still(t, sim, c + Vector2(4.0, 0), "brute")
	var beside := _still(t, sim, c + Vector2(4.0, 1.4))
	t.expect(not sim.cast(m.id, c + Vector2(-2, -4)) and m.energy == D.ENERGY.start, "an abduction needs a bug, and costs nothing without one")
	var at: Array = wall.map(func(b: Dictionary) -> Vector2: return b.pos)
	sim.events.clear()
	t.expect(sim.cast(m.id, beside.pos + Vector2(0, -0.3)) and is_equal_approx(m.energy, D.ENERGY.start - a.energy), "a bloodsucker throws its tongue, for energy")
	var flung: Array = sim.events.filter(func(e: Dictionary) -> bool: return e.type == "fling")
	t.expect(flung.size() == 1 and flung[0].id == big.id, "it takes the heavy one near the click")
	t.run(sim, 0.5)
	t.expect(big.pos.distance_to(m.pos) < s.r + D.BUGS.brute.r + 0.3 and big.pos.x > m.pos.x, "out from behind a wall of zombies to right in front of it")
	t.expect(range(wall.size()).all(func(i: int) -> bool: return wall[i].pos.distance_to(at[i]) < 0.1), "over the others, which stay put")
	m.energy = D.ENERGY.max
	m.ab = 0.0
	t.expect(not sim.cast(m.id, Vector2(m.pos.x, big.pos.y - a.reach)) and not sim.cast(m.id, m.pos + Vector2(-a.reach, 0)), "not from beyond its reach")
	t.expect(sim.cast(m.id, wall[17].pos), "and a light one where there is no heavy one")
	# Drinking.
	sim = _wave(t)
	m = _put(sim, "mosquito", c)
	var bear := _put(sim, "bear", c + Vector2(1.5, 0))
	var weak := _put(sim, "wolf", c + Vector2(-1.5, 0))
	_still(t, sim, sim.rooms[4].centre)
	t.run(sim, 1.0)
	t.expect(bear.hp == bear.max_hp and weak.hp == weak.max_hp, "it does not drink while it has energy")
	m.energy = 0.0
	sim.events.clear()
	sim.step()
	var c0: Dictionary = s.passive.consume
	t.expect(m.energy >= c0.energy and bear.max_hp - bear.hp > c0.hp * 0.9 and sim.events.any(func(e: Dictionary) -> bool: return e.type == "consume" and e.to == bear.pos), "low on energy, it drinks from the healthiest ally near")
	bear.hp = bear.max_hp * 0.3
	var low: float = bear.hp
	for i in 20 * Squad.TICK_HZ:
		m.energy = 0.0
		sim.step()
		low = minf(low, bear.hp)
		if bear.hp > bear.max_hp * 0.5:
			bear.hp = bear.max_hp * 0.3
	t.expect(low >= bear.max_hp * 0.3 - 0.01 and sim.units.has(weak) and weak.hp > 0.0, "never from a hurt one, and it never kills")


static func _nurse(t: SceneTree) -> void:
	var sim := _wave(t)
	var c: Vector2 = sim.rooms[2].centre
	var n := _put(sim, "nurse", c)
	var g := _put(sim, "bear", c + Vector2(-1.5, 0))
	g.max_hp = 1e6
	g.hp = 1e5
	var foe := _still(t, sim, c + Vector2(3, 0))
	t.run(sim, 2.0)
	t.expect(foe.hp == 1e6 and g.hp > 1e5, "a nurse heals first")
	g.hp = g.max_hp
	var shots := _watch(sim, 2.0, "shoot")
	t.expect(foe.hp < 1e6 and shots.size() >= 2 and shots[0].kind == "nurse", "and stings when nobody needs her")
	var hp: float = foe.hp
	g.hp = 1e5
	sim.shots.clear()
	t.run(sim, 1.0)
	t.expect(foe.hp == hp, "until someone does")
	for k: String in ["bloom_nurse", "swift_nurse"]:
		t.expect(D.stats(k).passive.has("sting"), "%s stings too" % k)


static func _snapper(t: SceneTree) -> void:
	for kind: String in ["snapper", "stinkback", "igniter"]:
		var sim := _wave(t)
		var c: Vector2 = sim.rooms[2].centre
		var u := _put(sim, kind, c)
		var foe := _still(t, sim, c + Vector2(1.6, 0))
		t.run(sim, 1.5)
		t.expect(foe.hp < 1e6 and not sim.hidden(u), "%s fights above ground" % kind)
		t.expect(sim.set_mode(u.id, true) and u.shift > 0.0 and u.shift <= 1.0, "and digs in within a second, in a wave")
		t.run(sim, D.stats(kind).mode.time + 0.4)
		sim.zones.clear()
		var hp: float = foe.hp
		u.hp = u.max_hp * 0.2
		t.run(sim, 2.0)
		t.expect(u.moded and foe.hp == hp and sim.hidden(u) and sim.under(u), "dug in it does not fight and has stealth")
		t.expect(u.hp > u.max_hp * 0.2 + 2.0 * D.stats(kind).passive.regen * 3.0, "and heals very fast")
		var guard := _put(sim, "guard", c + Vector2(-0.2, 0))
		t.run(sim, 0.5)
		t.expect(guard.pos.distance_to(c) < 0.4, "allies stand on top of it")
		sim.units.erase(guard)
		var over := _still(t, sim, c + Vector2(0.1, 0))
		t.run(sim, 0.5)
		t.expect(over.pos.distance_to(c + Vector2(0.1, 0)) < 0.05 and u.pos == c, "and so do bugs")
		sim.bugs.erase(over)
		foe.stun = 0.0
		foe.target = -1
		t.run(sim, 0.5)
		t.expect(foe.target == u.id, "who go for it all the same")
		t.expect(sim.set_mode(u.id, false), "it comes up again in the same wave")
		foe.pos = c + Vector2(1.6, 0)
		foe.stun = 1e6
		hp = foe.hp
		t.run(sim, D.stats(kind).mode.time + 2.0)
		t.expect(not u.moded and not sim.hidden(u) and foe.hp < hp, "and fights on")


static func _croc(t: SceneTree) -> void:
	for kind: String in ["croc", "spearjaw", "sand_serpent"]:
		var sim: Squad = t.empty()
		var c: Vector2 = sim.rooms[2].centre
		var u := _put(sim, kind, c)
		sim.set_mode(u.id, true)
		var g := _put(sim, "guard", c + Vector2(-2.5, 0))
		sim.order([g.id], "move", c + Vector2(2.5, 0))
		var over := INF
		for i in 3 * Squad.TICK_HZ:
			sim.step()
			over = minf(over, g.pos.distance_to(u.pos))
		t.expect(over < 0.1 and g.pos.distance_to(c + Vector2(2.5, 0)) < 0.5 and u.pos == c, "allies walk over a dug in %s" % kind)
		var foe := _still(t, sim, c + Vector2(5, 0))
		t.run(sim, 3.0)
		t.expect(foe.hp < 1e6, "whose spines still strike")


static func _pro(t: SceneTree) -> void:
	var pro := Pro.new()
	t.expect(Pro.worth("snapper", "hurt") > 0.0 and D.rests("snapper") and not D.rests("croc"), "the scripted player buys snappers for their fight, not their nap")
	var sim := _wave(t)
	var c: Vector2 = sim.rooms[2].centre
	var cap := _put(sim, "sporecap", c)
	for i in 12:
		_still(t, sim, c + Vector2(4.0 + i / 4, i % 4 - 1.5), "basic", 150.0)
	pro._cast(sim)
	t.expect(sim.zones.size() == 1 and sim.zones[0].kind == "fungus", "it roots a crowd")
	cap.energy = 100.0
	cap.ab = 0.0
	pro._cast(sim)
	t.expect(sim.zones.size() == 1, "not the same one twice")
	sim.units.clear()
	var eye := _put(sim, "gazer", c)
	pro._cast(sim)
	t.expect(sim.units.size() == 2 and eye.energy < D.ENERGY.start, "it sends a changeling")
	sim.units.clear()
	var m := _put(sim, "mosquito", c)
	var big := _still(t, sim, c + Vector2(7.5, 0), "brute")
	pro._cast(sim)
	t.expect(big.pos.distance_to(m.pos) < 2.0, "it pulls a brute out")
	sim.units.clear()
	var sn := _put(sim, "snapper", c)
	sn.hp = sn.max_hp * 0.2
	pro._cast(sim)
	t.expect(sn.mode_to and sn.shift > 0.0, "and lets a hurt snapper dig in")
	sn.moded = true
	sn.shift = 0.0
	sn.hp = sn.max_hp
	pro._cast(sim)
	t.expect(not sn.mode_to, "until it is well")
