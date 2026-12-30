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
		check_desert()
		check_bosses()
	if part in ["", "view"]:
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
	var all: Array = [] # [its number, those it is among, armies, name]
	for a: Dictionary in R.ZOMBIES.acts:
		expect(a.rounds.size() == Zombies.LONG and (a.place == 0 or a.arena in Arena.ALL and a.name != ""), "%s has five rounds and a land" % a.id)
		for i in Zombies.LONG:
			expect(a.rounds[i] is Array or a.rounds[i] in ids and a.rounds[i] != a.id and R.ZOMBIES.acts[ids.find(a.rounds[i])].rounds[i] is Array, "%s has armies of its own or those of another" % a.id)
			var of := [a.id, a.id, a.id]
			var n := maxi(int(a.place) - 1, 0) * Zombies.LONG + i + 1
			if a.rounds[i] is Array:
				all.append([n, of, Zombies.armies(n, of), "%s, round %d" % [a.id, i + 1]])
			else:
				expect(is_same(Zombies.armies(n, of), R.ZOMBIES.acts[ids.find(a.rounds[i])].rounds[i]), "%s shares round %d" % [a.id, i + 1])
	var lands := func(place: int) -> Array: return R.ZOMBIES.acts.filter(func(a: Dictionary) -> bool: return int(a.place) == place).map(func(a: Dictionary) -> String: return a.id)
	expect(lands.call(1) == ["forest", "desert"] and lands.call(2) == ["ocean", "autumn"] and lands.call(3) == ["snow", "inferno"], "the lands of the three acts")
	expect(Zombies.how_many() == 3 and a_run().goal() == 15, "three acts of five")
	var used := {}
	for r: Array in all:
		var stage: int = r[0]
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
		for i: int in r[2].size():
			expect(boss.call(Zombies.army(r[0], i, r[1])) == (r[0] % Zombies.LONG == 0), "a boss comes at the end of every act, and only there (%s)" % r[3])


func check_units() -> void:
	for k: String in R.ZOMBIES.houses:
		expect(D.UNITS.has(k) and D.UNITS[k].pack == "zombies", "%s is a unit of the pack of zombies" % k)
		expect(not R.SHARED.has(k) and R.PACKS.values().all(func(p: Dictionary) -> bool: return not p.pool.has(k)) and not k in D.basics() and not k in D.base_kinds(), "nobody can buy %s" % k)
		expect(Rich.has(k), "%s has a picture" % k)
		var said: String = Texts.says({}, k)
		expect(not range(10).any(func(n: int) -> bool: return str(n) in said) and said.length() <= 80, "%s is told in a plain line: %s" % [k, said])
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
	var some := func(place: int) -> Array: return R.ZOMBIES.acts.filter(func(x: Dictionary) -> bool: return int(x.place) == place)
	expect(ways.size() == some.call(1).size() * some.call(2).size() * some.call(3).size(), "every way through the lands comes to somebody (%s)" % [ways.keys()])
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


## Night Agent's rule asks nothing of the enemy, so it is the same here.
func check_loot() -> void:
	var r := a_run("night_agent")
	var twin := Rounds.new()
	twin.start("night_agent", 5)
	for i in R.WINS - 1:
		r.settle(1, r.ahead())
		twin.settle(1, {})
		expect(r.gifts.size() == r.who.steals and r.gifts == twin.gifts and r.gifts.all(func(g: Dictionary) -> bool: return g.price == 0 and not R.is_zombie(g.kind)), "Night Agent steals here as he does in Versus, and never a zombie (%s)" % [r.gifts])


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
			ours.houses = [{"plot": 5, "kind": "guard", "makes": "guard", "level": 1}, {"plot": 6, "kind": "guard", "makes": "guard", "level": 1}]
			var theirs := Zombies.army(1, 0)
			theirs.houses = [{"plot": 9, "kind": before, "makes": before, "level": 1, "n": 20 if before == "zombie" else 1}, {"plot": 5, "kind": k, "makes": k, "level": 1, "n": 1}]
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
	for at: Array in [[5, 0], [5, 1], [10, 0], [10, 1], [10, 2]]:
		var i: int = at[1]
		var c := Clash.new()
		c.open(a_run("marshal", 9).town().merged({"houses": range(12).map(func(p: int) -> Dictionary: return {"plot": p, "kind": "guard" if p > 7 else "archer", "makes": "guard" if p > 7 else "archer", "level": 3})}, true), Zombies.army(at[0], i), 4)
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
	foes.houses = [{"plot": 9, "kind": theirs, "makes": theirs, "level": 1, "n": 1}]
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


## What the zombies of the desert do, each by itself.
func check_desert() -> void:
	# A door takes most of a shot from the front, nothing from behind, and nothing of a blow or of splash.
	var f := pair("archer", "act3_wall", 5.0)
	var c: Clash = f[0]
	var door: Dictionary = D.stats("act3_wall").passive.door
	var hits := {}
	for from: float in [-5.0, 5.0]:
		f[2].face = PI
		f[2].hp = 1e6
		c.sides[0].shots = [{"kind": "archer", "pos": f[2].pos, "from": f[2].pos + Vector2(from, 0), "to": f[2].pos, "target": f[2].id, "dmg": 500.0, "splash": 0.0, "t": 1.0, "flight": 0.1, "lob": false}]
		c.sides[0]._update_shots()
		hits[from] = 1e6 - f[2].hp
	var armor: float = D.stats("act3_wall").passive.armor
	expect(is_equal_approx(hits[-5.0], 500.0 * (1.0 - door.cut) - armor) and is_equal_approx(hits[5.0], 500.0 - armor), "a door stops shots from the front only: %s" % hits)
	f[2].hp = 1e6
	c.sides[0].shots = [{"kind": "howitzer", "pos": f[2].pos, "from": f[2].pos - Vector2(5, 0), "to": f[2].pos, "target": f[2].id, "dmg": 500.0, "splash": 1.0, "t": 1.0, "flight": 0.1, "lob": true}]
	c.sides[0]._update_shots()
	expect(is_equal_approx(1e6 - f[2].hp, 500.0 - armor), "and no splash")
	# Thrown Zombies land at the back.
	f = pair("guard", "act3_thrower", 3.0)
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
	f = pair("rhino", "act3_curse", 4.0)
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
	f = pair("guard", "act3_venom", 4.0)
	for i in 4 * D.TICK_HZ:
		f[0].step()
	expect(f[0].sides[0].units.any(func(u: Dictionary) -> bool: return u.get("venom", 0.0) > 0.0), "a Poisoner poisons")
	f = pair("guard", "act3_flyer", 1.0)
	var fled := false
	for i in 8 * D.TICK_HZ:
		f[0].step()
		fled = fled or f[0].sides[1].shades.values().any(func(b: Dictionary) -> bool: return b.get("fear", 0.0) > 0.0)
	expect(fled, "a scream makes units flee")
	f = pair("guard", "act3_nest", 3.0)
	for i in 6 * D.TICK_HZ:
		f[0].step()
	var sent: int = f[0].sides[1].units.filter(func(u: Dictionary) -> bool: return u.kind == "zombie").size()
	expect(sent > 0 and sent <= 2 * D.stats("act3_nest").passive.spawn.n and f[2].pos == Vector2(23, 13), "a Nest stands still and sends Zombies (%d, %s)" % [sent, f[2].pos])
	f[2].hp = 1.0
	for i in 6 * D.TICK_HZ:
		f[0].step()
	expect(not f[0].sides[1].units.has(f[2]), "until it is destroyed")
	f = pair("guard", "act3_totem", 3.0)
	f[0].step()
	expect(is_equal_approx(f[2].aura_cut, D.stats("act3_totem").passive.aura.cut), "a Totem protects who is near it")


## An army of bosses alone against a guard, with nobody able to hurt anybody but this test.
func bosses(kinds: Array) -> Clash:
	var f := pair("guard", "zombie", 6.0)
	var c := Clash.new()
	var foes := Zombies.army(1, 0)
	foes.houses = range(kinds.size()).map(func(i: int) -> Dictionary: return {"plot": 9 - 4 * i, "kind": kinds[i], "makes": kinds[i], "level": 1, "n": 1})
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


func check_bosses() -> void:
	var run_on := func(c: Clash, seconds: float) -> void:
		for i in int(seconds * D.TICK_HZ):
			c.step()
	# Twins get each other up, until both lie there.
	var c := bosses(["act3_twin_near", "act3_twin_far"])
	var twin: Dictionary = D.stats("act3_twin_near").passive.twin
	named(c, "act3_twin_near").hp = 0.0
	run_on.call(c, twin.time - 0.5)
	expect(named(c, "act3_twin_near").is_empty() and c.sides[1].husks.size() == 1 and not c.over(), "a fallen twin lies there")
	run_on.call(c, 1.0)
	var up := named(c, "act3_twin_near")
	expect(not up.is_empty() and up.hp <= up.max_hp * twin.hp and up.hp > up.max_hp * twin.hp * 0.8, "and gets up again")
	up.hp = 0.0
	run_on.call(c, 1.0)
	expect(not named(c, "act3_twin_far").is_empty(), "as often as it takes")
	named(c, "act3_twin_far").hp = 0.0
	run_on.call(c, 0.2)
	expect(c.over() and c.result == 1 and c.sides[1].husks.is_empty(), "unless both have fallen")
	# Of one with parts nobody knows while a part lives.
	for one: String in ["act3_body", "act3_shut"]:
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
	var like: Dictionary = D.stats("act3_shard")
	var of: Dictionary = D.stats("act3_part_b")
	expect(like.name == "Shard" and like.hp != of.hp and like.passive == of.passive and like.range == of.range and like.pack == "zombies", "a kind can have the rules of another")
	expect(Texts.says({}, "act3_shard") == Texts.says({}, "act3_part_b") and Rich.art("act3_shard") == Rich.art("act3_part_b") and Flair.LOOK.has("act3_shard"), "with his text, his sheets and his effects until it has its own")
	# Forms follow each other, and the bar never fills up again.
	c = bosses(["act3_form_a"])
	var last: float = c.sides[1].share()
	expect(is_equal_approx(last, 1.0), "all his forms count from the start")
	for kind: String in ["act3_form_a", "act3_form_b", "act3_form_c"]:
		var u := named(c, kind)
		expect(not u.is_empty() and is_equal_approx(u.hp, u.max_hp), "%s stands there" % kind)
		if u.is_empty():
			break
		u.hp = 0.0
		c.step()
		expect(c.sides[1].share() < last, "with less left than before")
		last = c.sides[1].share()
		expect(c.over() == (kind == "act3_form_c"), "it is over with the last form only")
		if not c.over():
			run_on.call(c, 1.6)
	# Nobody eats, turns or revives a boss.
	for k: String in R.ZOMBIES.houses:
		if R.ZOMBIES.houses[k].get("boss", false) or R.ZOMBIES.houses[k].get("later", false):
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
	for stage in range(1, 16):
		for i: int in Zombies.armies(stage).size():
			if at[0] == 0 and Zombies.army(stage, i).houses.any(func(h: Dictionary) -> bool: return h.kind == "zombie_lurker"):
				at = [stage, i]
	v.run.wins = at[0] - 1
	v.run.round = at[0]
	v.run.picks[at[0] - 1] = at[1]
	v.run.houses.clear()
	for p: int in [0, 1, 2, 3, 4, 5, 6, 7, 8, 9]:
		v.run.houses[p] = {"kind": "guard" if p != 4 else "medic", "makes": "guard" if p != 4 else "medic", "level": 1, "parts": 1, "paid": 3, "grown": 0, "honed": 0}
	v.restart()
	await frames(10)
	var bodies: Array = v.m.rival.units.duplicate()
	var before := stand_of(v)
	var plots := {}
	for u: Dictionary in bodies:
		plots[u.plot] = true
	expect(plots.size() >= 6 and bodies.any(func(u: Dictionary) -> bool: return u.kind == "zombie_lurker"), "an army on many plots, with some who hide")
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
	await drag.call(plot.call(5), plot.call(10))
	expect(v.run.houses.has(10) and not v.run.houses.has(5), "one was moved")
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
	# A boss's bar has a piece for each of his parts, and a dead one's is empty.
	v.run.acts = ["forest", "ocean", "act3"]
	v.run.wins = 14
	v.run.picks[14] = Zombies.armies(15, v.run.acts).find_custom(func(x: Dictionary) -> bool: return "act3_shut 1 3" in x.front)
	v.restart()
	await frames(2)
	await tap_action(v, "r_ready")
	var pieces: Array = v.bosses()[0].segs
	expect(v.bosses().size() == 1 and pieces.size() == 6 and pieces.all(func(p: Array) -> bool: return is_equal_approx(p[0], p[1])), "a piece for the body and each of five parts, all full (%s)" % [pieces])
	v.run.acts = ["desert", "autumn", "snow"]
	v.run.picks[14] = 0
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
