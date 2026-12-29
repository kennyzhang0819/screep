extends RefCounted
## Blood price in rounds (sim/kit_humans_blood.gd). `t` is tests/rounds_check.gd, which runs this in its part `rules`.

const D := preload("res://sim/squad_defs.gd")
const Clash := preload("res://sim/clash.gd")
const Blood := preload("res://sim/kit_humans_blood.gd")
const Wild := preload("res://tests/packs/wild.gd")
const Fort := preload("res://tests/packs/fort.gd")


static func run(t: SceneTree) -> void:
	_pays(t)
	_bomb(t)
	_hook(t)
	_double(t)
	_tithe(t)
	_shock(t)
	_rage(t)
	_healers(t)
	_stand(t)


static func _alone(t: SceneTree, ours: Array) -> Clash:
	var c: Clash = Fort._face(t, ours, [[0, "howitzer"]])
	for u: Dictionary in c.sides[0].units:
		Wild._put(u, Vector2(10, 13))
	c._watch()
	c.sides[0]._fill_buckets()
	return c


static func _hits(c: Clash, at: Vector2) -> Dictionary:
	var x: Dictionary = c.sides[1].units[0]
	c.sides[1].units = [x]
	x.max_hp = 1e5
	x.hp = 1e5
	Wild._put(x, at)
	c._watch()
	c.sides[0]._fill_buckets()
	return x


## Nobody pays his last health.
static func _pays(t: SceneTree) -> void:
	var c := _alone(t, [[0, "archer"]])
	var s: RefCounted = c.sides[0]
	var u: Dictionary = s.units[0]
	s._bleed(u, 10.0)
	t.expect(is_equal_approx(u.hp, u.max_hp - 10.0), "he pays")
	s._bleed(u, 1e6)
	t.expect(u.hp == 1.0, "and never the last of it")


## A Raider pays for each bomb it throws.
static func _bomb(t: SceneTree) -> void:
	var p: Dictionary = D.stats("raider").passive.toss
	var c := _alone(t, [[0, "raider"]])
	var s: RefCounted = c.sides[0]
	var u: Dictionary = s.units[0]
	s.units = [u]
	_hits(c, u.pos + Vector2(4.0, 0))
	for i in 3:
		s.tick += 1
		s._passives()
	t.expect(s.shots.size() == 1 and is_equal_approx(u.hp, u.max_hp - p.pays * s.rank_power(u)), "a bomb costs him health (%s)" % (u.max_hp - u.hp))


## A Harpooner pays for his hook, and has none left to throw when he is too low for it.
static func _hook(t: SceneTree) -> void:
	var a: Dictionary = D.stats("harpooner").ability
	var c := _alone(t, [[0, "harpooner"]])
	var s: RefCounted = c.sides[0]
	var u: Dictionary = s.units[0]
	var x := _hits(c, u.pos + Vector2(7.0, 0))
	var cost: float = a.pays * s.rank_power(u)
	t.expect(s.cast(u.id, x.pos) and is_equal_approx(u.hp, u.max_hp - cost), "a hook costs him health")
	u.erase("reel")
	u.order = s._rest(u.pos)
	u.ab = 0.0
	u.hp = cost
	t.expect(not s.cast(u.id, x.pos) and u.hp == cost, "and he must have it")


## A Rover shoots twice for health, once without.
static func _double(t: SceneTree) -> void:
	var p: Dictionary = D.stats("rover").passive.twice
	for low: bool in [false, true]:
		var c := _alone(t, [[0, "rover"]])
		var s: RefCounted = c.sides[0]
		var u: Dictionary = s.units[0]
		_hits(c, u.pos + Vector2(5.0, 0))
		if low:
			u.hp = 1.5
		var had: float = u.hp
		u.cd = 0.0
		u.wind = 1.0
		s._attack(u, s.ustats(u), s.bugs[0])
		t.expect(s.shots.size() == (1 if low else 2) and is_equal_approx(had - u.hp, 0.0 if low else p.pays * s.rank_power(u)), "a Rover with %s health shoots %d times" % [had, s.shots.size()])


## A Warden heals by what others near him pay.
static func _tithe(t: SceneTree) -> void:
	var p: Dictionary = D.stats("warden").passive.tithe
	var c := _alone(t, [[0, "warden"], [1, "howitzer"]])
	var s: RefCounted = c.sides[0]
	var w: Dictionary = Fort._of(s, "warden")[0]
	var h: Dictionary = Fort._of(s, "howitzer")[0]
	w.hp = 100.0
	s._bleed(h, 20.0)
	t.expect(is_equal_approx(w.hp, 100.0 + 20.0 * p.share), "a part of it")
	Wild._put(h, w.pos + Vector2(p.radius + 1.0, 0))
	s._bleed(h, 20.0)
	t.expect(is_equal_approx(w.hp, 100.0 + 20.0 * p.share), "not from far away")


## A Prowler shocks when somebody near him pays, and when he is hit at all.
static func _shock(t: SceneTree) -> void:
	var c := _alone(t, [[0, "prowler"], [1, "howitzer"]])
	var s: RefCounted = c.sides[0]
	var u: Dictionary = Fort._of(s, "prowler")[0]
	s.units = [u, Fort._of(s, "howitzer")[0]]
	var x := _hits(c, u.pos + Vector2(1.5, 0))
	s._bleed(s.units[1], 5.0)
	t.expect(x.hp < 1e5, "for what another pays")
	var had: float = x.hp
	s._hurt_squad(u, 5.0)
	t.expect(x.hp == had, "not again at once")
	u.jolt_at = 0
	s._hurt_squad(u, 5.0)
	t.expect(x.hp < had, "and for a shot")


## A Flamer burns harder the less he has left.
static func _rage(t: SceneTree) -> void:
	var more: float = D.stats("flamer").passive.rage.dmg
	var c := _alone(t, [[0, "flamer"]])
	var s: RefCounted = c.sides[0]
	var u: Dictionary = s.units[0]
	for k: float in [1.0, 0.25, 0.75]:
		u.hp = u.max_hp * k
		s._passives()
		t.expect(is_equal_approx(s.boon(u, "dmg"), more * (1.0 - k)), "at %s of his health" % k)


## A Medic heals the badly hurt faster, an Ambulance leaves a part of what it heals as a shield.
static func _healers(t: SceneTree) -> void:
	var c := _alone(t, [[0, "medic"], [1, "ambulance"], [2, "archer"]])
	var s: RefCounted = c.sides[0]
	var medic: Dictionary = Fort._of(s, "medic")[0]
	var amb: Dictionary = Fort._of(s, "ambulance")[0]
	var x: Dictionary = Fort._of(s, "archer")[0]
	s.units = [medic, amb, x]
	x.max_hp = 1000.0
	var got: Array = []
	for k: float in [0.9, 0.1]:
		x.hp = 1000.0 * k
		s._heal(medic, s.ustats(medic))
		got.append(x.hp - 1000.0 * k)
	var more: float = D.stats("medic").passive.rushes.more
	t.expect(is_equal_approx(got[1] / got[0], (1.0 + more * 0.9) / (1.0 + more * 0.1)), "the worse the faster (%s)" % [got])
	x.hp = 500.0
	x.heal_tick = -9
	s._heal(amb, s.ustats(amb))
	t.expect(is_equal_approx(x.ward, (x.hp - 500.0) * D.stats("ambulance").passive.swathes.share) and x.ward_t > 0.0, "and a shield")


## A Thunderer fights on for a while after he has fallen, once, and stays if somebody heals him.
static func _stand(t: SceneTree) -> void:
	var time := roundi(D.stats("thunderer").passive.stands.time * D.TICK_HZ)
	for healed: bool in [false, true]:
		var c := _alone(t, [[0, "thunderer"]])
		var s: RefCounted = c.sides[0]
		var u: Dictionary = s.units[0]
		s._hurt_squad(u, INF)
		s._reap()
		s._hurt_squad(u, 1e6)
		t.expect(u in s.units and u.hp == 1.0, "he stands, and nothing hurts him")
		if healed:
			u.hp = 200.0
		for i in time + 2:
			s.tick += 1
			s._passives()
		s._reap()
		t.expect((u in s.units) == healed, "he falls in the end" if not healed else "not if he was healed")
		s._hurt_squad(u, INF)
		s._reap()
		t.expect(not u in s.units, "and does it once")
