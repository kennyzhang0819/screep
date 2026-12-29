extends RefCounted
## The later Plants of rounds (sim/kit_plants_bonds.gd). `t` is tests/rounds_check.gd, which runs this in its part `rules`.

const D := preload("res://sim/squad_defs.gd")
const R := preload("res://sim/rounds_defs.gd")
const Rounds := preload("res://sim/rounds.gd")
const Clash := preload("res://sim/clash.gd")
const Kit := preload("res://sim/kit_plants_bonds.gd")
const Wild := preload("res://tests/packs/wild.gd")


static func run(t: SceneTree) -> void:
	_grown(t)
	_swallow(t)
	_bond(t)
	_knot(t)
	_dew(t)
	_gleam(t)
	_grove(t)
	_court(t)


## `ours` by themselves against somebody far away, all in one place and nobody marching.
static func _alone(t: SceneTree, ours: Array, theirs: Array = [[0, "bear"]]) -> Clash:
	var a: Dictionary = t.a_town("stoker", ours)
	var b: Dictionary = t.a_town("stoker", theirs)
	a.pack = "plants"
	b.pack = "beasts"
	var c: Clash = t.a_clash(a, b, 0.0)
	for i in 2:
		c.sides[i].marching = false
		for u: Dictionary in c.sides[i].units:
			Wild._put(u, Vector2(10.0 if i == 0 else 39.0, 13.0))
	c._watch()
	return c


static func _look(s: RefCounted, n := 1) -> void:
	for i in n:
		s.tick += 1
		s._passives()


## A Sapling and a Snaptrap are another plant after four rounds.
static func _grown(t: SceneTree) -> void:
	for x: Array in [["sapling", "oldwood"], ["snaptrap", "maneater"]]:
		var r: Rounds = t.a_run("marshal", 7, "plants")
		r.houses[0] = {"kind": x[0], "makes": x[0], "level": 1, "parts": 1, "paid": 3, "grown": 0, "honed": 0}
		for n in range(1, 5):
			r._next_round()
			t.expect(r.houses[0].makes == x[int(n == 4)], "a %s after %d rounds" % [x[0], n])


## A Maneater takes a light one whole, and an armored one only when little is left of him.
static func _swallow(t: SceneTree) -> void:
	var a: Dictionary = D.stats("maneater").ability
	var c := _alone(t, [[0, "maneater"]], [[0, "wolf"], [1, "bear"]])
	var s: RefCounted = c.sides[0]
	var u: Dictionary = s.units[0]
	var wolf: Dictionary = Wild._of(c.sides[1], "wolf")[0]
	var bear: Dictionary = Wild._of(c.sides[1], "bear")[0]
	Wild._put(bear, u.pos + Vector2(1.5, 0))
	c._watch()
	s._fill_buckets()
	t.expect(not s.cast(u.id, bear.pos), "nobody eats a whole bear")
	bear.hp = bear.max_hp * a.giant * 0.9
	c._watch()
	t.expect(s.cast(u.id, bear.pos) and bear.hp <= 0.0, "but what is left of one")
	u.ab = 0.0
	Wild._put(wolf, u.pos + Vector2(-1.5, 0))
	c._watch()
	s._fill_buckets()
	t.expect(s.cast(u.id, wolf.pos) and wolf.hp <= 0.0, "and a wolf whole")


## What one takes near a Bindweed is shared by all there, so that it is no more in all, and nobody passes on what he was passed.
static func _bond(t: SceneTree) -> void:
	var p: Dictionary = D.stats("bindweed").passive.bond
	var c := _alone(t, [[0, "bindweed"], [1, "sapling"], [2, "sapling"]])
	var s: RefCounted = c.sides[0]
	for u: Dictionary in s.units:
		u.max_hp = 1e4
		u.hp = 1e4
		u.bark = 0.0
		u.max_bark = 0.0
	var far: Dictionary = s.units[-1]
	Wild._put(far, Vector2(10.0 + p.radius + 1.0, 13.0))
	_look(s, Kit.LOOK)
	var hit: Dictionary = Wild._of(s, "sapling")[0]
	s._hurt_squad(hit, 100.0)
	var others: Array = s.units.filter(func(u: Dictionary) -> bool: return u.id != hit.id and u.id != far.id)
	t.expect(is_equal_approx(1e4 - hit.hp, 100.0 * (1.0 - p.share)) and far.hp == 1e4, "who is hit takes his part, who stands far away none")
	t.expect(others.all(func(u: Dictionary) -> bool: return is_equal_approx(1e4 - u.hp, 100.0 * p.share / others.size())), "the others share the rest")
	var before: float = hit.hp
	s._hurt_squad(hit, 100.0, {}, true)
	t.expect(is_equal_approx(before - hit.hp, 100.0), "a spell nobody shares")
	s.tick += Kit.LOOK + 1
	before = hit.hp
	s._hurt_squad(hit, 100.0)
	t.expect(is_equal_approx(before - hit.hp, 100.0), "and nothing is shared once the Bindweed is gone")


## Those a Tangle Lily has tied feel what the others take, for as long as it holds.
static func _knot(t: SceneTree) -> void:
	var a: Dictionary = D.stats("tangle_lily").ability
	var c := _alone(t, [[0, "tangle_lily"]], [[0, "wolf"], [1, "bear"]])
	var s: RefCounted = c.sides[0]
	var o: RefCounted = c.sides[1]
	var u: Dictionary = s.units[0]
	for i in o.units.size():
		var x: Dictionary = o.units[i]
		x.max_hp = 1e4
		x.hp = 1e4
		Wild._put(x, u.pos + Vector2(5.0, 0.0) + Vector2.from_angle(i) * 0.5)
	var out: Dictionary = o.units[-1]
	Wild._put(out, u.pos + Vector2(5.0, a.radius + 3.0))
	c._watch()
	s._fill_buckets()
	u.energy = 100.0
	t.expect(s.cast(u.id, u.pos + Vector2(5.0, 0.0)), "a Tangle Lily ties a group")
	var hit: Dictionary = o.units[0]
	o._hurt_squad(hit, 100.0)
	t.expect(is_equal_approx(1e4 - hit.hp, 100.0 - D.stats(hit.kind).get("passive", {}).get("armor", 0.0)) and out.hp == 1e4, "who is hit takes all of it, who stood elsewhere nothing")
	t.expect(o.units.slice(1, -1).all(func(x: Dictionary) -> bool: return is_equal_approx(1e4 - x.hp, 100.0 * a.share)), "and the rest a part each")
	o.tick += int(a.time * D.TICK_HZ) + 1
	var was: float = o.units[1].hp
	o._hurt_squad(hit, 100.0)
	t.expect(o.units[1].hp == was, "until it comes loose")


## A Dewcup shields whoever near it was just hit and has the least left, and waits while nobody is.
static func _dew(t: SceneTree) -> void:
	var p: Dictionary = D.stats("dewcup").passive.dew
	var c := _alone(t, [[0, "dewcup"], [1, "sapling"]])
	var s: RefCounted = c.sides[0]
	var cup: Dictionary = Wild._of(s, "dewcup")[0]
	s.units = [cup] + Wild._of(s, "sapling")
	_look(s, 6)
	t.expect(s.units.all(func(u: Dictionary) -> bool: return u.ward_t <= 0.0), "nobody is hit, nobody shielded")
	s._hurt_squad(s.units[1], 30.0)
	s._hurt_squad(s.units[2], 90.0)
	_look(s, 3)
	t.expect(s.units[2].ward == p.soak * s.rank_power(cup) and s.units[1].ward_t <= 0.0, "the one with the least left first")
	_look(s, 3)
	t.expect(s.units[1].ward_t <= 0.0, "and the next only a while later")


## A Dew Lens hits harder for as long as it has any shield.
static func _gleam(t: SceneTree) -> void:
	var more: float = D.stats("dew_lens").passive.gleam.dmg
	var c := _alone(t, [[0, "dew_lens"]])
	var s: RefCounted = c.sides[0]
	var u: Dictionary = s.units[0]
	var got: Array = []
	for left: Array in [[50.0, 0.0], [0.0, 0.0], [0.0, 1.0]]:
		u.bark = left[0]
		u.bark_t = 0.0
		u.ward = left[1] * 50.0
		u.ward_t = left[1]
		_look(s)
		got.append(s.boon(u, "dmg"))
	t.expect(is_equal_approx(got[0], more) and is_zero_approx(got[1]) and is_equal_approx(got[2], more), "behind its own shield or another's (%s)" % [got])


## With a Mother Tree all have more shield, and it grows back while they are hit, until the tree falls.
static func _grove(t: SceneTree) -> void:
	var p: Dictionary = D.stats("grove_mother").passive.grove
	var plain: Dictionary = _alone(t, [[1, "sapling"]]).sides[0].units[0]
	var c := _alone(t, [[0, "grove_mother"], [1, "sapling"]])
	var s: RefCounted = c.sides[0]
	var u: Dictionary = Wild._of(s, "sapling")[0]
	t.expect(absf(u.max_bark - plain.max_bark * (1.0 + p.more)) <= R.EVEN and u.bark == u.max_bark and u.max_hp == plain.max_hp, "all have more shield")
	_look(s)
	s._hurt_squad(u, u.max_bark * 0.5)
	var was: float = u.bark
	_look(s, 30)
	t.expect(is_equal_approx(u.bark - was, u.max_bark * p.back), "it returns under fire")
	s.units.erase(Wild._of(s, "grove_mother")[0])
	_look(s, 2)
	s._hurt_squad(u, 1.0)
	was = u.bark
	_look(s, 30)
	t.expect(u.bark == was, "not without the tree")


## A Glaive Fern hits harder for each ally near it, up to a number.
static func _court(t: SceneTree) -> void:
	var p: Dictionary = D.stats("glaive_fern").passive.court
	var c := _alone(t, [[0, "glaive_fern"], [1, "sapling"], [2, "sapling"]])
	var s: RefCounted = c.sides[0]
	var u: Dictionary = s.units[0]
	_look(s, 6)
	t.expect(is_equal_approx(s.boon(u, "dmg"), p.step * p.max), "a fern in a crowd")
	s.units = [u]
	_look(s, 6)
	t.expect(is_zero_approx(s.boon(u, "dmg")), "and alone")
