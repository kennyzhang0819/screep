extends RefCounted
## Every gimmick of data/squad/packs/specials.json. `t` is squad_check.gd: its expect, empty, a_bug and run.

const D := preload("res://sim/squad_defs.gd")
const Squad := preload("res://sim/squad.gd")
const Pro := preload("res://sim/squad_pro.gd")
const Kit := preload("res://sim/kit_specials.gd")


static func check(t: SceneTree) -> void:
	_pack(t)
	_egg(t)
	_twin(t)
	_hone(t)
	_goat(t)
	_wall(t)
	_run(t)
	_pro(t)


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


static func _pack(t: SceneTree) -> void:
	t.expect(D.PACK_IDS.size() == 4 and D.PACKS.specials.name == "Specials" and D.UNITS.has(D.PACKS.specials.icon), "the Specials are a fourth pack with a face of their own")
	var ours: Array = ["hero_egg", "duplicator", "keystone", "whetstone", "scapegoat"]
	t.expect(ours.all(func(k: String) -> bool: return D.UNITS[k].pack == "specials" and k in D.basics() and k in D.base_kinds() and not D.CHAMPIONS.has(k)), "they are basic units, for sale and to unlock")
	var sim: Squad = t.fresh(3, ours)
	t.expect(sim.menu.size() == 5 and sim.bundles().keys().all(func(n: String) -> bool: return n in ["Golden Clutch", "Odd Company"]), "a run with nothing else unlocked sells and rolls them")
	t.expect(sim.roll() and sim.buy("whetstone") and sim.units.all(func(u: Dictionary) -> bool: return u.kind in ours), "into every room")
	t.run(sim, 2.0)
	var ship := sim._add_unit("hauler", sim.rooms[1].centre, 1, 1)
	t.expect(not sim.can_board(_put(sim, "whetstone", ship.pos, 1), ship), "no faction's ship takes them")


static func _egg(t: SceneTree) -> void:
	var sim: Squad = t.fresh(4)
	var c: Vector2 = sim.rooms[2].centre
	var e := sim._add_unit("hero_egg", c, 1, 2)
	var twin := sim._add_unit("hero_egg", c, 1, 2)
	t.run(sim, 0.5)
	t.expect(e.pos.distance_to(twin.pos) > 1.0, "two eggs that land together lie beside each other")
	t.expect(Kit.waves_left(sim, e) == 3 and not e.has("look"), "an egg waits three waves, whole")
	sim.hive_hp = 1e9
	var at: Vector2 = e.pos
	sim.ready()
	sim.step()
	t.expect(sim.wave == 1 and Kit.waves_left(sim, e) == 2 and e.look == "hero_egg_1", "each wave called cracks it further")
	var calm := func(seconds: float) -> void:
		for i in int(seconds * 60):
			sim.step()
			sim.bugs.clear()
	calm.call(D.WAVE_EVERY)
	t.expect(sim.wave == 2 and e.kind == "hero_egg" and e.look == "hero_egg_2", "two waves are not enough")
	var late := sim._add_unit("hero_egg", sim.rooms[1].centre, 1, 1)
	calm.call(D.WAVE_EVERY - 1.0)
	t.expect(e.look == "hero_egg_3", "it is all cracks just before")
	calm.call(1.0)
	t.expect(sim.wave == 3 and e.kind in sim.heroes(0) and e.champion and sim.units.has(e) and sim.find(e.id) == e, "the third call hatches a hero out of it")
	t.expect(e.pos.distance_to(at) < 0.7 and e.hp == e.max_hp and e.max_hp == sim.unit_stat(e, "hp") and not e.has("look") and not e.has("due"), "in its place, in full health")
	t.expect(late.kind == "hero_egg" and late.due == 5, "one bought during a wave counts three further ones")
	calm.call(D.WAVE_EVERY)
	var last := sim._add_unit("hero_egg", sim.rooms[3].centre, 1, 3)
	calm.call(D.WAVE_EVERY)
	t.expect(sim.wave == 5 and late.kind != "hero_egg" and last.kind != "hero_egg", "and all hatch when the last wave is called")
	sim = _wave(t)
	sim.wave = sim.waves_in(sim.round)
	e = _put(sim, "hero_egg", sim.rooms[2].centre)
	t.run(sim, D.WAVE_EVERY - 1.0)
	t.expect(e.kind == "hero_egg", "one bought after the last call takes as long as a wave would")
	t.run(sim, 1.2)
	t.expect(e.kind != "hero_egg", "and then hatches")
	sim = t.fresh(4, ["guard", "warden", "hero_egg"])
	e = sim._add_unit("hero_egg", sim.rooms[2].centre, 1, 2)
	sim.ready()
	sim.step()
	sim.wave = 3
	sim.step()
	t.expect(e.kind == "warden", "only heroes the player has unlocked come out")
	sim = t.fresh(4)
	e = sim._add_unit("hero_egg", sim.rooms[2].centre, 1, 2)
	sim.ready()
	sim.step()
	t.expect(e.due == 3, "an egg bought in the moment before the round counts from its first wave")
	sim._hurt_squad(e, 1e5)
	sim.step()
	t.expect(not sim.units.has(e), "a broken egg hatches nobody")


static func _twin(t: SceneTree) -> void:
	var sim := _wave(t)
	var c: Vector2 = sim.rooms[2].centre
	var d := _put(sim, "duplicator", c)
	var v := _put(sim, "bulwark", c + Vector2(2, 0))
	v.hp = 100.0
	v.boon = {"dmg": 0.5}
	v.size = 1.2
	sim._index()
	t.expect(sim.cast(d.id, v.pos, v.id), "a duplicator takes the troop clicked")
	t.expect(sim.units.size() == 2 and not sim.units.has(d) and sim.find(d.id).is_empty(), "and crumbles")
	var w: Dictionary = sim.units[-1]
	t.expect(w.kind == "bulwark" and w.hp == 100.0 and w.max_hp == v.max_hp and w.boon == v.boon and w.boon.dmg == 0.5 and w.size == 1.2 and w.order.type == "hold", "the copy has its path, health and all")
	t.expect(w.pos.distance_to(v.pos) >= D.stats("bulwark").r * 2.0 - 0.1 and w.pos.distance_to(v.pos) < 2.0 and sim.room_at(w.pos) == 2, "beside it")
	w.boon.dmg = 0.0
	t.expect(v.boon.dmg == 0.5, "and nothing in common with it")
	t.run(sim, 40.0)
	t.expect(sim.units.has(w) and not w.has("expires") and not w.has("ghost"), "it lasts")
	var gun := _put(sim, "howitzer", c + Vector2(-2, 2))
	sim.state = "build"
	sim.set_mode(gun.id, true)
	d = _put(sim, "duplicator", c + Vector2(-2, 0))
	t.expect(sim.cast(d.id, gun.pos) and sim.units[-1].kind == "howitzer" and sim.units[-1].moded, "a dug-in gun's copy is dug in, a click beside it will do")
	d = _put(sim, "duplicator", c)
	var ghost := _put(sim, "guard", c + Vector2(0, 1.5))
	ghost.expires = 9.0
	for x: Dictionary in [_put(sim, "warden", c + Vector2(1, 1)), _put(sim, "whetstone", c + Vector2(1, -1)), _put(sim, "duplicator", c + Vector2(0, -1)), ghost, _put(sim, "guard", c + Vector2(-4.5, -3)), d]:
		t.expect(not sim.cast(d.id, x.pos, x.id) and sim.units.has(d), "it does not take a %s" % x.kind)
	sim.units.clear()
	d = _put(sim, "duplicator", c)
	t.expect(not sim.cast(d.id, c) and sim.units.has(d), "with nobody to copy it is not spent")


static func _hone(t: SceneTree) -> void:
	var sim := _wave(t)
	var c: Vector2 = sim.rooms[2].centre
	var got := {}
	for i in 24:
		sim.units.clear()
		var g := _put(sim, "guard", c + Vector2(1.5, 0))
		g.hp = g.max_hp * 0.5
		var w := _put(sim, "whetstone", c)
		sim.chips = 7
		t.expect(sim.cast(w.id, g.pos, g.id) and sim.chips == 7 and not sim.units.has(w), "a whetstone is used up, for no chips")
		t.expect(D.stats(g.kind).get("from", "") == "guard" and absf(g.hp / g.max_hp - 0.5) < 0.01, "and the troop has a path, its share of health kept")
		got[g.kind] = true
	t.expect(got.size() == D.stats("guard").paths.size(), "any of its paths")
	var w := _put(sim, "whetstone", c)
	for k: String in ["bulwark", "raider", "warden", "hero_egg"]:
		var x := _put(sim, k, c + Vector2(0, 1.5))
		t.expect(not sim.cast(w.id, x.pos, x.id) and not sim.cast(w.id, c + Vector2(0, 1.6)) and sim.units.has(w), "it refuses a %s" % k)
		sim.units.erase(x)


static func _goat(t: SceneTree) -> void:
	var sim := _wave(t)
	var c: Vector2 = sim.rooms[2].centre
	var p: Dictionary = D.stats("scapegoat").passive
	var goat := _put(sim, "scapegoat", c)
	var v := _put(sim, "archer", c + Vector2(2, 0))
	var far := _put(sim, "archer", c + Vector2(4, 0))
	var b: Dictionary = t.a_bug(sim, c + Vector2(6, 3))
	b.stun = 1e6
	t.run(sim, 0.2)
	sim._hurt_squad(v, 40.0, b)
	t.expect(v.hp == v.max_hp and is_equal_approx(goat.max_hp - goat.hp, 40.0 * (1.0 - p.scapegoat.less) - p.armor), "a hit on an ally near a scapegoat lands on it, softer")
	sim._hurt_squad(v, 40.0)
	t.expect(v.hp == v.max_hp, "a blast too")
	sim._hurt_squad(far, 10.0, b)
	t.expect(far.hp < far.max_hp, "one out of reach bears its own")
	var other := _put(sim, "scapegoat", c + Vector2(0, 1.5))
	t.run(sim, 0.2)
	var before: float = goat.hp
	sim._hurt_squad(other, 50.0, b)
	t.expect(is_equal_approx(other.max_hp - other.hp, 50.0 - p.armor) and goat.hp == before, "two of them never pass a hit on")
	sim._hurt_squad(v, 40.0, b)
	t.expect(v.hp == v.max_hp and (goat.hp < before) != (other.max_hp - other.hp > 50.0), "and only one bears each")
	sim.units.erase(other)
	sim._index()
	goat.hp = 5.0
	t.run(sim, 0.2)
	sim._hurt_squad(v, 40.0, b)
	sim._hurt_squad(v, 10.0, b)
	t.expect(goat.hp <= 0.0 and v.hp == v.max_hp - 10.0, "once it has fallen they bear their own again")
	sim.step()
	t.expect(not sim.units.has(goat) and sim.units.has(v), "and it is gone")
	# A real bite.
	sim = _wave(t)
	goat = _put(sim, "scapegoat", c)
	v = _put(sim, "guard", c + Vector2(1.4, 0))
	b = t.a_bug(sim, c + Vector2(2.5, 0))
	b.stun = 0.2
	b.cd = 0.0
	t.run(sim, 3.0)
	t.expect(goat.hp < goat.max_hp and v.hp == v.max_hp, "zombies bite the guard and the goat suffers")


## How long the floor of the map is from the nest, INF when shut.
static func _way(sim: Squad) -> float:
	return sim.flow_at(sim.nest)


static func _wall(t: SceneTree) -> void:
	var sim: Squad = t.empty()
	var r: Dictionary = sim.rooms[2]
	var c: Vector2 = r.centre
	var spot := Vector2(c.x + 3.0, c.y).floor() + Vector2(0.5, 0.5)
	var cell := Vector2i(spot.floor())
	var u := _put(sim, "keystone", c + Vector2(1.0, 0))
	var g := _put(sim, "guard", spot + Vector2(0.2, 0.1))
	var b: Dictionary = t.a_bug(sim, spot - Vector2(0.3, 0))
	var cells: int = r.cells.size()
	t.expect(sim.cast(u.id, spot) and not sim.units.has(u) and sim.blocks.size() == 1, "a keystone gives itself up for a wall block")
	t.expect(not sim.walkable(cell) and sim.room_at(spot) == -1 and r.cells.size() == cells - 1 and sim.flow_at(spot) == INF, "rock to everyone")
	t.expect(Vector2i(g.pos.floor()) != cell and sim.room_at(g.pos) == 2 and Vector2i(b.pos.floor()) != cell and sim.walkable(Vector2i(b.pos.floor())), "whoever stood there steps aside")
	t.run(sim, 1.0)
	t.expect(Vector2i(g.pos.floor()) != cell and Vector2i(b.pos.floor()) != cell, "and stays out")
	sim.bugs.clear()
	sim.order([g.id], "move", spot + Vector2(3, 0))
	t.run(sim, 4.0)
	t.expect(g.pos.distance_to(spot + Vector2(3, 0)) < 0.6, "units walk round it")
	b = t.a_bug(sim, spot + Vector2(3.5, 0))
	sim.units.clear()
	sim._index()
	var inside := false
	for i in 60 * 8:
		sim.step()
		inside = inside or Vector2i(b.pos.floor()) == cell
	t.expect(not inside and sim.flow_at(b.pos) < sim.flow_at(spot + Vector2(3.5, 0)) - 5.0, "zombies too")
	# Where it may not go.
	u = _put(sim, "keystone", c + Vector2(0, 2.0))
	var no := {"a landing pad": c, "another block": spot, "rock": Vector2(c.x, r.lo.y - 0.5)}
	for what: String in no:
		t.expect(not Kit.can_wall(sim, Vector2i(no[what].floor())), "not on %s" % what)
	t.expect(not sim.cast(u.id, c) and sim.units.has(u), "and a refused click costs nothing")
	t.expect(not Kit.can_wall(sim, Vector2i(sim.nest.floor())) and not Kit.can_wall(sim, Vector2i(sim.hive.floor()) + Vector2i(2, 0)), "nor in the nest's yard or by the crystal")
	var tur := {"id": sim._id(), "kind": "glue", "pos": spot + Vector2(0, 2), "hp": 9.0, "max_hp": 9.0, "cd": 0.0, "life": 9.0, "aim": 0.0, "firing": false}
	sim.turrets.append(tur)
	t.expect(not Kit.can_wall(sim, cell + Vector2i(0, 2)), "nor on a turret")
	sim.turrets.clear()
	# A row right across the hall: the last gap must stay open.
	var h: Rect2i = sim.halls[1]
	var put := 0
	for y in range(h.position.y, h.end.y):
		if Kit.can_wall(sim, Vector2i(h.position.x + 2, y)):
			Kit._wall(sim, u, Vector2i(h.position.x + 2, y))
			put += 1
	t.expect(put == h.size.y - 1 and _way(sim) < INF, "the zombies' way can be narrowed to one tile, never shut (%d of %d)" % [put, h.size.y])
	# A wall in a room: no pocket is cut off, and its floor stays one.
	sim = t.empty()
	u = _put(sim, "keystone", sim.rooms[2].centre)
	var x := int(sim.rooms[2].centre.x) + 4
	put = 0
	for y in range(int(sim.rooms[2].lo.y), int(sim.rooms[2].hi.y)):
		if Kit.can_wall(sim, Vector2i(x, y)):
			Kit._wall(sim, u, Vector2i(x, y))
			put += 1
	t.expect(put == int(sim.rooms[2].hi.y - sim.rooms[2].lo.y) - 1, "nor a room split in two")
	var corner := Vector2i(sim.rooms[1].lo)
	Kit._wall(sim, u, corner + Vector2i(1, 0))
	t.expect(not Kit.can_wall(sim, corner + Vector2i(0, 1)), "nor a corner cut off")
	# The biggest body still gets through the one gap.
	sim.units.clear()
	sim.hive_hp = 1e9
	sim.state = "wave"
	sim._queue = ["basic"]
	sim._spawn_t = 1e6
	for i in 6:
		var big: Dictionary = t.a_bug(sim, Vector2(x + 2.5, sim.rooms[2].centre.y - 3.0 + i), 2400.0)
		big.kind = "hulk" if i % 2 == 0 else "basic"
	t.run(sim, 40.0)
	t.expect(sim.bugs.all(func(q: Dictionary) -> bool: return sim.flow_at(q.pos) < sim.flow_at(Vector2(x - 1.5, sim.rooms[2].centre.y))), "and the biggest zombies squeeze through")


## On the run's own map: blocks stay through a round's reset and for no longer than the run.
static func _run(t: SceneTree) -> void:
	var sim := Squad.new()
	sim.start(6)
	var u := sim._add_unit("keystone", sim.rooms[1].centre, 1, 1)
	var at := Vector2i((sim.rooms[1].centre + Vector2(3, 0)).floor())
	t.expect(sim.cast(u.id, Vector2(at) + Vector2(0.5, 0.5)), "a keystone sets itself on the run's map")
	sim._end_round()
	t.expect(sim.round == 2 and sim.units.is_empty() and sim.blocks.size() == 1 and not sim.walkable(at), "the block outlasts the army that set it")
	var some := 0
	for y in sim.size.y:
		for x in sim.size.x:
			some += int(Kit.can_wall(sim, Vector2i(x, y)))
	t.expect(some > 400, "most of the floor can take one")
	sim.start(6)
	t.expect(sim.blocks.is_empty() and sim.walkable(at), "a new run has a clean floor")


static func _pro(t: SceneTree) -> void:
	var sim := _wave(t)
	var c: Vector2 = sim.rooms[2].centre
	_put(sim, "guard", c + Vector2(1, 1))
	var tank := _put(sim, "howitzer", c + Vector2(-1, 1))
	_put(sim, "duplicator", c)
	t.a_bug(sim, c + Vector2(6, 0)).stun = 1e6
	Pro.new().act(sim)
	t.expect(sim.units.size() == 3 and sim.units[-1].kind == "howitzer", "a scripted player copies its dearest troop")
	_put(sim, "whetstone", c + Vector2(-1, 0))
	Pro.new().act(sim)
	t.expect(sim.units.filter(func(u: Dictionary) -> bool: return D.stats(u.kind).get("from", "") == "howitzer").size() == 1, "and hones one")
	_put(sim, "keystone", sim.rooms[2].mouth + sim.rooms[2].into * 2.0)
	Pro.new().act(sim)
	t.expect(sim.blocks.size() == 1 and tank.hp > 0.0, "and narrows the way in")
