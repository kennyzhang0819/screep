extends RefCounted
## Every gimmick of data/squad/packs/humans.heroes.json. `t` is squad_check.gd: its expect, empty, a_bug and run.

const D := preload("res://sim/squad_defs.gd")
const Squad := preload("res://sim/squad.gd")
const Kit := preload("res://sim/kit_humans_heroes.gd")


static func check(t: SceneTree) -> void:
	_oil(t)
	_fires(t)
	_spark(t)
	_hook(t)
	_hook_odd(t)
	_bomb(t)
	_bomb_odd(t)
	_pay(t)
	_advice(t)


## A wave on that never ends by itself.
static func _wave(t: SceneTree) -> Squad:
	var sim: Squad = t.empty()
	sim.state = "wave"
	sim._queue = ["basic"]
	sim._spawn_t = 1e6
	return sim


static func _still(t: SceneTree, sim: Squad, at: Vector2, kind := "basic", hp := 1e6) -> Dictionary:
	var b: Dictionary = t.a_bug(sim, at, hp)
	b.kind = kind
	b.stun = 1e6
	return b


static func _put(sim: Squad, kind: String, at: Vector2, room := 2) -> Dictionary:
	var u := sim._add_unit(kind, at, 1, room)
	u.pos = at
	u.last = at
	u.order = {"type": "hold", "at": at, "target": -1}
	return u


## A pool already lying round `at`, poured by nobody.
static func _slick(sim: Squad, at: Vector2) -> Dictionary:
	var a: Dictionary = D.stats("grease_monk").ability
	sim.zones.append({"kind": "oil", "owner": -1, "pos": at, "from": at, "fly": 0.0, "span": 0.1, "radius": a.radius, "slow": a.slow, "dps": float(a.dps), "burn": a.burn, "spark": a.spark, "wade": 0.0, "lit": false, "t": float(a.time)})
	return sim.zones[-1]


static func _oil(t: SceneTree) -> void:
	var sim := _wave(t)
	var c: Vector2 = sim.rooms[2].centre
	var a: Dictionary = D.stats("grease_monk").ability
	var u := _put(sim, "grease_monk", c + Vector2(-5, 0))
	t.expect(sim.cast(u.id, c) and sim.zones.size() == 1 and sim.zones[0].kind == "oil", "a grease monk pours oil")
	t.run(sim, 1.0)
	var wet := _still(t, sim, c)
	var dry := _still(t, sim, c + Vector2(a.radius + 1.5, 0))
	var bird := _still(t, sim, c + Vector2(0, 1), "ghoul")
	u.cd = 1e6
	t.run(sim, 0.3)
	t.expect(wet.slow_t > 0.0 and is_equal_approx(wet.slow, a.slow) and wet.hp == 1e6, "it slows who wades in it a lot, and does no harm")
	t.expect(dry.slow_t <= 0.0 and bird.slow_t <= 0.0, "not who stands beside it or flies over it")
	t.run(sim, 0.1)
	Kit._ignite(sim, sim.zones[0])
	t.run(sim, 1.0)
	t.expect(absf((1e6 - wet.hp) - a.dps) < 2.0 and dry.hp == 1e6 and bird.hp == 1e6, "alight it burns everyone in it")
	t.run(sim, a.burn)
	t.expect(sim.zones.is_empty(), "and burns out")
	for i in 3:
		u.ab = 0.0
		sim.cast(u.id, c + Vector2(0, i * 2.0 - 2.0))
	t.expect(sim.zones.size() == int(a.max) and sim.zones[-1].pos.is_equal_approx(c + Vector2(0, 2)), "he keeps so many pools and no more")
	# Laid before the round it waits for it.
	sim = t.empty()
	u = _put(sim, "grease_monk", c)
	sim.cast(u.id, c + Vector2(3, 0))
	t.run(sim, a.time + 5.0)
	t.expect(sim.zones.size() == 1, "oil poured before the round does not dry up")
	sim.state = "wave"
	sim._queue = ["basic"]
	sim._spawn_t = 1e6
	t.run(sim, a.time + 1.0)
	t.expect(sim.zones.is_empty(), "in the round it does")


static func _fires(t: SceneTree) -> void:
	var a: Dictionary = D.stats("grease_monk").ability
	# Units, each beside the pool with its target in it.
	for kind: String in ["flamer", "incinerator", "igniter", "torcher", "dragon", "buggy", "howitzer", "demolisher", "chopper", "sun_reed", "archer", "frostcaller", "guard"]:
		var sim := _wave(t)
		var c: Vector2 = sim.rooms[2].centre
		var z := _slick(sim, c)
		var s: Dictionary = D.stats(kind)
		_put(sim, kind, c - Vector2(a.radius + s.range * 0.5 + s.r, 0))
		_still(t, sim, c - Vector2(a.radius - 0.2, 0))
		t.run(sim, 2.5)
		var hot: bool = not kind in ["archer", "frostcaller", "guard"]
		t.expect(z.lit == hot, "%s %s the oil" % [kind, "lights" if hot else "does not light"])
	var sim := _wave(t)
	var c: Vector2 = sim.rooms[2].centre
	var z := _slick(sim, c)
	sim.turrets.append({"id": sim._id(), "kind": "flame", "pos": c - Vector2(a.radius + 1.0, 0), "hp": 100.0, "max_hp": 100.0, "cd": 0.0, "life": 100.0, "aim": 0.0, "firing": false, "beam": Vector2.ZERO, "room": 2, "plinth": false, "power": 1.0})
	t.run(sim, 0.5)
	t.expect(not z.lit, "a fire turret at rest does not light it")
	_still(t, sim, c - Vector2(a.radius - 0.2, 0))
	t.run(sim, 0.5)
	t.expect(z.lit, "one that fires over it does")
	# Zones, and one pool from another.
	for kind: String in ["napalm", "meteor", "nuke"]:
		sim = _wave(t)
		z = _slick(sim, c)
		var next := _slick(sim, c + Vector2(a.radius * 2.0 - 0.3, 0))
		var far := _slick(sim, c + Vector2(0, a.radius * 2.0 + 1.0))
		sim.zones.append({"kind": kind, "owner": -1, "pos": c - Vector2(a.radius + 0.5, 0), "radius": 1.0, "dps": 1.0, "dmg": 1.0, "t": 1.0, "fuse": 1.0, "stun": 0.0})
		t.run(sim, 0.7)
		t.expect(z.lit == (kind == "napalm"), "%s lights oil %s" % [kind, "at once" if kind == "napalm" else "only as it lands"])
		t.run(sim, 0.6)
		t.expect(z.lit and next.lit and not far.lit, "%s: fire runs from pool to pool where they touch" % kind)


static func _spark(t: SceneTree) -> void:
	var sim := _wave(t)
	var c: Vector2 = sim.rooms[2].centre
	var a: Dictionary = D.stats("grease_monk").ability
	var u := _put(sim, "grease_monk", c + Vector2(-4, 0))
	sim.cast(u.id, c)
	t.run(sim, a.spark + 1.0)
	var z: Dictionary = sim.zones[0]
	t.expect(not z.lit, "nobody in it, he leaves it be")
	var b := _still(t, sim, c)
	t.run(sim, a.spark - 0.3)
	t.expect(b.hp < 1e6 and not z.lit, "his own shots do not light it at once")
	t.run(sim, 1.2)
	t.expect(z.lit, "a while after the first zombie steps in he lights it himself")
	sim = _wave(t)
	u = _put(sim, "grease_monk", c + Vector2(-4, 0))
	sim.cast(u.id, c)
	t.run(sim, 1.0)
	z = sim.zones[0]
	sim._hurt_squad(u, 1e6)
	_still(t, sim, c)
	t.run(sim, a.spark + 1.5)
	t.expect(not z.lit, "a dead monk lights nothing")


static func _hook(t: SceneTree) -> void:
	var sim := _wave(t)
	var a: Dictionary = D.stats("harpooner").ability
	var reach: float = a.reach
	a.reach = 16.0 # into another room
	var from := Vector2(sim.rooms[2].hi.x - 2.0, sim.rooms[2].centre.y)
	var to := Vector2(sim.rooms[3].lo.x + 4.0, sim.rooms[3].centre.y + 1.0)
	var u := _put(sim, "harpooner", from)
	var near := _still(t, sim, to + Vector2(1, 0))
	near.stun = 0.0
	near.pin = 1e6
	var off := _still(t, sim, to + Vector2(a.radius + 1.5, 0))
	var bird := _still(t, sim, to + Vector2(0, 1), "ghoul")
	t.expect(not sim.cast(u.id, from + Vector2(0.4, 0)) and u.ab <= 0.0, "a harpooner has no use for a spot at his feet")
	t.expect(sim.cast(u.id, to) and u.has("reel") and u.pos == from, "he fires a hook into another room")
	var far := from.distance_to(to)
	t.run(sim, far / a.hook * 0.8)
	t.expect(u.pos.distance_to(from) < 0.05 and not u.air, "he waits till it bites")
	t.run(sim, far / a.hook * 0.2 + far / a.speed * 0.5)
	t.expect(u.air and u.pos.distance_to(from.lerp(to, 0.5)) < 0.5 + a.speed * D.DT, "then flies along the cable, over the rock")
	t.expect(near.hp == 1e6, "nobody is hurt on the way")
	t.run(sim, far / a.speed * 0.5 + 0.1)
	t.expect(not u.air and u.room == 3 and u.pos.distance_to(to) < 0.5 and not u.has("reel"), "he lands there and belongs to that room")
	t.expect(near.stun > a.stun - 0.3 and near.hp < 1e6 - a.dmg + 1.0 and off.hp == 1e6 and bird.hp == 1e6, "those on the floor round him are hurt and stunned")
	t.expect(not sim.cast(u.id, from), "and he waits before the next")
	var hp: float = near.hp
	t.run(sim, 1.5)
	t.expect(near.hp < hp, "meanwhile he fights with his hands")
	sim.order([u.id], "move", sim.rooms[3].centre + Vector2(3, 0))
	t.run(sim, 4.0)
	t.expect(u.room == 3 and sim.room_at(u.pos) == 3, "and walks about his new room")
	a.reach = reach


static func _hook_odd(t: SceneTree) -> void:
	var sim: Squad = t.empty()
	var c: Vector2 = sim.rooms[2].centre
	var a: Dictionary = D.stats("harpooner").ability
	var u := _put(sim, "harpooner", c)
	var reach: float = a.reach
	a.reach = 16.0
	t.expect(sim.cast(u.id, c + Vector2(0, 40)), "a spot in the rock will do")
	t.run(sim, 2.0)
	t.expect(sim.room_at(u.pos) == u.room and u.room >= 0 and sim.walkable(Vector2i(u.pos.floor())) and not u.air, "he lands on the floor nearest it")
	u.pos = c
	u.last = c
	u.room = 2
	u.ab = 0.0
	sim.cast(u.id, sim.rooms[3].centre)
	t.run(sim, 0.8)
	sim.order([u.id], "move", sim.rooms[3].centre + Vector2(0, 3))
	t.expect(u.air, "he is still on his way")
	t.run(sim, 4.0)
	t.expect(u.room == 3 and u.pos.distance_to(sim.rooms[3].centre + Vector2(0, 3)) < 0.5, "told where to go in the air, he goes there once down")
	u.ab = 0.0
	sim.cast(u.id, c)
	t.run(sim, 0.8)
	sim._blink(u, sim.rooms[3].centre, 3)
	t.run(sim, 0.2)
	t.expect(not u.air and not u.has("reel") and u.room == 3 and sim.room_at(u.pos) == 3, "called away in the air he lets go of the cable")
	a.reach = reach
	u.ab = 0.0
	sim.cast(u.id, c)
	t.run(sim, 0.8)
	sim._hurt_squad(u, INF)
	t.run(sim, 0.2)
	t.expect(sim.units.is_empty(), "and he can fall on the way")


static func _bomb(t: SceneTree) -> void:
	var a: Dictionary = D.stats("fuse_sister").ability
	var sim := _wave(t)
	var c: Vector2 = sim.rooms[2].centre
	var u := _put(sim, "fuse_sister", c + Vector2(-5, 0))
	t.expect(not sim.cast(u.id, c + Vector2(0, 4)) and u.ab <= 0.0, "a bomb needs a zombie")
	var b := _still(t, sim, c)
	var by := _still(t, sim, c + Vector2(a.radius + 1.3, 0))
	t.expect(sim.cast(u.id, b.pos, b.id) and b.fused, "a fuse sister sticks a bomb on one")
	t.expect(not sim.can_take(u, D.stats("fuse_sister").ability, b), "which then takes no second one")
	u.cd = 1e6
	t.run(sim, a.time - 0.5)
	t.expect(b.hp == 1e6 and sim.zones.size() == 1, "it ticks for a while")
	t.run(sim, 1.2)
	t.expect(is_equal_approx(1e6 - b.hp, a.dmg) and by.hp == 1e6 and not b.get("fused", false) and sim.zones.is_empty(), "then goes off, small when nothing fed it")
	# Fed by everyone's hits it is stronger and wider.
	var had: float = b.hp
	u.ab = 0.0
	sim.cast(u.id, b.pos, b.id)
	t.run(sim, 1.0)
	for i in 4:
		sim._hurt_bug(b, 50.0)
		t.run(sim, 0.1)
	t.expect(is_equal_approx(sim.zones[0].more, 200.0 * a.share) and sim.zones[0].radius > a.radius, "every hit the zombie takes swells it")
	sim._hurt_bug(b, 5000.0)
	t.run(sim, 0.1)
	t.expect(is_equal_approx(sim.zones[0].more, a.most), "up to a limit")
	t.run(sim, a.time)
	t.expect(is_equal_approx(had - 5200.0 - b.hp, a.dmg + a.most) and is_equal_approx(1e6 - by.hp, a.dmg + a.most), "and the blast is that much bigger, and wider")


static func _bomb_odd(t: SceneTree) -> void:
	var a: Dictionary = D.stats("fuse_sister").ability
	var sim := _wave(t)
	var c: Vector2 = sim.rooms[2].centre
	var u := _put(sim, "fuse_sister", c + Vector2(-5, 0))
	var b := _still(t, sim, c, "basic", 150.0)
	var by := _still(t, sim, c + Vector2(1.5, 0))
	sim.cast(u.id, b.pos)
	u.cd = 1e6
	t.run(sim, 1.0)
	sim._hurt_bug(b, 900.0)
	t.run(sim, 0.1)
	t.expect(sim.zones.is_empty() and is_equal_approx(1e6 - by.hp, a.dmg + 150.0 * a.share), "it goes off when its zombie dies, with the health it had and no more")
	# Gone from the board between throw and landing.
	b = _still(t, sim, c)
	u.ab = 0.0
	sim.cast(u.id, b.pos, b.id)
	sim.bugs.erase(b)
	sim._ids.erase(b.id)
	t.run(sim, 1.0)
	t.expect(sim.zones.is_empty(), "or as it lands, if its zombie is gone")
	var z := _slick(sim, c)
	b = _still(t, sim, c)
	u.ab = 0.0
	sim.cast(u.id, b.pos, b.id)
	t.run(sim, a.time + 1.0)
	t.expect(z.lit, "its blast lights oil")
	var one := _still(t, sim, c + Vector2(-1, 3))
	var two := _still(t, sim, c + Vector2(-1.4, 3))
	u.ab = 0.0
	sim.cast(u.id, one.pos)
	u.ab = 0.0
	sim.cast(u.id, one.pos)
	t.expect(one.has("fused") and two.has("fused"), "a second bomb thrown at the same spot takes the next zombie")
	# The last zombie of the round may die with one on.
	sim = t.empty()
	u = _put(sim, "fuse_sister", c + Vector2(-5, 0))
	sim.state = "wave"
	b = _still(t, sim, c, "basic", 10.0)
	sim.cast(u.id, b.pos)
	t.run(sim, a.time + 2.0)
	t.expect(sim.state != "wave" and sim.zones.is_empty(), "a bomb never keeps a round going")


static func _pay(t: SceneTree) -> void:
	var owed: int = int(D.stats("fence").passive.dues.chips)
	var got: Array = []
	for n in 3: # none, one alive, one alive and one fallen
		var sim: Squad = t.empty()
		var c: Vector2 = sim.rooms[2].centre
		var us: Array = []
		for i in n:
			us.append(_put(sim, "fence", c + Vector2(i * 2.0, 0)))
		sim.chips = 0
		sim.state = "wave"
		var b := _still(t, sim, c + Vector2(1, 0))
		t.run(sim, 1.0)
		t.expect(b.hp == 1e6, "the fence never fights")
		if n == 2:
			sim._hurt_squad(us[1], INF)
			t.run(sim, 0.1)
		sim.events.clear()
		sim._hurt_bug(b, INF)
		sim.step()
		got.append(sim.chips)
		var said: Array = sim.events.filter(func(e: Dictionary) -> bool: return e.type == "dues")
		t.expect(said.size() == mini(n, 1) and (n == 0 or said[0].chips == owed), "and says what he pays")
	t.expect(got[1] - got[0] == owed and got[2] == got[1], "alive at the end of the round he pays his chips, whole; dead he does not (%s)" % [got])
	var sim := _wave(t)
	var u := _put(sim, "fence", sim.rooms[2].centre)
	var b: Dictionary = t.a_bug(sim, u.pos + Vector2(1.5, 0))
	b.cd = 0.0
	t.run(sim, 2.0)
	t.expect(u.hp < u.max_hp, "zombies bite him like anyone")


static func _advice(t: SceneTree) -> void:
	var sim := _wave(t)
	var c: Vector2 = sim.rooms[2].centre
	for kind: String in ["grease_monk", "harpooner", "fuse_sister"]:
		var u := _put(sim, kind, c + Vector2(-4, 0))
		var a: Dictionary = D.stats(kind).ability
		sim.bugs.clear()
		sim._fill_buckets()
		t.expect(Kit.advise(sim, u, a).is_empty(), "%s keeps still with nobody about" % kind)
		for i in 9:
			_still(t, sim, c + Vector2(i % 3, i / 3) * 0.8)
		sim._fill_buckets()
		var said := Kit.advise(sim, u, a)
		t.expect(not said.is_empty() and said.worth > 0.0 and sim.cast(u.id, said.at), "%s is told a cast that works" % kind)
