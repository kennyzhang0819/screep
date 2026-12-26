extends SceneTree
## Missions: the map and the data, the works, the script, the powers, then the controls through the real view.
## godot --headless --path . -s tests/mission_check.gd                 (`-- part=data`, `works`, `plot`, `powers`, `controls`, `hud`, `casts`: shares to run side by side)
## godot --headless --path . -s tests/mission_check.gd -- full [commander]   (the scripted player's whole mission, 1 to 3 minutes each)

const Mission := preload("res://sim/mission.gd")
const M := preload("res://sim/mission_defs.gd")
const D := preload("res://sim/squad_defs.gd")
const Works := preload("res://sim/mission_works.gd")
const Slots := preload("res://sim/mission_slots.gd")
const Plot := preload("res://sim/mission_plot.gd")
const Powers := preload("res://sim/mission_powers.gd")
const Knacks := preload("res://sim/mission_knacks.gd")
const Bot := preload("res://sim/mission_bot.gd")
const View := preload("res://view/mission_view.gd")
const Settings := preload("res://view/settings.gd")
const Progress := preload("res://view/progress.gd")
const Rich := preload("res://view/rich.gd")
const Flair := preload("res://view/flair.gd")
const Words := preload("res://view/words.gd")
const Letters := preload("res://view/font.gd")

var failures := 0


## Godot goes on after a script error, so without this a crash while drawing would pass.
class Ears extends Logger:
	var heard := 0

	func _log_error(_function: String, _file: String, _line: int, _code: String, _rationale: String, _notify: bool, type: int, _traces: Array[ScriptBacktrace]) -> void:
		heard += int(type == ERROR_TYPE_SCRIPT)


func _initialize() -> void:
	var ears := Ears.new()
	OS.add_logger(ears)
	var args := OS.get_cmdline_user_args()
	var part := ""
	for a in args:
		if a.begins_with("part="):
			part = a.trim_prefix("part=")
	Rich.enable(true)
	if part in ["", "data"]:
		check_data()
		check_map()
		check_heights()
		check_same()
	if part in ["", "works"]:
		check_nodes()
		check_ground()
		check_slots()
		check_rows()
		check_halls()
		check_guns()
		check_gang()
		check_hero()
		check_patrol()
	if part in ["", "plot"]:
		check_lantern()
		check_sleepers()
		check_night()
		check_raid()
		check_bonuses()
		check_last_stand()
	if part in ["", "powers"]:
		check_powers()
		check_shells()
		check_webs()
		check_roots()
	if part in ["", "view", "controls"]:
		check_armies()
		await check_app()
		await check_controls()
	if part in ["", "view", "hud"]:
		await check_hud()
	if part in ["", "view", "casts"]:
		await check_casts()
	if "full" in args:
		var named: Array = M.COMMANDER_IDS.filter(func(id: String) -> bool: return id in args)
		for id: String in named if not named.is_empty() else M.COMMANDER_IDS:
			check_whole(id)
	expect(ears.heard == 0, "%d script errors" % ears.heard)
	print("mission check %s" % ("ok" if failures == 0 else "FAILED (%d)" % failures))
	quit(1 if failures else 0)


func expect(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", what)


## A mission just begun, its camps gone unless `camps`, so nothing meddles.
func fresh(commander := "marshal", camps := false) -> Mission:
	var sim := Mission.new()
	sim.begin(commander)
	if not camps:
		sim.bugs.clear()
		sim._index()
	return sim


func run(sim: Mission, seconds: float) -> void:
	for i in int(seconds * Mission.TICK_HZ):
		sim.step()
		sim.events.clear()


## Runs until `done` or for `most` seconds; whether it was done.
func wait(sim: Mission, most: float, done: Callable) -> bool:
	for i in int(most * Mission.TICK_HZ):
		if done.call():
			return true
		sim.step()
		sim.events.clear()
	return done.call()


func a_bug(sim: Mission, kind: String, at: Vector2) -> Dictionary:
	var b := Plot._put(sim, kind, at)
	return b


func kinds(sim: Mission, kind: String) -> Array:
	return sim.units.filter(func(u: Dictionary) -> bool: return u.kind == kind)


func troops(sim: Mission) -> int:
	return sim.units.filter(func(u: Dictionary) -> bool: return not u.has("expires")).size()


## Sets something up, as if it had cost nothing, and waits until it stands.
func build(sim: Mission, kind: String, at: Vector2) -> Dictionary:
	var had := [sim.copper, sim.oil]
	sim.copper = 9000
	sim.oil = 9000
	expect(sim.place(kind, at), "%s goes up at %s" % [kind, at])
	var t: Dictionary = sim.turrets[-1]
	sim.copper = had[0]
	sim.oil = had[1]
	expect(wait(sim, 20.0, func() -> bool: return t.built >= 1.0), "%s comes up by itself" % kind)
	return t


## Has the next wave come in, and gives everybody who came with it time to land.
func wave(sim: Mission, rest := 3.0) -> void:
	sim.core.wave = 0.0
	run(sim, rest)


# --- the data and the map ---

## An army is one people: whoever a commander can send has a drawing of his own for it, with every clip of the one it
## stands in for, and all of them are painted with the same few colours.
func check_armies() -> void:
	for id: String in M.COMMANDER_IDS:
		var who: Dictionary = M.COMMANDERS[id]
		var troops: Array = who.roster.map(func(e: Dictionary) -> String: return e.kind) + who.show
		troops += who.guns.map(func(g: Dictionary) -> String: return g.get("kind", g.get("unit")))
		for p: Dictionary in who.powers:
			troops += [p.kind] if p.has("kind") else p.get("units", {}).keys()
		if who.has("hero"):
			troops += [who.hero.kind, "thrall", "hatchling"]
		Rich.army = ""
		var plain := {}
		for kind: String in troops:
			plain[kind] = Rich._info[Rich.art(kind)].anims.keys()
		Flair.dress(id)
		var seen := {}
		for kind: String in plain:
			# One that is in nobody else's army needs no second drawing.
			var others: Array = M.COMMANDER_IDS.filter(func(o: String) -> bool: return o != id and (not M.roster(M.COMMANDERS[o], kind).is_empty()))
			var only: bool = D.UNITS.has(kind) and D.UNITS[kind].get("hatch", false) and others.is_empty()
			expect(Rich.art(kind) == id + "_" + kind or only, "%s has a %s of his own" % [who.name, kind])
			var clips: Dictionary = Rich._info[Rich.art(kind)].anims
			var lost: Array = plain[kind].filter(func(clip: String) -> bool: return not clips.has(clip) and not clips.has(clip.get_slice("@", 0)) and not clip.begins_with("rest"))
			expect(lost.is_empty(), "%s of %s moves as it should, but lacks %s" % [kind, who.name, lost])
			var img := Image.new()
			img.load_png_from_buffer(FileAccess.get_file_as_bytes("res://art/rich/%s.png" % Rich.art(kind)))
			for y in img.get_height():
				for x in img.get_width():
					var c := img.get_pixel(x, y)
					if c.a > 0.0:
						seen[c.to_html(false)] = seen.get(c.to_html(false), 0) + 1
		var most: Array = seen.values()
		most.sort()
		most.reverse()
		var all: int = most.reduce(func(a: int, b: int) -> int: return a + b)
		var few: int = most.slice(0, 44).reduce(func(a: int, b: int) -> int: return a + b)
		expect(few > all * 0.94, "the army of %s is painted with the same few colours: 44 make up %d%%" % [who.name, 100 * few / all])
	expect(M.name_of(M.COMMANDERS.shepherd, "rhino") == "Great Ram" and M.name_of(M.COMMANDERS.fence, "sage") == D.UNITS.sage.name, "a commander has names of his own for some")
	Flair.dress("")
	expect(Rich.art("rhino") == "rhino" and Flair.LOOK.guard.slash == "orange", "nobody else is dressed so")


func check_data() -> void:
	expect(M.COMMANDER_IDS.size() == 6, "there are six commanders")
	var words: Array = []
	for id: String in M.COMMANDER_IDS:
		var c: Dictionary = M.COMMANDERS[id]
		expect(c.roster.size() >= 5 and c.roster.size() <= 8, "%s: a roster of a commander's size (%d)" % [id, c.roster.size()])
		expect(c.powers.size() == 3, "%s: three powers" % id)
		for e: Dictionary in c.roster:
			expect(D.UNITS.has(e.kind), "%s: %s is a unit" % [id, e.kind])
			if e.has("gear"):
				words.append(Words.fill(e.gear.text, e.gear))
		for g: Dictionary in c.guns:
			expect(D.TURRETS.has(g.get("kind", "")) or D.UNITS.has(g.get("unit", "")), "%s: %s is a gun or a unit that stands like one" % [id, g.name])
		words.append(Words.fill(c.rule, c))
		Words.who = c
		for kind: String in c.get("says", {}):
			words.append(Words.desc(kind))
			expect(kind == "war_engine" or kind == "canopy_ark" or not M.roster(c, kind).is_empty(), "%s: he has a %s to speak of" % [id, kind])
		for ability: String in c.get("calls", {}):
			expect(c.roster.any(func(e: Dictionary) -> bool: return D.stats(e.kind).get("ability", {}).get("name", "") == ability or D.stats(e.kind).get("mode", {}).get("name", "") == ability) \
				or c.powers.any(func(p: Dictionary) -> bool: return D.stats(p.kind).get("ability", {}).get("name", "") == ability if D.UNITS.has(p.get("kind", "")) else false), "%s: somebody of his can %s" % [id, ability])
		Words.who = {}
		for p: Dictionary in c.powers:
			words.append(Words.fill(p.text, p))
			expect(Rich.has(p.get("icon", "")) or Rich.has(p.get("kind", "")), "%s: %s has a picture" % [id, p.name])
		var row: Dictionary = c.slots
		expect(row.start >= 2 and row.max > row.start and row.every >= 20 and row.first.size() <= row.start and row.text != "", "%s: a row of slots" % id)
		expect(["breed", "fuel", "chain", "grow", "lessons"].any(func(k: String) -> bool: return row.has(k)) or not row.get("mods", []).is_empty(), "%s: a rule of his own for it" % id)
		for k: String in c.faces + row.first:
			expect(k == "" or not M.roster(c, k).is_empty(), "%s: %s is on the roster" % [id, k])
		for e: Dictionary in c.roster:
			expect(e.kind in c.faces or c.houses.any(func(h: Dictionary) -> bool: return e.kind in h.get("faces", [])), "%s: something lets %s in" % [id, e.kind])
		expect(M.setups(c, "node").size() == 2 and M.setups(c, "house").size() == 4 and M.setups(c, "hall").size() == 4 and M.setups(c, "gun").size() == 2, "%s: everything he builds has a place on the card" % id)
		for of: String in ["node", "house", "hall", "gun"]:
			for kind: String in M.setups(c, of):
				var b: Dictionary = M.setup(c, kind)
				expect(b.copper > 0 and b.time > 0 and b.hp > 0 if not b.has("unit") else b.copper > 0, "%s: %s has a price" % [id, b.name])
				expect(b.wide == {"node": b.wide, "house": 2, "hall": 3, "gun": 1}[of] and (b.has("max") == (of == "hall")), "%s: %s is as big as it is rare" % [id, b.name])
				expect(of in ["node", "gun"] or ["faces", "beds", "ring", "slots", "gives"].any(func(k: String) -> bool: return b.has(k)), "%s: %s does something" % [id, b.name])
				for k: String in b.get("faces", []):
					expect(not M.roster(c, k).is_empty() or k == Slots.JOB and c.has("job"), "%s: %s from %s is on the roster" % [id, k, b.name])
				for up: String in b.get("gives", []):
					expect(not M.upgrade(c, up).is_empty(), "%s: %s is something to know" % [id, up])
				expect(Rich.has(kind), "%s: %s is drawn" % [id, kind])
				if not b.has("unit") and not D.TURRETS.has(kind):
					expect(Rich._info[kind].n <= b.wide * 16, "%s: %s stands on its own ground (%d)" % [id, b.name, Rich._info[kind].n])
		for kind: String in [c.core.kind] + c.show:
			expect(Rich.has(kind), "%s: %s is drawn" % [id, kind])
		for name: String in [c.name, c.core.name] + (c.houses + c.halls + c.guns).map(func(g: Dictionary) -> String: return g.name):
			for ch in name:
				expect(ch == " " or Letters.glyphs(false).at.has(ch), "%s can be written in the pixel font" % name)
	for b: Dictionary in M.MISSIONS[M.FIRST_MISSION].bonuses:
		words.append(Words.fill(b.gift, b))
	for w: String in words:
		expect(w != "" and not "{" in w, "every number is filled in: " + w)
	for k: String in ["lantern", "beacon", "bell", "cellar", "scar", "pod", "gravemaw", "icon_fuel", "icon_copper", "icon_patrol", "icon_rally", "icon_sun", "icon_moon", "icon_blaze", "icon_prize", "icon_spirit", "icon_flag", "icon_lantern"]:
		expect(Rich.has(k), k + " is drawn")


func check_map() -> void:
	var sim := fresh("marshal", true)
	var home: Vector2 = sim.core.pos
	var reach := func(p: Vector2) -> bool:
		var path := sim.trail(home + Vector2(0, 2.6), p, 0.4)
		return path[-1].distance_to(p) < 1.6
	for c: Dictionary in sim.plan.camps:
		expect(sim.walkable(Vector2i(sim._spot(c.at).floor())) and reach.call(sim._spot(c.at)), "the camp at %s can be walked to" % [c.at])
	for g: String in sim.gates:
		expect(reach.call(sim.gates[g]), "zombies from gate %s can walk to the base" % g)
	for i in range(0, int(sim._road[-1] * 2.0)):
		var p := sim.on_way(i / 2.0)
		var wide := range(-1, 2).all(func(k: int) -> bool: return sim.walkable(Vector2i((p + Vector2(k, 0)).floor())) and sim.walkable(Vector2i((p + Vector2(0, k)).floor())))
		expect(wide, "the rails are clear at %.1f" % (i / 2.0))
	for b: Dictionary in sim.beacons:
		expect(sim.on_way(b.dock).distance_to(b.pos) < 7.0, "the Lantern docks beside its beacon")
	var docks := sim.beacons.map(func(b: Dictionary) -> float: return b.dock)
	expect(docks[0] < docks[1] and docks[1] < docks[2] and docks[2] < sim._road[-1], "one beacon after another, then the Wound")
	for b: Dictionary in sim.plan.bonuses:
		expect(reach.call(sim._spot(b.at)), "%s can be walked to" % b.name)
	# Across the whole map, round walls and buildings.
	sim.bugs.clear()
	sim._index()
	var u := sim._add_unit("wolf", home + Vector2(4, 4))
	sim.order([u.id], "move", sim.nest + Vector2(-8, 0))
	expect(wait(sim, 60.0, func() -> bool: return u.pos.distance_to(sim.nest) < 9.0), "a wolf crosses the map (%s)" % u.pos)
	var wall := sim._add_unit("guard", home + Vector2(0.0, -3.0))
	sim.order([wall.id], "move", home + Vector2(0.0, 3.4))
	expect(wait(sim, 8.0, func() -> bool: return wall.pos.distance_to(home + Vector2(0.0, 3.4)) < 0.8), "a guard walks round the base")
	sim.order([wall.id], "move", Vector2(1.0, home.y))
	run(sim, 0.5)
	expect(sim.walkable(Vector2i(wall.order.at.floor())), "a click on rock sends it to the nearest floor")


## High ground and low, the ways between them, and what standing higher is worth.
func check_heights() -> void:
	var sim := fresh("marshal", true)
	var levels := {}
	for i in sim.ground.size():
		if sim.ground[i] == 1:
			levels[roundi(sim.heights[i] * 4.0)] = true
	expect(levels.has(0) and levels.has(4) and levels.size() == 5, "there is low and high ground, and stairs between (%s)" % [levels.keys()])
	var steep := 0
	for y in range(1, sim.size.y - 1):
		for x in range(1, sim.size.x - 1):
			for d: Vector2i in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, -1)]:
				var a := Vector2i(x, y)
				if sim.walkable(a) and sim.walkable(a + d) and absf(sim.height(Vector2(a)) - sim.height(Vector2(a + d))) > 0.6:
					steep += 1
	expect(steep == 0, "nobody walks up a cliff (%d)" % steep)
	expect(sim.height(sim.core.pos) == 1.0 and sim.height(sim.beacons[0].pos + Vector2(-2, 1)) == 0.0, "the base lies above the vale")
	for d: Array in sim.plan.decor:
		expect(Rich.has(d[0]) or d[0] == "torch", "%s is drawn" % d[0])
	# The rails run at 0, 30, 45, 60 and 90 degrees and nothing between.
	for i in range(1, sim.plan.road.size()):
		var d: Vector2 = (sim._spot(sim.plan.road[i]) - sim._spot(sim.plan.road[i - 1])).abs()
		expect([Vector2(1, 0), Vector2(2, 1), Vector2(1, 1), Vector2(1, 2), Vector2(0, 1)].any(func(w: Vector2) -> bool: return absf(d.cross(w)) < 0.01), "the rails are snapped at piece %d (%s)" % [i, d])
	# The same shooter, the same distance: only the one that stands higher reaches.
	var edge: Vector2 = sim.core.pos
	while sim.walkable(Vector2i(edge.floor())) and sim.height(edge) == 1.0:
		edge.y += 1.0
	edge.y -= 1.0
	var foot := edge
	while sim.height(foot) == 1.0 or not sim.walkable(Vector2i(foot.floor())):
		foot.y += 0.5
	sim.bugs.clear()
	sim.units.clear()
	var a := sim._add_unit("archer", edge)
	var foe := a_bug(sim, "basic", foot)
	sim._index()
	var s := sim.ustats(a)
	expect(sim.ember_reach(a, s, foe) == M.UPHILL, "from high ground a shooter reaches farther at whoever stands below")
	a.pos = foot + Vector2(0, 3)
	expect(sim.ember_reach(a, s, foe) == 0.0, "from beside them it does not")
	var melee := sim._add_unit("guard", edge)
	expect(sim.ember_reach(melee, sim.ustats(melee), foe) == 0.0, "a sword gets no longer either")


## The same seed plays the same, and a mission kept and taken up again goes on as if nothing had been.
func check_same() -> void:
	var a := Mission.new()
	var b := Mission.new()
	a.begin("shepherd")
	b.begin("shepherd")
	var bots := [Bot.new(), Bot.new()]
	for i in 40 * Mission.TICK_HZ:
		bots[0].act(a)
		bots[1].act(b)
		a.step()
		b.step()
	expect(trace(a) == trace(b), "two missions with one seed are the same")
	var c := Mission.new()
	c.thaw(a.freeze())
	expect(trace(c) == trace(a), "one kept and taken up again is the same")
	for i in 15 * Mission.TICK_HZ:
		a.step()
		c.step()
	expect(trace(c) == trace(a) and not c.lantern.is_empty() and is_same(c.core, c.find(c.core.id)), "and goes on the same")


func trace(s: Mission) -> int:
	var all: Array = [s.kills, s.copper, s.oil, s.rng.state]
	for list: Array in [s.units, s.bugs, s.turrets]:
		for x: Dictionary in list:
			all.append([x.id, snappedf(x.pos.x, 0.001), snappedf(x.pos.y, 0.001), snappedf(x.hp, 0.01)])
	return hash(all)


# --- the works ---

## Miners and pumps: what they bring in, what the next one costs, and how many there can be.
func check_nodes() -> void:
	var sim := fresh()
	expect(Works.count(sim, "drill_rig") == 12 and is_equal_approx(Works.income(sim).copper, 6.0), "a commander opens with a dozen miners, half a copper a second each (%s)" % Works.income(sim))
	var had := sim.copper
	run(sim, 30.0)
	expect(absi(sim.copper - had - 180) <= 36 and sim.mined.copper == sim.copper - had and sim.oil == 0, "which come in by themselves (%d in 30 s)" % (sim.copper - had))
	sim.copper = 5000
	var first := Works.cost(sim, "drill_rig")
	var at: Vector2 = sim.core.pos + Vector2(4.0, -6.0)
	var set_up := 0
	for i in 24:
		set_up += int(sim.place("drill_rig", at + Vector2(i % 6, i / 6), true))
	expect(set_up == 24 and Works.count(sim, "drill_rig") == 36, "two dozen more go up side by side (%d)" % set_up)
	expect(Works.cost(sim, "drill_rig").copper == first.copper + 24 * M.NODES.copper.more, "and each made the next a little dearer")
	expect(is_equal_approx(Works.income(sim).copper, 6.0), "one that is going up brings nothing yet")
	run(sim, 5.0)
	expect(is_equal_approx(Works.income(sim).copper, 18.0), "then half a copper a second more each")
	build(sim, "oil_pump", sim.core.pos + Vector2(4.0, 5.0))
	run(sim, 13.0)
	expect(sim.oil >= 3 and is_equal_approx(Works.income(sim).oil, 0.5), "a pump brings oil")
	var one: Dictionary = sim.turrets.filter(func(t: Dictionary) -> bool: return t.kind == "drill_rig")[0]
	sim._hurt_squad(one, INF)
	run(sim, 0.1)
	expect(Works.count(sim, "drill_rig") == 35 and is_equal_approx(Works.income(sim).copper, 17.5), "one the zombies break brings nothing any more")


## Where things can be put: on lit level floor, off the rails, never where they would shut somebody in at birth.
func check_ground() -> void:
	var sim := fresh()
	sim.copper = 9000
	sim.oil = 9000
	var core: Vector2 = sim.core.pos
	expect(Works.fits(sim, "smelter", core + Vector2(-6.0, 6.0)), "nothing has to touch the base")
	expect(not sim.place("drill_rig", sim.beacons[0].pos + Vector2(3, 3)), "but it has to stand in the light")
	sim.beacons[0].lit = true
	expect(sim.place("drill_rig", sim.beacons[0].pos + Vector2(3, 3)), "a burning beacon is ground to build on too")
	expect(not Works.fits(sim, "autogun", sim.on_way(2.0)), "not on the rails")
	expect(not Works.fits(sim, "autogun", sim.core.pos), "nor on the base")
	var stairs := 0
	for c: Vector2i in Works.plots(sim):
		stairs += int(fmod(sim.height(Vector2(c)), 1.0) != 0.0)
		if not Works.plot(sim, c):
			stairs += 1000
	expect(stairs == 0 and Works.plots(sim).size() > 300, "nor on stairs (%d of %d)" % [stairs, Works.plots(sim).size()])
	for kind: String in ["drill_rig", "archer_range", "smelter"]:
		var wide: int = M.setup(sim.who, kind).wide
		expect(sim.footprint(core, wide).size == Vector2i(wide, wide), "%s takes %d cells a side" % [kind, wide])
	var spot: Vector2 = core + Vector2(5.5, -7.5)
	expect(sim.place("drill_rig", spot, true) and not sim.place("drill_rig", spot, true), "one to a cell")
	expect(sim.place("drill_rig", spot) and sim.turrets[-1].pos.distance_to(spot) < M.PLACE_SNAP + 0.1, "a click on a taken one goes beside it")
	# The base walled in: whoever comes out of it comes out beyond the wall.
	var b := fresh("shepherd")
	b.copper = 90000
	b.core.wave = 999.0
	for y in range(-3, 4):
		for x in range(-3, 4):
			if maxi(absi(x), absi(y)) == 3:
				b.place("grub_hole", b.core.pos + Vector2(x, y), true)
	run(b, 5.0)
	Works.send_in(b, [{"kind": "wolf", "rank": 1, "from": -1}])
	var u: Dictionary = b.units[-1]
	expect(maxf(absf(u.pos.x - b.core.pos.x), absf(u.pos.y - b.core.pos.y)) > 3.0 and b.leads_out(Vector2i(u.pos.floor())), "nobody is born walled in (%s)" % (u.pos - b.core.pos))


## The formation: it comes in by itself, over and over, and houses open it up.
func check_slots() -> void:
	var sim := fresh()
	var had := troops(sim)
	expect(Slots.count(sim) == 3 and Slots.row(sim).map(func(o: Dictionary) -> String: return o.kind) == ["guard", "archer", "archer"], "a mission opens with three slots, and somebody in each")
	var paid := sim.copper
	expect(wait(sim, M.FIRST_WAVE + 3.0, func() -> bool: return troops(sim) == had + 3), "the first wave comes by itself")
	expect(sim.copper < paid + 150 and sim.copper >= paid, "and costs nothing")
	expect(wait(sim, Slots.every(sim) + 3.0, func() -> bool: return troops(sim) == had + 6), "and so does the next")
	expect(sim.fill(0, "archer") and not sim.fill(0, "medic") and Slots.bar(sim, 0, "medic") == "locked", "a slot takes whom one has the house for")
	expect(not sim.fill(3, "archer") and not sim.fill(0, "wolf") and not sim.fill(-1, "archer"), "but no slot that is shut, and nobody else's")
	var ward := build(sim, "infirmary", sim.core.pos + Vector2(4.0, -6.0))
	expect(Slots.count(sim) == 4 and sim.fill(3, "medic"), "a house opens a slot and lets its own in")
	wave(sim)
	expect(kinds(sim, "medic").size() == 1, "who then come")
	expect(sim.fill(1, "") and sim.core.slots[1].kind == "", "a slot can be left empty")
	had = troops(sim)
	wave(sim)
	expect(troops(sim) == had + 3, "and sends nobody")
	build(sim, "infirmary", sim.core.pos + Vector2(6.0, -6.0))
	expect(is_equal_approx(Slots.row(sim)[3].n, 1.0 + M.CROWD), "a second house of a kind has more of them come")
	for t: Dictionary in sim.turrets.filter(func(t: Dictionary) -> bool: return t.kind == "infirmary"):
		sim.scrap(t.id)
	expect(Slots.count(sim) == 3 and sim.find(ward.id).is_empty(), "without its house the slot is shut again")
	sim.core.slots[2].kind = "medic"
	expect(Slots.row(sim)[2].shut and Slots.row(sim)[2].n == 0.0, "and nobody comes whose house is gone")
	sim.fill(2, "archer")
	# Where they go.
	var spot: Vector2 = sim.core.pos + Vector2(4.0, 9.0)
	sim.set_rally(spot)
	wave(sim)
	expect(sim.units[-1].pos.distance_to(spot) < 3.0, "a pod comes down at the rally point")
	sim.set_rally(sim.nest)
	expect(Works.rally_point(sim) == sim.nest and sim.lit(Works.pod_point(sim)), "never in the dark: they walk the rest")
	var guide: Dictionary = sim._add_unit("archer", spot, 1)
	sim.set_rally(spot, guide.id)
	guide.pos = spot + Vector2(3, 0)
	run(sim, 0.1)
	expect(sim.core.rally.distance_to(guide.pos) < 0.5, "a rally point on a unit goes with it")
	Works.send_in(sim, [{"kind": "archer", "rank": 1, "from": -1}])
	run(sim, 1.6)
	var new: Dictionary = sim.units[-1]
	expect(new.id != guide.id and new.pos.distance_to(guide.pos) < 6.0, "and so do those who come")
	sim._hurt_squad(guide, INF)
	run(sim, 0.1)
	expect(sim.core.rally_on == -1 and sim.core.rally != Vector2.INF, "when it falls the point stays")
	# There is an end to an army.
	while troops(sim) < M.ARMY - 1:
		sim._add_unit("conscript", spot)
	wave(sim)
	expect(troops(sim) == M.ARMY and Slots.room(sim) == 0, "an army grows no bigger than %d (%d)" % [M.ARMY, troops(sim)])
	# Beasts come out of the house that is theirs.
	var b := fresh("shepherd")
	var den := build(b, "kennel", b.core.pos + Vector2(5.0, 7.0))
	b.units.clear()
	wave(b, 0.1)
	expect(kinds(b, "wolf").size() >= 2 and kinds(b, "wolf").all(func(u: Dictionary) -> bool: return u.pos.distance_to(den.pos) < 3.0 and u.order.type == "attack_move"), "wolves come out of the kennel and run to the front")


func row_of(sim: Mission, form: Array) -> Array:
	for i in form.size():
		sim.core.slots[i].kind = form[i]
		sim.core.slots[i].age = 0
	return Slots.row(sim)


## What each commander's row does with who stands where in it, and what his halls make of that.
func check_rows() -> void:
	var sim := fresh()
	var row := row_of(sim, ["archer", "archer", "archer"])
	expect(row.map(func(o: Dictionary) -> float: return o.power) == [0.5, 0.0, 0.0], "the Marshal's first slot comes half as strong again")
	sim.units.clear()
	sim._index()
	wave(sim)
	var hp: Array = kinds(sim, "archer").map(func(u: Dictionary) -> float: return u.max_hp)
	hp.sort()
	expect(hp.size() == 3 and is_equal_approx(hp[2], hp[0] * 1.5), "in health (%s)" % [hp])
	var lead: Dictionary = kinds(sim, "archer").filter(func(u: Dictionary) -> bool: return u.has("strong"))[0]
	expect(is_equal_approx(sim.unit_stat(lead, "dmg"), sim.unit_stat(kinds(sim, "archer").filter(func(u: Dictionary) -> bool: return not u.has("strong"))[0], "dmg") * 1.5), "and in what they hit for")
	build(sim, "war_room", sim.core.pos + Vector2(-6.0, 7.0))
	build(sim, "drill_yard", sim.core.pos + Vector2(0.0, -7.0))
	row = Slots.row(sim)
	expect(row[2].n == 2.0 and row[1].up == 1 and row[0].n == 1.0, "a war room doubles the third, a drill yard has the second a rank higher")
	sim.units.clear()
	sim._index()
	wave(sim)
	expect(kinds(sim, "archer").size() == 4 and kinds(sim, "archer").filter(func(u: Dictionary) -> bool: return u.rank == 2).size() == 1, "and so they come")
	var half := row_of(sim, ["", "howitzer", ""])
	expect(half[1].shut, "no siege gun without a motor pool")
	build(sim, "motor_pool", sim.core.pos + Vector2(4.0, -7.0))
	for i in 4:
		wave(sim, 2.0)
	expect(kinds(sim, "howitzer").size() == 2, "a heavy one comes every other wave (%d)" % kinds(sim, "howitzer").size())

	var b := fresh("shepherd")
	row = row_of(b, ["wolf", "wolf", "wolf", "quillback"])
	expect(row.map(func(o: Dictionary) -> float: return o.more) == [0.5, 1.0, 0.5, 0.0], "beasts breed beside their own kind")
	var slow := Slots.every(b)
	build(b, "brood_pit", b.core.pos + Vector2(-6.0, 7.0))
	build(b, "scent_post", b.core.pos + Vector2(0.0, -7.0))
	expect(Slots.row(b)[1].more == 1.5 and Slots.every(b) < slow, "a brood pit has them breed more, a scent post come sooner")

	var s := fresh("stoker")
	row = row_of(s, ["buggy", "", "borer", "borer"])
	expect(row.map(func(o: Dictionary) -> float: return o.power) == [0.75, 0.0, 0.0, 0.0], "an empty slot is fuel for the one before it, but a shut one is not")
	build(s, "stamp_mill", s.core.pos + Vector2(0.0, -7.0))
	expect(Slots.row(s)[0].power == 1.25, "and more in a stamp mill")
	var hot := s._add_unit("buggy", s.core.pos + Vector2(5, 5))
	Works.strengthen(hot, 0.75)
	var full: float = hot.max_hp
	s._hurt_squad(hot, INF)
	s.step()
	expect(s.husks.size() == 1 and s.power(0, s.husks[0].pos), "its shell is lit again")
	expect(s.units.any(func(u: Dictionary) -> bool: return is_equal_approx(u.max_hp, full)), "as strong as it was")

	var a := fresh("architect")
	row = row_of(a, ["thornblade", "bramble", "thornblade"])
	expect(is_equal_approx(row[1].power, 0.1) and is_equal_approx(row[2].power, 0.2) and row[0].power == 0.0, "light grows down a row that changes")
	row = row_of(a, ["thornblade", "thornblade", "bramble"])
	expect(row[1].power == 0.0 and is_equal_approx(row[2].power, 0.1), "and begins again at two of the same")
	build(a, "loom", a.core.pos + Vector2(-6.0, 7.0))
	expect(Slots.row(a)[2].n == 2.0 and Slots.row(a)[1].n == 1.0, "a loom doubles the last slot, whichever that is")

	var g := fresh("gardener")
	var first: float = Slots.row(g)[0].n
	for i in 3:
		wave(g, 0.1)
	expect(is_equal_approx(Slots.row(g)[0].more, 0.3) and Slots.row(g)[0].n > first, "a slot of plants grows with every wave")
	g.fill(0, "thornblade")
	g.fill(1, "twinbud")
	expect(Slots.row(g)[0].more == 0.0 and is_equal_approx(Slots.row(g)[1].more, 0.3), "and begins again with another plant in it")
	for i in 20:
		g.core.slots[1].age += 1
	expect(Slots.row(g)[1].more == 1.0, "up to twice as many")


## Halls: one of each, and each lifts what stands in its ring.
func check_halls() -> void:
	var sim := fresh()
	sim.copper = 9000
	sim.oil = 9000
	var mid: Vector2 = sim.core.pos + Vector2(-8.0, -1.0) # beside the first miners
	var before: float = Works.income(sim).copper
	var hall := build(sim, "smelter", mid)
	var lifted: Array = sim.turrets.filter(func(t: Dictionary) -> bool: return t.kind == "drill_rig" and t.lift.more > 0.0)
	expect(lifted.size() >= 8 and lifted.all(func(t: Dictionary) -> bool: return t.pos.distance_to(hall.pos) <= 4.5), "a smelter lifts the miners in its ring (%d)" % lifted.size())
	expect(is_equal_approx(Works.income(sim).copper, before + lifted.size() * 0.25), "by half")
	expect(Works.bar_place(sim, "smelter") == "most" and not sim.place("smelter", mid + Vector2(0, 8)), "there can be only one")
	var g: Dictionary = kinds(sim, "guard")[0]
	var hit := sim.unit_stat(g, "dmg")
	var gun := build(sim, "autogun", sim.core.pos + Vector2(5.0, 9.0))
	var power := sim.turret_power(gun)
	var armory := build(sim, "armory", sim.core.pos + Vector2(2.0, 8.0))
	expect(is_equal_approx(sim.unit_stat(g, "dmg"), hit * 1.15) and is_equal_approx(sim.turret_power(gun), power * 1.4), "an armory has everybody hit harder, and guns in its ring harder still")
	var late := sim._add_unit("guard", sim.core.pos + Vector2(5, 5))
	expect(is_equal_approx(sim.unit_stat(late, "dmg"), hit * 1.15), "whoever comes later too")
	sim._hurt_squad(armory, INF)
	run(sim, 0.1)
	expect(is_equal_approx(sim.unit_stat(g, "dmg"), hit) and is_equal_approx(sim.turret_power(gun), power) and sim._open_cell(Vector2i(armory.pos.floor())), "broken, all it gave is gone")
	expect(not sim.scrap(sim.core.id), "the base itself stays")
	# The Shepherd's altar: what falls in its ring is worth twice.
	var b := fresh("shepherd")
	var altar := build(b, "bone_altar", b.core.pos + Vector2(4.0, -6.0))
	b.souls = 0.0
	a_bug(b, "basic", altar.pos + Vector2(3, 0)).hp = 0.0
	run(b, 0.1)
	expect(b.souls == 2.0, "a zombie that falls by the altar is two souls (%s)" % b.souls)
	# What the Marshal knows from the start.
	sim.order([g.id], "hold")
	run(sim, 2.0)
	g.hp = g.max_hp
	late.hp = late.max_hp
	sim._hurt_squad(g, 50.0)
	sim._hurt_squad(late, 50.0)
	expect(g.max_hp - g.hp < late.max_hp - late.hp, "troops on Hold dig in")
	for x: Dictionary in [g, hall]:
		x.sore = -999
		x.hp = x.max_hp * 0.5
	run(sim, 3.0)
	expect(g.hp > g.max_hp * 0.5 and hall.hp > hall.max_hp * 0.5, "whoever nobody hurts for a while mends in the light, buildings too")


## Patrol: there and back, fighting on the way, until told otherwise.
func check_patrol() -> void:
	var sim := fresh()
	var u := sim._add_unit("guard", sim.core.pos + Vector2(5.0, -4.0))
	var a: Vector2 = u.pos
	var b := a + Vector2(5.0, 0.0)
	sim.order([u.id], "patrol", b)
	expect(wait(sim, 8.0, func() -> bool: return u.pos.distance_to(b) < 0.6), "a patrol goes there")
	expect(wait(sim, 8.0, func() -> bool: return u.pos.distance_to(a) < 0.6), "and back")
	expect(wait(sim, 8.0, func() -> bool: return u.pos.distance_to(b) < 0.6), "and there again")
	var foe := a_bug(sim, "basic", b + Vector2(1.5, 0.0))
	expect(wait(sim, 12.0, func() -> bool: return foe.hp <= 0.0) and wait(sim, 8.0, func() -> bool: return u.pos.distance_to(a) < 0.6), "it fights whatever it meets, and goes on")
	sim.order([u.id], "stop")
	run(sim, 2.0)
	expect(u.order.type == "stop" and u.pos.distance_to(a) < 1.5, "until it is told to stop")


## Guns: ordered from the base, on lit ground, and nobody has to build them.
func check_guns() -> void:
	var sim := fresh()
	sim.copper = 2000
	sim.oil = 500
	sim.units.clear() # nobody else to shoot
	sim._index()
	var at: Vector2 = sim.core.pos + Vector2(4.5, 6.0)
	expect(sim.place("autogun", at), "a gun is set up on lit ground")
	var gun: Dictionary = sim.turrets[-1]
	expect(gun.built < 1.0 and not sim._open_cell(Vector2i(gun.pos.floor())), "it takes its ground at once")
	var foe := a_bug(sim, "brute", gun.pos + Vector2(3.0, 0.0))
	foe.stun = 60.0
	run(sim, 1.0)
	expect(foe.hp == foe.max_hp, "half a gun does not fire")
	expect(wait(sim, 12.0, func() -> bool: return gun.built >= 1.0), "it comes up by itself")
	run(sim, 3.0)
	expect(foe.hp < foe.max_hp, "and it fires")
	sim.turrets = sim.turrets.filter(func(t: Dictionary) -> bool: return t.get("of", "") != "node") # no copper but what guns cost
	sim._index()
	var had := sim.copper
	expect(not sim.place("autogun", sim.beacons[0].pos + Vector2(3, 3)) and sim.copper == had, "not in the dark, and nothing is paid")
	expect(Works.site(sim, "autogun", gun.pos).distance_to(gun.pos) > 0.9, "beside a gun, never on it")
	var other: bool = sim.place("autogun", at + Vector2(-3, 0))
	expect(other and sim.scrap(sim.turrets[-1].id) and sim.copper == had, "one called off gives back all it cost")
	sim.place("autogun", at + Vector2(-3, 0))
	sim.turrets[-1].built = 1.0
	expect(sim.scrap(sim.turrets[-1].id) and sim.copper == had - 40, "one taken down gives back part of it")
	sim._hurt_squad(gun, INF)
	run(sim, 0.1)
	expect(sim._open_cell(Vector2i(gun.pos.floor())), "a fallen building leaves its ground open")
	sim.lantern.hp = 1000.0
	sim.lantern.sore = sim.tick
	run(sim, 3.0)
	expect(sim.lantern.hp == 1000.0, "the Lantern does not mend while it is fought over")
	run(sim, 6.0)
	expect(sim.lantern.hp > 1100.0, "left alone it does, wherever it stands")
	var b := fresh("shepherd")
	b.copper = 1000
	b.place("whip_worm", b.core.pos + Vector2(4.0, 6.0))
	expect(wait(b, 15.0, func() -> bool: return not kinds(b, "whip_worm").is_empty()), "a whip worm hatches where it was set")
	run(b, 3.0)
	expect(kinds(b, "whip_worm")[0].moded and b._open_cell(Vector2i(kinds(b, "whip_worm")[0].pos.floor())), "it has latched down, but can crawl on: it holds no ground")


## The Fence: a slot holds one outlaw, who learns while in it, and they come back.
func check_gang() -> void:
	var sim := fresh("fence")
	sim.copper = 9000
	sim.oil = 9000
	var at: Vector2 = sim.core.pos + Vector2(4.0, -7.0)
	expect(sim.gang.size() == 1 and Slots.count(sim) == 2, "the Fence opens with one outlaw and a slot for another")
	wave(sim)
	expect(sim.gang.size() == 2 and kinds(sim, "grease_monk").size() == 1, "whoever is in it walks out of the vault with the wave")
	wave(sim)
	expect(kinds(sim, "grease_monk").size() == 1 and sim.units.filter(func(u: Dictionary) -> bool: return not u.has("expires")).size() == 2, "there is only one of each")
	build(sim, "safehouse", at)
	expect(Slots.count(sim) == 3, "a safehouse opens a slot")
	build(sim, "tavern", at + Vector2(3.0, 0.0))
	expect(Slots.count(sim) == 4, "in the ring of a tavern two")
	expect(sim.fill(0, "grease_monk") and sim.core.slots[1].kind == "harpooner", "one who is in another slot changes places")
	sim.fill(0, "harpooner")
	expect(Slots.bar(sim, 2, "warden") == "locked", "the Warden needs a gun locker")
	# Lockers and stills: whom they let in, and what they do for them.
	var h: Dictionary = kinds(sim, "harpooner")[0]
	var hit := sim.unit_stat(h, "dmg")
	var locker := build(sim, "gun_locker", sim.core.pos + Vector2(5.0, 7.0))
	expect(is_equal_approx(sim.unit_stat(h, "dmg"), hit * 1.12) and sim.fill(2, "warden") and Slots.count(sim) == 4, "a gun locker is for the heavy ones, and opens no slot")
	expect(sim.scrap(locker.id) and is_equal_approx(sim.unit_stat(h, "dmg"), hit), "and what it gave goes with it")
	build(sim, "gun_locker", sim.core.pos + Vector2(5.0, 7.0))
	wave(sim)
	expect(kinds(sim, "warden").size() == 1, "he comes")
	var sage := sim._add_unit("sage", h.pos)
	build(sim, "still", sim.core.pos + Vector2(5.0, 4.0))
	var monk: Dictionary = kinds(sim, "grease_monk")[0]
	monk.ab = 8.0
	sage.ab = 8.0
	h.ab = 8.0
	run(sim, 2.0)
	expect(sage.ab < h.ab - 0.2 and monk.ab < h.ab - 0.2, "a still has the others ready sooner")
	# Learning: the first slot twice as fast.
	var hp: float = D.stats("harpooner").hp
	for g: Dictionary in sim.gang:
		g.xp = 0.0
		g.rank = 1
	wave(sim, 0.2)
	expect(Works.outlaw(sim, "harpooner").xp == 2.0 and Works.outlaw(sim, "grease_monk").xp == 1.0, "every wave teaches, twice as much in the first slot")
	for i in 2:
		wave(sim, 0.2)
	expect(h.rank == 2 and is_equal_approx(h.max_hp, hp * D.RANK_MULT) and Works.outlaw(sim, "grease_monk").rank == 1, "enough of it is a rank")
	for i in 9:
		wave(sim, 0.2)
	expect(h.rank == 3 and sim.ustats(h).ability.stun == 2.5 and Slots.lesson(sim, Works.outlaw(sim, "harpooner")) == 0.0, "after two there is gear of his own, and then nothing more")
	var known: Dictionary = Works.outlaw(sim, "harpooner")
	sim.fill(0, "sage")
	wave(sim)
	expect(kinds(sim, "harpooner").is_empty() and Works.outlaw(sim, "harpooner").is_empty(), "one who is taken out of the row goes home")
	sim.fill(0, "harpooner")
	wave(sim)
	expect(Works.outlaw(sim, "harpooner") == known and kinds(sim, "harpooner")[0].rank == 3 and sim.ustats(kinds(sim, "harpooner")[0]).ability.stun == 2.5, "and comes back with all they had")
	h = kinds(sim, "harpooner")[0]
	# A job.
	expect(Slots.bar(sim, 3, "job") == "locked", "a job needs a dice den")
	build(sim, "fixer", sim.core.pos + Vector2(-5.0, 7.0))
	expect(sim.fill(3, "job") and Slots.count(sim) == 5, "which opens a slot too")
	var won := {}
	for i in 400:
		sim.events.clear()
		Slots._work(sim, 1.0)
		won[sim.events[-1].what] = won.get(sim.events[-1].what, 0) + 1
	expect(won.size() == 4 and absf(won.copper / 400.0 - 0.375) < 0.08, "it can come out four ways (%s)" % won)
	sim.events.clear()
	var w: Dictionary = kinds(sim, "warden")[0]
	w.ab = 0.0
	expect(sim.cast(w.id, w.pos + Vector2(2, 0)), "the Warden raises his wall")
	var stones := sim.turrets.filter(func(t: Dictionary) -> bool: return t.kind == "stone")
	stones[0].hp *= 0.5
	stones[0].sore = -999
	run(sim, 2.0)
	expect(stones.size() > 3 and stones[0].hp < stones[0].max_hp * 0.51, "which does not mend by itself")
	sim._hurt_squad(h, INF)
	run(sim, 1.0)
	expect(kinds(sim, "harpooner").is_empty(), "an outlaw can fall")
	expect(wait(sim, 45.0, func() -> bool: return not kinds(sim, "harpooner").is_empty()), "and comes back")
	h = kinds(sim, "harpooner")[0]
	expect(h.rank == 3 and sim.ustats(h).ability.stun == 2.5, "with rank and gear")


func check_hero() -> void:
	var sim := fresh("shepherd")
	var h: Dictionary = kinds(sim, "husk_shepherd")[0]
	expect(h.max_hp > D.stats("husk_shepherd").hp * 2.0, "the Shepherd himself is sturdier than the hero of a run")
	for i in 5:
		a_bug(sim, "basic", h.pos + Vector2(2.0 + i * 0.3, 0.0)).hp = 0.0
	run(sim, 0.1)
	expect(sim.souls == 5.0, "every fallen zombie is a soul (%s)" % sim.souls)
	expect(sim.units.any(func(u: Dictionary) -> bool: return u.has("husk")), "and those near him get up")
	a_bug(sim, "brute", h.pos + Vector2(2, 0)).hp = 0.0
	run(sim, 0.1)
	expect(sim.souls == 9.0, "a heavy one is four")
	sim.gathered = 119.5
	a_bug(sim, "basic", h.pos + Vector2(2, 0)).hp = 0.0
	run(sim, 0.1)
	expect(h.rank == 2, "enough of them and he grows")


# --- the script ---

func check_lantern() -> void:
	var sim := fresh()
	sim.units.clear()
	sim._index()
	var leaves: float = sim.plan.leaves[0]
	run(sim, 3.0)
	expect(sim.lantern.way == 0.0 and absf(Plot.leaves_in(sim) - leaves + 3.0) < 0.1, "the Lantern waits for its time")
	sim.spent = leaves - 0.1
	run(sim, 2.0)
	var way: float = sim.lantern.way
	expect(sim.lantern.rolling and way > 0.8, "then it leaves by itself, with nobody beside it")
	var foe := a_bug(sim, "basic", sim.lantern.pos + Vector2(0, 3))
	foe.stun = 99.0
	run(sim, 1.0)
	expect(sim.lantern.way > way + 0.4, "and waits for no zombie")
	sim.bugs.clear()
	sim._index()
	sim.lantern.way = sim.beacons[0].dock - 0.3
	run(sim, 2.0)
	expect(sim.beacons[0].lit and sim.lantern.docked == 0 and sim.lantern.rests, "it docks, lights the beacon and rests")
	expect(sim.lit(sim.beacons[0].pos), "the beacon gives light")
	way = sim.lantern.way
	Plot._dusk(sim)
	run(sim, 1.0)
	expect(sim.lantern.way == way, "all night")
	Plot._dawn(sim)
	sim.bugs.clear()
	sim._index()
	run(sim, 1.0)
	expect(sim.lantern.way == way and Plot.leaves_in(sim) > 10.0, "in the morning there is time")
	sim.spent = sim.plan.leaves[1]
	run(sim, 1.0)
	expect(sim.lantern.way > way, "before it goes on")
	# Every stretch is done before dark.
	var from := 0.0
	for i in sim.beacons.size():
		var there: float = sim.plan.leaves[i] + (sim.beacons[i].dock - from) / sim.plan.lantern.speed
		expect(there < sim.plan.days[i] - 10.0, "beacon %d burns before dusk (%d of %d s)" % [i, there, sim.plan.days[i]])
		from = sim.beacons[i].dock


func check_sleepers() -> void:
	var sim := fresh("marshal", true)
	var total := sim.bugs.size()
	run(sim, 5.0)
	expect(total > 100 and sim.bugs.size() == total and sim.bugs.all(func(b: Dictionary) -> bool: return b.has("asleep")), "camps sleep while nobody comes near (%d)" % total)
	var first: Dictionary = sim.bugs.filter(func(b: Dictionary) -> bool: return b.camp == 0)[0]
	var u := sim._add_unit("wolf", first.pos + Vector2(-5.0, 0.0))
	run(sim, 0.6)
	expect(sim.bugs.filter(func(b: Dictionary) -> bool: return b.camp == 0).all(func(b: Dictionary) -> bool: return not b.has("asleep")), "somebody near wakes the whole camp")
	expect(sim.bugs.filter(func(b: Dictionary) -> bool: return b.camp == 6).all(func(b: Dictionary) -> bool: return b.has("asleep")), "and no other")
	sim.units.erase(u)
	sim._index()
	run(sim, 14.0)
	expect(sim.bugs.filter(func(b: Dictionary) -> bool: return b.camp == 0).all(func(b: Dictionary) -> bool: return b.has("asleep") and b.pos.distance_to(b.post) < 2.0), "with nobody left to fight it goes back to sleep where it was")


func check_night() -> void:
	var sim := fresh("marshal", true)
	sim.left = 0.05
	run(sim, 0.2)
	expect(sim.phase == "night" and sim.day == 1, "night falls")
	expect(sim.bugs.filter(func(b: Dictionary) -> bool: return b.get("march", "") == "lantern").size() >= 15, "whoever was left asleep behind gets up")
	expect(sim.bugs.any(func(b: Dictionary) -> bool: return b.has("asleep")), "whoever sleeps ahead does not")
	run(sim, 4.0)
	expect(sim.bugs.any(func(b: Dictionary) -> bool: return not b.has("camp") and b.pos.distance_to(sim.gates.s) < 9.0), "a horde climbs out")
	var b := a_bug(sim, "basic", sim.gates.s)
	b.march = "lantern"
	b.max_hp = 1e6
	b.hp = 1e6
	expect(wait(sim, 70.0, func() -> bool: return b.pos.distance_to(sim.lantern.pos) < 9.0), "it finds its way to the Lantern")
	sim.left = 0.05
	run(sim, 0.2)
	expect(sim.phase == "day" and sim.day == 2, "day breaks")
	run(sim, 4.5)
	expect(sim.bugs.all(func(x: Dictionary) -> bool: return not x.has("march")), "and burns what is left of the horde")
	var waves := func(n: int) -> int:
		var s := fresh()
		s.day = n
		s.phase = "night"
		s.left = float(Plot.night_of(s, n).time)
		s.spent = 0.0
		var sum := 0
		for i in int(s.left / Mission.DT) - 2:
			s.spent += Mission.DT
			s.left -= Mission.DT
			Plot._horde(s, Plot.night_of(s, n), s.left > M.QUIET, maxi(0, n - 3))
		for c: Dictionary in s.columns:
			sum += c.kinds.size()
		return sum
	var all := [waves.call(1), waves.call(2), waves.call(3), waves.call(4)]
	expect(all[0] < all[1] and all[1] < all[2] and all[2] < all[3], "every night sends more, past the last one too (%s)" % [all])


func check_raid() -> void:
	var sim := fresh()
	sim.spent = float(sim.plan.raids[0].at) - M.WARNED - 0.1
	sim.left = 240.0 - sim.spent
	run(sim, 0.5)
	expect(sim.raids.size() == 1 and sim.bugs.is_empty(), "a raid is announced before it comes")
	run(sim, M.WARNED + 1.0)
	expect(sim.raids.is_empty() and sim.bugs.size() == 7 and sim.bugs.all(func(b: Dictionary) -> bool: return b.march == "core"), "then it comes for the base")
	expect(wait(sim, 60.0, func() -> bool: return sim.bugs.any(func(b: Dictionary) -> bool: return b.pos.distance_to(sim.core.pos) < 9.0) or sim.bugs.is_empty()), "and gets there")


func check_bonuses() -> void:
	var sim := fresh()
	sim.day = 1
	Plot._dawn(sim)
	var b: Dictionary = sim.bonuses[0]
	expect(b.state == "open" and sim.bonuses[1].state == "shut", "the first bonus opens on the second day")
	var u := sim._add_unit("guard", sim._spot(b.at))
	run(sim, b.time + 0.5)
	expect(b.state == "won" and sim.lantern.has("fire") and sim.oil >= 150, "standing in it takes the cellar, and the Lantern burns")
	var foe := a_bug(sim, "basic", sim.lantern.pos + Vector2(2.5, 0))
	foe.stun = 9.0
	run(sim, 1.0)
	expect(foe.hp < foe.max_hp - 20.0, "whoever comes near it burns")
	Plot._dusk(sim)
	Plot._dawn(sim)
	b = sim.bonuses[1]
	expect(b.state == "open" and not sim.find(b.body).is_empty(), "the Bell stands on the third")
	u.pos = sim._spot(b.at) + Vector2(3, 0)
	u.order = {"type": "hold", "at": u.pos, "target": -1}
	var had := sim.bugs.size()
	run(sim, M.TOLL + 1.0)
	expect(sim.bugs.size() > had, "and calls the dead while somebody is near")
	sim.find(b.body).hp = 0.0
	run(sim, 0.2)
	expect(b.state == "won" and sim.hush > 0.3, "broken, it keeps a third of them down")
	var late := fresh()
	late.day = 1
	Plot._dawn(late)
	Plot._dusk(late)
	expect(late.bonuses[0].state == "lost", "at dusk it is too late")


func check_last_stand() -> void:
	var sim := fresh()
	for b: Dictionary in sim.beacons:
		b.lit = true
	sim.lantern.way = sim._road[-1] - 0.2
	sim.lantern.pos = sim.on_way(sim.lantern.way)
	sim._add_unit("war_engine", sim.lantern.pos + Vector2(-2, 2))
	sim.spent = sim.plan.leaves[0]
	run(sim, 1.0)
	expect(sim.phase == "last", "at the Wound the Lantern starts to burn")
	sim.lantern.max_hp = 1e6
	sim.lantern.hp = 1e6
	run(sim, sim.plan.last.boss + 1.0)
	expect(sim.bugs.any(func(b: Dictionary) -> bool: return b.kind == "gravemaw"), "the Gravemaw climbs out")
	sim.left = 0.1
	run(sim, 0.3)
	expect(sim.state == "won", "and the Wound is shut once it has burned long enough")
	for what: String in ["core", "lantern"]:
		var s := fresh()
		s._hurt_squad(s.core if what == "core" else s.lantern, INF)
		s.step()
		expect(s.state == "lost", "without the %s the mission is lost" % what)


func check_powers() -> void:
	var sim := fresh()
	var at: Vector2 = sim.core.pos + Vector2(14, 10)
	expect(Powers.bar(sim, 0) == "time" and not sim.power(0, at), "a power has to be waited for")
	sim.waits.fill(0.0)
	var foes: Array = []
	for i in 6:
		foes.append(a_bug(sim, "basic", at + Vector2.from_angle(i) * 1.5))
		foes[-1].stun = 60.0
	expect(sim.power(0, at) and sim.waits[0] == 45.0, "Shelling, then its time again")
	run(sim, 3.5)
	expect(foes.filter(func(b: Dictionary) -> bool: return b.hp < b.max_hp).size() >= 5, "shells hit whoever is there")
	expect(sim.power(1, at), "Steel Rain")
	run(sim, 2.5)
	expect(kinds(sim, "conscript").size() == 6 and kinds(sim, "conscript")[0].pos.distance_to(at) < 5.0, "pods land where they were called")
	run(sim, 61.0)
	expect(kinds(sim, "conscript").is_empty(), "and their troops leave again")
	expect(sim.power(2, at) and wait(sim, 3.0, func() -> bool: return not kinds(sim, "war_engine").is_empty()), "a War Engine drops in")
	var s := fresh("shepherd")
	at = s.core.pos + Vector2(12, 8)
	expect(Powers.bar(s, 0) == "souls", "the Shepherd pays with souls")
	s.souls = 150.0
	expect(not s.power(0, at) and s.souls == 150.0, "nobody gets up where nobody fell, and nothing is paid")
	for i in 8:
		s.graves.append({"pos": at + Vector2.from_angle(i) * 1.5, "tick": s.tick})
	expect(s.power(0, at) and s.units.filter(func(u: Dictionary) -> bool: return u.has("husk")).size() == 8 and s.souls == 130.0, "the fallen get up on his side")
	s.waits.fill(0.0)
	var foe := a_bug(s, "brute", at)
	s.power(1, at)
	run(s, 2.0)
	expect(foe.hp < foe.max_hp and foe.slow_t > 0.0, "his fog hurts and slows")
	s.waits.fill(0.0)
	expect(s.power(2, at) and not kinds(s, "brood_matron").is_empty(), "the Matron comes when called")
	var f := fresh("fence")
	f.waits.fill(0.0)
	at = f.core.pos + Vector2(12, 8)
	var h: Dictionary = kinds(f, "harpooner")[0]
	expect(f.power(0, at) and kinds(f, "harpooner").is_empty(), "outlaws vanish in smoke")
	run(f, 1.5)
	expect(kinds(f, "harpooner").size() == 1 and h.pos.distance_to(at) < 2.5 and f.gang[0].id == h.id, "and step out of it somewhere else")
	run(f, 45.0)
	expect(kinds(f, "harpooner").size() == 1, "nobody took them for dead meanwhile")
	var two := [a_bug(f, "basic", at + Vector2(6, 0)), a_bug(f, "basic", at + Vector2(6.8, 0))]
	f.power(1, at + Vector2(6.4, 0))
	run(f, 4.0)
	expect(two.any(func(b: Dictionary) -> bool: return b.hp < b.max_hp), "bribed zombies turn on each other")
	expect(f.power(2, at) and not kinds(f, "cruiser").is_empty(), "a stolen cruiser joins in")


## The Stoker: what falls lies there, and gets up again for half its chips.
func check_shells() -> void:
	var sim := fresh("stoker")
	sim.units.clear()
	var at := sim.room_point(0, sim.core.pos + Vector2(12, 6))
	var fell: Array = []
	for i in 3:
		fell.append(sim._add_unit("walker", at + Vector2(i * 1.4, 0), 1))
	run(sim, 0.2)
	for u: Dictionary in fell:
		sim._hurt_squad(u, INF)
	run(sim, 0.1)
	var price: int = M.roster(sim.who, "walker").copper
	expect(sim.husks.size() == 3 and sim.husks.all(func(h: Dictionary) -> bool: return h.kind == "walker" and h.copper == price / 2), "three Mantises leave three shells")
	sim.waits.fill(0.0)
	sim.copper = price + 5
	expect(not sim.power(0, at + Vector2(20, 0)) and sim.copper == price + 5, "Relight wants a shell")
	expect(sim.power(0, at) and sim.copper == 5 and sim.husks.size() == 1 and kinds(sim, "walker").size() == 2, "copper for two lights two again")
	expect(is_equal_approx(kinds(sim, "walker")[0].hp, kinds(sim, "walker")[0].max_hp * 0.5), "at half their health")
	run(sim, sim.who.husks.time + 0.5)
	expect(sim.husks.is_empty(), "the last shell goes cold")
	for id: String in ["coals", "boilers"]:
		sim.known[id] = 1
	run(sim, 0.1)
	var foe := a_bug(sim, "brute", kinds(sim, "walker")[0].pos + Vector2(1.2, 0))
	foe.stun = 60.0
	sim._index()
	var was: float = foe.hp
	sim._hurt_squad(kinds(sim, "walker")[0], INF)
	run(sim, 0.1)
	expect(sim.husks[0].time == 90.0 and foe.hp < was - 60.0, "with what he learns, shells last longer and boilers burst")
	sim.waits.fill(0.0)
	sim.copper = 1000
	sim.power(0, sim.husks[0].pos)
	expect(kinds(sim, "walker").any(func(u: Dictionary) -> bool: return is_equal_approx(u.hp, u.max_hp * 0.9)), "and the fire was banked")
	foe = a_bug(sim, "brute", at + Vector2(9, 0))
	foe.stun = 60.0
	sim.power(1, foe.pos)
	run(sim, 3.0)
	expect(foe.hp < foe.max_hp and sim.zones.any(func(z: Dictionary) -> bool: return z.kind == "napalm"), "slag falls and burns on")
	expect(sim.power(2, at) and kinds(sim, "war_engine").size() == 1, "the Crucible comes when called")
	run(sim, 0.1)
	sim._hurt_squad(kinds(sim, "war_engine")[0], INF)
	var lying := sim.husks.size()
	run(sim, 0.1)
	expect(sim.husks.size() == lying, "and leaves no shell")
	# The Borer's drill goes deeper the longer it holds on.
	sim.units.clear()
	foe = a_bug(sim, "hulk", at + Vector2(0, 5))
	foe.stun = 600.0
	var b: Dictionary = sim._add_unit("borer", foe.pos - Vector2(2.2, 0), 1)
	sim._index()
	expect(wait(sim, 12.0, func() -> bool: return b.lock >= 1.0) and b.locked == foe.id, "a Borer bites deeper and deeper")


## The Architect: whoever hangs together hits harder, and a gun counts too.
func check_webs() -> void:
	var sim := fresh("architect")
	sim.units.clear()
	var at := sim.room_point(0, sim.core.pos + Vector2(7, 3))
	var aside := sim.room_point(0, sim.core.pos + Vector2(9, -7))
	var row: Array = []
	for i in 4:
		row.append(sim._add_unit("bramble", at, 1))
		row[-1].pos = at + Vector2(i * 2.8, 0)
		row[-1].order = {"type": "hold", "at": row[-1].pos, "target": -1}
	sim._index()
	run(sim, 0.4)
	var w: Dictionary = sim.who.web
	expect(row.all(func(u: Dictionary) -> bool: return u.web == 4) and sim.threads.size() == 3, "four in a row are one web, held by three threads")
	expect(is_equal_approx(row[0].aura_dmg, 3 * w.more), "each hits harder for the other three")
	row[1].pos = aside
	row[1].order.at = row[1].pos
	run(sim, 0.4)
	expect(row[0].web == 1 and row[0].aura_dmg == 0.0 and row[3].web == 2, "one that steps out of line cuts the web (%s)" % str(row.map(func(u: Dictionary) -> int: return u.web)))
	sim.known.threads = 1
	sim.known.mirrors = 1
	row[1].pos = at + Vector2(4.2, 0)
	row[1].order.at = row[1].pos
	run(sim, 0.4)
	expect(row[0].web == 4, "longer threads reach farther")
	row[0].bark = 0.0
	row[0].bark_t = 0.0
	run(sim, 1.0)
	expect(row[0].bark > row[0].max_bark * 0.03, "and light comes back along them")
	var gun := Works._raise(sim, "laser", Works.site(sim, "laser", sim.core.pos + Vector2(4, 3)), 1.0)
	run(sim, 0.4)
	expect(gun.get("web", 1) >= 2 and Knacks.lit(sim, gun) > 0.0, "a gun by the base hangs together with it")
	expect(sim.turret_power(gun) > gun.power, "and hits harder")
	sim.waits.fill(0.0)
	var foe := a_bug(sim, "brute", aside)
	var other := a_bug(sim, "basic", aside + Vector2(1.5, 0.5))
	sim._index()
	expect(sim.power(1, foe.pos) and foe.stun >= 4.9 and foe.stasis >= 4.9 and other.stun > 0.0, "Stand Still stops them")
	expect(sim.power(0, foe.pos + Vector2(-3, 0)) and sim.lances.size() == 1, "a pillar of light comes down")
	run(sim, 3.0)
	expect(foe.hp < foe.max_hp and sim.lances[0].pos.distance_to(foe.pos) < 3.5, "and walks after them")
	run(sim, 4.0)
	expect(sim.lances.is_empty(), "for its time")
	expect(sim.power(2, at) and kinds(sim, "canopy_ark").size() == 1, "the Seraph comes when called")


## The Gardener: who stands still takes root, and a step tears it out.
func check_roots() -> void:
	var sim := fresh("gardener")
	expect(sim.gang.size() == 1 and sim.gang[0].kind == "root_smith", "he sends his smith with them")
	sim.units.clear()
	sim.gang.clear()
	var at := sim.room_point(0, sim.core.pos + Vector2(14, 6))
	var u: Dictionary = sim._add_unit("twinbud", at, 1)
	u.order = {"type": "hold", "at": u.pos, "target": -1}
	u.hp = u.max_hp * 0.5
	var s := sim.ustats(u)
	run(sim, 1.0)
	expect(not Knacks.rooted(sim, u) and sim.reach(u, s) == s.range, "not at once")
	run(sim, 1.5)
	var was: float = u.hp
	expect(Knacks.rooted(sim, u) and is_equal_approx(sim.reach(u, s), s.range + sim.who.roots.range), "whoever stands still takes root and reaches farther")
	run(sim, 2.0)
	expect(u.hp > was, "and heals")
	sim.known.tall = 1
	sim.known.deep = 1
	run(sim, 0.1)
	expect(is_equal_approx(sim.reach(u, s), s.range + 3.0) and Knacks.cut(sim, u) > 0.0, "taller and deeper with what he learns")
	sim.order([u.id], "move", at + Vector2(4, 0))
	run(sim, 0.5)
	expect(not Knacks.rooted(sim, u) and sim.reach(u, s) == s.range, "a step tears it out")
	var lens: Dictionary = sim._add_unit("dew_lens", at, 1)
	run(sim, 3.0)
	expect(not Knacks.rooted(sim, lens), "what flies has no roots")
	# Living guns grow where they were planted, and a Heartwood feeds only those near it.
	sim.copper = 1000
	sim.oil = 500
	expect(sim.place("heartwood", sim.core.pos + Vector2(4, 5)) and wait(sim, 30.0, func() -> bool: return not kinds(sim, "heartwood").is_empty()), "a Heartwood grows by itself")
	var wood: Dictionary = kinds(sim, "heartwood")[0]
	var near: Dictionary = sim._add_unit("thornblade", sim.room_point(0, wood.pos + Vector2(2, 0)), 1)
	run(sim, 0.2)
	expect(sim.fed(near) > 0.0 and sim.fed(sim._add_unit("thornblade", sim.room_point(0, wood.pos + Vector2(20, 0)), 1)) == 0.0, "a Heartwood feeds those near it")
	sim.waits.fill(0.0)
	expect(not sim.power(1, at + Vector2(30, 0)), "Second Spring wants somebody to heal")
	near.hp = near.max_hp * 0.2
	near.bark = 0.0
	expect(sim.power(1, near.pos) and is_equal_approx(near.hp, near.max_hp * 0.8) and near.bark == near.max_bark, "and then it does")
	var walls := sim.turrets.size()
	expect(sim.power(0, sim.core.pos + Vector2(9, 2)) and sim.turrets.size() >= walls + 8, "a hedge shoots up (%d)" % (sim.turrets.size() - walls))
	run(sim, 19.0)
	expect(sim.turrets.size() == walls, "and withers")
	expect(sim.power(2, at) and kinds(sim, "elder_bloom").size() == 1, "the Elder Bloom comes when called")


## The scripted player wins with every commander, in the time a mission should take.
func check_whole(id: String) -> void:
	var sim := Mission.new()
	sim.begin(id)
	var bot := Bot.new()
	while not sim.over() and sim.clock < 2400.0:
		bot.act(sim)
		sim.step()
		sim.events.clear()
	print("%s: %s at %s, %d killed, Lantern %d, base %d" % [id, sim.state, Mission.time_text(sim.clock), sim.kills, sim.lantern.hp, sim.core.hp])
	expect(sim.state == "won", "%s: the scripted player wins" % id)
	expect(sim.clock >= 18.0 * 60.0 and sim.clock <= 25.0 * 60.0, "%s: in 18 to 25 minutes (%s)" % [id, Mission.time_text(sim.clock)])


# --- through the view ---

func check_app() -> void:
	var dir := "user://mission_check/"
	DirAccess.make_dir_recursive_absolute(dir)
	var kept := [Progress.path, Settings.path]
	Progress.path = dir + "progress.cfg"
	Settings.path = dir + "settings.cfg"
	DirAccess.remove_absolute(Progress.path)
	var app: Node = load("res://scenes/app.tscn").instantiate()
	root.add_child(app)
	for i in 4:
		await process_frame
	await tap_action(app.screen, "mission")
	for i in 3:
		await process_frame
	expect(app.current == "brief", "Play opens the page of commanders")
	var page: Node2D = app.screen
	var on := func() -> Array: return page._hits.map(func(h: Array) -> String: return h[1])
	expect(sorted(on.call()) == sorted(M.COMMANDER_IDS.map(func(id: String) -> String: return "pick:" + id) + ["back"]), "with nothing on it but their faces, and a way back")
	expect(M.COMMANDER_IDS.all(func(id: String) -> bool: return Rich.has("face_" + id)), "everybody has a face")
	for i in M.COMMANDER_IDS.size():
		expect(page.screen.encloses(page.face_rect(i)), "face %d is on the page" % i)
	await key(KEY_ENTER)
	expect(app.current == "brief", "nobody can start without a commander")
	await tap_action(app.screen, "pick:fence")
	page._process(1.0)
	await process_frame
	expect("start" in on.call() and "level:1" in on.call() and page.face_rect(2).size.x < 150.0, "a click on one moves the faces aside and opens the rest")
	await key(KEY_RIGHT)
	expect(page.picked == M.COMMANDER_IDS[3], "arrows go from one to the next")
	await key(KEY_LEFT)
	await tap_action(app.screen, "level:2")
	await tap_action(app.screen, "start")
	for i in 3:
		await process_frame
	expect(app.current == "mission" and app.screen.m.who.id == "fence" and app.screen.m.level == 2, "Start plays the one that was picked, as hard as was picked")
	var v: Node2D = app.screen
	v.m.state = "won"
	v.m.clock = 1234.0
	v.m.bonuses[0].state = "won"
	for i in 3:
		await process_frame
	var best := Progress.best(M.FIRST_MISSION, "fence", 2)
	expect(best.get("stars", 0) == 1 and is_equal_approx(best.get("time", 0.0), 1234.0), "a win is kept")
	Progress.keep_best(M.FIRST_MISSION, "fence", 2, 1300.0, 1)
	expect(is_equal_approx(Progress.best(M.FIRST_MISSION, "fence", 2).time, 1234.0), "and only a better one takes its place")
	v._ending = v.ENDS
	for i in 2:
		await process_frame
	await tap_action(v, "leave")
	for i in 3:
		await process_frame
	expect(app.current == "brief" and app.screen.picked == "fence", "Leave goes back to the commanders")
	await key(KEY_ESCAPE)
	for i in 3:
		await process_frame
	expect(app.current == "title", "and Escape to the title")
	app.queue_free()
	Progress.path = kept[0]
	Settings.path = kept[1]
	await process_frame


func a_view(commander := "marshal") -> Node2D:
	var v: Node2D = View.new()
	v.commander = commander
	root.add_child(v)
	await process_frame
	v.restart(1)
	v.m.bugs.clear()
	v.m._index()
	v.paused = true
	v.m.copper = 3000
	v.m.oil = 1500
	for i in 2:
		await process_frame
	return v


func check_controls() -> void:
	var v := await a_view()
	var m: Mission = v.m
	await check_production(v, m)
	await check_placing(v, m)
	await check_picking(v, m)
	await check_rally(v, m)
	await check_rest(v, m)
	await check_camera(v, m)
	v.queue_free()
	await process_frame


## However far it is pushed or zoomed out, the view never leaves the land.
func check_camera(v: Node2D, m: Mission) -> void:
	for z: float in [0.01, 0.667, 2.0]:
		v.zoom = maxf(z, v._zoom_out())
		v._zoom_to = v.zoom
		for way: Vector2 in [Vector2(1e6, 1e6), Vector2(-1e6, -1e6), Vector2(1e6, -1e6)]:
			v.pan = way
			v._clamp()
			await process_frame
			var seen := Rect2(v.board_at(v._open_view().position) * v.TILE, v._open_view().size / v.zoom)
			expect(v._land_seen().grow(4.0).encloses(seen), "at zoom %.2f the view stays on the land (%s)" % [v.zoom, seen])
	v.set_zoom(v.START_ZOOM)
	v.look_at_tile(m.core.pos)
	expect(v.board_at(v._open_view().get_center()).distance_to(m.core.pos) < 1.0, "and what is looked at stands in the middle of what the console leaves free")


## A click on the base, and its slots: over the card whatever is selected, each with a card of its own.
func check_production(v: Node2D, m: Mission) -> void:
	var base: Dictionary = m.core
	expect(v.hud.orders.PLACES == 16 and v.hud.orders.COLS == 4, "the card is four by four")
	expect(places(v)[0] == "slot:0" and count(v, "slot:") == 4, "with nothing selected the card is the base's (%s)" % [places(v)])
	await look(v, base.pos)
	await click(v, hud(v, base.pos))
	expect(v._chosen() == [base.id] and v.watched == v.NOTHING, "a click on the base selects it")
	var town: Array = M.setups(m.who, "house") + M.setups(m.who, "hall") + M.setups(m.who, "node") + M.setups(m.who, "gun")
	expect(places(v).slice(1) == town.map(func(k: String) -> String: return "build:" + k), "then come houses, halls, and miners with the guns")
	var kept := m.copper
	await tap_action(v, "slot:1")
	expect(v.hud.orders.slot == 1 and places(v).slice(0, 2) == ["fill:guard", "fill:archer"], "a click on a slot asks who is to come from it (%s)" % [places(v)])
	await tap_action(v, "fill:guard")
	expect(base.slots[1].kind == "guard" and v.hud.orders.slot == -1 and m.copper == kept, "and a click on somebody puts them in, for nothing")
	await key(KEY_Q)
	await key(KEY_E)
	expect(base.slots[0].kind == "archer", "Q and a key do the same for the first")
	await tap_action(v, "slot:2")
	await tap_action(v, "fill:medic")
	expect(base.slots[2].kind == "archer" and v.hud._refused.text != "" and said(v) != "", "whoever has no house yet is refused (%s)" % said(v))
	expect(v.hud.orders.buttons()[2].said == "Build the Infirmary first", "which one is told")
	await key(KEY_B)
	expect(v.hud.orders.slot == 0, "B goes on to the next slot, and round")
	await key(KEY_DELETE)
	expect(base.slots[0].kind == "" and v.hud.orders.slot == -1, "Delete leaves it empty")
	await right(v, "slot:1")
	expect(base.slots[1].kind == "", "and so does a right-click on it")
	await tap_action(v, "slot:0")
	await key(KEY_ESCAPE)
	expect(v.hud.orders.slot == -1 and v._chosen() == [base.id], "Escape goes back to the base's card")
	await tap_action(v, "slot:0")
	await key(KEY_F2)
	expect(places(v)[0] == "move" and count(v, "slot:") == 3, "and so does selecting somebody, with the slots still there")
	await tap_action(v, "slot:0")
	expect(places(v)[0] == "fill:guard", "a slot can be changed whoever is selected")
	await key(KEY_Q)
	expect(base.slots[0].kind == "guard" and places(v)[0] == "move", "and the card is the troops' again")
	await key(KEY_F3)
	m.fill(1, "archer")
	await key(KEY_ESCAPE)
	expect(v._chosen().is_empty() and not v.menu, "Escape lets go of the base")
	await key(KEY_ESCAPE)
	expect(v.menu, "and then opens the menu")
	await tap_action(v, "settings")
	await tap_action(v, "tab:Controls")
	expect(v.settings.open and count(v, "pick:scheme") > 0, "which has the settings in it")
	await key(KEY_ESCAPE)
	await key(KEY_ESCAPE)
	expect(not v.menu, "Escape goes back out of both")
	m.copper = 10
	await key(KEY_Y)
	expect(said(v) == "Not enough copper" and v.mode == "", "too little copper is told")
	m.copper = 3000
	await key(KEY_F)
	await key(KEY_A)
	await key(KEY_P)
	expect(v.mode == "" and v.paused, "the keys of a troop's orders do nothing on this card")
	base.wave = 0.0
	m.step()
	v._take_events()
	expect(v.hud._wave < 0.1, "a wave coming in is shown")
	await key(KEY_F3)
	expect(v._chosen() == [base.id], "F3 selects the base")
	await check_fog(v, m)


## What nobody of ours sees is hidden: on the board, from the pointer, and on the small map.
func check_fog(v: Node2D, m: Mission) -> void:
	var far: Vector2 = m.nest
	var near: Vector2 = m.core.pos + Vector2(4, 3)
	var there := a_bug(m, "basic", far)
	var here := a_bug(m, "basic", near)
	m._index()
	v.fog._look(m)
	expect(v.fog.sees(m.core.pos) and v.fog.sees(here.pos) and not v.fog.sees(far), "one sees round the base, not to the Wound")
	await look(v, far)
	expect(not v._on_screen(there) and v._foe_at(there.pos).is_empty(), "a zombie in the fog is neither drawn nor pointed at")
	await look(v, m.core.pos)
	expect(v._on_screen(here) and not v._foe_at(here.pos).is_empty(), "one in sight is")
	var scout: Dictionary = m._add_unit("archer", far + Vector2(3, 0), 1)
	v.fog._look(m)
	expect(v.fog.sees(far), "a troop sees round itself")
	m.units.erase(scout)
	m._ids.erase(scout.id)
	v.fog._look(m)
	var i := int(far.x) + int(far.y) * m.size.x
	expect(not v.fog.sees(far) and v.fog._known[i] == 1, "and where it has been stays known")
	for b: Dictionary in [there, here]:
		m.bugs.erase(b)
		m._ids.erase(b.id)
	m._index()


## A building in the hand: a click puts it down and it stays, a stroke lays a row, a right-click puts it away.
func check_placing(v: Node2D, m: Mission) -> void:
	await key(KEY_F3)
	await look(v, m.core.pos)
	await key(KEY_V)
	expect(v.mode == "place" and v.picked_kind == "drill_rig", "V picks up a miner")
	var at: Vector2 = m.core.pos + Vector2(4.0, -6.0)
	await move(hud(v, at))
	expect(v.ghost.ok and v.ghost.at.distance_to(at) < 0.8 and not v._plots.is_empty(), "it shows where it would go, and where all it could")
	var had := Works.count(m, "drill_rig")
	await click(v, hud(v, at))
	expect(Works.count(m, "drill_rig") == had + 1 and v.mode == "place", "a click puts one down, and it stays in the hand")
	await mouse(MOUSE_BUTTON_LEFT, hud(v, at + Vector2(1, 0)), true)
	await move(hud(v, at + Vector2(3, 0)))
	await move(hud(v, at + Vector2(6, 0)))
	await mouse(MOUSE_BUTTON_LEFT, hud(v, at + Vector2(6, 0)), false)
	expect(Works.count(m, "drill_rig") == had + 7, "with the button held it lays a row (%d)" % (Works.count(m, "drill_rig") - had))
	await move(hud(v, at + Vector2(6, 2)))
	expect(Works.count(m, "drill_rig") == had + 7, "and none once it is let go")
	var wallet := m.copper
	m.copper = 10
	await click(v, hud(v, at + Vector2(0, 1)))
	expect(said(v) == "Not enough copper" and v.mode == "place", "too little copper is told, and it waits in the hand")
	m.copper = wallet
	await mouse(MOUSE_BUTTON_RIGHT, hud(v, at + Vector2(0, 3)), true)
	expect(v.mode == "" and v._chosen() == [m.core.id] and m.core.rally == Vector2.INF, "a right-click puts it away")
	await key(KEY_H)
	expect(v.picked_kind == "smelter", "H picks up a smelter")
	var mid: Vector2 = m.core.pos + Vector2(-8.0, -1.0)
	await move(hud(v, mid))
	expect(v.ghost.lifts.size() >= 8, "which shows how many miners it would lift (%d)" % v.ghost.lifts.size())
	await click(v, hud(v, mid))
	var hall: Dictionary = m.turrets[-1]
	expect(hall.kind == "smelter" and v.mode == "", "there is only one, so it leaves the hand")
	await click(v, hud(v, hall.pos))
	expect(v._chosen() == [hall.id] and places(v) == ["undo"], "while it goes up it can only be called off")
	wallet = m.copper
	await key(KEY_ESCAPE)
	expect(m.find(hall.id).is_empty() and m.copper == wallet + 280 and v._chosen().is_empty(), "and Escape gives it all back")
	await key(KEY_H)
	await click(v, hud(v, mid))
	m.turrets[-1].built = 1.0
	Works.relift(m)
	await key(KEY_V)
	await move(hud(v, mid + Vector2(-1.0, 3.0)))
	expect(v.ghost.more > 0.0, "a miner in its ring is shown to bring more")
	await key(KEY_U)
	expect(v.picked_kind == "infirmary", "another key puts another in the hand")
	await click(v, hud(v, m.lantern.pos + Vector2(0, 5)))
	expect(said(v) == "Nothing can stand here" and v.mode == "place", "nothing stands on the rails")
	await key(KEY_ESCAPE)
	expect(v.mode == "" and not v.menu, "Escape puts it away too")
	for t: Dictionary in m.turrets:
		if t.get("built", 1.0) < 1.0:
			t.built = 1.0
	await key(KEY_F3)


## Clicks, boxes, groups and Tab over troops and buildings alike.
func check_picking(v: Node2D, m: Mission) -> void:
	for x: float in [-1.0, 2.0]:
		expect(m.place("autogun", m.core.pos + Vector2(x, 6.0)), "a gun is set")
		m.turrets[-1].built = 1.0
	var guns: Array = m.turrets.filter(func(t: Dictionary) -> bool: return t.kind == "autogun")
	var ids: Array = guns.map(func(t: Dictionary) -> int: return t.id)
	expect(ids.size() == 2, "two guns stand")
	for u: Dictionary in m.units:
		if u.pos.distance_to(guns[0].pos) < 2.0 or u.pos.distance_to(guns[1].pos) < 2.0:
			u.pos = m.core.pos + Vector2(-2.6, 2.6)
			u.was = u.pos
	await look(v, (guns[0].pos + guns[1].pos) / 2.0)
	await click(v, hud(v, guns[0].pos))
	await click(v, hud(v, guns[1].pos), true)
	expect(v._chosen() == ids, "a click with Shift adds a building (%s)" % [v._chosen()])
	v._last_click.t = -9.0 # not a double click
	await click(v, hud(v, guns[1].pos), true)
	expect(v._chosen() == [ids[0]], "and another takes it off")
	v._choose([])
	await click(v, hud(v, guns[1].pos))
	await double(hud(v, guns[1].pos))
	expect(sorted(v._chosen()) == sorted(ids), "a double click takes every one of its kind")
	v._choose([])
	await click(v, hud(v, guns[0].pos), false, true)
	expect(sorted(v._chosen()) == sorted(ids), "so does one with Ctrl")
	await process_frame
	await tap_action(v, "unit:%d" % ids[1])
	expect(v._chosen() == [ids[1]], "a click on a tile leaves that one alone")
	# Boxes: troops before buildings.
	var at: Vector2 = m.core.pos
	await look(v, at)
	var corners := [at + Vector2(-5, -5), at + Vector2(5, 6)]
	var g: Dictionary = kinds(m, "guard")[0]
	var others := m.units.filter(func(u: Dictionary) -> bool: return u.id != g.id)
	for u: Dictionary in others:
		u.pos = m.lantern.pos + Vector2(3, 3)
		u.was = u.pos
	var far: Vector2 = g.pos
	g.pos = at + Vector2(-2.6, 3.0)
	g.was = g.pos
	await box(v, corners)
	expect(v._chosen() == [g.id], "a box over troops and buildings takes the troops (%s)" % [v._chosen()])
	g.pos = m.lantern.pos + Vector2(3, 4)
	g.was = g.pos
	await box(v, [guns[1].pos + Vector2(-0.7, -0.7), guns[1].pos + Vector2(0.7, 0.7)])
	expect(v._chosen() == [ids[1]], "one without any takes buildings (%s)" % [v._chosen()])
	g.pos = far
	g.was = far
	# A group of a guard, the base and both guns.
	v._choose([g.id, m.core.id] + ids)
	await key(KEY_4, false, true)
	v._choose([])
	await key(KEY_4)
	expect(v._chosen().size() == 4 and v._chosen().has(ids[0]), "a control group may hold buildings")
	expect(v._lead_now() == "guard" and places(v)[0] == "move", "its troops lead")
	await key(KEY_TAB)
	expect(v._lead_now() == "citadel" and places(v)[0] == "slot:0", "Tab goes on to the base")
	await key(KEY_Q)
	expect(v.hud.orders.slot == 0, "whose card the keys then mean")
	await key(KEY_ESCAPE)
	await key(KEY_TAB)
	await key(KEY_TAB)
	expect(v._lead_now() == "guard", "and back round")
	await mouse(MOUSE_BUTTON_RIGHT, hud(v, at + Vector2(-3, 5)), true)
	expect(g.order.type == "move" and m.core.rally == Vector2.INF, "with troops among them a right-click moves the troops")
	v._choose([])
	await tap_action(v, "group:4")
	await tap_action(v, "group:4")
	expect(v._chosen().size() == 4 and mid(v).distance_to(g.pos) < 1.0, "its tab selects it, and again looks at it")
	v._choose([ids[0]])
	await key(KEY_BACKSPACE)
	await process_frame
	expect(m.find(ids[0]).is_empty() and v._chosen().is_empty(), "Delete takes a gun down, and what is gone is no longer selected")
	expect(v.groups[4].size() == 4, "the group remembers it")


func check_rally(v: Node2D, m: Mission) -> void:
	await look(v, m.core.pos)
	var spot: Vector2 = m.core.pos + Vector2(-2.0, 8.0)
	v._choose([m.core.id])
	await mouse(MOUSE_BUTTON_RIGHT, hud(v, spot), true)
	expect(m.core.rally.distance_to(spot) < 0.1, "a right-click sets the rally point of the base")
	await look(v, m.lantern.pos)
	await mouse(MOUSE_BUTTON_RIGHT, hud(v, m.lantern.pos), true)
	expect(m.core.rally == Vector2.INF, "one on the Lantern sends troops after it again")
	var map: Rect2 = v.minimap.rect
	await mouse(MOUSE_BUTTON_RIGHT, map.position + (m.core.pos + Vector2(4, 9)) / Vector2(m.size) * map.size, true)
	expect(m.core.rally.distance_to(m.core.pos + Vector2(4, 9)) < 0.7, "and one on the small map works too")
	await look(v, m.core.pos)
	var one: Dictionary = m._add_unit("archer", spot + Vector2(3, 0), 1)
	one.pos = spot + Vector2(3, 0)
	one.was = one.pos
	await process_frame
	await mouse(MOUSE_BUTTON_RIGHT, hud(v, one.pos), true)
	expect(m.core.rally_on == one.id, "one on a unit sends troops after it")
	await mouse(MOUSE_BUTTON_RIGHT, hud(v, m.core.pos), true)
	expect(m.core.rally_on == m.core.id, "and one on a building there")
	m.set_rally()
	v._choose([])
	await mouse(MOUSE_BUTTON_RIGHT, hud(v, m.lantern.pos + Vector2(0, 4)), true)
	expect(m.core.rally == Vector2.INF, "with nothing selected a right-click is nothing")


## The Lantern, the powers, the troops and the small map.
func check_rest(v: Node2D, m: Mission) -> void:
	await key(KEY_F2)
	expect(v._chosen().size() == troops(m), "F2 takes every troop (%d)" % v._chosen().size())
	var first: String = v._lead_now()
	await key(KEY_TAB)
	expect(v._lead_now() != first, "Tab goes on to the next kind")
	Settings._values.scheme = "wasd"
	await key(KEY_A)
	expect(v.mode == "" and v._scroll_dir() == Vector2.ZERO, "with WASD for the camera A orders nothing")
	await key(KEY_F)
	expect(v.mode == "attack", "and F waits for where to attack")
	Settings._values.erase("scheme")
	v.mode = ""
	await key(KEY_A)
	expect(v.mode == "attack", "else A does")
	var map: Rect2 = v.minimap.rect
	await click(v, map.position + map.size * 0.5)
	expect(v.mode == "" and m.find(v._chosen()[0]).order.type == "attack_move", "and the small map will do")
	var one: Dictionary = m.find(v._chosen()[0])
	await key(KEY_P)
	expect(v.mode == "patrol", "P waits for where to patrol")
	await look(v, one.pos)
	await click(v, hud(v, one.pos + Vector2(0, 3)))
	expect(v.mode == "" and one.order.has("back") and one.order.back.distance_to(one.pos) < 0.1, "and a click sends them there and back")
	await key(KEY_H)
	expect(m.find(v._chosen()[0]).order.type == "hold", "H holds")
	await key(KEY_Y)
	expect(m.find(v._chosen()[0]).order.type == "stop", "Y stops")
	await look(v, m.lantern.pos)
	for x: Dictionary in m.units:
		if x.pos.distance_to(m.lantern.pos) < 3.0:
			x.pos = m.core.pos + Vector2(6.0, 4.0)
	await click(v, hud(v, m.lantern.pos))
	expect(v._chosen() == [m.lantern.id] and places(v).is_empty(), "a click selects it, and there is nothing to order")
	# What the mission is lost with is never the target of an attack, however near the click.
	await key(KEY_F2)
	await key(KEY_A)
	await click(v, hud(v, m.lantern.pos))
	expect(m.units.filter(func(x: Dictionary) -> bool: return x.id in v._chosen()).all(func(x: Dictionary) -> bool: return x.order.type == "attack_move"), "an attack on the Lantern is a march to it")
	m.waits.fill(30.0)
	await key(KEY_Z)
	expect(v.mode != "power" and said(v) == "Not ready yet", "a power that is not ready cannot be picked up")
	m.waits.fill(0.0)
	await key(KEY_Z)
	expect(v.mode == "power" and v.picked_power == 0, "one that is can")
	await click(v, hud(v, m.lantern.pos + Vector2(5, 3)))
	expect(m.shells.size() == 9 and v.mode == "", "and a click uses it")
	map = v.minimap.rect
	await click(v, map.position + map.size * 0.6)
	expect(mid(v).distance_to(v.minimap.tile_at(map.position + map.size * 0.6)) < 2.0, "a click on the small map goes there")
	await key(KEY_SPACE)
	expect(mid(v).distance_to(m.lantern.pos) < 1.0, "Space goes to the Lantern")
	var had: Array = v._chosen()
	await click(v, v.hud.mid_block().position + Vector2(v.hud.PAD, 4))
	expect(v._chosen() == had, "a click on the console is not one on the map")


## A crowd of every kind a commander can send presses its ability and mode buttons, all at once: some use one another up.
func check_casts() -> void:
	for id: String in M.COMMANDER_IDS:
		var v := await a_view(id)
		var m: Mission = v.m
		var sent: Array = m.who.roster.map(func(r: Dictionary) -> String: return r.kind) + m.who.powers.filter(func(p: Dictionary) -> bool: return D.UNITS.has(p.get("kind", ""))).map(func(p: Dictionary) -> String: return p.kind)
		for kind: String in sent:
			for button: String in ["ability", "mode"]:
				if not D.stats(kind).has(button):
					continue
				var ids: Array = []
				for i in 6:
					ids.append(m._add_unit(kind, m.room_point(0, m.core.pos + Vector2(4.0 + i % 3, 3.0 + i / 3)), 1).id)
				m._index()
				v._choose(ids)
				await process_frame
				await process_frame
				if count(v, button) > 0:
					await tap_action(v, button)
				if kind == "twinbud" and button == "ability":
					for i in 90:
						m.step()
					expect(ids.filter(func(one: int) -> bool: return m.find(one).get("kind", "") == "twinbud").is_empty(), "six Twinbuds merge at one press (%s)" % [ids.map(func(one: int) -> String: return m.find(one).get("kind", "-"))])
				v.mode = ""
				for one: int in ids:
					var u := m.find(one)
					m.units.erase(u)
					m._ids.erase(one)
				m._index()
				await process_frame
		v.queue_free()
		await process_frame


## Everything on the HUD can be pointed at, in every phase, with everything that can be selected, for every commander.
func check_hud() -> void:
	for id: String in M.COMMANDER_IDS:
		var v := await a_view(id)
		var m: Mission = v.m
		var at: Vector2 = m.core.pos
		# One of everything he builds, a gun of it still going up.
		var spots := {"hall": [Vector2(-8, -1), Vector2(0, -7), Vector2(-7, 7), Vector2(2, 8)], "house": [Vector2(3, -7), Vector2(3, -9), Vector2(-3, -7), Vector2(-3, -9)], "node": [Vector2(-4, -4), Vector2(-3, 4)], "gun": [Vector2(5, 2), Vector2(5, 4)]}
		for of: String in spots:
			for i in spots[of].size():
				expect(m.place(M.setups(m.who, of)[i], at + spots[of][i]), "%s: %s goes up" % [id, M.setups(m.who, of)[i]])
		var site: Dictionary = m.turrets[-1]
		for t: Dictionary in m.turrets:
			if t.has("cells") and t.built < 1.0 and t.id != site.id:
				t.built = 1.0
				t.hp = t.max_hp
				Works._teach(m, t, 1)
		Works.relift(m)
		var can := Slots.allowed(m)
		for i in Slots.count(m):
			m.fill(i, can[i % can.size()] if i != 3 else "")
		m.step()
		var everyone: Array = m.units.map(func(u: Dictionary) -> int: return u.id)
		var ids := func(of: String) -> Array:
			return Works.standing(m, of).map(func(t: Dictionary) -> int: return t.id)
		var picks := {"core": [m.core.id], "site": [site.id], "nodes": ids.call("node"), "all": everyone + ids.call("hall") + ids.call("house") + [m.core.id, m.lantern.id]}
		for of: String in ["hall", "house"]:
			for one: int in ids.call(of):
				picks[m.find(one).kind] = [one]
		picks.miner = picks.nodes.slice(0, 1)
		picks.pump = picks.nodes.slice(-1)
		v.groups[7] = picks.all
		for phase: String in ["day", "night", "last"]:
			m.phase = phase
			for what: String in picks if phase == "day" else ["core", "all"]:
				v._choose(picks[what].duplicate())
				await process_frame
				await process_frame
				expect(v._chosen().size() == picks[what].size() and count(v, "") > 6, "%s: %s stays selected" % [id, what])
				for h: Array in v._hits.duplicate():
					v._mouse = h[0].get_center()
					await process_frame
				var seen := {}
				for b: Dictionary in v.hud.orders.buttons():
					expect(b.place < 16 and not seen.has(b.place) and (b.key == KEY_NONE or not seen.has("key%d" % b.key)), "%s: %s has a place and a key of its own" % [id, b.action])
					expect(b.action in ["attack", "patrol"] or not b.key in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_F, KEY_Z, KEY_X, KEY_C, KEY_P], "%s: the key of %s is free" % [id, b.action])
					expect(not "{" in b.text and b.title != "" and (b.text != "" or b.action == "scrap"), "%s: %s is explained" % [id, b.action])
					seen[b.place] = true
					seen["key%d" % b.key] = true
			v._mouse = Vector2(-9, -9)
			v._choose([])
			v.watched = v.CRYSTAL - 10
			await process_frame
			await process_frame
			expect(v.watched == v.CRYSTAL - 10 and v._watchable(), "%s: a beacon can be looked at" % id)
		v._choose([])
		v.watched = v.NOTHING
		m.phase = "day"
		await process_frame
		await process_frame
		expect(count(v, "slot:") == Slots.count(m) + 1 and count(v, "build:") == 12, "%s: the base offers all it can" % id)
		for i in Slots.count(m):
			v.hud.orders.pick(i)
			await process_frame
			await process_frame
			expect(v.hud.orders.slot == i and count(v, "fill:") == Slots.kinds(m).size() + 1, "%s: slot %d has a card" % [id, i + 1])
			for b: Dictionary in v.hud.orders.buttons():
				expect(b.title != "" and not "{" in b.text and not b.key in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_F], "%s: %s is explained" % [id, b.action])
			for h: Array in v._hits.duplicate():
				if h[1].begins_with("fill:") or h[1].begins_with("slot:"):
					v._mouse = h[0].get_center()
					await process_frame
		v.hud.orders.slot = -1
		# Everything he builds in the hand, over free ground, a taken spot and the void.
		for of: String in spots:
			for kind: String in M.setups(m.who, of):
				v.mode = "place"
				v.picked_kind = kind
				for spot: Vector2 in [at + Vector2(6, -3), at, Vector2(1, 1)]:
					v.look_at_tile(at)
					v._mouse = hud(v, spot)
					await process_frame
					expect(v.mode == "place" and not v.ghost.is_empty(), "%s: %s is shown where it would go" % [id, kind])
		v.mode = ""
		var blocks := [v.hud.map_block(), v.hud.mid_block(), v.hud.card_block()]
		expect(blocks[0].end.x == blocks[1].position.x and blocks[1].end.x == blocks[2].position.x and blocks.all(func(b: Rect2) -> bool: return is_equal_approx(b.end.y, v.screen.end.y)), "%s: the console is in one piece" % id)
		expect(is_equal_approx(v.minimap.rect.size.x / v.minimap.rect.size.y, float(m.size.x) / m.size.y) and v.hud.map_block().encloses(v.minimap.rect), "%s: the small map fits its square" % id)
		await _full_board(v)
		v.paused = true
		m.phase = "day"
		for e: Dictionary in [{"type": "lit", "i": 0}, {"type": "raid"}, {"type": "bonus", "id": "bell"}, {"type": "bonus_won", "id": "cellar"}, {"type": "rank", "kind": m.who.roster[0].kind}]:
			v.hud._banners.clear()
			v.hud.told(e)
			expect(v.hud._banners.size() == 1 and not "{" in v.hud._banners[0].text, "%s is told" % e.type)
		v.paused = false
		for i in 5:
			await process_frame
		for won: bool in [true, false]:
			m.state = "won" if won else "lost"
			v._ending = 0.0
			await process_frame
			expect(not v._hits.any(func(h: Array) -> bool: return h[1] == "restart"), "the end is seen before its page comes up")
			v._ending = v.ENDS
			await process_frame
			await process_frame
			expect(v._hits.any(func(h: Array) -> bool: return h[1] == "restart"), "the end offers another go")
		await tap_action(v, "restart")
		expect(v.m.state == "wave" and v.m.clock < 1.0 and v.m.who.id == id, "which starts over")
		v.queue_free()
		await process_frame


## Everything a commander can bring and everything that can come for him, on the board at once: each troop uses its
## ability, each power is called, and then every body is looked at while they fight.
func _full_board(v: Node2D) -> void:
	var m: Mission = v.m
	var at: Vector2 = m.lantern.pos
	var ours: Array = ["guard", "conscript", "warden"]
	for r: Dictionary in m.who.roster + m.who.powers + [m.who.get("hero", {})]:
		if D.UNITS.has(r.get("kind", "")):
			ours.append(r.kind)
	var foes: Array = D.BUGS.keys()
	for i in foes.size():
		a_bug(m, foes[i], m.room_point(0, at + Vector2(4.0 + i % 4, i / 4 - 2.0)))
	for i in ours.size():
		var u := m._add_unit(ours[i], m.room_point(0, at + Vector2(1.5 + i % 3, i / 3 - 2.0)))
		m._index()
		m.cast(u.id, u.pos + Vector2(3, 0))
	if m.who.has("husks"): # and something for the Stoker to light again
		var fell := m._add_unit(m.who.roster[0].kind, m.room_point(0, at + Vector2(4, 3)))
		m._hurt_squad(fell, INF)
		m.step()
		expect(m.husks.size() == 1, "a machine leaves its shell")
		m.copper = 1000
	for i in m.who.powers.size():
		m.graves.append({"pos": at + Vector2(4, 3), "tick": m.tick}) # somebody for the Shepherd to raise
		m.waits.fill(0.0)
		m.souls = 150.0
		expect(m.power(i, at + Vector2(4, 3)), "%s: power %d is called" % [m.who.id, i])
	Works.drop(m, ["guard", "guard"], at + Vector2(3, 3), 0.0)
	v.look_at_tile(at)
	v.paused = false
	for i in 12:
		await process_frame
	expect(m.turrets.any(func(t: Dictionary) -> bool: return t.kind == "stone") and v.atk.view.has_point(at * v.TILE), "%s: a full board is on screen" % m.who.id)
	for b: Dictionary in m.turrets + m.bugs + m.units:
		var mine := b.has("of") or not m._unit(b.id).is_empty()
		v._choose([b.id] if mine else [])
		v.watched = v.NOTHING if mine else b.id
		await process_frame
	v._choose([])
	v.watched = v.NOTHING


# --- input ---

func hud(v: Node2D, tile: Vector2) -> Vector2:
	return v.position + tile * v.TILE * v.zoom


func push(ev: InputEvent, at: Vector2) -> void:
	if ev is InputEventMouse:
		ev.position = root.get_final_transform() * at
	root.push_input(ev)
	await process_frame


func mouse(button: MouseButton, at: Vector2, down: bool, shift := false, ctrl := false, twice := false) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	ev.pressed = down
	ev.shift_pressed = shift
	ev.ctrl_pressed = ctrl
	ev.double_click = twice
	await push(ev, at)


func move(at: Vector2) -> void:
	await push(InputEventMouseMotion.new(), at)


func click(_v: Node2D, at: Vector2, shift := false, ctrl := false) -> void:
	await mouse(MOUSE_BUTTON_LEFT, at, true, shift, ctrl)
	await mouse(MOUSE_BUTTON_LEFT, at, false, shift, ctrl)


func double(at: Vector2) -> void:
	await mouse(MOUSE_BUTTON_LEFT, at, true, false, false, true)
	await mouse(MOUSE_BUTTON_LEFT, at, false)


## Drags a box between two tiles.
func box(v: Node2D, corners: Array) -> void:
	await mouse(MOUSE_BUTTON_LEFT, hud(v, corners[0]), true)
	await move(hud(v, corners[1]))
	await mouse(MOUSE_BUTTON_LEFT, hud(v, corners[1]), false)


## A right-click on a button of the HUD.
func right(v: Node2D, action: String) -> void:
	await process_frame
	for h: Array in v._hits.duplicate():
		if h[1] == action:
			await mouse(MOUSE_BUTTON_RIGHT, h[0].get_center(), true)
			return
	expect(false, "no button " + action)


func look(v: Node2D, tile: Vector2) -> void:
	v.look_at_tile(tile)
	await process_frame


## The tile in the middle of what the console leaves open.
func mid(v: Node2D) -> Vector2:
	return v.board_at(v._open_view().get_center())


## The actions on the command card, in reading order.
func places(v: Node2D) -> Array:
	var all: Array = v.hud.orders.buttons()
	all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.place < b.place)
	return all.map(func(b: Dictionary) -> String: return b.action)


## How many buttons on screen have an action that begins like this.
func count(v: Node2D, action: String) -> int:
	return v._hits.filter(func(h: Array) -> bool: return h[1].begins_with(action)).size()


## Why the last press was refused, while it still says so.
func said(v: Node2D) -> String:
	return v.hud._refused.text if v.hud._refused.t < v.hud.REFUSED else ""


func sorted(ids: Array) -> Array:
	var out := ids.duplicate()
	out.sort()
	return out


func key(code: Key, shift := false, ctrl := false) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.pressed = true
	ev.shift_pressed = shift
	ev.ctrl_pressed = ctrl
	await push(ev, Vector2.ZERO)


func tap_action(v: Node2D, action: String) -> void:
	await process_frame
	for h: Array in v._hits:
		if h[1] == action:
			await click(v, h[0].get_center())
			return
	expect(false, "no button " + action)
