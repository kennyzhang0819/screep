extends RefCounted
## Every gimmick of data/squad/packs/specials.more.json. `t` is squad_check.gd: its expect, empty, a_bug and run.

const D := preload("res://sim/squad_defs.gd")
const Squad := preload("res://sim/squad.gd")
const Kit := preload("res://sim/kit_specials_more.gd")


static func check(t: SceneTree) -> void:
	_rewind(t)
	_rewind_edges(t)
	_toll(t)
	_toll_edges(t)
	_drag(t)
	_drag_edges(t)
	_roll(t)
	_fates(t)
	_advice(t)


## A wave on that never ends by itself.
static func _wave(t: SceneTree) -> Squad:
	var sim: Squad = t.empty()
	sim.state = "wave"
	sim._queue = ["basic"]
	sim._spawn_t = 1e6
	return sim


static func _put(sim: Squad, kind: String, at: Vector2, room := 2) -> Dictionary:
	var u := sim._add_unit(kind, at, 1, room)
	u.pos = at
	u.last = at
	u.order = {"type": "hold", "at": at, "target": -1}
	return u


static func _live(t: SceneTree, sim: Squad, at: Vector2, kind := "basic", hp := 1e6) -> Dictionary:
	var b: Dictionary = t.a_bug(sim, at, hp)
	b.kind = kind
	b.cd = 0.0
	return b


static func _event(sim: Squad, type: String) -> Dictionary:
	for e: Dictionary in sim.events:
		if e.type == type:
			return e
	return {}


static func _rewind(t: SceneTree) -> void:
	var sim := _wave(t)
	var c: Vector2 = sim.rooms[2].centre
	var clock := _put(sim, "rewind_clock", c)
	var a: Dictionary = D.stats("rewind_clock").ability
	var g := _put(sim, "guard", c + Vector2(-3, 0))
	var held := _put(sim, "archer", c + Vector2(0, 2))
	var away := _put(sim, "guard", sim.rooms[3].centre, 3)
	t.run(sim, 1.0)
	t.expect(not sim.cast(clock.id) and clock.ab <= 0.0, "with nothing to turn back a rewind clock keeps its cast")
	t.run(sim, a.back - 1.0)
	var home: Vector2 = g.pos
	var post: Vector2 = held.pos
	sim.order([g.id], "move", c + Vector2(3, 0))
	t.run(sim, 1.0)
	g.hp = 40.0
	held.hp = 10.0
	away.hp = 10.0
	t.run(sim, 1.5)
	var gone := _put(sim, "guard", c + Vector2(0, -3))
	t.run(sim, 0.5)
	gone.hp = 0.0
	sim.step()
	sim.events.clear()
	t.expect(g.pos.distance_to(home) > 3.0 and sim.cast(clock.id), "a rewind clock turns its room back")
	t.expect(g.pos.distance_to(home) < 0.05 and g.hp == g.max_hp, "an ally goes back to its place and its health")
	t.expect(held.hp == held.max_hp and held.pos.distance_to(post) < 0.05 and held.order.type == "hold", "one on Hold holds on")
	t.expect(away.hp == 10.0, "other rooms are left alone")
	t.expect(sim.units.all(func(v: Dictionary) -> bool: return v.id != gone.id), "the dead do not come back")
	var e := _event(sim, "rewind")
	t.expect(not e.is_empty() and e.back.any(func(r: Dictionary) -> bool: return r.id == g.id and r.way.size() > 8), "and the way back is told for the trails")
	t.expect(not sim.can_use(clock), "then it waits")
	t.run(sim, 1.0)
	t.expect(sim.room_at(g.pos) == 2 and g.hp > 0.0, "nobody is thrown out of the room by it")
	# Never less health than now, and an idle one stays where it was put.
	sim = _wave(t)
	clock = _put(sim, "rewind_clock", c)
	g = _put(sim, "guard", c + Vector2(-3, 0))
	g.order = sim._rest(g.pos)
	g.hp = 50.0
	t.run(sim, 1.0)
	sim.order([g.id], "move", c + Vector2(1, 0))
	t.run(sim, 3.0)
	g.hp = 200.0
	sim.cast(clock.id)
	t.expect(g.hp == 200.0 and g.pos.distance_to(c + Vector2(-3, 0)) < 0.5, "no health is lost by it, and one that came lately goes back to where it landed")
	t.run(sim, 1.0)
	t.expect(g.pos.distance_to(c + Vector2(-3, 0)) < 0.5, "and an idle one does not walk off again")


static func _rewind_edges(t: SceneTree) -> void:
	var sim := _wave(t)
	var c: Vector2 = sim.rooms[2].centre
	var clock := _put(sim, "rewind_clock", c)
	# Rooted by its mode it only heals; dug in or not, nothing breaks.
	var h := _put(sim, "howitzer", c + Vector2(-3, -2))
	t.run(sim, 1.0)
	h.pos = c + Vector2(2, -2)
	h.last = h.pos
	h.moded = true
	h.mode_to = true
	h.hp = 50.0
	# One from the next room: only its stay here counts.
	var w := _put(sim, "wolf", sim.rooms[3].centre, 3)
	var there := _put(sim, "rewind_clock", sim.rooms[3].centre + Vector2(2, 2), 3)
	t.run(sim, 1.0)
	w.pos = c + Vector2(0, 3)
	w.last = w.pos
	w.room = 2
	w.order.at = w.pos
	t.run(sim, 1.0)
	w.pos = c + Vector2(4, 3)
	w.last = w.pos
	w.order.at = w.pos
	t.run(sim, 0.2)
	var rooted: Vector2 = h.pos
	t.expect(sim.cast(clock.id) and h.pos == rooted and h.hp > 50.0, "one rooted by its mode gets its health back and stays put")
	t.expect(w.room == 2 and sim.room_at(w.pos) == 2 and w.pos.distance_to(c + Vector2(0, 3)) < 0.1, "one that came from another room goes back to where it came in")
	t.expect(there.hp > 0.0, "a clock in every room does no harm")
	# Off the board for a while: what was before does not count.
	sim = _wave(t)
	clock = _put(sim, "rewind_clock", c)
	var g := _put(sim, "guard", c + Vector2(-4, 0))
	t.run(sim, 1.0)
	sim.units.erase(g)
	t.run(sim, 1.0)
	sim._put_back(g, c + Vector2(4, 0), 2)
	t.run(sim, 0.6)
	g.hp = 30.0
	t.expect(sim.cast(clock.id) and g.pos.distance_to(c + Vector2(4, 0)) < 0.3 and g.hp > 30.0, "one that rode or tunnelled goes back only as far as it has been here")
	# Without a clock nobody keeps a history, and one that got old is dropped.
	sim = _wave(t)
	g = _put(sim, "guard", c)
	t.run(sim, 1.0)
	t.expect(not g.has("past"), "no clock, no history")
	clock = _put(sim, "rewind_clock", c + Vector2(2, 2))
	t.run(sim, 9.0)
	t.expect(g.past.size() <= 26, "and with one it stays short")
	var two := _put(sim, "rewind_clock", c + Vector2(2, -2))
	t.run(sim, 9.0)
	t.expect(g.past.size() <= 26 and two.hp > 0.0, "with two as well")
	g.pos = c + Vector2(-2, 0)
	sim.bugs.clear()
	sim.cast(clock.id)
	t.expect(not sim.can_use(clock) and not sim.cast(two.id), "a second clock cannot turn the same time back twice")
	# Someone stands there now.
	sim = _wave(t)
	clock = _put(sim, "rewind_clock", c)
	g = _put(sim, "guard", c + Vector2(-3, 0))
	t.run(sim, 1.0)
	g.pos = c + Vector2(3, 0)
	g.last = g.pos
	g.order.at = g.pos
	t.run(sim, 1.0)
	_put(sim, "bulwark", c + Vector2(-3, 0))
	var b := _live(t, sim, c + Vector2(-3.2, 0.2))
	sim.cast(clock.id)
	t.run(sim, 2.0)
	t.expect(sim.room_at(g.pos) == 2 and sim.walkable(Vector2i(g.pos.floor())) and sim.walkable(Vector2i(b.pos.floor())), "going back to a spot now taken leaves nobody in the rock")


static func _toll(t: SceneTree) -> void:
	var sim := _wave(t)
	var c: Vector2 = sim.rooms[2].centre
	var bell := _put(sim, "last_bell", c)
	var a: Dictionary = D.stats("last_bell").ability
	var g := _put(sim, "guard", c + Vector2(3, 0))
	var other := _put(sim, "guard", sim.rooms[3].centre, 3)
	sim._hurt_squad(g, 60.0)
	t.expect(Kit.fresh(sim, bell) and g.hp > 1.0, "a bell does not ring for a scratch")
	sim._hurt_squad(other, 1e4)
	t.expect(other.hp <= 0.0 and Kit.fresh(sim, bell), "nor for another room")
	sim._hurt_squad(g, 1e4)
	t.expect(absf(g.hp - 1.0) < 0.001 and not Kit.fresh(sim, bell), "it rings by itself when an ally in its room would die, which stops at 1")
	t.expect(_event(sim, "toll").get("auto", false) and not sim.events.any(func(e: Dictionary) -> bool: return e.type == "down" and e.id == g.id), "and nobody goes down")
	for i in int((a.time - 0.2) * D.TICK_HZ):
		sim._hurt_squad(g, 500.0)
		sim._hurt_squad(bell, 500.0)
		sim.step()
	t.expect(g.hp > 0.0 and g.hp <= 1.001 and bell.hp > 0.0 and sim.units.has(g), "for its time nobody there can die, the bell itself neither")
	t.expect(bell.look == Kit.RINGING and not sim.can_use(bell) and not sim.cast(bell.id), "it rings once a round")
	t.run(sim, 0.4)
	t.expect(bell.look == Kit.CRACKED, "and looks it")
	sim._hurt_squad(g, 500.0)
	sim.step()
	t.expect(not sim.units.has(g), "and when it is over they die again")
	# By hand.
	sim = _wave(t)
	bell = _put(sim, "last_bell", c)
	g = _put(sim, "guard", c + Vector2(3, 0))
	g.hp = 5.0
	t.expect(sim.cast(bell.id) and not _event(sim, "toll").auto, "it rings on Q")
	var foes: Array = range(5).map(func(i: int) -> Dictionary: return _live(t, sim, g.pos + Vector2.from_angle(i * 1.2) * 1.1))
	t.run(sim, a.time - 0.2)
	t.expect(g.hp >= 1.0 and foes.size() == 5, "real bites do not kill either")
	t.run(sim, 3.0)
	t.expect(not sim.units.has(g), "until it is over")
	sim.round += 1
	sim.step()
	bell.ab = 0.0
	t.expect(sim.can_use(bell) and not bell.has("look") and sim.cast(bell.id), "in a new round it is whole again")


static func _toll_edges(t: SceneTree) -> void:
	var sim := _wave(t)
	var c: Vector2 = sim.rooms[2].centre
	var bell := _put(sim, "last_bell", c)
	sim.state = "build"
	t.expect(not sim.cast(bell.id) and bell.ab <= 0.0, "a bell cannot be wasted before the round")
	sim.state = "wave"
	# Bodies that end by design are not worth a toll and are not kept.
	var young := _put(sim, "hatchling", c + Vector2(2, 0))
	young.expires = 0.5
	sim._hurt_squad(young, 500.0)
	sim.step()
	t.expect(Kit.fresh(sim, bell) and not sim.units.has(young), "it does not ring for the short-lived")
	var p := _put(sim, "puffer", c + Vector2(-3, 0))
	sim._hurt_squad(p, INF)
	sim.step()
	t.expect(Kit.fresh(sim, bell) and not sim.units.has(p), "nor for one that bursts itself")
	var frail := _put(sim, "guard", c + Vector2(-2, 3))
	frail.hp = 0.5
	t.expect(Kit.soften(sim, frail, 0.0, {}) == 0.0 and Kit.fresh(sim, bell), "nor for a bite somebody else has taken")
	frail.hp = frail.max_hp
	# Armor, bark and shields are reckoned with: it rings for a killing bite only.
	var i := _put(sim, "ironbark", c + Vector2(3, 0))
	i.ward_cd = 1e6
	sim._hurt_squad(i, i.hp + i.bark * 0.5)
	t.expect(Kit.fresh(sim, bell) and i.hp > 0.0, "bark counts before it rings")
	var two := _put(sim, "last_bell", c + Vector2(0, 3))
	sim._hurt_squad(i, 1e5)
	t.expect(i.hp > 0.0 and i.hp <= 1.01 and int(Kit.fresh(sim, bell)) + int(Kit.fresh(sim, two)) == 1, "of two bells one rings at a time")
	t.run(sim, D.stats("last_bell").ability.time + 0.2)
	sim._hurt_squad(i, 1e5)
	t.expect(i.hp > 0.0 and not Kit.fresh(sim, bell) and not Kit.fresh(sim, two), "and the other the next time")
	t.run(sim, D.stats("last_bell").ability.time + 0.2)
	# One that fells the bell itself.
	sim = _wave(t)
	bell = _put(sim, "last_bell", c)
	sim._hurt_squad(bell, 1e5)
	t.expect(bell.hp > 0.0 and not Kit.fresh(sim, bell), "it rings for itself too")
	sim.bugs.clear()
	sim._queue.clear()
	sim.step()
	t.expect(sim.state != "wave", "a ringing bell does not keep the round going")


static func _drag(t: SceneTree) -> void:
	var p: Dictionary = D.stats("lodestone").passive.lodestone
	var gaps := {}
	for with: bool in [false, true]:
		var sim := _wave(t)
		var c: Vector2 = sim.rooms[2].centre
		if with:
			_put(sim, "lodestone", c + Vector2(0, 4))
		var walk := _live(t, sim, c + Vector2(3, 0))
		var big := _live(t, sim, c + Vector2(3, -1), "brute")
		var far := _live(t, sim, sim.rooms[3].centre)
		var y0: float = walk.pos.y
		var b0: float = big.pos.y
		t.run(sim, 1.5)
		gaps[with] = [walk.pos.y - y0, big.pos.y - b0, far.pos, c.x + 3 - walk.pos.x]
	t.expect(gaps[true][0] - gaps[false][0] > 0.5, "a lodestone drags zombies toward it")
	t.expect(gaps[true][1] - gaps[false][1] > 0.1 and gaps[true][1] - gaps[false][1] < (gaps[true][0] - gaps[false][0]) * 0.7, "heavy ones less")
	t.expect(gaps[true][2] == gaps[false][2], "those out of its reach not at all")
	t.expect(gaps[true][3] > 0.3, "and they still walk their way")
	# A spread row ends up closer together.
	var sim := _wave(t)
	var c: Vector2 = sim.rooms[2].centre
	_put(sim, "lodestone", c)
	var row: Array = range(6).map(func(i: int) -> Dictionary: return _live(t, sim, c + Vector2(4.0 + i % 2 * 0.6, i * 1.6 - 4.0)))
	var wide := func() -> float: return row.map(func(b: Dictionary) -> float: return b.pos.distance_to(c)).reduce(func(x: float, y: float) -> float: return x + y)
	var before: float = wide.call()
	t.run(sim, 3.0)
	t.expect(wide.call() < before * 0.6, "a row of them clumps round it")
	t.expect(D.stats("lodestone").speed == 0.0 and p.pull > 0.0, "it never moves")


static func _drag_edges(t: SceneTree) -> void:
	# Past pillars and round corners: nobody is held for good, nobody ends in the rock.
	for id: String in D.ROOM_IDS:
		var sim: Squad = t.fresh(3, [], id, 3)
		sim.state = "wave"
		sim._queue = ["basic"]
		sim._spawn_t = 1e6
		var room: Dictionary = sim.rooms[1]
		for at: Vector2 in [room.lo + Vector2(1.5, 1.5), room.hi - Vector2(1.5, 1.5)]:
			var u := _put(sim, "lodestone", sim.room_point(1, at), 1)
			u.hp = 1e7
			u.max_hp = 1e7
			u.air = true # nothing to stop at and bite: the pull alone
		var pack: Array = []
		for i in 14:
			pack.append(_live(t, sim, sim.rooms[1].mouth + Vector2(0.6 + 0.4 * (i % 4), i / 4 * 0.9 - 1.4), "brute" if i % 7 == 0 else "basic"))
		var rock := false
		for k in 60 * D.TICK_HZ:
			sim.step()
			sim.events.clear()
			sim.hive_hp = 1e6
			if k % 10 == 0:
				rock = rock or pack.any(func(b: Dictionary) -> bool: return not sim.walkable(Vector2i(b.pos.floor())))
			if k % D.TICK_HZ == 0 and pack.all(func(b: Dictionary) -> bool: return b.pos.x < sim.rooms[1].lo.x):
				break
		t.expect(not rock, "a lodestone never pulls one into the rock (%s)" % id)
		t.expect(pack.all(func(b: Dictionary) -> bool: return b.pos.x < sim.rooms[1].lo.x), "nor holds one for good (%s)" % id)
	# Not through rock: a wall of it between them breaks the pull.
	var sim := _wave(t)
	var s := _put(sim, "lodestone", sim.rooms[3].centre, 3)
	var fly := _live(t, sim, s.pos + Vector2(2, 0), "ghoul")
	var by := _live(t, sim, s.pos + Vector2(3, 0))
	t.run(sim, 0.2)
	t.expect(by.id in s.hauls and not fly.id in s.hauls, "it lets flyers be")
	var u := _put(sim, "lodestone", Vector2(sim.rooms[1].hi.x - 1.0, sim.rooms[1].lo.y + 1.0), 1)
	var b := _live(t, sim, Vector2(sim.rooms[2].lo.x + 1.0, sim.rooms[2].lo.y + 1.0))
	b.pos.x = minf(b.pos.x, u.pos.x + 5.0)
	t.run(sim, 0.2)
	t.expect(not b.id in u.hauls, "nor does it pull through rock")


static func _roll(t: SceneTree) -> void:
	var sim: Squad = t.empty()
	var c: Vector2 = sim.rooms[2].centre
	var p: Dictionary = D.stats("fate_die").passive.fate
	var one := _put(sim, "fate_die", c)
	var two := _put(sim, "fate_die", c + Vector2(2, 0))
	t.run(sim, 0.5)
	t.expect(one.fate.face == 0, "a die lies still before the round")
	sim.ready()
	sim._queue.resize(D.WAVE_SIZE * 2)
	sim._queue.fill("basic")
	var said: Array = []
	var rolled: Array = []
	var when: Array = []
	for i in int((D.WAVE_EVERY + p.roll + 0.5) * D.TICK_HZ):
		sim.step()
		for e: Dictionary in sim.events:
			if e.type == "fate_roll":
				rolled.append([e.id, e.face])
				when.append(i / float(D.TICK_HZ))
			elif e.type == "fate":
				said.append([e.id, e.face])
		sim.events.clear()
		sim.bugs = sim.bugs.filter(func(b: Dictionary) -> bool: return b.pos.x > sim.rooms[4].lo.x)
	t.expect(rolled.size() == 4 and said == rolled, "every die rolls as every wave is called, and does what it shows")
	t.expect(when.size() == 4 and when[0] < 0.1 and absf(when[2] - D.WAVE_EVERY) < 0.1, "as the wave is called, not later")
	t.expect(rolled.all(func(r: Array) -> bool: return r[1] >= 1 and r[1] <= 6) and one.fate.face == rolled[2][1] and one.look == "fate_die_%d" % one.fate.face and two.hp > 0.0, "and lies on that face")
	var seen := {}
	sim = _wave(t)
	one = _put(sim, "fate_die", c)
	sim.step()
	for i in 80:
		sim.wave += 1
		sim.step()
		seen[one.fate.face] = seen.get(one.fate.face, 0) + 1
	t.expect(seen.size() == 6 and seen.values().all(func(n: int) -> bool: return n >= 4), "all six faces come up")
	sim = _wave(t)
	sim.wave = 3
	one = _put(sim, "fate_die", c)
	sim._wave_t = 5.0
	t.run(sim, 1.0)
	t.expect(one.fate.face == 0, "one that lands in a wave waits for the next")


static func _fates(t: SceneTree) -> void:
	var p: Dictionary = D.stats("fate_die").passive.fate
	for face in range(1, 7):
		var sim := _wave(t)
		sim._due = 1 # no wave is called, so the die stays out of it
		var c: Vector2 = sim.rooms[2].centre
		var die := _put(sim, "fate_die", c)
		var g := _put(sim, "archer", c + Vector2(-3, 0))
		var f := _put(sim, "flamer", c + Vector2(-3, 2))
		var off := _put(sim, "archer", sim.rooms[1].centre, 1)
		for v: Dictionary in [g, off]:
			v.hp = v.max_hp * 0.2
		var rate: float = sim.unit_stat(g, "rate")
		var burn: float = sim.unit_stat(f, "dmg")
		var count: int = sim.units.size()
		Kit._befall(sim, die, p, face)
		var e := _event(sim, "fate")
		t.expect(e.face == face and e.name == Kit.FATES[face - 1], "a die's result has its name")
		match face:
			1:
				t.expect(absf(sim.haste(g) - (1.0 - p.slow)) < 0.001 and sim.haste(off) == 1.0, "1 slows the troops in its room")
				t.run(sim, p.slow_time + 0.1)
				t.expect(sim.haste(g) == 1.0 and not g.has("fated"), "for a while")
			2:
				t.expect(absf(g.hp - g.max_hp * (0.2 + p.heal)) < 0.1 and off.hp < off.max_hp * 0.21, "2 heals them")
			3:
				var b := _live(t, sim, c + Vector2(4, 0))
				var out := _live(t, sim, sim.rooms[3].centre)
				t.run(sim, 0.2)
				t.expect(b.stasis > p.freeze - 0.3 and b.stun > 0.0 and out.stun <= 0.0, "3 freezes the zombies in its room")
				t.run(sim, p.freeze)
				t.expect(b.stun <= 0.0, "once each")
				out.pos = c + Vector2(5, 1)
				t.run(sim, 0.2)
				t.expect(out.stun > 0.0, "and those that enter later")
				t.run(sim, p.cold_time)
				var late := _live(t, sim, c + Vector2(5, 0))
				t.run(sim, 0.2)
				t.expect(late.stun <= 0.0 and sim.zones.is_empty(), "until it is over")
			4:
				t.expect(absf(sim.unit_stat(g, "rate") - rate * (1.0 + p.rate)) < 0.001 and sim.unit_stat(f, "dmg") > burn * 1.4, "4 quickens every attack")
				Kit._befall(sim, die, p, 1)
				var twin := _put(sim, "archer", c + Vector2(-3, -2))
				twin.boon = g.boon.duplicate(true)
				sim.step()
				t.expect(twin.boon.is_empty(), "a body copied with its boon does not keep the luck for good")
				t.run(sim, p.rate_time + 0.1)
				t.expect(absf(sim.unit_stat(g, "rate") - rate) < 0.001 and absf(sim.unit_stat(f, "dmg") - burn) < 0.001 and sim.haste(g) == 1.0, "for a while, and two fates at once each end by themselves")
			5:
				sim.step()
				var new: Array = sim.units.slice(count)
				t.expect(not new.is_empty() and new.all(func(v: Dictionary) -> bool: return v.kind == e.friend and v.room == 2 and D.SHOP.has(v.kind) and D.stats(v.kind).pack != "specials"), "5 lands a random basic troop")
				t.run(sim, 1.0)
				t.expect(sim.units.size() == count + new.size(), "once")
			6:
				var one := _live(t, sim, c + Vector2(5, 0))
				one.stun = 1e6
				t.run(sim, 0.5)
				t.expect(one.hp > 1e6 - 20.0, "6 waits for a crowd")
				var pack: Array = []
				for i in int(p.crowd):
					pack.append(_live(t, sim, c + Vector2(4 + i % 3 * 1.1, i / 3 * 1.1 - 1.0), "basic", 100.0))
					pack[-1].stun = 1e6
				var out := _live(t, sim, sim.rooms[3].centre)
				sim.step()
				t.expect(pack.all(func(b: Dictionary) -> bool: return b.hp <= 0.0) and out.hp == 1e6, "then strikes every zombie in its room")
				t.expect(not sim.zones.any(func(z: Dictionary) -> bool: return z.kind == "fate_clap"), "once")
				Kit._befall(sim, die, p, 6)
				var hp: float = one.hp
				t.run(sim, p.wait + 0.1)
				t.expect(one.hp <= hp - p.blast + 1.0, "and at the end of its wait for whoever is there")
	# A die that falls while it rolls does nothing.
	var sim := _wave(t)
	var die := _put(sim, "fate_die", sim.rooms[2].centre)
	sim.step()
	sim.wave += 1
	sim.step()
	die.hp = 0.0
	sim.events.clear()
	for i in 120:
		sim.step()
	t.expect(_event(sim, "fate").is_empty(), "a die that falls while it rolls does nothing")
	sim.bugs.clear()
	sim._queue.clear()
	sim.zones.append({"kind": "fate_cold", "by": 1, "room": 2, "pos": Vector2.ONE, "t": 9.0, "time": 9.0, "freeze": 2.0})
	sim.step()
	t.expect(sim.state != "wave", "a fate still working does not keep the round going")


static func _advice(t: SceneTree) -> void:
	var sim := _wave(t)
	var c: Vector2 = sim.rooms[2].centre
	var clock := _put(sim, "rewind_clock", c)
	var bell := _put(sim, "last_bell", c + Vector2(2, 0))
	var pack: Array = range(4).map(func(i: int) -> Dictionary: return _put(sim, "guard", c + Vector2(-2, i - 2)))
	t.run(sim, 1.0)
	var qs := func() -> Array: return [clock, bell].map(func(u: Dictionary) -> Dictionary: return Kit.advise(sim, u, D.stats(u.kind).ability))
	t.expect(qs.call().all(func(d: Dictionary) -> bool: return d.is_empty()), "nobody advises a cast in peace")
	for g: Dictionary in pack:
		g.hp = 20.0
	t.expect(qs.call().all(func(d: Dictionary) -> bool: return d.get("worth", 0.0) > 0.0), "both are advised once the line is going down")
