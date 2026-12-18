extends SceneTree
## Squad defense: rules in the sim, then RTS controls through the real view.
## godot --headless --path . -s tests/squad_check.gd            (quick, under a minute)
## godot --headless --path . -s tests/squad_check.gd -- full    (adds a whole scripted run, ~20 min)

const Squad := preload("res://sim/squad.gd")
const D := preload("res://sim/squad_defs.gd")
const Bot := preload("res://sim/squad_bot.gd")
const View := preload("res://view/squad_view.gd")
const Fluent := preload("res://view/fluent.gd")
const Sprites := preload("res://view/sprites.gd")
const Levels := preload("res://view/levels.gd")

var failures := 0


func _initialize() -> void:
	check_layouts()
	check_draft()
	check_features()
	check_unlocks()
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
	check_crossing()
	check_runs()
	await check_controls()
	await check_crossing_controls()
	await check_pixel_art()
	print("squad check %s" % ("ok" if failures == 0 else "FAILED (%d)" % failures))
	quit(1 if failures else 0)


func expect(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", what)


## A run already in its build phase over five plain rooms, every kind unlocked unless `kinds` says.
func fresh(game_seed := 1, kinds: Array = [], layout := "hall", n := 5) -> Squad:
	var sim := Squad.new()
	sim.start(game_seed, kinds)
	for i in n:
		sim.add_room(layout)
	sim.draft.clear()
	sim.state = "build"
	sim.chips = D.CHIPS_PER_ROUND[0]
	sim.events.clear()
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


func check_layouts() -> void:
	expect(D.ROOM_IDS.size() >= 10, "there are at least ten room layouts")
	for id: String in D.ROOM_IDS:
		var lay: Dictionary = D.ROOMS[id]
		var rows: Array = lay.rows
		var even := rows.all(func(r: String) -> bool: return r.length() == lay.size.x)
		expect(even and lay.size.y % 2 == 1 and lay.size.y <= D.LANE_H - 4, "%s: rows are even, an odd number, and fit the lane" % id)
		var mid: int = lay.size.y / 2
		var open := true
		for y in [mid - 1, mid, mid + 1]:
			open = open and not String(rows[y])[0] in ["#", "="] and not String(rows[y])[-1] in ["#", "="]
		expect(open, "%s: the middle of each side is open for the halls" % id)
		var sim := fresh(1, [], id, 2)
		expect(sim.flow_at(sim.nest) < INF, "%s: bugs can walk from the nest to the hive through it" % id)
		var on_lane := true
		for r: Dictionary in sim.rooms:
			on_lane = on_lane and sim.flow_at(r.centre) < INF and sim.room_at(r.centre) == sim.rooms.find(r)
			var c := Vector2i(int(r.lo.x), D.LANE_ROW)
			on_lane = on_lane and sim.walkable(c - Vector2i(1, 0)) and sim.walkable(c) and sim.walkable(Vector2i(int(r.hi.x), D.LANE_ROW))
		expect(on_lane, "%s: halls meet the middle of each side and its centre is floor" % id)


func check_draft() -> void:
	var sim := Squad.new()
	sim.start(4)
	expect(sim.state == "draft" and sim.draft.size() == D.DRAFT and sim.rooms.is_empty(), "a run opens on a draft of three layouts")
	var offered: Array = sim.draft.duplicate()
	sim.step()
	expect(sim.tick == 0, "nothing runs while a draft is open")
	expect(sim.pick(1) and sim.rooms.size() == 1 and sim.rooms[0].id == offered[1] and sim.state == "build", "a pick builds that room and opens the build phase")
	expect(sim.coins_in(0) == D.START_COINS and sim.chips == D.CHIPS_PER_ROUND[0], "the first room brings its coins and the round's chips")
	sim.roll(0)
	var stood: Array = sim.units.map(func(u: Dictionary) -> Vector2: return u.pos)
	var was_nest: Vector2 = sim.nest
	var was_flow := sim.flow_at(sim.nest)
	var front: Dictionary = sim.rooms[0]
	sim._end_round()
	expect(sim.state == "draft" and sim.round == 2 and sim.draft.size() == D.DRAFT and not front.id in sim.draft, "a cleared round opens the next draft, without the room just taken")
	expect(sim.pick(0) and sim.rooms.size() == 2, "the pick joins the chain")
	var added: Dictionary = sim.rooms[1]
	expect(added.lo.x > front.hi.x and sim.nest.x > added.hi.x and sim.nest.x > was_nest.x, "the new room goes on the nest side, and the nest moves in front of it")
	expect(sim.flow_at(sim.nest) > was_flow and sim.flow_at(added.centre) < INF, "the bugs' way is worked out again through the new room")
	var kept := true
	for k in stood.size():
		kept = kept and sim.units[k].pos == stood[k] and sim.units[k].room == 0
	expect(kept and not sim.units.is_empty(), "units already in the chain stay where they stood")
	expect(sim.wave_size(2) == D.WAVE_PER_ROOM[1] * 2, "a round sends its share for every room in the chain")
	var other := Squad.new()
	other.start(4)
	expect(other.draft == offered, "the same seed offers the same rooms")


func check_features() -> void:
	# Shrine: units near it heal; units away from it do not.
	var sh := fresh(1, [], "shrine", 1)
	var shrine: Vector2 = sh.rooms[0].shrines[0]
	var near := sh._add_unit("guard", shrine + Vector2(1, 0), 1, 0)
	var far := sh._add_unit("guard", sh.rooms[0].lo + Vector2(3.5, 1.5), 1, 0)
	sh.order([near.id, far.id], "hold")
	near.hp = near.max_hp * 0.5
	far.hp = far.max_hp * 0.5
	run(sh, 2.0)
	expect(near.hp > near.max_hp * 0.55 and is_equal_approx(far.hp, far.max_hp * 0.5), "a shrine heals units standing near it")
	# High ground: ranged units on it reach farther.
	var hg := fresh(1, [], "watchtower", 1)
	var high := Vector2.ZERO
	for c: Vector2i in hg.rooms[0].cells:
		if hg.feature_at(Vector2(c)) == "high":
			high = Vector2(c) + Vector2(0.5, 0.5)
			break
	var up := hg._add_unit("archer", high, 1, 0)
	up.pos = high
	var down := hg._add_unit("archer", hg.rooms[0].centre, 1, 0)
	down.pos = hg.rooms[0].centre
	var g := hg._add_unit("guard", high, 1, 0)
	g.pos = high
	expect(hg.reach(up, hg.ustats(up)) == D.stats("archer").range + D.FEATURES.high.range and hg.reach(down, hg.ustats(down)) == D.stats("archer").range, "an archer on high ground reaches farther")
	expect(hg.reach(g, hg.ustats(g)) == D.stats("guard").range, "high ground does nothing for melee")
	var foe := a_bug(hg, high + Vector2(D.stats("archer").range + 1.0, 0), 500.0)
	foe.stun = 99.0
	hg.units = [up]
	hg._index()
	hg.order([up.id], "hold")
	run(hg, 3.0)
	expect(foe.hp < 500.0, "and hits a bug past its usual range")
	# Plinth: a turret set on it hits harder and lasts the round.
	var pl := fresh(1, [], "plinths", 1)
	var spot := Vector2i.ZERO
	for c: Vector2i in pl.rooms[0].cells:
		if pl.feature_at(Vector2(c)) == "plinth":
			spot = c
			break
	var maker := pl._add_unit("chemist", Vector2(spot) + Vector2(1.5, 0.5), 1, 0)
	expect(pl.cast(maker.id, Vector2(spot) + Vector2(0.5, 0.5)) and pl.turrets[0].plinth and pl.turrets[0].power == D.FEATURES.plinth.power, "a turret set on a plinth hits harder")
	pl.state = "wave"
	pl._queue = ["basic"]
	pl._spawn_t = 999.0
	run(pl, D.stats("chemist").ability.life + 5.0)
	expect(pl.turrets.size() == 1, "and outlasts its usual life")
	pl._end_round()
	expect(pl.turrets.size() == 1 and pl.turrets[0].pos == Vector2(spot) + Vector2(0.5, 0.5), "a cleared round clears turrets and the builder sets its own back where it stood")
	# Sandbags: bugs go around them, units can stand on them.
	var sb := fresh(1, [], "sandbags", 1)
	var bag := Vector2i(-1, -1)
	for c: Vector2i in sb.rooms[0].cells:
		if sb.feature_at(Vector2(c)) == "sandbag":
			bag = c
			break
	expect(bag.x >= 0 and sb.walkable(bag) and not sb.passable(bag) and sb.flow[bag.x + bag.y * sb.size.x] == INF, "bugs cannot walk on sandbags")
	var sitter := sb._add_unit("archer", sb.rooms[0].centre, 1, 0)
	sb.order([sitter.id], "move", Vector2(bag) + Vector2(0.5, 0.5))
	run(sb, 4.0)
	expect(Vector2i(sitter.pos.floor()) == bag, "a unit can stand on sandbags")
	var pusher := a_bug(sb, Vector2(bag) + Vector2(1.5, 0.5))
	pusher.cd = 0.0
	sb.units.clear()
	sb._index()
	sb.state = "wave"
	sb._queue = ["basic"]
	sb._spawn_t = 999.0
	var stepped := false
	for i in 4 * Squad.TICK_HZ:
		sb.step()
		sb.events.clear()
		stepped = stepped or not sb.passable(Vector2i(pusher.pos.floor()))
	expect(not stepped, "a bug walking past never steps on them")
	# Tar: bugs wade through it slower.
	var tm := fresh(1, [], "marsh", 1)
	var tar := Vector2.ZERO
	for c: Vector2i in tm.rooms[0].cells:
		if tm.feature_at(Vector2(c)) == "tar" and tm.feature_at(Vector2(c + Vector2i(1, 0))) == "tar" and tm.feature_at(Vector2(c - Vector2i(1, 0))) == "tar":
			tar = Vector2(c) + Vector2(0.5, 0.5)
			break
	var slow := a_bug(tm, tar)
	var fast := a_bug(tm, tm.rooms[0].centre)
	tm.state = "wave"
	tm._queue = ["basic"]
	tm._spawn_t = 999.0
	var s0: Vector2 = slow.pos
	var f0: Vector2 = fast.pos
	run(tm, 0.1)
	expect(slow.pos.distance_to(s0) < fast.pos.distance_to(f0) * 0.75, "tar slows the bugs in it")


func check_unlocks() -> void:
	var sim := fresh(5, ["guard", "archer"])
	sim.rooms[0].coins = 12
	while sim.roll(0):
		pass
	expect(sim.units.size() > 0 and sim.units.all(func(u: Dictionary) -> bool: return u.kind in ["guard", "archer"]), "rolls drop only unlocked units")
	sim.chips = 5000
	expect(not sim.summon(0, 0) and not sim.summon(1, 0) and sim.chips == 5000, "no hero rolls before a hero is unlocked")
	expect(not sim.buy("howitzer", 0) and sim.buy("guard", 0), "the shop sells only unlocked units")
	var g: Dictionary = sim.units[-1]
	expect(sim.specialize(g.id, D.stats("guard").paths[0]), "a path is open once its base is unlocked")
	var solo := fresh(5, ["howitzer"])
	expect(solo.roll(0) and not solo.units.is_empty() and solo.units.all(func(u: Dictionary) -> bool: return u.kind == "howitzer"), "an unlocked kind no bundle holds rolls on its own")
	var offer := sim.unlock_offer(["guard", "archer"])
	expect(offer.size() == D.UNLOCK_OFFER and offer.all(func(k: String) -> bool: return not k in ["guard", "archer"] and not D.UNITS[k].has("from")), "the unlock offer holds three locked base kinds")
	expect(sim.unlock_offer(D.base_kinds()).is_empty(), "nothing is offered once everything is unlocked")
	sim.state = "lost"
	sim.round = 5
	expect(sim.unlock_picks() == 1 + 4 / D.UNLOCK_EVERY, "a run earns one pick and one more for every two rounds held")
	for k: String in D.STARTER:
		expect(D.UNITS.has(k) and not D.UNITS[k].has("from"), "starter kind %s is a base unit" % k)
	var dir := "user://squad_check/"
	DirAccess.make_dir_recursive_absolute(dir)
	Levels.progress = dir + "progress.cfg"
	DirAccess.remove_absolute(Levels.progress)
	expect(Levels.unlocks() == D.STARTER.filter(func(k: String) -> bool: return D.UNITS.has(k)), "a new player has the starter roster")
	Levels.unlock("howitzer")
	Levels.unlock("howitzer")
	expect("howitzer" in Levels.unlocks() and Levels.unlocks().size() == D.STARTER.size() + 1, "an unlock is kept for later runs")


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
	# A move aimed at an ally follows it as it walks, and the followers settle beside it.
	var trail := empty()
	var room2: Dictionary = trail.rooms[3]
	var lead_u: Dictionary = trail._add_unit("guard", room2.lo + Vector2(1.5, 1.5))
	var tails: Array = []
	for i in 6:
		tails.append(trail._add_unit("archer", room2.hi - Vector2(1.5 + i * 1.1, 1.5)).id)
	trail.order(tails, "move", lead_u.pos, lead_u.id)
	trail.order([lead_u.id], "move", room2.centre)
	run(trail, 7.0)
	var spots: Array = trail.units.map(func(x: Dictionary) -> Vector2: return x.pos)
	run(trail, 1.0)
	var trail_drift := 0.0
	for i in trail.units.size():
		trail_drift = maxf(trail_drift, trail.units[i].pos.distance_to(spots[i]))
	expect(tails.all(func(id: int) -> bool: return trail.find(id).order.target == lead_u.id and trail.find(id).pos.distance_to(lead_u.pos) < 3.5), "a right-click on a troop sends the selection after it, wherever it walks")
	expect(trail_drift < 0.001, "followers wait beside it without jostling (drift %.4f)" % trail_drift)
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
		sim2._add_unit("archer", sim2.rooms[-1].centre + Vector2(0, i * 0.8 - 2.0))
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


func check_hive() -> void:
	var sim := empty()
	for i in 5:
		sim._queue.append("basic")
	sim.state = "wave"
	run(sim, 90.0)
	expect(sim.bugs.is_empty() and sim.hive_hp > D.HIVE_HP * 0.9, "the hive's cannon kills a few bugs alone")
	var bit := empty()
	for i in 40:
		bit._queue.append("basic")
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
		lost._queue.append("basic")
	lost.state = "wave"
	run(lost, 90.0)
	expect(lost.state == "lost", "the hive at 0 hit points ends the run")


func check_gacha() -> void:
	var sim := fresh(5)
	expect(sim.rooms.all(func(r: Dictionary) -> bool: return r.coins == D.START_COINS), "every room brings its own coins")
	expect(sim.roll(1) and sim.coins_in(1) == D.START_COINS - 1 and sim.coins_in(0) == D.START_COINS, "a roll spends one of that room's coins")
	expect(not sim.units.is_empty() and sim.units.all(func(u: Dictionary) -> bool: return u.room == 1), "a roll drops troops into that room only")
	var had: int = sim.chips
	sim.exchange(1)
	expect(sim.chips - had >= D.EXCHANGE[0] and sim.chips - had <= D.EXCHANGE[1] and sim.coins_in(1) == 0, "a coin exchanges for 500 to 1500 chips")
	expect(not sim.roll(1) and not sim.exchange(1) and sim.roll(2), "a room out of coins cannot roll, another still can")
	var rolls: Array = []
	for seed: int in [11, 12, 13]:
		var t := fresh(seed)
		for r in 5:
			t.roll(r)
		var mix: Array = []
		for r in 5:
			mix.append(",".join(t.units.filter(func(u: Dictionary) -> bool: return u.room == r).map(func(u: Dictionary) -> String: return u.kind)))
		rolls.append(mix)
	expect(rolls.any(func(mix: Array) -> bool: return mix.any(func(m: String) -> bool: return m != mix[0])), "rooms roll different troops")
	sim.chips = 1500
	var n := sim.units.size()
	expect(sim.summon(1, 3) and sim.chips == 500 and sim.units.size() == n + 1 and sim.units[-1].champion and sim.units[-1].room == 3, "1000 chips roll a great hero into the chosen room")
	expect(sim.summon(0, 0) and sim.chips == 0, "500 chips roll a hero")
	expect(not sim.summon(0, 0), "no chips, no hero")
	sim.chips = D.SHOP.guard + D.SHOP.mechanic
	expect(sim.buy("guard", 3) and sim.units[-1].kind == "guard" and sim.units[-1].room == 3, "chips buy a chosen troop for one room")
	expect(sim.buy("mechanic", 3) and sim.units[-1].kind == "mechanic" and sim.chips == 0, "chips buy a builder")
	expect(not sim.buy("glue", 3), "turrets are not for sale; builders make them")
	var r := fresh(9)
	r.roll(0)
	var army := r.units.size()
	r._end_round()
	expect(r.coins_in(0) == D.START_COINS - 1 + D.COINS_PER_ROUND and r.coins_in(4) == D.START_COINS + D.COINS_PER_ROUND and r.round == 2, "each cleared round pays every room two coins, and unspent ones carry over")
	expect(r.units.size() == army and not D.ARMY_RESETS, "armies are kept between rounds in a run")
	r.pick(0)
	expect(r.chips == D.CHIPS_PER_ROUND[0] + D.CHIPS_PER_ROUND[1] * 6, "each build phase pays chips for every room")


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
	sim.bugs.append({"id": 998, "kind": "basic", "pos": t.pos + Vector2(1.0, 0), "hp": 500.0, "max_hp": 500.0, "cd": 0.0, "stun": 5.0, "slow": 0.0, "slow_t": 0.0, "target": -1, "taunt": -1, "taunt_t": 0.0, "passed": 9, "aim": 0.0, "look": 0, "biting": false})
	run(sim, 3.0)
	expect(sim.bugs[0].hp == 500.0, "a mortar cannot hit bugs right next to it")
	sim.bugs.clear()
	sim.state = "wave"
	sim._queue = ["basic"]
	sim._spawn_t = 999.0
	run(sim, D.UNITS.bombardier.ability.life)
	expect(sim.turrets.filter(func(x: Dictionary) -> bool: return x.kind == "mortar").is_empty(), "a built turret falls when its time is up")


func a_bug(sim: Squad, at: Vector2, hp := 1e6) -> Dictionary:
	var b := {"id": sim._id(), "kind": "basic", "pos": at, "hp": hp, "max_hp": hp, "cd": 9.0, "stun": 0.0, "slow": 0.0, "slow_t": 0.0, "target": -1, "taunt": -1, "taunt_t": 0.0, "passed": 0, "aim": 0.0, "look": 0, "biting": false}
	sim.bugs.append(b)
	sim._index()
	sim._fill_buckets()
	return b


func check_packs() -> void:
	for id: String in ["humans", "beasts"]:
		expect(id in D.PACK_IDS, "the %s pack loads" % id)
	for kind: String in ["guard", "archer", "howitzer"]:
		expect(D.UNITS.has(kind), "the %s loads from its pack" % kind)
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
	var all := fresh(2)
	expect(all.bundles().size() >= D.BUNDLES.values().filter(func(b: Dictionary) -> bool: return b.from <= 1).size(), "with everything unlocked every first-round bundle can drop")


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
	w.roll(0)
	w.ready()
	var u: Dictionary = w.units.filter(func(x: Dictionary) -> bool: return D.stats(x.kind).get("paths", []).size() > 1)[0]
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


## Test-only kinds for crossing rooms, so these rules are checked whatever the packs hold.
const TEST_KINDS := {
	"test_hauler": {"emoji": "🚁", "name": "Hauler", "pack": "humans", "hp": 300.0, "dmg": 0.0, "rate": 1.0, "range": 0.5, "speed": 6.0, "r": 0.6, "role": "melee", "air": true, "carry": 6},
	"test_trooper": {"emoji": "💂", "name": "Trooper", "pack": "humans", "hp": 200.0, "dmg": 10.0, "rate": 1.0, "range": 0.3, "speed": 3.0, "r": 0.45, "role": "melee"},
	"test_nest": {"emoji": "🪺", "name": "Nest", "pack": "beasts", "hp": 400.0, "dmg": 0.0, "rate": 1.0, "range": 0.5, "speed": 0.0, "r": 0.6, "role": "melee", "passive": {"name": "creep", "radius": 3, "rate": 0.5}},
	"test_beast": {"emoji": "🐺", "name": "Beast", "pack": "beasts", "hp": 200.0, "dmg": 10.0, "rate": 1.0, "range": 0.3, "speed": 4.0, "r": 0.45, "role": "melee"},
	"test_heartwood": {"emoji": "🌳", "name": "Heartwood", "pack": "plants", "hp": 600.0, "dmg": 0.0, "rate": 1.0, "range": 0.5, "speed": 0.0, "r": 0.6, "role": "melee", "passive": {"name": "root"}},
	"test_plant": {"emoji": "🌿", "name": "Plant", "pack": "plants", "hp": 200.0, "dmg": 10.0, "rate": 1.0, "range": 0.3, "speed": 3.0, "r": 0.45, "role": "melee", "bark": 60.0, "ability": {"name": "hop", "cd": 8.0, "range": 6.0}},
}


func check_crossing() -> void:
	for k: String in TEST_KINDS:
		D.UNITS[k] = TEST_KINDS[k]
	check_airlift()
	check_creep()
	check_roots()
	check_bark()
	for k: String in TEST_KINDS:
		D.UNITS.erase(k)
	if D.UNITS.has("hauler"):
		expect(int(D.UNITS.hauler.get("carry", 0)) > 0 and D.UNITS.hauler.get("air", false), "the Hauler flies and carries")
	if D.UNITS.has("nurse"):
		var sim := empty()
		var n := sim._add_unit("nurse", sim.rooms[2].centre, 1, 2)
		run(sim, 2.0)
		expect(n.air and sim.on_creep(n.pos), "a flying nurse spreads creep on the floor under it")
	if D.UNITS.has("hauler"):
		var sim := empty()
		var h := sim._add_unit("hauler", sim.rooms[2].centre, 1, 2)
		var b := a_bug(sim, h.pos + Vector2(0.5, 0))
		run(sim, 1.0)
		expect(b.hp == 1e6 and h.cd <= 0.0, "a transport never attacks")
	if D.UNITS.has("heartwood"):
		expect(Squad.has_trait(D.UNITS.heartwood, "root"), "the Heartwood roots its room")


func check_airlift() -> void:
	var sim := empty()
	var c: Vector2 = sim.rooms[0].centre
	var h := sim._add_unit("test_hauler", c + Vector2(0, -2), 1, 0)
	var crew: Array = []
	for i in 7:
		crew.append(sim._add_unit("test_trooper", c + Vector2(i * 0.6 - 2.0, 2), 1, 0))
	expect(sim.slots("test_trooper") == 1 and sim.slots("test_hauler") == 2, "a troop takes one slot, a big body two")
	sim.order(crew.map(func(u: Dictionary) -> int: return u.id), "board", h.pos, h.id)
	run(sim, 4.0)
	expect(h.cargo.size() == 6 and sim.cargo_slots(h) == 6, "ground units walk to a transport and fill its six slots")
	expect(h.cargo.all(func(p: Dictionary) -> bool: return not sim.units.has(p) and sim.find(p.id).is_empty()), "passengers leave the board")
	expect(sim.units.filter(func(u: Dictionary) -> bool: return u.kind == "test_trooper").size() == 1, "the seventh finds it full")
	var to: Vector2 = sim.rooms[2].centre
	sim.order([h.id], "move", to)
	run(sim, 6.0)
	expect(h.pos.distance_to(to) < 0.5, "the transport flies over the halls to another room")
	var riders: Array = h.cargo.duplicate()
	expect(sim.unload(h.id), "unload over a room's floor")
	expect(h.cargo.is_empty() and riders.all(func(p: Dictionary) -> bool: return p.room == 2 and sim.room_at(p.pos) == 2 and sim.units.has(p)), "passengers drop into the room under it and belong to it")
	sim.order([h.id], "move", (sim.rooms[2].hi + sim.rooms[3].lo) / 2.0)
	run(sim, 3.0)
	var g: Dictionary = riders[0]
	sim.order([h.id], "load", g.pos, g.id)
	run(sim, 3.0)
	expect(h.cargo.has(g), "a transport flies to a unit and loads it")
	sim.order([h.id], "move", (sim.rooms[2].hi + sim.rooms[3].lo) / 2.0 + Vector2(0, 0.0))
	run(sim, 3.0)
	expect(sim.room_at(h.pos) < 0 and not sim.unload(h.id), "nothing unloads over a hall")
	h.hp = 0.0
	sim._reap()
	expect(sim.units.has(g) and sim.room_at(g.pos) == g.room and g.room in [2, 3], "a fallen transport drops its riders into the nearest room")


func check_creep() -> void:
	var sim := empty()
	var r1: Dictionary = sim.rooms[1]
	var n1 := sim._add_unit("test_nest", Vector2(r1.lo.x + 1.5, r1.centre.y), 1, 1)
	var n2 := sim._add_unit("test_nest", sim.rooms[3].centre, 1, 3)
	run(sim, 3.0)
	var cells := 0
	var stray := 0
	for i in sim.creep.size():
		if sim.creep[i] == 1:
			cells += 1
			if sim.region[i] < 0 or sim.ground[i] != 1:
				stray += 1
	expect(sim.on_creep(n1.pos) and sim.on_creep(n2.pos) and cells > 20, "creep spreads from where a creep beast stands")
	expect(stray == 0 and not sim.on_creep(n1.pos + Vector2(-2, 0)), "only onto its own room's floor, never the hall")
	expect(not sim.on_creep(n1.pos + Vector2(5, 0)), "and only out to its radius")
	var ver := sim.creep_ver
	sim.add_room("hall")
	expect(sim.on_creep(n1.pos) and sim.on_creep(n2.pos) and sim.creep.count(1) == cells and sim.creep_ver > ver, "creep stays put when a room is added")
	var b := sim._add_unit("test_beast", n1.pos + Vector2(1, 0), 1, 1)
	var t := sim._add_unit("test_trooper", n1.pos + Vector2(1, 1), 1, 1)
	b.hp = b.max_hp * 0.5
	run(sim, 1.0)
	expect(b.hp > b.max_hp * 0.5 + 1.0, "beasts heal on creep")
	var x0: float = b.pos.x
	sim.order([b.id], "move", n1.pos + Vector2(2.5, 0))
	sim.step()
	expect(b.pos.x - x0 > D.stats("test_beast").speed * Squad.DT * 1.2, "and walk faster on it")
	run(sim, 1.0)
	var spot: Vector2 = n2.pos + Vector2(1, 1)
	expect(not sim.tunnel(t.id, spot), "a non-beast can't tunnel")
	expect(not sim.tunnel(b.id, sim.rooms[2].centre), "a tunnel needs creep at the far end")
	expect(sim.tunnel(b.id, spot), "a beast on creep tunnels to creep in another room")
	expect(not sim.units.has(b) and sim.find(b.id).is_empty(), "underground it is off the board")
	var trip: float = sim.away[0].time
	run(sim, trip - 0.2)
	expect(not sim.units.has(b), "the trip takes distance / tunnel speed")
	run(sim, 0.4)
	expect(sim.units.has(b) and b.room == 3 and b.pos.distance_to(spot) < 1.0, "it surfaces there, in that room")


func check_roots() -> void:
	var sim := empty()
	var hw0 := sim._add_unit("test_heartwood", sim.rooms[0].centre, 1, 0)
	var hw2 := sim._add_unit("test_heartwood", sim.rooms[2].centre, 1, 2)
	var p := sim._add_unit("test_plant", sim.rooms[0].centre + Vector2(2, 0), 1, 0)
	var g := sim._add_unit("test_trooper", sim.rooms[0].centre + Vector2(-2, 0), 1, 0)
	sim.step()
	expect(sim.rooted(0) and sim.rooted(2) and not sim.rooted(1), "a Heartwood roots its room")
	expect(not sim.regrow(p.id, 1), "regrow needs a rooted room at the far end")
	expect(not sim.regrow(g.id, 2) and not sim.regrow(hw0.id, 2), "only plants regrow, and a Heartwood stays rooted")
	p.bark = 0.0
	expect(sim.regrow(p.id, 2), "a plant in a rooted room regrows into another")
	run(sim, D.REGROW_TIME - 0.1)
	expect(not sim.units.has(p), "it is gone while it regrows")
	run(sim, 0.2)
	expect(sim.units.has(p) and p.room == 2 and p.pos.distance_to(hw2.pos) < 2.5, "then sprouts by that room's Heartwood")
	expect(is_equal_approx(p.bark, p.max_bark * 0.5), "with half its bark")
	expect(not sim.regrow(p.id, 0), "and can't regrow again for a while")
	sim.units.erase(hw2)
	sim._index()
	sim.step()
	expect(not sim.rooted(2), "a room with no Heartwood is not rooted")
	# Seed hop: through a hall into the next room.
	var hop := sim._add_unit("test_plant", Vector2(sim.rooms[1].hi.x - 0.5, sim.rooms[1].centre.y), 1, 1)
	var to := Vector2(sim.rooms[2].lo.x + 0.8, sim.rooms[1].centre.y)
	expect(sim.cast(hop.id, to) and hop.room == 2 and hop.pos.distance_to(to) < 0.1, "seed hop crosses a hall into the next room")
	var far := sim._add_unit("test_plant", sim.rooms[3].centre, 1, 3)
	expect(sim.cast(far.id, sim.rooms[3].centre + Vector2(0, 9)) and far.room == 3 and sim.room_at(far.pos) == 3, "a hop off the floor lands inside its own room")


func check_bark() -> void:
	var sim := empty()
	var p := sim._add_unit("test_plant", sim.rooms[1].centre, 1, 1)
	expect(p.max_bark == 60.0 and p.bark == 60.0, "a unit with bark starts with it full")
	sim._hurt_squad(p, 40.0)
	expect(p.hp == p.max_hp and is_equal_approx(p.bark, 20.0), "bark takes damage first")
	sim._hurt_squad(p, 30.0)
	expect(p.bark == 0.0 and is_equal_approx(p.hp, p.max_hp - 10.0), "and HP takes the rest")
	run(sim, D.BARK_DELAY - 0.5)
	expect(p.bark == 0.0, "bark waits after a hit")
	run(sim, 1.5)
	expect(p.bark > 0.0 and p.bark < p.max_bark, "then regrows")
	run(sim, 1.0 / D.BARK_RATE)
	expect(p.bark == p.max_bark, "up to full")


func check_runs() -> void:
	if "full" in OS.get_cmdline_user_args():
		var played := play(Bot.new(true), 4, 3600.0)
		print("bot: %s at round %d, %d rooms, %d units, hive %d, %d s" % [played.state, played.round, played.rooms.size(), played.units.size(), played.hive_hp, played.tick / Squad.TICK_HZ])
		expect(played.state == "won", "the scripted squad holds every round")
	var idle := play(Bot.new(false), 4)
	print("idle: %s at round %d" % [idle.state, idle.round])
	expect(idle.state == "lost", "a squad nobody plays loses")
	var a := play(Bot.new(true), 7, 200.0)
	var b := play(Bot.new(true), 7, 200.0)
	expect(a.tick == b.tick and a.units.size() == b.units.size() and a.bugs.size() == b.bugs.size() and a.chips == b.chips and a.rooms.map(func(r: Dictionary) -> String: return r.id) == b.rooms.map(func(r: Dictionary) -> String: return r.id), "the same seed plays the same way")


func play(bot: Bot, game_seed: int, seconds := 1800.0) -> Squad:
	var sim := Squad.new()
	sim.start(game_seed)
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
	expect(sim.state == "draft", "a run opens on the room draft")
	sim.draft[0] = "hall"
	await tap_action(v, "draft:0")
	expect(sim.rooms.size() == 1 and sim.rooms[0].id == "hall" and sim.state == "build", "a draft card adds its room")
	v._take_events()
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
	for k in 12:
		if sim.units.all(func(u: Dictionary) -> bool: return u.pos.distance_to(goal) > 1.8):
			break
		goal = sim.rooms[0].lo + Vector2(1.5 + k, 1.5)
	await mouse(v, MOUSE_BUTTON_RIGHT, hud(v, goal), true)
	await mouse(v, MOUSE_BUTTON_RIGHT, hud(v, goal), false)
	expect(sim.units.all(func(u: Dictionary) -> bool: return u.order.type == "move" and u.order.target == -1 and u.order.at.distance_to(goal) < 3.0), "a right-click on open floor moves the selection")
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
	await tap_action(v, "hold")
	expect(sim.units.all(func(u: Dictionary) -> bool: return u.order.type == "hold"), "the command card's Hold button holds")
	var archer: Dictionary = sim.units.filter(func(u: Dictionary) -> bool: return u.kind == "archer")[0]
	v.selected = [archer.id]
	await key(KEY_Q, false)
	expect(v.mode == "cast", "Q on an aimed ability waits for a spot")
	await mouse(v, MOUSE_BUTTON_LEFT, hud(v, archer.pos + Vector2(2, 0)), true)
	await mouse(v, MOUSE_BUTTON_LEFT, hud(v, archer.pos + Vector2(2, 0)), false)
	expect(archer.ab > 0.0 and sim.zones.size() == 1, "the click casts it there")
	sim.rooms[0].coins = 2
	var before := sim.units.size()
	await tap_action(v, "roll")
	expect(sim.coins_in(0) == 1 and sim.units.size() > before, "the Roll button drops troops straight away")
	var chips0: int = sim.chips
	await tap_action(v, "exchange")
	expect(sim.coins_in(0) == 0 and sim.chips - chips0 >= D.EXCHANGE[0], "Exchange turns a coin into chips")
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
	sim.add_room("hall")
	v._take_events()
	expect(v.focus_room() == 1, "a new room takes the focus")
	await key(KEY_TAB, false)
	expect(v.focus_room() == 0, "Tab cycles the focused room")
	await tap_action(v, "focus:1")
	expect(v.focus_room() == 1, "a room's coin badge focuses it")
	var in_one := sim.units.filter(func(u: Dictionary) -> bool: return u.room == 1).size()
	await tap_action(v, "roll")
	expect(sim.coins_in(1) == D.START_COINS - 1 and sim.units.filter(func(u: Dictionary) -> bool: return u.room == 1).size() > in_one, "Roll spends the focused room's coin into that room")
	# The end screen offers locked kinds; a pick is kept.
	v.unlocked = ["guard", "archer"]
	sim.state = "lost"
	await process_frame
	await process_frame
	var picked := []
	v.unlock.connect(func(k: String) -> void: picked.append(k))
	expect(v._offer.size() == D.UNLOCK_OFFER and v._picks_left == sim.unlock_picks(), "a finished run offers unlocks")
	var first: String = v._offer[0]
	await tap_action(v, "unlock:" + first)
	expect(picked == [first] and first in v.unlocked, "picking one unlocks it")
	v.queue_free()


## Crossing rooms through the real view: right-click a transport to board it, R unloads; R then a
## click tunnels a beast; R then a click on a rooted room regrows a plant.
func check_crossing_controls() -> void:
	for k: String in TEST_KINDS:
		D.UNITS[k] = TEST_KINDS[k]
	var v: Node2D = View.new()
	root.add_child(v)
	await process_frame
	v.restart(5)
	v.paused = true
	var sim: Squad = v.sim
	sim.draft[0] = "hall"
	sim.pick(0)
	sim.add_room("hall")
	sim.add_room("hall")
	v._take_events()
	sim.units.clear()
	var c0: Vector2 = sim.rooms[0].centre
	var h := sim._add_unit("test_hauler", c0 + Vector2(0, -2), 1, 0)
	var crew: Array = [sim._add_unit("test_trooper", c0 + Vector2(-1, 2), 1, 0), sim._add_unit("test_trooper", c0 + Vector2(1, 2), 1, 0)]
	v.look_at_tile(c0)
	v.selected = crew.map(func(u: Dictionary) -> int: return u.id)
	await process_frame
	await mouse(v, MOUSE_BUTTON_RIGHT, hud(v, v._unit_drawn(h)), true)
	await mouse(v, MOUSE_BUTTON_RIGHT, hud(v, v._unit_drawn(h)), false)
	expect(crew.all(func(u: Dictionary) -> bool: return u.order.type == "board" and u.order.target == h.id), "a right-click on a transport boards it")
	run(sim, 3.0)
	expect(h.cargo.size() == 2, "and the units get in")
	v.selected = [h.id]
	await process_frame
	expect(v._hits.any(func(x: Array) -> bool: return x[1] == "cross"), "a transport's card has Unload")
	await key(KEY_R, false)
	expect(h.cargo.is_empty() and crew.all(func(u: Dictionary) -> bool: return sim.units.has(u) and u.room == 0), "R unloads")
	var g: Dictionary = crew[0]
	await mouse(v, MOUSE_BUTTON_RIGHT, hud(v, g.pos), true)
	await mouse(v, MOUSE_BUTTON_RIGHT, hud(v, g.pos), false)
	expect(h.order.type == "load" and h.order.target == g.id, "a transport right-clicking a unit goes to load it")
	sim.units.clear()
	sim._index()
	var n0 := sim._add_unit("test_nest", c0, 1, 0)
	sim._add_unit("test_nest", sim.rooms[1].centre, 1, 1)
	var b := sim._add_unit("test_beast", c0 + Vector2(1, 0), 1, 0)
	run(sim, 2.0)
	v.selected = [b.id]
	await key(KEY_R, false)
	expect(v.mode == "tunnel", "R on a beast on creep waits for a spot")
	var spot: Vector2 = sim.rooms[1].centre + Vector2(1, 0)
	v.look_at_tile(spot)
	await mouse(v, MOUSE_BUTTON_LEFT, hud(v, spot), true)
	await mouse(v, MOUSE_BUTTON_LEFT, hud(v, spot), false)
	expect(v.mode == "" and not sim.units.has(b) and sim.away.size() == 1, "the click on creep in another room tunnels there")
	sim.units.erase(n0)
	sim._add_unit("test_heartwood", sim.rooms[0].centre, 1, 0)
	sim._add_unit("test_heartwood", sim.rooms[2].centre, 1, 2)
	var p := sim._add_unit("test_plant", sim.rooms[0].centre + Vector2(2, 0), 1, 0)
	sim.step()
	v.selected = [p.id]
	await key(KEY_R, false)
	expect(v.mode == "regrow", "R on a plant in a rooted room waits for a room")
	v.look_at_tile(sim.rooms[2].centre)
	await mouse(v, MOUSE_BUTTON_LEFT, hud(v, sim.rooms[2].centre + Vector2(2, 2)), true)
	await mouse(v, MOUSE_BUTTON_LEFT, hud(v, sim.rooms[2].centre + Vector2(2, 2)), false)
	expect(not sim.units.has(p) and sim.away.any(func(a: Dictionary) -> bool: return a.unit == p and a.room == 2), "the click on another rooted room regrows it there")
	await process_frame
	v.queue_free()
	await process_frame
	await process_frame
	for k: String in TEST_KINDS:
		D.UNITS.erase(k)


## Pixel art from a scratch folder under user://: a kind with a PNG draws at its canvas size times
## the texel, on the art grid; a kind without one falls back to its emoji; flyers hover.
func check_pixel_art() -> void:
	var dir := "user://pixel_check/"
	DirAccess.make_dir_recursive_absolute(dir)
	for f: Array in [["guard", 16], ["mammoth", 32], ["bat", 16]]:
		var img := Image.create(f[1], f[1], false, Image.FORMAT_RGBA8)
		img.fill(Color.RED)
		img.save_png(dir + f[0] + ".png")
	var was := Sprites.pixel_dir
	Sprites.pixel_dir = dir
	Sprites.forget()
	var r := Sprites.pixel_rect("guard", Vector2(100.4, 51.0))
	expect(Sprites.pixel("guard") != null and r.size == Vector2(16, 16) * Sprites.TEXEL and r.size.x == View.TILE, "a 16 px sprite draws one tile wide")
	expect(is_equal_approx(fposmod(r.position.x, Sprites.TEXEL), 0.0) and is_equal_approx(fposmod(r.position.y, Sprites.TEXEL), 0.0), "and lands on the art grid")
	expect(Sprites.dims("mammoth", 1.0) == Vector2.ONE * 2.0 * View.TILE, "a 32 px sprite draws two tiles wide, whatever its body radius")
	expect(Sprites.pixel("archer") == null and Sprites.dims("archer", 77.0) == Vector2.ONE * 77.0 and Sprites.glyph("archer") != "", "a kind with no pixel art falls back to its emoji")
	expect(View.levels_for(1.0).has(1.0) and View.levels_for(1.5).all(func(z: float) -> bool: return is_equal_approx(z * View.T * 1.5, roundf(z * View.T * 1.5))), "every zoom step keeps an art pixel whole on screen")
	var v: Node2D = View.new()
	root.add_child(v)
	await process_frame
	v.restart(3)
	v.paused = true
	v.sim.pick(0)
	v.sim.units.clear()
	var bat: Dictionary = v.sim._add_unit("bat", v.sim.rooms[0].centre, 1, 0)
	var drawn: Vector2 = v._unit_drawn(bat)
	expect(bat.air and bat.pos.y - drawn.y >= v.LIFT * v.T / v.TILE, "a flyer is drawn hovering over its shadow")
	expect(v._unit_under(drawn).get("id", -1) == bat.id, "a click on a flyer where it is drawn picks it")
	await process_frame
	v.queue_free()
	Sprites.pixel_dir = was
	Sprites.forget()
	for f: String in ["guard", "mammoth", "bat"]:
		DirAccess.remove_absolute(dir + f + ".png")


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
