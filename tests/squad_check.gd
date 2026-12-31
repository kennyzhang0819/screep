extends SceneTree
## Squad defense: rules in the sim, then RTS controls through the real view.
## godot --headless --path . -s tests/squad_check.gd            (about four minutes; `part=` and `kit=` run shares side by side, under one)
## godot --headless --path . -s tests/squad_check.gd -- full    (adds a whole scripted run, ~20 min)

const Home := preload("res://tests/home.gd")
const Squad := preload("res://sim/squad.gd")
const D := preload("res://sim/squad_defs.gd")
const Ui := preload("res://view/ui.gd")
const Bot := preload("res://sim/squad_bot.gd")
const View := preload("res://view/squad_view.gd")
const Fluent := preload("res://view/fluent.gd")
const Sprites := preload("res://view/sprites.gd")
const Rich := preload("res://view/rich.gd")
const Flair := preload("res://view/flair.gd")
const Pix := preload("res://view/pix.gd")
const Settings := preload("res://view/settings.gd")
const Brief := preload("res://view/rounds_brief.gd")
const Horde := preload("res://sim/horde.gd")
const Letters := preload("res://view/font.gd")
const Words := preload("res://view/words.gd")
const Chain := preload("res://tests/chain.gd")

const KITS := [preload("res://tests/kits/humans.gd"), preload("res://tests/kits/beasts.gd"), preload("res://tests/kits/plants.gd"),
	preload("res://tests/kits/humans_more.gd"), preload("res://tests/kits/humans_heroes.gd"), preload("res://tests/kits/beasts_more.gd"), preload("res://tests/kits/beasts_heroes.gd"), preload("res://tests/kits/plants_more.gd"), preload("res://tests/kits/plants_heroes.gd"), preload("res://tests/kits/specials.gd"), preload("res://tests/kits/specials_more.gd")]
var failures := 0


func _initialize() -> void:
	# `-- part=field`, `part=horde`, `part=rules`, `part=runs`, `part=kits` and `part=view` each run a share, so they can go side by side.
	var part := ""
	var only := "" # `kit=beasts_more` with part=kits runs that file of tests/kits alone
	for a in OS.get_cmdline_user_args():
		if a.begins_with("part="):
			part = a.trim_prefix("part=")
		if a.begins_with("kit="):
			only = a.trim_prefix("kit=")
	Home.deal()
	if part in ["", "field"]:
		check_layouts()
		check_map()
		check_behind_walls()
		check_kills()
		check_draft()
		check_shelved()
		check_artifacts()
		check_features()
		check_unlocks()
		check_orders()
		check_fighting()
		check_micro()
		check_own_targets()
		check_following()
		check_round_holders()
		check_walls()
	if part in ["", "horde"]:
		check_waves()
		check_burst()
		check_solid()
		check_micro_in_battle()
		check_crowd()
		check_hive()
	if part in ["", "rules"]:
		check_gacha()
		check_menu()
		check_abilities()
		check_roles()
		check_heroes()
		check_energy()
		check_brutes()
		check_horde()
		check_mobile()
		check_hits()
		check_grounded()
		check_turrets()
		check_packs()
		check_paths()
		check_words()
		check_modes()
		check_passives()
		check_crossing()
	if part in ["", "runs"]:
		check_runs()
	if part in ["", "kits"]:
		for k: GDScript in KITS:
			if only == "" or k.resource_path.get_file().get_basename() == only:
				k.check(self)
	if part in ["", "view"]:
		await check_controls()
		await check_selection()
		await check_enemy_card()
		await check_structure_cards()
		await check_structure_controls()
		await check_target_rings()
		await check_shop()
		await check_aiming()
		await check_shortcuts()
		await check_crossing_controls()
		await check_pixel_art()
		await check_rich_art()
		await check_title()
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
	sim.units.clear()
	var ids: Array = []
	ids.resize(n)
	ids.fill(layout)
	Chain.lay(sim, ids)
	sim.rng.seed = game_seed
	sim.rng.randi()
	sim.draft.clear()
	sim.state = "build"
	sim.chips = 2500
	sim.hive_cd = INF # the crystal would meddle everywhere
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
	expect(D.ROOM_IDS.size() >= 12, "there are at least twelve room layouts")
	for id: String in D.ROOM_IDS:
		var lay: Dictionary = D.ROOMS[id]
		var rows: Array = lay.rows
		var even := rows.all(func(r: String) -> bool: return r.length() == lay.size.x)
		expect(even and lay.size == D.ROOM_SIZE and lay.size.y % 2 == 1, "%s: it is the size of every room" % id)
		expect(rows.all(func(r: String) -> bool: return r.replace("#", "").replace(".", "") == ""), "%s: only floor and rock" % id)
		check_ways(id, rows)
		var mid: int = lay.size.y / 2
		var open := true
		for i in range(-(D.HALL / 2), D.HALL / 2 + 1):
			open = open and String(rows[mid + i])[0] == "." and String(rows[mid + i])[-1] == "."
			open = open and String(rows[0])[lay.size.x / 2 + i] == "." and String(rows[-1])[lay.size.x / 2 + i] == "."
		# Straight outline: rock on an edge is a wall standing out into the room, never a stepped corner.
		var corners := [rows[0][0], rows[0][-1], rows[-1][0], rows[-1][-1]].all(func(ch: String) -> bool: return ch == ".")
		expect(corners, "%s: its outline is a plain rectangle" % id)
		expect(open, "%s: the middle of each side is open for the halls" % id)
		var clear := true
		for y in lay.size.y:
			for x in lay.size.x:
				clear = clear and (rows[y][x] == "." or Vector2(x, y).distance_to(Vector2(lay.size / 2)) > 2.9)
		expect(clear, "%s: nothing stands in the middle, where troops land" % id)
		var sim := fresh(1, [], id, 2)
		expect(sim.flow_at(sim.nest) < INF, "%s: bugs can walk from the nest to the hive through it" % id)
		var on_lane := true
		for r: Dictionary in sim.rooms:
			on_lane = on_lane and sim.flow_at(r.centre) < INF and sim.room_at(r.centre) == sim.rooms.find(r)
			var c := Vector2i(int(r.lo.x), Chain.ROW)
			on_lane = on_lane and sim.walkable(c - Vector2i(1, 0)) and sim.walkable(c) and sim.walkable(Vector2i(int(r.hi.x), Chain.ROW))
		expect(on_lane, "%s: halls meet the middle of each side and its centre is floor" % id)


func check_kills() -> void:
	var sim := fresh()
	sim.state = "wave"
	sim._queue = ["basic"]
	sim._spawn_t = 1e9
	for i in 3:
		a_bug(sim, sim.nest)
	sim.bugs[0].hp = 0.0
	sim.bugs[1].hp = 0.0
	run(sim, 0.1)
	expect(sim.kills == 2 and sim.bugs.size() == 1, "fallen zombies are counted (%d)" % sim.kills)
	sim._end_round()
	expect(sim.kills == 2, "and the count lasts the run")
	sim.start(2)
	expect(sim.kills == 0, "a new run counts from nothing")


## A troop behind a wall holds nobody up: a zombie on the other side goes on along its way or finds the way
## round, and one that is taunted comes round to whoever taunts it.
func check_behind_walls() -> void:
	for id: String in D.ROOM_IDS:
		var rows: Array = D.ROOMS[id].rows
		var pairs: Array = []
		for y in range(1, rows.size() - 1):
			for x in range(1, String(rows[0]).length() - 1):
				for d: Vector2i in [Vector2i(1, 0), Vector2i(0, 1)]:
					var a := Vector2i(x, y)
					var b := a + d
					var thick := 0
					while b.x < String(rows[0]).length() and b.y < rows.size() and rows[b.y][b.x] == "#":
						b += d
						thick += 1
					if rows[y][x] == "." and thick in [1, 2] and b.x < String(rows[0]).length() and b.y < rows.size():
						pairs.append([a, b])
						pairs.append([b, a])
		var stuck: Array = []
		var lost: Array = []
		var i := 0
		for q: Array in pairs:
			i += 1
			if i % maxi(1, pairs.size() / 8) != 0:
				continue
			for pull: bool in [false, true]:
				var sim := fresh(1, [], id, 1)
				var lo := Vector2(sim.rooms[0].lo)
				var u := sim._add_unit("guard", lo + Vector2(q[0]) + Vector2(0.5, 0.5), 1, 0)
				u.pos = lo + Vector2(q[0]) + Vector2(0.5, 0.5)
				u.hp = 1e9
				u.max_hp = 1e9
				sim.order([u.id], "hold")
				sim.state = "wave"
				sim._queue = ["basic"]
				sim._spawn_t = 1e9
				var b := a_bug(sim, lo + Vector2(q[1]) + Vector2(0.5, 0.5))
				b.kind = ["basic", "brute", "hulk"][i % 3]
				if pull:
					b.taunt = u.id
					b.taunt_t = 1e6
				var from := sim.flow_at(b.pos)
				var bit := false
				for t in Squad.TICK_HZ * (35 if pull else 15):
					sim.step()
					sim.events.clear()
					bit = bit or b.biting
					if bit or not pull and sim.flow_at(b.pos) < from - 3.0:
						break
				if pull and not bit:
					lost.append([b.kind, q[1]])
				elif not pull and not bit and sim.flow_at(b.pos) > from - 3.0:
					stuck.append([b.kind, q[1]])
		expect(stuck.is_empty(), "%s: a troop behind a wall holds no zombie at it %s" % [id, stuck])
		expect(lost.is_empty(), "%s: and a taunt draws it round the wall %s" % [id, lost])


## Every floor cell lies in some 3 by 3 of floor, and the biggest zombie can walk from any of those to any other.
func check_ways(id: String, rows: Array) -> void:
	var wide := {} # middles of a 3 by 3 of floor
	var roomy := {}
	var floors := 0
	var close := 0
	for y in D.ROOM_SIZE.y:
		for x in D.ROOM_SIZE.x:
			if rows[y][x] != "#":
				floors += 1
				close += 1 if Vector2(x, y).distance_to(Vector2(D.ROOM_SIZE / 2)) <= 5.0 else 0
			if x in [0, D.ROOM_SIZE.x - 1] or y in [0, D.ROOM_SIZE.y - 1]:
				continue
			var around: Array = range(9).map(func(i: int) -> Vector2i: return Vector2i(x + i % 3 - 1, y + i / 3 - 1))
			if around.all(func(c: Vector2i) -> bool: return rows[c.y][c.x] != "#"):
				wide[Vector2i(x, y)] = true
				for c: Vector2i in around:
					roomy[c] = true
	expect(roomy.size() == floors, "%s: no narrow or dead pockets (%d cells)" % [id, floors - roomy.size()])
	expect(close >= 40, "%s: floor for an army round its middle (%d cells)" % [id, close])
	var todo: Array = [Vector2i(1, D.ROOM_SIZE.y / 2)]
	var seen := {todo[0]: true}
	while not todo.is_empty():
		var c: Vector2i = todo.pop_back()
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if wide.has(c + d) and not seen.has(c + d):
				seen[c + d] = true
				todo.append(c + d)
	expect(wide.has(Vector2i(1, D.ROOM_SIZE.y / 2)) and seen.size() == wide.size(), "%s: a hulk can walk all of it" % id)
	expect(D.run_bugs().all(func(k: String) -> bool: return D.BUGS[k].r <= 1.5), "no zombie is wider than the narrowest way")


## The run's map: from the nest in one corner round the edge, then into the base in the middle.
func check_map() -> void:
	for game_seed in 6:
		var sim := Squad.new()
		sim.start(game_seed)
		var c := sim.hive
		var side := func(p: Vector2) -> Vector2i: return Vector2i(roundi((p.x - c.x) / (D.ROOM_SIZE.x + D.HALL)), roundi((p.y - c.y) / (D.ROOM_SIZE.y + D.HALL)))
		var where: Array = [sim.nest] + range(7, -1, -1).map(func(i: int) -> Vector2: return (sim.rooms[i].lo + sim.rooms[i].hi) / 2.0)
		expect(where.map(side) == [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(0, 0)], "the rooms go round the base and into it (%s)" % [where.map(side)])
		var far := INF
		var falls := true
		for p: Vector2 in [sim.nest] + range(7, -1, -1).map(func(i: int) -> Vector2: return sim.rooms[i].centre):
			falls = falls and sim.flow_at(p) < far
			far = sim.flow_at(p)
		expect(falls, "and that is the bugs' way")
		# Close a room and nothing gets through.
		for r in range(1, sim.rooms.size()):
			var kept := sim.ground.duplicate()
			for q: Vector2i in sim.rooms[r].cells:
				sim.ground[q.x + q.y * sim.size.x] = 0
			var way := sim._dijkstra(Vector2i(sim.hive.floor()), -1, true)
			expect(way[int(sim.nest.x) + int(sim.nest.y) * sim.size.x] == INF, "every room is on the only way")
			sim.ground = kept
		expect(sim.nest_yard.size == D.ROOM_SIZE and sim.castle.size == D.ROOM_SIZE and sim.halls.size() == 8 and sim.halls.all(func(h: Rect2i) -> bool: return h.size == Vector2i(D.HALL, D.HALL)), "all nine places are one size, the halls all five by five")
	# Allies land in the side rooms and the base, not in the corners.
	var sim := Squad.new()
	sim.start(3)
	sim.chips = 20000
	sim.roll()
	sim.buy("guard")
	sim.summon(0)
	var held := {}
	for u: Dictionary in sim.units:
		held[u.room] = true
		expect(sim.room_at(u.pos) == u.room, "%s lands on its room's floor" % u.kind)
	var got: Array = held.keys()
	got.sort()
	expect(got == [0, 1, 3, 5, 7] and sim.homes() == got, "allies land in the four side rooms and the base (%s)" % [got])
	# In the base's room they walk, build and unload like anywhere.
	sim.units.clear()
	sim._index()
	var base: Dictionary = sim.rooms[0]
	var g := sim._add_unit("guard", base.centre, 1, 0)
	for to: Vector2 in [base.lo + Vector2(1.5, 1.5), base.hi - Vector2(1.5, 1.5), sim.hive]:
		sim.order([g.id], "move", to)
		run(sim, 12.0)
		expect(sim.room_at(g.pos) == 0 and (g.pos.distance_to(to) < 0.6 or to == sim.hive and g.pos.distance_to(sim.hive) > 1.3), "a guard walks to %s in the base's room, round the crystal and the artifacts (%s)" % [to - base.lo, g.pos - base.lo])
	var smith := sim._add_unit("astronaut", sim.rooms[7].centre, 1, 7)
	var spot: Vector2 = Vector2(sim.hive.floor()) + Vector2(-2.5, 3.5)
	expect(sim.cast(smith.id, spot) and sim.turrets[-1].pos == spot, "a turret goes up in the base's room, from any other")
	expect(not sim.can_place(Vector2i(sim.hive.floor()) + Vector2i(1, 1)) and not sim.can_place(sim.vault.position), "but not on the crystal or the artifacts")
	var lift := sim._add_unit("ambulance", sim.rooms[7].centre, 1, 7)
	var rider := sim._add_unit("archer", sim.rooms[7].centre, 1, 7)
	sim.order([rider.id], "board", lift.pos, lift.id)
	run(sim, 4.0)
	sim.order([lift.id], "move", sim.hive + Vector2(0, 4))
	run(sim, 12.0)
	expect(sim.unload(lift.id) and rider.room == 0 and sim.room_at(rider.pos) == 0, "a transport sets troops down there")
	for r: int in sim.homes():
		var clear := true
		for y in range(-2, 3):
			for x in range(-2, 3):
				var c := Vector2i(sim.rooms[r].centre.floor()) + Vector2i(x, y)
				clear = clear and sim.walkable(c) and not sim.crystal.has_point(c) and not sim.vault.has_point(c)
		expect(clear, "room %d: the landing pad is clear" % r)
	# Near the crystal shooters reach farther: out of the base's room, into the ones round it.
	sim.units.clear()
	sim._index()
	var bow := sim._add_unit("archer", base.centre, 1, 0)
	bow.pos = sim.hive + Vector2(0, -4.0)
	var away := sim._add_unit("archer", sim.rooms[3].centre, 1, 3)
	var blade := sim._add_unit("guard", base.centre, 1, 0)
	blade.pos = sim.hive + Vector2(-3, 0)
	expect(sim.reach(bow, sim.ustats(bow)) == D.stats("archer").range + D.AMPLIFY.range and sim.reach(away, sim.ustats(away)) == D.stats("archer").range and sim.reach(blade, sim.ustats(blade)) == D.stats("guard").range, "the crystal lengthens the reach of shooters by it, and of nobody else")
	var walker := a_bug(sim, Vector2(sim.hive.x, sim.rooms[7].hi.y - 2.0))
	walker.stun = 1e6
	sim.order([bow.id], "hold")
	run(sim, 3.0)
	expect(walker.hp < 1e6, "so an archer there hits zombies in the next room")
	# The crystal reaches the whole map, and shoots whoever is nearest to reaching it.
	sim = Squad.new()
	sim.start(3)
	sim.state = "wave"
	sim._queue = ["basic"]
	sim._spawn_t = 1e9
	var out := a_bug(sim, sim.nest)
	out.stun = 1e6
	run(sim, 3.0)
	expect(out.hp < 1e6, "the crystal reaches the nest")
	var had: float = out.hp
	var near := a_bug(sim, sim.rooms[1].centre)
	near.stun = 1e6
	run(sim, 0.8) # what was in the air
	had = out.hp
	run(sim, 3.0)
	expect(near.hp < 1e6 and out.hp == had, "but takes the one closest to it first")
	expect(D.HIVE_GUN.dmg * D.HIVE_GUN.rate < 45.0 / 2.0, "with less power than the old cannon")
	# A ghoul flies round the edge, not straight across.
	sim = Squad.new()
	sim.start(3)
	sim.state = "wave"
	sim._queue = ["basic"]
	sim._spawn_t = 1e9
	var wing := a_bug(sim, sim.nest)
	wing.kind = "ghoul"
	var been: Array = []
	for i in 160 * Squad.TICK_HZ:
		wing.hp = 1e6
		sim.step()
		var r := sim.room_at(wing.pos)
		if r >= 0 and (been.is_empty() or been[-1] != r):
			been.append(r)
		if sim.hive_hp < D.HIVE_HP:
			break
	expect(been == [7, 6, 5, 4, 3, 2, 1, 0] and sim.hive_hp < D.HIVE_HP, "a ghoul passes every room on its way to the hive (%s)" % [been])


func check_draft() -> void:
	D.RELICS = true
	var sim := Squad.new()
	sim.start(4)
	expect(sim.state == "build" and sim.rooms.size() == D.GRID.size() and sim.artifacts[4] == D.FIRST_ARTIFACT and sim.artifacts.count("") == 8, "a run opens with every room and the first artifact in the middle of its room")
	expect(sim.chips == 1500, "a run starts with 1,500 chips")
	expect(range(6).map(func(r: int) -> int: return D.CHIPS_PER_ROUND[r] + int(sim.perk("chips"))) == [1500, 2000, 2500, 3000, 3500, 4000], "and each round pays 500 more than the last")
	expect(sim.vault.size == Vector2i(3, 3) and sim.vault.position.x > sim.hive.x + 1.5 and not sim.walkable(sim.vault.position) and sim.slot_at(sim.slot_pos(7)) == 7, "the artifact stands are 3 by 3, right of the crystal, and nobody walks there")
	var was_nest: Vector2 = sim.nest
	var ids: Array = sim.rooms.map(func(r: Dictionary) -> String: return r.id)
	expect(ids.all(func(id: String) -> bool: return id == D.PLAIN_ROOM or ids.count(id) == 1) and ids.count(D.PLAIN_ROOM) == 4, "the base and the corners are plain, no two others alike")
	var hive := sim.hive
	sim.roll()
	sim._end_round()
	expect(sim.state == "draft" and sim.round == 2 and sim.draft.size() == D.DRAFT and not D.FIRST_ARTIFACT in sim.draft, "a cleared round offers three artifacts the run does not have")
	var offered: Array = sim.draft.duplicate()
	sim.draft[1] = "purse"
	var ticks := sim.tick
	sim.step()
	expect(sim.tick == ticks, "nothing runs while the choice is open")
	expect(not sim.pick(1, 4) and sim.pick(1, 0) and sim.artifacts[0] == "purse" and sim.artifacts[4] == D.FIRST_ARTIFACT, "an artifact goes in a free slot only")
	expect(sim.state == "build" and sim.rooms.map(func(r: Dictionary) -> String: return r.id) == ids and sim.nest == was_nest and sim.hive == hive, "placing it opens the round in the same rooms")
	expect(sim.units.is_empty() and sim.chips == 250 + 2000 + D.CHIPS_PER_ROUND[1], "both artifacts pay, once, the round its chips, and half of what was left is kept")
	sim._end_round()
	sim.pick(0)
	expect(sim.artifacts[0] == "purse" and sim.chips >= 2000 + D.CHIPS_PER_ROUND[2], "artifacts stay for the whole run")
	var other := Squad.new()
	other.start(4)
	other.roll()
	other._end_round()
	expect(other.draft == offered and other.rooms.map(func(r: Dictionary) -> String: return r.id) == ids, "the same seed offers the same artifacts and rooms")
	D.RELICS = false


## With artifacts shelved a cleared round opens the next at once, on the same pay, and the base has no stands.
func check_shelved() -> void:
	var sim := Squad.new()
	sim.start(4)
	expect(not D.RELICS and sim.artifacts.all(func(id: String) -> bool: return id == "") and not sim.vault.has_area(), "no artifacts and no stands")
	expect(sim.chips == 1500, "a run still starts with 1,500 chips")
	for r in range(2, D.ROUNDS + 1):
		sim.chips = 0
		sim._end_round()
		expect(sim.state == "build" and sim.round == r and sim.draft.is_empty() and sim.chips == 1000 + 500 * r, "round %d opens at once, on its usual pay" % r)
	sim._end_round()
	expect(sim.state == "won", "and the last one still wins the run")


func check_artifacts() -> void:
	D.RELICS = true
	var keys := ["name", "desc", "chips", "carry", "roll", "dmg", "hp", "rate", "units", "regen", "hero", "cooldown", "turret", "cannon", "repair", "slow"]
	for id: String in D.ARTIFACTS:
		var a: Dictionary = D.ARTIFACTS[id]
		expect(a.has("name") and a.has("desc") and a.size() >= 3 and a.keys().all(func(k: String) -> bool: return k in keys), "artifact %s has a name, words and known effects" % id)
	var with := func(id: String) -> Squad:
		var s := fresh(1, [], "hall", 1)
		s._end_round()
		s.draft = [id]
		s.hive_hp = 1000.0
		s.pick(0)
		return s
	var plain: Squad = with.call("purse")
	var safe: Squad = with.call("vault")
	safe.chips = 900
	safe._end_round()
	plain.chips = 900
	plain._end_round()
	expect(safe.chips == 900 and plain.chips == 450, "the vault keeps all unspent chips, not half")
	expect((with.call("market") as Squad).roll_cost() == 750, "the market makes rolls cheaper")
	plain = with.call("purse")
	expect((with.call("mason") as Squad).hive_hp == 1750.0 and plain.hive_hp == 1000.0, "the mason repairs the base")
	expect((with.call("idol") as Squad).hero_cost(0) == 350, "the idol makes heroes cheaper")
	expect((with.call("barracks") as Squad).units.filter(func(u: Dictionary) -> bool: return u.kind == "guard").size() == 2, "the barracks drops two guards in each room")
	var forge: Squad = with.call("forge")
	var banner: Squad = with.call("banner")
	var at: Vector2 = plain.rooms[0].centre
	var u0 := plain._add_unit("guard", at, 1, 0)
	expect(forge.unit_stat(forge._add_unit("guard", at, 1, 0), "dmg") > plain.unit_stat(u0, "dmg") and banner._add_unit("guard", at, 1, 0).max_hp == u0.max_hp * 1.2, "the forge and the banner make units stronger")
	forge._end_round()
	forge.pick(0)
	expect(forge.buffs.dmg >= 0.15, "and do again next round")
	var spring: Squad = with.call("spring")
	var hurt := spring._add_unit("guard", at, 1, 0)
	hurt.hp = 100.0
	run(spring, 2.0)
	expect(hurt.hp > 100.0 + hurt.max_hp * 0.016 and hurt.hp < 100.0 + hurt.max_hp * 0.022, "the spring heals units")
	var glass: Squad = with.call("hourglass")
	var caster := glass._add_unit("sporecaller", at, 1, 0)
	glass.cast(caster.id, at + Vector2(1, 0))
	expect(is_equal_approx(caster.ab, D.stats("sporecaller").ability.cd * 0.75), "the hourglass shortens cooldowns")
	D.RELICS = false


func check_features() -> void:
	# Rooms with features are for the tests alone: a run never rolls them.
	for f: String in ["shrine", "watchtower", "plinths", "sandbags", "marsh"]:
		D.load_room("res://tests/fixtures/rooms/%s.json" % f)
		expect(not f in D.ROOM_IDS, "%s is not a room of a run" % f)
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
	var maker := pl._add_unit("astronaut", Vector2(spot) + Vector2(1.5, 0.5), 1, 0)
	expect(pl.cast(maker.id, Vector2(spot) + Vector2(0.5, 0.5)) and pl.turrets[0].plinth and pl.turrets[0].power == D.FEATURES.plinth.power, "a turret set on a plinth hits harder")
	pl.state = "wave"
	pl._queue = ["basic"]
	pl._spawn_t = 999.0
	run(pl, D.stats("astronaut").ability.life + 5.0)
	expect(pl.turrets.size() == 1, "and outlasts its usual life")
	pl._end_round()
	expect(pl.turrets.is_empty() and pl.units.is_empty(), "a cleared round clears turrets and their builders")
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
	sim.chips = 12000
	while sim.roll():
		pass
	expect(sim.units.size() > 0 and sim.units.all(func(u: Dictionary) -> bool: return u.kind in ["guard", "archer"]), "rolls drop only unlocked units")
	sim.chips = 5000
	expect(not sim.summon(0) and not sim.summon(1) and sim.chips == 5000, "no hero rolls before a hero is unlocked")
	expect(sim.menu == ["guard", "archer"] and not sim.buy("howitzer") and sim.buy("guard"), "the menu sells only unlocked units")
	expect(not sim.reroll() and sim.rerolls == 0, "and there is nothing to reroll for")
	var g: Dictionary = sim.units[-1]
	expect(sim.specialize(g.id, D.stats("guard").paths[0]), "a path is open once its base is unlocked")
	var solo := fresh(5, ["howitzer"])
	expect(solo.roll() and not solo.units.is_empty() and solo.units.all(func(u: Dictionary) -> bool: return u.kind == "howitzer"), "an unlocked kind no bundle holds rolls on its own")
	var offer := sim.unlock_offer(["guard", "archer"])
	expect(offer.size() == D.UNLOCK_OFFER and offer.all(func(k: String) -> bool: return not k in ["guard", "archer"] and not D.UNITS[k].has("from")), "the unlock offer holds three locked base kinds")
	expect(sim.unlock_offer(D.base_kinds()).is_empty(), "nothing is offered once everything is unlocked")
	sim.state = "lost"
	sim.round = 5
	expect(sim.unlock_picks() == 1 + 4 / D.UNLOCK_EVERY, "a run earns one pick and one more for every two rounds held")
	for k: String in D.STARTER:
		expect(D.UNITS.has(k) and not D.UNITS[k].has("from"), "starter kind %s is a base unit" % k)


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
	run(sim, 32.0)
	expect(sim.room_at(d.pos) == 2, "a flyer can cross between rooms")


## A walker goes round allies on Hold and turrets, which never budge for it.
func check_round_holders() -> void:
	# Seconds a guard takes from `from` to `to` (off the room's middle) past `posts`; INF when it never gets there.
	var walk := func(from: Vector2, to: Vector2, posts: Array, seconds := 8.0, layout := "hall", stones := false) -> float:
		var s := fresh(1, [], layout, 1)
		var c: Vector2 = s.rooms[0].centre
		var a := s._add_unit("guard", c, 1, 0)
		a.pos = c + from
		var held: Array = []
		for p: Vector2 in posts:
			if stones:
				s.turrets.append({"id": s._id(), "kind": "stone", "maker": "warden", "pos": c + p, "hp": 1e6, "max_hp": 1e6, "cd": 0.0, "life": 99.0, "aim": 0.0, "firing": false})
				continue
			var b := s._add_unit("guard", c, 1, 0)
			b.pos = c + p
			held.append(b)
		s.order(held.map(func(b: Dictionary) -> int: return b.id), "hold")
		s.order([a.id], "move", c + to)
		var took := INF
		for i in int(seconds * Squad.TICK_HZ):
			s.step()
			if took == INF and a.pos.distance_to(c + to) < 0.6:
				took = i / float(Squad.TICK_HZ)
		if range(held.size()).any(func(i: int) -> bool: return held[i].pos.distance_to(c + posts[i]) > 0.01) or a.order.type != "stop":
			return -1.0
		return took
	var corner := Vector2(-6.02, -4.57)
	var way := (Vector2(-3, 3) - corner).normalized()
	var late := range(-20, 21, 5).filter(func(deg: int) -> bool:
		var t: float = walk.call(corner, Vector2(-3, 3), [corner + way.rotated(deg_to_rad(deg)) * 0.95])
		return t < 0.0 or t > 4.0)
	expect(late.is_empty(), "a unit in a corner walks out round one on Hold: " + str(late))
	var past := func(posts: Array, stones := false) -> bool:
		var t: float = walk.call(Vector2(-4, 0), Vector2(4, 0), posts, 8.0, "hall", stones)
		return t > 0.0 and t < 6.0
	expect(past.call([Vector2(-2, 0)]), "dead ahead of it too")
	expect(past.call(range(-2, 3).map(func(k: int) -> Vector2: return Vector2(-1, k))), "round a whole row of them")
	expect(past.call([Vector2(-1, -1), Vector2(-1, 0), Vector2(-1, 1), Vector2(-2, -1.6), Vector2(-2, 1.6)]), "and out of a pocket they make")
	expect(past.call(range(-2, 3).map(func(k: int) -> Vector2: return Vector2(-1, k * 0.8)), true), "and round a wall of stones")
	var gap: float = walk.call(Vector2(-3, -4), Vector2(7, 4), [Vector2(4.5, 0)], 10.0, "gate_right")
	expect(gap > 0.0 and gap < 7.0, "through a gap in the rock with one on Hold in its middle (%.1f)" % gap)
	expect(walk.call(Vector2(-4, 0), Vector2(4, 0), range(-5, 6).map(func(k: int) -> Vector2: return Vector2(-1, k)), 12.0) == INF, "a row from wall to wall stops it, and it gives up")


## Followers go at full speed right up to their leader, pack in round it, move as it does and stand when
## it stands; and they stay with it corner to corner.
func check_following() -> void:
	for kind: String in ["bat", "mosquito", "guard"]:
		for n: int in [1, 6, 12]:
			var sim := Squad.new()
			sim.start(5)
			sim.units.clear()
			var room: int = sim.homes()[0]
			var c: Vector2 = sim.rooms[room].centre
			var lead := sim._add_unit("howitzer", c + Vector2(-5, 0), 1, room)
			var pack: Array = []
			for i in n:
				pack.append(sim._add_unit(kind, c + Vector2(1 + (i % 4) * 0.8, -2 + i / 4), 1, room))
			sim._index()
			var what := "%d %s" % [n, kind]
			sim.order(pack.map(func(u: Dictionary) -> int: return u.id), "move", lead.pos, lead.id)
			var from: Vector2 = pack[0].pos
			sim.step()
			sim.step()
			if n == 1:
				expect(absf(from.distance_to(pack[0].pos) - D.stats(kind).speed * Squad.DT * 2.0) < 0.02, "%s sets off at full speed" % what)
			run(sim, 4.0)
			var r: float = D.stats(kind).r
			var span: float = D.stats("howitzer").r + r + 0.1 if kind == "guard" else 0.05
			var far := func() -> float: return pack.map(func(u: Dictionary) -> float: return u.pos.distance_to(lead.pos)).max()
			var most: float = span + (0.0 if n == 1 else 2.0 * r * (sqrt(n) + 0.5))
			expect(far.call() <= most, "%s close right up (%.2f of %.2f)" % [what, far.call(), most])
			var tight := 9.0
			for u: Dictionary in pack:
				for w: Dictionary in pack:
					if u.id < w.id:
						tight = minf(tight, u.pos.distance_to(w.pos) / (2.0 * r))
			expect(tight > 0.85, "%s do not stand in each other (%.2f of touching)" % [what, tight])
			sim.order([lead.id], "move", c + Vector2(5, 0))
			run(sim, 0.5)
			var jolts := 0
			var was := {}
			for i in 2 * Squad.TICK_HZ:
				var before := {}
				for u: Dictionary in pack:
					before[u.id] = u.pos
				sim.step()
				for u: Dictionary in pack:
					var v: Vector2 = (u.pos - before[u.id]) / Squad.DT
					jolts += int(was.has(u.id) and v.distance_to(was[u.id]) > 1.0)
					was[u.id] = v
			expect(jolts <= n + 2, "%s move as it does (%d jolts)" % [what, jolts])
			run(sim, 8.0)
			var stood: Array = pack.map(func(u: Dictionary) -> Vector2: return u.pos)
			run(sim, 1.0)
			expect(range(n).all(func(i: int) -> bool: return pack[i].pos.distance_to(stood[i]) < 0.05) and far.call() <= most + 0.3, "%s stand still once it does (%.2f away)" % [what, far.call()])
			for to: Vector2 in [Vector2(-5, 3), Vector2(4, -3)]:
				sim.order([lead.id], "move", c + to)
				run(sim, 10.0)
			expect(far.call() <= most + 0.5, "%s are still with it after a walk about (%.2f away)" % [what, far.call()])


## Told to, every armed unit brings down one of ours, and only that one.
func check_own_targets() -> void:
	for kind: String in D.UNITS:
		var s: Dictionary = D.stats(kind)
		if not D.armed(s):
			continue
		var sim := Squad.new()
		sim.start(5)
		sim.units.clear()
		var room: int = sim.homes()[0]
		var c: Vector2 = sim.rooms[room].centre
		var u := sim._add_unit(kind, c + Vector2(-2.5, 0), 1, room)
		var at := 1.5 if s.speed > 0.0 else 0.5 # who cannot walk has it in reach
		var foe := sim._add_unit("guard", c + Vector2(at, 0), 1, room)
		var by := sim._add_unit("guard", c + Vector2(at, 2.0), 1, room)
		foe.hp = 20.0
		foe.raised = true # nobody stands it up again
		sim._index()
		sim.step() # the rooted plant themselves first
		sim.order([u.id, foe.id], "attack", foe.pos, foe.id)
		expect(foe.order.type != "attack_own", "%s: the target takes no order against itself" % kind)
		for i in 20 * Squad.TICK_HZ:
			sim.step()
			sim.events.clear()
			if not sim.units.has(foe):
				break
		expect(not sim.units.has(foe) and by.hp == by.max_hp, "a %s kills the one of ours it is told to (%.0f left), and no other" % [kind, foe.hp])
		run(sim, 0.2)
		expect(u.order.type != "attack_own" or u.hp <= 0.0, "a %s is done then, or burst with it" % kind)
	var sim := Squad.new()
	sim.start(5)
	sim.units.clear()
	var c: Vector2 = sim.rooms[sim.homes()[0]].centre
	var u := sim._add_unit("archer", c, 1, sim.homes()[0])
	sim.turrets.append({"id": sim._id(), "kind": "glue", "pos": c + Vector2(3, 0), "hp": 20.0, "max_hp": 300.0, "cd": 0.0, "life": 1e6, "aim": 0.0, "firing": false, "beam": Vector2.ZERO, "room": 0})
	sim._index()
	sim.order([u.id], "attack", c, sim.turrets[0].id)
	run(sim, 10.0)
	expect(sim.turrets.is_empty(), "and a turret of ours")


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
	run(herd, 12.0)
	var resting: Array = herd.units.map(func(x: Dictionary) -> Vector2: return x.pos)
	run(herd, 1.0)
	var herd_drift := 0.0
	for i in herd.units.size():
		herd_drift = maxf(herd_drift, herd.units[i].pos.distance_to(resting[i]))
	expect(herd.units.all(func(x: Dictionary) -> bool: return x.order.type == "stop" and x.pos.distance_to(room4.centre) < 4.0), "a group sent to one point gathers there and every unit arrives: " + str(herd.units.map(func(x: Dictionary) -> String: return "%s %.1f" % [x.order.type, x.pos.distance_to(room4.centre)])))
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
	run(wall, 18.0)
	var parked: Array = wall.units.map(func(x: Dictionary) -> Vector2: return x.pos)
	run(wall, 1.0)
	var wall_drift := 0.0
	for i in wall.units.size():
		wall_drift = maxf(wall_drift, wall.units[i].pos.distance_to(parked[i]))
	expect(movers.all(func(id: int) -> bool: return wall.find(id).order.type == "stop"), "units that cannot reach a spot inside holders give up and stop")
	expect(wall_drift < 0.005, "and then nobody moves (drift %.4f)" % wall_drift)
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


## Units of every size walk round rock without stalling, jumping or cutting into it.
func check_walls() -> void:
	for layout: String in ["gates", "zigzag", "stairs", "pillars"]:
		for kind: String in ["archer", "guard", "mammoth"]:
			var sim := fresh(1, [], layout, 1)
			var r: Dictionary = sim.rooms[0]
			var ids: Array = []
			for i in 6:
				ids.append(sim._add_unit(kind, r.lo + Vector2(1.2, 1.2 + i * 0.4), 1, 0).id)
			run(sim, 1.0)
			var goal: Vector2 = r.hi - Vector2(1.5, 1.5)
			sim.order(ids, "move", goal)
			var worst := 0.0
			var inside := false
			for i in 30 * Squad.TICK_HZ:
				var was: Array = sim.units.map(func(u: Dictionary) -> Vector2: return u.pos)
				sim.step()
				sim.events.clear()
				for k in sim.units.size():
					worst = maxf(worst, sim.units[k].pos.distance_to(was[k]) / (D.stats(kind).speed * Squad.DT))
					inside = inside or sim.room_at(sim.units[k].pos) != 0
			var far := 0.0
			for u: Dictionary in sim.units:
				far = maxf(far, u.pos.distance_to(goal))
			# Six of them fill more ground round the goal the bigger they are.
			expect(far < maxf(5.0, D.stats(kind).r * 6.0), "%ss walk through %s (farthest %.1f short)" % [kind, layout, far])
			expect(worst < 2.6 and not inside, "%ss never jump or enter rock in %s (worst step %.2f walks)" % [kind, layout, worst])


## Waves are one size and come on a clock; a round ends once every bug is dead.
func check_waves() -> void:
	var sim := fresh(1, [], "hall", 1)
	var more := true
	for r in range(2, D.ROUNDS + 1):
		more = more and sim.waves_in(r) > sim.waves_in(r - 1)
	expect(sim.waves_in(1) == 5 and more, "the first round is five waves and every round sends more")
	for r: int in [1, D.ROUNDS]:
		for rooms: int in [1, 3]:
			var w := fresh(1, [], "hall", rooms)
			w.round = r
			w.ready()
			w.hive_hp = 1e9
			for i in 20 * Squad.TICK_HZ:
				w.step()
				if w._due == 0:
					break
			expect(w.bugs.size() + w._queue.size() == D.WAVE_SIZE * w.waves_in(r) and w._queue.size() == D.WAVE_SIZE * (w.waves_in(r) - w.wave), "round %d, %d rooms: a wave is the same size" % [r, rooms])
			expect(w.bugs.all(func(b: Dictionary) -> bool: return b.max_hp == D.BUGS[b.kind].hp), "round %d: bugs are no tougher" % r)
	# Waves come on the clock, whether the field is full or empty.
	sim.ready()
	sim.hive_hp = 1e9
	var called: Array = []
	for i in int((D.WAVE_EVERY * 4 + 1.0) * Squad.TICK_HZ):
		var was := sim.wave
		sim.step()
		if sim.wave > was:
			called.append(i)
		if sim.wave == 1:
			sim.bugs.clear()
	var gaps := range(1, called.size()).map(func(i: int) -> int: return called[i] - called[i - 1])
	expect(called.size() == 5 and gaps.all(func(g: int) -> bool: return absi(g - int(D.WAVE_EVERY * Squad.TICK_HZ)) <= 1), "a wave comes every WAVE_EVERY seconds, cleared or not (%s)" % [gaps])
	for i in 60 * Squad.TICK_HZ:
		sim.step()
		for b: Dictionary in sim.bugs:
			b.hp = 1e9
	expect(sim.state == "wave" and sim._queue.is_empty() and sim.wave == sim.waves_in(1), "the round goes on while any bug is alive")
	sim.bugs.clear()
	sim.step()
	expect(sim.round == 2, "and ends when the last one falls")


## A wave bursts out of the nest as one mixed pack, wider only where the ground is taken.
func check_burst() -> void:
	for r: int in [1, D.ROUNDS]:
		var sim := fresh(2, [], "hall", 1)
		sim.round = r
		sim.ready()
		sim.hive_hp = 1e9
		var kinds: Array = sim._queue.slice(0, D.WAVE_SIZE)
		var ticks := 0
		var far := 0.0
		var deepest := 0.0
		var rock := false
		var seen := {}
		while ticks < 5 * Squad.TICK_HZ and (ticks == 0 or sim._due > 0):
			var had := sim.bugs.duplicate()
			var was := had.map(func(b: Dictionary) -> Vector2: return b.pos)
			sim._spawn()
			for b: Dictionary in sim.bugs.slice(had.size()):
				seen[b.id] = b.kind
				far = maxf(far, b.pos.distance_to(sim.nest))
				rock = rock or not sim.walkable(Vector2i(b.pos.floor()))
				for o: Dictionary in sim.bugs:
					if o.id != b.id:
						deepest = maxf(deepest, D.BUGS[b.kind].r + D.BUGS[o.kind].r - b.pos.distance_to(o.pos))
			expect(was == had.map(func(b: Dictionary) -> Vector2: return b.pos), "coming up moves nobody")
			sim._fill_buckets()
			ticks += 1
		var out: Array = seen.values()
		out.sort()
		kinds.sort()
		expect(ticks <= 0.6 * Squad.TICK_HZ, "round %d: the whole wave is out in about half a second (%d ticks)" % [r, ticks])
		expect(out == kinds, "round %d: it comes with all its kinds" % r)
		expect(far < 6.0 and not rock, "round %d: in a pack round the nest (farthest %.1f)" % [r, far])
		expect(deepest < 0.15, "round %d: nobody comes up inside another (deepest %.2f)" % [r, deepest])


## In a wave a unit sent back passes its own line, which steps aside; a unit told to
## hold does not budge.
func check_micro_in_battle() -> void:
	for told: bool in [false, true]:
		var sim := fresh(3, [], "hall", 1)
		var c: Vector2 = sim.rooms[0].centre
		var line: Array = []
		for y in 9:
			var u := sim._add_unit("archer", c, 1, 0)
			u.pos = c + Vector2(0, (y - 4) * 0.8)
			u.order.at = u.pos
			line.append(u)
		var g := sim._add_unit("guard", c, 1, 0)
		g.pos = c + Vector2(3, 0)
		g.order.at = g.pos
		sim.state = "wave"
		sim._queue = ["basic"]
		sim._wave_t = 1e9
		if told:
			sim.order(line.map(func(u: Dictionary) -> int: return u.id), "hold")
		var was: Array = line.map(func(u: Dictionary) -> Vector2: return u.pos)
		var most := 0.0
		sim.order([g.id], "move", c + Vector2(-3, 0))
		for i in 4 * Squad.TICK_HZ:
			sim.step()
			sim.events.clear()
			for k in line.size():
				most = maxf(most, line[k].pos.distance_to(was[k]))
		if told:
			expect(most < 0.05, "units told to hold do not step aside (%.2f)" % most)
			continue
		expect(g.pos.distance_to(c + Vector2(-3, 0)) < 0.6, "a unit sent back in battle gets through its own line")
		run(sim, 3.0)
		most = 0.0
		for k in line.size():
			most = maxf(most, line[k].pos.distance_to(was[k]))
		expect(most < 0.6, "which stays in place (%.2f off)" % most)
	# Orders all over the place in the thick of it, and still no unit ends up inside a bug.
	var brawl := fresh(5, [], "hall", 1)
	var dice := RandomNumberGenerator.new()
	dice.seed = 2
	for i in 20:
		var u := brawl._add_unit(["guard", "archer", "wolf", "rhino"][i % 4], brawl.rooms[0].centre, 1, 0)
		u.max_hp = 1e6
		u.hp = 1e6
	brawl.hive_hp = 1e9
	brawl.ready()
	var deepest := 0.0
	for i in 40 * Squad.TICK_HZ:
		if i % 10 == 0:
			var some: Array = range(4).map(func(_k: int) -> int: return brawl.units[dice.randi_range(0, 19)].id)
			brawl.order(some, ["move", "attack_move"][dice.randi_range(0, 1)], brawl.rooms[0].centre + Vector2(dice.randf_range(-5, 5), dice.randf_range(-5, 5)))
		brawl.step()
		brawl.events.clear()
		for u: Dictionary in brawl.units:
			for b: Dictionary in brawl.near(u.pos, 1.0):
				deepest = maxf(deepest, D.stats(u.kind).r + D.BUGS[b.kind].r - b.pos.distance_to(u.pos))
	expect(deepest < 0.15, "moving in battle never puts a unit inside a bug (deepest %.2f)" % deepest)


## Bodies are solid: a crowd never squeezes through a gap a bug does not fit, or into each other.
## The nest holds the whole last round behind a sealed hall, and still nothing stacks or leaks.
func check_crowd() -> void:
	var sim := fresh(3, [], "hall", 1)
	var x: float = sim.rooms[0].hi.x
	for y in D.HALL:
		var u := sim._add_unit("guard", sim.rooms[0].centre, 1, 0)
		u.pos = Vector2(x - 0.5, Chain.ROW - 1.5 + y)
		u.max_hp = 1e9
		u.hp = 1e9
	sim.order(sim.units.map(func(u: Dictionary) -> int: return u.id), "hold")
	sim.round = D.ROUNDS
	sim.ready()
	sim._queue = sim._queue.map(func(_k: String) -> String: return "basic") # the big ones would wait for room
	sim._due = sim._queue.size()
	var past := false
	var out := false
	for i in 60 * Squad.TICK_HZ:
		sim.step()
		sim.events.clear()
		for b: Dictionary in sim.bugs:
			b.hp = 1e9
			past = past or b.pos.x < x - 1.6
			out = out or not sim.walkable(Vector2i(b.pos.floor()))
	var cells := {}
	for b: Dictionary in sim.bugs:
		var c := Vector2i(b.pos.floor())
		cells[c] = cells.get(c, 0) + 1
	var up := sim.bugs.size()
	expect(up > 250 and up + sim._queue.size() == D.WAVE_SIZE * D.WAVES[-1], "the nest's room fills up and the rest wait in the nest (%d up)" % up)
	expect(not past and not out and cells.values().max() <= 5, "none got past the line, into a wall or stacked (%d in the fullest cell)" % cells.values().max())
	sim.bugs.clear()
	sim._index()
	run(sim, 2.0)
	expect(sim.bugs.size() > 100, "who come as soon as there is room (%d)" % sim.bugs.size())


## How many art pixels a kind's picture fills.
func _solid_pixels(kind: String) -> float:
	var im: Image = Rich.still(kind).get_image()
	var n := 0.0
	for y in im.get_height():
		for x in im.get_width():
			n += float(im.get_pixel(x, y).a > 0.5)
	return n


func check_solid() -> void:
	for lane: Array in [[[-2.0, -1.0, 0.0, 1.0, 2.0], "hold", false], [[-2.0, -1.0, 0.0, 1.0, 2.0], "stop", false], [[-2.1, -0.7, 0.7, 2.1], "hold", false], [[-2.1, 2.1], "hold", true]]:
		for r: int in [1, D.CHARGE_ROUND]:
			var sim := fresh(3, [], "hall", 1)
			sim.round = r
			var x: float = sim.rooms[0].hi.x
			for y: float in lane[0]:
				var u := sim._add_unit("guard", sim.rooms[0].centre, 1, 0)
				u.pos = Vector2(x - 0.5, Chain.ROW + 0.5 + y)
				u.order.at = u.pos
				u.hp = 1e9
				u.max_hp = 1e9
				if lane[1] == "hold":
					sim.order([u.id], "hold")
			sim.hive_hp = 1e9
			sim.ready()
			sim._queue = sim._queue.map(func(_k: String) -> String: return "basic") # a brute would plug the gap
			var past := false
			var inside := 0.0
			for i in 35 * Squad.TICK_HZ:
				if past and lane[2]:
					break
				sim.step()
				sim.events.clear()
				for b: Dictionary in sim.bugs:
					past = past or b.pos.x < x - 1.6
					for u: Dictionary in sim.units:
						inside = maxf(inside, 1.0 - b.pos.distance_to(u.pos))
			# Idle guards chase and shuffle, so now and then a gap opens in their line.
			expect(past == lane[2] or lane[1] == "stop", "round %d, guards at %s on %s: bugs %s" % [r, lane[0], lane[1], "walk through a gap they fit" if lane[2] else "do not get past"])
			expect(inside < 0.2, "and never stand inside a unit (deepest %.2f)" % inside)


func check_fighting() -> void:
	var sim := empty()
	var g: Vector2 = sim.rooms[0].centre
	var guard := sim._add_unit("guard", g)
	sim.order([guard.id], "hold")
	sim._queue = ["basic", "basic"]
	sim.state = "wave"
	var lowest: float = guard.hp
	for i in 110 * Squad.TICK_HZ:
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
	check_flyers()


func check_flyers() -> void:
	var ward := empty()
	var doc := ward._add_unit("medic", ward.rooms[1].centre, 1, 1)
	var target := a_bug(ward, doc.pos + Vector2(1.5, 0))
	target.stun = 99.0
	ward.order([doc.id], "attack", target.pos, target.id)
	run(ward, 1.0)
	expect(target.hp == target.max_hp and doc.cd < 1.0 and doc.order.type != "attack", "a healer told to attack does not")
	var sim := empty()
	sim.state = "wave"
	sim._queue = ["basic"]
	sim._spawn_t = 1e6
	var c: Vector2 = sim.rooms[1].centre
	var h := sim._add_unit("ambulance", c, 1, 1)
	sim.order([h.id], "hold")
	var b := a_bug(sim, h.pos + Vector2(0.9, 0))
	b.cd = 0.0
	run(sim, 1.0)
	expect(h.hp == h.max_hp and b.target == -1, "a zombie on the ground cannot touch a flyer over its head")
	sim.bugs.clear()
	for k: String in D.BUGS:
		var z := a_bug(sim, h.pos + Vector2(1.0, 0))
		z.kind = k
		sim._fill_buckets()
		z.id = 4 * z.id - sim.tick % 4 # looks this very tick
		expect(sim._bug_target(z, D.BUGS[k]).is_empty() == not k in ["slinger", "ghoul"], "%s: only slingers and ghouls go for flyers" % k)
		sim.bugs.clear()
	sim._index()
	var s := a_bug(sim, h.pos + Vector2(6.0, 0))
	s.kind = "slinger"
	s.cd = 0.0
	run(sim, 2.0)
	expect(h.hp < h.max_hp and s.pos.distance_to(h.pos) > 5.0, "a slinger's hooks reach one from afar")
	var g := sim._add_unit("bulwark", s.pos + Vector2(-1.2, 0), 1, 1)
	sim.order([g.id], "hold")
	h.pos = sim.rooms[3].centre
	run(sim, 2.0)
	expect(g.hp < g.max_hp, "and hits what is on the ground")
	h.hp = 0.0
	sim._reap()
	expect(not sim.units.has(h), "a flyer out of health falls")
	# Flyers are solid to each other and to nothing else.
	var sky := empty()
	c = sky.rooms[2].centre
	var flock: Array = []
	for i in 6:
		var u := sky._add_unit("bat", c, 1, 2)
		u.pos = c + Vector2(i * 0.01, 0)
		flock.append(u)
	var under := sky._add_unit("mammoth", c, 1, 2)
	under.pos = c
	sky.order([under.id], "hold")
	run(sky, 3.0)
	var near := INF
	for i in 6:
		for j in i:
			near = minf(near, flock[i].pos.distance_to(flock[j].pos))
	expect(near > D.stats("bat").r * 2.0 - 0.1, "flyers push apart instead of stacking (%.2f)" % near)
	expect(under.pos.distance_to(c) < 0.01 and flock.any(func(u: Dictionary) -> bool: return u.pos.distance_to(c) < under_r(under)), "and pass freely over what is on the ground")


func under_r(u: Dictionary) -> float:
	return D.stats(u.kind).r


## Heroes that earn their place by a trick rather than by bulk.
func check_heroes() -> void:
	var sim := empty()
	var c: Vector2 = sim.rooms[1].centre
	# Take over.
	var agent := sim._add_unit("night_agent", c, 1, 1)
	sim.order([agent.id], "hold")
	expect(not sim.cast(agent.id, c + Vector2(4, 0)) and agent.energy == D.ENERGY.start, "taking over needs a bug, and costs nothing without one")
	var big := a_bug(sim, c + Vector2(4, 0), D.BUGS.brute.hp)
	big.kind = "brute"
	big.max_hp = D.BUGS.brute.hp
	big.hp = big.max_hp * 0.5
	expect(sim.cast(agent.id, big.pos) and sim.bugs.is_empty(), "a night agent takes a brute off the bugs' side")
	var mine: Array = sim.units.filter(func(u: Dictionary) -> bool: return u.kind == "thrall_brute")
	expect(mine.size() == 1 and mine[0].room == 1 and is_equal_approx(mine[0].hp, mine[0].max_hp * 0.5), "which joins yours with the health it had left")
	var foe := a_bug(sim, mine[0].pos + Vector2(1.6, 0), 500.0)
	foe.stun = 1e6
	run(sim, 2.0)
	expect(foe.hp < 500.0, "and fights bugs")
	run(sim, D.stats("night_agent").ability.time)
	expect(not sim.units.has(mine[0]), "until it burns out")
	# Energy for others.
	sim = empty()
	var tink := sim._add_unit("tinkerer", c, 1, 1)
	var near := sim._add_unit("sporecaller", c + Vector2(1, 0), 1, 1)
	var far := sim._add_unit("sporecaller", sim.rooms[3].centre, 1, 3)
	near.energy = 0.0
	far.energy = 0.0
	run(sim, 2.0)
	expect(absf(near.energy - far.energy * 2.0) < 0.3 and tink.aura_charge == 0.0, "a tinkerer doubles the energy of others near him")
	near.ab = 10.0
	run(sim, 1.0)
	expect(absf(near.ab - 8.0) < 0.1, "and halves their cooldowns")
	# Fear.
	sim = empty()
	var bird := sim._add_unit("gobbler", c, 1, 1)
	sim.order([bird.id], "hold")
	var scared := a_bug(sim, c + Vector2(2, 0))
	var calm := a_bug(sim, c + Vector2(6.5, 0))
	calm.stun = 1e6
	var x: float = scared.pos.x
	expect(sim.cast(bird.id), "a gobbler gobbles")
	run(sim, 1.5)
	expect(scared.pos.x > x + 2.0 and calm.get("fear", 0.0) <= 0.0, "bugs near it run back the way they came")
	run(sim, D.stats("gobbler").ability.time)
	var back: float = scared.pos.x
	run(sim, 1.0)
	expect(scared.pos.x < back, "then come on again")
	# Digging with a crew.
	sim = empty()
	var mole := sim._add_unit("mole", c, 1, 1)
	var crew: Array = []
	for i in 10:
		crew.append(sim._add_unit("guard" if i % 2 else "thornblade", c, 1, 1))
	var bat := sim._add_unit("bat", c, 1, 1)
	expect(not sim.cast(mole.id, c + Vector2(1, 0)) and mole.ab <= 0.0, "a mole digs only to another room")
	expect(sim.cast(mole.id, sim.rooms[3].centre) and sim.away.size() == 9, "it takes eight ground allies of any pack down with it")
	run(sim, 11.0)
	expect(mole.room == 3 and sim.units.filter(func(u: Dictionary) -> bool: return u.room == 3).size() == 9 and bat.room == 1, "and they come up together there")
	# The titan digs from room to room; nobody else of its pack does.
	var titan := sim._add_unit("titan", c, 1, 1)
	expect(sim.can_tunnel(titan) and sim.tunnel(titan.id, sim.rooms[4].centre), "a titan tunnels to any room")
	expect(not sim.can_tunnel(sim._add_unit("bear", c, 1, 1)), "other beasts cannot")
	# Standing the fallen up.
	sim = empty()
	var grave := sim._add_unit("grave_bloom", c, 1, 1)
	var g := sim._add_unit("guard", c + Vector2(1, 0), 1, 1)
	var cost: float = D.stats("grave_bloom").passive.revive.energy
	var had: float = grave.energy
	sim._hurt_squad(g, 1e6)
	sim._reap()
	expect(sim.units.has(g) and is_equal_approx(g.hp, g.max_hp * D.stats("grave_bloom").passive.revive.hp) and is_equal_approx(grave.energy, had - cost), "a grave bloom stands the fallen up with a part of their health")
	sim._hurt_squad(g, 1e6)
	sim._reap()
	expect(not sim.units.has(g), "only once each")
	var other := sim._add_unit("guard", sim.rooms[2].centre, 1, 2)
	var poor := sim._add_unit("guard", c, 1, 1)
	sim._hurt_squad(other, 1e6)
	sim._reap()
	grave.energy = cost - 1.0
	sim._hurt_squad(poor, 1e6)
	sim._reap()
	expect(not sim.units.has(other) and not sim.units.has(poor), "only in its room, and only with the energy")
	# Copies.
	sim = empty()
	var vine := sim._add_unit("copyvine", c, 1, 1)
	var tank := sim._add_unit("howitzer", c + Vector2(2, 0), 1, 1)
	sim.set_mode(tank.id, true)
	var king := sim._add_unit("warden", c + Vector2(-3, 0), 1, 1)
	expect(not sim.cast(vine.id, king.pos) and vine.energy == D.ENERGY.start, "a hero cannot be copied")
	expect(sim.cast(vine.id, tank.pos), "a copy vine copies a troop")
	var twin: Array = sim.units.filter(func(u: Dictionary) -> bool: return u.kind == "howitzer" and u.id != tank.id)
	expect(twin.size() == 1 and twin[0].moded and is_equal_approx(twin[0].max_hp, tank.max_hp * D.stats("copyvine").ability.hp), "sieged like the first, with less health")
	run(sim, D.stats("copyvine").ability.time + 0.2)
	expect(sim.units.has(tank) and not sim.units.has(twin[0]), "and it does not last")
	# The sage's shield.
	sim = empty()
	var sage := sim._add_unit("sage", c, 1, 1)
	g = sim._add_unit("guard", c + Vector2(1, 0), 1, 1)
	expect(sim.cast(sage.id) and g.ward_t > 0.0, "a sage shields allies around it")
	sim._hurt_squad(g, D.stats("sage").ability.soak)
	expect(g.hp == g.max_hp, "the shield soaks bites")
	sim._hurt_squad(g, 50.0)
	expect(g.hp < g.max_hp, "until it is spent")


func check_energy() -> void:
	var sim := empty()
	var c: Vector2 = sim.rooms[1].centre
	var s := sim._add_unit("sporecaller", c, 1, 1)
	var cost: float = D.stats("sporecaller").ability.energy
	sim.order([s.id], "hold")
	s.energy = cost - 1.0
	expect(not sim.cast(s.id, c + Vector2(2, 0)), "a spell needs its energy")
	s.energy = cost
	expect(sim.cast(s.id, c + Vector2(2, 0)) and is_equal_approx(s.energy, 0.0), "and spends it")
	run(sim, 2.0)
	expect(absf(s.energy - 2.0 * D.ENERGY.regen) < 0.2, "energy comes back over time")
	s.energy = D.ENERGY.max
	run(sim, 1.0)
	expect(s.energy == D.ENERGY.max and sim.cast(s.id, c), "up to a full bar")
	run(sim, 1.2)
	expect(sim.cast(s.id, c), "which holds more than one spell")
	expect(D.UNITS.values().all(func(u: Dictionary) -> bool: return u.get("ability", {}).get("energy", 0.0) <= D.ENERGY.max), "no spell costs more than a full bar")


func check_brutes() -> void:
	var sim := empty()
	var b := a_bug(sim, sim.rooms[1].centre, 500.0)
	b.kind = "brute"
	var armor: float = D.BUGS.brute.armor
	sim._hurt_bug(b, 20.0)
	expect(is_equal_approx(500.0 - b.hp, 20.0 - armor), "a brute's armor takes a share off each hit")
	b.hp = 500.0
	for i in Squad.TICK_HZ:
		sim._hurt_bug(b, 20.0 * Squad.DT, Squad.DT)
	expect(absf(500.0 - b.hp - (20.0 - armor)) < 0.01, "and the same off a second of fire")
	b.hp = 500.0
	sim._hurt_bug(b, 1.0)
	expect(b.hp < 500.0, "but never all of it")
	var oak := sim._add_unit("ironbark", b.pos - Vector2(4, 0), 1, 1)
	sim.order([oak.id], "hold")
	b.stun = 1e6
	b.hp = 500.0
	for i in 120:
		if b.hp == 500.0:
			sim.step()
	expect(is_equal_approx(500.0 - b.hp, sim.unit_stat(oak, "dmg") * D.edge(D.stats("ironbark"), "heavy") - armor), "an ironbark's bonus breaks heavy bugs")


## Some fire on the move, as their sources do; the rest stop to shoot.
func check_mobile() -> void:
	for kind: String in ["cruiser", "kite_bloom", "rover", "lancer", "command_car", "archer", "storm_lotus"]:
		var able: bool = D.stats(kind).get("passive", {}).get("mobile", false)
		expect(able == not kind in ["archer", "storm_lotus"], "%s: fires on the move or not as its source does" % kind)
		var sim := empty()
		var c: Vector2 = sim.rooms[2].centre
		var u := sim._add_unit(kind, c + Vector2(-3, 0), 1, 2)
		u.pos = c + Vector2(-3, 0)
		var foe := a_bug(sim, c + Vector2(0, -3))
		foe.stun = 99.0
		var goal := c + Vector2(3, 0.5)
		sim.order([u.id], "move", goal)
		var t := 0.0
		var shot := false
		var turned := false
		while u.order.type == "move" and t < 8.0:
			sim.step()
			t += Squad.DT
			shot = shot or not sim.shots.is_empty()
			turned = turned or u.order.type == "move" and u.walking and cos(u.aim) < 0.0
		expect(shot == able, "%s %s" % [kind, "shoots as it goes" if able else "holds its fire until it is there"])
		expect(u.pos.distance_to(goal) < 0.7 and t < 6.0 / D.stats(kind).speed * 1.5 + 0.7 and not turned, "%s: and is not slowed or turned by it (%.1f s)" % [kind, t])


## Later rounds bring new kinds, each with a trick of its own.
func check_horde() -> void:
	expect(D.HORDE.size() == D.ROUNDS and D.HORDE[0].keys() == ["slinger"], "every round has its mix, the first plain zombies and slingers")
	var met := {}
	for r in range(1, D.ROUNDS + 1):
		var sim := fresh(1, [], "hall", 1)
		sim.round = r
		sim.ready()
		var mix: Dictionary = D.HORDE[r - 1]
		var fresh_kinds: Array = mix.keys().filter(func(k: String) -> bool: return not met.has(k))
		for k: String in mix:
			met[k] = true
		expect(not fresh_kinds.is_empty(), "round %d brings a new kind" % r)
		var first := sim._queue.slice(0, D.WAVE_SIZE)
		var last := sim._queue.slice(-D.WAVE_SIZE)
		expect(sim._queue.size() == D.WAVE_SIZE * sim.waves_in(r) and mix.keys().all(func(k: String) -> bool: return first.count(k) == mix[k][0] and last.count(k) == mix[k][1]), "round %d: its waves hold what the table says" % r)
		expect(mix.keys().all(func(k: String) -> bool: return D.BUGS.has(k)), "of kinds there are")
	expect(met.size() == D.run_bugs().size() - 1, "every kind turns up")
	var put := func(sim: Squad, kind: String, at: Vector2, hp := 0.0) -> Dictionary:
		var b := a_bug(sim, at, hp if hp > 0.0 else D.BUGS[kind].hp)
		b.kind = kind
		b.cd = 0.0
		return b
	var unit := func(sim: Squad, kind: String, at: Vector2) -> Dictionary:
		var u := sim._add_unit(kind, at, 1, sim.room_at(at))
		u.pos = at
		u.order = {"type": "hold", "at": at, "target": -1}
		sim._fill_buckets()
		return u
	# Slinger: from a distance, at the ground and the air.
	var sim := empty()
	var c: Vector2 = sim.rooms[2].centre
	for kind: String in ["guard", "ambulance"]:
		sim = empty()
		var hit: Dictionary = unit.call(sim, kind, c)
		put.call(sim, "slinger", c + Vector2(5.5, 0), 1e6)
		run(sim, 3.0)
		expect(hit.hp < hit.max_hp and sim.bugs[0].pos.distance_to(hit.pos) > 5.0, "a slinger hooks a %s from afar" % kind)
	sim = empty()
	var thorn: Dictionary = unit.call(sim, "nightthorn", c)
	put.call(sim, "slinger", c + Vector2(3, 0), 1e6)
	run(sim, 2.0)
	expect(thorn.hp + thorn.bark < thorn.max_hp + thorn.max_bark and sim.undetected(thorn), "and one it does not detect")
	# Aggro: a troop to the side of the way draws them, and one that shoots from farther still does too.
	sim = empty()
	var side: Dictionary = unit.call(sim, "guard", c + Vector2(0, 4))
	var walker: Dictionary = put.call(sim, "basic", c + Vector2(2, 0), 1e6)
	run(sim, 5.0)
	expect(walker.biting and walker.target == side.id, "a zombie leaves its way for a troop 4 tiles to the side")
	for shot: bool in [false, true]:
		sim = empty()
		var sniper: Dictionary = unit.call(sim, "guard", c + Vector2(-6, 4))
		walker = put.call(sim, "basic", c + Vector2(1, -4), 1e6)
		if shot:
			sim._provoke(walker, sniper.id)
		sim.step()
		sim.step()
		sim.step()
		sim.step()
		expect((walker.target == sniper.id) == shot, "one out of its sight is %s" % ("gone after once it shoots" if shot else "left alone"))
	sim = empty()
	unit.call(sim, "archer", c + Vector2(-2, 0))
	walker = put.call(sim, "basic", c + Vector2(2.5, 0), 1e6)
	run(sim, 1.0)
	expect(walker.has("sore"), "a shot tells the zombie who fired it")
	# Bloater: bursts where it dies, and on whoever it reaches.
	sim = empty()
	var near: Dictionary = unit.call(sim, "guard", c)
	var far: Dictionary = unit.call(sim, "guard", c + Vector2(-4, 0))
	var fat: Dictionary = put.call(sim, "bloater", c + Vector2(1.6, 0))
	fat.stun = 99.0
	sim._hurt_bug(fat, 1e6)
	run(sim, 0.5)
	expect(near.hp < near.max_hp and far.hp == far.max_hp and sim.bugs.is_empty(), "a bloater bursts over whoever stands by when it is killed")
	near.hp = near.max_hp
	put.call(sim, "bloater", c + Vector2(1.4, 0), 1e6)
	run(sim, 1.5)
	expect(near.hp < near.max_hp and sim.bugs.is_empty(), "and by itself when it gets to someone")
	# Seer: bugs near it detect those with stealth.
	sim = empty()
	var shade: Dictionary = unit.call(sim, "nightshade", c)
	var z: Dictionary = put.call(sim, "basic", c + Vector2(1.2, 0), 1e6)
	sim._fill_buckets()
	z.target = shade.id
	expect(sim.undetected(shade) and sim._bug_target(z, D.BUGS.basic).get("id", -1) == shade.id, "alone, a zombie goes for a nightshade it does not detect")
	put.call(sim, "seer", c + Vector2(3.5, 1), 1e6).stun = 0.0
	run(sim, 1.0)
	expect(not sim.hidden(shade) and shade.hp + shade.bark < shade.max_hp + shade.max_bark, "with a seer about it is detected")
	sim.bugs.clear()
	run(sim, 0.5)
	expect(sim.hidden(shade), "and no longer when the seer is gone")
	# Ghoul: over the fighters to the shooters, out of a blade's reach.
	sim = empty()
	var wall: Dictionary = unit.call(sim, "guard", c)
	var bow: Dictionary = unit.call(sim, "medic", c + Vector2(-3, 0))
	var wing: Dictionary = put.call(sim, "ghoul", c + Vector2(3, 0), 1e6)
	run(sim, 4.0)
	expect(bow.hp < bow.max_hp and wall.hp == wall.max_hp and wing.hp == 1e6, "a ghoul flies over a guard, who cannot reach it, to the medic behind")
	unit.call(sim, "archer", c + Vector2(-3, 2))
	run(sim, 2.0)
	expect(wing.hp < 1e6, "but arrows reach it")
	# Nobody here can touch it, and the medics heal faster than it bites; still the round ends.
	sim = fresh(1, [], "hall", 1)
	sim.hive_cd = 0.0
	sim.ready()
	sim._queue.clear()
	for i in 3:
		unit.call(sim, "medic", sim.rooms[0].centre + Vector2(0, i - 1.0))
	put.call(sim, "ghoul", sim.rooms[0].centre + Vector2(2, 0))
	run(sim, 45.0)
	expect(sim.round == 2, "a ghoul nobody can reach goes for the hive in the end, and is shot down")
	# Caller: raises the fallen, once each.
	sim = empty()
	var priest: Dictionary = put.call(sim, "caller", c, 1e6)
	priest.pin = 99.0
	for i in 3:
		put.call(sim, "basic", c + Vector2(2, i - 1.0), 1.0).stun = 99.0
	for b: Dictionary in sim.bugs.slice(1):
		sim._hurt_bug(b, 10.0)
	run(sim, D.BUGS.caller.raise.every * 0.5 + 0.2)
	expect(sim.bugs.size() == 1 + int(D.BUGS.caller.raise.n) and sim.graves.size() == 1, "a caller raises the fallen near it")
	priest.stun = 99.0
	for b: Dictionary in sim.bugs.slice(1):
		sim._hurt_bug(b, 1e6)
	run(sim, 0.1)
	expect(sim.graves.size() == 1, "who do not rise twice")
	# Hulk: one blow, everyone round it.
	sim = empty()
	var a: Dictionary = unit.call(sim, "bulwark", c)
	var a2: Dictionary = unit.call(sim, "bulwark", c + Vector2(0, 1.2))
	put.call(sim, "hulk", c + Vector2(2, 0.5), 1e6)
	run(sim, 1.5)
	expect(a.hp < a.max_hp and a2.hp < a2.max_hp, "a hulk's blow hits everyone round it")


## Ground only means the ground only: splash, cones, rows, bursts and stomps pass a flyer by.
func check_grounded() -> void:
	var sim := empty()
	sim.state = "wave"
	sim._queue = ["basic"]
	sim._spawn_t = 1e6
	var c: Vector2 = sim.rooms[1].centre
	var n := 0
	for kind: String in D.UNITS:
		for moded: bool in [false, true] if D.stats(kind).has("mode") else [false]:
			var s: Dictionary = D.stats(kind, moded)
			if not D.grounded(s):
				continue
			n += 1
			sim.units.clear()
			sim.bugs.clear()
			sim.shots.clear()
			sim.zones.clear()
			var u := sim._add_unit(kind, c, 1, 1)
			u.pos = c
			u.last = c
			u.moded = moded
			u.mode_to = moded
			sim._refit(u)
			sim.order([u.id], "hold")
			var at := c + Vector2(maxf(s.r + 0.65, s.get("min", 0.0) + 0.5), 0)
			var prey := a_bug(sim, at)
			var over := a_bug(sim, at + Vector2(0.15, 0.1))
			over.kind = "ghoul"
			u.mark = at
			for b: Dictionary in [prey, over]:
				b.stun = 1e6
			if s.has("ability") and not s.ability.get("auto", false):
				u.ab = 0.0
				u.energy = D.ENERGY.max
				sim.cast(u.id, at)
			for i in 240:
				prey.pos = at
				over.pos = at + Vector2(0.15, 0.1)
				prey.was = prey.pos
				over.was = over.pos
				sim.step()
				sim.events.clear()
			sim._hurt_squad(u, 1e9) # and what it leaves behind
			run(sim, 1.0)
			expect(over.hp == 1e6 and (prey.hp < 1e6 or not D.armed(s)), "%s%s leaves a flyer over its target alone" % [kind, " in its mode" if moded else ""])
	expect(n > 40, "and there are many such (%d)" % n)


## What the cards say an attack can hit is what it does hit, for every kind in every mode.
func check_hits() -> void:
	var sim := empty()
	sim.state = "wave"
	sim._queue = ["basic"]
	sim._spawn_t = 1e6
	var c: Vector2 = sim.rooms[1].centre
	for kind: String in D.UNITS:
		for moded: bool in [false, true] if D.stats(kind).has("mode") else [false]:
			var s: Dictionary = D.stats(kind, moded)
			var said := D.hits(s)
			for air: bool in [false, true]:
				sim.units.clear()
				sim.bugs.clear()
				sim.shots.clear()
				sim.zones.clear()
				var u := sim._add_unit(kind, c, 1, 1)
				u.pos = c
				u.last = c
				u.moded = moded
				u.mode_to = moded
				sim._refit(u)
				u.ab = 1e6 # its weapon alone: no abilities, turrets or young
				u.lay_cd = 1e6
				for i in int(s.get("passive", {}).get("crew", {}).get("n", 0)): # its weapon are those who come in it
					var p := sim._add_unit(s.passive.crew.kind, c, 1, 1)
					sim.units.erase(p)
					u.cargo.append(p)
				var b := a_bug(sim, c + Vector2(maxf(s.r + 0.65, s.get("min", 0.0) + 0.5), 0))
				b.kind = "ghoul" if air else "basic"
				b.stun = 1e6
				u.mark = b.pos
				var at: Vector2 = b.pos
				if s.role != "heal":
					sim.order([u.id], "attack", at, b.id)
				for i in int(2.5 * Squad.TICK_HZ):
					b.pos = at
					b.was = at
					sim.step()
					sim.events.clear()
					if b.hp < 1e6:
						break
				var can: bool = "air" in said.to_lower() if air else "ground" in said.to_lower()
				expect(b.hp < 1e6 == can, "%s%s says it hits %s, and %s a zombie %s" % [kind, " in its mode" if moded else "", said, "hit" if b.hp < 1e6 else "never hit", "in the air" if air else "on the ground"])
	for kind: String in D.run_bugs():
		for air: bool in [false, true]:
			sim.units.clear()
			sim.bugs.clear()
			sim.shots.clear()
			sim.zones.clear()
			var u := sim._add_unit("ambulance" if air else "archer", c, 1, 1)
			sim.order([u.id], "hold")
			var b := a_bug(sim, u.pos + Vector2(D.stats(u.kind).r + D.BUGS[kind].r + 0.05, 0))
			b.kind = kind
			b.cd = 0.0
			run(sim, 2.0)
			var can: bool = "air" in Horde.hits(D.BUGS[kind]) if air else "Ground" in Horde.hits(D.BUGS[kind])
			expect(u.hp < u.max_hp == can, "%s says it hits %s, and so it does (%s)" % [kind, Horde.hits(D.BUGS[kind]), "flyer" if air else "archer"])
		var said := Words.fill(D.BUGS[kind].desc, D.BUGS[kind])
		expect(D.BUGS[kind].name != "" and said != "" and not "{" in said, "%s has a name and a line about it: %s" % [kind, said])
	expect("Hits: Nothing. Underground: Ground" in Words.desc("croc") and "Hits: Ground" in Words.desc("guard"), "shop and path tooltips say what a kind hits")


func check_hive() -> void:
	var sim := fresh(1, [], "hall", 1)
	sim.hive_cd = 0.0
	for i in 5:
		sim._queue.append("basic")
	sim.state = "wave"
	run(sim, 90.0)
	expect(sim.bugs.is_empty() and sim.hive_hp > D.HIVE_HP * 0.9, "the crystal kills a few bugs alone")
	var bit := fresh(1, [], "hall", 1)
	bit.hive_cd = 0.0
	for i in 40:
		bit._queue.append("basic")
	bit.state = "wave"
	var close := false
	for i in 70 * Squad.TICK_HZ:
		if close and bit.hive_hp < D.HIVE_HP:
			break
		bit.step()
		bit.events.clear()
		for b: Dictionary in bit.bugs:
			close = close or b.biting
	expect(close and bit.hive_hp < D.HIVE_HP, "bugs that reach the hive stop and bite it")
	var lost := fresh(1, [], "hall", 1)
	lost.hive_cd = 0.0
	lost.hive_hp = 50.0
	for i in 40:
		lost._queue.append("basic")
	lost.state = "wave"
	run(lost, 90.0)
	expect(lost.state == "lost", "the hive at 0 hit points ends the run")


func check_gacha() -> void:
	var sim := fresh(5)
	var each := func(t: Squad, ok: Callable) -> bool:
		return range(5).all(func(r: int) -> bool: return ok.call(t.units.filter(func(u: Dictionary) -> bool: return u.room == r)))
	sim.chips = 1500
	expect(sim.roll() and sim.chips == 500, "a roll costs 1,000 shared chips")
	expect(each.call(sim, func(us: Array) -> bool: return not us.is_empty()), "and drops troops into every room")
	expect(not sim.roll() and sim.chips == 500, "too few chips, no roll")
	var mix: Array = []
	for r in 5:
		mix.append(",".join(sim.units.filter(func(u: Dictionary) -> bool: return u.room == r).map(func(u: Dictionary) -> String: return u.kind)))
	expect(mix.any(func(m: String) -> bool: return m != mix[0]), "each room rolls its own")
	sim.units.clear()
	sim.chips = 1500
	expect(sim.summon(1) and sim.chips == 500 and each.call(sim, func(us: Array) -> bool: return us.size() == 1 and us[0].champion), "1000 chips roll a great hero for every room")
	expect(sim.summon(0) and sim.chips == 0 and not sim.summon(0), "500 chips roll a hero each, and then there are none")
	sim.units.clear()
	sim.menu = ["guard", "mechanic"]
	sim.chips = D.price("guard") + D.price("mechanic")
	expect(sim.buy("guard") and each.call(sim, func(us: Array) -> bool: return us.size() == 1 and us[0].kind == "guard"), "chips buy a chosen troop for every room at one price")
	expect(sim.buy("mechanic") and sim.units[-1].kind == "mechanic" and sim.chips == 0, "chips buy a builder")
	sim.chips = 5000
	expect(not sim.buy("glue") and not sim.buy("archer") and sim.chips == 5000, "only what is on the menu is for sale")
	var r := fresh(9)
	r.chips = 1301
	r.roll()
	r.buffs.dmg = 0.2
	r._end_round()
	expect(r.chips == 150 + 2000 and r.round == 2 and r.state == "build" and r.draft.is_empty(), "half the unspent chips carry over a cleared round, under the next one's pay")
	expect(r.units.is_empty() and r.buffs.dmg == 0.0, "and wipes the army and squad effects")



func check_menu() -> void:
	var movers := ["hauler", "ambulance", "seed_gate", "bat", "cruiser", "raider", "bramble", "nightthorn", "glaive_fern", "sun_reed", "tunnel_worm"]
	expect(movers.all(func(k: String) -> bool: return not k in D.basics()), "nothing that crosses rooms, or takes others across, is for sale")
	expect("nest" in D.basics() and "heartwood" in D.basics(), "a nest and a Heartwood help their own room, so they are")
	expect(D.basics().all(func(k: String) -> bool: return not D.CHAMPIONS.has(k) and not D.stats(k).get("air", false) and not D.UNITS[k].has("from")), "nor heroes, flyers or paths")
	expect(D.basics().size() > D.MENU and D.basics().all(func(k: String) -> bool: return D.price(k) >= D.SHOP[k] * 2), "a troop costs at least twice what it is worth")
	var sim := Squad.new()
	sim.start(4)
	var first: Array = sim.menu.duplicate()
	expect(first.size() == D.MENU and first.all(func(k: String) -> bool: return k in D.basics() and first.count(k) == 1), "a run opens with ten different basic units for sale")
	var twin := Squad.new()
	twin.start(4)
	var other := Squad.new()
	other.start(5)
	expect(twin.menu == first and other.menu != first, "drawn with the run's seed")
	D.RELICS = true
	sim._end_round()
	expect(not sim.reroll(), "no reroll while an artifact is picked")
	sim.pick(0)
	expect(sim.menu == first, "the menu stays the same between rounds")
	sim.chips = D.REROLL * 3
	expect(sim.reroll() and sim.chips == D.REROLL * 2 and sim.menu != first and sim.menu.size() == D.MENU, "chips draw a new menu")
	expect(sim.reroll() and sim.chips == 0 and sim.reroll_cost() == D.REROLL * 3, "and each one costs more than the last")
	sim.chips = D.REROLL * 3 - 1
	var kept: Array = sim.menu.duplicate()
	expect(not sim.reroll() and sim.menu == kept and sim.chips == D.REROLL * 3 - 1, "too few chips draw nothing")
	sim._end_round()
	sim.pick(0)
	expect(sim.menu == kept and sim.reroll_cost() == D.REROLL * 3, "the new menu and its price last into the next round")
	D.RELICS = false


func check_abilities() -> void:
	var sim := empty()
	var g: Vector2 = sim.rooms[0].centre
	var sage := sim._add_unit("elder_bloom", g)
	sim.bugs.append({"id": 999, "kind": "basic", "pos": g + Vector2(-1, 0), "hp": 70.0, "max_hp": 70.0, "cd": 0.0, "stun": 0.0, "slow": 0.0, "slow_t": 0.0, "target": -1, "taunt": -1, "taunt_t": 0.0, "passed": 0, "aim": 0.0, "look": 0, "biting": false})
	sim._fill_buckets()
	expect(sim.cast(sage.id) and sim.bugs[0].stun > 0.0, "nova stuns bugs around the elder bloom")
	expect(not sim.cast(sage.id), "an ability waits out its cooldown")
	var w := sim._add_unit("warden", g + Vector2(-2, 0))
	var before := sim.turrets.size()
	sim.cast(w.id, g)
	expect(sim.turrets.size() > before + 2, "rampart raises a wall of stones")
	run(sim, 8.0)
	expect(sim.turrets.size() == before, "the wall crumbles after a while")
	var s := empty()
	var th := s._add_unit("thunderer", s.rooms[0].centre)
	s.cast(th.id, s.rooms[0].centre + Vector2(-2, 0))
	expect(s.zones.size() == 1, "a thunderer's barrage waits on its fuse")
	run(s, 2.0)
	expect(s.zones.is_empty(), "then goes off")


## The jobs in docs/units/roles.md: each kind does what its source does.
func check_roles() -> void:
	var bare: Array = D.UNITS.keys().filter(func(k: String) -> bool: return not D.UNITS[k].get("weight", "") in ["light", "heavy"])
	expect(bare.is_empty() and D.BUGS.values().all(func(b: Dictionary) -> bool: return b.weight in ["light", "heavy"]), "every unit and bug is light or heavy: " + str(bare))
	expect(is_equal_approx(D.edge({"dmg": 10.0, "bonus": {"light": 5.0}}, "light"), 1.5) and D.edge({"dmg": 10.0, "bonus": {"light": 5.0}}, "heavy") == 1.0, "a bonus only counts against its weight")
	var w: Dictionary = D.stats("wolf")
	expect(D.base_kinds().all(func(k: String) -> bool: return k == "wolf" or ((D.stats(k).role != "melee" or D.stats(k).get("air", false) or D.stats(k).hp + D.stats(k).get("bark", 0.0) >= w.hp) and D.stats(k).get("shop", 1e6) / D.stats(k).get("brood", 1.0) > w.shop / w.brood)), "the wolf is the cheapest body, and the frailest of those who fight up close on the ground")
	expect(not D.base_kinds().has("hatchling"), "what a nest hatches is never unlocked")
	var fresh_at := func() -> Array:
		var s := empty()
		s.state = "wave"
		s._queue = ["basic"]
		s._spawn_t = 1e6
		return [s, s.rooms[2].centre]
	var still := func(s: Squad, at: Vector2, hp := 1e6) -> Dictionary:
		var b := a_bug(s, at, hp)
		b.stun = 1e6
		return b
	var q: Array = fresh_at.call()
	var sim: Squad = q[0]
	var c: Vector2 = q[1]
	sim.chips = 1000
	sim.menu = ["wolf"]
	sim.buy("wolf")
	expect(sim.units.size() == sim.rooms.size() * 2, "one buy of wolves gives every room two")
	sim.units.clear()
	var g := sim._add_unit("guard", c, 1, 2)
	var b := sim._add_unit("bulwark", sim.rooms[3].centre, 1, 3)
	for u: Dictionary in [g, b]:
		sim.order([u.id], "hold")
		var biter := a_bug(sim, u.pos + Vector2(D.stats(u.kind).r + 0.5, 0))
		biter.target = u.id
		biter.cd = 0.0
	var hp := [g.hp, b.hp]
	for i in 30:
		if g.hp == hp[0] or b.hp == hp[1]:
			sim.step()
	expect(is_equal_approx(hp[0] - g.hp, D.BUGS.basic.dmg + D.BUGS.basic.bonus.light - D.stats("guard").passive.armor) and is_equal_approx(hp[1] - b.hp, D.BUGS.basic.dmg - D.stats("bulwark").passive.armor), "bites do extra to light units only")
	# Charge, hop, line, bounce, two guns.
	q = fresh_at.call()
	sim = q[0]
	var t := sim._add_unit("thornblade", c, 1, 2)
	sim.order([t.id], "hold")
	var foe := a_bug(sim, t.pos + Vector2(3.6, 0))
	foe.stun = 0.4
	var dazed := false
	for i in 60:
		sim.step()
		dazed = dazed or foe.stun > 0.5
	expect(dazed and t.dash_cd > 0.0, "a thornblade charges and dazes what it lands on")
	foe.hp = 0.0
	run(sim, 4.0)
	expect(t.order.type == "hold" and t.pos.distance_to(t.order.at) < 0.4, "then walks back to its post")
	q = fresh_at.call()
	sim = q[0]
	var hell := sim._add_unit("buggy", c, 1, 2)
	sim.order([hell.id], "hold")
	var row: Array = [still.call(sim, hell.pos + Vector2(1.5, 0)), still.call(sim, hell.pos + Vector2(3.5, 0)), still.call(sim, hell.pos + Vector2(3.0, 2.0))]
	run(sim, 1.0)
	expect(row[0].hp < 1e6 and row[1].hp < 1e6 and row[2].hp == 1e6, "a buggy burns the whole line and nothing beside it")
	q = fresh_at.call()
	sim = q[0]
	var bat := sim._add_unit("bat", c, 1, 2)
	sim.order([bat.id], "hold")
	row = [still.call(sim, bat.pos + Vector2(2, 0)), still.call(sim, bat.pos + Vector2(4.4, 0)), still.call(sim, bat.pos + Vector2(6.8, 0))]
	for i in 60:
		if bat.cd <= 0.0 or not sim.shots.is_empty():
			sim.step()
	expect(row[0].max_hp - row[0].hp > row[1].max_hp - row[1].hp and row[1].hp < 1e6 and row[2].hp < 1e6, "a glaive bounces on, weaker each time, past the bat's own reach")
	q = fresh_at.call()
	sim = q[0]
	var go := sim._add_unit("walker", c, 1, 2)
	sim.order([go.id], "hold")
	row = [still.call(sim, go.pos + Vector2(3, 0)), still.call(sim, go.pos + Vector2(-3, 0)), still.call(sim, go.pos + Vector2(0, 5))]
	run(sim, 0.8)
	expect(row[0].hp < 1e6 and row[1].hp < 1e6 and row[2].hp == 1e6, "a walker fires at two bugs at once")
	# Locking on, slowing shells, stim.
	q = fresh_at.call()
	sim = q[0]
	var car := sim._add_unit("rover", c, 1, 2)
	foe = still.call(sim, c + Vector2(4, 0))
	var hits: Array = []
	for i in 300:
		var had: float = foe.hp
		sim.step()
		if foe.hp < had:
			hits.append(had - foe.hp)
	expect(hits.size() > 3 and hits[1] > hits[0] and hits[2] > hits[1], "a rover hits harder with every shot at the same bug %s" % [hits])
	q = fresh_at.call()
	sim = q[0]
	var m := sim._add_unit("sapper", c, 1, 2)
	foe = still.call(sim, m.pos + Vector2(3, 0))
	run(sim, 0.7)
	expect(foe.slow_t > 0.0, "a sapper's shells slow")
	var a := sim._add_unit("archer", c + Vector2(0, 1), 1, 2)
	for i in 3:
		still.call(sim, c + Vector2(3, i))
	run(sim, 0.4)
	expect(a.stim > 0.0 and is_equal_approx(a.hp, a.max_hp - D.stats("archer").ability.cost) and sim.unit_stat(a, "rate") > D.stats("archer").rate * 1.4, "an archer stims itself for health")
	# Stealth, storm, barrier, armour aura.
	q = fresh_at.call()
	sim = q[0]
	var croc := sim._add_unit("croc", c, 1, 2)
	foe = a_bug(sim, croc.pos + Vector2(1.2, 0))
	sim._fill_buckets()
	foe.target = croc.id
	expect(not sim._squad_body(croc.id).is_empty(), "bugs see a croc above ground")
	croc.moded = true
	sim._fill_buckets()
	expect(sim.undetected(croc) and sim._bug_target(foe, D.BUGS.basic).get("id", -1) == croc.id, "and go for one below it too")
	q = fresh_at.call()
	sim = q[0]
	var sp := sim._add_unit("sporecaller", c, 1, 2)
	sim.order([sp.id], "hold")
	row = [still.call(sim, c + Vector2(6, 0)), still.call(sim, c + Vector2(6, 1)), still.call(sim, c + Vector2(6, 4))]
	expect(sim.cast(sp.id, c + Vector2(6, 0)), "a sporecaller calls a storm")
	run(sim, D.stats("sporecaller").ability.time + 0.1)
	expect(absf(1e6 - row[0].hp - D.stats("sporecaller").ability.dmg) < 8.0 and row[1].hp < 1e6 and row[2].hp == 1e6 and sim.zones.is_empty(), "it hurts every bug in it for its whole length, then ends")
	var oak := sim._add_unit("ironbark", c + Vector2(-3, 0), 1, 2)
	sim._hurt_squad(oak, 100.0)
	expect(oak.hp == oak.max_hp and oak.bark == oak.max_bark, "an ironbark's barrier soaks the first bites")
	sim._hurt_squad(oak, 300.0)
	expect(oak.bark < oak.max_bark, "and no more than it can hold")
	var ward := sim._add_unit("bulb", c + Vector2(-3, 1.5), 1, 2)
	run(sim, 0.05)
	expect(ward.aura_armor == D.stats("bulb").passive.aura.armor and oak.aura_armor == ward.aura_armor, "a bulb armours allies near it")
	# Young and mines.
	q = fresh_at.call()
	sim = q[0]
	still.call(sim, sim.rooms[4].centre)
	var nest := sim._add_unit("nest", c, 1, 2)
	run(sim, 0.2)
	var young: Array = sim.units.filter(func(u: Dictionary) -> bool: return u.has("expires"))
	expect(young.size() == D.stats("nest").passive.spawn.n and nest.hp == nest.max_hp, "a nest hatches young in a wave")
	run(sim, D.stats("nest").passive.spawn.life)
	expect(young.all(func(u: Dictionary) -> bool: return not sim.units.has(u)), "and they do not last")
	q = fresh_at.call()
	sim = q[0]
	var bike := sim._add_unit("outrider", c, 1, 2)
	still.call(sim, sim.rooms[4].centre)
	run(sim, 1.0)
	expect(sim.zones.size() == 1 and sim.zones[0].kind == "mine", "an outrider leaves a mine")
	sim.units.erase(bike)
	foe = still.call(sim, sim.zones[0].pos + Vector2(0.5, 0))
	run(sim, 0.1)
	expect(sim.zones.is_empty() and foe.hp < 1e6, "that goes off under a bug")
	q = fresh_at.call()
	sim = q[0]
	var grub := sim._add_unit("creeperling", c, 1, 2)
	foe = still.call(sim, grub.pos + Vector2(1.0, 0))
	run(sim, 1.0)
	expect(not sim.units.has(grub) and foe.hp < 1e6 - 50.0, "a creeperling bursts on what it bites")


func check_turrets() -> void:
	var gun: Dictionary = D.UNITS.bombardier.ability # his own is for rounds: here one that is set down before the round, and again after it fell
	D.UNITS.bombardier.ability = {"name": "build", "rebuild": true, "turret": "mortar", "cd": 22.0, "life": 15.0, "aim": true}
	var sim := empty()
	var room: Dictionary = sim.rooms[1]
	var maker := sim._add_unit("bombardier", room.centre, 1, 1)
	var want: Vector2 = room.centre + Vector2(0, 2.5)
	expect(sim.cast(maker.id, want) and sim.turrets.size() == 1, "in the build phase a builder's Q sets down a turret")
	var t: Dictionary = sim.turrets[0]
	expect(t.kind == "mortar" and sim.room_at(t.pos) == 1 and t.pos.distance_to(want) < 1.5, "the turret stands in the builder's room, near where it was aimed")
	expect(not sim.can_place(Vector2i(t.pos.floor())), "not on top of another")
	expect(sim.cast(maker.id, want + Vector2(2, 0)) and sim.turrets.size() == 1 and sim.turrets[0].pos.distance_to(want + Vector2(2, 0)) < 1.0, "in the build phase it can be set down again elsewhere")
	t = sim.turrets[0]
	sim.state = "wave"
	expect(not sim.cast(maker.id, want), "in a wave the builder waits out its cooldown")
	sim.state = "build"
	run(sim, 10.0)
	expect(t.life == t.max_life, "a turret set in the build phase does not age before the wave")
	var hall := Vector2(room.hi.x + 1.5, room.centre.y)
	var other := sim._add_unit("astronaut", room.centre, 1, 1)
	for spot: Vector2 in [hall, sim.rooms[4].centre, sim.rooms[0].centre + Vector2(1, 2)]:
		expect(sim.cast(other.id, spot) and Vector2i(sim.turrets[-1].pos.floor()) == Vector2i(spot.floor()), "a turret goes on the very cell clicked, in any room or hall")
	var had := sim.turrets.size()
	expect(not sim.cast(other.id, sim.nest) and not sim.cast(other.id, Vector2(sim.rooms[1].lo.x + 3, 0.5)) and sim.turrets.size() == had, "but not at the nest, nor in the rock")
	var rebuild := empty()
	var b := rebuild._add_unit("astronaut", rebuild.rooms[2].centre, 1, 2)
	var spot: Vector2 = rebuild.rooms[2].centre + Vector2(1, 2)
	rebuild.cast(b.id, spot)
	rebuild.state = "wave"
	rebuild._queue = ["basic"]
	rebuild._spawn_t = 999.0
	run(rebuild, D.stats("astronaut").ability.life + 0.5)
	expect(rebuild.turrets.is_empty(), "in the wave it falls when its time is up")
	run(rebuild, D.stats("astronaut").ability.cd - D.stats("astronaut").ability.life + 0.5)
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
	run(sim, D.UNITS.bombardier.ability.life + 0.1)
	expect(sim.turrets.filter(func(x: Dictionary) -> bool: return x.kind == "mortar").is_empty(), "a built turret falls when its time is up")
	D.UNITS.bombardier.ability = gun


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


## Every text a player reads fills all its numbers, and with the right ones.
func check_words() -> void:
	var theirs := RegEx.create_from_string("(?i)\\b(cloak\\w*|abduct\\w*|stim\\w*|siege\\w*|burrow|burrowed|yamato|stasis|nuke\\w*|creep\\w*|changeling\\w*|blink\\w*|warp\\w*|fungal|psionic|graviton)\\b")
	var spoken: Array = View.ABILITY_KEYS.values() + Words.ABILITY.values() + Words.TRAITS.values()
	for k: String in D.UNITS:
		spoken.append_array([D.UNITS[k].name, Words.desc(k)])
	var plain := RegEx.create_from_string("\\{[^}]*\\}")
	var copied := spoken.filter(func(t: String) -> bool: return theirs.search(plain.sub(t, "", true)) != null)
	expect(copied.is_empty(), "abilities and units go by names of our own: " + str(copied))
	var texts := {}
	for kind: String in D.UNITS:
		texts[kind] = Words.desc(kind)
		expect(Words.about(kind) != "", "%s has a description" % kind)
		var s: Dictionary = D.stats(kind)
		for key: String in ["ability", "mode"]:
			if s.has(key):
				texts[kind + " " + key] = Words.ability(s[key], kind)
				expect(Words.ability(s[key], kind) != "", "%s says what %s does" % [kind, s[key].name])
		for t: String in s.get("passive", {}):
			if Words.TRAITS.has(t):
				texts[kind + " " + t] = Words.trait_of(t, s.passive)
	for id: String in D.ARTIFACTS:
		texts[id] = Words.fill(D.ARTIFACTS[id].desc, D.ARTIFACTS[id])
	for id: String in D.FEATURES:
		texts[id] = Words.fill(D.FEATURES[id].desc, D.FEATURES[id])
	var bugs := RegEx.create_from_string("(?i)\\bbugs?\\b")
	for id: String in texts:
		var said: String = texts[id]
		expect(not "{" in said and not "}" in said, "every number in the words of %s is there: %s" % [id, said])
		expect(not "going back" in said.to_lower() and bugs.search(said) == null, "%s never says going back or bug" % id)
	var hit := func(x: float) -> String: return Words.num(x * D.ALLY_POWER)
	expect(("%s health/s" % hit.call(D.stats("medic").dmg)) in Words.about("medic"), "a medic's words give the healing its card shows")
	expect((hit.call(D.stats("bastion", true).dmg) + " damage within 2 tiles") in Words.about("bastion"), "a path's words read its own siege")
	expect(("costs %s health" % Words.num(D.stats("skirmisher").ability.cost)) in Words.about("skirmisher"), "and its own ability, with shares as percent")
	expect(("for %s s" % Words.num(D.stats("archer").ability.time)) in Words.about("skirmisher"), "and what it keeps from its base")
	expect((hit.call(D.TURRETS.lightning.dmg) + " damage every 2 s") in Words.about("mechanic"), "a builder's words read its turret")
	expect((Words.num(D.stats("cruiser").ability.dmg) + " damage") in Words.ability(D.stats("cruiser").ability, "cruiser"), "an ability's damage is what it deals")
	expect("Hatches 2 burstlings" in Words.about("creeper_nest") and "80 damage" in Words.about("creeper_nest"), "a nest's words read its young")
	expect(Words.fill("{a} tiles, {b} tiles, {gone}", {"a": 1.0, "b": 2.5}) == "1 tile, 2.5 tiles, {gone}", "one tile is one tile, and a missing number shows")
	expect("an 8-tile line" in Words.about("croc") and Words.fill("a {a}-tile line", {"a": 6.0}) == "a 6-tile line", "six tiles take a, eight take an")
	# What the words promise is what the rules do.
	var sim := empty()
	var u := sim._add_unit("elder_bloom", sim.rooms[1].centre, 1, 1)
	expect(Words.num(sim.unit_stat(u, "dmg")) == hit.call(D.stats("elder_bloom").dmg), "what the words call damage is what the card shows")
	sim._add_bug("brute", u.pos + Vector2(2, 0))
	var b: Dictionary = sim.bugs[-1]
	var hp: float = b.hp
	sim._index()
	u.energy = 100.0
	expect(sim.cast(u.id) and ("%s damage" % Words.num(hp - b.hp)) in Words.about("elder_bloom"), "a cast deals the damage in its words, armor or not")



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
	sim.state = "build"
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
	var w := sim._add_unit("thunderer", c + Vector2(0, 3), 1, 1)
	w.hp = w.max_hp * 0.2
	run(sim, 60.0)
	expect(is_equal_approx(w.hp, w.max_hp * D.stats("thunderer").passive.regen_cap), "a thunderer repairs itself up to half")
	var m := sim._add_unit("medic", c + Vector2(1, 0), 1, 1)
	g.hp = g.max_hp * 0.3
	expect(not sim.cast(m.id), "an ability a unit uses by itself takes no orders")
	run(sim, 1.0)
	expect(m.ab > 0.0 and g.hp > g.max_hp * 0.5, "a medic mends hurt allies by itself")
	# One healer to a unit: more medics heal more units, not one unit faster.
	var healed := func(medics: int, hurt: int) -> Array:
		var ward := empty()
		var bed: Vector2 = ward.rooms[2].centre
		var sick: Array = []
		for i in hurt:
			var u := ward._add_unit("wolf", bed, 1, 2) # light, as a Medic heals nobody else
			u.max_hp = 1000.0
			u.pos = bed + Vector2(0, i * 2.5)
			u.order.at = u.pos
			u.hp = 100.0 + i
			sick.append(u)
		for i in medics:
			var nurse := ward._add_unit("medic", bed, 1, 2)
			nurse.pos = bed + Vector2(-2.0, i * 0.9)
			nurse.order.at = nurse.pos
		var was: Array = sick.map(func(u: Dictionary) -> float: return u.hp)
		run(ward, 6.0)
		return range(hurt).map(func(i: int) -> float: return sick[i].hp - was[i])
	var alone: Array = healed.call(1, 1)
	var trio: Array = healed.call(3, 1)
	expect(alone[0] > 60.0 and trio[0] < alone[0] + 8.0, "three medics heal one unit no faster than one does (%.0f and %.0f)" % [trio[0], alone[0]])
	var two: Array = healed.call(2, 2)
	expect(two.min() > 50.0, "two medics see to two units at once (%s)" % [two])
	var spot := sim._add_unit("pack_alpha", c + Vector2(-1, 0), 1, 1)
	run(sim, 0.1)
	expect(g.aura_dmg > 0.0 and sim.unit_stat(g, "dmg") > D.stats("guard").dmg * D.ALLY_POWER, "a pack alpha's aura lifts nearby allies' damage")
	sim.units.erase(spot)
	var b := sim._add_unit("bulwark", sim.rooms[3].centre, 1, 3)
	var bug := a_bug(sim, b.pos + Vector2(2.0, 0))
	run(sim, 0.1)
	expect(bug.taunt == b.id and bug.taunt_t > 0.0, "a bulwark taunts bugs around it")
	var spiked := sim._add_unit("razorback", sim.rooms[4].centre, 1, 4)
	var biter := a_bug(sim, spiked.pos + Vector2(1.0, 0), 500.0)
	sim._hurt_squad(spiked, 20.0, biter)
	expect(biter.hp == 500.0 - D.stats("razorback").passive.thorns, "thorns hurt the bug that bites")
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
	"test_nest": {"emoji": "🪺", "name": "Nest", "pack": "beasts", "hp": 400.0, "dmg": 0.0, "rate": 1.0, "range": 0.5, "speed": 0.0, "r": 0.6, "role": "melee", "passive": {"den": {"radius": 3.0, "speed": 0.3, "heal": 0.01}}},
	"test_digger": {"emoji": "🦔", "name": "Digger", "pack": "beasts", "hp": 200.0, "dmg": 10.0, "rate": 1.0, "range": 0.3, "speed": 4.0, "r": 0.45, "role": "melee", "passive": {"deep": true}},
	"test_beast": {"emoji": "🐺", "name": "Beast", "pack": "beasts", "hp": 200.0, "dmg": 10.0, "rate": 1.0, "range": 0.3, "speed": 4.0, "r": 0.45, "role": "melee"},
	"test_heartwood": {"emoji": "🌳", "name": "Heartwood", "pack": "plants", "hp": 600.0, "dmg": 0.0, "rate": 1.0, "range": 0.5, "speed": 0.0, "r": 0.6, "role": "melee", "passive": {"name": "root", "feed": 0.05}},
	"test_plant": {"emoji": "🌿", "name": "Plant", "pack": "plants", "hp": 200.0, "dmg": 10.0, "rate": 1.0, "range": 0.3, "speed": 3.0, "r": 0.45, "role": "melee", "bark": 60.0, "ability": {"name": "hop", "cd": 8.0, "range": 6.0}},
}


func check_crossing() -> void:
	for k: String in TEST_KINDS:
		D.UNITS[k] = TEST_KINDS[k]
	check_airlift()
	check_ships()
	check_den()
	check_tunnel()
	check_roots()
	check_bark()
	for k: String in TEST_KINDS:
		D.UNITS.erase(k)
	if D.UNITS.has("swift_nurse"):
		var sim := empty()
		var c: Vector2 = sim.rooms[2].centre
		var n := sim._add_unit("swift_nurse", c, 1, 2)
		var wolf := sim._add_unit("wolf", c + Vector2(1, 0), 1, 2)
		sim.step()
		expect(n.air and wolf.aura_speed == D.stats("swift_nurse").passive.den.speed, "a flying nurse hurries the beasts under it")
	if D.UNITS.has("ambulance"):
		var sim := empty()
		var h := sim._add_unit("ambulance", sim.rooms[2].centre, 1, 2)
		var b := a_bug(sim, h.pos + Vector2(0.5, 0))
		run(sim, 1.0)
		expect(b.hp == 1e6 and h.cd <= 0.0, "a transport never attacks")
	if D.UNITS.has("heartwood"):
		expect(Squad.has_trait(D.UNITS.heartwood, "root"), "the Heartwood roots its room")
	for k: String in ["nest", "creeper_nest", "stone_nest"]:
		var den: Dictionary = D.stats(k).get("passive", {}).get("den", {})
		expect(den.get("radius", 0.0) > 0.0 and den.get("speed", 0.0) > 0.0 and den.get("heal", 0.0) > 0.0, "%s hurries and heals the beasts around it" % k)


## Every ship takes light ground troops of its own pack and nobody else.
func check_ships() -> void:
	var ships: Array = D.UNITS.keys().filter(func(k: String) -> bool: return D.UNITS[k].has("carry") and not TEST_KINDS.has(k))
	ships.sort()
	expect(ships == ["ambulance", "battle_bus", "freighter", "gazer", "hauler", "seed_gate", "skiff"], "every faction has a ship, Humans a bus too, and no Special is one (%s)" % [ships])
	for ship: String in ships:
		var wrong: Array = []
		var taken := 0
		var sim := empty()
		var c: Vector2 = sim.rooms[0].centre
		for k: String in D.UNITS:
			var s: Dictionary = D.UNITS[k]
			if TEST_KINDS.has(k) or s.has("carry") or s.get("hatch", false):
				continue
			sim.units.clear()
			sim._index()
			var h := sim._add_unit(ship, c, 1, 0)
			var u := sim._add_unit(k, c + Vector2(0.5, 0), 1, 0)
			sim.order([h.id], "load", u.pos, u.id)
			run(sim, 0.2)
			var may: bool = s.pack == D.UNITS[ship].pack and s.weight == "light" and not s.has("tier") and not s.get("air", false)
			taken += 1 if may else 0
			if h.cargo.has(u) != may:
				wrong.append(k)
		expect(wrong.is_empty() and taken >= 5, "%s carries light ground troops of its own pack, no heroes (%d kinds; wrong: %s)" % [ship, taken, wrong])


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
	run(sim, 8.0)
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


## A den hurries and heals its own pack on the ground around it, and nobody else.
func check_den() -> void:
	var sim := empty()
	var c: Vector2 = sim.rooms[1].centre
	sim._add_unit("test_nest", c, 1, 1)
	var b := sim._add_unit("test_beast", c + Vector2(1.5, 0), 1, 1)
	var far := sim._add_unit("test_beast", c + Vector2(4.5, 0), 1, 1)
	var t := sim._add_unit("test_trooper", c + Vector2(1.5, 1), 1, 1)
	var bat := sim._add_unit("bat", c + Vector2(1.5, -1), 1, 1)
	for u: Dictionary in [b, far, t]:
		u.hp = u.max_hp * 0.5
	run(sim, 1.0)
	expect(is_equal_approx(b.hp, b.max_hp * 0.51), "a den heals a beast near it a share of its health a second")
	expect(is_equal_approx(sim.haste(b), 1.3) and sim.haste(far) == 1.0 and far.hp == far.max_hp * 0.5, "and hurries it, only within its reach")
	expect(sim.haste(t) == 1.0 and t.hp == t.max_hp * 0.5 and sim.haste(bat) == 1.0, "neither other packs nor flyers")
	sim._add_unit("test_nest", c + Vector2(0, 2), 1, 1)
	run(sim, 1.0)
	expect(is_equal_approx(b.hp, b.max_hp * 0.52) and is_equal_approx(sim.haste(b), 1.3), "two dens do no more than one")
	var from: Vector2 = b.pos
	sim.order([b.id], "move", c + Vector2(2.8, 0))
	sim.step()
	expect(b.pos.distance_to(from) > D.stats("test_beast").speed * Squad.DT * 1.2, "it walks faster there")
	sim.units = [b]
	sim._index()
	sim.step()
	expect(sim.haste(b) == 1.0, "and no longer once the dens are gone")


func check_tunnel() -> void:
	var sim := empty()
	var c: Vector2 = sim.rooms[1].centre
	var d := sim._add_unit("test_digger", c, 1, 1)
	var b := sim._add_unit("test_beast", c + Vector2(1, 0), 1, 1)
	var spot: Vector2 = sim.rooms[3].centre + Vector2(1, 1)
	expect(not sim.tunnel(b.id, spot), "a beast that does not dig stays where it is")
	expect(not sim.tunnel(d.id, c + Vector2(2, 0)), "a digger digs only to another room")
	expect(sim.tunnel(d.id, spot), "and to any spot there")
	expect(not sim.units.has(d) and sim.find(d.id).is_empty(), "underground it is off the board")
	var trip: float = sim.away[0].time
	run(sim, trip - 0.2)
	expect(not sim.units.has(d), "the trip takes distance / tunnel speed")
	run(sim, 0.4)
	expect(sim.units.has(d) and d.room == 3 and d.pos.distance_to(spot) < 1.0, "it surfaces there, in that room")


## A Heartwood feeds the bark of every plant in its room, whatever is biting them.
func check_roots() -> void:
	var sim := empty()
	var c: Vector2 = sim.rooms[0].centre
	var hw := sim._add_unit("test_heartwood", c, 1, 0)
	var p := sim._add_unit("test_plant", c + Vector2(2, 0), 1, 0)
	var g := sim._add_unit("test_trooper", c + Vector2(-2, 0), 1, 0)
	var other := sim._add_unit("test_plant", sim.rooms[2].centre, 1, 2)
	sim.step()
	expect(sim.rooted(0) and not sim.rooted(2), "a Heartwood roots its room")
	expect(is_equal_approx(sim.fed(p), 0.05) and sim.fed(g) == 0.0 and sim.fed(other) == 0.0, "and feeds the plants in it, not other packs or rooms")
	for u: Dictionary in [p, other]:
		sim._hurt_squad(u, 30.0)
	run(sim, 1.0)
	expect(absf(p.bark - p.max_bark * 0.55) < 0.2 and other.bark == other.max_bark * 0.5, "their bark grows back at once, where others wait")
	var was: float = p.bark
	for i in 4:
		sim._hurt_squad(p, 1.0)
		run(sim, 1.0)
	expect(p.bark > was + 6.0, "even while something bites them")
	sim.units.erase(hw)
	sim._index()
	sim.step()
	expect(not sim.rooted(0) and sim.fed(p) == 0.0, "a room with no Heartwood is not rooted")
	# Seed hop: through a hall into the next room.
	var hop := sim._add_unit("test_plant", Vector2(sim.rooms[1].hi.x - 0.35, sim.rooms[1].centre.y), 1, 1)
	hop.pos.x = sim.rooms[1].hi.x - 0.35
	var to := Vector2(sim.rooms[2].lo.x + 0.4, sim.rooms[1].centre.y)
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
	expect(p.bark > 0.0 and p.bark < p.max_bark, "then grows back")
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
	var a := play(Bot.new(true), 7, 45.0)
	var b := play(Bot.new(true), 7, 45.0)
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
	D.RELICS = true
	v.restart(3)
	v.paused = true
	var sim: Squad = v.sim
	v._take_events()
	for k: String in ["guard", "bat", "mechanic"]:
		sim._add_unit(k, sim.rooms[0].centre, 1, 0)
	sim.turrets.append({"id": 9001, "kind": "laser", "pos": sim.rooms[0].centre + Vector2(2, 0), "hp": 1.0, "max_hp": 1.0, "cd": 0.0, "life": 9.0, "max_life": 9.0, "aim": 0.0, "firing": false, "beam": Vector2.ZERO, "room": 0, "plinth": false, "power": 1.0})
	var view_at: Vector2 = v.pan
	sim._end_round()
	v._take_events()
	await process_frame
	var cards := func() -> bool: return v._hits.any(func(h: Array) -> bool: return h[1] == "draft:0")
	expect(sim.state == "draft" and v._ruin.size() == 4 and not cards.call() and v.pan == view_at, "a cleared round first shows the army and turrets standing, where the camera was")
	v._animate(v.RUIN_WAIT + 0.01)
	await process_frame
	expect(v._ruin.is_empty() and not cards.call(), "then all of it blows up at once")
	v._animate(v.RUIN_REST)
	await process_frame
	expect(cards.call() and v.pan == view_at, "and the cards come up without moving the camera")
	var chosen: String = sim.draft[1]
	await tap_action(v, "draft:1")
	expect(v.held == 1 and sim.state == "draft", "a card is picked up first")
	expect(v.draft_rect(0).end.y < hud(v, Vector2(sim.vault.position)).y, "which brings up the artifact room, below the cards")
	await mouse(v, MOUSE_BUTTON_LEFT, hud(v, sim.slot_pos(4)), true)
	await mouse(v, MOUSE_BUTTON_LEFT, hud(v, sim.slot_pos(4)), false)
	expect(sim.state == "draft", "a taken slot refuses it")
	await mouse(v, MOUSE_BUTTON_LEFT, hud(v, sim.slot_pos(2)), true)
	await mouse(v, MOUSE_BUTTON_LEFT, hud(v, sim.slot_pos(2)), false)
	expect(sim.artifacts[2] == chosen and sim.state == "build" and v.held == -1, "a click on a free slot sets it down and opens the round")
	var seen_all: Rect2 = Rect2(v.position, Vector2(sim.size) * v.TILE * v.zoom)
	expect(v.zoom < 0.5 and v.screen.grow(1.0).encloses(seen_all), "and the whole map comes back into view")
	sim._end_round()
	v._take_events()
	v._animate(v.RUIN_WAIT + 0.01) # an artifact may have given units, which fall first
	v._animate(v.RUIN_REST)
	await process_frame
	chosen = sim.draft[0]
	await mouse(v, MOUSE_BUTTON_LEFT, v.draft_rect(0).get_center(), true)
	await motion(v, hud(v, sim.slot_pos(6)))
	await mouse(v, MOUSE_BUTTON_LEFT, hud(v, sim.slot_pos(6)), false)
	expect(sim.artifacts[6] == chosen, "and so does dragging a card onto one")
	D.RELICS = false
	Chain.lay(sim, ["hall"])
	sim.round = 1
	sim.chips = D.CHIPS_PER_ROUND[0]
	for k: String in sim.buffs:
		sim.buffs[k] = 0.0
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
	expect(v._hits.all(func(h: Array) -> bool: return h[1] != "attack") and v._hits.any(func(h: Array) -> bool: return h[1] == "hold"), "there is a Hold button and no Attack button")
	run(sim, 90.0)
	expect(sim.state == "build", "the build phase waits for Ready")
	# Ready leaves everyone's orders alone, and units still move and attack when told to.
	sim.order(ids, "stop")
	sim.order([ids[1]], "hold")
	sim.ready()
	sim.step()
	expect(sim.find(ids[0]).order.type == "stop" and sim.find(ids[1]).order.type == "hold", "Ready puts nobody on hold but those told to")
	v.selected = [ids[0]]
	var mover: Dictionary = sim.find(ids[0])
	var spot: Vector2 = c0 + Vector2(-3, 3)
	await mouse(v, MOUSE_BUTTON_RIGHT, hud(v, spot), true)
	await mouse(v, MOUSE_BUTTON_RIGHT, hud(v, spot), false)
	expect(mover.order.type == "move", "a right-click in battle orders a move")
	run(sim, 4.0)
	expect(mover.pos.distance_to(spot) < 0.6 and mover.order.type == "stop", "the unit walks there and stands idle")
	var prey := a_bug(sim, spot + Vector2(3, 0))
	sim._fill_buckets()
	await mouse(v, MOUSE_BUTTON_RIGHT, hud(v, prey.pos), true)
	await mouse(v, MOUSE_BUTTON_RIGHT, hud(v, prey.pos), false)
	expect(mover.order.type == "attack" and mover.order.target == prey.id, "a right-click on a bug attacks it")
	await key(KEY_H, false)
	expect(mover.order.type == "hold", "H holds")
	sim.order([mover.id], "stop")
	await tap_action(v, "hold")
	expect(mover.order.type == "hold", "and so does the Hold button")
	await key(KEY_F, false)
	await mouse(v, MOUSE_BUTTON_LEFT, hud(v, c0), true)
	await mouse(v, MOUSE_BUTTON_LEFT, hud(v, c0), false)
	expect(mover.order.type == "attack_move" and v.mode == "", "A then a click attack-moves")
	v.selected = ids.duplicate()
	sim.state = "build"
	sim._queue.clear()
	sim.bugs.clear()
	var archer: Dictionary = sim._add_unit("sporecaller", sim.rooms[0].centre, 1, 0)
	v.selected = [archer.id]
	await key(KEY_Q, false)
	expect(v.mode == "cast", "Q on an aimed ability waits for a spot")
	await mouse(v, MOUSE_BUTTON_LEFT, hud(v, archer.pos + Vector2(2, 0)), true)
	await mouse(v, MOUSE_BUTTON_LEFT, hud(v, archer.pos + Vector2(2, 0)), false)
	expect(archer.ab > 0.0 and sim.zones.size() == 1, "the click casts it there")
	sim.chips = 3000
	var before := sim.units.size()
	await tap_action(v, "roll")
	expect(sim.chips == 2000 and sim.units.size() > before, "the Roll button drops troops straight away")
	before = sim.units.size()
	sim.menu = ["guard"]
	sim.chips = 1000
	await tap_action(v, "shop")
	await tap_action(v, "buy:guard")
	expect(sim.units.size() == before + 1 and sim.units[-1].kind == "guard", "a shop tile buys that troop")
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
	Chain.lay(sim, ["hall", "hall"])
	v.focus = 1
	await key(KEY_TAB, false)
	expect(v.focus_room() == 0, "Tab cycles the focused room")
	# The camera goes by WASD and the arrow keys, never by the screen's edge.
	v.selected = [tank.id]
	v.mode = ""
	await key(KEY_A, false)
	expect(v.mode == "", "A is no attack key")
	var mid: Vector2 = v.screen.get_center()
	for side: Vector2 in [Vector2.ZERO, Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN, Vector2.ONE]:
		await motion(v, mid + side * (v.screen.size / 2.0 - Vector2.ONE * 2.0))
		expect(v._scroll_dir() == Vector2.ZERO, "a pointer leaves the map alone, at the screen's edge %s too" % side)
	for way: Array in [[KEY_A, KEY_LEFT, Vector2.LEFT], [KEY_D, KEY_RIGHT, Vector2.RIGHT], [KEY_W, KEY_UP, Vector2.UP], [KEY_S, KEY_DOWN, Vector2.DOWN]]:
		for code: Key in way.slice(0, 2):
			for down in [true, false]:
				var press := InputEventKey.new()
				press.keycode = code
				press.pressed = down
				Input.parse_input_event(press)
				Input.flush_buffered_events()
				expect(v._scroll_dir() == (-way[2] if down else Vector2.ZERO), "%s moves the camera while it is down" % OS.get_keycode_string(code))
				v.menu = true
				expect(v._scroll_dir() == Vector2.ZERO, "but not behind the menu")
				v.menu = false
	v._box = {"from": mid, "to": mid, "shift": false, "double": false}
	var was_pan: Vector2 = v.pan
	v._scroll(Vector2.RIGHT, 0.05)
	expect(v.pan != was_pan and (v._box.from - mid).is_equal_approx(v.pan - was_pan), "a selection box stays on its ground as the map scrolls")
	v._box = {}
	v.mode = ""
	await motion(v, mid)
	# The admin panel and its speed dial.
	await key(KEY_S, false)
	expect(not v.admin, "S alone does nothing")
	for meta: bool in [false, true]:
		var press := InputEventKey.new()
		press.keycode = KEY_S
		press.shift_pressed = true
		press.ctrl_pressed = not meta
		press.meta_pressed = meta
		press.pressed = true
		root.push_input(press)
		expect(v.admin != meta, "Ctrl or Cmd + Shift + S toggles the admin panel")
	v.admin = true
	v.paused = false
	await tap_action(v, "speed:3")
	var from: int = sim.tick
	for i in 30:
		v._process(1.0 / 60.0)
	expect(v.speed == 2.0 and absi(sim.tick - from - Squad.TICK_HZ) <= 2, "at x2 the game runs twice as fast (%d ticks)" % (sim.tick - from))
	v.speed = 1.0
	v.admin = false
	v.paused = true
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
## click tunnels a digger.
## The selection panel: pages of a fixed size, a tile picks its unit, and one unit shows its card.
func check_selection() -> void:
	var v: Node2D = View.new()
	root.add_child(v)
	await process_frame
	v.restart(3)
	v.paused = true
	v.sim.units.clear()
	v.screen = Rect2(0, 0, 1280, 720)
	var ids: Array = []
	for i in 48:
		ids.append(v.sim._add_unit("guard" if i < 20 else "archer", v.sim.rooms[0].centre, 1, 0).id)
	v.selected = ids.duplicate()
	var shown := func() -> Array: return v._hits.map(func(h: Array) -> String: return h[1])
	var tiles := func() -> int: return shown.call().filter(func(a: String) -> bool: return a.begins_with("unit:")).size()
	await process_frame
	expect(tiles.call() == 20 and "page:2" in shown.call() and not "page:3" in shown.call(), "forty-eight units take three pages of twenty")
	var window := func() -> Array: return v._hits.filter(func(h: Array) -> bool: return h[1] == "panel" and h[0].end.y > 690).map(func(h: Array) -> Rect2: return h[0])
	var shared: Array = window.call()
	expect(shared.size() == 1, "the selection has one window")
	await tap_action(v, "page:2")
	await process_frame
	expect(tiles.call() == 8 and v.selected.size() == 48 and "unit:%d" % ids[47] in shown.call(), "a tab shows the last page and keeps the selection")
	await tap_action(v, "unit:%d" % ids[43])
	expect(v.selected == [ids[43]], "a tile selects just that unit")
	await process_frame
	expect(tiles.call() == 0 and not "page:0" in shown.call(), "which then shows its card instead of tiles")
	expect(window.call().size() == 1 and window.call()[0].size == shared[0].size and window.call()[0].position.y == shared[0].position.y, "in the same window: %s, %s" % [window.call(), shared])
	v.selected = ids.slice(0, 3)
	v.sites = [v.CRYSTAL]
	v.queue_redraw()
	await process_frame
	await process_frame
	expect(window.call().size() == 1 and window.call()[0].size == shared[0].size and tiles.call() == 4, "a structure selected with units is one more tile")
	v.selected = []
	v.sites = [v.CRYSTAL]
	await process_frame
	await process_frame
	expect(window.call().size() == 1 and tiles.call() == 0 and window.call()[0].position.y == shared[0].position.y, "and a structure's takes that window with nothing selected")
	v.sites = []
	v.selected = ids.duplicate()
	await key(KEY_1, true)
	await key(KEY_1, false)
	expect(v._page == 0, "recalling a group opens its first page")
	var archer: Dictionary = v.sim.find(ids[43])
	expect(v.damage_text(archer).begins_with(v._num(v.sim.unit_stat(archer, "dmg"))) and v.unit_tags(archer) == ["Light", "Ranged", "Humans"], "the card tells an archer's damage and tags")
	for kind: String in D.UNITS:
		var u: Dictionary = v.sim._add_unit(kind, v.sim.rooms[0].centre, 1, 0)
		var tags: Array = v.unit_tags(u)
		expect(v.damage_text(u) != "" and tags.size() >= 3 and tags[0] in ["Light", "Armored"], "%s has a card" % kind)
	v.queue_free()
	await process_frame


## A click on a structure shows its card: the crystal, turrets, walls, artifacts and the spawner.
func check_structure_cards() -> void:
	var v: Node2D = View.new()
	root.add_child(v)
	await process_frame
	D.RELICS = true
	v.restart(3)
	D.RELICS = false
	v.paused = true
	var sim: Squad = v.sim
	v.screen = Rect2(0, 0, 1280, 720)
	v.set_zoom(1.0)
	var room: int = sim.homes()[-1]
	var c: Vector2 = sim.rooms[room].centre
	v.look_at_tile(c)
	await process_frame
	var click := func(at: Vector2) -> void:
		await mouse(v, MOUSE_BUTTON_LEFT, at, true)
		await mouse(v, MOUSE_BUTTON_LEFT, at, false)
		await process_frame
	sim.units.clear()
	sim.bugs.clear()
	sim._index()
	var chem := sim._add_unit("astronaut", c + Vector2(-3, 2), 1, room)
	expect(sim.cast(chem.id, c), "a builder sets its turret down")
	var t: Dictionary = sim.turrets[0]
	sim.turrets.append({"id": sim._id(), "kind": "stone", "maker": "bulb", "pos": c + Vector2(3, 0), "hp": 40.0, "max_hp": 50.0, "cd": 0.0, "life": 9.0, "aim": 0.0, "firing": false})
	var wall: Dictionary = sim.turrets[1]
	v.selected = [chem.id]
	for body: Dictionary in [t, wall]:
		await click.call(hud(v, body.pos))
		await process_frame
		expect(v.sites == [body.id] and v.selected.is_empty(), "a click on a %s shows its card" % body.kind)
		expect(v._hits.any(func(h: Array) -> bool: return h[1] == "panel" and h[0].position.y == v.card.top), "and it is drawn")
	for kind: String in D.TURRETS:
		t.kind = kind
		v.sites = [t.id]
		v.queue_redraw()
		await process_frame
		await process_frame
		expect(v.sites == [t.id] and not v.card.chips.is_empty() and v.card.chips[0].name == "Stands", "a %s turret says how long it stands" % kind)
	sim.turrets.erase(t)
	sim._index()
	await process_frame
	await process_frame
	expect(v.sites.is_empty(), "a turret's card goes with it")
	for spot: Array in [[sim.hive, v.CRYSTAL], [sim.hive + Vector2(0, -1.8), v.CRYSTAL], [sim.nest, v.SPAWNER], [sim.slot_pos(sim.artifacts.find("mint")), v.RELIC - sim.artifacts.find("mint")]]:
		v.look_at_tile(spot[0])
		await process_frame
		await click.call(hud(v, spot[0]))
		await process_frame
		expect(v.sites == [spot[1]] or spot[1] == v.SPAWNER and v.watched == spot[1] and v.sites.is_empty(), "a click on the crystal, the spawner or an artifact shows its card (%s, %d for %d)" % [v.sites, v.watched, spot[1]])
	var near_hive := sim._add_unit("archer", sim.hive + Vector2(0, 1.2), 1, 0)
	v.look_at_tile(sim.hive)
	await process_frame
	await click.call(hud(v, near_hive.pos))
	expect(v.selected == [near_hive.id] and v.sites.is_empty() and v.watched == v.NOTHING, "a troop before the crystal is picked first")
	v.queue_free()
	await process_frame


## Structures are selected as units are: click, Shift, Ctrl, double-click, box, groups and tiles.
func check_structure_controls() -> void:
	var v: Node2D = View.new()
	root.add_child(v)
	await process_frame
	v.restart(3)
	v.paused = true
	var sim: Squad = v.sim
	v.screen = Rect2(0, 0, 1280, 720)
	v.set_zoom(1.0)
	var c: Vector2 = sim.rooms[sim.homes()[-1]].centre
	v.look_at_tile(c)
	sim.units.clear()
	sim.bugs.clear()
	var guns: Array = []
	for q: Array in [["glue", Vector2(-2, 0)], ["glue", Vector2(0, 0)], ["laser", Vector2(2, 0)]]:
		var t := {"id": sim._id(), "kind": q[0], "pos": c + q[1], "hp": 200.0, "max_hp": 300.0, "cd": 0.0, "life": 1e6, "max_life": 1e6, "aim": 0.0, "firing": false, "beam": Vector2.ZERO, "room": 0}
		sim.turrets.append(t)
		guns.append(t.id)
	var troop := sim._add_unit("archer", c + Vector2(0, 2.5), 1, sim.homes()[-1])
	sim._index()
	await process_frame
	var press := func(at: Vector2, held := "", twice := false, button := MOUSE_BUTTON_LEFT) -> void:
		for down: bool in [true, false]:
			var ev := InputEventMouseButton.new()
			ev.button_index = button
			ev.pressed = down
			ev.double_click = twice and down
			ev.ctrl_pressed = held == "ctrl"
			ev.shift_pressed = held == "shift"
			await push(ev, at)
	var on := func(i: int) -> Vector2: return hud(v, sim.turrets[i].pos)
	for how: Array in [["ctrl", false, MOUSE_BUTTON_LEFT], ["", true, MOUSE_BUTTON_LEFT], ["ctrl", false, MOUSE_BUTTON_RIGHT]]:
		v._choose([])
		await press.call(on.call(0), how[0], how[1], how[2])
		expect(v.sites == guns.slice(0, 2) and v.selected.is_empty(), "Ctrl+click or a double-click takes every turret of that kind (%s)" % [how])
	await press.call(on.call(2), "shift")
	expect(v.sites == guns, "Shift+click adds a turret")
	await press.call(on.call(0), "shift")
	expect(v.sites == guns.slice(1), "and takes one out")
	await press.call(hud(v, v._unit_drawn(troop)), "shift")
	expect(v.sites == guns.slice(1) and v.selected == [troop.id], "and mixes them with troops")
	await key(KEY_4, true)
	v._choose([])
	await key(KEY_4, false)
	expect(v.sites == guns.slice(1) and v.selected == [troop.id], "a group remembers both")
	await press.call(hud(v, troop.pos + Vector2(3, 0)), "", false, MOUSE_BUTTON_RIGHT)
	expect(troop.order.type == "move", "orders still reach the troops")
	v._choose(guns)
	await process_frame
	await process_frame
	var tile := func(id: int) -> Vector2:
		for h: Array in v._hits:
			if h[1] == "unit:%d" % id:
				return h[0].get_center()
		return Vector2.INF
	await press.call(tile.call(guns[0]), "ctrl")
	expect(v.sites == guns.slice(0, 2), "Ctrl+click on a tile keeps that kind")
	await process_frame
	await process_frame
	await press.call(tile.call(guns[1]))
	expect(v.sites == [guns[1]], "a click on a tile takes that turret alone")
	var drag := func(from: Vector2, to: Vector2) -> void:
		await mouse(v, MOUSE_BUTTON_LEFT, hud(v, c + from), true)
		await motion(v, hud(v, c + to))
		await mouse(v, MOUSE_BUTTON_LEFT, hud(v, c + to), false)
	await drag.call(Vector2(-3, -1.2), Vector2(3, 1.2))
	expect(v.sites == guns and v.selected.is_empty(), "a box takes turrets")
	await drag.call(Vector2(-3, -1.2), Vector2(3, 3.2))
	expect(v.sites.is_empty() and v.selected == [troop.id], "but only the troops when it holds any")
	v._choose(guns)
	await key(KEY_ESCAPE, false)
	expect(v.sites.is_empty() and not v.menu, "Escape lets structures go before it opens the menu")
	v.queue_free()
	await process_frame


## What the pointer is on gets a ring; a target of an order blinks and leaves no marker on the ground.
func check_target_rings() -> void:
	var v: Node2D = View.new()
	root.add_child(v)
	await process_frame
	v.restart(3)
	v.paused = true
	var sim: Squad = v.sim
	v.screen = Rect2(0, 0, 1280, 720)
	v.set_zoom(1.0)
	var room: int = sim.homes()[-1]
	var c: Vector2 = sim.rooms[room].centre
	v.look_at_tile(c)
	sim.units.clear()
	sim.bugs.clear()
	sim.state = "wave"
	var m := sim._add_unit("mosquito", c + Vector2(-2, 0), 1, room)
	var mate := sim._add_unit("archer", c + Vector2(-2, 2), 1, room)
	var z := a_bug(sim, c + Vector2(2, 0))
	sim.turrets.append({"id": sim._id(), "kind": "glue", "pos": c + Vector2(2, 2.5), "hp": 300.0, "max_hp": 300.0, "cd": 0.0, "life": 1e6, "aim": 0.0, "firing": false, "beam": Vector2.ZERO, "room": room})
	var t: Dictionary = sim.turrets[-1]
	sim._index()
	var on := func(at: Vector2) -> Vector2:
		await motion(v, hud(v, at))
		await process_frame
		return hud(v, at)
	for x: Dictionary in [mate, z, t]:
		await on.call(x.pos)
		expect(v._aim == {"id": x.id, "col": v.HOVER} and v._cursor == "", "the pointer on a %s rings it grey" % x.kind)
	await on.call(c + Vector2(0, -2.5))
	expect(v._aim.is_empty(), "and on bare floor nothing")
	v.selected = [m.id]
	for q: Array in [[z, Ui.BAD], [mate, v.SELECT], [t, v.SELECT]]:
		v._blinks.clear()
		v._marks.clear()
		await mouse(v, MOUSE_BUTTON_RIGHT, await on.call(q[0].pos), true)
		expect(v._marks.is_empty() and v._blinks.size() == 1 and v._blinks[0].id == q[0].id and v._blinks[0].col == q[1], "a right-click on a %s blinks its ring" % q[0].kind)
	v._blinks.clear()
	await mouse(v, MOUSE_BUTTON_RIGHT, await on.call(c + Vector2(0, -2.5)), true)
	expect(v._marks.size() == 1 and v._blinks.is_empty(), "one on the floor marks the spot")
	v._marks.clear()
	await key(KEY_F, false)
	var at: Vector2 = await on.call(z.pos)
	expect(v._aim == {"id": z.id, "col": Ui.BAD} and v._cursor.ends_with("+"), "F lights the zombie under the pointer red, and the cursor with it")
	await mouse(v, MOUSE_BUTTON_LEFT, at, true)
	expect(m.order.type == "attack" and v._marks.is_empty() and v._blinks.size() == 1 and v.mode == "", "and a click on it blinks")
	await process_frame
	await process_frame
	expect(v._cursor == "", "then the arrow is back")
	for x: Dictionary in [mate, t]:
		v._blinks.clear()
		await key(KEY_F, false)
		at = await on.call(x.pos)
		expect(v._aim == {"id": x.id, "col": Ui.BAD}, "F lights a %s of ours red too" % x.kind)
		await mouse(v, MOUSE_BUTTON_LEFT, at, true)
		expect(m.order.type == "attack_own" and m.order.target == x.id and v._blinks[0].id == x.id, "and a click attacks it")
	await key(KEY_F, false)
	await mouse(v, MOUSE_BUTTON_LEFT, await on.call(v._unit_drawn(m)), true)
	expect(m.order.target != m.id, "but a unit never attacks itself")
	v._blinks.clear()
	v._marks.clear()
	m.ab = 0.0
	m.energy = D.ENERGY.max
	await on.call(z.pos)
	await key(KEY_Q, false)
	at = await on.call(z.pos)
	expect(v.mode == "cast" and v._aim == {"id": z.id, "col": Ui.BAD}, "an ability lights its target the same way")
	await mouse(v, MOUSE_BUTTON_LEFT, at, true)
	expect(v.mode == "" and v._marks.is_empty() and v._blinks.size() == 1 and v._blinks[0].id == z.id, "and blinks it when cast")
	v.queue_free()
	await process_frame
	expect(View.crosshair(Ui.BAD, true).get_size() == Vector2i.ONE * 17 * View.CURSOR_PX, "the cursor is whole pixels")


## A click on a zombie shows its card, live, and gives it no orders.
func check_enemy_card() -> void:
	var v: Node2D = View.new()
	root.add_child(v)
	await process_frame
	v.restart(3)
	v.paused = true
	var sim: Squad = v.sim
	sim.units.clear()
	v.screen = Rect2(0, 0, 1280, 720)
	v.set_zoom(1.0)
	var room: int = sim.rooms.size() - 1
	var c: Vector2 = sim.rooms[room].centre
	v.look_at_tile(c)
	var g := sim._add_unit("archer", c + Vector2(-3, 0), 1, room)
	var z := a_bug(sim, c + Vector2(1, 0), 150.0)
	var f := a_bug(sim, c + Vector2(3.5, 0), 100.0)
	f.kind = "ghoul"
	await process_frame
	var on := func(b: Dictionary) -> Vector2: return v.pan + v._middle(b, v._bug_air(b)) * v.zoom
	var click := func(at: Vector2) -> void:
		await mouse(v, MOUSE_BUTTON_LEFT, at, true)
		await mouse(v, MOUSE_BUTTON_LEFT, at, false)
		await process_frame
	v.selected = [g.id]
	await click.call(on.call(z))
	expect(v.watched == z.id and v.selected.is_empty(), "a click on a zombie looks at it instead of our squad")
	expect(v._hits.any(func(h: Array) -> bool: return h[1] == "panel" and h[0].position.y == v.card.top) and not v.command_rect().has_area(), "it has a card and no commands")
	var was: Dictionary = g.order.duplicate()
	await mouse(v, MOUSE_BUTTON_RIGHT, on.call(z) + Vector2(60, 60), true)
	await key(KEY_H, false)
	await key(KEY_F, false)
	expect(g.order == was and v.mode == "" and v.watched == z.id, "orders do nothing while one is looked at")
	z.slow = 0.4
	z.slow_t = 2.0
	z.stun = 1.5
	v.queue_redraw()
	await process_frame
	await process_frame
	var names: Array = v.card.chips.map(func(q: Dictionary) -> String: return q.name)
	expect(names == ["Stunned", "Slowed"], "the card shows what is on it as it comes: %s" % [names])
	await motion(v, v.card.chips[1].rect.get_center())
	await click.call(on.call(f))
	expect(v.watched == f.id, "a flyer is hit where it is drawn")
	await key(KEY_ESCAPE, false)
	expect(v.watched == -1 and not v.menu, "Escape puts the card away before it opens the menu")
	await click.call(on.call(f))
	await click.call(hud(v, g.pos))
	expect(v.watched == -1 and v.selected == [g.id], "a click on one of ours takes its place")
	var over: Vector2 = z.pos
	z.pos = g.pos + Vector2(0.1, 0)
	await click.call(hud(v, g.pos))
	expect(v.selected == [g.id] and v.watched == -1, "ours win where both stand")
	z.pos = over
	sim._fill_buckets()
	await mouse(v, MOUSE_BUTTON_RIGHT, hud(v, z.pos), true)
	expect(g.order.type == "attack" and g.order.target == z.id and v.selected == [g.id], "a right-click still attacks it")
	sim.order([g.id], "stop")
	await key(KEY_F, false)
	await click.call(hud(v, z.pos))
	expect(g.order.type == "attack" and g.order.target == z.id and v.watched == -1 and v.selected == [g.id], "and so does F and a click")
	await mouse(v, MOUSE_BUTTON_LEFT, hud(v, g.pos) - Vector2(60, 60), true)
	await motion(v, hud(v, f.pos) + Vector2(60, 60))
	await mouse(v, MOUSE_BUTTON_LEFT, hud(v, f.pos) + Vector2(60, 60), false)
	expect(v.selected == [g.id] and v.watched == -1, "a box takes only ours")
	await click.call(on.call(z))
	z.hp = 0.0
	sim._reap()
	await process_frame
	await process_frame
	expect(v.watched == -1, "the card goes when it dies")
	# Every state there is has words for it.
	f.merge({"stasis": 1.0, "lift": 1.0, "pin": 1.0, "slow": 0.5, "slow_t": 1.0, "expose": 0.2, "expose_t": 1.0, "taunt": g.id, "taunt_t": 1.0, "fear": 1.0, "lunge": 0.4, "risen": true}, true)
	names = v.card.on_bug(f).map(func(q: Dictionary) -> String: return q.name)
	expect(names == ["Frozen", "Lifted", "Rooted", "Slowed", "Exposed", "Taunted", "Afraid", "Charging", "Risen"], "every state of a zombie: %s" % [names])
	g.merge({"stim": 1.0, "ward": 50.0, "ward_t": 2.0, "veil": 1.0, "aura_dmg": 0.2, "aura_rate": 0.1, "aura_armor": 3.0, "aura_charge": 1.0, "expires": 5.0}, true)
	names = v.card.on_unit(g).map(func(q: Dictionary) -> String: return q.name)
	expect(names == ["Temporary", "Barrier", "Stealth", "Battle Brew", "Damage", "Rate", "Armor", "Recharge"], "and of one of ours: %s" % [names])
	g.seen = 0.3
	expect(v.card.on_unit(g).any(func(q: Dictionary) -> bool: return q.name == "Detected"), "a Seer's look shows on whom it falls")
	g.erase("expires")
	for kind: String in D.UNITS:
		for moded: bool in [false, true]:
			var u := sim._add_unit(kind, c, 1, room)
			u.moded = moded and D.stats(kind).has("mode")
			expect(v.card.unit_stats(u)[0] == ["Hits", D.hits(sim.ustats(u))], "%s: its card says what it hits" % kind)
			v.selected = [u.id]
			await process_frame
			sim.units.erase(u)
			sim._ids.erase(u.id)
	v.queue_free()
	await process_frame


func check_shop() -> void:
	var v: Node2D = View.new()
	root.add_child(v)
	await process_frame
	v.restart(3)
	v.paused = true
	v.sim.units.clear()
	v.selected = [v.sim._add_unit("guard", v.sim.rooms[0].centre, 1, 0).id]
	v.sim.chips = 5000
	v.screen = Rect2(0, 0, 1280, 720)
	await tap_action(v, "shop")
	await process_frame
	var shown := func() -> Array: return v._hits.map(func(h: Array) -> String: return h[1]).filter(func(a: String) -> bool: return a.begins_with("buy:"))
	var first: Array = v.sim.menu.map(func(k: String) -> String: return "buy:" + k)
	expect(first.size() == D.MENU and shown.call() == first, "the open shop shows the whole menu")
	expect(v._hits.filter(func(h: Array) -> bool: return h[1].begins_with("buy:") or h[1] == "reroll").all(func(h: Array) -> bool: return v._panel.encloses(h[0])), "inside its panel")
	expect(v._panel.end.y <= v.screen.end.y - 176 and not v._panel.intersects(v.command_rect()), "which stays clear of the selection and the command card")
	await tap_action(v, "reroll")
	await process_frame
	expect(v.sim.chips == 5000 - D.REROLL and shown.call() != first and shown.call().size() == D.MENU, "the Reroll button draws a new menu")
	await tap_action(v, "buy:" + v.sim.menu[-1])
	expect(v.sim.units[-1].kind == v.sim.menu[-1], "whose tiles buy")
	v.queue_free()
	await process_frame


## Aiming with the mouse lands where it points at every zoom, and single targets are caught by the pointer.
## Ctrl or Cmd with a click takes every unit of a kind, with A all of ours; and where the panels sit.
func check_shortcuts() -> void:
	var v: Node2D = View.new()
	root.add_child(v)
	await process_frame
	v.restart(5)
	v.paused = true
	var sim: Squad = v.sim
	sim.units.clear()
	var c: Vector2 = sim.rooms[0].centre
	for k: String in ["guard", "guard", "guard", "archer", "archer"]:
		var u := sim._add_unit(k, c, 1, 0)
		u.pos = c + Vector2(sim.units.size() * 1.3 - 4.0, 0)
	var young := sim._add_unit("hatchling", c + Vector2(0, 3), 1, 0)
	young.expires = 99.0
	var kinds := func() -> Array:
		var out: Array = v.selected.map(func(id: int) -> String: return sim.find(id).kind)
		out.sort()
		return out
	var all := ["archer", "archer", "guard", "guard", "guard"]
	var press := func(button: MouseButton, held_key: String, at: Vector2, twice := false) -> void:
		var ev := InputEventMouseButton.new()
		ev.button_index = button
		ev.pressed = true
		ev.double_click = twice
		ev.ctrl_pressed = held_key == "ctrl"
		ev.meta_pressed = held_key == "cmd"
		await push(ev, at)
		var up: InputEventMouseButton = ev.duplicate()
		up.pressed = false
		await push(up, at)
	v.zoom = 1.0
	v._zoom_to = 1.0
	v.look_at_tile(c)
	for q: Array in [[MOUSE_BUTTON_LEFT, "ctrl"], [MOUSE_BUTTON_LEFT, "cmd"], [MOUSE_BUTTON_RIGHT, "ctrl"]]:
		v.selected = []
		await press.call(q[0], q[1], hud(v, v._unit_drawn(sim.units[0])))
		expect(kinds.call() == ["guard", "guard", "guard"], "%s + click takes every unit of that kind" % q[1])
	for cmd: bool in [true, false]:
		v.selected = []
		var ev := InputEventKey.new()
		ev.keycode = KEY_A
		ev.pressed = true
		ev.meta_pressed = cmd
		ev.ctrl_pressed = not cmd
		await push(ev, Vector2.ZERO)
		expect(kinds.call() == all, "Ctrl or Cmd + A selects every unit of ours, but no young")
	var tile := func(kind: String) -> Vector2:
		for h: Array in v._hits:
			if h[1].begins_with("unit:") and sim.find(int(h[1].substr(5))).kind == kind:
				return h[0].get_center()
		return Vector2.INF
	for held_key: String in ["ctrl", "cmd"]:
		v._select_all()
		v.queue_redraw()
		v.ui.queue_redraw()
		await process_frame
		await press.call(MOUSE_BUTTON_LEFT, held_key, tile.call("archer"))
		expect(kinds.call() == ["archer", "archer"], "%s + click on a tile keeps that kind" % held_key)
	v._select_all()
	v.ui.queue_redraw()
	await process_frame
	var at: Vector2 = tile.call("guard")
	await press.call(MOUSE_BUTTON_LEFT, "", at)
	expect(v.selected.size() == 1, "a plain click on a tile takes that unit alone")
	await press.call(MOUSE_BUTTON_LEFT, "", at, true)
	expect(kinds.call() == ["guard", "guard", "guard"], "and a second one all of its kind")
	expect(v._panel.position.x < v.screen.get_center().x and is_equal_approx(v._panel.position.x, v.screen.position.x + 20.0), "the shop is at the left")
	v.queue_free()
	await process_frame


func check_aiming() -> void:
	var v: Node2D = View.new()
	root.add_child(v)
	await process_frame
	v.restart(5)
	v.paused = true
	var sim: Squad = v.sim
	Chain.lay(sim, ["hall", "hall", "hall", "hall", "hall"])
	v._take_events()
	sim.units.clear()
	var c0: Vector2 = sim.rooms[0].centre
	var maker := sim._add_unit("astronaut", c0, 1, 0)
	v.selected = [maker.id]
	for z: float in [v._zoom_out(), 0.4, 1.0, 2.0]:
		for spot: Vector2 in [c0 + Vector2(2.8, -2.2), sim.rooms[4].centre + Vector2(-1.3, 2.2), Vector2(sim.rooms[2].hi.x + 1.4, Chain.ROW + 0.6)]:
			v.zoom = z
			v._zoom_to = z
			v.look_at_tile(spot + Vector2(0.7, 0.4))
			await motion(v, hud(v, spot))
			await key(KEY_Q, false)
			await mouse(v, MOUSE_BUTTON_LEFT, hud(v, spot), true)
			await mouse(v, MOUSE_BUTTON_LEFT, hud(v, spot), false)
			var got: Vector2 = sim.turrets[-1].pos if not sim.turrets.is_empty() else Vector2.INF
			expect(sim.turrets.size() == 1 and Vector2i(got.floor()) == Vector2i(spot.floor()) and v.mode == "", "at zoom %.2f a turret goes on the cell under the pointer (%s for %s)" % [z, got, spot])
	await key(KEY_Q, false)
	await mouse(v, MOUSE_BUTTON_LEFT, hud(v, sim.rooms[2].lo + Vector2(3, -3)), true)
	expect(v.mode == "cast" and sim.turrets.size() == 1, "a click it cannot use leaves it waiting")
	# One body: whichever is by the pointer, not a spot.
	sim.units.clear()
	sim.state = "wave"
	sim._queue = ["basic"]
	sim._spawn_t = 1e9
	var m := sim._add_unit("mosquito", c0, 1, 0)
	m.pos = c0
	var a := a_bug(sim, c0 + Vector2(4.0, 0))
	var b := a_bug(sim, c0 + Vector2(4.0, 1.4))
	b.kind = "brute"
	var far := a_bug(sim, c0 + Vector2(12.0, 0))
	for z: float in [0.3, 1.0]:
		v.mode = ""
		v.zoom = z
		v._zoom_to = z
		v.look_at_tile(c0)
		v.selected = [m.id]
		m.ab = 0.0
		m.energy = D.ENERGY.max
		a.pos = c0 + Vector2(4.0, 0)
		sim._fill_buckets()
		await key(KEY_Q, false)
		var beside := hud(v, a.pos + Vector2(0.5, -0.9))
		await motion(v, beside)
		expect(v._snap(v.board_at(beside)).get("x", {}).get("id", -1) == a.id, "zoom %.1f: the pointer catches the zombie beside it" % z)
		await mouse(v, MOUSE_BUTTON_LEFT, beside, true)
		await mouse(v, MOUSE_BUTTON_LEFT, beside, false)
		expect(a.pos.distance_to(m.pos) < 2.0 and b.pos.distance_to(m.pos) > 3.5, "zoom %.1f: and that very one is pulled, not a heavier one near" % z)
	m.ab = 0.0
	m.energy = D.ENERGY.max
	await key(KEY_Q, false)
	expect(not v._snap(far.pos).get("ok", true), "one out of reach is shown as such")
	await mouse(v, MOUSE_BUTTON_LEFT, hud(v, far.pos), true)
	expect(m.energy == D.ENERGY.max and v.mode == "cast", "and costs nothing to click")
	v.mode = ""
	# A transport's Load.
	sim.bugs.clear()
	sim.state = "build"
	var h := sim._add_unit("ambulance", c0 + Vector2(0, -3), 1, 0)
	var g := sim._add_unit("guard", c0 + Vector2(3, 2), 1, 0)
	var g2 := sim._add_unit("guard", c0 + Vector2(-3, 2), 1, 0)
	v.selected = [h.id]
	await key(KEY_L, false)
	expect(v.mode == "load", "L waits for a troop to load")
	for u: Dictionary in [g, g2]:
		var by := hud(v, v._unit_drawn(u) + Vector2(0.6, 0.6))
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = true
		ev.shift_pressed = true
		await push(ev, by)
	run(sim, 6.0)
	expect(h.cargo.size() == 2, "Shift-clicks beside two troops load both (%d)" % h.cargo.size())
	v.queue_free()
	await process_frame


func check_crossing_controls() -> void:
	for k: String in TEST_KINDS:
		D.UNITS[k] = TEST_KINDS[k]
	var v: Node2D = View.new()
	root.add_child(v)
	await process_frame
	v.restart(5)
	v.paused = true
	var sim: Squad = v.sim
	Chain.lay(sim, ["hall", "hall", "hall"])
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
	var b := sim._add_unit("test_beast", c0 + Vector2(1, 0), 1, 0)
	var d := sim._add_unit("test_digger", c0, 1, 0)
	v.selected = [b.id]
	await process_frame
	expect(not v._hits.any(func(x: Array) -> bool: return x[1] == "cross"), "a beast that does not dig has no way across")
	v.selected = [d.id]
	await key(KEY_R, false)
	expect(v.mode == "tunnel", "R on a digger waits for a spot")
	var spot: Vector2 = sim.rooms[1].centre + Vector2(1, 0)
	v.look_at_tile(spot)
	await mouse(v, MOUSE_BUTTON_LEFT, hud(v, spot), true)
	await mouse(v, MOUSE_BUTTON_LEFT, hud(v, spot), false)
	expect(v.mode == "" and not sim.units.has(d) and sim.away.size() == 1, "the click in another room tunnels there")
	await process_frame
	v.queue_free()
	await process_frame
	await process_frame
	for k: String in TEST_KINDS:
		D.UNITS.erase(k)


## Pixel art from a scratch folder under user://: a kind with a PNG draws at its canvas size times
## the texel, on the art grid; a kind without one falls back to its emoji; flyers hover.
## The rich style: every unit of every pack, turret, bug, feature, artifact and icon has its art,
## with the animations its role plays, and a fight in it runs and can be switched off again.
func check_rich_art() -> void:
	expect(not Rich.on and not Rich.has("guard"), "the rich style is off until it is turned on")
	Rich.enable(true)
	var kinds: Array = D.TURRETS.keys() + D.BUGS.keys() + D.UNITS.keys() + ["hive", "stone", "plinth", "shrine", "high", "sandbag", "tar"]
	for f in DirAccess.get_files_at("res://art/pixel"):
		if f.begins_with("icon_") and f.ends_with(".png"):
			kinds.append(f.trim_suffix(".png"))
	for id: String in D.ARTIFACTS:
		kinds.append("artifact_" + id)
	# Green is the Plants' colour: only the chemist's poison and the masks worn by turned zombies may break it.
	for k: String in D.UNITS:
		if D.UNITS[k].get("pack", "") not in ["humans", "beasts"] or k in ["chemist", "thrall", "thrall_brute", "changeling"]:
			continue
		var im: Image = Rich.still(k).get_image()
		var green := 0
		var all := 0
		for y in im.get_height():
			for x in im.get_width():
				var px := im.get_pixel(x, y)
				if px.a > 0.5:
					all += 1
					green += int(px.s > 0.3 and px.v > 0.25 and px.h > 0.2 and px.h < 0.47)
		expect(green < all * 0.03, "%s wears its faction's colours, not green (%d of %d)" % [k, green, all])
	var none: Array = kinds.filter(func(k: String) -> bool: return not Rich.has(k) or Rich.still(k) == null or Rich.count(k, "idle") < 1)
	expect(kinds.size() > 120 and none.is_empty(), "everything drawn on the board has rich art: " + str(none))
	var lacking: Array = D.UNITS.keys().filter(func(k: String) -> bool:
		var s: Dictionary = D.stats(k)
		if s.speed > 0.0 and Rich.count(k, "walk") < 4:
			return true
		match s.get("role", ""):
			"cone":
				return maxi(Rich.count(k, "loop"), Rich.count(k, "loop@2")) < 3
			"heal":
				return Rich.count(k, "loop") < 3
		if s.has("mode") and Rich.count(k, "s_idle") < 1:
			return true
		return s.get("dmg", 0.0) > 0.0 and maxi(Rich.count(k, "hit"), Rich.count(k, "hit@2")) < 3)
	var plain: Array = D.UNITS.keys().filter(func(k: String) -> bool: return not D.CHAMPIONS.has(k))
	var off: Array = plain.filter(func(k: String) -> bool: return Rich.dims(k).x > 25 * 3.0 if D.stats(k).weight == "light" else Rich.dims(k).x < 23 * 3.0)
	expect(off.is_empty(), "light units are drawn small or medium, heavy ones medium or big: " + str(off))
	# The scale is StarCraft II's, or a little wilder: how many of the small cover the same ground as one of the big.
	for q: Array in [["cruiser", "archer", 14], ["howitzer", "archer", 5], ["thunderer", "archer", 7], ["rhino", "wolf", 7], ["mammoth", "wolf", 10], ["pollen_mother", "sporecaller", 9], ["sun_reed", "sporecaller", 9], ["canopy_ark", "sporecaller", 14], ["hulk", "basic", 20]]:
		var times: float = _solid_pixels(q[0]) / _solid_pixels(q[1])
		expect(times >= q[2], "a %s covers what %d of %s do (%.1f)" % [q[0], q[2], q[1], times])
		if D.UNITS.has(q[0]):
			expect(D.stats(q[0]).r >= D.stats(q[1]).r * 1.9, "and its body is as much bigger: " + q[0])
	expect(lacking.is_empty(), "and every unit walks and attacks in several frames: " + str(lacking))
	var dull: Array = D.UNITS.keys().filter(func(k: String) -> bool: return D.stats(k).get("dmg", 0.0) > 0.0 and not D.stats(k).get("role", "") in ["cone", "heal"] and not Flair.LOOK.has(k))
	expect(dull.is_empty(), "and has its own attack look: " + str(dull))
	expect(Rich.aim(-PI / 2.0) == 0 and Rich.aim(0.0) == 2 and Rich.aim(PI) == 2 and Rich.aim(PI / 2.0) == 4 and Rich.tip("astronaut", 0.0).x > 0.0 and Rich.tip("astronaut", PI).x < 0.0, "guns aim up and down and mirror to the left")
	var v: Node2D = View.new()
	root.add_child(v)
	await process_frame
	v.restart(3)
	v.paused = true
	v.sim.pick(0)
	for k: String in ["guard", "flamer", "sapper", "sage", "medic", "howitzer", "ambulance", "bear", "toad", "dragon", "mammoth", "thornblade", "sporecaller", "elder_bloom", "buggy", "walker", "nest", "bulb", "ironbark", "marksman", "outrider", "pollen_mother", "tinkerer", "night_agent", "gobbler", "mole", "grave_bloom", "copyvine", "thrall_brute"]:
		v.sim._add_unit(k, v.sim.rooms[0].centre, 1, 0)
	v.sim.state = "wave"
	for i in 240:
		if i % 20 == 0:
			v.sim._queue = ["basic"]
			v.sim._spawn_t = 0.0
		v.sim.step()
		v._take_events()
		v._animate(Squad.DT)
		if i % 40 == 0:
			v.queue_redraw()
			await process_frame
	v.set_rich(false)
	expect(not Rich.on and v.atk.get_script() == preload("res://view/attacks.gd") and Sprites.pixel("guard").get_size() == Vector2(16, 16), "switching it off brings the old art back")
	v.queue_free()
	await process_frame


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
	Pix.step = 1.0
	var steps := 0
	for i in 12:
		if Sprites.pixel_rect("guard", Vector2(100 + i, 51)).position.x == Sprites.pixel_rect("guard", Vector2(100, 51)).position.x + i:
			steps += 1
	expect(steps == 12, "and moves a screen pixel at a time, not an art pixel")
	expect(Sprites.dims("mammoth", 1.0) == Vector2.ONE * 2.0 * View.TILE, "a 32 px sprite draws two tiles wide, whatever its body radius")
	expect(Sprites.pixel("archer") == null and Sprites.dims("archer", 77.0) == Vector2.ONE * 77.0 and Sprites.glyph("archer") != "", "a kind with no pixel art falls back to its emoji")
	expect(View.levels_for(1.0).has(1.0) and View.levels_for(1.5).all(func(z: float) -> bool: return is_equal_approx(z * View.T * 1.5, roundf(z * View.T * 1.5))), "the zooms a view starts at keep an art pixel whole on screen")
	var v: Node2D = View.new()
	root.add_child(v)
	await process_frame
	v.restart(3)
	v.paused = true
	v.sim.pick(0)
	v.sim.units.clear()
	# Whatever falls has a look: units, turrets and stones alike.
	var shown := 0
	var style: bool = View.Rich.on
	for kind: String in D.UNITS.keys() + D.TURRETS.keys() + ["stone"]:
		for on: bool in [true, false]:
			v.set_rich(on)
			v.sim.events.append({"type": "down", "id": -1, "kind": kind, "pos": v.sim.rooms[0].centre})
			v._take_events()
			v.sim.events.append({"type": "place", "id": -1, "kind": kind, "pos": v.sim.rooms[0].centre})
			v._take_events()
			shown += 1
	expect(shown == (D.UNITS.size() + D.TURRETS.size() + 1) * 2, "every unit and turret can fall")
	v.set_rich(style)
	# Trackpad scroll and pinch zoom through real input, around the pointer.
	var mid: Vector2 = v.screen.get_center()
	v.set_zoom(1.0)
	var under: Vector2 = v.board_at(mid)
	var pinch := InputEventMagnifyGesture.new()
	pinch.factor = 1.5
	pinch.position = root.get_final_transform() * mid
	root.push_input(pinch)
	var steps_in: Array = [v.zoom]
	for i in 60:
		v._process(1.0 / 60.0)
		steps_in.append(v.zoom)
	expect(is_equal_approx(v.zoom, 1.5) and v.board_at(mid).distance_to(under) < 0.1, "a pinch zooms in around the pointer")
	expect(range(60).all(func(i: int) -> bool: return steps_in[i + 1] >= steps_in[i] and steps_in[i + 1] / steps_in[i] < 1.15), "and glides there")
	var near: float = v.zoom
	for i in 12:
		var scroll := InputEventPanGesture.new()
		scroll.delta = Vector2(0, 0.5)
		scroll.position = root.get_final_transform() * mid
		root.push_input(scroll)
	for i in 60:
		v._process(1.0 / 60.0)
	expect(v.zoom < near, "a two-finger scroll down zooms out")
	var far: float = near / v.zoom
	v.set_zoom(near)
	near = v.zoom
	Settings._values.zoom_speed = 2
	for i in 12:
		var scroll := InputEventPanGesture.new()
		scroll.delta = Vector2(0, 0.5)
		scroll.position = root.get_final_transform() * mid
		root.push_input(scroll)
	for i in 60:
		v._process(1.0 / 60.0)
	expect(v.zoom < near and near / v.zoom < 1.0 + (far - 1.0) * 0.5, "a lower zoom speed zooms less")
	Settings._values.clear()
	# At 120 frames a second a walking unit is drawn farther along every frame, never in jumps.
	var walker: Dictionary = v.sim._add_unit("archer", v.sim.rooms[0].centre - Vector2(3, 0), 1, 0)
	v.sim.order([walker.id], "move", walker.pos + Vector2(6, 0))
	v.paused = false
	for i in 20:
		v._process(1.0 / 120.0)
	var last: float = v.stands(walker).x
	var glides := true
	for i in 60:
		v._process(1.0 / 120.0)
		var x: float = v.stands(walker).x
		glides = glides and x > last and x - last <= 2.0
		last = x
	expect(glides, "a walking unit glides between ticks")
	v.paused = true
	v.sim.units.clear()
	var bat: Dictionary = v.sim._add_unit("bat", v.sim.rooms[0].centre, 1, 0)
	var drawn: Vector2 = v._unit_drawn(bat)
	expect(bat.air and bat.pos.y - drawn.y >= (v.LIFT * v.T - 1.0) / v.TILE, "a flyer is drawn hovering over its shadow")
	expect(v._unit_under(drawn).get("id", -1) == bat.id, "a click on a flyer where it is drawn picks it")
	await process_frame
	v.queue_free()
	Sprites.pixel_dir = was
	Sprites.forget()
	for f: String in ["guard", "mammoth", "bat"]:
		DirAccess.remove_absolute(dir + f + ".png")


## The real main scene: the title page, the heroes, the zoom speed and Leave, and what they keep on disk.
func check_title() -> void:
	var dir := "user://title_check/"
	DirAccess.make_dir_recursive_absolute(dir)
	var kept := Settings.path
	Settings.path = dir + "settings.cfg"
	Brief.path = dir + "last.cfg"
	DirAccess.remove_absolute(Settings.path)
	var app: Node = load("res://scenes/app.tscn").instantiate()
	root.add_child(app)
	for i in 4:
		await process_frame
	expect(app.current == "title", "the game opens on the title page")
	await tap_action(app.screen, "settings")
	expect(app.screen.settings.open, "the title page opens the settings too")
	await tap_action(app.screen, "close")
	expect(not app.screen.settings.open, "and Back closes them")
	await swap_by(app.screen, "versus")
	await process_frame
	expect(app.current == "rounds_brief", "Start opens the heroes")
	await tap_action(app.screen, "pick:marshal")
	await swap_by(app.screen, "start")
	await process_frame
	var run: Node2D = app.screen
	await key(KEY_ESCAPE, false)
	expect(run.menu, "Escape opens the menu")
	var cfg := ConfigFile.new()
	await tap_action(run, "settings")
	for tab: String in Settings.TABS:
		await tap_action(run, "tab:" + tab)
		await process_frame
		var shown: Array = run._hits.map(func(h: Array) -> String: return String(h[1]).get_slice(":", 1))
		expect(Settings.ALL.keys().all(func(k: String) -> bool: return Settings.ALL[k].tab != tab or k in shown or not Settings.usable(k)), "the %s tab has all its settings" % tab)
	await tap_action(run, "dial:zoom_speed:3")
	cfg.load(Settings.path)
	expect(Settings.get_value("zoom_speed") == 3 and int(cfg.get_value("view", "zoom_speed", -1)) == 3, "a zoom speed picked in the menu is kept in the settings file")
	await tap_action(run, "reset")
	expect(Settings.get_value("zoom_speed") == 5, "Defaults puts the tab back")
	await tap_action(run, "tab:Audio")
	await tap_action(run, "dial:music:0")
	expect(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music")) < -60.0, "a volume reaches its audio bus")
	cfg.set_value("controls", "scheme", "wasd") # which there were once
	cfg.set_value("controls", "lock_mouse", "on")
	cfg.set_value("controls", "scroll_speed", 7)
	cfg.set_value("game", "shake", 99)
	cfg.save(Settings.path)
	Settings.load_file()
	expect(Settings.get_value("scroll_speed") == 7 and not "scheme" in Settings._values and Settings.get_value("shake") == 10, "an old or broken settings file loads, with the default for what is wrong in it")
	await key(KEY_ESCAPE, false)
	expect(run.menu and not run.settings.open, "Escape goes back from the settings to the menu")
	await tap_action(run, "resume")
	expect(not run.menu, "Resume closes it")
	run.menu = true
	await swap_by(run, "leave")
	for i in 3:
		await process_frame
	expect(app.current == "rounds_brief", "Leave goes back to the commanders")
	app.queue_free()
	Settings.path = kept
	Settings._values.clear()
	# Names are drawn with the HUD's own letters, so each needs one.
	var names: Array = D.UNITS.values().map(func(u: Dictionary) -> String: return u.name)
	names.append_array(D.ARTIFACTS.values().map(func(a: Dictionary) -> String: return a.name))
	names.append_array(D.ROOMS.values().map(func(r: Dictionary) -> String: return r.name))
	names.append_array(D.FEATURES.values().map(func(f: Dictionary) -> String: return f.name))
	var lost := {}
	for n: String in names:
		for ch in n:
			if ch != " " and not Letters.glyphs(false).at.has(ch):
				lost[ch] = true
	expect(lost.is_empty(), "every name can be written in the pixel font, missing: %s" % [lost.keys()])


## Clicks a button that closes the screen it is on.
func swap_by(v: Node2D, action: String) -> void:
	await process_frame
	for h: Array in v._hits:
		if h[1] == action:
			var at: Vector2 = h[0].get_center()
			await mouse(null, MOUSE_BUTTON_LEFT, at, true)
			await mouse(null, MOUSE_BUTTON_LEFT, at, false)
			return
	expect(false, "no button " + action)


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
