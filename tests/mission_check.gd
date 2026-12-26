extends SceneTree
## Matches between commanders: the data, the rules, what one side can do to the other, the scripted commander, then the
## controls through the real view.
## godot --headless --path . -s tests/mission_check.gd                 (`-- part=data`, `rules`, `kinds`, `view`: shares to run side by side)
## godot --headless --path . -s tests/mission_check.gd -- full part=N   (a whole match between scripted commanders, N from 0 to 5: up to five minutes each, side by side)

const Duel := preload("res://sim/duel.gd")
const Rival := preload("res://sim/mission_rival.gd")
const Mission := preload("res://sim/mission.gd")
const M := preload("res://sim/mission_defs.gd")
const D := preload("res://sim/squad_defs.gd")
const Works := preload("res://sim/mission_works.gd")
const Knacks := preload("res://sim/mission_knacks.gd")
const Auto := preload("res://sim/mission_auto.gd")
const View := preload("res://view/mission_view.gd")
const Settings := preload("res://view/settings.gd")
const Rich := preload("res://view/rich.gd")
const Flair := preload("res://view/flair.gd")
const Words := preload("res://view/words.gd")

const MID := Vector2(84, 9.5)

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
	if "full" in args:
		check_whole(part)
	else:
		if part in ["", "data"]:
			check_data()
			check_armies()
		if part in ["", "rules"]:
			check_town()
			check_money()
			check_houses()
			check_march()
			check_strikes()
			check_grips()
			check_hiding()
			check_knacks()
			check_outlaws()
			check_end()
			check_same()
			check_rival()
		if part in ["", "kinds"]:
			check_kinds()
		if part in ["", "view"]:
			await check_app()
			await check_controls()
			await check_orders()
			await check_sights()
	expect(ears.heard == 0, "%d script errors" % ears.heard)
	print("mission check %s" % ("ok" if failures == 0 else "FAILED (%d)" % failures))
	quit(1 if failures else 0)


func expect(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", what)


func fresh(left := "marshal", right := "marshal", game_seed := 1) -> Duel:
	var duel := Duel.new()
	duel.begin(left, right, game_seed)
	return duel


func run(duel: Duel, seconds: float) -> void:
	for i in int(seconds * D.TICK_HZ):
		duel.step()
		for s: Mission in duel.sides:
			s.events.clear()


## Runs until `done` or for `most` seconds; whether it was done.
func wait(duel: Duel, most: float, done: Callable) -> bool:
	for i in int(most * D.TICK_HZ):
		if done.call():
			return true
		duel.step()
	return done.call()


## Somebody of one side at a spot, who stands there and does nothing by himself.
func a_man(s: Mission, kind: String, at: Vector2, still := true) -> Dictionary:
	var u := s._add_unit(kind, at, 1)
	u.pos = at
	u.was = at
	u.last = at
	if still:
		u.led = true
		u.order = {"type": "hold", "at": at, "target": -1}
	return u


## A house that stands at once and costs nothing.
func a_house(s: Mission, kind: String, at: Vector2) -> Dictionary:
	var had := [s.copper, s.tier]
	s.copper = 9000
	s.tier = 3
	expect(s.place(kind, at), "%s goes up at %s" % [kind, at])
	s.copper = had[0]
	s.tier = had[1]
	var t: Dictionary = s.turrets[-1]
	t.built = 1.0
	t.hp = t.max_hp
	return t


# --- the data ---

## An army is one people: whoever a commander can send has a drawing of his own for it, with every clip of the one it
## stands in for, and all of them are painted with the same few colours.
func check_armies() -> void:
	for id: String in M.COMMANDER_IDS:
		var who: Dictionary = M.COMMANDERS[id]
		var troops: Array = who.roster.map(func(e: Dictionary) -> String: return e.kind) + who.show
		if who.has("hero"):
			troops += [who.hero.kind, "thrall"]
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
	M.enlist()
	for id: String in M.COMMANDER_IDS:
		var who: Dictionary = M.COMMANDERS[id]
		var sent := {}
		for h: Dictionary in who.houses:
			expect(Rich.has(h.kind), "%s of %s is drawn" % [h.kind, who.name])
			for k: String in h.makes:
				sent[k] = true
				expect(not M.roster(who, k).is_empty() and M.roster(who, k).every > 0.0, "%s knows how long a %s takes" % [who.name, k])
				expect(D.stats(k).get("air", false) == D.stats(k, true).get("air", false), "%s flies or not, whatever its mode: the other side knows only the kind" % k)
		expect(who.roster.all(func(r: Dictionary) -> bool: return sent.has(r.kind)), "some house of %s sends each of his troops" % who.name)
		expect(who.houses[0].copper <= who.start.copper and who.houses[0].makes.any(func(k: String) -> bool: return M.roster(who, k).tier == 1), "%s can open with his first house" % who.name)
		expect(who.houses.size() <= 4 and who.houses.all(func(h: Dictionary) -> bool: return h.makes.size() <= 3), "and all of it finds room on the card")
		var said := Words.fill(who.rule, who)
		expect(not "{" in said, "the rule of %s has all its numbers: %s" % [who.name, said])
		for k: String in who.buildings:
			expect(D.BUGS.has(k), "the other side knows a %s" % k)
		for tier in [1, 2, 3]:
			expect(who.roster.any(func(r: Dictionary) -> bool: return r.tier == tier), "%s has somebody for tier %d" % [who.name, tier])
	expect(D.UNITS.keys().all(func(k: String) -> bool: return D.BUGS.has(k)) and D.run_bugs().size() == 9, "and every unit, while a squad run still sends only the dead")
	var plan: Dictionary = M.MISSIONS[M.FIRST_MISSION]
	for row: String in plan.ground:
		expect(row == row.reverse(), "the land is the same from both sides")
	var duel := fresh()
	var l: Mission = duel.sides[0]
	expect(l.trail(l.core.pos + Vector2(2.5, 0), duel.sides[1].core.pos - Vector2(2.5, 0), 0.4).size() == 1, "one straight line from base to base")
	expect(l.theirs() == duel.sides[1].core.pos and duel.sides[1].theirs() == l.core.pos, "each side knows where the other stands")


# --- the rules ---

func check_town() -> void:
	var duel := fresh()
	for s: Mission in duel.sides:
		var from: Vector2 = s.core.pos + s.ahead * 8.0 + Vector2(0, -5)
		var had := s.copper
		expect(s.place(s.who.nodes.miner, from), "a miner goes up behind the line")
		expect(s.copper == had - 62, "for its price, 3 more for each there is")
		expect(not s.place(s.who.nodes.miner, MID), "but not out on the road")
		expect(not s.place(s.who.nodes.miner, s.rival.core.pos - s.rival.ahead * -6.0 + Vector2(0, -5)), "nor on their ground")
		expect(s.place(s.who.nodes.miner, s.core.pos + s.ahead * 2.0, true), "right before the base is ground like any other")
	var l: Mission = duel.sides[0]
	var t: Dictionary = l.turrets[-2]
	expect(wait(duel, 6.0, func() -> bool: return t.built >= 1.0) and Works.income(l).mines == 18, "it comes up by itself and brings in its share")
	var c := Vector2i(t.pos.floor())
	expect(not l._open_cell(c) and not l.rival._open_cell(c), "both sides walk round it")
	var had := l.copper
	expect(l.scrap(t.id) and l.copper == had + int(62 * M.SCRAP) and l._open_cell(c) and l.rival._open_cell(c), "taken down it gives back a part, and the ground")
	# A town may cover all of its ground, and still nobody is shut in.
	var man := a_man(l, "archer", Vector2(15.5, 9.5), false)
	l.copper = 10000000
	for p: Vector2i in Works.plots(l):
		l.place(l.who.nodes.miner, Vector2(p) + Vector2(0.5, 0.5), true)
	expect(Works.plots(l).is_empty() and l.way_out(l.core.pos).x > l.plan.line, "out of a full town troops come before the line")
	expect(wait(duel, 8.0, func() -> bool: return man.pos.x > l.plan.line), "and whoever was caught in it steps over the houses")
	# Pumps are few.
	l = fresh().sides[0]
	l.copper = 100000
	for k in 6:
		l.place(l.who.nodes.pump, Vector2(10 + k * 2, 4))
	expect(Works.count(l, l.who.nodes.pump) == 4 and Works.bar_place(l, l.who.nodes.pump) == "most", "there can be only so many pumps")


## One money, on a beat: what is built pays, holding the middle pays, and kills pay.
func check_money() -> void:
	var duel := fresh("marshal", "marshal")
	var l: Mission = duel.sides[0]
	var r: Mission = duel.sides[1]
	var had := l.copper
	run(duel, M.PAYDAY - 0.5)
	expect(l.copper == had, "nothing comes in between paydays")
	run(duel, 1.0)
	expect(l.copper == had + M.BASE + 12, "and then all of it at once")
	var h := a_house(l, "archer_range", Vector2(20, 5))
	expect(Works.pays(l, h) == 120 / M.PER and Works.income(l).houses == 4, "a house brings in a little for its price")
	l.copper = 100
	l.advance()
	expect(l.tier == 1, "a tier is not to be had without the copper")
	l.copper = 1000
	expect(Works.first_of(l, "motor_pool") == "" and Works.bar_place(l, "motor_pool") == "tier", "the heavy ones wait for a higher tier")
	expect(duel.give(0, "advance", []) and l.tier == 2 and l.copper == 1000 - M.TIERS[2], "it is bought once")
	expect(Works.bar_place(l, "motor_pool") == "" and Works.first_of(l, "motor_pool") == "walker" and Works.income(l).houses == 4, "for every house, and pays nothing")
	var pool := a_house(l, "motor_pool", Vector2(20, 13))
	expect(not l.set_makes(pool.id, "howitzer"), "whom the third tier opens is not to be had at the second")
	# The middle.
	var man := a_man(l, "guard", MID + Vector2(3, 0))
	run(duel, 1.0)
	expect(l.holds and not r.holds and Works.income(l).middle == M.HOLD, "whoever stands past the middle holds it")
	l.units.clear()
	run(duel, 1.0)
	expect(l.holds, "and goes on holding it")
	a_man(r, "guard", MID - Vector2(3, 0))
	run(duel, 1.0)
	expect(r.holds and not l.holds, "until the other side does")
	# Kills.
	had = l.copper
	var due: float = l.payday
	expect(due > 0.2, "not at a payday")
	r._hurt_squad(r.units[0], INF)
	duel._watch()
	l._reap()
	expect(l.copper == had + roundi(14 * M.BOUNTY), "a kill pays by whom it was")
	r._reap()
	var bunker: Dictionary = r.turrets.filter(func(t: Dictionary) -> bool: return t.of == "bunker")[0]
	had = l.copper
	r._hurt_squad(bunker, INF)
	duel._watch()
	l._reap()
	expect(l.copper == had + M.FALLEN, "and so does a bunker")
	expect(man.kind == "guard" and not l.scrap(l.turrets.filter(func(t: Dictionary) -> bool: return t.of == "bunker")[0].id), "bunkers are nobody's to sell")
	var hp: float = r.core.hp
	for s: Mission in duel.sides:
		s.units.clear()
		s.clock = M.LATE + 1.0
	run(duel, 1.0)
	expect(r.holds and r.core.hp == hp and l.core.hp < l.core.max_hp - 15.0, "late in a match the base of whoever does not hold the middle wears away")
	for k in 11 * 60 * D.TICK_HZ:
		if duel.over():
			break
		duel.step()
	expect(duel.over() and l.clock < 25.0 * 60.0, "so it ends (%s)" % Mission.time_text(l.clock))


func check_houses() -> void:
	var duel := fresh("marshal", "shepherd")
	var l: Mission = duel.sides[0]
	var r: Mission = duel.sides[1]
	var h := a_house(l, "archer_range", Vector2(20, 5))
	expect(h.makes == "archer", "a house sends the first of its kinds until told otherwise")
	expect(not wait(duel, 9.5, func() -> bool: return l.units.size() > 0) and wait(duel, 1.0, func() -> bool: return l.units.size() == 1), "one after so many seconds")
	expect(l.units[0].kind == "archer" and l.units[0].pos.distance_to(h.pos) < 4.0, "out of its own door")
	run(duel, 5.0)
	expect(l.set_makes(h.id, "guard") and h.done == 0.0, "told to send another, its clock starts again")
	expect(not l.set_makes(h.id, "medic") and h.makes == "guard", "it sends only its own kinds")
	expect(wait(duel, 14.5, func() -> bool: return l.units.any(func(u: Dictionary) -> bool: return u.kind == "guard")), "and then that one comes")
	var had := l.copper
	l.copper = 1000
	l.place("archer_range", Vector2(20, 13))
	expect(l.turrets[-1].makes == "guard", "the next house like it begins with what the last was told")
	l.copper = had
	var k := a_house(r, "puffer_pit", Vector2(148, 5))
	k.done = 100.0
	duel.step()
	expect(r.units.filter(func(u: Dictionary) -> bool: return u.kind == "puffer").size() == 3, "the small come in litters")
	var many := fresh("marshal", "marshal").sides[0] as Mission
	expect(Works.room(many) == M.ARMY, "an army has its most")
	for i in M.ARMY:
		a_man(many, "archer", Vector2(10 + i % 10, 9))
	var full := a_house(many, "archer_range", Vector2(20, 5))
	full.done = 100.0
	Works._work(many, full)
	expect(many.units.size() == M.ARMY and Works.waits(many, full), "past which the next one waits in the house")
	many.units.pop_back()
	Works._work(many, full)
	expect(many.units.size() == M.ARMY and full.done == 0.0, "until there is room")


func check_march() -> void:
	var duel := fresh("marshal", "marshal")
	var l: Mission = duel.sides[0]
	var u := a_man(l, "archer", Vector2(24, 9.5), false)
	var doc := a_man(l, "medic", Vector2(25, 9.5), false)
	run(duel, 12.0)
	expect(u.pos.x > 28.0 and u.pos.x < 37.0, "troops gather before the line (%.1f)" % u.pos.x)
	run(duel, Works.wave_in(l) + 8.0)
	expect(u.has("gone") and u.pos.x > 44.0, "and go for the other base together, by themselves (%.1f)" % u.pos.x)
	expect(doc.pos.x < u.pos.x and doc.pos.x > u.pos.x - 7.0, "a healer keeps behind them")
	expect(wait(duel, 60.0, func() -> bool: return duel.sides[1].turrets.any(func(t: Dictionary) -> bool: return t.hp < t.max_hp)) or u.hp <= 0.0, "and they shoot what they find there")
	duel = fresh("marshal", "marshal")
	l = duel.sides[0]
	var gun := a_man(l, "howitzer", MID, false)
	a_man(duel.sides[1], "guard", MID + Vector2(9, 0))
	expect(wait(duel, 6.0, func() -> bool: return gun.moded), "a gun sets up once somebody is in its long reach")
	duel.sides[1].units.clear()
	expect(wait(duel, 8.0, func() -> bool: return not gun.moded), "and moves on when nobody is")
	expect(wait(duel, 8.0, func() -> bool: return gun.pos.x > MID.x + 3.0), "down the road")
	expect(not duel.give(0, "order", [[gun.id], "stop"]), "nobody orders troops about")
	M.MICRO = true
	expect(duel.give(0, "order", [[gun.id], "move", Vector2(30, 9.5)]) == null and gun.led and gun.order.type == "move", "unless that is switched on")
	run(duel, 1.0)
	expect(gun.order.type == "move", "and then they are left to it")
	M.MICRO = false
	# A hero goes with his army, not before it.
	duel = fresh("shepherd", "marshal")
	run(duel, 5.0)
	var hero: Dictionary = duel.sides[0].units[0]
	expect(hero.pos.x < 33.0, "a hero waits for his troops")
	a_man(duel.sides[0], "wolf", Vector2(60, 9.5), false)
	run(duel, 6.0)
	expect(hero.pos.x > 38.0, "and goes with them")


func check_strikes() -> void:
	var duel := fresh("marshal", "stoker")
	var l: Mission = duel.sides[0]
	var r: Mission = duel.sides[1]
	var a := a_man(l, "archer", MID)
	var foe := a_man(r, "guard", MID + Vector2(4, 0))
	expect(wait(duel, 3.0, func() -> bool: return foe.hp < foe.max_hp), "a shot hurts the body itself")
	expect(is_equal_approx(foe.max_hp - foe.hp, l.unit_stat(a, "dmg") - D.stats("guard").passive.armor), "less its armor (%.1f)" % (foe.max_hp - foe.hp))
	expect(l.find(foe.id).has("slow") and l.find(foe.id).hp == foe.hp and not l.find(foe.id).has("rank"), "and the stand-in shows it")
	# Both strike each other down at the same pace: nobody goes first.
	duel = fresh()
	var one := a_man(duel.sides[0], "guard", MID)
	var two := a_man(duel.sides[1], "guard", MID + Vector2(1.2, 0))
	run(duel, 4.0)
	expect(one.hp < one.max_hp and is_equal_approx(one.hp, two.hp), "two of a kind hurt each other alike (%.1f, %.1f)" % [one.hp, two.hp])
	expect(one.pos.distance_to(two.pos) > 0.9, "and neither stands in the other")
	# A steady flame against armor.
	duel = fresh()
	a_man(duel.sides[0], "flamer", MID)
	foe = a_man(duel.sides[1], "guard", MID + Vector2(2, 0))
	run(duel, 2.0)
	expect(foe.hp < foe.max_hp - 5.0 and foe.hp > foe.max_hp * 0.5, "armor counts per blow, not per tick of a flame (%.1f)" % (foe.max_hp - foe.hp))
	# The dead are counted and gone on both sides.
	duel = fresh()
	l = duel.sides[0]
	r = duel.sides[1]
	a_man(l, "archer", MID)
	foe = a_man(r, "archer", MID + Vector2(3, 0))
	foe.hp = 1.0
	expect(wait(duel, 3.0, func() -> bool: return r.units.is_empty()) and l.kills == 1, "a kill is a kill")
	duel.step()
	expect(l.find(foe.id).is_empty() and not l.shades.has(foe.id) and not l.bugs.any(func(b: Dictionary) -> bool: return b.id == foe.id), "and its stand-in is forgotten")
	# The base defends its own ground.
	duel = fresh()
	foe = a_man(duel.sides[1], "archer", Vector2(16, 9.5))
	expect(wait(duel, 6.0, func() -> bool: return foe.hp <= 0.0), "the base shoots whoever comes over its line")


## What kits lay on an enemy holds the enemy's own body.
func check_grips() -> void:
	var duel := fresh("fence", "marshal")
	var l: Mission = duel.sides[0]
	var r: Mission = duel.sides[1]
	var foe := a_man(r, "archer", MID + Vector2(8, 0), false)
	duel.step()
	var b: Dictionary = l.shades[foe.id]
	b.stun = 1.0
	var at: Vector2 = foe.pos
	run(duel, 0.8)
	expect(foe.pos.distance_to(at) < 0.05, "one that is stunned stands still")
	run(duel, 1.2)
	expect(foe.pos.distance_to(at) > 1.0, "until it wears off")
	var pace := func(lay: Callable) -> float:
		lay.call()
		var from: Vector2 = foe.pos
		run(duel, 0.5)
		return foe.pos.distance_to(from)
	var plain: float = pace.call(func() -> void: pass)
	var slowed: float = pace.call(func() -> void: l._afflict(l.shades[foe.id], {"slow": 0.5, "time": 0.6}, 0.0))
	expect(absf(slowed / plain - 0.5) < 0.1, "a slow slows (%.2f)" % (slowed / plain))
	run(duel, 0.3)
	expect(pace.call(func() -> void: l.shades[foe.id].pin = 0.6) < 0.05, "roots hold")
	run(duel, 0.3)
	var back: Vector2 = foe.pos
	l.shades[foe.id].fear = 1.0
	run(duel, 0.8)
	expect(foe.pos.x > back.x + 1.0, "the scared run home")
	l.expose(l.shades[foe.id], 1.0, 5.0)
	var hp: float = foe.hp
	l._hurt_bug(l.shades[foe.id], 10.0)
	expect(is_equal_approx(hp - foe.hp, 20.0), "a mark makes every hit count for more")
	back = foe.pos
	l.fling(l.shades[foe.id], back - Vector2(3, 0))
	l.pass_on()
	expect(foe.pos.is_equal_approx(back - Vector2(3, 0)), "one that is thrown lands where it was thrown")
	var home: Vector2 = r.core.pos
	l.fling(l.shades[r.core.id], MID)
	l.pass_on()
	expect(r.core.pos == home, "but nobody throws a base")
	# A taunt draws them.
	duel = fresh("marshal", "marshal")
	var near := a_man(duel.sides[0], "guard", MID + Vector2(2, 1))
	var far := a_man(duel.sides[0], "guard", MID + Vector2(4, -2))
	var gun := a_man(duel.sides[1], "archer", MID + Vector2(-1, 0))
	duel.step()
	duel.sides[0].shades[gun.id].taunt = far.id
	duel.sides[0].shades[gun.id].taunt_t = 3.0
	run(duel, 1.5)
	expect(gun.target == far.id and near.hp == near.max_hp and far.hp < far.max_hp, "a taunt draws fire")
	# Puppets.
	duel = fresh("fence", "marshal")
	l = duel.sides[0]
	r = duel.sides[1]
	var agent := a_man(l, "night_agent", MID)
	agent.energy = 100.0
	foe = a_man(r, "walker", MID + Vector2(5, 0))
	foe.hp = foe.max_hp * 0.5
	duel.step()
	expect(l.cast(agent.id, foe.pos) and r.units.is_empty() and l.units.any(func(u: Dictionary) -> bool: return u.kind == "walker" and absf(u.hp / u.max_hp - 0.5) < 0.05 and u.has("expires")), "a puppet leaves their army for ours")
	agent.energy = 100.0
	agent.ab = 0.0
	expect(not l.cast(agent.id, r.core.pos) and r.core.hp == r.core.max_hp, "a base is no puppet")
	run(duel, 1.0)


func check_hiding() -> void:
	var duel := fresh("stoker", "marshal")
	var l: Mission = duel.sides[0]
	var r: Mission = duel.sides[1]
	var pit := a_man(l, "snapmine", MID)
	l.set_mode(pit.id, true)
	run(duel, 2.0)
	expect(l.hidden(pit) and r.bugs.all(func(b: Dictionary) -> bool: return b.id != pit.id) and r.find(pit.id).is_empty(), "nobody sees one that has dug in")
	var eye := a_man(r, "archer", MID + Vector2(2, 0))
	pit.cd = 0.0
	pit.led = true
	duel.step()
	expect(not r.find(pit.id).is_empty(), "until somebody nearly steps on it")
	eye.hp = 1e6
	eye.max_hp = 1e6


func check_knacks() -> void:
	# The Marshal digs in where he fights.
	var duel := fresh("marshal", "stoker")
	var l: Mission = duel.sides[0]
	var r: Mission = duel.sides[1]
	var u := a_man(l, "archer", MID)
	run(duel, 1.0)
	expect(not Knacks.dug_in(l, u), "digging in takes a moment")
	run(duel, 1.0)
	var hp: float = u.hp
	l._hurt_squad(u, 20.0)
	expect(Knacks.dug_in(l, u) and is_equal_approx(hp - u.hp, 20.0 * (1.0 - l.who.dig_in.cut)), "and then a hit does less")
	# The Stoker's machines get up again, once.
	var m := a_man(r, "borer", MID + Vector2(10, 0))
	r._hurt_squad(m, INF)
	duel.step()
	expect(r.units.is_empty() and r.husks.size() == 1, "a machine leaves its shell")
	expect(wait(duel, r.who.husks.time + 0.5, func() -> bool: return r.units.size() == 1) and absf(r.units[0].hp / r.units[0].max_hp - r.who.husks.hp) < 0.01, "which gets up with part of its health")
	r._hurt_squad(r.units[0], INF)
	duel.step()
	expect(r.husks.is_empty(), "only once")
	# The Architect's web, the Gardener's roots.
	duel = fresh("architect", "gardener")
	l = duel.sides[0]
	r = duel.sides[1]
	for i in 4:
		a_man(l, "bramble", MID + Vector2(-8, i * 1.5 - 2))
	var plant := a_man(r, "sporecaller", MID + Vector2(12, 0))
	var far: float = r.reach(plant, D.stats("sporecaller"))
	run(duel, 2.5)
	expect(l.units.all(func(x: Dictionary) -> bool: return x.web == 4) and Knacks.lit(l, l.units[0]) > 0.0, "machines near each other hang in one web")
	expect(is_equal_approx(r.reach(plant, D.stats("sporecaller")) - far, r.who.roots.range), "a plant that stands still takes root and reaches farther")
	# The Shepherd: enemies get up on his side, he grows, and he comes back.
	duel = fresh("shepherd", "marshal")
	l = duel.sides[0]
	r = duel.sides[1]
	var hero: Dictionary = l.units[0]
	hero.pos = MID
	hero.led = true
	hero.order = {"type": "hold", "at": MID, "target": -1}
	var foe := a_man(r, "archer", MID + Vector2(3, 0))
	r._hurt_squad(foe, INF)
	l.watch()
	duel.step()
	expect(l.units.any(func(x: Dictionary) -> bool: return x.kind == "thrall"), "an enemy that falls near him gets up on his side")
	l.gathered = l.who.hero.levels[0]
	Works.grow_hero(l)
	expect(hero.rank == 2, "he grows with those who fall")
	l._hurt_squad(hero, INF)
	run(duel, 1.0)
	expect(l.gang[0].id == -1, "he can fall")
	l.gang[0].back = 0.5
	expect(wait(duel, 2.0, func() -> bool: return l.gang[0].id != -1) and l._unit(l.gang[0].id).rank == 2, "and comes back as great as he was")


func check_outlaws() -> void:
	var duel := fresh("fence", "marshal")
	var l: Mission = duel.sides[0]
	var h := a_house(l, "safehouse", Vector2(20, 5))
	var round := func() -> void:
		h.done = 100.0
		duel.step()
	round.call()
	expect(l.units.size() == 1 and h.crew.kind == "harpooner", "a house of the Fence keeps one outlaw")
	var u: Dictionary = l.units[0]
	round.call()
	expect(l.units.size() == 1 and h.crew.xp == 1, "the next round of its clock teaches him")
	round.call()
	expect(u.rank == 2, "and after a few he goes up a rank")
	l._hurt_squad(u, INF)
	duel.step()
	round.call()
	expect(l.units.size() == 1 and l.units[0].rank == 2, "one who fell comes back with it")
	for i in 7:
		round.call()
	expect(l.units[0].rank == 3 and h.crew.gear and Works.lesson(l, h.crew) == 0, "at last he has his gear")
	l.tier = 2
	l.set_makes(h.id, "sage")
	expect(l.units.is_empty() and not h.has("crew"), "told to keep another, the house sends him home")
	round.call()
	expect(l.units[0].kind == "sage" and l.units[0].rank == 1, "and the new one begins at the bottom")


func check_end() -> void:
	var duel := fresh()
	duel.sides[1]._hurt_squad(duel.sides[1].core, INF)
	duel.step()
	expect(duel.over() and duel.sides[0].state == "won" and duel.sides[1].state == "lost", "a match ends with a base")
	var was := duel.tick
	duel.step()
	expect(duel.tick == was and not duel.give(0, "place", ["drill_rig", Vector2(10, 5), false]), "and nothing goes on after it")


## The same commands on the same ticks are the same match, which is all two machines would have to exchange.
func check_same() -> void:
	var prints: Array = []
	var told: Array = [] # [tick, seat, what, args] of the first match
	for turn in 2:
		var duel := fresh("gardener", "stoker", 7)
		var minds := [Rival.new(0, "rush"), Rival.new(1, "steady")]
		for i in 60 * D.TICK_HZ:
			if turn == 0:
				for r: Rival in minds:
					var had: Array = duel.sides[r.seat].turrets.map(func(t: Dictionary) -> int: return t.id)
					r.act(duel)
					for t: Dictionary in duel.sides[r.seat].turrets:
						if not t.id in had:
							told.append([duel.tick, r.seat, "place", [t.kind, t.pos, true]])
							if t.has("makes"):
								told.append([duel.tick, r.seat, "set_makes", [t.id, t.makes]])
			else:
				while not told.is_empty() and told[0][0] == duel.tick:
					var one: Array = told.pop_front()
					duel.give(one[1], one[2], one[3])
			duel.step()
		prints.append(duel.print_of())
	expect(prints[0] == prints[1], "a match played again from its commands is the same match (%s)" % [prints])


func check_rival() -> void:
	for plan: String in Rival.PLANS:
		var duel := fresh("marshal", "gardener", 3)
		var r := Rival.new(1, plan)
		for i in 90 * D.TICK_HZ:
			var purse: int = duel.sides[1].copper
			r.act(duel)
			expect(duel.sides[1].copper >= 0 and duel.sides[1].copper <= purse, "%s pays for what it builds" % plan)
			duel.step()
		var s: Mission = duel.sides[1]
		expect(Works.standing(s, "house").size() >= 1 and Works.standing(s, "node").size() > 4 and s.sent > 0, "%s: houses, miners and troops after a minute and a half" % plan)
		expect(s.turrets.all(func(t: Dictionary) -> bool: return t.get("of", "") != "house" or t.pos.x > 140.0), "all behind its own line")


# --- every kind against every other ---

## Each commander's whole roster fights another's, with all it can cast.
func check_kinds() -> void:
	var ids: Array = M.COMMANDER_IDS
	for i in ids.size():
		var duel := fresh(ids[i], ids[(i + 1) % ids.size()], i + 1)
		for s: Mission in duel.sides:
			var n := 0
			for r: Dictionary in s.who.roster:
				for k in 2:
					var u := a_man(s, r.kind, MID - s.ahead * (6.0 + n / 6) + Vector2(0, n % 6 * 1.8 - 4.5), false)
					u.energy = 100.0
					n += 1
		var cast := {}
		var hurt := {}
		for t in 25 * D.TICK_HZ:
			duel.step()
			for s: Mission in duel.sides:
				for e: Dictionary in s.events:
					if e.type == "cast":
						cast[e.kind] = true
				s.events.clear()
				for u: Dictionary in s.units:
					if u.hp < u.max_hp:
						hurt[s.seat] = true
					expect(s.walkable(Vector2i(u.pos.floor())) or u.air, "%s stays on the land" % u.kind)
		expect(hurt.size() == 2, "%s and %s fight" % [ids[i], ids[(i + 1) % ids.size()]])
		expect(duel.sides.any(func(s: Mission) -> bool: return s.kills > 3), "and somebody falls")
		for s: Mission in duel.sides:
			var able: Array = s.who.roster.map(func(r: Dictionary) -> String: return r.kind).filter(func(k: String) -> bool: return k in ["archer", "sage", "sporecaller", "harpooner", "grease_monk", "twinbud"])
			expect(able.all(func(k: String) -> bool: return cast.has(k)), "those of %s who can cast do: %s" % [s.who.name, able.filter(func(k: String) -> bool: return not cast.has(k))])


## Whole matches between scripted commanders come to an end.
func check_whole(one: String) -> void:
	for i in M.COMMANDER_IDS.size():
		if one != "" and int(one) != i:
			continue
		var duel := fresh(M.COMMANDER_IDS[i], M.COMMANDER_IDS[(i + 2) % M.COMMANDER_IDS.size()], i + 1)
		var minds := [Rival.new(0), Rival.new(1)]
		while not duel.over() and duel.sides[0].clock < 1500.0:
			for r: Rival in minds:
				r.act(duel)
			duel.step()
			for s: Mission in duel.sides:
				s.events.clear()
		print("%s %s, %s %s at %s" % [duel.sides[0].who.id, duel.sides[0].state, duel.sides[1].who.id, duel.sides[1].state, Mission.time_text(duel.sides[0].clock)])
		expect(duel.over() and duel.sides[0].clock > 300.0, "%s against %s is decided, in 5 to 25 minutes" % [duel.sides[0].who.id, duel.sides[1].who.id])


# --- through the view ---

func check_app() -> void:
	var dir := "user://mission_check/"
	DirAccess.make_dir_recursive_absolute(dir)
	var kept := Settings.path
	Settings.path = dir + "settings.cfg"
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
	await key(KEY_ENTER)
	expect(app.current == "brief", "nobody can start without a commander")
	await tap_action(page, "pick:fence")
	page._process(1.0)
	await process_frame
	expect("start" in on.call() and "against:" in on.call() and "against:gardener" in on.call(), "a click on one opens the rest about him, and whom to fight")
	await key(KEY_RIGHT)
	expect(page.picked == M.COMMANDER_IDS[3], "arrows go from one to the next")
	await key(KEY_LEFT)
	await tap_action(page, "against:gardener")
	await tap_action(page, "start")
	for i in 3:
		await process_frame
	var v: Node2D = app.screen
	expect(app.current == "mission" and v.m.who.id == "fence" and v.m.rival.who.id == "gardener", "Start plays the one that was picked against the other")
	v.m.rival._hurt_squad(v.m.rival.core, INF)
	v.duel.step()
	v._ending = v.ENDS
	for i in 3:
		await process_frame
	await tap_action(v, "leave")
	for i in 3:
		await process_frame
	expect(app.current == "brief" and app.screen.picked == "fence" and app.screen.against == "gardener", "Leave goes back to the commanders")
	await tap_action(app.screen, "against:")
	await tap_action(app.screen, "start")
	for i in 3:
		await process_frame
	expect(app.screen.m.rival.who.id in M.COMMANDER_IDS, "the die picks anybody")
	app.queue_free()
	Settings.path = kept
	await process_frame


func a_view(commander := "marshal", against := "shepherd") -> Node2D:
	var v: Node2D = View.new()
	v.commander = commander
	v.against = against
	root.add_child(v)
	await process_frame
	v.restart(1)
	v.paused = true
	v.m.copper = 3000
	for i in 2:
		await process_frame
	return v


## A town built with the mouse and the card, and houses told whom to send.
func check_controls() -> void:
	var v := await a_view()
	var m: Mission = v.m
	await look(v, Vector2(20, 9.5))
	expect(places(v) == ["build:archer_range", "build:infirmary", "build:fire_hall", "build:motor_pool", "build:drill_rig", "build:oil_pump", "advance"], "with nothing selected the card is the base's: %s" % [places(v)])
	await key(KEY_Q)
	expect(v.mode == "place" and v.picked_kind == "archer_range", "Q takes a house in the hand")
	await move(hud(v, Vector2(20, 5)))
	await process_frame
	expect(not v.ghost.is_empty() and v.ghost.ok, "it shows where it would stand")
	await click(v, hud(v, Vector2(20, 5)))
	await click(v, hud(v, Vector2(20, 13)))
	expect(Works.count(m, "archer_range") == 2 and v.mode == "place", "a click puts it down and it stays in the hand")
	await click(v, hud(v, Vector2(30.5, 9.5)))
	expect(Works.count(m, "archer_range") == 2 and said(v) != "", "past the line nothing is built, and it says so: %s" % said(v))
	await mouse(MOUSE_BUTTON_RIGHT, hud(v, Vector2(14, 9.5)), true)
	expect(v.mode == "", "a right-click puts it away")
	# Miners in a row.
	await key(KEY_V)
	var had := Works.count(m, "drill_rig")
	await mouse(MOUSE_BUTTON_LEFT, hud(v, Vector2(9.5, 4.5)), true)
	await move(hud(v, Vector2(14.5, 4.5)))
	await mouse(MOUSE_BUTTON_LEFT, hud(v, Vector2(14.5, 4.5)), false)
	expect(Works.count(m, "drill_rig") >= had + 5, "a stroke lays a row of miners (%d)" % (Works.count(m, "drill_rig") - had))
	await key(KEY_ESCAPE)
	v._choose([])
	m.copper = 3000
	await key(KEY_G)
	expect(m.tier == 2, "G buys the next tier")
	# Whom a house sends.
	for t: Dictionary in m.turrets:
		t.built = 1.0
	var houses: Array = m.turrets.filter(func(t: Dictionary) -> bool: return t.of == "house")
	expect(v.hud.orders.buttons().all(func(b: Dictionary) -> bool: return b.place < 8), "two rows hold it all")
	await click(v, hud(v, houses[0].pos))
	expect(v.sites == [houses[0].id] and places(v) == ["make:archer", "make:guard", "scrap"], "a click on a house shows whom it can send: %s" % [places(v)])
	await key(KEY_E)
	expect(houses[0].makes == "guard" and houses[1].makes == "archer", "a key picks one, for this house")
	await box(v, [Vector2(12, 2.0), Vector2(23, 15.5)])
	expect(sorted(v.sites) == sorted(houses.map(func(t: Dictionary) -> int: return t.id)), "a box takes the houses out of all that stands there")
	await key(KEY_E)
	expect(houses.all(func(t: Dictionary) -> bool: return t.makes == "guard"), "and a key is for all of them")
	v._choose([])
	await process_frame
	await tap_action(v, "makers:guard")
	expect(v.sites.size() == 2, "a click on who is being made takes the houses that make them")
	await click(v, hud(v, houses[0].pos))
	had = m.copper
	await key(KEY_DELETE)
	expect(m.copper > had and m.find(houses[0].id).is_empty(), "Delete takes a house down for part of its price")
	# The camera stays with the land.
	for z: float in [0.01, 0.667, 2.0]:
		v.zoom = maxf(z, v._zoom_out())
		v._zoom_to = v.zoom
		for way: Vector2 in [Vector2(1e6, 1e6), Vector2(-1e6, -1e6)]:
			v.pan = way
			v._clamp()
			await process_frame
			var mid: Vector2 = v.board_at(v._open_view().get_center())
			expect(Rect2(Vector2.ZERO, Vector2(m.size)).grow(1.0).has_point(mid), "at zoom %.2f the view stays on the land (%s)" % [v.zoom, mid])
	v.set_zoom(v.START_ZOOM)
	await key(KEY_F3)
	expect(v.sites == [m.core.id], "F3 takes the base")
	await click(v, v.minimap.rect.get_center())
	expect(v.board_at(v._open_view().get_center()).distance_to(MID) < 3.0, "a click on the small map goes there")
	v.queue_free()
	await process_frame


## Troops can be looked at and not ordered, until that is switched on.
func check_orders() -> void:
	var v := await a_view()
	var m: Mission = v.m
	var u := a_man(m, "archer", MID, false)
	var foe := a_man(m.rival, "wolf", MID + Vector2(4, 2))
	v.duel.step()
	await look(v, MID)
	await click(v, hud(v, u.pos))
	expect(v.selected == [u.id] and places(v).is_empty(), "one of ours can be looked at, but has no orders on the card")
	var was: Dictionary = u.order.duplicate()
	await mouse(MOUSE_BUTTON_RIGHT, hud(v, MID + Vector2(-5, 0)), true)
	expect(u.order.type == was.type and u.order.at == was.at, "and a right-click sends it nowhere")
	await click(v, hud(v, foe.pos))
	expect(v.watched == foe.id and v.selected.is_empty(), "one of theirs can be looked at")
	M.MICRO = true
	await click(v, hud(v, u.pos))
	expect("move" in places(v) and "attack" in places(v), "switched on, the card has their orders")
	await mouse(MOUSE_BUTTON_RIGHT, hud(v, MID + Vector2(-5, 0)), true)
	expect(u.order.type == "move" and u.led, "and a right-click sends them")
	M.MICRO = false
	v.queue_free()
	await process_frame


## Both armies on screen for every commander, in the middle of a fight, with everything that can be selected or looked at.
func check_sights() -> void:
	var ids: Array = M.COMMANDER_IDS
	for i in ids.size():
		var v := await a_view(ids[i], ids[(i + 3) % ids.size()])
		var m: Mission = v.m
		for s: Mission in v.duel.sides:
			var n := 0
			for h: Dictionary in s.who.houses:
				a_house(s, h.kind, s.spot([10.0 + n * 3, 5.0]))
				n += 1
			n = 0
			for r: Dictionary in s.who.roster:
				a_man(s, r.kind, MID - s.ahead * (4.0 + n / 5) + Vector2(0, n % 5 * 2.0 - 4.0), false).energy = 100.0
				n += 1
		for t in 150:
			v._advance()
			if t % 6 == 0:
				v._animate(0.2)
				v.look_at_tile(MID)
				await process_frame
		expect(not v.theirs and Flair.LOOK == Flair._closet[ids[i]][0] and v.sim == m, "after all that the view is on our side again")
		for x: Dictionary in m.turrets.slice(0, 1) + m.turrets.slice(-4) + m.units.slice(0, 4):
			v._choose([x.id])
			await process_frame
		v._choose(v._ours())
		await process_frame
		v._choose([])
		for b: Dictionary in m.bugs.slice(0, 5) + m.bugs.slice(-5):
			v.watched = b.id
			await process_frame
		v.watched = -1
		for h: Array in v._hits.duplicate():
			v._mouse = h[0].get_center()
			await process_frame
		v.menu = true
		await process_frame
		v.menu = false
		m.rival._hurt_squad(m.rival.core, INF)
		v.duel.step()
		v.paused = false
		v._ending = v.ENDS
		for k in 3:
			await process_frame
		expect(v._hits.any(func(h: Array) -> bool: return h[1] == "restart"), "the end has a page")
		await tap_action(v, "restart")
		await process_frame
		expect(v.m.clock < 1.0 and v.m.state == "wave", "from which it can be played again")
		v.queue_free()
		await process_frame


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


## Drags a box between two tiles.
func box(v: Node2D, corners: Array) -> void:
	await mouse(MOUSE_BUTTON_LEFT, hud(v, corners[0]), true)
	await move(hud(v, corners[1]))
	await mouse(MOUSE_BUTTON_LEFT, hud(v, corners[1]), false)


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
