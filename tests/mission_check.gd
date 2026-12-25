extends SceneTree
## Missions: the map and the data, the works, the script, the powers, then the controls through the real view.
## godot --headless --path . -s tests/mission_check.gd                 (`-- part=data`, `works`, `plot`, `powers`, `view`: shares to run side by side)
## godot --headless --path . -s tests/mission_check.gd -- full [commander]   (the scripted player's whole mission, 1 to 3 minutes each)

const Mission := preload("res://sim/mission.gd")
const M := preload("res://sim/mission_defs.gd")
const D := preload("res://sim/squad_defs.gd")
const Works := preload("res://sim/mission_works.gd")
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
		check_mining()
		check_training()
		check_building()
		check_upgrades()
		check_gang()
		check_hero()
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
	if part in ["", "view"]:
		check_armies()
		await check_app()
		await check_controls()
		await check_hud()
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


## The first building of a sort; a lab is put up when there is none.
func house(sim: Mission, of: String) -> Dictionary:
	if of == "lab" and Works.makers(sim, of).is_empty():
		Works._raise(sim, sim.who.lab.kind, Works.site(sim, sim.who.lab.kind, sim.core.pos + Vector2(4.0, 7.0)), 1.0)
	return Works.makers(sim, of)[0]


# --- the data and the map ---

## An army is one people: whoever a commander can send has a drawing of his own for it, with every clip of the one it
## stands in for, and all of them are painted with the same few colours.
func check_armies() -> void:
	for id: String in M.COMMANDER_IDS:
		var who: Dictionary = M.COMMANDERS[id]
		var troops: Array = who.roster.map(func(e: Dictionary) -> String: return e.kind) + who.show + [who.worker.kind]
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
			var others: Array = M.COMMANDER_IDS.filter(func(o: String) -> bool: return o != id and (not M.roster(M.COMMANDERS[o], kind).is_empty() or M.COMMANDERS[o].worker.kind == kind))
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
			expect(D.UNITS.has(e.kind) and e.chips > 0 and e.time > 0, "%s: %s is a unit with a price" % [id, e.kind])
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
		for u: Dictionary in c.upgrades:
			words.append(Words.fill(u.text, u))
			expect(Rich.has(u.icon) and not u.levels.is_empty(), "%s: %s has a picture and a price" % [id, u.name])
		for kind: String in [c.core.kind, c.works.kind, c.lab.kind, c.worker.kind] + c.show:
			expect(Rich.has(kind), "%s: %s is drawn" % [id, kind])
		expect(D.UNITS[c.worker.kind].get("hatch", false) and not c.worker.kind in D.base_kinds(), "%s: its worker never turns up in a squad run" % id)
		for name: String in [c.name, c.core.name, c.works.name, c.lab.name] + c.guns.map(func(g: Dictionary) -> String: return g.name) + c.upgrades.map(func(u: Dictionary) -> String: return u.name):
			for ch in name:
				expect(ch == " " or Letters.glyphs(false).at.has(ch), "%s can be written in the pixel font" % name)
	for b: Dictionary in M.MISSIONS[M.FIRST_MISSION].bonuses:
		words.append(Words.fill(b.gift, b))
	for w: String in words:
		expect(w != "" and not "{" in w, "every number is filled in: " + w)
	for k: String in ["lantern", "beacon", "bell", "cellar", "scar", "well", "seam_a", "seam_b", "seam_c", "pod", "gravemaw", "icon_fuel", "icon_sun", "icon_moon", "icon_blaze", "icon_prize", "icon_spirit", "icon_flag", "icon_lantern"]:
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
	for s: Dictionary in sim.seams:
		var open := false
		for d: Vector2i in Mission.NEIGHBOURS:
			open = open or sim.walkable(s.cell + d)
		expect(open and not sim.walkable(s.cell), "the seam at %s stands on its own with floor beside it" % s.cell)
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
	expect(levels.has(0) and levels.has(4) and levels.has(8) and levels.size() >= 7, "there is low, middle and high ground, and slopes between (%s)" % [levels.keys()])
	var steep := 0
	for y in range(1, sim.size.y - 1):
		for x in range(1, sim.size.x - 1):
			for d: Vector2i in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, -1)]:
				var a := Vector2i(x, y)
				if sim.walkable(a) and sim.walkable(a + d) and absf(sim.height(Vector2(a)) - sim.height(Vector2(a + d))) > 0.6:
					steep += 1
	expect(steep == 0, "nobody walks up a cliff (%d)" % steep)
	expect(sim.height(sim.core.pos) == 2.0 and sim.height(sim.beacons[0].pos + Vector2(-2, 1)) == 1.0, "the base lies above the vale")
	for d: Array in sim.plan.decor:
		expect(Rich.has(d[0]), "%s is drawn" % d[0])
	# The same shooter, the same distance: only the one that stands higher reaches.
	var up := {}
	for x in range(20, 36):
		if sim.walkable(Vector2i(x, 63)) and sim.height(Vector2(x, 63)) == 2.0:
			up = {"x": x + 0.5}
	var edge := Vector2(up.x, 63.5)
	var foot := edge
	while sim.height(foot) == 2.0 or not sim.walkable(Vector2i(foot.floor())):
		foot.x += 0.5
	sim.bugs.clear()
	sim.units.clear()
	var a := sim._add_unit("archer", edge)
	var foe := a_bug(sim, "basic", foot)
	sim._index()
	var s := sim.ustats(a)
	expect(sim.ember_reach(a, s, foe) == M.UPHILL, "from high ground a shooter reaches farther at whoever stands below")
	a.pos = foot + Vector2(3, 0)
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
	var all: Array = [s.kills, s.chips, s.oil, s.rng.state]
	for list: Array in [s.units, s.bugs, s.turrets]:
		for x: Dictionary in list:
			all.append([x.id, snappedf(x.pos.x, 0.001), snappedf(x.pos.y, 0.001), snappedf(x.hp, 0.01)])
	return hash(all)


# --- the works ---

func check_mining() -> void:
	var sim := fresh()
	var had := sim.chips
	run(sim, 30.0)
	expect(sim.chips - had > 150 and sim.oil > 15, "workers bring chips and oil (%d, %d in 30 s)" % [sim.chips - had, sim.oil])
	var u: Dictionary = kinds(sim, "rigger")[-1]
	sim.order([u.id], "move", sim.core.pos + Vector2(8, 5))
	expect(not u.has("job"), "a worker told to walk leaves its seam")
	run(sim, 6.0)
	expect(u.pos.distance_to(sim.core.pos + Vector2(8, 5)) < 1.0 and not u.has("job"), "and stays where it was sent")
	var s: Dictionary = sim.seams[0]
	sim.mine([u.id], s.id)
	expect(u.has("job") and Works.seam(sim, u.job.seam).field == 0, "a click on a seam sets it to work")
	s.left = 5
	expect(wait(sim, 20.0, func() -> bool: return s.left == 0), "a seam runs out")
	run(sim, 6.0)
	expect(sim.units.all(func(w: Dictionary) -> bool: return w.get("job", {}).get("seam", -1) != s.id), "and its workers find another")
	var far: Dictionary = sim.seams.filter(func(q: Dictionary) -> bool: return q.field == 1)[0]
	expect(not Works.open_field(sim, 1), "a field without a burning beacon is out of reach")
	sim.beacons[0].lit = true
	sim.mine([u.id], far.id)
	var before := sim.chips
	for w: Dictionary in kinds(sim, "rigger"):
		if w.id != u.id:
			sim.order([w.id], "move", w.pos)
	expect(wait(sim, 60.0, func() -> bool: return sim.chips > before), "once it burns, chips go to the beacon")


func check_training() -> void:
	var sim := fresh()
	sim.chips = 1000
	sim.oil = 1000
	var works := house(sim, "works")
	var had := kinds(sim, "archer").size()
	expect(sim.train(works.id, "archer") and sim.chips == 930, "an archer costs its price")
	expect(not sim.train(works.id, "wolf") and not sim.train(works.id, "citadel"), "nobody trains what is not on the roster")
	expect(not sim.train(sim.core.id, "archer") and not sim.train(works.id, "rigger"), "troops are for a pod bay, workers for the base")
	expect(wait(sim, 12.0, func() -> bool: return kinds(sim, "archer").size() == had + 1), "it lands after its time")
	var spot: Vector2 = sim.core.pos + Vector2(9.0, 6.0)
	sim.set_rally([works.id], spot)
	sim.train(works.id, "archer")
	run(sim, 10.5)
	expect(kinds(sim, "archer")[-1].pos.distance_to(spot) < 2.5, "a pod comes down at the rally point")
	sim.set_rally([works.id], sim.nest)
	expect(sim.lit(Works.rally_point(sim, works)), "never in the dark")
	sim.set_rally([works.id])
	sim.chips = 5000
	for i in 9:
		sim.train(works.id, "guard")
	expect(works.queue.size() == M.QUEUE, "a building takes %d orders" % M.QUEUE)
	var chips := sim.chips
	expect(sim.cancel(works.id, 4) and sim.chips == chips + 100, "an order taken back is paid back")
	var other := Works._raise(sim, "pod_bay", Works.site(sim, "pod_bay", works.pos + Vector2(3, 0)), 1.0)
	expect(Works.quickest(sim, [works.id, other.id], "works") == other and Works.quickest(sim, [works.id], "works") == works, "of several, the one that is done first takes an order")
	sim.train(other.id, "archer")
	expect(works.queue.size() == 4 and other.queue.size() == 1 and works.queue[0].t < 1.0, "each works off a queue of its own")
	sim.set_rally([other.id], spot + Vector2(0, 2))
	expect(Works.rally_point(sim, other) != Works.rally_point(sim, works), "and has its own rally point")
	var hands := kinds(sim, "rigger").size()
	sim.train(sim.core.id, "rigger")
	expect(wait(sim, 11.0, func() -> bool: return kinds(sim, "rigger").size() == hands + 1) and kinds(sim, "rigger")[-1].has("job"), "a new worker goes to work by itself")
	var well: Dictionary = sim.seams.filter(func(q: Dictionary) -> bool: return q.what == "oil" and q.field == 0)[0]
	sim.set_rally([sim.core.id], well.pos, well.id)
	sim.train(sim.core.id, "rigger")
	expect(wait(sim, 11.0, func() -> bool: return kinds(sim, "rigger").size() == hands + 2) and kinds(sim, "rigger")[-1].job.seam == well.id, "or to the seam the base is rallied to")
	var b := fresh("shepherd")
	b.chips = 500
	b.train(house(b, "works").id, "wolf")
	var n := kinds(b, "wolf").size()
	expect(wait(b, 9.0, func() -> bool: return kinds(b, "wolf").size() == n + 2), "wolves come in pairs, from the pit")
	expect(kinds(b, "wolf")[-1].order.type == "attack_move", "and run to the front")
	b.train(b.core.id, "pack_grub")
	var g := kinds(b, "pack_grub").size()
	expect(wait(b, 15.0, func() -> bool: return kinds(b, "pack_grub").size() == g + 2), "and so do grubs")


func check_building() -> void:
	var sim := fresh()
	sim.chips = 2000
	sim.oil = 500
	sim.units = kinds(sim, "rigger") # nobody else to shoot
	sim._index()
	var at: Vector2 = sim.core.pos + Vector2(7.5, 6.0)
	expect(sim.place("autogun", at), "a gun is set up on lit ground")
	var gun: Dictionary = sim.turrets[-1]
	expect(gun.built < 1.0 and not sim._open_cell(Vector2i(gun.pos.floor())), "it takes its ground at once")
	var foe := a_bug(sim, "brute", gun.pos + Vector2(3.0, 0.0))
	foe.stun = 60.0
	run(sim, 1.0)
	expect(foe.hp == foe.max_hp, "half a gun does not fire")
	expect(wait(sim, 25.0, func() -> bool: return gun.built >= 1.0), "a rigger builds it")
	run(sim, 3.0)
	expect(foe.hp < foe.max_hp, "and it fires")
	expect(kinds(sim, "rigger").all(func(u: Dictionary) -> bool: return u.has("job")), "its builder goes back to the seams")
	var chips := sim.chips
	expect(not sim.place("autogun", sim.beacons[0].pos + Vector2(3, 3)) and sim.chips == chips, "not in the dark, and nothing is paid")
	expect(not Works.fits(sim, "autogun", sim.on_way(2.0)) and not Works.fits(sim, "autogun", sim.seams[0].pos), "not on the rails or a seam")
	expect(Works.site(sim, "autogun", gun.pos).distance_to(gun.pos) > 0.9, "beside a gun, never on it")
	chips = sim.chips
	var other: bool = sim.place("autogun", at + Vector2(3, 0))
	sim.turrets[-1].built = 1.0
	expect(other and sim.scrap(sim.turrets[-1].id) and sim.chips == chips - 100 + 60, "a gun taken down gives back part of its price")
	expect(not sim.scrap(sim.core.id) and not sim.scrap(house(sim, "works").id), "the base and the last pod bay stay")
	sim._hurt_squad(gun, INF)
	run(sim, 0.1)
	expect(sim._open_cell(Vector2i(gun.pos.floor())), "a fallen building leaves its ground open")
	sim.lantern.hp = 1000.0
	var hand: Dictionary = kinds(sim, "rigger")[0]
	sim.mend([hand.id], sim.lantern.id)
	expect(wait(sim, 25.0, func() -> bool: return sim.lantern.hp > 1100.0), "a worker mends the Lantern")
	sim.lantern.hp = sim.lantern.max_hp
	run(sim, 1.0)
	expect(hand.job.do == "mend", "and stays with it")
	expect(sim.place("pod_bay", sim.core.pos + Vector2(7.0, 9.0)) and wait(sim, 45.0, func() -> bool: return Works.makers(sim, "works").size() == 2), "a second pod bay stands")
	expect(sim.place("armory", sim.core.pos + Vector2(3.0, 8.0)) and wait(sim, 45.0, func() -> bool: return Works.makers(sim, "lab").size() == 1), "and so does an armory")
	var b := fresh("shepherd")
	b.chips = 1000
	var grubs := kinds(b, "pack_grub").size()
	b.place("whip_worm", b.core.pos + Vector2(6.0, 6.0))
	expect(wait(b, 30.0, func() -> bool: return not kinds(b, "whip_worm").is_empty()), "a grub turns into a whip worm")
	run(b, 3.0)
	expect(kinds(b, "pack_grub").size() == grubs - 1 and kinds(b, "whip_worm")[0].moded, "it is gone for it, and the worm has latched down")
	expect(b._open_cell(Vector2i(kinds(b, "whip_worm")[0].pos.floor())), "it can crawl on: it holds no ground")
	var f := fresh("fence")
	f.chips = 1000
	f.place("laser", f.core.pos + Vector2(6.0, 6.0))
	expect(wait(f, 6.0, func() -> bool: return f.turrets[-1].built >= 1.0) and kinds(f, "porter").all(func(u: Dictionary) -> bool: return u.job.do == "mine"), "the Fence's guns fall from the sky, and no porter stops for them")
	expect(not f.place("tavern", f.core.pos + Vector2(6.0, 8.0)), "and there is one tavern")


func check_upgrades() -> void:
	var sim := fresh()
	sim.chips = 5000
	sim.oil = 5000
	var g: Dictionary = kinds(sim, "guard")[0]
	var hit := sim.unit_stat(g, "dmg")
	expect(not sim.research(sim.core.id, "weapons"), "the base studies nothing")
	var lab := house(sim, "lab")
	expect(sim.research(lab.id, "weapons") and not sim.research(lab.id, "weapons"), "an upgrade is studied once at a time")
	expect(sim.research(lab.id, "armor") and lab.queue.size() == 2, "others wait their turn")
	var oil := sim.oil
	expect(sim.cancel(lab.id, 1) and sim.oil == oil + 60, "one taken back is paid back")
	expect(wait(sim, 45.0, func() -> bool: return sim.known.get("weapons", 0) == 1), "it takes its time")
	expect(is_equal_approx(sim.unit_stat(g, "dmg"), hit * 1.12), "whoever is there hits harder")
	var late := sim._add_unit("guard", sim.core.pos + Vector2(5, 5))
	expect(is_equal_approx(sim.unit_stat(late, "dmg"), hit * 1.12), "and so does whoever comes later")
	sim.known.weapons = 3
	expect(Works.next_level(sim, "weapons").is_empty() and Works.bar_study(sim, lab, "weapons") == "done", "there are three levels")
	sim.known.entrench = 1
	sim.order([g.id], "hold")
	run(sim, 2.0)
	g.hp = g.max_hp
	late.hp = late.max_hp
	sim._hurt_squad(g, 50.0)
	sim._hurt_squad(late, 50.0)
	expect(g.max_hp - g.hp < late.max_hp - late.hp, "troops on Hold dig in")
	g.sore = -999
	late.sore = -999
	var hp: float = g.hp
	run(sim, 3.0)
	expect(g.hp > hp, "nobody hurt for a while mends in the light")


func check_gang() -> void:
	var sim := fresh("fence")
	sim.chips = 9000
	sim.oil = 9000
	expect(sim.gang.size() == 1 and Works.slots(sim) == 2, "the Fence opens with one outlaw and room for another")
	var inn := house(sim, "works")
	var lab := house(sim, "lab")
	expect(not sim.train(inn.id, "harpooner"), "nobody is hired twice")
	expect(sim.train(inn.id, "grease_monk") and Works.bar_train(sim, inn, "sage") == "slots", "nor more than there is room for")
	expect(wait(sim, 15.0, func() -> bool: return not kinds(sim, "grease_monk").is_empty()), "an outlaw walks out of the tavern")
	sim.clock = 600.0
	for k: String in ["sage", "warden", "fuse_sister", "night_agent"]:
		sim.train(inn.id, k)
		run(sim, 16.0)
	expect(sim.gang.size() == 5 and kinds(sim, "night_agent").is_empty(), "five are the most (%d)" % sim.gang.size())
	var h: Dictionary = kinds(sim, "harpooner")[0]
	var hp: float = h.max_hp
	sim.research(lab.id, "rank:harpooner")
	run(sim, 21.0)
	expect(h.rank == 2 and is_equal_approx(h.max_hp, hp * D.RANK_MULT), "a promotion makes one %s times as tough" % D.RANK_MULT)
	Works.outlaw(sim, "harpooner").rank = 3
	sim.research(lab.id, "rank:harpooner")
	run(sim, 26.0)
	expect(sim.ustats(h).ability.stun == 2.5 and Works.next_level(sim, "rank:harpooner").is_empty(), "after two there is gear of their own")
	var w: Dictionary = kinds(sim, "warden")[0]
	expect(sim.cast(w.id, w.pos + Vector2(2, 0)), "the Warden raises his wall")
	var stones := sim.turrets.filter(func(t: Dictionary) -> bool: return t.kind == "stone")
	var hand: Dictionary = kinds(sim, "porter")[0]
	sim.order([hand.id], "move", w.pos)
	hand.pos = w.pos
	stones[0].hp *= 0.5
	run(sim, 2.0)
	expect(stones.size() > 3 and not hand.has("job"), "which no porter tries to mend")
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
	sim.known.flock = 1
	Works._shape_hero(sim, h)
	expect(sim.ustats(h).passive.herd.max == 16, "a bigger flock")


# --- the script ---

func check_lantern() -> void:
	var sim := fresh()
	run(sim, 3.0)
	expect(sim.lantern.way == 0.0, "the Lantern waits to be sent")
	sim.hold_lantern(false)
	run(sim, 2.0)
	expect(sim.lantern.way > 0.8, "sent, it rolls with troops beside it")
	var troops := sim.units.filter(func(u: Dictionary) -> bool: return u.kind != "rigger")
	for u: Dictionary in troops:
		u.pos = sim.core.pos + Vector2(-2, 8)
		u.last = u.pos
		u.order = sim._rest(u.pos)
	var way: float = sim.lantern.way
	run(sim, 1.0)
	expect(sim.lantern.way == way and not Plot.escorted(sim), "alone, it stands")
	troops[0].pos = sim.lantern.pos + Vector2(2, 1.5)
	troops[0].order = sim._rest(troops[0].pos)
	var foe := a_bug(sim, "basic", sim.lantern.pos + Vector2(0, -3))
	foe.stun = 99.0
	run(sim, 0.3)
	expect(sim.lantern.way == way, "with a zombie near, it stands")
	sim.bugs.clear()
	sim._index()
	sim.lantern.way = sim.beacons[0].dock - 0.3
	sim.lantern.pos = sim.on_way(sim.lantern.way)
	troops[0].pos = sim.lantern.pos + Vector2(0, 2)
	troops[0].order = sim._rest(troops[0].pos)
	run(sim, 2.0)
	expect(sim.beacons[0].lit and sim.lantern.docked == 0 and sim.lantern.held, "it docks, lights the beacon and waits there")
	expect(sim.lit(sim.beacons[0].pos) and Works.open_field(sim, 1), "the beacon gives light and opens its seams")
	sim.hold_lantern(false)
	expect(sim.lantern.held, "it cannot be sent on before the next morning")
	Plot._dusk(sim)
	sim.lantern.rests = false
	sim.hold_lantern(false)
	way = sim.lantern.way
	run(sim, 1.0)
	expect(sim.lantern.way == way, "by night it never rolls")
	Plot._dawn(sim)
	sim.bugs.clear()
	sim._index()
	sim.hold_lantern(false)
	troops[0].order = sim._rest(troops[0].pos)
	run(sim, 2.0)
	expect(sim.lantern.way > way, "in the morning it goes on")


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
	sim.hold_lantern(false)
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
	sim.units = kinds(sim, "tick")
	var at := sim.room_point(0, sim.core.pos + Vector2(12, 6))
	var fell: Array = []
	for i in 3:
		fell.append(sim._add_unit("walker", at + Vector2(i * 1.4, 0), 1))
	var hand: Dictionary = kinds(sim, "tick")[0]
	run(sim, 0.2)
	for u: Dictionary in fell + [hand]:
		sim._hurt_squad(u, INF)
	run(sim, 0.1)
	var price: int = M.roster(sim.who, "walker").chips
	expect(sim.husks.size() == 3 and sim.husks.all(func(h: Dictionary) -> bool: return h.kind == "walker" and h.chips == price / 2), "three Mantises leave three shells, a Tick none")
	sim.waits.fill(0.0)
	sim.chips = price + 5
	expect(not sim.power(0, at + Vector2(20, 0)) and sim.chips == price + 5, "Relight wants a shell")
	expect(sim.power(0, at) and sim.chips == 5 and sim.husks.size() == 1 and kinds(sim, "walker").size() == 2, "chips for two light two again")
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
	sim.chips = 1000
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
	sim.units = kinds(sim, "tick")
	foe = a_bug(sim, "hulk", at + Vector2(0, 5))
	foe.stun = 600.0
	var b: Dictionary = sim._add_unit("borer", foe.pos - Vector2(2.2, 0), 1)
	sim._index()
	expect(wait(sim, 12.0, func() -> bool: return b.lock >= 1.0) and b.locked == foe.id, "a Borer bites deeper and deeper")


## The Architect: whoever hangs together hits harder, and a gun counts too.
func check_webs() -> void:
	var sim := fresh("architect")
	sim.units = kinds(sim, "gold_seed")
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
	sim.units = kinds(sim, "sprig")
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
	sim.chips = 1000
	sim.oil = 500
	expect(sim.place("heartwood", sim.core.pos + Vector2(4, 5)) and wait(sim, 30.0, func() -> bool: return not kinds(sim, "heartwood").is_empty()), "a Heartwood grows by itself")
	expect(kinds(sim, "sprig").all(func(w: Dictionary) -> bool: return w.get("job", {}).get("do", "") != "build"), "while whoever planted it is long back at the seams")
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
	v.m.chips = 3000
	v.m.oil = 1500
	for i in 2:
		await process_frame
	return v


func check_controls() -> void:
	var v := await a_view()
	var m: Mission = v.m
	await check_production(v, m)
	await check_building_up(v, m)
	await check_picking(v, m)
	await check_rally(v, m)
	await check_workers(v, m)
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


## A click on a building, its card and its queue.
func check_production(v: Node2D, m: Mission) -> void:
	var bay := house(m, "works")
	await look(v, bay.pos)
	await click(v, hud(v, bay.pos))
	expect(v._chosen() == [bay.id] and v.watched == v.NOTHING, "a click on a pod bay selects it")
	expect(places(v) == ["train:guard", "train:archer", "train:medic", "train:flamer", "train:howitzer", "train:walker", "rally"], "its card has every troop and the rally point (%s)" % [places(v)])
	await tap_action(v, "train:guard")
	await key(KEY_E)
	expect(bay.queue.map(func(q: Dictionary) -> String: return q.kind) == ["guard", "archer"], "a click and a key order from it")
	await key(KEY_E, true)
	expect(bay.queue.size() == M.QUEUE and count(v, "drop:") == M.QUEUE, "with Shift as many as fit")
	await key(KEY_Q)
	expect(said(v) == "The queue is full", "and a full queue says so (%s)" % said(v))
	var chips := m.chips
	await tap_action(v, "drop:%d:1" % bay.id)
	expect(bay.queue.size() == 4 and m.chips == chips + 70 and not v.hud._rises.is_empty(), "a click on a place in the queue takes it back")
	await right(v, "train:guard")
	expect(not bay.queue.any(func(q: Dictionary) -> bool: return q.kind == "guard"), "a right-click on a troop takes one of them back")
	await key(KEY_ESCAPE)
	expect(bay.queue.size() == 2 and not v.menu and v._chosen() == [bay.id], "Escape takes back the last")
	await key(KEY_ESCAPE)
	await key(KEY_ESCAPE)
	expect(bay.queue.is_empty() and not v.menu, "and the others")
	await key(KEY_ESCAPE)
	expect(v._chosen().is_empty() and not v.menu, "with nothing on order it lets go of the bay")
	await key(KEY_ESCAPE)
	expect(v.menu, "and then opens the menu")
	await tap_action(v, "settings")
	await tap_action(v, "tab:Controls")
	expect(v.settings.open and count(v, "pick:scheme") > 0, "which has the settings in it")
	await key(KEY_ESCAPE)
	await key(KEY_ESCAPE)
	expect(not v.menu, "Escape goes back out of both")
	await click(v, hud(v, bay.pos))
	m.chips = 60
	await key(KEY_Q)
	expect(said(v) == "Not enough chips" and bay.queue.is_empty(), "too few chips are told")
	m.chips = 3000
	await key(KEY_H)
	await key(KEY_F)
	await key(KEY_L)
	await key(KEY_A)
	expect(v.mode == "" and bay.queue.is_empty(), "the keys of a troop's orders do nothing on this card")
	await key(KEY_V)
	expect(bay.queue.size() == 1 and bay.queue[0].kind == "howitzer", "and its fifth place has a key of its own")
	await key(KEY_ESCAPE)
	await key(KEY_DELETE)
	expect(not m.find(bay.id).is_empty(), "the only bay cannot be taken down")
	await look(v, m.core.pos)
	await click(v, hud(v, m.core.pos))
	expect(v._chosen() == [m.core.id], "a click on the base selects it")
	await key(KEY_Q)
	expect(m.core.queue.size() == 1 and m.core.queue[0].kind == "rigger", "and Q trains a worker there")
	await key(KEY_ESCAPE)


## A worker's card: what it can build, and the armory it puts up.
func check_building_up(v: Node2D, m: Mission) -> void:
	var u: Dictionary = kinds(m, "rigger")[-1]
	u.pos = m.core.pos + Vector2(4.0, 5.0)
	u.was = u.pos
	m.order([u.id], "stop")
	await look(v, m.core.pos)
	await click(v, hud(v, u.pos))
	expect(v._chosen() == [u.id], "a click takes a worker")
	expect(places(v) == ["move", "stop", "hold", "attack", "gather", "mend", "build:pod_bay", "build:armory", "build:autogun", "build:mortar"], "its card has orders and buildings (%s)" % [places(v)])
	await key(KEY_E)
	expect(v.mode == "place" and v.picked_kind == "armory", "E picks up the armory")
	await mouse(MOUSE_BUTTON_RIGHT, hud(v, m.core.pos + Vector2(8, 0)), true)
	expect(v.mode == "" and v._chosen() == [u.id] and not u.has("job"), "a right-click puts it away")
	await tap_action(v, "build:armory")
	await click(v, hud(v, m.lantern.pos))
	expect(v.mode == "place" and said(v) == "Nothing can stand here", "a spot it cannot stand on is refused")
	var spot: Vector2 = m.core.pos + Vector2(7.0, 5.0)
	await click(v, hud(v, spot))
	var lab: Dictionary = m.turrets[-1]
	expect(lab.kind == "armory" and v.mode == "" and u.job.get("id", -1) == lab.id, "a click sets it up, and the worker sees to it")
	await click(v, hud(v, lab.pos))
	expect(v._chosen() == [lab.id] and places(v) == ["undo"], "while it goes up it can only be called off")
	lab.built = 1.0
	lab.hp = lab.max_hp
	Works.drop_job(m, u)
	await process_frame
	expect(places(v).slice(0, 5) == Works.studies(m).map(func(id: String) -> String: return "study:" + id), "an armory has every upgrade")
	await key(KEY_Q)
	await tap_action(v, "study:armor")
	expect(lab.queue.map(func(q: Dictionary) -> String: return q.study) == ["weapons", "armor"], "which queue up in it")
	await key(KEY_Q)
	expect(said(v) == "Already on order", "each once at a time")
	await right(v, "study:armor")
	expect(lab.queue.size() == 1, "and can be taken back")
	await key(KEY_ESCAPE)
	# A second one that is called off gives everything back.
	v._choose([u.id])
	var chips := m.chips
	await key(KEY_Q)
	await click(v, hud(v, m.core.pos + Vector2(8.0, -5.0)))
	var bay: Dictionary = m.turrets[-1]
	expect(bay.kind == "pod_bay" and m.chips == chips - 150, "a second bay is paid for")
	await click(v, hud(v, bay.pos))
	await key(KEY_ESCAPE)
	expect(m.find(bay.id).is_empty() and m.chips == chips and v._chosen().is_empty(), "and Escape gives it all back")
	v._choose([u.id])
	await key(KEY_Q)
	await click(v, hud(v, m.core.pos + Vector2(8.0, -5.0)))
	m.turrets[-1].built = 1.0
	Works.drop_job(m, u)


## Clicks, boxes, groups and Tab over troops and buildings alike.
func check_picking(v: Node2D, m: Mission) -> void:
	var bays: Array = Works.makers(m, "works")
	var ids: Array = bays.map(func(t: Dictionary) -> int: return t.id)
	expect(ids.size() == 2, "two bays stand")
	await look(v, (bays[0].pos + bays[1].pos) / 2.0)
	await click(v, hud(v, bays[0].pos))
	await click(v, hud(v, bays[1].pos), true)
	expect(v._chosen() == ids, "a click with Shift adds a building")
	v._last_click.t = -9.0 # not a double click
	await click(v, hud(v, bays[1].pos), true)
	expect(v._chosen() == [ids[0]], "and another takes it off")
	v._choose([])
	await click(v, hud(v, bays[1].pos))
	await double(hud(v, bays[1].pos))
	expect(sorted(v._chosen()) == sorted(ids), "a double click takes every one of its kind")
	v._choose([])
	await click(v, hud(v, bays[0].pos), false, true)
	expect(sorted(v._chosen()) == sorted(ids), "so does one with Ctrl")
	v._choose([])
	await key(KEY_F3)
	expect(sorted(v._chosen()) == sorted(ids), "and F3")
	for i in 3:
		await key(KEY_Q)
	expect(bays.map(func(t: Dictionary) -> int: return t.queue.size()) in [[2, 1], [1, 2]], "two bays share what is ordered")
	expect(v.hud.orders.buttons()[0].n == 3, "and the button counts it")
	for i in 3:
		await key(KEY_ESCAPE)
	expect(bays.all(func(t: Dictionary) -> bool: return t.queue.is_empty()), "Escape takes it back from both")
	await tap_action(v, "unit:%d" % ids[1])
	expect(v._chosen() == [ids[1]], "a click on a tile leaves that one alone")
	# Boxes: troops before workers before buildings.
	var at: Vector2 = m.core.pos
	await look(v, at)
	var corners := [at + Vector2(-5, -5), at + Vector2(5, 6)]
	var g: Dictionary = kinds(m, "guard")[0]
	var far: Vector2 = g.pos
	g.pos = at + Vector2(3.0, 3.0)
	g.was = g.pos
	await box(v, corners)
	expect(v._chosen() == [g.id], "a box over troops, workers and buildings takes the troops")
	g.pos = far
	g.was = far
	await box(v, corners)
	expect(not v._chosen().is_empty() and v._chosen().size() == v.hands().size(), "one without troops takes the workers")
	var bay: Dictionary = bays[1]
	await box(v, [bay.pos + Vector2(-1.6, -1.6), bay.pos + Vector2(1.6, 1.6)])
	expect(v._chosen().has(bay.id) and v._chosen().all(func(id: int) -> bool: return m.find(id).has("of")), "one without either takes buildings (%s)" % [v._chosen()])
	# A group of a guard and both bays.
	v._choose([g.id] + ids)
	await key(KEY_4, false, true)
	v._choose([])
	await key(KEY_4)
	expect(v._chosen().size() == 3 and v._chosen().has(ids[0]), "a control group may hold buildings")
	expect(v._lead_now() == "guard" and places(v)[0] == "move", "its troops lead")
	await key(KEY_TAB)
	expect(v._lead_now() == "pod_bay" and places(v)[0] == "train:guard", "Tab goes on to the buildings")
	await key(KEY_Q)
	expect(Works.ordered(m, "guard") == 1, "whose card the keys then mean")
	await key(KEY_ESCAPE)
	await key(KEY_TAB)
	expect(v._lead_now() == "guard", "and back round")
	await mouse(MOUSE_BUTTON_RIGHT, hud(v, at + Vector2(6, 2)), true)
	expect(g.order.type == "move" and bays[0].rally == Vector2.INF, "with troops among them a right-click moves the troops")
	v._choose([])
	await tap_action(v, "group:4")
	await tap_action(v, "group:4")
	expect(v._chosen().size() == 3 and mid(v).distance_to(g.pos) < 1.0, "its tab selects it, and again looks at it")
	v._choose(ids.duplicate())
	await key(KEY_BACKSPACE)
	expect(Works.makers(m, "works").size() == 1 and v._chosen().size() == 1, "Delete takes down all but the last bay, and what is gone is no longer selected")
	expect(v.groups[4].size() == 3 and m.find(ids[0]).is_empty() != m.find(ids[1]).is_empty(), "one of them is left")


func check_rally(v: Node2D, m: Mission) -> void:
	var bay: Dictionary = Works.makers(m, "works")[0]
	await look(v, m.core.pos)
	var spot: Vector2 = m.core.pos + Vector2(5.0, 6.0)
	v._choose([bay.id, m.core.id])
	await mouse(MOUSE_BUTTON_RIGHT, hud(v, spot), true)
	expect(bay.rally.distance_to(spot) < 0.1 and m.core.rally.distance_to(spot) < 0.1, "a right-click sets the rally point of every building selected")
	var seam: Dictionary = m.seams[3]
	v._choose([m.core.id])
	await key(KEY_Y)
	expect(v.mode == "rally", "Y waits for a click")
	await click(v, hud(v, seam.pos))
	expect(m.core.rally_seam == seam.id and v.mode == "", "the base sends workers to a seam")
	v._choose([bay.id])
	await look(v, m.lantern.pos)
	await mouse(MOUSE_BUTTON_RIGHT, hud(v, m.lantern.pos), true)
	expect(bay.rally == Vector2.INF, "one on the Lantern sends troops after it again")
	var map: Rect2 = v.minimap.rect
	await mouse(MOUSE_BUTTON_RIGHT, map.position + (m.core.pos + Vector2(6, 0)) / Vector2(m.size) * map.size, true)
	expect(bay.rally.distance_to(m.core.pos + Vector2(6, 0)) < 0.7, "and one on the small map works too")
	m.set_rally([bay.id, m.core.id])


func check_workers(v: Node2D, m: Mission) -> void:
	var seam: Dictionary = m.seams[3]
	var u: Dictionary = kinds(m, "rigger")[-1]
	await look(v, m.core.pos)
	v._choose([u.id])
	await mouse(MOUSE_BUTTON_RIGHT, hud(v, seam.pos), true)
	expect(u.has("job") and u.job.do == "mine", "a right-click on a seam sends a worker to it")
	await key(KEY_Y)
	expect(not u.has("job"), "Stop ends that")
	await key(KEY_V)
	await click(v, hud(v, m.core.pos + Vector2(4, 0)))
	expect(v.mode == "gather" and said(v) == "Nothing to dig there", "Gather wants a seam")
	await click(v, hud(v, seam.pos))
	expect(v.mode == "" and u.job.do == "mine", "and sends it there")
	await key(KEY_B)
	await click(v, hud(v, m.core.pos))
	expect(said(v) == "Nothing to mend there", "Mend wants something broken")
	m.core.hp -= 100.0
	await click(v, hud(v, m.core.pos))
	expect(v.mode == "" and u.job.do == "mend", "and mends it")
	m.core.hp = m.core.max_hp
	m.lantern.hp = 900.0
	await look(v, m.lantern.pos)
	await mouse(MOUSE_BUTTON_RIGHT, hud(v, m.lantern.pos), true)
	expect(u.job.do == "mend" and u.job.id == m.lantern.id, "a right-click on the hurt Lantern mends it")
	m.lantern.hp = m.lantern.max_hp
	await key(KEY_M)
	await click(v, hud(v, m.lantern.pos + Vector2(4, 3)))
	expect(u.order.type == "move" and not u.has("job") and v.mode == "", "Move moves it")
	await process_frame
	await tap_action(v, "idle")
	expect(v._chosen().size() == 1 and not m.find(v._chosen()[0]).has("job"), "the button over the map finds an idle worker")


## The Lantern, the powers, the troops and the small map.
func check_rest(v: Node2D, m: Mission) -> void:
	await key(KEY_F2)
	expect(v._chosen().size() == kinds(m, "guard").size() + kinds(m, "archer").size(), "F2 takes the troops, not the workers (%d)" % v._chosen().size())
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
	await key(KEY_H)
	expect(m.find(v._chosen()[0]).order.type == "hold", "H holds")
	await key(KEY_Y)
	expect(m.find(v._chosen()[0]).order.type == "stop", "Y stops")
	expect(m.lantern.held, "the Lantern waits")
	await key(KEY_G)
	expect(not m.lantern.held, "G sends it")
	await look(v, m.lantern.pos)
	for x: Dictionary in m.units:
		if x.pos.distance_to(m.lantern.pos) < 3.0:
			x.pos = m.core.pos + Vector2(6.0, 4.0)
	await click(v, hud(v, m.lantern.pos))
	expect(v._chosen() == [m.lantern.id] and places(v) == ["go"], "a click selects it")
	await tap_action(v, "go")
	expect(m.lantern.held, "and its button holds it")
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


## Everything on the HUD can be pointed at, in every phase, with everything that can be selected, for every commander.
func check_hud() -> void:
	for id: String in M.COMMANDER_IDS:
		var v := await a_view(id)
		var m: Mission = v.m
		var at: Vector2 = m.core.pos
		for kind: String in M.setups(m.who):
			for spot: Vector2 in [at + Vector2(7, 5), at + Vector2(8, -5), at + Vector2(-1, 8), at + Vector2(-1, -8), at + Vector2(3, 8)]:
				if m.place(kind, spot):
					break
			expect((m.turrets + m.units).any(func(t: Dictionary) -> bool: return t.kind == kind), "%s can set up his %s" % [id, kind])
		var lab := house(m, "lab")
		expect(not lab.is_empty(), "%s: a lab goes up" % id)
		var site: Dictionary = {}
		for t: Dictionary in m.turrets:
			if t.get("built", 1.0) < 1.0:
				if t.of == "gun" and site.is_empty():
					site = t
				else:
					t.built = 1.0
					t.hp = t.max_hp
		if m.who.has("gang"):
			Works.train(m, house(m, "works").id, m.who.roster[-1].kind)
		var everyone: Array = m.units.map(func(u: Dictionary) -> int: return u.id)
		var worker: int = kinds(m, m.who.worker.kind)[0].id
		var picks := {"works": [house(m, "works").id], "lab": [lab.id], "core": [m.core.id], "worker": [worker], "site": [site.id], "all": everyone + [house(m, "works").id, m.core.id, m.lantern.id]}
		v.groups[7] = picks.all
		for phase: String in ["day", "night", "last"]:
			m.phase = phase
			for what: String in picks:
				v._choose(picks[what].duplicate())
				await process_frame
				await process_frame
				expect(v._chosen().size() == picks[what].size() and count(v, "") > 6, "%s: %s stays selected" % [id, what])
				for h: Array in v._hits.duplicate():
					v._mouse = h[0].get_center()
					await process_frame
				var seen := {}
				for b: Dictionary in v.hud.orders.buttons():
					expect(b.place < 15 and not seen.has(b.place) and (b.key == KEY_NONE or not seen.has("key%d" % b.key)), "%s: %s has a place and a key of its own" % [id, b.action])
					expect(b.action == "attack" or not b.key in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_F, KEY_Z, KEY_X, KEY_C, KEY_P], "%s: the key of %s is free" % [id, b.action])
					expect(not "{" in b.text and b.title != "", "%s: %s is explained" % [id, b.action])
					seen[b.place] = true
					seen["key%d" % b.key] = true
			v._mouse = Vector2(-9, -9)
			for what: int in [m.seams[0].id, m.seams[8].id, v.CRYSTAL - 10]:
				v._choose([])
				v.watched = what
				await process_frame
				await process_frame
				expect(v.watched == what and v._watchable(), "%s: number %d can be looked at" % [id, what])
		v._choose([house(m, "works").id])
		await process_frame
		await process_frame
		expect(count(v, "train:") == m.who.roster.size(), "%s: the works trains the whole roster" % id)
		var blocks := [v.hud.map_block(), v.hud.mid_block(), v.hud.card_block()]
		expect(blocks[0].end.x == blocks[1].position.x and blocks[1].end.x == blocks[2].position.x and blocks.all(func(b: Rect2) -> bool: return is_equal_approx(b.end.y, v.screen.end.y)), "%s: the console is in one piece" % id)
		expect(is_equal_approx(v.minimap.rect.size.x / v.minimap.rect.size.y, float(m.size.x) / m.size.y) and v.hud.map_block().encloses(v.minimap.rect), "%s: the small map fits its square" % id)
		await _full_board(v)
		v.paused = true
		m.phase = "day"
		for e: Dictionary in [{"type": "lit", "i": 0}, {"type": "raid"}, {"type": "bonus", "id": "bell"}, {"type": "bonus_won", "id": "cellar"}, {"type": "learned", "id": m.who.upgrades[0].id}]:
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
	for kind: String in M.setups(m.who):
		m.place(kind, m.core.pos + Vector2(6, 6))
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
		m.chips = 1000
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
