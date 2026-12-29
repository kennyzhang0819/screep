extends RefCounted
## The later Beasts of rounds (sim/kit_beasts_wild.gd): rats that eat the dead, spiders that lay eggs as they walk, thorns, leeches, flies that
## breed in the dead, an Antlion's pull and whom Locusts go for. `t` is tests/rounds_check.gd, which runs this in its part `rules`.

const D := preload("res://sim/squad_defs.gd")
const R := preload("res://sim/rounds_defs.gd")
const Clash := preload("res://sim/clash.gd")
const Wild := preload("res://sim/kit_beasts_wild.gd")


static func run(t: SceneTree) -> void:
	_rats(t)
	_spiders(t)
	_thorns(t)
	_leeches(t)
	_flies(t)
	_pull(t)
	_locusts(t)


static func _of(s: RefCounted, kind: String) -> Array:
	return s.units.filter(func(u: Dictionary) -> bool: return u.kind == kind)


## Two sides whose bodies stand where the test puts them, all others far off in the corners.
static func _face(t: SceneTree, ours: Array, theirs: Array) -> Clash:
	var c: Clash = t.a_clash(t.a_town("stoker", ours), t.a_town("stoker", theirs), 0.0)
	for i in 2:
		c.sides[i].marching = false
		for u: Dictionary in c.sides[i].units:
			_put(u, Vector2(3.0 if i == 0 else 39.0, 3.0))
	c._watch()
	return c


static func _put(u: Dictionary, at: Vector2) -> void:
	for k: String in ["pos", "was", "last", "trod", "mark"]:
		u[k] = at


## One corpse feeds the nearest rat in reach: health back and more damage, up to a limit. Whoever is far off gets nothing.
static func _rats(t: SceneTree) -> void:
	var p: Dictionary = D.stats("carrion_rat").passive.feasts
	var c := _face(t, [[0, "carrion_rat"], [1, "bear"]], [[0, "bear"]])
	var s: RefCounted = c.sides[0]
	var rats := _of(s, "carrion_rat")
	var u: Dictionary = rats[0]
	_put(u, Vector2(20, 13))
	_put(rats[1], Vector2(20, 13.0 + p.radius + 1.0))
	u.hp = 1.0
	var plain: float = s.unit_stat(u, "dmg")
	s.dead = [[Vector2(20, 14), true, 0.0]]
	c.sides[1].dead = []
	Wild.after(s, s.dead, c.sides[1].dead)
	t.expect(is_equal_approx(u.hp, 1.0 + u.max_hp * p.heal) and u.ate == 1 and is_equal_approx(s.unit_stat(u, "dmg"), plain * (1.0 + p.dmg)), "a rat eats: it heals and hits harder")
	t.expect(not rats[1].has("ate"), "one corpse feeds one rat")
	for i in 20:
		Wild.after(s, [], [[Vector2(20, 13), false]])
	t.expect(u.ate == Wild.helpings(p) and is_equal_approx(s.unit_stat(u, "dmg"), plain * (1.0 + p.most)) and u.hp == u.max_hp, "the enemy's dead too, up to a limit")
	Wild.after(s, [[Vector2(20, 13), true]], [])
	t.expect(not s.events.is_empty() and rats[1].get("ate", 0) == 0, "and none from out of its reach")
	# In a fight whoever falls is one of the dead of that tick, and only of that.
	s._hurt_squad(_of(s, "bear")[0], INF)
	c.step()
	t.expect(s.dead.size() == 1 and s.dead[0][1], "who falls is known for a tick")
	c.step()
	t.expect(s.dead.is_empty(), "and then no more")


## A spider lays on and on as it goes, behind it, and dies of nothing. The young are there for a while.
static func _spiders(t: SceneTree) -> void:
	var p: Dictionary = D.stats("clutch_spider").passive.lays
	var egg: Dictionary = D.stats(p.kind).passive.egg
	var c := _face(t, [[0, "clutch_spider"]], [[0, "bear"]])
	var s: RefCounted = c.sides[0]
	var u: Dictionary = s.units[0]
	var from: Vector2 = u.pos
	var seen := {}
	var young := [0, 0]
	for i in int((p.every * 3.0 + egg.time) * D.TICK_HZ) + 5:
		for v: Dictionary in s.units + c.sides[1].units:
			v.hp = v.max_hp
		c.step()
		for v: Dictionary in s.units:
			if v.kind == p.kind and v.get("sown", -1) == u.id:
				seen[v.id] = true
			elif v.kind == "spiderling" and v.has("expires"):
				young[0] = maxi(young[0], _of(s, "spiderling").size())
	t.expect(seen.size() == 3 and u.hp > 0.0 and u.laid == 3, "a spider lays every %s s and lives on (%d)" % [p.every, seen.size()])
	t.expect(u.pos.distance_to(from) > 3.0, "it walks meanwhile")
	t.expect(young[0] >= int(egg.of.spiderling), "and spiderlings hatch (%d)" % young[0])
	t.expect(s.began == R.HOUSES.clutch_spider.units, "who are none of the army")


## Whoever bites a Pangolin is hurt for it, as much more as its house is stronger. Whoever shoots is not.
static func _thorns(t: SceneTree) -> void:
	var c := _face(t, [[0, "pangolin"]], [[0, "bear"], [1, "quillback"]])
	var s: RefCounted = c.sides[0]
	var o: RefCounted = c.sides[1]
	var u: Dictionary = s.units[0]
	var bear: Dictionary = _of(o, "bear")[0]
	var gun: Dictionary = _of(o, "quillback")[0]
	var bite := [0.0, 0.0]
	for i in 2:
		var x: Dictionary = [bear, gun][i]
		var before: float = x.hp
		o._striker = x.id if i == 0 else -1
		o._hurt_bug(o.find(u.id), 30.0)
		o._striker = -1
		bite[i] = before - x.hp
	t.expect(is_equal_approx(bite[0], maxf(1.0, D.stats("pangolin").passive.thorns * s.rank_power(u))) and bite[1] == 0.0, "thorns hurt who bites, not who shoots (%s)" % [bite])


## A leech is gone as it takes somebody, who fights for its side until the time is up, though nobody holds him.
static func _leeches(t: SceneTree) -> void:
	var a: Dictionary = D.stats("mind_leech").ability
	var c := _face(t, [[0, "mind_leech"], [1, "bear"]], [[0, "rhino"], [1, "bear"]])
	var s: RefCounted = c.sides[0]
	var o: RefCounted = c.sides[1]
	s.knack = {} # with the Stoker a leech gets up again, and is not missed
	var u: Dictionary = _of(s, "mind_leech")[0]
	s.units = s.units.filter(func(v: Dictionary) -> bool: return v.kind != "mind_leech" or v.id == u.id)
	s.began = s.units.size()
	var prey: Dictionary = _of(o, "rhino")[0]
	_put(u, Vector2(20, 13))
	_put(prey, Vector2(21.4, 13))
	c._watch()
	t.expect(s.cast(u.id, prey.pos, prey.id), "a leech takes whoever is in reach")
	t.expect(u.hp <= 0.0 and o.taken.size() == 1 and _of(s, "rhino").size() == 1, "and dies of it")
	for x: Dictionary in s.units + o.units: # nobody else dies meanwhile
		if x.hp > 0.0:
			x.max_hp = 1e6
			x.hp = 1e6
	for i in int((a.time - 1.0) * D.TICK_HZ):
		c.step()
	t.expect(_of(s, "rhino").size() == 1 and s.lost == 1, "he fights for its side with nobody to hold him, and the leech is missed")
	for i in int(1.5 * D.TICK_HZ):
		c.step()
	t.expect(_of(s, "rhino").is_empty() and o.taken.is_empty() and _of(o, "rhino").size() == 2, "then he is himself again")


## Maggots come out of ours who fall near a fly, not out of the enemy's, nor out of other young.
static func _flies(t: SceneTree) -> void:
	var p: Dictionary = D.stats("blowfly").passive.breeds
	var c := _face(t, [[0, "blowfly"], [1, "wolf"]], [[0, "bear"]])
	var s: RefCounted = c.sides[0]
	for u: Dictionary in _of(s, "blowfly"):
		_put(u, Vector2(20, 13))
	var at := Vector2(22, 13)
	Wild.after(s, [[at, true]], [])
	var born := _of(s, "maggot")
	t.expect(born.size() == int(p.n) and born.all(func(m: Dictionary) -> bool: return m.has("expires") and m.pos.distance_to(at) < 1.0), "%d maggots come out of one of ours" % p.n)
	Wild.after(s, [[at, false], [Vector2(20, 14.0 + p.radius), true]], [[at, true]])
	t.expect(_of(s, "maggot").size() == int(p.n), "none out of young, of whoever is too far, or of the enemy")


## An Antlion that fights drags all on the ground nearer, armored ones slower; flyers and whoever has dug in stay.
static func _pull(t: SceneTree) -> void:
	var p: Dictionary = D.stats("antlion").passive.drags
	var c := _face(t, [[0, "antlion"]], [[0, "quillback"], [1, "bear"], [2, "bat"], [3, "croc"]])
	var s: RefCounted = c.sides[0]
	var o: RefCounted = c.sides[1]
	var u: Dictionary = s.units[0]
	_put(u, Vector2(20, 13))
	var who: Array = ["quillback", "bear", "bat", "croc"].map(func(k: String) -> Dictionary: return _of(o, k)[0])
	for i in 4:
		_put(who[i], Vector2(20, 13) + Vector2.from_angle(i * PI / 2.0) * 4.0)
	who[3].moded = true
	c._watch()
	s._fill_buckets()
	var pull := func() -> Array:
		s.tick += 1
		var before: Array = who.map(func(x: Dictionary) -> float: return s.find(x.id).pos.distance_to(u.pos))
		Wild.tick(s, u, s.ustats(u), s.ustats(u).passive)
		return range(4).map(func(i: int) -> float: return before[i] - s.find(who[i].id).pos.distance_to(u.pos))
	t.expect(pull.call().max() == 0.0, "it pulls nobody while it has nobody to fight")
	u.target = who[0].id
	u.walking = false
	var got: Array = pull.call()
	t.expect(absf(got[0] - p.pull * D.DT) < 0.001 and absf(got[1] - p.pull * p.heavy * D.DT) < 0.001 and got[2] == 0.0 and got[3] == 0.0, "then all on the ground, armored ones slower (%s)" % [got])


## Locusts fly over whoever is in front to those who shoot from far off or do not fight at all.
static func _locusts(t: SceneTree) -> void:
	var c := _face(t, [[0, "locust"]], [[0, "bear"], [1, "longneck"], [2, "nurse"]])
	var s: RefCounted = c.sides[0]
	var o: RefCounted = c.sides[1]
	for u: Dictionary in s.units:
		_put(u, Vector2(16, 13))
	for i in 3:
		for x: Dictionary in _of(o, ["bear", "longneck", "nurse"][i]):
			_put(x, Vector2(18 + i * 4, 13))
	c._watch()
	s._fill_buckets()
	for u: Dictionary in s.units:
		u.target = -1
		s.tick = -u.id % 2
		var got: Dictionary = s._pick(u, s.ustats(u))
		t.expect(got.get("kind", "") == "longneck", "a Locust goes for whoever shoots from far off (%s)" % got.get("kind", ""))
	for x: Dictionary in _of(o, "longneck"):
		o.units.erase(x)
	c._watch()
	s._fill_buckets()
	s.units[0].target = -1
	s.tick = s.units[0].id % 2
	t.expect(s._pick(s.units[0], s.ustats(s.units[0])).get("kind", "") == "nurse", "or does not fight, before the wall in front")
