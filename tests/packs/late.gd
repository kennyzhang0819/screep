extends RefCounted
## What pays off late in a fight of rounds (sim/kit_late.gd) and the structures that go with it: who rises, huts and eggs, beacons, barricades,
## repair posts, who looks after them, and sleep. `t` is tests/rounds_check.gd, which runs this in its part `rules`.

const D := preload("res://sim/squad_defs.gd")
const R := preload("res://sim/rounds_defs.gd")
const Clash := preload("res://sim/clash.gd")
const Late := preload("res://sim/kit_late.gd")
const FOE := [[12, "guard"], [13, "guard"], [14, "guard"]]


static func run(t: SceneTree) -> void:
	_rises(t)
	_grows(t)
	_hut(t)
	_warm(t)
	_beacon(t)
	_walls(t)
	_posts(t)
	_kept(t)
	_sleep(t)
	_ends(t)
	_mega(t)


## A fight in which nobody can die but those in `mortal`, step by step. `look` gets the clash after every tick, until it says true.
static func _play(c: Clash, seconds: float, look: Callable, mortal := []) -> bool:
	for i in int(seconds * D.TICK_HZ):
		for s: RefCounted in c.sides:
			s.events.clear()
			for u: Dictionary in s.units:
				if not u.kind in mortal:
					u.hp = u.max_hp
					u.bark = u.max_bark
		c.step()
		if look.call(c):
			return true
	return false


static func _of(s: RefCounted, kind: String) -> Array:
	return s.units.filter(func(u: Dictionary) -> bool: return u.kind == kind)


static func _never(_c: Clash) -> bool:
	return false


## An Arbalest shoots faster with every step, up to its last, and hits no harder.
static func _rises(t: SceneTree) -> void:
	var r: Dictionary = D.stats("arbalest").passive.rise
	var c: Clash = t.a_clash(t.a_town("marshal", [[4, "arbalest"]]), t.a_town("marshal", FOE), 0.0)
	var s: RefCounted = c.sides[0]
	var u: Dictionary = _of(s, "arbalest")[0]
	var plain: float = s.unit_stat(u, "rate")
	var dmg: float = s.unit_stat(u, "dmg")
	var shots := [0, 0]
	_play(c, r.every - 0.1, _never)
	t.expect(u.get("risen", 0) == 0, "nothing before the first step")
	_play(c, 0.2, _never)
	t.expect(u.risen == 1 and is_equal_approx(s.unit_stat(u, "rate"), plain * (1.0 + r.step)), "then +%d%% attack speed" % roundi(r.step * 100.0))
	for k in 2: # as long at the start as at the end
		_play(c, 14.0, func(_c: Clash) -> bool:
			shots[k] += s.events.filter(func(e: Dictionary) -> bool: return e.type == "shoot" and e.id == u.id).size()
			return false)
		_play(c, r.every * Late.steps(r), _never)
	t.expect(u.risen == Late.steps(r) and is_equal_approx(s.unit_stat(u, "rate"), plain * (1.0 + r.most)), "up to +%d%%, no more" % roundi(r.most * 100.0))
	t.expect(is_equal_approx(s.unit_stat(u, "dmg"), dmg) and shots[1] >= shots[0] * 1.6 and shots[0] > 0, "so more bolts fly, none harder (%s)" % [shots])


## An Everoak gets healthier and hits harder. That is no gain by the clock, whoever is led astray stays as big, and a shell starts anew.
static func _grows(t: SceneTree) -> void:
	var r: Dictionary = D.stats("everoak").passive.rise
	for level in [1, 2, 3]:
		var c: Clash = t.a_clash(t.a_town("architect", [[4, "everoak", level]]), t.a_town("marshal", [[0, "medic"]]), 0.0)
		var s: RefCounted = c.sides[0]
		var u: Dictionary = s.units[0]
		var was := [u.max_hp, s.unit_stat(u, "dmg"), u.boon.get("dmg", 0.0) if u.has("boon") else 0.0]
		for i in roundi(r.every * D.TICK_HZ) * 3 + 1:
			s._passives()
		t.expect(u.risen == 3 and is_equal_approx(u.max_hp - was[0], 3.0 * s.evened(was[0] * r.step)) and fmod(u.max_hp, R.EVEN) == 0.0, "level %d: its health rises in steps (%s to %s)" % [level, was[0], u.max_hp])
		t.expect(is_equal_approx(s.unit_stat(u, "dmg") / was[1], (1.0 + was[2] + 3.0 * r.step) / (1.0 + was[2])), "and its damage")
		t.expect(u.hp == u.max_hp and is_equal_approx(s.army_share(), 1.0), "an army that only waits has all of itself, not more (%.3f)" % s.army_share())
	var c: Clash = t.a_clash(t.a_town("stoker", [[12, "sporecap"]]), t.a_town("stoker", [[12, "everoak"], [13, "wolf"]]), 0.0)
	var o: RefCounted = c.sides[1]
	for i in roundi(r.every * D.TICK_HZ) * 4 + 1:
		o._passives()
	var tree: Dictionary = _of(o, "everoak")[0]
	for u: Dictionary in o.units:
		u.pos = Vector2(28.0, 9.0 if u.kind == "everoak" else 20.0)
	c._watch()
	var caster: Dictionary = c.sides[0].units[0]
	caster.pos = Vector2(26, 9)
	caster.energy = 100.0
	var which: int = D.spells(D.stats("sporecap")).map(func(a: Dictionary) -> String: return a.name).find("leash")
	t.expect(c.sides[0].cast(caster.id, tree.pos, tree.id, which) and _of(c.sides[0], "everoak").size() == 1 and _of(c.sides[0], "everoak")[0].risen == 4 and is_equal_approx(_of(c.sides[0], "everoak")[0].max_hp, tree.max_hp), "one that is led astray is as big there")
	c = t.a_clash(t.a_town("stoker", [[12, "everoak"]]), t.a_town("marshal", [[0, "medic"]]), 6.0)
	c.sides[0]._hurt_squad(c.sides[0].units[0], INF)
	c.step()
	_play(c, 4.0, func(x: Clash) -> bool: return x.sides[0].husks.is_empty() and x.sides[0].units.size() == 2)
	t.expect(c.sides[0].units.any(func(u: Dictionary) -> bool: return u.has("relit") and u.get("risen", 0) < 3), "who gets up again begins anew")


## A hut lays its eggs, each with somebody in it who is known from the first, and falls in with the last.
static func _hut(t: SceneTree) -> void:
	var p: Dictionary = D.stats("brood_hive").passive.lays
	var egg: Dictionary = D.stats(p.kind).passive.egg
	var seen := {}
	for game_seed in 6:
		var c := Clash.new()
		c.open(t.a_town("mole", [[4, "brood_hive"], [5, "bear"]]), t.a_town("marshal", FOE), game_seed)
		var s: RefCounted = c.sides[0]
		var hut: Dictionary = _of(s, "brood_hive")[0]
		var at: Vector2 = hut.pos
		var told := [false]
		_play(c, p.every - 0.2, func(_c: Clash) -> bool: return _of(s, p.kind).size() > 0)
		t.expect(_of(s, p.kind).is_empty(), "nothing comes before its time")
		_play(c, 0.5, _never)
		var laid: Array = _of(s, p.kind)
		t.expect(laid.size() == 1 and laid[0].has("holds") and laid[0].has("expires") and laid[0].sown == hut.id and laid[0].pos.distance_to(hut.pos) < 3.0, "then an egg lies before it")
		if laid.is_empty():
			continue
		var who: String = egg.of.keys()[laid[0].holds]
		seen[who] = true
		var before: int = _of(s, who).size()
		_play(c, egg.time + 0.4, func(_c: Clash) -> bool:
			told[0] = told[0] or s.events.any(func(e: Dictionary) -> bool: return e.type == "hatch" and e.kind == p.kind and e.born == who)
			return false)
		var born: Array = _of(s, who).slice(before)
		t.expect(told[0] and born.size() == int(egg.of[who]) and born.all(func(u: Dictionary) -> bool: return u.has("expires") and u.sown == hut.id), "%d %s come out, for a while" % [int(egg.of[who]), who])
		t.expect(is_equal_approx(s.rank_power(born[0]), R.power(who, 1)), "as strong as those of a house")
		t.expect(hut.pos == at and s.began == s.units.filter(func(u: Dictionary) -> bool: return not u.has("expires")).size() and s.lost == 0, "the hut stays where it is, and none of them count for the army")
		var n := [0]
		_play(c, p.every * p.n + 4.0, func(_c: Clash) -> bool:
			n[0] += s.events.filter(func(e: Dictionary) -> bool: return e.type == "laid").size()
			return _of(s, "brood_hive").is_empty())
		t.expect(n[0] == int(p.n) - 1 and _of(s, "brood_hive").is_empty(), "with the last of its %d eggs it is gone (%d more)" % [int(p.n), n[0]])
	t.expect(seen.size() >= 2, "not always the same one (%s)" % [seen.keys()])
	# An egg that is broken lets nobody out, and a dead hut lays no more.
	var c: Clash = t.a_clash(t.a_town("mole", [[4, "brood_hive"], [5, "bear"]]), t.a_town("marshal", FOE), 0.0)
	var s: RefCounted = c.sides[0]
	_play(c, 12.0, func(_c: Clash) -> bool: return not _of(s, p.kind).is_empty())
	for u: Dictionary in _of(s, p.kind) + _of(s, "brood_hive"):
		s._hurt_squad(u, INF)
	c.step()
	_play(c, 12.0, _never)
	t.expect(s.units.all(func(u: Dictionary) -> bool: return u.kind == "bear") and s.zones.is_empty(), "a broken egg lets nobody out, and a dead hut lays none")


static func _warm(t: SceneTree) -> void:
	var more: float = D.stats("nurse").passive.warms.more
	var p: Dictionary = D.stats("brood_hive").passive.lays
	var when: Array = []
	for n in 3:
		var c: Clash = t.a_clash(t.a_town("mole", [[4, "brood_hive"], [5, "bear"], [8, "brood_egg"]] + [[9, "nurse"], [10, "nurse"]].slice(0, n)), t.a_town("marshal", FOE), 0.0)
		var s: RefCounted = c.sides[0]
		var at := [0.0, 0.0]
		_play(c, 20.0, func(x: Clash) -> bool:
			if at[0] == 0.0 and not _of(s, p.kind).is_empty():
				at[0] = x.tick / float(D.TICK_HZ)
			if at[1] == 0.0 and _of(s, "brood_egg").is_empty():
				at[1] = x.tick / float(D.TICK_HZ)
			return at[0] > 0.0 and at[1] > 0.0)
		when.append(at)
	t.expect(absf(when[0][0] / when[1][0] - 1.0 - more) < 0.05 and absf(when[0][1] / when[1][1] - 1.0 - more) < 0.05, "with a Nurse Bee eggs are laid and hatch sooner (%s)" % [when])
	t.expect(when[1] == when[2], "and two of her do no more")


## A beacon calls something down again and again, shows what and where, and it counts with what builders set up.
static func _beacon(t: SceneTree) -> void:
	var p: Dictionary = D.stats("drop_beacon").passive.calls
	var seen := {}
	for game_seed in 24:
		var c := Clash.new()
		c.open(t.a_town("marshal", [[4, "drop_beacon"], [12, "guard"]]), t.a_town("marshal", FOE), game_seed)
		var s: RefCounted = c.sides[0]
		var called := _play(c, p.every + 0.5, func(_c: Clash) -> bool: return s.zones.any(func(z: Dictionary) -> bool: return z.kind == "pod"))
		t.expect(called and absf(c.tick / float(D.TICK_HZ) - p.every) < 0.2 and s.turrets.is_empty(), "it calls after %d s" % roundi(p.every))
		if not called:
			continue
		var what: String = s.zones[0].holds
		_play(c, p.fall + 0.5, func(_c: Clash) -> bool: return not s.turrets.is_empty())
		t.expect(s.turrets.size() == 1 and s.turrets[0].kind == what and s.turrets[0].has("owner") and absf(s.turrets[0].life - p.life) < 0.2, "and what it said comes down (%s)" % what)
		var near: float = c.sides[1].units.map(func(u: Dictionary) -> float: return u.pos.distance_to(s.turrets[0].pos)).min()
		t.expect(near < p.of[what] + 3.0, "%s, at the front (%.1f tiles off)" % [what, near])
		seen[what] = true
	t.expect(seen.size() == p.of.size(), "any of them may be next (%s)" % [seen.keys()])
	for what: String in p.of:
		t.expect(D.TURRETS.has(what) and t.Words.TURRET.has(what) and t.Words.GUNS.has(what), "%s has its words" % what)
	# Guns and other structures have a limit each, whoever they come from.
	var most: Dictionary = R.PACKS.humans
	var c: Clash = t.a_clash(t.a_town("marshal", [[4, "drop_beacon", 3], [5, "drop_beacon", 3], [6, "drop_beacon", 3], [8, "welder", 3], [9, "barricader", 3], [10, "ambulance", 3], [12, "guard"]]), t.a_town("marshal", FOE), 0.0)
	var top := [0, 0]
	_play(c, 45.0, func(x: Clash) -> bool:
		var its: Array = x.sides[0].turrets.filter(func(g: Dictionary) -> bool: return g.has("owner") and g.life > 0.0)
		for g: Dictionary in its:
			g.hp = g.max_hp
		var guns: int = its.filter(func(g: Dictionary) -> bool: return D.TURRETS[g.kind].has("dmg") or D.TURRETS[g.kind].has("dps")).size()
		top[0] = maxi(top[0], guns)
		top[1] = maxi(top[1], its.size() - guns)
		return false)
	t.expect(top[0] <= int(most.guns) and top[1] == int(most.walls), "never more than %d guns and %d other structures (%s)" % [int(most.guns), int(most.walls), top])


## A Barricader's wall stands before the enemy, who goes for it.
static func _walls(t: SceneTree) -> void:
	var c: Clash = t.a_clash(t.a_town("marshal", [[8, "barricader"]]), t.a_town("mole", [[12, "wolf"], [13, "wolf"]]), 0.0)
	var s: RefCounted = c.sides[0]
	t.expect(_play(c, 10.0, func(_c: Clash) -> bool: return not s.turrets.is_empty()), "a Barricader sets one up")
	var wall: Dictionary = s.turrets[0]
	var drawn := [0]
	_play(c, 4.0, func(x: Clash) -> bool:
		wall.hp = wall.max_hp
		drawn[0] = maxi(drawn[0], x.sides[1].units.filter(func(u: Dictionary) -> bool: return u.target == wall.id).size())
		return false)
	t.expect(wall.kind == "barricade" and drawn[0] >= 6, "and wolves go for it (%d)" % drawn[0])
	var hurt := [false]
	_play(c, 14.0, func(_c: Clash) -> bool:
		hurt[0] = hurt[0] or wall.hp < wall.max_hp
		return not s.turrets.has(wall))
	t.expect(hurt[0] and not s.turrets.has(wall), "it can be broken, and is gone in time")
	var more := [0]
	_play(c, 30.0, func(_c: Clash) -> bool:
		more[0] += s.events.filter(func(e: Dictionary) -> bool: return e.type == "place").size()
		return false)
	t.expect(more[0] == 0, "and nobody sets up another")


static func _posts(t: SceneTree) -> void:
	var g: Dictionary = D.TURRETS.repair
	var c: Clash = t.a_clash(t.a_town("marshal", [[8, "ambulance"], [12, "guard"]]), t.a_town("marshal", FOE), 0.0)
	var s: RefCounted = c.sides[0]
	t.expect(_play(c, 14.0, func(_c: Clash) -> bool: return s.turrets.any(func(x: Dictionary) -> bool: return x.kind == "repair")), "an Ambulance sets up a repair post")
	var post: Dictionary = s.turrets[0]
	var near: Dictionary = _of(s, "guard")[0]
	var far: Dictionary = _of(s, "guard")[1]
	near.pos = post.pos + Vector2(1, 0)
	far.pos = post.pos + Vector2(g.range + 2.0, 0)
	for u: Dictionary in [near, far]:
		u.hp = 10.0
	for i in D.TICK_HZ:
		s.tick += 1
		s._update_turrets()
	t.expect(absf(near.hp - 10.0 - g.heal * post.power) < g.heal * post.power * 0.25 and far.hp == 10.0, "that heals who is near it (%.1f)" % (near.hp - 10.0))
	t.expect(R.PACKS.humans.houses.ambulance.has("might") and not Clash.ClashSide.hurts("ambulance"), "and hurts nobody")


## With a Herald structures last longer and take less damage.
static func _kept(t: SceneTree) -> void:
	var k: Dictionary = D.stats("herald").passive.upkeep
	var got: Array = []
	for n in 3:
		var c: Clash = t.a_clash(t.a_town("marshal", [[8, "barricader"]] + [[0, "herald"], [1, "herald"]].slice(0, n)), t.a_town("marshal", [[12, "watchpod"], [13, "watchpod"]]), 0.0)
		var s: RefCounted = c.sides[0]
		_play(c, 12.0, func(_c: Clash) -> bool: return not s.turrets.is_empty())
		var wall: Dictionary = s.turrets[0]
		var life: float = wall.life
		_play(c, 3.0, _never)
		var was: float = wall.hp
		s._hurt_squad(wall, 100.0)
		got.append([life - wall.life, was - wall.hp])
	t.expect(is_equal_approx(got[1][0], got[0][0] / (1.0 + k.more)) and is_equal_approx(got[1][1], got[0][1] * (1.0 - k.cut)), "a Herald keeps them up (%s)" % [got])
	t.expect(is_equal_approx(got[2][0], got[1][0]) and is_equal_approx(got[2][1], got[1][1]), "two of him no more than one")


## Whoever sleeps does nothing, nobody aims at him while others are about, and the first hit wakes him.
static func _sleep(t: SceneTree) -> void:
	var a: Dictionary = D.stats("drowsebell").ability
	var c: Clash = t.a_clash(t.a_town("architect", [[8, "drowsebell"], [12, "thornblade"]]), t.a_town("marshal", FOE), 0.0)
	var s: RefCounted = c.sides[0]
	var o: RefCounted = c.sides[1]
	var asleep := func() -> Array: return s.shades.values().filter(func(b: Dictionary) -> bool: return b.get("doze", 0.0) > 0.0)
	t.expect(_play(c, 12.0, func(_c: Clash) -> bool: return asleep.call().size() >= 2), "a Drowsebell puts several to sleep")
	var b: Dictionary = asleep.call()[0]
	t.expect(b.doze <= a.time and o._held(b.body) and o.silenced(b.body), "who can do nothing")
	var u: Dictionary = _of(s, "thornblade")[0]
	t.expect(s.danger(u, b) == 0 and s.bugs.any(func(x: Dictionary) -> bool: return x.get("doze", 0.0) <= 0.0 and s.danger(u, x) == 2), "one who is awake is aimed at before him")
	s._hurt_bug(b, 5.0)
	t.expect(b.doze <= 0.0 and not o._held(b.body), "and a hit wakes him")
	b.doze = 0.2
	for i in 8:
		s._wear_off()
	t.expect(not o._held(b.body), "so does time")


## Holding out is no way to win by itself: armies who can only bite get through walls, and structures alone hold nothing.
static func _ends(t: SceneTree) -> void:
	var late := 0
	var lost := 0
	for i in 4:
		var c := Clash.new()
		c.open(t.a_town("grease_monk", [[12, "guard"], [13, "barricader"], [14, "barricader"], [8, "barricader", 2], [9, "ambulance"], [10, "herald"], [4, "drop_beacon"], [5, "medic"]]),
			t.a_town("mole", [[12, "wolf", 2], [13, "bear"], [14, "rhino"], [15, "bear"], [9, "wolf"], [10, "rhino"], [8, "bear", 2], [11, "wolf"]]), i)
		lost += int(c.finish() == -1)
		late += int(c.left() == 0.0)
	t.expect(late <= 1 and lost >= 3, "who can only bite gets through a town of walls in time (%d of 4 by the clock, %d won)" % [late, lost])
	var c: Clash = t.a_clash(t.a_town("marshal", [[8, "barricader"], [4, "drop_beacon"]]), t.a_town("marshal", FOE), 0.0)
	var s: RefCounted = c.sides[0]
	_play(c, 20.0, func(_c: Clash) -> bool: return s.turrets.size() >= 2)
	for u: Dictionary in s.units:
		s._hurt_squad(u, INF)
	c.step()
	t.expect(not s.turrets.is_empty() and c.decided and c.result == -1, "a side with nothing but structures has lost")
	# With healers only behind them, what was set up falls in, so that they hold nobody up.
	c = t.a_clash(t.a_town("marshal", [[8, "ambulance"], [12, "guard"]]), t.a_town("marshal", FOE), 0.0)
	s = c.sides[0]
	_play(c, 20.0, func(_c: Clash) -> bool: return not s.turrets.is_empty())
	var stood: int = s.turrets.size()
	for u: Dictionary in _of(s, "guard"):
		s._hurt_squad(u, INF)
	_play(c, 0.2, _never)
	t.expect(stood > 0 and s.routed() and s.turrets.is_empty() and not c.decided, "nor do healers behind their posts (%d, %d)" % [stood, s.turrets.size()])
	# The most a town can bring out of huts stays within what a fight may hold.
	var most := [0]
	c = t.a_clash(t.a_town("mole", range(16).map(func(i: int) -> Array: return [i, "brood_hive", 3])), t.a_town("mole", range(16).map(func(i: int) -> Array: return [i, "brood_hive", 3])), 0.0)
	_play(c, 30.0, func(x: Clash) -> bool:
		most[0] = maxi(most[0], x.sides[0].units.size())
		return false, ["wolf", "puffer", "quillback", "bear", "hive_egg", "brood_hive"])
	t.expect(most[0] <= 420, "a town of nothing but huts has %d about at most" % most[0])


## A Brood Hive counts as anybody: the last one alive holds the Mega Beast back as long as it lives, its eggs and young do not.
static func _mega(t: SceneTree) -> void:
	var p: Dictionary = D.stats("brood_hive").passive.lays
	var one := func() -> Clash: return t.a_clash(t.a_town("mole", [[4, "brood_hive"], [12, "wolf"]]), t.a_town("marshal", FOE), 0.0)
	var fall := func(s: RefCounted, kinds: Array) -> void:
		for u: Dictionary in s.units:
			if u.kind in kinds and not u.has("expires"):
				s._hurt_squad(u, INF)
	# The last one alive: nothing comes yet, the fight goes on, and it ends by itself with the last egg.
	var c: Clash = one.call()
	var s: RefCounted = c.sides[0]
	fall.call(s, ["wolf"])
	c.step()
	t.expect(not c.decided and s.called == -1, "a hut that is the last one alive holds the Mega Beast back")
	var at := [0.0]
	_play(c, p.every * p.n + 2.0, func(x: Clash) -> bool:
		at[0] = x.tick / float(D.TICK_HZ)
		return s.called != -1)
	t.expect(s.called != -1 and absf(at[0] - p.every * p.n) < 1.0 and s.points == s.all_points and s.all_points > 0, "until its last egg, then it comes with all the points (%.1f s, %d of %d)" % [at[0], s.points, s.all_points])
	t.expect(_play(c, R.PACKS.beasts.mega.rise + 0.5, func(_c: Clash) -> bool: return s.units.any(func(u: Dictionary) -> bool: return u.has("mega"))), "and rises")
	# Dead with an egg about, and dead with its young about.
	for young in [false, true]:
		c = one.call()
		s = c.sides[0]
		_play(c, p.every + 8.0, func(_c: Clash) -> bool: return s.units.any(func(u: Dictionary) -> bool: return u.has("expires") and (u.kind != p.kind) == young))
		var about: int = s.units.filter(func(u: Dictionary) -> bool: return u.has("expires")).size()
		fall.call(s, ["wolf", "brood_hive"])
		c.step()
		t.expect(about > 0 and s.called != -1 and s.points == s.all_points and s.army_share() == 0.0, "%s hold nothing back and leave no points (%d about, %d of %d)" % ["its young" if young else "its eggs", about, s.points, s.all_points])
		t.expect(not c.decided, "and the side has not lost yet")
	# Nor does what a beacon called.
	c = t.a_clash(t.a_town("marshal", [[4, "drop_beacon"], [12, "guard"]]), t.a_town("mole", [[12, "wolf"], [13, "wolf"]]), 0.0)
	s = c.sides[0]
	_play(c, 20.0, func(_c: Clash) -> bool: return not s.turrets.is_empty())
	fall.call(s, ["guard", "drop_beacon"])
	c.step()
	t.expect(not s.turrets.is_empty() and c.decided and c.result == -1, "nor has a side with structures only anything left")
