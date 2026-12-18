extends SceneTree
## Squad defense: rules in the sim, then RTS controls through the real view.
## godot --headless --path . -s tests/squad_check.gd            (quick, under a minute)
## godot --headless --path . -s tests/squad_check.gd -- full    (adds a whole scripted run, ~20 min)

const Squad := preload("res://sim/squad.gd")
const D := preload("res://sim/squad_defs.gd")
const Bot := preload("res://sim/squad_bot.gd")
const View := preload("res://view/squad_view.gd")
const Fluent := preload("res://view/fluent.gd")

var failures := 0
var map: Dictionary


func _initialize() -> void:
	map = JSON.parse_string(FileAccess.get_file_as_string("res://data/squad/hive.json"))
	check_map()
	check_orders()
	check_fighting()
	check_micro()
	check_hive()
	check_gacha()
	check_abilities()
	check_turrets()
	check_packs()
	check_paths()
	check_modes()
	check_passives()
	check_runs()
	await check_controls()
	print("squad check %s" % ("ok" if failures == 0 else "FAILED (%d)" % failures))
	quit(1 if failures else 0)


func expect(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", what)


func fresh(game_seed := 1) -> Squad:
	var sim := Squad.new()
	sim.load_map(map, game_seed)
	return sim


## A sim with no starting squad and no bugs coming yet.
func empty() -> Squad:
	var sim := fresh()
	sim.units.clear()
	sim.events.clear()
	return sim


func run(sim: Squad, seconds: float) -> void:
	for i in int(seconds * Squad.TICK_HZ):
		sim.step()
		sim.events.clear()


func check_map() -> void:
	var sim := fresh()
	expect(sim.flow_at(sim.nest) < INF, "the nest is connected to the hive")
	expect(sim.rooms.size() >= 3, "the lane runs through a chain of rooms")
	var same := true
	for r: Dictionary in sim.rooms:
		same = same and r.cells.size() == sim.rooms[0].cells.size() and (r.hi - r.lo) == (sim.rooms[0].hi - sim.rooms[0].lo)
	expect(same, "every room is the same size")
	var on_lane := true
	for r: Dictionary in sim.rooms:
		on_lane = on_lane and sim.flow_at(r.centre) < INF
	expect(on_lane, "bugs walk through every room")
	expect(sim.units.size() == D.START_SQUAD.size() * sim.rooms.size(), "each room starts with the same squad")
	expect(sim.coins == D.START_COINS and sim.chips == D.CHIPS_PER_ROUND[0], "a run starts with coins and the first round's chips")


func check_orders() -> void:
	var sim := empty()
	var r: Dictionary = sim.rooms[1]
	var u := sim._add_unit("archer", r.lo + Vector2(1.5, 1.5))
	var goal: Vector2 = r.hi - Vector2(1.5, 1.5)
	sim.order([u.id], "move", goal)
	run(sim, 10.0)
	expect(u.pos.distance_to(goal) < 0.6, "a move order walks a unit across its room")
	sim.order([u.id], "move", sim.rooms[3].centre)
	run(sim, 15.0)
	expect(sim.room_at(u.pos) == 1, "a unit cannot leave its room")
	sim.order([u.id], "hold")
	var at: Vector2 = u.pos
	run(sim, 1.0)
	expect(u.pos.distance_to(at) < 0.2, "hold keeps a unit still")
	var d := sim._add_unit("dragon", sim.rooms[0].centre)
	sim.order([d.id], "move", sim.rooms[2].centre)
	run(sim, 20.0)
	expect(sim.room_at(d.pos) == 2, "a flyer can cross between rooms")


func check_micro() -> void:
	# Hold: allies walking through cannot shove a unit that holds.
	var sim := empty()
	var c: Vector2 = sim.rooms[0].centre
	var holder := sim._add_unit("guard", c)
	c = holder.pos
	sim.order([holder.id], "hold")
	var walker := sim._add_unit("guard", c + Vector2(-3, 0))
	sim.order([walker.id], "move", c + Vector2(3, 0))
	run(sim, 4.0)
	expect(holder.pos.distance_to(c) < 0.05, "a unit on hold is not pushed by allies")
	expect(walker.pos.distance_to(c + Vector2(3, 0)) < 0.8, "a moving unit walks around a holder")
	# A unit at the front walks to the back through idle allies, who make way.
	var crowd := empty()
	var mid: Vector2 = crowd.rooms[1].centre
	for i in 9:
		crowd._add_unit("guard", mid + Vector2(i % 3 - 1, i / 3 - 1) * 0.9)
	var runner := crowd._add_unit("archer", mid + Vector2(2.2, 0))
	crowd.order([runner.id], "move", mid + Vector2(-3.5, 0))
	run(crowd, 5.0)
	expect(runner.pos.x < mid.x - 2.5, "a unit walks to the back through its own idle army")
	# An idle crowd settles and then stays perfectly still.
	var calm := empty()
	var heap: Vector2 = calm.rooms[2].centre
	for i in 16:
		calm._add_unit("guard" if i % 2 == 0 else "archer", heap + Vector2(i % 4, i / 4) * 0.5)
	run(calm, 3.0)
	var still: Array = calm.units.map(func(x: Dictionary) -> Vector2: return x.pos)
	run(calm, 3.0)
	var drift := 0.0
	for i in calm.units.size():
		drift = maxf(drift, calm.units[i].pos.distance_to(still[i]))
	expect(drift < 0.001 and calm.units.all(func(x: Dictionary) -> bool: return not x.walking), "an idle crowd stops moving once it has spread out")
	# Bugs never shove a standing unit: surrounded, it stays where it stood.
	var ring := empty()
	var post := ring._add_unit("guard", ring.rooms[1].centre)
	post.hp = 1e9
	post.max_hp = 1e9
	var spot: Vector2 = post.pos
	for i in 12:
		ring.bugs.append({"id": 900 + i, "kind": "basic", "pos": spot + Vector2.from_angle(i * TAU / 6.0 + (i / 6) * 0.5) * (1.05 + (i / 6) * 1.0), "hp": 1e9, "max_hp": 1e9, "cd": 0.0, "stun": 0.0, "slow": 0.0, "slow_t": 0.0, "target": -1, "taunt": -1, "taunt_t": 0.0, "passed": 0, "aim": 0.0, "look": 0, "biting": false})
	ring._index()
	run(ring, 4.0)
	expect(post.pos.distance_to(spot) < 0.05, "bugs that surround a unit cannot push it")
	# A unit squeezed by a crowd eases out; it is never flung or teleported.
	var squeeze := empty()
	var mid2: Vector2 = squeeze.rooms[1].lo + Vector2(1.2, 5.5)
	var hero := squeeze._add_unit("archer", mid2)
	hero.hp = 1e9
	hero.max_hp = 1e9
	for i in 10:
		squeeze.bugs.append({"id": 800 + i, "kind": "basic", "pos": mid2 + Vector2.from_angle(i * TAU / 10.0) * 0.6, "hp": 1e9, "max_hp": 1e9, "cd": 0.0, "stun": 0.0, "slow": 0.0, "slow_t": 0.0, "target": -1, "taunt": -1, "taunt_t": 0.0, "passed": 0, "aim": 0.0, "look": 0, "biting": false})
	squeeze._index()
	squeeze.order([hero.id], "move", mid2 + Vector2(6, 0))
	var worst := 0.0
	for i in 3 * Squad.TICK_HZ:
		var was: Vector2 = hero.pos
		squeeze.step()
		squeeze.events.clear()
		worst = maxf(worst, hero.pos.distance_to(was))
	expect(worst <= 2.05 * D.stats("archer").speed * Squad.DT, "a squeezed unit never moves faster than walking plus a walking-speed push (worst step %.3f)" % worst)
	# A spread-out group sent to one point gathers around it and then stands still.
	var herd := empty()
	var room4: Dictionary = herd.rooms[4]
	var ids: Array = []
	for i in 20:
		ids.append(herd._add_unit("guard" if i % 3 else "archer", room4.lo + Vector2(1.0 + (i % 10) * 1.1, 1.0 + (i / 10) * 8.0)).id)
	herd.order(ids, "move", room4.centre)
	run(herd, 8.0)
	var resting: Array = herd.units.map(func(x: Dictionary) -> Vector2: return x.pos)
	run(herd, 1.0)
	var herd_drift := 0.0
	for i in herd.units.size():
		herd_drift = maxf(herd_drift, herd.units[i].pos.distance_to(resting[i]))
	expect(herd.units.all(func(x: Dictionary) -> bool: return x.order.type == "stop" and x.pos.distance_to(room4.centre) < 3.5), "a group sent to one point gathers there and every unit arrives")
	expect(herd_drift < 0.001, "a gathered group stops jostling (drift %.4f)" % herd_drift)
	# A group sent into the middle of a block of holders stops at its edge instead of circling it.
	var wall := empty()
	var room3: Dictionary = wall.rooms[3]
	var holders: Array = []
	for i in 16:
		holders.append(wall._add_unit("guard", room3.centre + Vector2(i % 4 - 1.5, i / 4 - 1.5) * 1.0).id)
	wall.order(holders, "hold")
	var movers: Array = []
	for i in 8:
		movers.append(wall._add_unit("archer", room3.lo + Vector2(1.0 + i * 1.2, 1.0)).id)
	wall.order(movers, "move", room3.centre)
	run(wall, 6.0)
	var parked: Array = wall.units.map(func(x: Dictionary) -> Vector2: return x.pos)
	run(wall, 1.0)
	var wall_drift := 0.0
	for i in wall.units.size():
		wall_drift = maxf(wall_drift, wall.units[i].pos.distance_to(parked[i]))
	expect(movers.all(func(id: int) -> bool: return wall.find(id).order.type == "stop"), "units that cannot reach a spot inside holders give up and stop")
	expect(wall_drift < 0.001, "and then nobody moves (drift %.4f)" % wall_drift)
	# Shift queues waypoints one after another.
	var q := empty()
	var u := q._add_unit("archer", q.rooms[2].lo + Vector2(1.5, 1.5))
	var a: Vector2 = q.rooms[2].lo + Vector2(8.0, 1.5)
	var b: Vector2 = q.rooms[2].lo + Vector2(8.0, 8.0)
	q.order([u.id], "move", a)
	q.order([u.id], "move", b, -1, true)
	expect(u.queue.size() == 1, "a shift order waits behind the current one")
	var passed_a := false
	for i in 8 * Squad.TICK_HZ:
		q.step()
		q.events.clear()
		passed_a = passed_a or u.pos.distance_to(a) < 0.6
	expect(passed_a and u.pos.distance_to(b) < 0.6, "queued waypoints are walked in order")
	# A compact group sent past itself keeps its shape.
	var f := empty()
	var lo: Vector2 = f.rooms[3].lo + Vector2(1.5, 3.0)
	var g1 := f._add_unit("guard", lo)
	var g2 := f._add_unit("guard", lo + Vector2(0, 2.0))
	f.order([g1.id, g2.id], "move", lo + Vector2(7, 1.0))
	expect((g2.order.at - g1.order.at).is_equal_approx(g2.pos - g1.pos), "a compact group keeps its formation on a move")


func check_fighting() -> void:
	var sim := empty()
	var g: Vector2 = sim.rooms[0].centre
	var guard := sim._add_unit("guard", g)
	sim.order([guard.id], "hold")
	sim._queue = ["basic", "basic"]
	sim.state = "wave"
	var lowest: float = guard.hp
	for i in 25 * Squad.TICK_HZ:
		sim.step()
		sim.events.clear()
		lowest = minf(lowest, guard.hp)
	expect(lowest < guard.max_hp, "bugs fight a unit that blocks them")
	var sim2 := empty()
	for i in 6:
		sim2._add_unit("archer", sim2.rooms[0].centre + Vector2(0, i * 0.8 - 2.0))
	sim2._queue = ["basic", "basic"]
	sim2.state = "wave"
	run(sim2, 30.0)
	expect(sim2.bugs.is_empty() and sim2.hive_hp == D.HIVE_HP, "archers shoot bugs walking through their room")
	var air := empty()
	var dragon := air._add_unit("dragon", air.rooms[0].centre)
	air.order([dragon.id], "hold")
	air._queue = ["basic", "basic", "basic"]
	air.state = "wave"
	run(air, 25.0)
	expect(dragon.hp == dragon.max_hp, "bugs cannot reach a flyer")
	expect(air.waves.all(func(w: Array) -> bool: return w.all(func(g: Array) -> bool: return g[0] == "basic")), "every wave is the one melee bug for now")


func check_hive() -> void:
	var sim := empty()
	for i in 5:
		sim._queue.append("basic")
	sim.state = "wave"
	run(sim, 90.0)
	expect(sim.bugs.is_empty() and sim.hive_hp > D.HIVE_HP * 0.9, "the hive's cannon kills a few bugs alone")
	var bit := empty()
	for i in 40:
		bit._queue.append("tank")
	bit.state = "wave"
	var close := false
	for i in 60 * 60:
		bit.step()
		bit.events.clear()
		for b: Dictionary in bit.bugs:
			close = close or b.biting
	expect(close and bit.hive_hp < D.HIVE_HP, "bugs that reach the hive stop and bite it")
	var lost := empty()
	lost.hive_hp = 50.0
	for i in 40:
		lost._queue.append("tank")
	lost.state = "wave"
	run(lost, 90.0)
	expect(lost.state == "lost", "the hive at 0 hit points ends the run")


func check_gacha() -> void:
	var sim := fresh(5)
	var units := sim.units.size()
	expect(sim.roll() and sim.coins == D.START_COINS - 1, "a roll spends a coin")
	var added := sim.units.size() - units
	expect(added > 0 and added % sim.rooms.size() == 0, "a roll drops the same troops into every room")
	var per_room: Array = []
	for r in sim.rooms.size():
		per_room.append(sim.units.filter(func(u: Dictionary) -> bool: return u.room == r).size())
	expect(per_room.min() == per_room.max(), "rooms stay even after a roll")
	var had: int = sim.chips
	sim.exchange()
	expect(sim.chips - had >= D.EXCHANGE[0] and sim.chips - had <= D.EXCHANGE[1] and sim.coins == 0, "a coin exchanges for 500 to 1500 chips")
	expect(not sim.roll() and not sim.exchange(), "no coins, no gacha")
	sim.chips = 1500
	var n := sim.units.size()
	expect(sim.summon(1) and sim.chips == 500 and sim.units.size() == n + sim.rooms.size() and sim.units[-1].champion, "1000 chips roll a great hero into every room")
	expect(sim.summon(0) and sim.chips == 0, "500 chips roll a hero")
	expect(not sim.summon(0), "no chips, no hero")
	sim.chips = D.SHOP.guard + D.SHOP.mechanic
	n = sim.units.size()
	expect(sim.buy("guard", 3) and sim.units[-1].kind == "guard" and sim.units[-1].room == 3, "chips buy a chosen troop for one room")
	expect(sim.buy("mechanic", 3) and sim.units[-1].kind == "mechanic" and sim.chips == 0, "chips buy a builder")
	expect(not sim.buy("glue", 3), "turrets are not for sale; builders make them")
	var r := fresh(9)
	r._end_round()
	expect(r.coins == D.START_COINS + D.COINS_PER_ROUND and r.round == 2, "each cleared round pays two coins, and unspent ones carry over")
	var w := fresh(9)
	w.roll()
	w._end_round()
	expect(w.units.is_empty() == D.ARMY_RESETS, "armies are cleared between rounds, as in the original")


func check_abilities() -> void:
	var sim := empty()
	var g: Vector2 = sim.rooms[0].centre
	var sage := sim._add_unit("sage", g)
	sim.bugs.append({"id": 999, "kind": "basic", "pos": g + Vector2(-1, 0), "hp": 70.0, "max_hp": 70.0, "cd": 0.0, "stun": 0.0, "slow": 0.0, "slow_t": 0.0, "target": -1, "taunt": -1, "taunt_t": 0.0, "passed": 0, "aim": 0.0, "look": 0, "biting": false})
	sim._fill_buckets()
	expect(sim.cast(sage.id) and sim.bugs[0].stun > 0.0, "nova stuns bugs around the sage")
	expect(not sim.cast(sage.id), "an ability waits out its cooldown")
	var w := sim._add_unit("warden", g + Vector2(-2, 0))
	var before := sim.turrets.size()
	sim.cast(w.id, g)
	expect(sim.turrets.size() > before + 2, "rampart raises a wall of stones")
	run(sim, 8.0)
	expect(sim.turrets.size() == before, "the wall crumbles after a while")
	var s := empty()
	var sap := s._add_unit("sapper", s.rooms[0].centre)
	s.cast(sap.id, s.rooms[0].centre + Vector2(-2, 0))
	expect(s.zones.size() == 1, "a sapper's charge waits on its fuse")
	run(s, 2.0)
	expect(s.zones.is_empty(), "then goes off")


func check_turrets() -> void:
	var sim := empty()
	var room: Dictionary = sim.rooms[1]
	var maker := sim._add_unit("bombardier", room.centre, 1, 1)
	var want: Vector2 = room.centre + Vector2(0, 2.5)
	expect(sim.cast(maker.id, want) and sim.turrets.size() == 1, "in the build phase a builder's Q sets down a turret")
	var t: Dictionary = sim.turrets[0]
	expect(t.kind == "mortar" and sim.room_at(t.pos) == 1 and t.pos.distance_to(want) < 1.5, "the turret stands in the builder's room, near where it was aimed")
	expect(not sim.can_place(Vector2i(t.pos.floor())), "not on top of another")
	expect(not sim.cast(maker.id, want), "a builder waits out its cooldown")
	run(sim, 10.0)
	expect(t.life == t.max_life, "a turret set in the build phase does not age before the wave")
	var hall := Vector2(room.hi.x + 1.5, room.centre.y)
	var other := sim._add_unit("mechanic", room.centre, 1, 1)
	expect(not sim.cast(other.id, hall + Vector2(6, 0)) or sim.room_at(sim.turrets[-1].pos) == 1, "a turret never goes outside the builder's room")
	var rebuild := empty()
	var b := rebuild._add_unit("chemist", rebuild.rooms[2].centre, 1, 2)
	var spot: Vector2 = rebuild.rooms[2].centre + Vector2(1, 2)
	rebuild.cast(b.id, spot)
	rebuild.state = "wave"
	rebuild._queue = ["basic"]
	rebuild._spawn_t = 999.0
	run(rebuild, D.stats("chemist").ability.life + 0.5)
	expect(rebuild.turrets.is_empty(), "in the wave it falls when its time is up")
	run(rebuild, D.stats("chemist").ability.cd - D.stats("chemist").ability.life + 0.5)
	expect(rebuild.turrets.size() == 1 and rebuild.turrets[0].pos.distance_to(spot) < 1.0, "and the builder rebuilds it on the same spot by itself")
	var fort := empty()
	var cadet := fort._add_unit("cadet", fort.rooms[3].centre, 1, 3)
	fort.cast(cadet.id, fort.rooms[3].centre + Vector2(0, 2))
	fort.state = "wave"
	fort._queue = ["basic"]
	fort._spawn_t = 999.0
	run(fort, 40.0)
	expect(fort.turrets.size() == 1 and fort.turrets[0].life > 900.0, "a fort builder's turret stands for the round")
	sim.units.clear()
	sim.turrets = [t]
	sim.bugs.append({"id": 998, "kind": "tank", "pos": t.pos + Vector2(1.0, 0), "hp": 500.0, "max_hp": 500.0, "cd": 0.0, "stun": 5.0, "slow": 0.0, "slow_t": 0.0, "target": -1, "taunt": -1, "taunt_t": 0.0, "passed": 9, "aim": 0.0, "look": 0, "biting": false})
	run(sim, 3.0)
	expect(sim.bugs[0].hp == 500.0, "a mortar cannot hit bugs right next to it")
	sim.bugs.clear()
	sim.state = "wave"
	sim._queue = ["basic"]
	sim._spawn_t = 999.0
	run(sim, D.UNITS.bombardier.ability.life)
	expect(sim.turrets.filter(func(x: Dictionary) -> bool: return x.kind == "mortar").is_empty(), "a built turret falls when its time is up")


func load_map(id: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/squad/%s.json" % id))


func a_bug(sim: Squad, at: Vector2, hp := 1e6) -> Dictionary:
	var b := {"id": sim._id(), "kind": "basic", "pos": at, "hp": hp, "max_hp": hp, "cd": 9.0, "stun": 0.0, "slow": 0.0, "slow_t": 0.0, "target": -1, "taunt": -1, "taunt_t": 0.0, "passed": 0, "aim": 0.0, "look": 0, "biting": false}
	sim.bugs.append(b)
	sim._index()
	sim._fill_buckets()
	return b


func check_packs() -> void:
	for id: String in ["militia", "builders", "champions", "machines"]:
		expect(id in D.PACK_IDS, "the %s pack loads" % id)
	var art := true
	var paths := true
	for kind: String in D.UNITS:
		var s: Dictionary = D.UNITS[kind]
		art = art and Fluent.has(s.get("emoji", ""))
		if s.has("from"):
			paths = paths and kind in D.UNITS[s.from].paths and s.cost > 0 and not s.has("paths")
		for v: String in s.get("paths", []):
			paths = paths and D.UNITS.has(v) and D.UNITS[v].from == kind
	expect(art, "every unit's emoji is in the Fluent set")
	expect(paths, "every path is a variant of its base, with a price and no further paths")
	expect(D.BUNDLES.values().all(func(b: Dictionary) -> bool: return b.units.keys().all(func(k: String) -> bool: return D.UNITS.has(k) and not D.UNITS[k].has("from"))), "bundles hold base units that exist")
	var first := Squad.new()
	first.load_map(load_map("first-choke"), 3)
	first.coins = 12
	while first.roll():
		pass
	expect(first.coins == 0 and first.units.all(func(u: Dictionary) -> bool: return D.UNITS[u.kind].pack == "militia"), "First Choke rolls only militia")
	first.chips = 5000
	expect(not first.summon(0) and not first.summon(1) and first.chips == 5000, "a map without the champions pack rolls no heroes")
	expect(not first.buy("chemist") and not first.buy("howitzer") and first.buy("guard"), "the shop sells only the map's packs")
	var twin := Squad.new()
	twin.load_map(load_map("twin-gates"), 4)
	twin.round = 5
	twin.coins = 20
	while twin.roll():
		pass
	expect(twin.units.all(func(u: Dictionary) -> bool: return D.UNITS[u.kind].pack in ["militia", "builders"]), "Twin Gates rolls no machines")
	var hive := fresh(2)
	hive.chips = 400
	expect(hive.buy("howitzer") and hive.units[-1].kind == "howitzer", "the hive map sells machines")


func check_paths() -> void:
	var sim := empty()
	var g := sim._add_unit("guard", sim.rooms[1].centre, 1, 1)
	g.hp = g.max_hp * 0.5
	var cost: int = D.stats("bulwark").cost
	sim.chips = cost - 1
	expect(not sim.specialize(g.id, "bulwark") and g.kind == "guard", "a path needs its chips")
	sim.chips = 1000
	sim.order([g.id], "hold")
	expect(sim.specialize(g.id, "bulwark") and sim.chips == 1000 - cost, "a path costs its chips")
	expect(g.kind == "bulwark" and g.room == 1 and g.rank == 1 and g.order.type == "hold", "the unit becomes the variant and keeps its room, rank and orders")
	expect(absf(g.hp / g.max_hp - 0.5) < 0.001 and g.max_hp == sim.unit_stat(g, "hp"), "and keeps its share of hit points")
	expect(not sim.specialize(g.id, "berserker") and not sim.specialize(g.id, "bulwark") and g.kind == "bulwark", "no second path and no going back")
	var a := sim._add_unit("archer", sim.rooms[1].centre, 1, 1)
	expect(not sim.specialize(a.id, "bulwark"), "a unit takes only its own kind's paths")
	run(sim, 1.0)
	expect(g.kind == "bulwark", "a path lasts")
	var w := fresh(6)
	w.roll()
	w.ready()
	var u: Dictionary = w.units[0]
	var v: String = D.stats(u.kind).paths[1]
	w.chips = 1000
	expect(w.state == "wave" and w.specialize(u.id, v), "paths can be bought during a wave")


func check_modes() -> void:
	var sim := empty()
	var c: Vector2 = sim.rooms[2].centre
	var h := sim._add_unit("howitzer", c, 1, 2)
	var at: Vector2 = h.pos
	expect(sim.unit_stat(h, "range") == D.stats("howitzer").range, "a howitzer starts mobile")
	expect(sim.set_mode(h.id, true) and h.moded and h.shift == 0.0, "in the build phase siege mode is instant")
	expect(sim.ustats(h).range > D.stats("howitzer").range and sim.ustats(h).splash > 0.0, "sieged, it outranges itself and splashes")
	sim.order([h.id], "move", c + Vector2(4, 0))
	run(sim, 2.0)
	expect(h.pos.distance_to(at) < 0.05, "a sieged unit is rooted")
	var near := a_bug(sim, h.pos + Vector2(1.2, 0))
	var far := a_bug(sim, h.pos + Vector2(-8.5, 0))
	near.stun = 99.0
	far.stun = 99.0
	run(sim, 4.0)
	expect(far.hp < far.max_hp and near.hp == near.max_hp or near.pos.distance_to(far.pos) < 2.0, "it shells a far bug and cannot hit one at its feet")
	sim.bugs.clear()
	sim._index()
	sim.state = "wave"
	sim._queue = ["basic"]
	sim._spawn_t = 999.0
	expect(sim.set_mode(h.id, false) and h.moded and h.shift > 0.0, "during a wave unsieging takes a while")
	run(sim, D.stats("howitzer").mode.time + 0.1)
	expect(not h.moded and h.shift <= 0.0, "then the unit is mobile again")
	sim.order([h.id], "move", c + Vector2(3, 0))
	run(sim, 3.0)
	expect(h.pos.distance_to(c + Vector2(3, 0)) < 0.6, "and walks")


func check_passives() -> void:
	var sim := empty()
	var c: Vector2 = sim.rooms[1].centre
	var g := sim._add_unit("guard", c, 1, 1)
	var hp: float = g.hp
	sim._hurt_squad(g, 16.0)
	expect(is_equal_approx(hp - g.hp, 16.0 - D.stats("guard").passive.armor), "armor takes a flat share off every bite")
	var w := sim._add_unit("walker", c + Vector2(0, 3), 1, 1)
	w.hp = w.max_hp * 0.2
	run(sim, 60.0)
	expect(is_equal_approx(w.hp, w.max_hp * D.stats("walker").passive.regen_cap), "a walker repairs itself up to half")
	var m := sim._add_unit("medic", c + Vector2(1, 0), 1, 1)
	g.hp = g.max_hp * 0.3
	expect(not sim.cast(m.id), "an ability a unit uses by itself takes no orders")
	run(sim, 1.0)
	expect(m.ab > 0.0 and g.hp > g.max_hp * 0.5, "a medic mends hurt allies by itself")
	var spot := sim._add_unit("spotter", c + Vector2(-1, 0), 1, 1)
	run(sim, 0.1)
	expect(g.aura_dmg > 0.0 and sim.unit_stat(g, "dmg") > D.stats("guard").dmg * D.ALLY_POWER, "a spotter's aura lifts nearby allies' damage")
	sim.units.erase(spot)
	var b := sim._add_unit("bulwark", sim.rooms[3].centre, 1, 3)
	var bug := a_bug(sim, b.pos + Vector2(2.0, 0))
	run(sim, 0.1)
	expect(bug.taunt == b.id and bug.taunt_t > 0.0, "a bulwark taunts bugs around it")
	var aegis := sim._add_unit("aegis", sim.rooms[4].centre, 1, 4)
	var biter := a_bug(sim, aegis.pos + Vector2(1.0, 0), 500.0)
	sim._hurt_squad(aegis, 20.0, biter)
	expect(biter.hp == 500.0 - D.stats("aegis").passive.thorns, "thorns hurt the bug that bites")
	var f := sim._add_unit("flamer", sim.rooms[0].centre, 1, 0)
	var zones := sim.zones.size()
	sim._hurt_squad(f, 1e6)
	expect(sim.zones.size() == zones + 1 and sim.zones[-1].kind == "napalm", "a flamer leaves fire where it falls")
	var cold := empty()
	var fc := cold._add_unit("frostcaller", cold.rooms[2].centre, 1, 2)
	cold.order([fc.id], "hold")
	var target := a_bug(cold, fc.pos + Vector2(1.2, 0))
	target.stun = 99.0
	run(cold, 1.0)
	expect(target.slow_t > 0.0 and target.slow > 0.0, "a frostcaller's flame slows")


func check_runs() -> void:
	if "full" in OS.get_cmdline_user_args():
		var played := play(Bot.new(true), 4)
		print("bot: %s at round %d, %d units, hive %d, %d s" % [played.state, played.round, played.units.size(), played.hive_hp, played.tick / Squad.TICK_HZ])
		expect(played.state == "won", "the scripted squad holds every round")
	var idle := play(Bot.new(false), 4)
	print("idle: %s at round %d" % [idle.state, idle.round])
	expect(idle.state == "lost", "a squad nobody plays loses")
	var a := play(Bot.new(true), 7, 200.0)
	var b := play(Bot.new(true), 7, 200.0)
	expect(a.tick == b.tick and a.units.size() == b.units.size() and a.bugs.size() == b.bugs.size() and a.chips == b.chips, "the same seed plays the same way")


func play(bot: Bot, game_seed: int, seconds := 1800.0) -> Squad:
	var sim := fresh(game_seed)
	while not sim.over() and sim.tick < seconds * Squad.TICK_HZ:
		bot.act(sim)
		if not bot.active and sim.state == "build":
			sim.ready()
		sim.step()
		sim.events.clear()
	return sim


# --- controls through the view ---

func check_controls() -> void:
	var v: Node2D = View.new()
	root.add_child(v)
	await process_frame
	v.restart(3)
	v.paused = true
	var sim: Squad = v.sim
	# Controls are checked on the first room's squad alone.
	sim.units.clear()
	var c0: Vector2 = sim.rooms[0].centre
	for k: String in ["guard", "guard", "archer", "archer"]:
		sim._add_unit(k, c0 + Vector2(sim.units.size() * 1.2 - 1.8, 0), 1, 0)
	v.look_at_tile(sim.rooms[0].centre)
	v.selected = []
	var ids: Array = sim.units.map(func(u: Dictionary) -> int: return u.id)
	var lo := Vector2.INF
	var hi := -Vector2.INF
	for u: Dictionary in sim.units:
		var p: Vector2 = hud(v, u.pos)
		lo = lo.min(p)
		hi = hi.max(p)
	await mouse(v, MOUSE_BUTTON_LEFT, lo - Vector2(30, 30), true)
	await motion(v, hi + Vector2(30, 30))
	await mouse(v, MOUSE_BUTTON_LEFT, hi + Vector2(30, 30), false)
	expect(v.selected.size() == ids.size(), "a left drag box-selects the squad")
	var goal: Vector2 = sim.rooms[0].centre + Vector2(2, 0)
	await mouse(v, MOUSE_BUTTON_RIGHT, hud(v, goal), true)
	await mouse(v, MOUSE_BUTTON_RIGHT, hud(v, goal), false)
	expect(sim.units.all(func(u: Dictionary) -> bool: return u.order.type == "move" and u.order.at.distance_to(goal) < 1.2), "a right-click moves the selection")
	# A box that only clips the edge of a unit's body still takes it.
	var edge: Dictionary = sim.units[0]
	var ec: Vector2 = hud(v, edge.pos)
	var er: float = D.stats(edge.kind).r * v.TILE * v.zoom
	v.selected = []
	await mouse(v, MOUSE_BUTTON_LEFT, ec + Vector2(er * 0.6, -30), true)
	await motion(v, ec + Vector2(er * 0.6 + 40, 30))
	await mouse(v, MOUSE_BUTTON_LEFT, ec + Vector2(er * 0.6 + 40, 30), false)
	expect(edge.id in v.selected, "a box that touches a unit's edge selects it")
	var kind: String = edge.kind
	var same: int = sim.units.filter(func(x: Dictionary) -> bool: return x.kind == kind).size()
	await ctrl_click(v, ec)
	expect(v.selected.size() == same, "Ctrl+click selects every unit of that kind on screen")
	v.selected = ids.duplicate()
	await key(KEY_1, true)
	var one: Dictionary = sim.units[1]
	await mouse(v, MOUSE_BUTTON_LEFT, hud(v, one.pos), true)
	await mouse(v, MOUSE_BUTTON_LEFT, hud(v, one.pos), false)
	expect(v.selected == [one.id], "a click picks one unit")
	await key(KEY_1, false)
	expect(v.selected.size() == ids.size(), "Ctrl+1 saves a group and 1 brings it back")
	await key(KEY_F, false)
	expect(v.mode == "attack", "A waits for an attack-move target")
	await mouse(v, MOUSE_BUTTON_LEFT, hud(v, goal), true)
	await mouse(v, MOUSE_BUTTON_LEFT, hud(v, goal), false)
	expect(v.mode == "" and sim.units[0].order.type == "attack_move", "the next click attack-moves")
	await key(KEY_H, false)
	expect(sim.units.all(func(u: Dictionary) -> bool: return u.order.type == "hold"), "H holds")
	await key(KEY_M, false)
	expect(v.mode == "move", "M waits for a move target")
	await mouse(v, MOUSE_BUTTON_LEFT, hud(v, goal), true)
	await mouse(v, MOUSE_BUTTON_LEFT, hud(v, goal), false)
	expect(v.mode == "" and sim.units[0].order.type == "move" and v._marks.size() > 0, "the next click moves and leaves a marker")
	await tap_action(v, "hold")
	expect(sim.units.all(func(u: Dictionary) -> bool: return u.order.type == "hold"), "the command card's Hold button holds")
	var archer: Dictionary = sim.units.filter(func(u: Dictionary) -> bool: return u.kind == "archer")[0]
	v.selected = [archer.id]
	await key(KEY_Q, false)
	expect(v.mode == "cast", "Q on an aimed ability waits for a spot")
	await mouse(v, MOUSE_BUTTON_LEFT, hud(v, archer.pos + Vector2(2, 0)), true)
	await mouse(v, MOUSE_BUTTON_LEFT, hud(v, archer.pos + Vector2(2, 0)), false)
	expect(archer.ab > 0.0 and sim.zones.size() == 1, "the click casts it there")
	sim.coins = 2
	var before := sim.units.size()
	await tap_action(v, "roll")
	expect(sim.coins == 1 and sim.units.size() > before, "the Roll button drops troops straight away")
	var chips0: int = sim.chips
	await tap_action(v, "exchange")
	expect(sim.coins == 0 and sim.chips - chips0 >= D.EXCHANGE[0], "Exchange turns a coin into chips")
	before = sim.units.size()
	await tap_action(v, "shop")
	await tap_action(v, "buy:guard")
	expect(sim.units.size() == before + 1 and sim.units[-1].kind == "guard" and sim.units[-1].room == v.focus_room(), "a shop tile buys that troop for the room in view")
	var bought: Dictionary = sim.units[-1]
	v.selected = [bought.id]
	sim.chips = 1000
	await tap_action(v, "path:bulwark")
	expect(bought.kind == "bulwark" and sim.chips == 1000 - D.stats("bulwark").cost, "the paths panel turns the selected unit into its variant")
	await process_frame
	expect(v._hits.all(func(h: Array) -> bool: return not String(h[1]).begins_with("path:")), "a variant shows no further paths")
	var tank := sim._add_unit("howitzer", sim.rooms[0].centre, 1, 0)
	v.selected = [tank.id]
	await key(KEY_E, false)
	expect(tank.moded or tank.shift > 0.0, "E sieges")
	await tap_action(v, "mode")
	expect(tank.mode_to == false, "the command card's mode button unsieges")
	v.queue_free()


func hud(v: Node2D, tile: Vector2) -> Vector2:
	return v.pan + tile * v.TILE * v.zoom


func push(ev: InputEvent, at: Vector2) -> void:
	if ev is InputEventMouse:
		ev.position = root.get_final_transform() * at
	root.push_input(ev)
	await process_frame


func mouse(_v: Node2D, button: MouseButton, at: Vector2, down: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	ev.pressed = down
	await push(ev, at)


func motion(_v: Node2D, at: Vector2) -> void:
	await push(InputEventMouseMotion.new(), at)


func ctrl_click(_v: Node2D, at: Vector2) -> void:
	for down in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = down
		ev.ctrl_pressed = true
		await push(ev, at)


func key(code: Key, ctrl: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.ctrl_pressed = ctrl
	ev.pressed = true
	await push(ev, Vector2.ZERO)


func tap_action(v: Node2D, action: String) -> void:
	await process_frame
	for h: Array in v._hits:
		if h[1] == action:
			await mouse(v, MOUSE_BUTTON_LEFT, h[0].get_center(), true)
			await mouse(v, MOUSE_BUTTON_LEFT, h[0].get_center(), false)
			return
	expect(false, "no button " + action)
