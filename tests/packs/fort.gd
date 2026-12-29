extends RefCounted
## The later Humans of rounds (sim/kit_humans_fort.gd and the shelf), and what gains for good in new ways: who drills, food that counts twice, whom a
## Dragon lifts. `t` is tests/rounds_check.gd, which runs this in its part `rules`.

const D := preload("res://sim/squad_defs.gd")
const R := preload("res://sim/rounds_defs.gd")
const Rounds := preload("res://sim/rounds.gd")
const Clash := preload("res://sim/clash.gd")
const Fort := preload("res://sim/kit_humans_fort.gd")
const Wild := preload("res://tests/packs/wild.gd")


static func run(t: SceneTree) -> void:
	_healers(t)
	_shock(t)
	_bomb(t)
	_hook(t)
	_mines(t)
	_tower(t)
	_shelter(t)
	_walker(t)
	_drill(t)
	_food(t)
	_dragon(t)


static func _of(s: RefCounted, kind: String) -> Array:
	return Wild._of(s, kind)


## Humans against Humans, as Wild._face has Beasts.
static func _face(t: SceneTree, ours: Array, theirs: Array) -> Clash:
	var a: Dictionary = t.a_town("stoker", ours)
	var b: Dictionary = t.a_town("stoker", theirs)
	a.pack = "humans"
	b.pack = "humans"
	var c: Clash = t.a_clash(a, b, 0.0)
	for i in 2:
		c.sides[i].marching = false
		for u: Dictionary in c.sides[i].units:
			Wild._put(u, Vector2(3.0 if i == 0 else 39.0, 3.0))
	c._watch()
	return c


## A Medic is there for light units, a Rigger for armored ones and for what has been set up.
static func _healers(t: SceneTree) -> void:
	var c := _face(t, [[0, "medic"], [1, "rigger"], [2, "guard"], [3, "howitzer"]], [[0, "guard"]])
	var s: RefCounted = c.sides[0]
	var medic: Dictionary = _of(s, "medic")[0]
	var rigger: Dictionary = _of(s, "rigger")[0]
	s.units = [medic, rigger, _of(s, "guard")[0], _of(s, "howitzer")[0]]
	for u: Dictionary in s.units:
		Wild._put(u, Vector2(10, 13))
	var hurt := func(u: Dictionary) -> void: u.hp = u.max_hp * 0.5
	hurt.call(s.units[2])
	hurt.call(s.units[3])
	var was := [s.units[2].hp, s.units[3].hp]
	t.expect(s._heal(medic, s.ustats(medic)) and s.units[2].hp > was[0] and s.units[3].hp == was[1], "a Medic heals light units only")
	was[0] = s.units[2].hp
	t.expect(s._heal(rigger, s.ustats(rigger)) and s.units[2].hp == was[0] and s.units[3].hp > was[1], "a Rigger armored ones only")
	t.expect(s._can_mend(medic, s.units[2], {"radius": 3.0}) and not s._can_mend(medic, s.units[3], {"radius": 3.0}), "all at once too")
	s.units[3].hp = s.units[3].max_hp
	s.turrets = [{"id": s._id(), "kind": "flame", "owner": 1, "pos": Vector2(11, 13), "hp": 50.0, "max_hp": 200.0, "life": 9.0}]
	t.expect(s._heal(rigger, s.ustats(rigger)) and s.turrets[0].hp > 50.0, "and guns, when nobody of them is hurt")
	t.expect(not s._heal(medic, s.ustats(medic)) or s.turrets[0].heal_by == rigger.id, "which a Medic leaves alone")


## Whoever bites a Prowler gets a shock with all on the ground round him, not every time.
static func _shock(t: SceneTree) -> void:
	var c := _face(t, [[0, "prowler"]], [[0, "guard"], [1, "archer"]])
	var s: RefCounted = c.sides[0]
	var o: RefCounted = c.sides[1]
	var u: Dictionary = s.units[0]
	Wild._put(u, Vector2(20, 13))
	var biter: Dictionary = _of(o, "guard")[0]
	var beside: Dictionary = _of(o, "archer")[0]
	Wild._put(biter, Vector2(21, 13))
	Wild._put(beside, Vector2(20, 14))
	c._watch()
	s._fill_buckets()
	var was := [biter.hp, beside.hp]
	o._hurt_bug(o.find(u.id), 5.0)
	t.expect([biter.hp, beside.hp] == was, "a shot sets off nothing")
	o._striker = biter.id
	o._hurt_bug(o.find(u.id), 5.0)
	t.expect(biter.hp < was[0] and beside.hp < was[1], "a bite shocks all round it")
	was = [biter.hp, beside.hp]
	o._hurt_bug(o.find(u.id), 5.0)
	t.expect([biter.hp, beside.hp] == was, "but not again at once")


## A bomb sticks to one enemy, one at a time, and goes off with a part of all he has taken meanwhile.
static func _bomb(t: SceneTree) -> void:
	var a: Dictionary = D.stats("saboteur").ability
	var c := _face(t, [[0, "saboteur"]], [[0, "howitzer"]])
	var s: RefCounted = c.sides[0]
	var o: RefCounted = c.sides[1]
	var u: Dictionary = s.units[0]
	var foe: Dictionary = o.units[0]
	s.units = [u]
	o.units = [foe]
	Wild._put(u, Vector2(16, 13))
	Wild._put(foe, Vector2(20, 13))
	for x: Dictionary in [u, foe]:
		x.max_hp = 1e6
		x.hp = 1e6
	u.energy = 0.0
	c._watch()
	s._fill_buckets()
	t.expect(s.cast(u.id, foe.pos) and s.find(foe.id).fused, "a Saboteur plants a bomb")
	u.ab = 0.0
	t.expect(not s.cast(u.id, foe.pos), "and no second one on the same")
	var fed := 100.0
	for i in int((a.time + 1.0) * D.TICK_HZ):
		if i == 30:
			s._hurt_bug(s.find(foe.id), fed, 1.0, true)
		s.tick += 1
		s._fill_buckets()
		s._update_zones()
	var power: float = s.rank_power(u)
	t.expect(absf(1e6 - foe.hp - fed - a.dmg * power - fed * a.share) < 0.5 and not s.find(foe.id).fused, "it goes off with a part of what he has taken (%.1f)" % (1e6 - foe.hp))


## A Harpooner flies into a crowd and stuns it, and stands on the ground again.
static func _hook(t: SceneTree) -> void:
	var a: Dictionary = D.stats("harpooner").ability
	var c := _face(t, [[0, "harpooner"]], [[0, "guard", 3]])
	var s: RefCounted = c.sides[0]
	var o: RefCounted = c.sides[1]
	var u: Dictionary = s.units[0]
	s.units = [u]
	Wild._put(u, Vector2(12, 13))
	for i in o.units.size():
		Wild._put(o.units[i], Vector2(18, 13) + Vector2.from_angle(i * 2.4) * 0.5 * sqrt(i))
	c._watch()
	var flew := false
	for i in int(2.0 * D.TICK_HZ):
		c.step()
		flew = flew or u.has("reel") and u.air
		if flew and not u.has("reel"):
			break
	t.expect(flew and not u.air and u.pos.distance_to(Vector2(18, 13)) < a.radius + 1.0, "a Harpooner flies in and lands")
	t.expect(s.bugs.any(func(b: Dictionary) -> bool: return b.stun > 0.0) and o.units.any(func(x: Dictionary) -> bool: return x.hp < x.max_hp), "and stuns and hurts who is there")


## A Minelayer throws its mines a little short of the nearest enemy, no two on a spot, and whoever steps on one sets it off.
static func _mines(t: SceneTree) -> void:
	var p: Dictionary = D.stats("minelayer").passive.mine
	var c := _face(t, [[0, "minelayer"]], [[0, "howitzer"]])
	var s: RefCounted = c.sides[0]
	var o: RefCounted = c.sides[1]
	var u: Dictionary = s.units[0]
	var foe: Dictionary = o.units[0]
	s.units = [u]
	o.units = [foe]
	Wild._put(u, Vector2(14, 13))
	Wild._put(foe, Vector2(20, 13))
	c._watch()
	s._fill_buckets()
	s.marching = true
	t.expect(s.mine_spot(u, p) == Vector2.INF, "none on the march")
	s.marching = false
	s._lay_mine(u, p)
	var mines: Array = s.zones.filter(func(z: Dictionary) -> bool: return z.kind == "mine")
	t.expect(mines.size() == 1 and absf(mines[0].pos.distance_to(foe.pos) - p.ahead) < p.radius * 1.3, "a mine lies before the enemy")
	s._lay_mine(u, p)
	t.expect(s.zones.size() == 1, "and no second one on it")
	Wild._put(foe, mines[0].pos)
	c._watch()
	for i in int((D.MINE_ARM + 0.2) * D.TICK_HZ):
		s._fill_buckets()
		s._update_zones()
	t.expect(s.zones.is_empty() and foe.hp < foe.max_hp, "who steps on it sets it off")


## A Guard Tower shoots from where it stands and never moves.
static func _tower(t: SceneTree) -> void:
	var c := _face(t, [[0, "guard_tower"]], [[0, "howitzer"]])
	var s: RefCounted = c.sides[0]
	var o: RefCounted = c.sides[1]
	var u: Dictionary = s.units[0]
	Wild._put(u, Vector2(16, 13))
	for x: Dictionary in o.units:
		Wild._put(x, Vector2(23, 13))
		x.hp = 1e6
		x.max_hp = 1e6
	u.max_hp = 1e6
	u.hp = 1e6
	for i in 4 * D.TICK_HZ:
		c.step()
	t.expect(u.pos.distance_to(Vector2(16, 13)) < 0.3 and o.units.any(func(x: Dictionary) -> bool: return x.hp < x.max_hp), "a tower stands and shoots")


## Near any building of its side a Walking Keep's allies take less, and only while it lives.
static func _shelter(t: SceneTree) -> void:
	var p: Dictionary = D.stats("walking_keep").passive.shelter
	var c := _face(t, [[0, "walking_keep"], [1, "guard_tower"], [2, "guard"]], [[0, "guard"]])
	var s: RefCounted = c.sides[0]
	var keep: Dictionary = _of(s, "walking_keep")[0]
	var men := _of(s, "guard")
	Wild._put(keep, Vector2(6, 6))
	Wild._put(_of(s, "guard_tower")[0], Vector2(20, 13))
	Wild._put(men[0], Vector2(20, 13.0 + p.radius - 0.5))
	Wild._put(men[1], Vector2(20, 13.0 + p.radius + 1.0))
	Wild._put(men[2], Vector2(7, 6))
	s.tick += 1
	s._passives()
	t.expect(men[0].aura_cut == p.cut and men[2].aura_cut == p.cut and men[1].aura_cut == 0.0, "near a tower or the Keep itself they are sheltered, elsewhere not")
	s.units.erase(keep)
	s.tick += 1
	s._passives()
	t.expect(men[0].aura_cut == 0.0, "not without it")


## A Walker lifts all other armored units, and no path of it does.
static func _walker(t: SceneTree) -> void:
	var c := _face(t, [[0, "walker"], [1, "rover"], [2, "archer"]], [[0, "guard"]])
	var s: RefCounted = c.sides[0]
	s.units = [_of(s, "walker")[0], _of(s, "rover")[0], _of(s, "archer")[0]]
	s._passives()
	t.expect(s.units.map(func(u: Dictionary) -> float: return u.aura_rate) == [0.0, D.stats("walker").passive.aura.rate, 0.0], "a Walker lifts armored units, not itself")
	t.expect(not D.stats("thunderer").passive.has("aura"), "a Thunderer does not")


## A run of Humans, whoever plays it.
static func _school(t: SceneTree, houses: Dictionary, pack := "humans") -> Rounds:
	var r: Rounds = t.a_run("stoker" if pack == "humans" else "marshal", 100, pack)
	for i: int in houses:
		r.houses[i] = {"kind": houses[i][0], "makes": houses[i][0], "level": houses[i][1], "parts": 1, "paid": 3, "grown": 0, "honed": 0}
	return r


## Whoever stands beside a Sergeant is trained once more each round, by his level, and a Guard twice as much.
static func _drill(t: SceneTree) -> void:
	var by: int = R.PACKS.humans.houses.sergeant.drills
	var r := _school(t, {5: ["sergeant", 1], 4: ["archer", 1], 6: ["guard", 1], 0: ["archer", 1]})
	r._next_round()
	t.expect(r.houses[4].grown == by and r.houses[4].honed == by and r.houses[0].grown == 0 and r.houses[5].grown == 0, "a Sergeant trains who stands beside him, each round")
	t.expect(r.houses[6].grown == by * int(R.PACKS.humans.houses.guard.learns), "a Guard gains twice as much")
	r.houses[5].level = 3
	r._next_round()
	t.expect(r.houses[4].grown == by * 4, "three times as much at level 3")


## An egg is a meal for two, and a Pangolin eats.
static func _food(t: SceneTree) -> void:
	var r := _school(t, {5: ["pangolin", 1]}, "beasts")
	var feeds: int = R.PACKS.beasts.houses.pangolin.feeds
	r.shop[0] = {"kind": "wolf", "price": 3}
	t.expect(r.buy(0, 5) and r.houses[5].grown == feeds and r.houses[5].honed == feeds, "a Pangolin eats")
	r.shop[1] = {"kind": "brood_egg", "price": 3}
	t.expect(r.buy(1, 5) and r.houses[5].grown == mini(R.FULL, feeds + feeds * int(R.PACKS.beasts.houses.brood_egg.food)), "an egg counts as two")


## A Dragon lifts those who eat, and nobody else.
static func _dragon(t: SceneTree) -> void:
	var c: Clash = t.a_clash(t.a_town("stoker", [[0, "dragon"], [1, "devourer"], [2, "bear"]]), t.a_town("stoker", [[0, "bear"]]), 0.0)
	var s: RefCounted = c.sides[0]
	s._passives()
	for u: Dictionary in s.units:
		t.expect(u.aura_dmg == (D.stats("dragon").passive.aura.dmg if R.EATERS.has(u.kind) else 0.0), "a Dragon lifts who eats: %s" % u.kind)
