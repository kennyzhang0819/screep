extends RefCounted
## The Humans pack in a fight of rounds: builders and the limit on their guns, the War Engine, the Battle Bus and its riders, oil and what
## sets it alight, and the unit that Night Agent takes home. `t` is tests/rounds_check.gd, which runs this in its part `rules`.

const D := preload("res://sim/squad_defs.gd")
const R := preload("res://sim/rounds_defs.gd")
const Rounds := preload("res://sim/rounds.gd")
const Clash := preload("res://sim/clash.gd")
const Auto := preload("res://sim/mission_auto.gd")
const BUILDERS := {"welder": "flame", "mechanic": "lightning", "bombardier": "mortar"}


static func run(t: SceneTree) -> void:
	_pack(t)
	_builders(t)
	_limit(t)
	_engine(t)
	_bus(t)
	_bus_taken(t)
	_oil(t)
	_theft(t)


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


static func _guns(s: RefCounted) -> Array:
	return s.turrets.filter(func(g: Dictionary) -> bool: return g.has("owner"))


static func _pack(t: SceneTree) -> void:
	var p: Dictionary = R.PACKS.humans
	t.expect(range(1, 6).all(func(n: int) -> bool: return p.pool.values().count(n) >= 6) and p.pool.size() == 33, "Humans have at least six units in every tier")
	t.expect(["night_agent", "grease_monk", "iron_sergeant", "marshal"].all(func(w: String) -> bool: return R.COMMANDERS[w].pack == "humans"), "four commanders play them")
	var heals: Array = ["marshal", "stoker"].map(func(w: String) -> float:
		var s: RefCounted = t.a_clash(t.a_town(w, [[4, "ambulance"]]), t.a_town("marshal", [[8, "guard"]]), 0.0).sides[0]
		return s.unit_stat(s.units[0], "dmg"))
	t.expect(is_equal_approx(heals[0] / heals[1], p.houses.ambulance.might / R.HOUSES.ambulance.might) and heals[0] > heals[1], "an Ambulance heals more in this pack (%s)" % [heals])


## Each of the builders throws a gun of its own at the enemy, never back on its plot, for energy, and it is gone in time.
static func _builders(t: SceneTree) -> void:
	for kind: String in BUILDERS:
		var a: Dictionary = D.stats(kind).ability
		var g: Dictionary = D.TURRETS[BUILDERS[kind]]
		var c: Clash = t.a_clash(t.a_town("marshal", [[4, kind]]), t.a_town("marshal", [[8, "guard"], [9, "guard"], [10, "guard"]]), 0.0)
		var s: RefCounted = c.sides[0]
		if not _play(c, 12.0, func(_c: Clash) -> bool: return not _guns(s).is_empty()):
			t.expect(false, "a %s builds in a fight" % kind)
			continue
		var made: Dictionary = _guns(s)[0]
		var by: Dictionary = s.find(made.owner)
		var near: float = c.sides[1].units.map(func(u: Dictionary) -> float: return u.pos.distance_to(made.pos)).min()
		t.expect(made.kind == BUILDERS[kind] and near <= g.range and near >= g.get("min", 0.0) and near <= a.near + 1.0, "its %s lands where it can shoot (%.1f tiles off)" % [made.kind, near])
		t.expect(absf(by.energy - (minf(100.0, D.ENERGY.start + c.tick * D.ENERGY.regen / D.TICK_HZ) - a.energy)) < 0.6, "for energy (%.1f)" % by.energy)
		t.expect(is_equal_approx(made.max_life, 15.0) and _play(c, 16.0, func(_c: Clash) -> bool: return not _guns(s).any(func(x: Dictionary) -> bool: return x.id == made.id)), "and stands for a while")
		var hurt := [false]
		_play(c, 6.0, func(_c: Clash) -> bool:
			for u: Dictionary in s.units:
				u.cd = 9.0 # the guns alone
			hurt[0] = hurt[0] or c.sides[1].units.any(func(u: Dictionary) -> bool: return u.hp < u.max_hp)
			return hurt[0])
		t.expect(hurt[0], "the %s hurts them" % made.kind)
		# Guns that fire at the ground are of no use against flyers, and nobody builds one for them.
		c = t.a_clash(t.a_town("marshal", [[4, kind], [8, "archer"]]), t.a_town("mole", [[8, "bat"], [9, "bat"]]), 0.0)
		var up: bool = _play(c, 12.0, func(_c: Clash) -> bool: return not _guns(c.sides[0]).is_empty())
		t.expect(up == (g.get("hits", "") != "ground"), "a %s against flyers alone %s" % [kind, "builds" if up else "does not build"])
	# A better builder makes a better gun, not more of them.
	var guns: Array = [1, 2].map(func(level: int) -> Dictionary:
		var c: Clash = t.a_clash(t.a_town("marshal", [[4, "mechanic", level]]), t.a_town("marshal", [[8, "guard"]]), 0.0)
		_play(c, 12.0, func(_c: Clash) -> bool: return not _guns(c.sides[0]).is_empty())
		return _guns(c.sides[0])[0])
	t.expect(is_equal_approx(guns[1].power / guns[0].power, R.LEVEL_MULT) and is_equal_approx(guns[1].max_hp / guns[0].max_hp, R.LEVEL_MULT), "one of level 2 builds a better gun")


## Never more than so many of an army at once, whoever built them: the oldest goes.
static func _limit(t: SceneTree) -> void:
	var most: int = R.PACKS.humans.guns
	var c: Clash = t.a_clash(t.a_town("marshal", [[4, "welder", 2], [5, "mechanic", 2], [6, "bombardier", 2], [7, "hacker", 2], [8, "guard"]]), t.a_town("marshal", [[8, "guard", 2], [9, "guard", 2], [10, "guard", 2]]), 0.0)
	var s: RefCounted = c.sides[0]
	var top := [0]
	var kinds := {}
	var order := [true]
	var stood := [[]]
	_play(c, 25.0, func(_c: Clash) -> bool:
		var now: Array = _guns(s)
		top[0] = maxi(top[0], now.size())
		for g: Dictionary in now:
			kinds[g.kind] = true
			g.hp = g.max_hp
		var ids: Array = now.map(func(g: Dictionary) -> int: return g.id)
		var gone: Array = stood[0].filter(func(g: Array) -> bool: return not g[0] in ids and g[1] > 0.1).map(func(g: Array) -> int: return g[0]) # those whose time was up aside
		var left: Array = stood[0].map(func(g: Array) -> int: return g[0]).filter(func(id: int) -> bool: return id in ids)
		if not gone.is_empty() and not left.is_empty():
			order[0] = order[0] and gone.max() < left.min()
		stood[0] = now.map(func(g: Dictionary) -> Array: return [g.id, g.life])
		return false)
	t.expect(top[0] == most, "never more than %d guns of an army stand (%d)" % [most, top[0]])
	t.expect(kinds.size() == 4, "those of a Hacker among them (%s)" % [kinds.keys()])
	t.expect(order[0], "and the oldest goes first")


static func _engine(t: SceneTree) -> void:
	var more: float = D.stats("war_engine").passive.battery.more
	var zaps: Array = []
	for n in 3:
		var c: Clash = t.a_clash(t.a_town("marshal", [[4, "mechanic"]] + [[0, "war_engine"], [1, "war_engine"]].slice(0, n)), t.a_town("marshal", [[8, "guard"], [9, "guard"]]), 0.0)
		var s: RefCounted = c.sides[0]
		_play(c, 12.0, func(_c: Clash) -> bool: return not _guns(s).is_empty())
		var g: Dictionary = _guns(s)[0]
		var shots := [0]
		_play(c, 10.0, func(_c: Clash) -> bool:
			g.hp = g.max_hp
			shots[0] += s.events.filter(func(e: Dictionary) -> bool: return e.type == "zap" and e.id == g.id).size()
			return false)
		zaps.append(shots[0])
		t.expect(is_equal_approx(g.get("haste", 0.0), more if n > 0 else 0.0), "%d War Engines give %s" % [n, g.get("haste", 0.0)])
		if n == 1:
			for u: Dictionary in _of(s, "war_engine"):
				s._hurt_squad(u, INF)
			_play(c, 0.1, func(_c: Clash) -> bool: return false, ["war_engine"])
			t.expect(g.haste == 0.0 and _of(s, "war_engine").is_empty(), "and nothing once it is gone")
	t.expect(zaps[1] >= int(zaps[0] * (1.0 + more)) - 1 and zaps[1] == zaps[2], "guns shoot more often while it lives, and for two of them no more than for one (%s)" % [zaps])


static func _bus(t: SceneTree) -> void:
	var crew: Dictionary = D.stats("battle_bus").passive.crew
	var c: Clash = t.a_clash(t.a_town("marshal", [[4, "battle_bus"], [5, "archer"], [6, "sapper"]]), t.a_town("marshal", [[8, "guard", 2], [9, "guard", 2]]), 0.0)
	var s: RefCounted = c.sides[0]
	var bus: Dictionary = _of(s, "battle_bus")[0]
	var riders: Array = bus.cargo.duplicate()
	t.expect(riders.size() == int(crew.n) and riders.all(func(p: Dictionary) -> bool: return p.kind == crew.kind and p.hp > 0.0 and fmod(p.max_hp, R.EVEN) == 0.0), "a Battle Bus comes with its riders")
	t.expect(is_equal_approx(s.whole, (s.units + riders).reduce(func(sum: float, u: Dictionary) -> float: return sum + u.max_hp, 0.0)) and is_equal_approx(s.army_share(), 1.0), "they count as a part of the army")
	var shot := {}
	var stood := [0]
	_play(c, 9.0, func(_c: Clash) -> bool:
		for e: Dictionary in s.events:
			if e.type == "shoot":
				shot[e.id] = true
		if bus.target != -1 and bus.pos == bus.was:
			stood[0] += 1
		return false)
	t.expect(riders.all(func(p: Dictionary) -> bool: return shot.has(p.id)), "all of them fire from inside")
	t.expect(stood[0] > 60, "and the bus stands while they do (%d)" % stood[0])
	t.expect(not c.sides[1].bugs.any(func(b: Dictionary) -> bool: return b.id in riders.map(func(p: Dictionary) -> int: return p.id)), "nobody can aim at them")
	# All that is light hits harder, those inside too.
	var more: float = D.stats("battle_bus").passive.aura.dmg
	t.expect((_of(s, "archer") + riders).all(func(u: Dictionary) -> bool: return is_equal_approx(u.aura_dmg, more)) and _of(s, "sapper").all(func(u: Dictionary) -> bool: return u.aura_dmg == 0.0) and bus.aura_dmg == 0.0, "light units deal more damage while it lives, others do not")
	# Stopped, it stops them.
	var fired := [0]
	_play(c, 2.0, func(_c: Clash) -> bool:
		c.sides[1].shades[bus.id].stun = 1.0
		fired[0] += s.events.filter(func(e: Dictionary) -> bool: return e.type == "shoot" and riders.any(func(p: Dictionary) -> bool: return p.id == e.id)).size()
		return false)
	t.expect(fired[0] <= riders.size(), "nobody fires from a stunned bus (%d)" % fired[0])
	s._hurt_squad(bus, INF)
	_play(c, 0.2, func(_c: Clash) -> bool: return false, ["battle_bus"])
	t.expect(riders.all(func(p: Dictionary) -> bool: return p in s.units and p.hp > 0.0 and s.find(p.id) == p and p.pos.distance_to(bus.pos) < 1.5) and not bus in s.units, "they get out when it dies")
	t.expect(_of(s, "archer").all(func(u: Dictionary) -> bool: return u.aura_dmg == 0.0), "and nobody is lifted any more")
	shot.clear()
	_play(c, 4.0, func(_c: Clash) -> bool:
		for e: Dictionary in s.events:
			if e.type == "shoot":
				shot[e.id] = true
		return false)
	t.expect(riders.all(func(p: Dictionary) -> bool: return shot.has(p.id)), "and fight on")
	# Alone it is an army: it goes and wins against those who cannot reach far.
	c = t.a_clash(t.a_town("marshal", [[4, "battle_bus"]]), t.a_town("marshal", [[8, "conscript"]]), 0.0)
	t.expect(Auto.fights(c.sides[0].units[0]) and not c.sides[0].routed() and c.sides[0].can_harm(c.sides[1]), "a bus with riders is a fighter")
	t.expect(c.finish() == 1 and c.left() > 5.0, "and wins by itself (%.0f s left)" % c.left())
	# One that got up from its shell is empty, and no fighter.
	c = t.a_clash(t.a_town("marshal", [[4, "battle_bus"]]), t.a_town("marshal", [[8, "guard"]]), 0.0)
	bus = c.sides[0].units[0]
	bus.cargo.clear()
	t.expect(not Auto.fights(bus) and c.sides[0].routed() and not c.sides[0].can_harm(c.sides[1]), "an empty one is none")
	c = t.a_clash(t.a_town("marshal", [[4, "battle_bus", 2]]), t.a_town("marshal", [[8, "guard"]]), 0.0)
	var better: Dictionary = c.sides[0].units[0].cargo[0]
	t.expect(c.sides[0].units.size() == 3 and is_equal_approx(c.sides[0].rank_power(better) / c.sides[0].rank_power({"kind": "archer", "rank": 1, "bulk": riders[0].get("bulk", 1.0)}), R.LEVEL_MULT), "riders of a better bus are better")


## Led astray, the bus goes without them: they sit in the one that waits, and get out if its double falls.
static func _bus_taken(t: SceneTree) -> void:
	var c: Clash = t.a_clash(t.a_town("marshal", [[4, "battle_bus"], [5, "guard"]]), t.a_town("stoker", [[4, "sporecap"], [8, "bear"]]), 0.0)
	var s: RefCounted = c.sides[0]
	var bus: Dictionary = _of(s, "battle_bus")[0]
	var riders: Array = bus.cargo.duplicate()
	var leash: Dictionary = D.spells(D.stats("sporecap")).filter(func(a: Dictionary) -> bool: return a.name == "leash")[0]
	for u: Dictionary in _of(c.sides[1], "sporecap"):
		u.energy = 100.0
	var cap: Dictionary = _of(c.sides[1], "sporecap")[0]
	cap.pos = bus.pos + Vector2(leash.reach - 1.0, 0)
	c._watch()
	t.expect(c.sides[1].cast(cap.id, Vector2.ZERO, bus.id, D.spells(D.stats("sporecap")).find(leash)) and s.taken == [bus], "a bus can be led astray")
	var double: Dictionary = _of(c.sides[1], "battle_bus")[0]
	t.expect(double.cargo.is_empty() and bus.cargo == riders and s.stands(), "without its riders")
	c.sides[1]._hurt_squad(double, INF)
	_play(c, 0.2, func(_c: Clash) -> bool: return false, ["battle_bus"])
	t.expect(s.taken.is_empty() and riders.all(func(p: Dictionary) -> bool: return p in s.units), "and they get out if it falls there")


## Oil slows who wades in it, and burns only once something of ours that burns touches it.
static func _oil(t: SceneTree) -> void:
	var a: Dictionary = D.stats("chemist").ability
	for with: Array in [["guard", false], ["archer", false], ["sapper", false], ["flamer", true], ["buggy", true], ["welder", true], ["bombardier", true], ["howitzer", true], ["chopper", true]]:
		var c: Clash = t.a_clash(t.a_town("marshal", [[4, "chemist"], [5, "chemist"], [8, with[0]], [9, with[0]]]), t.a_town("marshal", [[8, "conscript"], [9, "conscript"], [10, "guard"]]), 0.0)
		var s: RefCounted = c.sides[0]
		var slowed := [false]
		var burnt := [false]
		_play(c, 22.0, func(_c: Clash) -> bool:
			for z: Dictionary in s.zones:
				if z.kind == "oil" and z.fly <= 0.0:
					for b: Dictionary in s.near(z.pos, z.radius):
						slowed[0] = slowed[0] or b.slow_t > 0.0 and b.slow == a.slow
					burnt[0] = burnt[0] or z.lit
			return burnt[0] and slowed[0])
		t.expect(slowed[0], "oil slows (%s)" % with[0])
		t.expect(burnt[0] == with[1], "a %s %s" % [with[0], "sets it alight" if with[1] else "does not set it alight"])
	# What it does once lit, and that nobody's own are hurt.
	var c: Clash = t.a_clash(t.a_town("marshal", [[4, "chemist"], [8, "guard"]]), t.a_town("marshal", [[8, "guard"], [9, "guard"]]), 0.0)
	var s: RefCounted = c.sides[0]
	t.expect(_play(c, 20.0, func(_c: Clash) -> bool: return s.zones.any(func(z: Dictionary) -> bool: return z.kind == "oil" and z.fly <= 0.0 and not s.near(z.pos, 1.0).is_empty())), "oil lies under somebody")
	var z: Dictionary = s.zones.filter(func(x: Dictionary) -> bool: return x.kind == "oil")[0]
	for u: Dictionary in s.units:
		s._set_down(u, z.pos) if u.kind == "guard" else s._set_down(u, Vector2(2, 9))
		u.cd = 99.0
	c.sides[1].units.map(func(u: Dictionary) -> void: u.cd = 99.0)
	z.lit = true
	z.t = float(a.burn)
	var hurt := [false, false]
	_play(c, 1.0, func(_c: Clash) -> bool:
		hurt[0] = hurt[0] or c.sides[1].units.any(func(u: Dictionary) -> bool: return u.hp < u.max_hp)
		hurt[1] = hurt[1] or s.units.any(func(u: Dictionary) -> bool: return u.hp < u.max_hp)
		return false)
	t.expect(hurt == [true, false], "burning oil hurts them and none of ours (%s)" % [hurt])


## The only way to a unit of another pack: the best of theirs come for nothing, can be placed, merged, saved and fought with, and are never on offer.
static func _theft(t: SceneTree) -> void:
	var r: Rounds = t.a_run("night_agent")
	r.settle(1, t.a_town("mole", [[3, "wolf"], [0, "titan"], [1, "snapper", 2]]))
	t.expect(r.gifts.map(func(g: Dictionary) -> Array: return [g.kind, g.price]) == [["titan", 0], ["snapper", 0], ["wolf", 0]].slice(0, r.who.steals), "he takes the best of the enemy's units home, for nothing (%s)" % [r.gifts])
	r = t.a_run("night_agent")
	for i in 3:
		r.gifts = [{"kind": "titan", "price": 0}]
		t.expect(r.buy(R.SHOP, 6), "a stolen one is placed, and merged with others of its kind")
	t.expect(r.houses[6].kind == "titan" and r.houses[6].level == 2, "three make one of the next level (%s)" % [r.houses[6]])
	var town: Dictionary = JSON.parse_string(JSON.stringify(r.town()))
	t.expect(Rounds.fair(town), "his town can be saved and met")
	town.who = "marshal"
	t.expect(not Rounds.fair(town), "nobody else can have one")
	town.who = "night_agent"
	var c: Clash = t.a_clash(town, t.a_town("mole", [[8, "wolf"]]), 0.0)
	t.expect(c.sides[0].units.size() == 3 and c.sides[0].units[0].kind == "titan" and is_equal_approx(c.sides[0].rank_power(c.sides[0].units[0]), R.power("titan", 2)), "and it fights for him, as strong as ever")
	t.expect(range(300).all(func(_i: int) -> bool:
		r.copper = 50
		r.reroll()
		return r.shop.all(func(x: Dictionary) -> bool: return x.is_empty() or r.who.pool.has(x.kind) and x.kind != "titan")), "it is never on offer")
