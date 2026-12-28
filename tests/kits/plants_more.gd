extends RefCounted
## Every gimmick of data/squad/packs/plants.more.json. `t` is squad_check.gd: its expect, empty, a_bug and run.

const D := preload("res://sim/squad_defs.gd")
const Squad := preload("res://sim/squad.gd")
const Pro := preload("res://sim/squad_pro.gd")


static func check(t: SceneTree) -> void:
	_menu(t)
	_beds(t)
	_pit(t)
	_gourd(t)
	_glass(t)
	_walks(t)
	_hush(t)
	var back := lend("twinbud", {"ability": {"name": "twine", "aim": false, "reach": 4.0, "into": "bigbloom", "time": 1.4, "cd": 1.0}})
	_twins(t)
	back.call()
	_ember(t)


## Gives a kind something that no unit has now but any may have; what comes back undoes it.
static func lend(kind: String, more: Dictionary) -> Callable:
	var own: Dictionary = D.UNITS[kind]
	D.UNITS[kind] = own.merged({"passive": own.get("passive", {}).merged(more.get("passive", {}))}).merged(more.merged({"passive": own.get("passive", {}).merged(more.get("passive", {}))}, true), true)
	Squad._ticks.clear()
	return func() -> void:
		D.UNITS[kind] = own
		Squad._ticks.clear()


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


static func _live(t: SceneTree, sim: Squad, at: Vector2, kind := "basic", hp := 1e6) -> Dictionary:
	var b: Dictionary = t.a_bug(sim, at, hp)
	b.kind = kind
	b.cd = 0.0
	return b


static func _put(sim: Squad, kind: String, at: Vector2, room := 2) -> Dictionary:
	var u := sim._add_unit(kind, at, 1, room)
	u.pos = at
	u.last = at
	u.order = {"type": "hold", "at": at, "target": -1}
	return u


## Steps until `done` or `seconds` are up; the events of all of it.
static func _until(sim: Squad, seconds: float, done := Callable()) -> Array:
	var seen: Array = []
	for i in int(seconds * Squad.TICK_HZ):
		sim.step()
		seen.append_array(sim.events)
		sim.events.clear()
		if done.is_valid() and done.call():
			break
	return seen


static func _menu(t: SceneTree) -> void:
	for k: String in ["pitcher_pit", "gourd_roller", "glass_bud", "twinbud", "ember_poppy"]:
		t.expect(k in D.basics() and k in D.base_kinds(), "%s can be bought and unlocked" % k)
	t.expect("hush_moss" in D.base_kinds() and not "hush_moss" in D.basics(), "a hush moss flies, so it only comes by roll")
	t.expect(not "bigbloom" in D.base_kinds() and not "bigbloom" in D.basics(), "a bigbloom is neither sold nor unlocked")
	var sim: Squad = t.empty()
	t.expect(not sim.bundles().values().any(func(b: Dictionary) -> bool: return b.units.has("bigbloom")), "nor rolled")


## Rooted troops: moved at will before the round, never in it, and never on top of each other.
static func _beds(t: SceneTree) -> void:
	for kind: String in ["pitcher_pit"]:
		var sim: Squad = t.empty()
		var c: Vector2 = sim.rooms[2].centre
		var all: Array = []
		for i in 5:
			all.append(sim._add_unit(kind, c, 1, 2))
		t.run(sim, 0.1)
		var apart := func() -> bool:
			for i in 5:
				for j in i:
					if all[i].pos.distance_to(all[j].pos) < D.stats(kind).r * 2.0 - 0.01:
						return false
			return all.all(func(u: Dictionary) -> bool: return sim.room_at(u.pos) == 2)
		t.expect(apart.call(), "five %ss come up side by side" % kind)
		var to := c + Vector2(4, 1)
		sim.order(all.map(func(u: Dictionary) -> int: return u.id), "move", to)
		t.run(sim, 0.1)
		t.expect(apart.call() and all.all(func(u: Dictionary) -> bool: return u.pos.x > c.x + 1.0 and u.pos.distance_to(to) < 5.0), "sent off before the round, %ss stand there at once" % kind)
		sim.order([all[0].id], "move", sim.rooms[1].centre)
		t.run(sim, 0.1)
		t.expect(all[0].room == 2 and sim.room_at(all[0].pos) == 2, "but not in another room")
		sim.state = "wave"
		sim._queue = ["basic"]
		sim._spawn_t = 1e6
		var stood: Vector2 = all[1].pos
		sim.order([all[1].id], "move", c)
		t.run(sim, 1.0)
		t.expect(all[1].pos.distance_to(stood) < 0.05 and all[1].order.type == "stop", "in a round it stays, and goes on with its work")


static func _pit(t: SceneTree) -> void:
	var g: Dictionary = D.stats("pitcher_pit").passive.gulp
	var sim := _wave(t)
	var c: Vector2 = sim.rooms[2].centre
	var u := _put(sim, "pitcher_pit", c)
	t.run(sim, 0.1)
	var b := _live(t, sim, c + Vector2(2, 0))
	var left: float = sim.flow_at(u.pos)
	var seen := _until(sim, 6.0, func() -> bool: return b.get("gulped", 0) == 1)
	t.expect(b.get("gulped", 0) == 1 and sim.flow_at(b.pos) > left + g.back * 0.7, "a zombie on a pit comes up well back on its way (%.1f, was %.1f)" % [sim.flow_at(b.pos), left])
	t.expect(sim._open(Vector2i(b.pos.floor()), -1, true), "on open floor")
	t.expect(seen.any(func(e: Dictionary) -> bool: return e.type == "cast" and e.ability == "gulp" and e.bug == b.id), "with an event for the view")
	t.expect(u.bark == u.max_bark, "it did not see the pit to bite it")
	var where: Vector2 = b.pos
	t.run(sim, g.time * 0.5)
	t.expect(b.pos == where, "it needs a moment to climb out")
	_until(sim, 40.0, func() -> bool: return b.gulped >= int(g.most))
	t.expect(b.gulped == int(g.most), "and walks into it again")
	var far: float = sim.flow_at(b.pos)
	_until(sim, 60.0, func() -> bool: return sim.flow_at(b.pos) < left - 3.0)
	t.expect(b.gulped == int(g.most) and sim.flow_at(b.pos) < left - 3.0, "but after %d times it walks over (%.1f from %.1f)" % [int(g.most), sim.flow_at(b.pos), far])
	# One at a time.
	sim = _wave(t)
	u = _put(sim, "pitcher_pit", c)
	t.run(sim, 0.1)
	var pack: Array = []
	for i in 4:
		pack.append(_still(t, sim, c + Vector2(0.1 * i, 0.1)))
	sim._fill_buckets()
	var down := func() -> int: return pack.filter(func(x: Dictionary) -> bool: return x.get("gulped", 0) > 0).size()
	t.run(sim, g.every * 0.5)
	t.expect(down.call() == 1, "it swallows one at a time")
	t.run(sim, g.every)
	t.expect(down.call() == 2, "and the next once its mouth is empty")
	# Who does not fall in.
	for kind: String in ["hulk", "ghoul"]:
		sim = _wave(t)
		u = _put(sim, "pitcher_pit", c)
		t.run(sim, 0.1)
		var x := _still(t, sim, c, kind)
		t.run(sim, 0.5)
		t.expect(not x.has("gulped"), "a %s does not fall in" % kind)
	# Ours walk over it, and it lies under them.
	sim = t.empty()
	u = _put(sim, "pitcher_pit", c)
	t.run(sim, 0.1)
	var at: Vector2 = u.pos
	var guard := _put(sim, "guard", at + Vector2(-3, 0))
	sim.order([guard.id], "move", at + Vector2(3, 0))
	t.run(sim, 6.0 / D.stats("guard").speed + 0.3)
	t.expect(guard.pos.distance_to(at + Vector2(3, 0)) < 0.3 and u.pos == at and sim.under(u), "our troops walk straight over it")
	# From every cell of the way, even by the nest, the way back ends on floor.
	var good := true
	for r in sim.rooms.size():
		for cell: Vector2i in sim.rooms[r].cells:
			if sim.passable(cell):
				var p: Vector2 = Squad.KITS[Squad.KITS.find(load("res://sim/kit_plants_more.gd"))]._back(sim, Vector2(cell) + Vector2(0.5, 0.5), int(g.back), cell.x)
				good = good and sim._open(Vector2i(p.floor()), -1, true)
	t.expect(good, "nobody ever comes up in rock")
	# A real round with nothing else in it ends one way or the other.
	sim = t.empty()
	for r: int in sim.homes():
		_put(sim, "pitcher_pit", sim.rooms[r].centre, r)
	sim.ready()
	sim.hive_hp = 60.0
	for i in D.TICK_HZ * 180:
		sim.step()
		sim.events.clear()
		if sim.state != "wave":
			break
	t.expect(sim.state != "wave", "a round of nothing but pits still ends")


static func _gourd(t: SceneTree) -> void:
	var s := D.stats("gourd_roller")
	var g: Dictionary = s.passive.gourd
	var sim := _wave(t)
	var c: Vector2 = sim.rooms[2].centre
	var u := _put(sim, "gourd_roller", c + Vector2(-5, 0))
	var lone := _still(t, sim, u.pos + Vector2(2.5, 2.5))
	var bunch: Array = []
	for i in 6:
		bunch.append(_still(t, sim, u.pos + Vector2(6.5 + 0.4 * (i % 3), 0.5 * (i / 3))))
	var bat := _still(t, sim, bunch[0].pos + Vector2(0.3, 0), "ghoul")
	sim._fill_buckets()
	var seen := _until(sim, 1.0, func() -> bool: return sim.zones.size() > 0)
	t.expect(sim.zones.size() == 1 and sim.zones[0].kind == "gourd" and seen.any(func(e: Dictionary) -> bool: return e.type == "shoot" and e.id == u.id), "a gourd roller rolls a gourd")
	var z: Dictionary = sim.zones[0]
	t.expect(bunch.any(func(b: Dictionary) -> bool: return b.id == z.target), "at the thickest bunch, not the nearest zombie")
	t.run(sim, 0.5)
	t.expect(z.pos.distance_to(u.pos) > 0.3 * g.speed and bunch[0].hp == 1e6, "it rolls along the floor and hurts nobody on the way")
	seen = _until(sim, 3.0, func() -> bool: return sim.zones.is_empty())
	t.expect(seen.any(func(e: Dictionary) -> bool: return e.type == "boom" and e.kind == "gourd"), "and bursts there")
	t.expect(bunch.all(func(b: Dictionary) -> bool: return is_equal_approx(1e6 - b.hp, s.dmg * D.ALLY_POWER)) and lone.hp == 1e6, "on the whole bunch")
	t.expect(bat.hp == 1e6 and D.hits(s) == "Ground", "but not on a flyer")
	t.run(sim, 1.0 / s.rate - 3.5)
	t.expect(sim.zones.is_empty(), "then it is a while till the next")
	# Told whom to attack, it obeys.
	sim.order([u.id], "attack", lone.pos, lone.id)
	_until(sim, 6.0, func() -> bool: return sim.zones.size() > 0)
	t.expect(sim.zones.size() == 1 and sim.zones[0].target == lone.id, "told to attack one zombie it rolls at that one")
	# Its target swallowed on the way: the gourd still bursts where it was.
	lone.pos = sim.nest
	seen = _until(sim, 4.0, func() -> bool: return sim.zones.is_empty())
	t.expect(sim.zones.is_empty() and seen.any(func(e: Dictionary) -> bool: return e.type == "boom" and e.pos.distance_to(u.pos) < 6.0), "a gourd whose zombie is gone bursts where that stood")


static func _glass(t: SceneTree) -> void:
	var l: Dictionary = D.stats("glass_bud").passive.link
	var sim := _wave(t)
	var c: Vector2 = sim.rooms[2].centre
	var u := _put(sim, "glass_bud", c)
	t.run(sim, 0.5)
	var plain: float = sim.unit_stat(u, "rate")
	t.expect(is_equal_approx(plain, D.stats("glass_bud").rate), "a glass bud alone fires as its card says")
	var more: Array = []
	for i in int(l.max) + 1:
		more.append(_put(sim, "glass_bud", c + Vector2.from_angle(i * 1.2) * 1.7))
		t.run(sim, 0.5)
		t.expect(is_equal_approx(sim.unit_stat(u, "rate"), plain * (1.0 + l.rate * minf(l.max, i + 1))), "%d beside it: %d times the share" % [i + 1, mini(i + 1, int(l.max))])
	t.expect(u.links.size() == int(l.max) + 1, "and it knows whom it is linked to")
	u.boon.rate += 0.5
	for m: Dictionary in more:
		m.hp = 0.0
	t.run(sim, 0.5)
	t.expect(is_equal_approx(sim.unit_stat(u, "rate"), plain * 1.5), "with them gone only what others gave it stays")
	_put(sim, "glass_bud", c + Vector2(l.radius + 0.6, 0))
	_put(sim, "archer", c + Vector2(1, 0))
	t.run(sim, 0.5)
	t.expect(u.links.is_empty(), "one too far off, or another kind, does not count")
	var foe := _still(t, sim, c + Vector2(4, 0))
	t.run(sim, 2.0)
	t.expect(foe.hp < 1e6 and u.pos.distance_to(c) < 0.1, "it shoots from where it stands")


## Those that stood where they were planted go along with the others.
static func _walks(t: SceneTree) -> void:
	for kind: String in ["glass_bud", "heartwood", "gourd_roller"]:
		var sim: Squad = t.empty()
		var c: Vector2 = sim.rooms[2].centre
		var u := _put(sim, kind, c + Vector2(-3, 0))
		sim.order([u.id], "move", c + Vector2(3, 0))
		t.run(sim, 6.0 / D.stats(kind).speed + 0.5)
		t.expect(u.pos.distance_to(c + Vector2(3, 0)) < 0.5, "a %s walks" % kind)


static func _hush(t: SceneTree) -> void:
	var a: Dictionary = D.stats("hush_moss").ability
	var sim := _wave(t)
	var c: Vector2 = sim.rooms[2].centre
	var u := _put(sim, "hush_moss", c + Vector2(-3, 0))
	var guard := _put(sim, "bulwark", c)
	var b := _live(t, sim, c + Vector2(1.1, 0))
	var spit := _live(t, sim, c + Vector2(1.5, 1.5), "slinger")
	t.run(sim, 1.0)
	t.expect(guard.hp < guard.max_hp, "zombies bite the bulwark")
	t.expect(sim.cast(u.id, c + Vector2(1, 0)) and sim.zones.any(func(z: Dictionary) -> bool: return z.kind == "hush"), "a hush moss hangs its web")
	t.run(sim, 1.2)
	var held: float = guard.hp
	t.run(sim, a.time - 1.6)
	t.expect(guard.hp == held, "nobody under it bites or throws")
	t.run(sim, 2.5)
	t.expect(guard.hp < held, "till it is gone")
	t.expect(not sim.zones.any(func(z: Dictionary) -> bool: return z.kind == "hush"), "which it is after its time")
	b.hp = 0.0
	spit.hp = 0.0
	# They still walk.
	sim = _wave(t)
	u = _put(sim, "hush_moss", c + Vector2(-2, 3))
	b = _live(t, sim, c + Vector2(1.5, 0))
	sim.cast(u.id, c)
	var left: float = sim.flow_at(b.pos)
	t.run(sim, 1.5)
	t.expect(b.hush >= sim.tick - 1 and sim.flow_at(b.pos) < left - 1.0, "they walk on under it")
	# A flyer over it bites on.
	sim = _wave(t)
	u = _put(sim, "hush_moss", c + Vector2(-3, 0))
	guard = _put(sim, "archer", c)
	guard.max_hp = 1e5
	guard.hp = 1e5
	sim.cast(u.id, c)
	_live(t, sim, c + Vector2(0.6, 0), "ghoul")
	t.run(sim, 2.0)
	t.expect(guard.hp < 1e5, "a flyer is above it and bites on")
	# The scripted player.
	sim = _wave(t)
	u = _put(sim, "hush_moss", c + Vector2(-3, 0))
	guard = _put(sim, "bulwark", c)
	guard.max_hp = 1e5
	guard.hp = 1e5
	for i in 5:
		_live(t, sim, c + Vector2.from_angle(i * 0.6 - 1.2) * 1.2)
	t.run(sim, 1.0)
	var pro := Pro.new()
	for i in 30:
		pro.act(sim)
		sim.step()
	t.expect(sim.zones.any(func(z: Dictionary) -> bool: return z.kind == "hush" and z.pos.distance_to(c) < 2.0), "a scripted player hangs one over the biters")


static func _twins(t: SceneTree) -> void:
	var a: Dictionary = D.stats("twinbud").ability
	var sim: Squad = t.empty()
	var c: Vector2 = sim.rooms[2].centre
	var u := _put(sim, "twinbud", c)
	t.run(sim, 0.1)
	t.expect(not sim.cast(u.id) and u.ab <= 0.0, "a twinbud alone has nobody to twine with")
	var far := _put(sim, "twinbud", c + Vector2(a.reach + 1.0, 0))
	var next := _put(sim, "twinbud", sim.rooms[1].centre, 1)
	t.expect(not sim.cast(u.id), "nor with one far off or in another room")
	var v := _put(sim, "twinbud", c + Vector2(2, 0))
	u.hp = u.max_hp * 0.5
	sim.events.clear()
	t.expect(sim.cast(u.id), "two near each other twine")
	t.expect(u.kind == "bigbloom" and sim.find(u.id) == u and sim.units.size() == 3 and sim.find(v.id).is_empty() and v not in sim.units, "into one bigbloom, which keeps the caster's place in the player's hand")
	t.expect(u.pos.distance_to(c + Vector2(1, 0)) < 0.1 and sim.events.any(func(e: Dictionary) -> bool: return e.type == "twine" and e.id == u.id), "between the two, with an event for the view")
	t.expect(is_equal_approx(u.hp / u.max_hp, 0.75), "with the health the two had left")
	t.expect(sim.units.has(far) and sim.units.has(next), "and nobody else in it")
	var small := D.stats("twinbud")
	var big := D.stats("bigbloom")
	t.expect(big.hp > 2 * small.hp and big.dmg * big.rate > 2 * small.dmg * small.rate and big.weight == "heavy", "it is much stronger than two twinbuds")
	t.expect(not sim.cast(u.id), "and does not twine again")
	sim.state = "wave"
	sim._queue = ["basic"]
	sim._spawn_t = 1e6
	var foe := _still(t, sim, u.pos + Vector2(-3, 0))
	t.run(sim, a.time * 0.6)
	t.expect(foe.hp == 1e6 and u.size < 1.0, "it does not fight while it grows")
	t.run(sim, a.time + 1.0)
	t.expect(foe.hp < 1e6 and u.size == 1.0 and not u.has("grow"), "then it does")
	# Not with one that is only passing.
	var copy := _put(sim, "twinbud", far.pos + Vector2(0.8, 0))
	copy.expires = 5.0
	t.expect(not sim.cast(far.id), "a copy that will vanish is no twin")
	# All of a selection at once: pairs form, one is left.
	sim = t.empty()
	var ids: Array = []
	for i in 5:
		ids.append(_put(sim, "twinbud", c + Vector2(i * 0.8, 0)).id)
	for id: int in ids:
		sim.cast(id)
	var kinds: Array = sim.units.map(func(x: Dictionary) -> String: return x.kind)
	t.expect(kinds.count("bigbloom") == 2 and kinds.count("twinbud") == 1, "five told to twine make two pairs and one left")


static func _ember(t: SceneTree) -> void:
	var e: Dictionary = D.stats("ember_poppy").passive.ember
	var span: float = D.stats("archer").range
	var sim := _wave(t)
	var c: Vector2 = sim.rooms[2].centre
	var gun := _put(sim, "archer", c)
	var sword := _put(sim, "guard", c + Vector2(0, 1.5))
	var next := _put(sim, "archer", sim.room_point(1, c), 1)
	var at := c + Vector2(span + e.more * 0.6 + 0.9, 0)
	var foe := _still(t, sim, at, "brute", 1e6)
	var weak := _still(t, sim, at + Vector2(0, 1.2), "basic", 1e5)
	t.run(sim, 2.0)
	t.expect(foe.hp == 1e6 and weak.hp == 1e5, "both zombies are out of an archer's reach")
	var u := _put(sim, "ember_poppy", c + Vector2(-0.8, 0))
	var seen := _until(sim, 2.5)
	t.expect(u.ember == foe.id and seen.any(func(x: Dictionary) -> bool: return x.type == "ember" and x.bug == foe.id), "an ember poppy marks the toughest")
	t.expect(foe.hp < 1e6 and gun.pos.distance_to(c) < 0.1, "and the archer hits that one from where it stands")
	t.expect(weak.hp == 1e5, "but not the one beside it")
	t.expect(sword.pos.distance_to(c + Vector2(0, 1.5)) < 0.1 and sim.ember_reach(sword, D.stats("guard"), foe) == 0.0, "a fighter reaches no farther")
	t.expect(sim.ember_reach(next, D.stats("archer"), foe) == 0.0, "nor does a shooter in another room")
	# Somebody close by comes first.
	var near := _still(t, sim, c + Vector2(2, 0))
	t.run(sim, 1.5)
	t.expect(near.hp < 1e6, "a zombie in plain reach is shot first")
	near.hp = 0.0
	# On to the next when it dies.
	foe.hp = 0.0
	t.run(sim, 0.5)
	t.expect(u.ember == weak.id, "it marks the next when the first is dead")
	# Two poppies, two marks.
	var two := _put(sim, "ember_poppy", c + Vector2(-0.8, 1))
	var other := _still(t, sim, at + Vector2(0, -1.2), "basic", 1e5)
	t.run(sim, 0.5)
	t.expect(two.ember == other.id and u.ember == weak.id, "a second poppy marks another one")
	u.hp = 0.0
	two.hp = 0.0
	t.run(sim, 0.3)
	var was: float = weak.hp
	t.run(sim, 1.5)
	t.expect(sim.ember_reach(gun, D.stats("archer"), weak) == 0.0 and weak.hp > was - 40.0, "without a poppy the mark is gone")
	# On open orders too, and told to attack it nobody has to walk up.
	sim = _wave(t)
	gun = _put(sim, "archer", c)
	gun.order = sim._rest(c)
	_put(sim, "ember_poppy", c + Vector2(-0.8, 0))
	foe = _still(t, sim, at, "brute")
	t.run(sim, 2.0)
	t.expect(foe.hp < 1e6 and gun.pos.distance_to(c) < 0.5, "one standing idle shoots it without walking up")
