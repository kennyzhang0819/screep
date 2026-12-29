extends RefCounted
## Every gimmick of data/squad/packs/humans.more.json. `t` is squad_check.gd: its expect, empty, a_bug and run.

const D := preload("res://sim/squad_defs.gd")
const Squad := preload("res://sim/squad.gd")
const Words := preload("res://view/words.gd")


static func check(t: SceneTree) -> void:
	_conscripts(t)
	_board(t)
	_riders(t)
	_wreck(t)
	_prowler(t)
	_pot(t)
	_pot_and_healers(t)
	_herald(t)
	_balloon(t)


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


## A bus on Hold in the middle of room 2 with these aboard.
static func _bus(sim: Squad, crew: Array) -> Dictionary:
	var h := _put(sim, "battle_bus", sim.rooms[2].centre)
	for kind: String in crew:
		var u := _put(sim, kind, h.pos + Vector2(0, 1))
		sim.units.erase(u)
		sim._ids.erase(u.id)
		h.cargo.append(u)
	return h


static func _conscripts(t: SceneTree) -> void:
	var sim: Squad = t.fresh()
	sim.units.clear()
	sim.menu = ["conscript"]
	sim.chips = D.price("conscript")
	t.expect(sim.buy("conscript") and sim.units.size() == int(D.stats("conscript").brood) * sim.homes().size(), "one buy of conscripts gives each room several")
	t.expect(D.SHOP.conscript < D.SHOP.archer * 0.5 * D.stats("conscript").brood and D.stats("conscript").hp < D.stats("archer").hp and D.stats("conscript").dmg < D.stats("archer").dmg, "each weaker than an archer, and cheap")
	sim = _wave(t)
	var c: Vector2 = sim.rooms[2].centre
	_put(sim, "conscript", c)
	var b := _still(t, sim, c + Vector2(4, 0))
	t.run(sim, 3.0)
	t.expect(b.hp < 1e6, "a conscript shoots")
	t.expect(D.BUNDLES["Draft Day"].units == {"conscript": 10, "herald": 1}, "ten are drafted with a herald")


static func _board(t: SceneTree) -> void:
	t.expect("battle_bus" in D.basics(), "a bus stays in its room, so it is for sale")
	var sim: Squad = t.empty()
	var c: Vector2 = sim.rooms[2].centre
	var h := sim._add_unit("battle_bus", c, 1, 2)
	h.pos = c
	var crew: Array = []
	for i in 5:
		crew.append(sim._add_unit("archer", c + Vector2(-3.0 + i * 0.7, 2.5), 1, 2))
	var heavy := sim._add_unit("sapper", c + Vector2(3, 2), 1, 2)
	var hero := sim._add_unit("sage", c + Vector2(3, -2), 1, 2)
	var far := sim._add_unit("archer", sim.rooms[1].centre, 1, 1)
	t.expect(not sim.can_board(heavy, h) and not sim.can_board(hero, h) and not sim.can_board(h, h), "no heavy ones, heroes or other buses ride")
	t.expect(not sim.can_board(far, h), "nor anybody in another room, for it cannot go there")
	sim.order(crew.map(func(u: Dictionary) -> int: return u.id), "board", h.pos, h.id)
	t.run(sim, 4.0)
	t.expect(h.cargo.size() == 4 and sim.units.has(crew.filter(func(u: Dictionary) -> bool: return not h.cargo.has(u))[0]), "four archers get on and the fifth finds it full")
	sim.order([far.id], "board", h.pos, h.id)
	t.run(sim, 0.5)
	t.expect(far.order.type == "stop" and far.room == 1, "an order to board from another room is dropped")
	sim.order([h.id], "move", sim.rooms[1].centre)
	t.run(sim, 12.0)
	t.expect(h.room == 2 and sim.room_at(h.pos) == 2, "a bus cannot leave its room")
	var to := c + Vector2(-3, -2)
	sim.order([h.id], "move", to)
	t.run(sim, 8.0)
	t.expect(h.pos.distance_to(to) < 1.0 and h.cargo.all(func(p: Dictionary) -> bool: return p.pos.distance_to(h.pos) < 1.4), "it drives about with its riders on it (%s)" % h.pos.distance_to(to))
	var riders: Array = h.cargo.duplicate()
	t.expect(sim.unload(h.id) and h.cargo.is_empty(), "R lets them off")
	t.expect(riders.all(func(p: Dictionary) -> bool: return sim.units.has(p) and p.room == 2 and sim.room_at(p.pos) == 2 and p.pos.distance_to(h.pos) > D.stats("battle_bus").r), "beside it, not under it")
	t.run(sim, 1.0)
	sim.order([h.id], "load", riders[0].pos, riders[0].id)
	t.run(sim, 5.0)
	t.expect(h.cargo == [riders[0]], "and it drives to a troop to pick it up")
	var wolf := sim._add_unit("wolf", h.pos + Vector2(1, 1), 1, 2)
	t.expect(not sim.can_board(wolf, h), "beasts do not ride")


static func _riders(t: SceneTree) -> void:
	var sim := _wave(t)
	var h := _bus(sim, ["archer", "conscript"])
	var s: Dictionary = D.stats("archer")
	var edge: float = D.stats("battle_bus").r + s.range + D.BUGS.basic.r
	var b := _still(t, sim, h.pos + Vector2(edge - 0.2, 0))
	var shots := 0
	for i in 5 * D.TICK_HZ:
		sim.step()
		shots += sim.events.filter(func(e: Dictionary) -> bool: return e.type == "shoot" and e.kind == "archer").size()
		sim.events.clear()
	t.expect(b.hp < 1e6 and absf(shots - 5.0 * s.rate) <= 2.0, "riders shoot at their own pace, their reach measured from the side of the bus (%d shots)" % shots)
	sim.bugs.clear()
	b = _still(t, sim, h.pos + Vector2(edge + 0.4, 0))
	t.run(sim, 2.0)
	t.expect(b.hp == 1e6, "and no farther")
	# Everything near bites the bus and nobody on it.
	sim.bugs.clear()
	for i in 8:
		var z: Dictionary = t.a_bug(sim, h.pos + Vector2.from_angle(i * TAU / 8.0) * 1.8)
		z.cd = 0.0
	t.run(sim, 4.0)
	t.expect(h.hp < h.max_hp and h.cargo.all(func(p: Dictionary) -> bool: return p.hp == p.max_hp), "nothing bites them")
	# Blades reach what stands beside the bus, healers heal over the side, fire burns from the deck.
	sim = _wave(t)
	h = _bus(sim, ["guard", "flamer", "medic", "prowler"])
	var hurt := _put(sim, "archer", h.pos + Vector2(0, -2.5))
	hurt.hp = 20.0
	b = _still(t, sim, h.pos + Vector2(1.5, 0))
	var kinds := {}
	for i in 120:
		sim.step()
		for e: Dictionary in sim.events:
			kinds[[e.type, e.get("kind", "")]] = true
		sim.events.clear()
	t.expect(kinds.has(["strike", "guard"]) and h.cargo[1].firing and hurt.hp > 20.0, "every kind of fighter does its part aboard")
	var fast := _bus(sim, ["archer"])
	var slow: float = sim.unit_stat(fast.cargo[0], "rate")
	_put(sim, "herald", fast.pos + Vector2(0, 2))
	t.run(sim, 0.1)
	t.expect(sim.unit_stat(fast.cargo[0], "rate") > slow, "a herald's flag speeds riders up as well")


static func _wreck(t: SceneTree) -> void:
	var sim := _wave(t)
	var h := _bus(sim, ["archer", "conscript", "cook", "herald"])
	var riders: Array = h.cargo.duplicate()
	_still(t, sim, h.pos + Vector2(1.2, 0))
	sim._hurt_squad(h, 1e9)
	t.run(sim, 0.1)
	t.expect(not sim.units.has(h) and riders.all(func(p: Dictionary) -> bool: return sim.units.has(p) and p.hp > 0.0 and sim.room_at(p.pos) == 2), "a bus that falls lets its riders climb out")
	t.run(sim, 2.0)
	sim.order(riders.map(func(p: Dictionary) -> int: return p.id), "move", sim.rooms[2].centre + Vector2(-5, 0))
	t.run(sim, 6.0)
	t.expect(riders.all(func(p: Dictionary) -> bool: return p.pos.x < sim.rooms[2].centre.x - 2.0), "and they walk away from it")


static func _prowler(t: SceneTree) -> void:
	var sim := _wave(t)
	var c: Vector2 = sim.rooms[2].centre
	var u := _put(sim, "prowler", c)
	var j: Dictionary = D.stats("prowler").passive.jolt
	var near := _still(t, sim, c + Vector2(1.2, 0))
	var other := _still(t, sim, c + Vector2(0, -1.4))
	var far := _still(t, sim, c + Vector2(j.radius + 1.5, 0))
	var bat := _still(t, sim, c + Vector2(0, 1.0), "ghoul")
	u.cd = 1e6
	sim._hurt_squad(u, 10.0, near)
	var dealt: float = 1e6 - near.hp
	t.expect(absf(dealt - j.dmg * D.ALLY_POWER) < 0.01 and other.hp == near.hp and far.hp == 1e6 and bat.hp == 1e6, "a bite on a prowler shocks every ground zombie round it (%s)" % dealt)
	t.expect(sim.events.filter(func(e: Dictionary) -> bool: return e.type == "jolt").size() == 1 and u.hp < u.max_hp, "the bite still hurts")
	sim._hurt_squad(u, 10.0, other)
	t.expect(is_equal_approx(1e6 - near.hp, dealt), "a second bite at once finds it still charging")
	t.run(sim, j.every + 0.05)
	sim._hurt_squad(u, 10.0, near)
	t.expect(is_equal_approx(1e6 - near.hp, dealt * 2.0), "but a later one shocks again")
	t.run(sim, 1.0)
	sim._hurt_squad(u, 10.0)
	t.expect(is_equal_approx(1e6 - near.hp, dealt * 3.0), "so does a blast with nobody behind it")
	# In a real fight, with a mob that bites.
	sim = _wave(t)
	u = _put(sim, "prowler", c)
	for i in 6:
		var b: Dictionary = t.a_bug(sim, c + Vector2.from_angle(i) * 1.2, 40.0)
		b.cd = 0.0
	t.run(sim, 4.0)
	t.expect(sim.bugs.size() <= 1, "six weak zombies die round it (%d left)" % sim.bugs.size())


static func _pot(t: SceneTree) -> void:
	var sim: Squad = t.empty()
	var c: Vector2 = sim.rooms[2].centre
	var u := _put(sim, "cook", c)
	var s: Dictionary = D.TURRETS.stew
	var spot := c + Vector2(0, 2)
	t.expect(sim.cast(u.id, spot) and sim.turrets.size() == 1 and sim.turrets[0].kind == "stew", "before the round a cook puts a pot on")
	var pot: Dictionary = sim.turrets[0]
	t.expect(sim.cast(u.id, spot + Vector2(1, 0)) and sim.turrets.size() == 1, "and can move it")
	pot = sim.turrets[0]
	var crowd: Array = []
	for i in 4:
		var g := _put(sim, "guard", pot.pos + Vector2.from_angle(i * 1.5) * 1.5)
		g.hp = 100.0
		crowd.append(g)
	var away := _put(sim, "guard", pot.pos + Vector2(-s.range - 0.6, 0))
	away.hp = 100.0
	var before: float = pot.life
	t.run(sim, 3.0)
	t.expect(crowd.all(func(g: Dictionary) -> bool: return absf(g.hp - 100.0 - s.heal * 3.0) <= s.heal * 0.35), "it heals all of them, slowly, already before the round (%s)" % crowd[0].hp)
	t.expect(away.hp == 100.0 and pot.life == before, "not those out of reach, and it does not age yet")
	crowd[0].hp = crowd[0].max_hp - 0.1
	t.run(sim, 1.0)
	t.expect(crowd[0].hp == crowd[0].max_hp, "never past full health")
	sim.state = "wave"
	sim._queue = ["basic"]
	sim._spawn_t = 1e6
	var b := _still(t, sim, pot.pos + Vector2(1.5, 1.5))
	u.cd = 1e6
	for g: Dictionary in sim.units:
		g.cd = 1e6
	t.run(sim, 2.0)
	t.expect(b.hp == 1e6, "a pot does no harm")
	sim.bugs.clear()
	var a: Dictionary = D.stats("cook").ability
	t.run(sim, pot.life + 0.1)
	t.expect(sim.turrets.is_empty(), "in a wave it boils dry")
	var at: Vector2 = pot.pos
	t.run(sim, u.ab + 0.5)
	t.expect(sim.turrets.size() == 1 and sim.turrets[0].pos.distance_to(at) < 1.0, "and the cook puts it on again in the same place")
	t.expect(Words.ability_name("build", "cook") != Words.ability_name("build", "chemist") and not "turret" in Words.ability(a, "cook"), "its words speak of a pot")


static func _pot_and_healers(t: SceneTree) -> void:
	var sim := _wave(t)
	var c: Vector2 = sim.rooms[2].centre
	var u := _put(sim, "cook", c + Vector2(0, 2))
	sim.cast(u.id, c)
	var two := _put(sim, "cook", c + Vector2(0, -2))
	sim.cast(two.id, c + Vector2(2, 0))
	var g := _put(sim, "guard", c + Vector2(1, 1))
	g.max_hp = 1e5
	g.hp = 100.0
	t.run(sim, 2.0)
	var heal: float = D.TURRETS.stew.heal
	t.expect(sim.turrets.size() == 2 and absf(g.hp - 100.0 - heal * 2.0) <= heal * 0.35, "two pots do not add up (%s)" % (g.hp - 100.0))
	var m := _put(sim, "medic", c + Vector2(2, 2))
	m.energy = 0.0
	t.run(sim, 0.5)
	m.energy = 0.0
	var was: float = g.hp
	t.run(sim, 2.0)
	t.expect(absf(g.hp - was - sim.unit_stat(m, "dmg") * 2.0 * (1.0 + D.stats("medic").passive.rushes.more * (1.0 - was / g.max_hp))) < 1.0, "a medic takes over from the pot, and only one of them heals (%s)" % (g.hp - was))


static func _herald(t: SceneTree) -> void:
	var sim := _wave(t)
	var c: Vector2 = sim.rooms[2].centre
	var a: Dictionary = D.stats("herald").passive.aura
	var near := _put(sim, "archer", c + Vector2(0, 1))
	var far := _put(sim, "archer", c + Vector2(a.radius + 1.0, 0))
	var h := _put(sim, "herald", c)
	_put(sim, "herald", c + Vector2(0, -1))
	t.run(sim, 0.1)
	var plain: float = D.stats("archer").rate
	t.expect(is_equal_approx(sim.unit_stat(near, "rate"), plain * (1.0 + a.rate)) and is_equal_approx(sim.unit_stat(far, "rate"), plain), "allies near a herald attack faster, once however many flags there are")
	sim._hurt_squad(h, 1e9)
	sim._hurt_squad(sim.units[-1], 1e9)
	t.run(sim, 0.1)
	t.expect(is_equal_approx(sim.unit_stat(near, "rate"), plain), "and slow down when the flags fall")


static func _balloon(t: SceneTree) -> void:
	var sim := _wave(t)
	var c: Vector2 = sim.rooms[2].centre
	var m: Dictionary = D.stats("science_balloon").passive.mantle
	var u := _put(sim, "science_balloon", c)
	t.expect(u.air and D.hits(D.stats("science_balloon")) == "Nothing", "a science balloon flies unarmed")
	var worst := _put(sim, "guard", c + Vector2(2, 0))
	var other := _put(sim, "guard", c + Vector2(-2, 0))
	var far := _put(sim, "guard", c + Vector2(m.radius + 0.5, 0))
	t.run(sim, 2.0)
	t.expect([worst, other, far].all(func(g: Dictionary) -> bool: return g.ward_t <= 0.0), "it saves its shield while nobody is hurt")
	worst.hp = 50.0
	other.hp = 200.0
	far.hp = 5.0
	t.run(sim, 0.2)
	t.expect(worst.ward == m.soak and worst.ward_t > m.time - 0.3 and other.ward_t <= 0.0 and far.ward_t <= 0.0, "then the most hurt ally in reach gets it at once")
	sim._hurt_squad(worst, 30.0)
	t.expect(worst.hp == 50.0 and worst.ward < m.soak, "and it soaks bites")
	t.run(sim, m.every - 0.5)
	t.expect(other.ward_t <= 0.0, "not another one before its time")
	t.run(sim, 0.6)
	t.expect(other.ward == m.soak and other.ward_t > 0.0, "the next goes to the next most hurt, for the first still has his")
	sim.units.erase(worst)
	sim.units.erase(other)
	u.hp = 10.0
	t.run(sim, m.every + 0.5)
	t.expect(u.ward_t <= 0.0, "it never shields itself")
