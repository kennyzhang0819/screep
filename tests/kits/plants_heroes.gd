extends RefCounted
## Every gimmick of data/squad/packs/plants.heroes.json. `t` is squad_check.gd: its expect, empty, a_bug and run.

const D := preload("res://sim/squad_defs.gd")
const Squad := preload("res://sim/squad.gd")
const Pro := preload("res://sim/squad_pro.gd")
const Words := preload("res://view/words.gd")
const More := preload("res://tests/kits/plants_more.gd")


static func check(t: SceneTree) -> void:
	_recall(t)
	_discord(t)
	_discord_kinds(t)
	# Nobody has these two now, but anybody may.
	var back := More.lend("root_smith", {"passive": {"tend": {"more": 1.0}}, "ability": {"name": "build", "turret": "briar", "aim": true, "cd": 1.0, "life": 45.0, "max": 3, "energy": 40}})
	_smith(t)
	_pro(t)
	back.call()
	_court(t)
	_usurp(t)
	_lives(t)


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


static func _live(t: SceneTree, sim: Squad, at: Vector2, kind := "basic", hp := 0.0) -> Dictionary:
	var b: Dictionary = t.a_bug(sim, at, hp if hp > 0.0 else D.BUGS[kind].hp)
	b.kind = kind
	b.cd = 0.0
	return b


static func _recall(t: SceneTree) -> void:
	var sim: Squad = t.empty()
	var a: Dictionary = D.stats("recall_lotus").ability
	var far: Vector2 = sim.rooms[4].centre
	var u := _put(sim, "recall_lotus", sim.rooms[1].centre, 1)
	t.expect(not sim.cast(u.id, far) and u.energy == D.ENERGY.start, "a recall lotus calls nobody from an empty spot, for free")
	var crew: Array = []
	for i in 14:
		crew.append(_put(sim, ["guard", "archer", "rhino", "warden", "bat"][i % 5], far + Vector2.from_angle(i * 2.4) * 0.6 * sqrt(i), 4))
	var sieged := _put(sim, "howitzer", far + Vector2(1, 1), 4)
	sim.set_mode(sieged.id, true)
	t.run(sim, 3.0)
	var tree := _put(sim, "pitcher_pit", far + Vector2(-1, 1), 4)
	var out := _put(sim, "guard", far + Vector2(a.radius + 1.6, 0), 4)
	for v: Dictionary in crew:
		v.pos = far + (v.pos - far).limit_length(a.radius)
	u.energy = D.ENERGY.max
	t.expect(sim.cast(u.id, far) and u.energy <= D.ENERGY.max - a.energy, "it calls from any distance, for energy")
	t.run(sim, a.time * 0.5)
	t.expect(crew.all(func(v: Dictionary) -> bool: return v.room == 4 or v.air), "the petals take a moment to close")
	for i in int(a.time * 0.5 * Squad.TICK_HZ) + 2:
		sim.step()
	t.expect(sim.events.any(func(e: Dictionary) -> bool: return e.type == "recall" and e.from.size() == crew.size()), "then everyone is called at once")
	t.expect(crew.all(func(v: Dictionary) -> bool: return v.room == 1 and sim.room_at(v.pos) == 1 and v.pos.distance_to(u.pos) < 6.0), "every ally in the circle, heroes and flyers too, stands at its side and belongs to its room")
	var apart := true
	for i in crew.size():
		for j in i:
			if crew[i].air == crew[j].air:
				apart = apart and crew[i].pos.distance_to(crew[j].pos) > (sim._radius(crew[i]) + sim._radius(crew[j])) * 0.8
	t.expect(apart, "each on free floor")
	t.expect(sieged.room == 4 and tree.room == 4 and out.room == 4, "the dug-in, the rooted and those outside it stay")
	sim.order([crew[0].id], "move", sim.rooms[1].centre + Vector2(0, 4))
	t.run(sim, 5.0)
	t.expect(crew[0].room == 1 and crew[0].pos.distance_to(sim.rooms[1].centre + Vector2(0, 4)) < 1.2, "and they take orders there")
	# A lotus that falls first calls nobody.
	u.energy = D.ENERGY.max
	u.ab = 0.0
	sim.cast(u.id, out.pos)
	sim._hurt_squad(u, 1e6)
	t.run(sim, a.time + 0.2)
	t.expect(out.room == 4 and not sim.zones.any(func(z: Dictionary) -> bool: return z.kind == "recall"), "a lotus that falls meanwhile calls nobody")
	# A crowd too big for the floor round it still arrives whole.
	sim = t.empty()
	u = _put(sim, "recall_lotus", Vector2(sim.rooms[1].lo) + Vector2(0.9, 0.9), 1)
	for i in 60:
		_put(sim, "archer", far + Vector2.from_angle(i) * 1.5, 4)
	sim.cast(u.id, far)
	t.run(sim, 3.0)
	t.expect(sim.units.size() == 61 and sim.units.all(func(v: Dictionary) -> bool: return v.room == 1 and sim.room_at(v.pos) == 1 and sim.walkable(Vector2i(v.pos.floor()))), "sixty come to a corner and none ends in the rock")


static func _discord(t: SceneTree) -> void:
	var sim := _wave(t)
	var c: Vector2 = sim.rooms[2].centre
	var a: Dictionary = D.stats("discord_lily").ability
	var u := _put(sim, "discord_lily", c + Vector2(-5, 0))
	u.cd = 1e6 # her own shots stay out of it
	var bait := _put(sim, "bulwark", c + Vector2(-0.2, 0))
	bait.cd = 1e6
	bait.max_hp = 1e5
	bait.hp = 1e5
	var mob: Array = []
	for i in 8:
		mob.append(_live(t, sim, c + Vector2(1.3 + i / 4 * 1.1, (i % 4 - 1.5) * 1.1), "basic", 1e4))
	var calm := _live(t, sim, c + Vector2(0, 5.5), "basic", 1e4)
	calm.stun = 1e6
	t.expect(sim.cast(u.id, c + Vector2(1.6, 0)) and u.energy < D.ENERGY.start, "a discord lily throws her cloud, for energy")
	t.run(sim, 0.1)
	bait.hp = 1e5
	t.run(sim, a.time - 0.3)
	t.expect(mob.all(func(b: Dictionary) -> bool: return b.has("mad")) and bait.hp == 1e5 and calm.hp == 1e4, "zombies in it leave your troops alone")
	var lost := 0.0
	for b: Dictionary in mob:
		lost += 1e4 - b.hp
	var most: float = 8 * D.BUGS.basic.dmg * a.more * D.BUGS.basic.rate * a.time
	t.expect(lost > most * 0.5 and lost <= most * 1.2, "and bite each other with their own damage (%.0f of %.0f)" % [lost, most])
	t.run(sim, 3.0)
	t.expect(sim.bugs.all(func(b: Dictionary) -> bool: return not b.has("mad") and not b.has("spell")) and bait.hp < 1e5, "when it is over they go for your troops again")
	# Alone, there is nobody to bite.
	sim = _wave(t)
	u = _put(sim, "discord_lily", c + Vector2(-5, 0))
	u.cd = 1e6
	var b := _live(t, sim, c)
	sim.cast(u.id, c)
	t.run(sim, 0.1)
	var at: Vector2 = b.pos
	t.run(sim, a.time - 0.3)
	t.expect(b.pos.distance_to(at) < 0.2 and b.hp == b.max_hp and not b.biting, "one alone only stands there, lost")
	t.run(sim, 1.5)
	t.expect(b.pos.distance_to(at) > 0.5, "then walks on")
	# Kills count, and with the horde gone the round ends.
	sim = t.empty()
	u = _put(sim, "discord_lily", c + Vector2(-6, 0))
	sim.ready()
	sim._queue.clear()
	for i in 6:
		_live(t, sim, c + Vector2(i % 3, i / 3), "basic", 30.0)
	var before := sim.kills
	sim.cast(u.id, c + Vector2(1, 0.5))
	t.run(sim, a.time)
	t.expect(sim.kills - before >= 5, "they kill each other")
	t.run(sim, 40.0)
	t.expect(sim.state != "wave" or sim.bugs.is_empty(), "and the round still ends")


## The odd ones: one that bursts, one that spits, one in the air, one that smashes.
static func _discord_kinds(t: SceneTree) -> void:
	for kind: String in D.run_bugs():
		var sim := _wave(t)
		var c: Vector2 = sim.rooms[2].centre
		var u := _put(sim, "discord_lily", c + Vector2(-6, 0))
		u.cd = 1e6
		var guard := _put(sim, "guard", c + Vector2(-1.2, 0))
		guard.cd = 1e6
		var b := _live(t, sim, c, kind, 1e5)
		var prey := _live(t, sim, c + Vector2(1.9, 0), "brute", 1e5)
		var fly := _live(t, sim, c + Vector2(0, 1.6), "ghoul", 1e5)
		fly.stun = 1e6
		prey.stun = 1e6
		sim.cast(u.id, c)
		t.run(sim, 5.0)
		var air: bool = D.BUGS[kind].get("air", false) or D.BUGS[kind].has("hooks")
		t.expect(prey.hp < 1e5 or air and fly.hp < 1e5, "a maddened %s harms its own" % kind)
		t.expect(guard.hp == guard.max_hp, "and not your guard")
		t.expect(air or kind in ["bloater", "hulk"] or fly.hp == 1e5, "a %s on the ground cannot reach a flyer" % kind)
		t.expect((b.hp <= 0.0) == (kind == "bloater"), "only a bloater dies of it")


static func _smith(t: SceneTree) -> void:
	var sim: Squad = t.empty()
	var c: Vector2 = sim.rooms[2].centre
	var a: Dictionary = D.stats("root_smith").ability
	var more: float = D.stats("root_smith").passive.tend.more
	var u := _put(sim, "root_smith", c)
	for i in int(a.max) + 2:
		u.energy = D.ENERGY.max
		u.ab = 0.0
		sim.cast(u.id, c + Vector2(i * 1.5 - 3, 2))
	t.expect(sim.turrets.size() == int(a.max) and sim.turrets.all(func(g: Dictionary) -> bool: return g.kind == "briar"), "a root smith grows briar turrets, so many at a time")
	var chem := _put(sim, "astronaut", c + Vector2(-3, 0))
	sim.cast(chem.id, c + Vector2(-3, -2))
	var other := _put(sim, "astronaut", sim.rooms[3].centre, 3)
	sim.cast(other.id, sim.rooms[3].centre + Vector2(0, 2))
	t.run(sim, 0.1)
	var here: Array = sim.turrets.filter(func(g: Dictionary) -> bool: return g.room == 2)
	t.expect(here.size() == int(a.max) + 1 and here.all(func(g: Dictionary) -> bool: return g.haste == more) and sim.turrets[-1].get("haste", 0.0) == 0.0, "every turret in his room is tended, whoever built it, and none elsewhere")
	# Twice the shots.
	var counts: Array = []
	for with: bool in [false, true]:
		var s := _wave(t)
		if with:
			_put(s, "root_smith", c + Vector2(-7, 5))
		for kind: String in ["briar", "flame"]:
			s.turrets.append({"id": s._id(), "kind": kind, "pos": c + Vector2(0.5, 0.5), "hp": 1e6, "max_hp": 1e6, "cd": 0.0, "life": 1e6, "aim": 0.0, "firing": false, "beam": Vector2.ZERO, "room": 2, "plinth": false, "power": 1.0})
			var b := _live(t, s, c + Vector2(2, 0), "basic", 1e6)
			b.stun = 1e6
			t.run(s, 1.0)
			var from: float = b.hp
			t.run(s, 10.0)
			counts.append(from - b.hp)
			s.turrets.clear()
			s.bugs.clear()
			s._index()
	t.expect(absf(counts[2] / counts[0] - 1.0 - more) < 0.12, "they fire twice as fast (%.2f times)" % (counts[2] / counts[0]))
	t.expect(absf(counts[3] / counts[1] - 1.0 - more) < 0.05, "a flame turret burns twice as hot")
	# Two smiths are no better than one, and the care ends with the last.
	var two := _put(sim, "root_smith", c + Vector2(3, 0))
	t.run(sim, 0.3)
	t.expect(here[0].haste == more, "two smiths do not add up")
	sim._hurt_squad(u, 1e6)
	t.run(sim, 0.5)
	t.expect(here.all(func(g: Dictionary) -> bool: return g.haste == more), "one is enough")
	two.pos = sim.rooms[3].centre
	two.last = two.pos
	two.room = 3
	t.run(sim, 0.5)
	t.expect(here.all(func(g: Dictionary) -> bool: return g.haste == 0.0) and sim.turrets[-1].haste == more, "his care goes with him when he leaves")
	sim._hurt_squad(two, 1e6)
	t.run(sim, 0.5)
	t.expect(sim.turrets.all(func(g: Dictionary) -> bool: return g.haste == 0.0) and not sim.zones.any(func(z: Dictionary) -> bool: return z.kind == "tend"), "and ends when he falls")
	t.expect("briar turret" in Words.ability(a, "root_smith") and not "{" in Words.fill(Words.TURRET.briar, {"turret": "briar"}), "his turret has its words")


static func _court(t: SceneTree) -> void:
	var sim := _wave(t)
	var c: Vector2 = sim.rooms[2].centre
	var p := {"radius": 5.0, "step": 0.1, "max": 12}
	var back := More.lend("blight_lord", {"passive": {"court": p}})
	var u := _put(sim, "blight_lord", c)
	t.run(sim, 0.5)
	var alone := sim.unit_stat(u, "dmg")
	t.expect(u.court == 0, "a blight lord alone has no court")
	var men: Array = []
	for i in 5:
		men.append(_put(sim, "archer", c + Vector2(-2, i - 2.0)))
	_put(sim, "archer", c + Vector2(p.radius + 1.5, 0))
	t.run(sim, 0.5)
	t.expect(u.court == 5 and is_equal_approx(sim.unit_stat(u, "dmg"), alone * (1.0 + 5 * p.step)), "each ally near him makes him stronger")
	for i in 14:
		_put(sim, "archer", c + Vector2(-3 - i / 7, (i % 7 - 3) * 0.6))
	t.run(sim, 0.5)
	t.expect(u.court == int(p.max) and is_equal_approx(u.boon.dmg, p.max * p.step), "up to a full court")
	u.boon.dmg += 0.3 # another kit's gift
	sim.units = [u]
	sim._index()
	t.run(sim, 0.5)
	t.expect(u.court == 0 and absf(u.boon.dmg - 0.3) < 0.001, "and it goes as they do, whatever else he was given")
	back.call()


static func _usurp(t: SceneTree) -> void:
	var sim := _wave(t)
	var c: Vector2 = sim.rooms[2].centre
	var p: Dictionary = D.stats("blight_lord").passive.usurp
	var u := _put(sim, "blight_lord", c)
	var near := _put(sim, "guard", c + Vector2(3, 0))
	var far := _put(sim, "guard", c + Vector2(-5, 0))
	var young := _put(sim, "mothling", c + Vector2(1.2, 0))
	young.expires = 100.0
	var away := _put(sim, "guard", sim.rooms[3].centre, 3)
	var peer := _put(sim, "blight_lord", c + Vector2(0, 2))
	sim._hurt_squad(u, 1e6)
	sim.step()
	t.expect(sim.units.has(u) and is_equal_approx(u.hp, u.max_hp * p.hp) and not sim.units.has(near), "he takes the life of the nearest ally instead of dying")
	t.expect(sim.units.has(young) and sim.units.has(far) and sim.units.has(peer), "nobody else's, and never a borrowed one while there is a real one")
	t.expect(sim.events.any(func(e: Dictionary) -> bool: return e.type == "usurp" and e.prey == "guard"), "and it shows")
	sim._hurt_squad(u, 1e6)
	sim.step()
	t.expect(not sim.units.has(u) and sim.units.has(far), "struck down again at once he stays down")
	for left: Dictionary in [far, young]:
		t.run(sim, p.every + 0.1)
		sim._hurt_squad(peer, 1e6)
		sim.step()
		t.expect(sim.units.has(peer) and not sim.units.has(left), "a moment later he can take another, the borrowed ones last")
	t.run(sim, p.every + 0.1)
	sim._hurt_squad(peer, 1e6)
	sim.step()
	t.expect(not sim.units.has(peer) and sim.units == [away], "with nobody left in his room he dies")
	# A full transport drops its passengers before it goes.
	sim = _wave(t)
	u = _put(sim, "blight_lord", c)
	var gate := _put(sim, "seed_gate", c + Vector2(2, 0))
	var rider := _put(sim, "thornblade", c + Vector2(2, 1))
	sim.units.erase(rider)
	gate.cargo.append(rider)
	sim._hurt_squad(u, 1e6)
	sim.step()
	t.expect(sim.units.has(u) and sim.units.has(rider) and not sim.units.has(gate), "a transport he takes drops its riders")


## He lives on so many lives and no more, however many allies are left.
static func _lives(t: SceneTree) -> void:
	var sim := _wave(t)
	var c: Vector2 = sim.rooms[2].centre
	var p: Dictionary = D.stats("blight_lord").passive.usurp
	var u := _put(sim, "blight_lord", c)
	for i in int(p.most) + 3:
		_put(sim, "guard", c + Vector2.from_angle(i) * 2.0)
	var taken := 0
	for i in int(p.most) + 3:
		t.run(sim, p.every + 0.1)
		if sim.units.has(u):
			sim._hurt_squad(u, 1e6)
			sim.step()
			taken += int(sim.units.has(u))
	t.expect(taken == int(p.most) and not sim.units.has(u) and sim.units.size() == 3, "a blight lord takes %d lives and dies the next time (%d)" % [p.most, taken])


## The scripted player puts these to use.
static func _pro(t: SceneTree) -> void:
	for kind: String in ["recall_lotus", "discord_lily", "root_smith"]:
		var sim := _wave(t)
		var u := _put(sim, kind, sim.rooms[2].centre)
		for i in 5:
			_put(sim, "guard", sim.rooms[0].centre + Vector2(i - 2.0, 0), 0)
		for i in 12:
			var b := _live(t, sim, u.pos + Vector2(3.5 + i / 4, i % 4 - 1.5), "basic", 500.0)
			b.stun = 1e6
		var used := false
		var pro := Pro.new()
		for i in 60:
			pro.act(sim)
			sim.step()
			used = used or sim.events.any(func(e: Dictionary) -> bool: return e.type == "cast" and e.id == u.id)
			sim.events.clear()
		t.expect(used, "the scripted player uses a %s" % D.stats(kind).name)
