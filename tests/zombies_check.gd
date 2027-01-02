extends SceneTree
## The run against zombies (docs/zombie-run.md): the armies in data/rounds/zombies.json, the rules of a run, and all of it through the real screens.
## godot --headless --path . -s tests/zombies_check.gd     (`-- part=data`, `rules`, `view`: shares to run side by side)

const D := preload("res://sim/squad_defs.gd")
const R := preload("res://sim/rounds_defs.gd")
const Rounds := preload("res://sim/rounds.gd")
const Zombies := preload("res://sim/zombies.gd")
const Clash := preload("res://sim/clash.gd")
const Bot := preload("res://sim/rounds_bot.gd")
const View := preload("res://view/rounds_view.gd")
const Towns := preload("res://view/towns.gd")
const Best := preload("res://view/best.gd")
const Motion := preload("res://view/motion.gd")
const Arena := preload("res://view/arena.gd")
const Picks := preload("res://tests/rounds_picks.gd")
const Brief := preload("res://view/rounds_brief.gd")
const Rich := preload("res://view/rich.gd")
const DragonLook := preload("res://view/extras/dragons.gd")
const Risen := preload("res://view/extras/zombies.gd")
const Words := preload("res://view/words.gd")
const Texts := preload("res://view/texts.gd")
const Flair := preload("res://view/flair.gd")
const Checks := preload("res://tests/rounds_check.gd")

var failures := 0


func _initialize() -> void:
	var ears := Checks.Ears.new()
	OS.add_logger(ears)
	var part := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("part="):
			part = a.trim_prefix("part=")
	Rich.enable(true)
	Towns.path = "user://zombies_check_%s.json" % part
	Best.path = "user://zombies_check_best_%s.cfg" % part
	Brief.path = "user://zombies_check_last_%s.cfg" % part
	for p: String in [Towns.path, Best.path, Brief.path]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	if part in ["", "data"]:
		check_armies()
		check_units()
	if part in ["", "rules"]:
		check_run()
		check_ends()
		check_loot()
		check_apart()
		check_fight()
		check_giants()
		check_boss()
		check_factions()
		check_bosses()
		check_dragons()
		check_smash()
		check_gimmicks()
		check_steady()
	if part in ["", "view"]:
		load("res://view/app.gd").grid = true # Start is the run with banners on this branch
		await check_view()
		await check_still()
		await Picks.of_mode(self, "zombies", false)
		await Picks.of_mode(self, "zombies", true)
	expect(ears.heard == 0, "%d script errors" % ears.heard)
	print("zombies check %s" % ("ok" if failures == 0 else "FAILED (%d)" % failures))
	quit(1 if failures else 0)


func expect(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", what)


func a_run(who := "marshal", game_seed := 5) -> Zombies:
	var r := Zombies.new()
	r.start(who, game_seed)
	return r


# --- the armies ---

func check_armies() -> void:
	var ids: Array = R.ZOMBIES.acts.map(func(a: Dictionary) -> String: return a.id)
	expect(ids.all(func(id: String) -> bool: return ids.count(id) == 1), "every act has an id of its own")
	var all: Array = [] # [its number, those it is among, armies, name, whether of its own enemies]
	for own: bool in [true, false]:
		Zombies.early = own
		var key := "rounds" if own else "until"
		for a: Dictionary in R.ZOMBIES.acts.filter(func(a: Dictionary) -> bool: return a.has(key)):
			expect(a[key].size() == Zombies.LONG and a.arena in Arena.ALL and a.name != "" and a.foes.name != "", "%s has five rounds, a land and enemies" % a.id)
			var of := [a.id, a.id, a.id]
			for i in Zombies.LONG:
				var at: Dictionary = R.ZOMBIES.acts[ids.find(a[key][i])] if a[key][i] is String else a
				var n := (int(a.place) - 1) * Zombies.LONG + i + 1
				expect(at[key][i] is Array and is_same(Zombies.armies(n, of), at[key][i]), "%s has armies of its own or those of another" % a.id)
				if at == a:
					all.append([n, of, Zombies.armies(n, of), "%s, %s, round %d" % [a.id, key, i + 1], own])
	# None is met in two lands.
	var homes := {}
	for r: Array in all.filter(func(r: Array) -> bool: return r[4]):
		for its: Dictionary in r[2]:
			for c: String in Zombies.PLACES:
				for w: String in its.get(c, []):
					if w != "":
						homes.get_or_add(w.get_slice(" ", 0), {})[r[1][0]] = true
	expect(homes.values().all(func(l: Dictionary) -> bool: return l.size() == 1), "every enemy has one land")
	var lands := func(place: int) -> Array: return R.ZOMBIES.acts.filter(func(a: Dictionary) -> bool: return int(a.place) == place).map(func(a: Dictionary) -> String: return a.id)
	expect(lands.call(1) == ["forest", "desert"] and lands.call(2) == ["ocean", "autumn"] and lands.call(3) == ["snow", "inferno"], "the lands of the three acts")
	expect(range(1, 4).map(func(place: int) -> Array: return Zombies.lands(place).map(func(a: Dictionary) -> String: return a.id)) == [["forest"], ["autumn"], ["inferno"]], "of which one each is played, the others are parked")
	expect(range(1, 4).all(func(place: int) -> bool: return Zombies.lands(place).all(func(a: Dictionary) -> bool: return not a.has("until"))), "and those have enemies of their own")
	expect(Zombies.how_many() == 3 and a_run().goal() == 15, "three acts of five")
	var used := {}
	for r: Array in all:
		var stage: int = r[0]
		Zombies.early = r[4]
		expect(r[2].size() >= 2, "%s has several armies" % r[3])
		var seen := {}
		for i: int in r[2].size():
			var its: Dictionary = r[2][i]
			var name := "%s, %s" % [r[3], its.get("name", "?")]
			expect(its.keys().all(func(k: String) -> bool: return k in ["name"] + Zombies.PLACES) and Zombies.PLACES.all(func(c: String) -> bool: return its.get(c, []).size() <= R.ROWS), "%s says who stands where and nothing else" % name)
			var town := Zombies.army(stage, i, r[1])
			var many := 0
			for h: Dictionary in town.houses:
				used[h.kind] = true
				used[D.stats(h.kind).get("passive", {}).get("spawn", {}).get("kind", h.kind)] = true
				many += h.n
				expect(R.HOUSES.has(h.kind) and h.level in range(1, R.LEVELS + 1) and h.n >= 1, "%s: nobody is called %s, or not so many of him, or of no such level" % [name, h.kind])
			expect(many > 0 and many <= R.LIMIT, "%s has %d units, and all of them can come" % [name, many])
			seen[JSON.stringify(town.houses)] = true
			var c := Clash.new()
			c.open({"who": "marshal", "houses": [], "hero": false}, town, 1)
			var side: RefCounted = c.sides[1]
			expect(side.units.filter(func(u: Dictionary) -> bool: return not u.has("limb")).size() == many and town.houses.all(func(h: Dictionary) -> bool: return side.units.filter(func(u: Dictionary) -> bool: return u.get("plot", -1) == h.plot and u.kind == h.kind).size() == h.n), "%s: as many come as are told" % name)
			expect(side.units.all(func(u: Dictionary) -> bool: return is_equal_approx(side.rank_power(u), R.level_mult(u.rank))), "%s: they are as strong as their level" % name)
			expect(side.units.all(func(u: Dictionary) -> bool: return u.pos.x > side.size.x / 2.0), "%s stands on its side" % name)
		expect(seen.size() == r[2].size(), "the armies of %s are not the same" % r[3])
	# Others may stand among them, as strong as those one buys.
	var c := Clash.new()
	c.open({"who": "marshal", "houses": [], "hero": false}, Zombies.army(1, 0).merged({"houses": [{"plot": 8, "kind": "rhino", "makes": "rhino", "level": 1, "n": 3}]}, true), 1)
	expect(c.sides[1].units.size() == 3 and is_equal_approx(c.sides[1].rank_power(c.sides[1].units[0]), R.HOUSES.rhino.might), "a unit of the shop may stand among them")
	expect(R.ZOMBIES.houses.keys().all(func(k: String) -> bool: return used.has(k) or R.ZOMBIES.houses[k].get("later", false)), "every zombie comes at some time (%s)" % [R.ZOMBIES.houses.keys().filter(func(k: String) -> bool: return not used.has(k))])
	var boss := func(town: Dictionary) -> bool: return town.houses.any(func(h: Dictionary) -> bool: return R.HOUSES[h.kind].get("boss", false))
	for r: Array in all:
		Zombies.early = r[4]
		for i: int in r[2].size():
			var town := Zombies.army(r[0], i, r[1])
			var land := Zombies.act_at(r[0], r[1])
			if r[4] and land.id == "desert":
				expect(not boss.call(town) and town.houses.any(func(h: Dictionary) -> bool: return h.kind == "tomb_royal") == (r[0] % Zombies.LONG == 0), "the desert has nobody big: its Royal Guard comes last (%s)" % r[3])
			else:
				expect(boss.call(town) == (r[0] % Zombies.LONG == 0), "a boss comes at the end of the act, and only there (%s)" % r[3])
			c.open({"who": "marshal", "houses": [], "hero": false}, town, 1)
			expect(c.sides[1].who.name == (land.foes.name if r[4] else R.ZOMBIES.who.name), "they fight under their name")
	Zombies.early = false


func check_units() -> void:
	for k: String in R.ZOMBIES.houses:
		expect(D.UNITS.has(k) and D.UNITS[k].pack == "zombies", "%s is a unit of the pack of zombies" % k)
		expect(not R.SHARED.has(k) and R.PACKS.values().all(func(p: Dictionary) -> bool: return not p.pool.has(k)) and not k in D.basics() and not k in D.base_kinds(), "nobody can buy %s" % k)
		expect(Rich.has(k), "%s has a picture" % k)
		var said: String = Texts.says({}, k)
		expect(not range(10).any(func(n: int) -> bool: return str(n) in said) and said.length() <= (80 if not R.ZOMBIES.houses[k].get("boss", false) else 110), "%s is told in a plain line: %s" % [k, said])
		expect(not "{" in Words.about(k), "and in numbers: %s" % Words.about(k))
	expect(not R.COMMANDERS.has(R.ZOMBIES.who.key) and is_same(R.who(R.ZOMBIES.who.key), R.ZOMBIES.who), "who leads them is no hero to pick, but can be looked up")


# --- the rules ---

func check_run() -> void:
	var a := a_run("stoker", 77)
	var b := a_run("stoker", 77)
	expect(a.picks == b.picks and a.acts == b.acts and a.shop == b.shop, "the same seed brings the same lands, the same armies and the same shop")
	var plain := Rounds.new()
	plain.start("stoker", 77)
	expect(plain.shop == a.shop, "the armies are drawn apart from the shop")
	expect(range(40).map(func(i: int) -> Array: return a_run("stoker", i).picks).any(func(p: Array) -> bool: return p != a.picks), "another seed brings others")
	var ways := {}
	for i in 200:
		ways["-".join(a_run("stoker", i).acts)] = true
	expect(ways.size() == Zombies.lands(1).size() * Zombies.lands(2).size() * Zombies.lands(3).size(), "every way through the lands comes to somebody (%s)" % [ways.keys()])
	expect(a_run("stoker", 77).acts.size() == 3 and range(3).all(func(i: int) -> bool: return int(Zombies.act_at(i * 5 + 1, a.acts).place) == i + 1), "one land for each act")
	for stage in range(1, 16):
		var came := {}
		for i in 60:
			came[a_run("stoker", i).picks[stage - 1]] = true
		expect(came.size() == Zombies.armies(stage).size(), "every army of round %d comes to somebody" % stage)
	var r := a_run()
	var first := r.ahead()
	expect(r.stage() == 1 and r.round == 1 and first.round == 1 and r.ahead() == first and r.pick_foe([]) == first, "who is seen is who is met")
	r.copper = 3
	r.settle(-1, first)
	expect(r.losses == 1 and r.stage() == 1 and r.ahead() == first, "a lost fight costs a life, and the same army waits")
	expect(r.round == 2 and r.copper == R.INCOME and r.grown == R.TIER_ROUND, "after another turn in the shop, with the copper of a round and nearer to the next tier")
	r.settle(0, first)
	expect(r.verdict(0) == -1 and r.losses == 2 and r.stage() == 1, "not to win is to lose")
	r.settle(1, first)
	expect(r.wins == 1 and r.losses == 2 and r.stage() == 2 and r.ahead().id != first.id and r.ahead().round == 2, "a win brings the next one")


func check_ends() -> void:
	var r := a_run()
	for i in Zombies.LIVES:
		expect(not r.over(), "a run goes on with a life left")
		r.settle(-1, r.ahead())
	expect(r.over() and not r.won() and not r.reroll() and r.ready().is_empty(), "three lost fights end it")
	r = a_run()
	for i in r.goal():
		expect(not r.over(), "it goes on until all are beaten")
		r.settle(1, r.ahead())
	expect(r.over() and r.won() and not r.go_on() and r.stage() == 15, "fifteen won ones end it well, and there is nobody after them")


## Night Agent steals from the army he has just beaten: of every land units that fight for him, and no boss.
func check_loot() -> void:
	# Whoever comes in a land that is played can be stolen, but bosses and what stands still.
	for a: Dictionary in R.ZOMBIES.acts.filter(func(a: Dictionary) -> bool: return not a.get("parked", false)):
		for n in range(1, Zombies.LONG + 1):
			var stage: int = (int(a.place) - 1) * Zombies.LONG + n
			for i: int in Zombies.armies(stage).size():
				var foe := Zombies.army(stage, i)
				expect(not R.spoils(foe).is_empty(), "round %d has something to steal" % stage)
				for h: Dictionary in foe.houses:
					var not_ours: bool = R.HOUSES[h.kind].get("boss", false) or D.stats(h.kind).get("passive", {}).get("building", false)
					expect(not_ours != R.SPOILS.has(h.kind), "%s: %s" % [h.kind, "nobody steals one like that" if not_ours else "a thief has to know what he gets: a line with `stolen` in houses.json"])
	for foe: String in R.SPOILS:
		var k: String = R.SPOILS[foe]
		expect(R.is_zombie(foe) and not R.is_zombie(k) and D.UNITS[k].like == foe and D.UNITS[k].name == D.UNITS[foe].name and Rich.has(k) and Texts.says({}, k) != "" and R.tier_of(R.COMMANDERS.night_agent, k) == int(R.HOUSES[k].stolen.tier), "%s is %s as one of ours" % [k, foe])
		expect(D.stats(k).weight == D.stats(foe).weight and D.stats(k).r == D.stats(foe).r and D.stats(k).hp <= D.stats(foe).hp, "%s is no stronger than the enemy, and looks it" % k)
		for young: String in [D.stats(k).get("passive", {}).get("spawn", {}).get("kind", "")] + D.spells(D.stats(k)).map(func(s: Dictionary) -> String: return s.get("sows", "")):
			expect(young == "" or not R.is_zombie(young), "and whom it calls is ours too (%s)" % young)
	var all := a_run("night_agent")
	var got := {}
	for i in all.goal() - 1:
		var foe := all.ahead()
		all.settle(1, foe)
		expect(all.gifts.size() == all.who.steals and all.gifts.all(func(g: Dictionary) -> bool: return g.price == 0 and g.kind == all.gifts[0].kind and g.kind in R.spoils(foe)), "after round %d he has some of one kind out of it (%s)" % [i + 1, all.gifts])
		got[all.gifts[0].kind] = true
		if i == 0:
			for k in all.who.steals:
				all.buy(R.SHOP, 5)
			expect(all.houses[5].level == 2 and all.houses[5].paid == 0 and Rounds.fair(JSON.parse_string(JSON.stringify(all.town()))), "three that are placed together make a level 2, and his town can be saved")
	var before := a_run("night_agent")
	before.settle(-1, before.ahead())
	expect(before.gifts.is_empty(), "nothing for a lost fight")
	# He fights with what he has stolen against an army of each land and a town of Versus; it stands on his side and goes the right way.
	var orcs := ["stolen_grunt", "stolen_spear", "stolen_boar", "stolen_shaman", "stolen_drum"]
	for f: Array in [[3, orcs], [8, ["stolen_zombie", "stolen_slinger", "stolen_bloater", "stolen_ghoul", "stolen_brute", "stolen_hurler"]], [13, ["stolen_drake", "stolen_wyvern", "stolen_horn"]], [0, orcs]]:
		var foe := Zombies.army(f[0], 0) if f[0] > 0 else Bot.town_of(6, 3)
		var list: Array = f[1]
		var houses: Array = []
		for i in list.size():
			houses.append({"plot": i, "kind": list[i], "makes": list[i], "level": 2, "parts": 1})
		var town := {"v": R.VERSION, "id": "1-1", "run": 1, "who": "night_agent", "pack": "humans", "round": 5, "wins": 0, "losses": 0, "tier": 3, "hero": false, "houses": houses}
		expect(Rounds.fair(town), "a town of what he stole is fair (%s)" % [list])
		var c := Clash.new()
		c.open(town, foe, 1)
		var mine: Clash.ClashSide = c.sides[0]
		var began := {}
		for u: Dictionary in mine.units:
			began[u.kind] = began.get(u.kind, 0) + 1
			expect(absf(u.max_hp - R.even(D.stats(u.kind).hp * R.LEVEL_MULT)) < 0.01 and u.pos.x < c.sides[1].units[0].pos.x, "%s has its own health, on our side" % u.kind)
		expect(list.all(func(k: String) -> bool: return began.get(k, 0) == 3 * R.HOUSES[k].units), "as many as a house of a player sends (%s)" % [began])
		var x: float = mine.units[0].pos.x
		var came := {}
		for t in 16 * D.TICK_HZ:
			c.step()
			if t == D.TICK_HZ * 2:
				expect(mine.units.is_empty() or mine.units[0].pos.x > x, "they march to the middle")
			for u: Dictionary in mine.units:
				came[u.kind] = true
		var hurt: bool = c.sides[1].units.reduce(func(sum: float, u: Dictionary) -> float: return sum + u.hp, 0.0) < c.sides[1].whole
		expect(hurt and came.keys().all(func(k: String) -> bool: return k in list or k == "stolen_grunt" or k == "stolen_zombie"), "they fight, and whom they call is theirs (%s)" % [came.keys()])


## No army is a player's town, and none of them is met in the other mode.
func check_apart() -> void:
	for stage in range(1, 16):
		for i: int in Zombies.armies(stage).size():
			expect(not Rounds.fair(Zombies.army(stage, i)), "an army of zombies is no town that somebody could have bought")
	var r := Rounds.new()
	r.start("marshal", 3)
	expect(r.pick_foe([Zombies.army(1, 0)]).is_empty() and r.ahead().is_empty() and r.lives() == R.LIVES and r.stage() == r.round and r.verdict(0) == 0, "against other players all is as it was")
	expect(not Towns.all().any(func(t: Dictionary) -> bool: return t.houses.any(func(h: Dictionary) -> bool: return R.is_zombie(h.kind))), "no town that ships has a zombie")


## The same fight every time, and each side can win one.
func check_fight() -> void:
	var r := a_run("marshal", 9)
	Bot.new(9).build(r)
	var ends: Array = []
	for i in 2:
		var c := Clash.new()
		c.open(r.town(), r.ahead(), 4)
		ends.append([c.finish(), c.tick, c.print_of()])
	expect(ends[0] == ends[1], "a fight goes the same way twice")
	expect(ends[0][0] == 1, "a scripted player beats the first army")
	var c := Clash.new()
	c.open(r.town(), Zombies.army(9, 0), 4)
	expect(c.finish() == -1, "but not the ninth, with a town of round 1")


## Giants reach over plain zombies and step over them, and one goes round another who stands: nobody of his own keeps one from the enemy.
func check_giants() -> void:
	for k: String in ["zombie_brute", "zombie_hulk", "zombie_gravemaw"]:
		expect(D.stats(k).range >= D.stats("zombie").range + 1.5, "%s reaches well over a plain zombie" % k)
	for k: String in ["zombie_hulk", "zombie_gravemaw"]:
		for before: String in ["zombie", "zombie_hulk"]:
			var ours := a_run().town()
			ours.houses = [{"plot": 4, "kind": "guard", "makes": "guard", "level": 1}, {"plot": 5, "kind": "guard", "makes": "guard", "level": 1}]
			var theirs := Zombies.army(1, 0)
			theirs.houses = [{"plot": 7, "kind": before, "makes": before, "level": 1, "n": 20 if before == "zombie" else 1}, {"plot": 4, "kind": k, "makes": k, "level": 1, "n": 1}]
			var c := Clash.new()
			c.open(ours, theirs, 3)
			for s: RefCounted in c.sides:
				for u: Dictionary in s.units:
					u.max_hp = 1e7
					u.hp = 1e7
			var giant: int = c.sides[1].units.filter(func(u: Dictionary) -> bool: return u.kind == k)[-1].id
			var met := -1
			var struck := -1
			while c.tick < 40 * D.TICK_HZ and struck < 0:
				c.step()
				for e: Dictionary in c.sides[1].events:
					if e.type == "strike":
						if met < 0:
							met = c.tick
						if e.id == giant:
							struck = c.tick
				for s: RefCounted in c.sides:
					s.events.clear()
			expect(struck >= 0 and struck - met < 6 * D.TICK_HZ, "%s strikes soon though %s stands before him (%.1f s after the first blow)" % [k, before, (struck - met) / float(D.TICK_HZ)])


## The boss leads: he stands before all others, and his own do not stream past him while he fights.
func check_boss() -> void:
	for at: Array in [[5, 0], [5, 1], [10, 0], [10, 1]]:
		var i: int = at[1]
		var c := Clash.new()
		c.open(a_run("marshal", 9).town().merged({"houses": range(R.COLS * R.ROWS).map(func(p: int) -> Dictionary: return {"plot": p, "kind": "guard" if p > 5 else "archer", "makes": "guard" if p > 5 else "archer", "level": 3})}, true), Zombies.army(at[0], i), 4)
		var side: RefCounted = c.sides[1]
		var boss: Dictionary = side.units.filter(func(u: Dictionary) -> bool: return R.ZOMBIES.houses.get(u.kind, {}).get("boss", false))[0]
		expect(D.stats(boss.kind).passive.get("leads", false) and side.units.all(func(u: Dictionary) -> bool: return u.id == boss.id or u.pos.x > boss.pos.x + 2.0), "army %d stands behind its boss" % i)
		expect(not side.units.any(func(u: Dictionary) -> bool: return u.kind == "zombie_hulk"), "with no Hulk to hide him")
		var blows := 0
		while c.tick < 9 * D.TICK_HZ:
			c.step()
			blows += side.events.filter(func(e: Dictionary) -> bool: return e.type == "strike" and e.id == boss.id).size()
			side.events.clear()
			if c.tick == int(2.5 * D.TICK_HZ):
				var past: int = side.units.filter(func(u: Dictionary) -> bool: return not u.air and u.pos.x < boss.pos.x - 1.0).size()
				expect(past <= 5, "nor do they pass him (%d)" % past)
		expect(blows >= 2, "and he strikes from the start (%d blows)" % blows)


## A fight of one unit of ours against one of theirs, who both live long, at arm's length or `far`.
func pair(ours: String, theirs: String, far := 1.5) -> Array:
	var town := a_run().town()
	town.houses = [{"plot": 5, "kind": ours, "makes": ours, "level": 1}]
	var foes := Zombies.army(1, 0)
	foes.houses = [{"plot": 7, "kind": theirs, "makes": theirs, "level": 1, "n": 1}]
	var c := Clash.new()
	c.open(town, foes, 3)
	var u: Dictionary = c.sides[0].units[0]
	var z: Dictionary = c.sides[1].units[0]
	for x: Dictionary in c.sides[0].units + c.sides[1].units:
		x.max_hp = 1e6
		x.hp = 1e6
	for x: Dictionary in c.sides[0].units:
		x.pos = Vector2(4, 4)
	u.pos = Vector2(20, 13)
	z.pos = Vector2(20 + far, 13)
	for s: RefCounted in c.sides:
		s.marching = false
	c._watch()
	return [c, u, z]


## What the enemies of the lands do, each by itself.
func check_factions() -> void:
	# A door takes most of a shot from the front, nothing from behind, and nothing of a blow or of splash.
	var f := pair("archer", "tomb_guard", 5.0)
	var c: Clash = f[0]
	var door: Dictionary = D.stats("tomb_guard").passive.door
	var hits := {}
	for from: float in [-5.0, 5.0]:
		f[2].face = PI
		f[2].hp = 1e6
		c.sides[0].shots = [{"kind": "archer", "pos": f[2].pos, "from": f[2].pos + Vector2(from, 0), "to": f[2].pos, "target": f[2].id, "dmg": 500.0, "splash": 0.0, "t": 1.0, "flight": 0.1, "lob": false}]
		c.sides[0]._update_shots()
		hits[from] = 1e6 - f[2].hp
	var armor: float = D.stats("tomb_guard").passive.armor
	expect(is_equal_approx(hits[-5.0], 500.0 * (1.0 - door.cut) - armor) and is_equal_approx(hits[5.0], 500.0 - armor), "a door stops shots from the front only: %s" % hits)
	f[2].hp = 1e6
	c.sides[0].shots = [{"kind": "howitzer", "pos": f[2].pos, "from": f[2].pos - Vector2(5, 0), "to": f[2].pos, "target": f[2].id, "dmg": 500.0, "splash": 1.0, "t": 1.0, "flight": 0.1, "lob": true}]
	c.sides[0]._update_shots()
	expect(is_equal_approx(1e6 - f[2].hp, 500.0 - armor), "and no splash")
	# Thrown Zombies land at the back.
	f = pair("guard", "zombie_hurler", 3.0)
	c = f[0]
	var back: float = c.sides[0].units.reduce(func(x: float, u: Dictionary) -> float: return minf(x, u.pos.x), INF)
	for u: Dictionary in c.sides[0].units:
		if u.id != f[1].id:
			u.pos = Vector2(11.5, 13)
	for u: Dictionary in c.sides[0].units:
		u.max_hp = 900.0 # or a few Zombies are not worth throwing
		u.hp = 900.0
	c._watch()
	var landed := Vector2.INF
	while c.tick < 10 * D.TICK_HZ and landed == Vector2.INF:
		c.step()
		for u: Dictionary in c.sides[1].units:
			if u.has("expires"):
				landed = u.pos
	expect(back < 20.0 and landed.x < 17.0, "a Thrower throws over the front (%s)" % landed)
	# A Curser turns the strongest, and he comes back.
	f = pair("rhino", "ice_lampling", 4.0)
	c = f[0]
	var many: int = c.sides[0].units.size()
	var turned := 0
	for i in 12 * D.TICK_HZ:
		c.step()
		turned += int(c.sides[1].units.any(func(u: Dictionary) -> bool: return u.kind == "rhino"))
		if turned > 0 and c.sides[0].units.size() == many:
			break
	expect(turned > 3 * D.TICK_HZ and c.sides[0].units.size() == many, "a Curser has one of ours for a while, and then he is ours again (%d ticks)" % turned)
	# A Poisoner's poison, a scream, a Nest and a Totem.
	f = pair("guard", "tomb_cobra", 4.0)
	for i in 4 * D.TICK_HZ:
		f[0].step()
	expect(f[0].sides[0].units.any(func(u: Dictionary) -> bool: return u.get("venom", 0.0) > 0.0), "a Poisoner poisons")
	f = pair("guard", "dragon_wyvern", 1.0)
	var fled := false
	for i in 8 * D.TICK_HZ:
		f[0].step()
		fled = fled or f[0].sides[1].shades.values().any(func(b: Dictionary) -> bool: return b.get("fear", 0.0) > 0.0)
	expect(fled, "a scream makes units flee")
	f = pair("guard", "dragon_nest", 3.0)
	for i in 6 * D.TICK_HZ:
		f[0].step()
	var sent: int = f[0].sides[1].units.filter(func(u: Dictionary) -> bool: return u.kind == "dragon_whelp").size()
	expect(sent > 0 and sent <= 2 * D.stats("dragon_nest").passive.spawn.n and f[2].pos == Vector2(23, 13), "a Nest stands still and sends Whelps (%d, %s)" % [sent, f[2].pos])
	f[2].hp = 1.0
	for i in 6 * D.TICK_HZ:
		f[0].step()
	expect(not f[0].sides[1].units.has(f[2]), "until it is destroyed")
	f = pair("guard", "ice_lantern", 3.0)
	f[0].step()
	expect(is_equal_approx(f[2].aura_cut, D.stats("ice_lantern").passive.aura.cut), "a Totem protects who is near it")


	# A Worm comes up behind, a Siren sings to sleep, a Jellyfish stuns, a Shaman heals and a War Drum calls Grunts.
	var seen := func(kind: String, against: String, far: float, seconds: float, what: Callable) -> bool:
		var g := pair(against, kind, far)
		for i in int(seconds * D.TICK_HZ):
			g[0].step()
			if what.call(g[0], g[2]):
				return true
		return false
	var ours := func(key: String) -> Callable: return func(m: Clash, _z: Dictionary) -> bool: return m.sides[1].shades.values().any(func(b: Dictionary) -> bool: return b.get(key, 0.0) > 0.0)
	expect(seen.call("sea_jelly", "guard", 1.0, 20.0, ours.call("stun")), "a Jellyfish stuns")
	expect(seen.call("sea_siren", "guard", 5.0, 20.0, func(m: Clash, _z: Dictionary) -> bool: return m.sides[1].events.any(func(e: Dictionary) -> bool: return e.get("type", "") == "cast" and e.get("ability", "") == "lull")), "a Siren sings")
	expect(seen.call("orc_shaman", "guard", 2.0, 20.0, func(_m: Clash, z: Dictionary) -> bool:
		if z.hp == z.max_hp:
			z.hp = z.max_hp * 0.2
		return z.hp > z.max_hp * 0.2 + 30.0), "a Shaman heals")
	expect(seen.call("orc_drum", "guard", 6.0, 1.0, func(m: Clash, _z: Dictionary) -> bool: return m.sides[1].units.filter(func(u: Dictionary) -> bool: return u.kind == "orc_grunt" and u.has("expires")).size() == D.stats("orc_drum").passive.spawn.n), "a War Drum calls Grunts")


## A fight of one house of ours against two of each of theirs.
func duel_of(ours: String, theirs: Array) -> Clash:
	var town := a_run().town()
	town.houses = [{"plot": 7, "kind": ours, "makes": ours, "level": 1}]
	var foes := Zombies.army(1, 0)
	foes.houses = range(theirs.size()).map(func(i: int) -> Dictionary: return {"plot": 8 + i, "kind": theirs[i], "makes": theirs[i], "level": 1, "n": 2})
	var c := Clash.new()
	c.open(town, foes, 3)
	return c


## A smash that takes a while: seen at once, felt later.
func check_smash() -> void:
	var c := duel_of("guard", ["ice_hunter"])
	var hunter := named(c, "ice_hunter")
	var smash: Dictionary = D.stats("ice_hunter").ability
	for u: Dictionary in c.sides[0].units:
		u.pos = hunter.pos + Vector2(-2, 0)
		u.max_hp = 1e6
		u.hp = 1e6
	c._watch()
	c.sides[1]._use(hunter, hunter.pos)
	var cast: Array = c.sides[1].events.filter(func(e: Dictionary) -> bool: return e.type == "cast")
	expect(cast.size() == 1 and is_equal_approx(cast[0].lands, smash.lands), "he rears up")
	var fell_at := 0
	for i in D.TICK_HZ:
		var had: Array = c.sides[1].zones.duplicate()
		c.sides[1]._update_zones()
		if fell_at == 0 and not had.is_empty() and c.sides[1].zones.is_empty():
			fell_at = i + 1
	expect(absi(fell_at - int(smash.lands * D.TICK_HZ)) <= 1, "and smashes %d ticks later" % fell_at)
	expect(c.sides[0].units.all(func(u: Dictionary) -> bool: return u.hp <= 1e6 - smash.dmg), "all round him")


## What one sees of each faction by watching it: orcs are many, zombies get up once, dragons are few and have much health.
func check_gimmicks() -> void:
	var bodies := func(id: String) -> Array: # of every army of a land: [how many, the mean health of one]
		var out: Array = []
		for r: Array in R.ZOMBIES.acts.filter(func(a: Dictionary) -> bool: return a.id == id)[0].rounds:
			for its: Dictionary in r:
				var n := 0
				var hp := 0.0
				for c: String in Zombies.PLACES:
					for w: String in its.get(c, []):
						if w != "":
							n += int(w.get_slice(" ", 1))
							hp += int(w.get_slice(" ", 1)) * D.stats(w.get_slice(" ", 0)).hp
				out.append([n, hp / n])
		return out
	expect(bodies.call("forest").slice(2).all(func(x: Array) -> bool: return x[0] >= 20), "orcs are many from the second round on: %s" % [bodies.call("forest")])
	expect(bodies.call("inferno").all(func(x: Array) -> bool: return x[0] <= 12 and x[1] >= 9000), "dragons are few and big: %s" % [bodies.call("inferno")])
	for a: Dictionary in R.ZOMBIES.acts:
		expect(a.foes.keys().all(func(k: String) -> bool: return k in ["name", "face", "color"]), "%s: no rule of a faction" % a.id)
	# Who returns gets up where he fell, after a while, with part of his health, and only once.
	var runs := func(c: Clash, seconds: float) -> void:
		for i in int(seconds * D.TICK_HZ):
			c.step()
	for kind: String in ["zombie", "zombie_brute", "zombie_ghoul", "zombie_hurler"]:
		var back: Dictionary = D.stats(kind).passive.returns
		var c := bosses([kind])
		var at: Vector2 = named(c, kind).pos
		named(c, kind).hp = 0.0
		runs.call(c, back.time - 0.3)
		expect(named(c, kind).is_empty() and c.sides[1].husks.size() == 1 and not c.over(), "%s lies there" % kind)
		at = c.sides[1].husks[0].pos
		for i in D.TICK_HZ:
			c.step()
			if not named(c, kind).is_empty():
				break
		var up := named(c, kind)
		expect(not up.is_empty() and up.pos.distance_to(at) < 1.5 and is_equal_approx(up.hp, R.even(up.max_hp * back.hp)), "%s gets up there" % kind)
		up.hp = 0.0
		runs.call(c, 0.2)
		expect(c.over() and c.result == 1 and c.sides[1].husks.is_empty(), "%s does so once" % kind)
	# Who was eaten, and who was there only for a while, does not.
	for key: String in ["eaten", "expires"]:
		var c := bosses(["zombie"])
		named(c, "zombie")[key] = 9.0
		named(c, "zombie").hp = 0.0
		runs.call(c, 0.2)
		expect(c.sides[1].husks.is_empty(), "nobody returns with %s" % key)
	for kind: String in ["zombie_bloater", "zombie_gravemaw"]:
		expect(not D.stats(kind).passive.has("returns"), "%s stays down" % kind)
	expect(Risen.over(0.0, 2.5) == 0.0 and Risen.over(1.0, 1.5) == 1.0 and Risen.over(2.5, 0.0) == 0.0, "he falls, lies and gets up")


## Nothing of a player's keeps a boss from attacking, or moves him: whoever can do such a thing to somebody tries it on every boss, and on a Brute, whom it stops.
const STOPPERS := ["rhino", "mammoth", "sporecap", "mosquito", "pack_alpha", "eagle", "titan", "gobbler", "mind_leech", "harpooner", "war_engine", "raider", "hacker", "thornblade", "kite_bloom", "snapvine", "elder_bloom", "drowsebell", "hush_moss", "thunderer", "ironthorn", "antlion", "stolen_boar", "stolen_wyvern"]
const STOPS := ["fear", "lift", "stasis", "lull", "hush", "jam", "leash", "abduct", "haze", "fungus"] # abilities that do nothing else, or do it beside their damage


func check_steady() -> void:
	for k: String in R.HOUSES:
		if R.is_zombie(k):
			continue
		for s: Dictionary in [D.stats(k), D.stats(k, true)]:
			var able: bool = s.get("stun", 0.0) > 0.0 or s.get("passive", {}).get("charge", {}).has("stun") or s.get("passive", {}).has("toss") or s.get("passive", {}).has("drags") or D.spells(s).any(func(a: Dictionary) -> bool: return a.has("stun") or a.name in STOPS)
			expect(not able or k in STOPPERS, "%s stops others, so it has to be tried on bosses" % k)
	var all: Array = R.ZOMBIES.houses.keys().filter(func(k: String) -> bool: return R.ZOMBIES.houses[k].get("boss", false))
	expect(all.size() >= 8, "all bosses are tried")
	for who: String in STOPPERS:
		expect(_stopped(who, "zombie_brute") != "", "%s does stop a Brute" % who)
		for boss: String in all:
			var by := _stopped(who, boss)
			expect(by == "", "%s does not stop %s (%s)" % [who, boss, by])
			expect("Cannot be stunned or frozen." in Texts.says({}, boss), "%s says so" % boss)


## What of `who` stops or moves one of these, "" if nothing does.
func _stopped(who: String, whom: String) -> String:
	var town := a_run().town()
	town.houses = [{"plot": 7, "kind": who, "makes": who, "level": 1}]
	var foes := Zombies.army(1, 0)
	foes.houses = [{"plot": 7, "kind": whom, "makes": whom, "level": 1, "n": 1 if whom != "zombie_brute" else 3}, {"plot": 1, "kind": "zombie", "makes": "zombie", "level": 1, "n": 1}]
	var c := Clash.new()
	c.open(town, foes, 3)
	var ours: RefCounted = c.sides[0]
	for s: RefCounted in c.sides:
		s.marching = false
		for x: Dictionary in s.units:
			x.max_hp = 1e7
			x.hp = 1e7
			x.pos = Vector2(14.0 if s == ours else 17.0, 12.0 + s.units.find(x) * 0.6)
	for i in 7 * D.TICK_HZ:
		if i % 20 == 10:
			for u: Dictionary in ours.units:
				u.energy = 200.0
				u.ab = 0.0
				if u.has("waits"):
					u.waits.fill(0.0)
				for b: Dictionary in ours.bugs:
					if b.kind == whom:
						var l := D.spells(ours.ustats(u))
						if not l.is_empty():
							ours._use(u, b.pos, (i / 20) % l.size())
						break
		ours.events.clear()
		c.step()
		if c.sides[1].taken.any(func(x: Dictionary) -> bool: return x.kind == whom):
			return "led astray"
		for e: Dictionary in ours.events:
			if e.type == "fling" and e.kind == whom:
				return "thrown"
		for b: Dictionary in ours.shades.values():
			if b.kind != whom:
				continue
			for key: String in ["stun", "stasis", "lift", "pin", "fear", "doze", "jam", "blind"]:
				if b.get(key, 0.0) > 0.0:
					return key
			if b.get("hush", -1) >= c.tick:
				return "hush"
			if b.get("hauled", -1) >= c.tick:
				return "dragged"
	return ""


## An army of bosses alone against a guard, with nobody able to hurt anybody but this test.
func bosses(kinds: Array) -> Clash:
	var f := pair("guard", "zombie", 6.0)
	var c := Clash.new()
	var foes := Zombies.army(1, 0)
	foes.houses = range(kinds.size()).map(func(i: int) -> Dictionary: return {"plot": 7 - 3 * i, "kind": kinds[i], "makes": kinds[i], "level": 1, "n": 1})
	c.open(f[0].sides[0].town, foes, 3)
	for u: Dictionary in c.sides[0].units:
		u.max_hp = 1e9
		u.hp = 1e9
		u.stim = 0.0
	return c


func named(c: Clash, kind: String) -> Dictionary:
	for u: Dictionary in c.sides[1].units:
		if u.kind == kind:
			return u
	return {}


## What a dragon's rule asks to be seen is drawn (view/extras/dragons.gd).
func check_dragons() -> void:
	var needs := {"dragon_whelp": ["walk", "wind", "hit"], "dragon_drake": ["walk", "loop@0", "loop@4"], "dragon_horn": ["walk", "hit"], "dragon_wyvern": ["walk", "hit", "cast"],
		"dragon_nest": ["call", "broke"], "dragon_near": ["walk", "lift", "hit", "fall", "rise"], "dragon_far": ["walk", "wind", "hit@0", "hit@4", "fall", "rise"]}
	for k: String in needs:
		expect(Rich.art(k) == k and needs[k].all(func(a: String) -> bool: return Rich.count(k, a) > 0), "%s has all its clips" % k)
	var twin: Dictionary = D.stats("dragon_near").passive.twin
	expect(DragonLook.lying("dragon_near", 0.0, twin.time) == ["fall", 0] and DragonLook.lying("dragon_near", 4.0, 4.0)[1] == Rich.count("dragon_near", "fall") - 1 and DragonLook.lying("dragon_near", twin.time, 0.01) == ["rise", Rich.count("dragon_near", "rise") - 1], "a fallen dragon goes down, lies and gets up")


func check_bosses() -> void:
	load("res://tests/zombies_wrath.gd").all(self)
	var run_on := func(c: Clash, seconds: float) -> void:
		for i in int(seconds * D.TICK_HZ):
			c.step()
	# Twins get each other up, until both lie there.
	var c := bosses(["dragon_near", "dragon_far"])
	var twin: Dictionary = D.stats("dragon_near").passive.twin
	named(c, "dragon_near").hp = 0.0
	run_on.call(c, twin.time - 0.5)
	expect(named(c, "dragon_near").is_empty() and c.sides[1].husks.size() == 1 and not c.over(), "a fallen twin lies there")
	run_on.call(c, 1.0)
	var up := named(c, "dragon_near")
	expect(not up.is_empty() and up.hp <= up.max_hp * twin.hp and up.hp > up.max_hp * twin.hp * 0.8, "and gets up again")
	up.hp = 0.0
	run_on.call(c, 1.0)
	expect(not named(c, "dragon_far").is_empty(), "as often as it takes")
	named(c, "dragon_far").hp = 0.0
	run_on.call(c, 0.2)
	expect(c.over() and c.result == 1 and c.sides[1].husks.is_empty(), "unless both have fallen")
	# Of one with parts nobody knows while a part lives.
	for one: String in ["tomb_scorpion"]:
		c = bosses([one])
		var body := named(c, one)
		var parts: Array = c.sides[1].units.filter(func(u: Dictionary) -> bool: return u.has("limb"))
		expect(parts.size() == D.stats(one).passive.parts.size() and c.sides[1].sealed(body), "it comes with its parts")
		run_on.call(c, 5.0)
		expect(parts.all(func(u: Dictionary) -> bool: return u.pos.is_equal_approx(body.pos + u.limb_at)), "which hang on it as it goes")
		expect(not c.sides[0].bugs.any(func(b: Dictionary) -> bool: return b.id == body.id) and c.sides[0].near(body.pos, 6.0).all(func(b: Dictionary) -> bool: return b.id != body.id) and body.hp == body.max_hp, "nobody can aim at it or hurt it")
		expect(c.sides[0].units.all(func(u: Dictionary) -> bool: return u.target != body.id), "and nobody tries")
		for i in parts.size():
			expect(c.sides[1].sealed(body), "not while one part lives")
			parts[i].hp = 0.0
			c.step()
		c.step()
		expect(not c.sides[1].sealed(body) and c.sides[0].bugs.any(func(b: Dictionary) -> bool: return b.id == body.id), "with all of them dead it is open")
		body.hp = 0.0
		run_on.call(c, 0.2)
		expect(c.over() and c.result == 1, "and can be killed")
	# Who is like another has all of it but what he says himself.
	var like: Dictionary = D.stats("sea_puffer")
	var of: Dictionary = D.stats("zombie_bloater")
	expect(like.name == "Pufferfish" and like.hp != of.hp and like.passive.death == of.passive.death and like.passive.has("charge") and like.speed == of.speed and like.pack == "zombies", "a kind can have the rules of another")
	var hurler: Dictionary = D.stats("zombie_hurler")
	expect(hurler.hp == D.stats("zombie_hulk").hp and Rich.art("zombie_hurler") == Rich.art("zombie_hulk") and Flair.LOOK.has("zombie_hurler"), "with his sheets and his effects until it has its own")
	# Forms follow each other, and the bar never fills up again.
	c = bosses(["sea_hermit"])
	var last: float = c.sides[1].share()
	expect(is_equal_approx(last, 1.0), "all his forms count from the start")
	for kind: String in ["sea_hermit", "sea_hermit_bare"]:
		var u := named(c, kind)
		expect(not u.is_empty() and is_equal_approx(u.hp, u.max_hp), "%s stands there" % kind)
		if u.is_empty():
			break
		u.hp = 0.0
		c.step()
		expect(c.sides[1].share() < last, "with less left than before")
		last = c.sides[1].share()
		expect(c.over() == (kind == "sea_hermit_bare"), "it is over with the last form only")
		if not c.over():
			run_on.call(c, 1.6)
	# Nobody eats, turns or revives a boss.
	for k: String in R.ZOMBIES.houses:
		if R.ZOMBIES.houses[k].get("boss", false) or D.stats(k).get("passive", {}).get("part", false):
			expect(D.stats(k).passive.get("unbowed", false), "%s is unbowed" % k)
	c = bosses(["zombie_alpha", "zombie_caller"])
	var alpha := named(c, "zombie_alpha")
	alpha.hp = 1.0
	c._watch()
	var eater: Dictionary = c.sides[0].units[0]
	eater.pos = alpha.pos
	expect(not c.sides[0].can_take(eater, {"name": "devour", "giant": 0.5, "reach": 9.0}, c.sides[0].shades[alpha.id]) and not c.sides[0].can_take(eater, {"name": "leash", "reach": 9.0}, c.sides[0].shades[alpha.id]), "a boss is neither eaten nor turned")
	alpha.hp = 0.0
	run_on.call(c, 1.0)
	expect(named(c, "zombie_alpha").is_empty(), "and no Gravecaller gets him up")


# --- through the screens ---

func frames(n: int) -> void:
	for i in n:
		await process_frame


func click_at(at: Vector2) -> void:
	var to := root.get_final_transform()
	for press in [true, false]:
		var move := InputEventMouseMotion.new()
		move.position = to * at
		root.push_input(move)
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = press
		e.position = to * at
		root.push_input(e)
	await frames(2)


func tap_action(screen: Node, action: String) -> void:
	for h: Array in screen._hits:
		if h[1] == action:
			await click_at(h[0].get_center())
			return
	expect(false, "there is a button for %s" % action)


## Ends the fight for one side, by the scripts: the library would play on by its own numbers.
func finish(v: Node, ours: bool) -> void:
	if v.duel.get("core") != null:
		v.duel._hand_over("a test")
	for i in 60 * D.TICK_HZ:
		if v.duel.over():
			break
		var side: RefCounted = v.duel.sides[int(ours)]
		for u: Dictionary in side.units + side.husks:
			u["hp" if u.has("hp") else "t"] = 0.0
		v._advance()
	v._ending = v.ENDS
	await frames(3)


## Every zombie as he is and as he is drawn at one moment: his body, his place, the way he looks, his feet and his middle.
func stand_of(v: Node) -> Array:
	var out: Array = []
	var now: float = v._time
	v._time = 5.0
	v._hold_still(true)
	v._as_rival(func() -> void:
		for u: Dictionary in v.m.units:
			out.append([u.id, u.kind, u.plot, u.pos, u.face, u.hp, v.stands(u), v._unit_drawn(u), v.middle(u)]))
	v._hold_still(false)
	v._time = now
	return out


func press(at: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = root.get_final_transform() * at
	root.push_input(e)


func move_to(at: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = root.get_final_transform() * at
	root.push_input(e)


## Whatever one does in the shop, not a zombie stirs, neither while it is done nor after.
func check_still() -> void:
	var v: Node = load("res://view/rounds_view.gd").new()
	v.picked = "architect"
	v.mode_of_run = "zombies"
	v.run_seed = 3
	root.add_child(v)
	await frames(3)
	var at := [0, 0]
	var through := ["forest", "autumn", "snow"] # where there are some who hide
	for stage in range(1, 16):
		for i: int in Zombies.armies(stage, through).size():
			var its: Array = Zombies.army(stage, i, through).houses
			if at[0] == 0 and its.size() >= 6 and its.any(func(h: Dictionary) -> bool: return h.kind == "ice_picker"):
				at = [stage, i]
	v.run.acts = through
	v.run.wins = at[0] - 1
	v.run.round = at[0]
	v.run.picks[at[0] - 1] = at[1]
	v.run.houses.clear()
	for p: int in [0, 1, 2, 3, 4, 5, 6, 8]:
		v.run.houses[p] = {"kind": "guard" if p != 4 else "medic", "makes": "guard" if p != 4 else "medic", "level": 1, "parts": 1, "paid": 3, "grown": 0, "honed": 0}
	v.restart()
	await frames(10)
	var bodies: Array = v.m.rival.units.duplicate()
	var before := stand_of(v)
	var plots := {}
	for u: Dictionary in bodies:
		plots[u.plot] = true
	expect(plots.size() >= 6 and bodies.any(func(u: Dictionary) -> bool: return u.kind == "ice_picker"), "an army on many plots, with some who hide")
	var stirred := [0]
	var watch := func(n: int) -> void:
		for i in n:
			await frames(1)
			stirred[0] += int(stand_of(v) != before)
	var ours := func() -> Array: return v.m.units.map(func(u: Dictionary) -> Array: return [u.id, u.pos])
	var still := func(what: String) -> void:
		var same: Array = v.m.rival.units
		expect(stirred[0] == 0 and same.size() == bodies.size() and range(same.size()).all(func(i: int) -> bool: return is_same(same[i], bodies[i])), "no zombie stirs when one %s (%d frames)" % [what, stirred[0]])
		stirred[0] = 0
	var drag := func(from: Vector2, to: Vector2) -> void:
		move_to(from)
		await watch.call(1)
		press(from, true)
		for i in 6:
			move_to(from.lerp(to, (i + 1) / 6.0))
			await watch.call(2)
		press(to, false)
		await watch.call(12)
	var plot := func(i: int) -> Vector2: return v.plot_rect(i).get_center()
	# A house with a level and one of another kind change places, and two alike merge.
	await drag.call(plot.call(0), plot.call(4))
	expect(v.run.houses[0].kind == "medic" and v.run.houses[4].kind == "guard", "two houses changed places")
	still.call("swaps two houses")
	await drag.call(plot.call(5), plot.call(7))
	expect(v.run.houses.has(7) and not v.run.houses.has(5), "one was moved")
	still.call("moves a house")
	var many: int = v.run.houses.size()
	await drag.call(plot.call(1), plot.call(2))
	expect(v.run.houses.size() == many - 1, "two merged")
	still.call("merges")
	v.run.copper = 30
	var slot: int = range(v.run.shop.size()).filter(func(i: int) -> bool: return not v.run.shop[i].is_empty())[0]
	many = v.run.houses.size()
	v._put_down({"slot": slot}, 1)
	await watch.call(12)
	expect(v.run.houses.has(1) and v.run.houses.size() == many + 1, "one was bought")
	still.call("buys")
	await drag.call(plot.call(8), v.hud.pad_rect().get_center())
	expect(v.run.houses.size() == many, "one was sold")
	still.call("sells")
	await tap_action(v, "r_reroll")
	await watch.call(8)
	still.call("rerolls")
	v.hud.scroll(1.0)
	await watch.call(8)
	still.call("scrolls the shop")
	await click_at(plot.call(3))
	await watch.call(6)
	v._take([])
	await click_at(v.hud_at_tile(bodies[-1].pos))
	await watch.call(6)
	still.call("selects a house or a zombie")
	expect(ours.call().size() > 0, "with ours there")
	before = stand_of(v)
	await tap_action(v, "r_ready")
	expect(v.phase == "fight" and v.duel.tick == 0 and stand_of(v) == before, "and so they stand when the fight begins, under the same ids")
	v.queue_free()
	await frames(2)


func check_view() -> void:
	var app: Node = load("res://scenes/app.tscn").instantiate()
	root.add_child(app)
	await frames(3)
	expect(app.screen._hits.map(func(h: Array) -> String: return h[1]) == ["start", "versus", "settings", "quit"], "the title page has both modes")
	await tap_action(app.screen, "versus")
	await frames(3)
	expect(app.current == "rounds_brief" and app.screen.mode == "versus", "Versus opens the heroes for a run against other players")
	await tap_action(app.screen, "back")
	await frames(3)
	await tap_action(app.screen, "start")
	await frames(3)
	expect(app.current == "rounds_brief" and app.screen.mode == "zombies", "and Start those for a run against zombies")
	await tap_action(app.screen, "pick:stoker")
	await tap_action(app.screen, "start")
	await frames(3)
	var v: Node = app.screen
	expect(app.current == "rounds" and v.run is Zombies and v.run.who.key == "stoker", "a run against zombies, with the hero that was picked")
	var town: Dictionary = v.run.ahead()
	var many: int = town.houses.reduce(func(n: int, h: Dictionary) -> int: return n + h.n, 0)
	var theirs: Array = v.m.rival.units
	expect(theirs.size() == many and v.foes().size() == many, "all of the first army stand there while one shops")
	expect(theirs.all(func(u: Dictionary) -> bool: return v.screen.has_point(v.hud_at_tile(u.pos))), "and all of them are on the screen")
	expect(range(R.plots(v.run.who)).all(func(i: int) -> bool: return v.screen.encloses(v.plot_rect(i)) and not v.plot_rect(i).intersects(v.hud.shop_rect()) and not v.plot_rect(i).intersects(v.hud.pad_rect())), "and so are all of our plots, clear of the shop and of the place to sell")
	expect(not v._hits.any(func(h: Array) -> bool: return h[1].begins_with("ahead")), "with no list of them on the screen")
	v._take([])
	var one: Dictionary = theirs[0]
	await click_at(v.hud_at_tile(one.pos))
	expect(v.foes().any(func(b: Dictionary) -> bool: return b.id == v.watched and b.kind == one.kind), "and so does one on somebody of them")
	expect(v.says(one.kind) == Texts.says({}, one.kind), "with a plain line")
	var side: RefCounted = v.m.rival
	# The back column of whoever digs (Old Mole, who is shelved) stays at home until the fight.
	R.COMMANDERS.mole = R.commanders("res://data/rounds/shelved.json").mole
	v.run.who = R.COMMANDERS.mole
	v.run.houses.clear()
	for p: int in [0, 1, 4, 5, 8, 9]:
		v.run.houses[p] = {"kind": "bear", "makes": "bear", "level": 3, "parts": 1, "paid": 3, "grown": 0, "honed": 0}
	v.rebuild()
	expect(is_same(v.m.rival, side) and v.m.rival.units.all(func(u: Dictionary) -> bool: return v.m.shades.has(u.id)), "the army stays as it is when the town changes")
	expect(not v.m.units.is_empty() and v.m.units.all(func(u: Dictionary) -> bool: return u.pos.x < v.m.size.x / 2.0), "with ours at home")
	v.run.who = R.COMMANDERS.stoker
	v.rebuild()
	R.COMMANDERS.erase("mole")
	await tap_action(v, "r_ready")
	expect(v.phase == "fight" and v.foe == town, "who was seen is who is fought")
	expect(v.m.rival.units.size() == many and range(many).all(func(i: int) -> bool: return v.m.rival.units[i].kind == side.units[i].kind and v.m.rival.units[i].pos == side.units[i].pos), "as they stood")
	expect(not FileAccess.file_exists(Towns.path), "and the town is kept for nobody")
	await finish(v, false)
	expect(v.phase == "result" and v.outcome == -1 and v.run.losses == 1, "a lost fight costs a life")
	await tap_action(v, "r_next")
	await frames(3)
	expect(v.phase == "build" and v.run.ahead() == town and v.m.rival.units.size() == many and v.run.stage() == 1, "and the same army waits")
	await tap_action(v, "r_ready")
	await finish(v, true)
	expect(v.outcome == 1 and v.run.wins == 1, "a win")
	await tap_action(v, "r_next")
	await frames(3)
	expect(v.run.stage() == 2 and v.m.rival.town.id == v.run.ahead().id and v.m.rival.town.round == 2, "brings the next one")
	expect(v.arena == v.run.act().arena, "on the land it began on")
	v.run.acts = ["desert", "autumn", "snow"]
	for won: int in [1, 4]:
		v.run.wins = won
		v.restart()
		await frames(2)
		expect(v.arena == "desert" and v.run.act().id == "desert", "the first act ends where it began")
	await tap_action(v, "r_ready")
	await finish(v, true)
	await tap_action(v, "r_next")
	await frames(3)
	expect(v.arena == "autumn" and v.run.act().id == "autumn" and Motion.now - v.act_since < 2.0, "and with its boss gone one is in the next")
	# The desert ends without a boss and without his bar. A boss's has a piece for each of his parts.
	Zombies.early = true
	var last: Array = R.ZOMBIES.acts.filter(func(a: Dictionary) -> bool: return a.id == "desert")[0].rounds
	var guards: Array = last[4]
	v.run.acts = ["desert", "ocean", "snow"]
	v.run.wins = 4
	v.restart()
	await frames(2)
	await tap_action(v, "r_ready")
	expect(v.bosses().is_empty(), "a bar only where there is a boss")
	last[4] = [{"name": "The Scorpion", "front": ["", "tomb_scorpion 1", "", ""]}]
	v.run.picks[4] = 0
	v.phase = "build"
	v.restart()
	await frames(2)
	await tap_action(v, "r_ready")
	last[4] = guards
	var pieces: Array = v.bosses()[0].segs
	expect(v.bosses().size() == 1 and pieces.size() == 4 and pieces.all(func(p: Array) -> bool: return is_equal_approx(p[0], p[1])), "a piece for the body, both claws and the tail, all full (%s)" % [pieces])
	Zombies.early = false
	v.run.acts = ["desert", "autumn", "snow"]
	v.run.wins = 14
	v.restart()
	await frames(2)
	await tap_action(v, "r_ready")
	await finish(v, true)
	await tap_action(v, "r_next")
	await frames(3)
	var on: Array = v._hits.map(func(h: Array) -> String: return h[1])
	expect(v.phase == "end" and v.run.won() and "restart" in on and "r_next" in on and not "r_on" in on, "the last boss ends the run")
	expect(Best.of(v.best_key()) == 15 and Best.of(Best.pair(v.run.who)) == 0, "and is written down apart from the other mode")
	await tap_action(v, "restart")
	await frames(3)
	v = app.screen
	expect(app.current == "rounds" and v.run is Zombies and v.run.who.key == "stoker" and v.run.wins == 0, "Play again begins another of the same")
	v.run.houses[8] = {"kind": "bear", "makes": "bear", "level": 1, "parts": 1, "paid": 3, "grown": 0, "honed": 0}
	v.run.losses = 2
	v.rebuild()
	await tap_action(v, "r_ready")
	await finish(v, false)
	await tap_action(v, "r_next")
	await frames(3)
	expect(v.phase == "end" and not v.run.won(), "the third loss ends it too")
	await tap_action(v, "r_next")
	await frames(3)
	expect(app.current != "rounds" and app.screen.picked == "stoker", "and Leave goes back to the heroes")
	expect(not FileAccess.file_exists(Towns.path), "still with no town kept")
	app.queue_free()
	await frames(2)
