extends RefCounted
## Poison in rounds (sim/kit_plants_venom.gd). `t` is tests/rounds_check.gd, which runs this in its part `rules`.

const D := preload("res://sim/squad_defs.gd")
const Clash := preload("res://sim/clash.gd")
const Venom := preload("res://sim/kit_plants_venom.gd")
const Wild := preload("res://tests/packs/wild.gd")
const Bonds := preload("res://tests/packs/bonds.gd")


static func run(t: SceneTree) -> void:
	_bite(t)
	_givers(t)
	_cure(t)
	_marked(t)
	_tied(t)
	_burst(t)
	_seeds(t)
	_reaps(t)


## Two armies side by side: `ours` at 10, theirs two tiles on, with more health than anybody takes from them.
static func _by(t: SceneTree, ours: Array, theirs: Array) -> Clash:
	var c: Clash = Bonds._alone(t, ours, theirs)
	for u: Dictionary in c.sides[1].units:
		Wild._put(u, Vector2(12.0, 13.0))
		u.max_hp = 1e4
		u.hp = 1e4
	c._watch()
	c.sides[0]._fill_buckets()
	return c


static func _foe(c: Clash, i := 0) -> Dictionary:
	return c.sides[0].find(c.sides[1].units[i].id)


## Each stack takes the same every second, whatever armor and shield there is, does not fade, and kills.
static func _bite(t: SceneTree) -> void:
	var c := _by(t, [[0, "glaive_fern"]], [[0, "bear"]])
	var o: RefCounted = c.sides[1]
	var x: Dictionary = o.units[0]
	o.units = [x]
	x.max_bark = 100.0
	x.bark = 100.0
	x.aura_armor = 50.0
	Venom.add(c.sides[0], _foe(c), 10.0)
	for i in 2 * D.TICK_HZ:
		Venom.work(o)
	t.expect(absf(1e4 - x.hp - 20.0 * Venom.BITE) < 0.01 and x.bark == 100.0 and x.venom == 10.0, "ten stacks take ten a second (%.2f)" % (1e4 - x.hp))
	x.hp = 0.2
	Venom.work(o)
	t.expect(x.hp <= 0.0, "and kill")


## Whoever says so in its numbers gives it: with a blade, a shot, a blast and a rain, each as strong as its house.
static func _givers(t: SceneTree) -> void:
	for kind: String in ["glaive_fern", "nightthorn", "snaptrap", "maneater"]:
		var c := _by(t, [[0, kind]], [[0, "bear"]])
		var s: RefCounted = c.sides[0]
		var u: Dictionary = s.units[0]
		var x: Dictionary = c.sides[1].units[0]
		Wild._put(u, x.pos - Vector2(1.2, 0))
		u.cd = 0.0
		u.wind = 1.0
		s._attack(u, s.ustats(u), _foe(c))
		for i in 60:
			s._update_shots()
		t.expect(is_equal_approx(x.get("venom", 0.0), D.stats(kind).passive.venom * s.rank_power(u)), "a hit of a %s poisons (%s)" % [kind, x.get("venom")])
	for of: Array in [["burstpod", "nova_ball"], ["sporecaller", "storm"]]:
		var c := _by(t, [[0, of[0]]], [[0, "bear"]])
		var s: RefCounted = c.sides[0]
		var u: Dictionary = s.units[0]
		var x: Dictionary = c.sides[1].units[0]
		u.energy = 100.0
		var a: Dictionary = D.spell(D.stats(of[0]), of[1])
		s._use(u, x.pos, D.spells(D.stats(of[0])).find(a))
		for i in 6 * D.TICK_HZ:
			s._update_zones()
		t.expect(absf(x.get("venom", 0.0) - a.venom * s.rank_power(u)) < a.venom * 0.1, "so does the %s of a %s (%s)" % [of[1], of[0], x.get("venom")])


## Healing takes stacks off, by how much it heals.
static func _cure(t: SceneTree) -> void:
	var x := {"venom": 5.0}
	Venom.cure(x, 20.0)
	t.expect(is_equal_approx(x.venom, 5.0 - 20.0 * Venom.CURE), "healing takes some off")
	Venom.cure(x, 1000.0)
	t.expect(x.get("venom", 0.0) == 0.0, "and in the end all")
	var c: Clash = t.a_clash(t.a_town("stoker", [[0, "nurse"], [1, "wolf"]]), t.a_town("stoker", [[0, "bear"]]), 0.0)
	var s: RefCounted = c.sides[0]
	var nurse: Dictionary = Wild._of(s, "nurse")[0]
	var wolf: Dictionary = Wild._of(s, "wolf")[0]
	s.units = [nurse, wolf]
	Wild._put(wolf, nurse.pos)
	wolf.hp = 10.0
	wolf.venom = 5.0
	t.expect(s._heal(nurse, s.ustats(nurse)) and wolf.venom < 5.0, "whoever heals does it")


## On somebody an Ember Poppy has marked it counts twice.
static func _marked(t: SceneTree) -> void:
	var c := _by(t, [[0, "ember_poppy"]], [[0, "bear"]])
	var s: RefCounted = c.sides[0]
	for i in 12:
		s.tick += 1
		s._passives()
	var marked := 0
	for b: Dictionary in s.bugs:
		Venom.add(s, b, 1.0)
		marked += int(b.body.venom == Venom.MARKED)
	t.expect(marked >= 1 and marked < s.bugs.size() or s.bugs.size() == marked, "twice on the marked (%d of %d)" % [marked, s.bugs.size()])


## Those who are tied together have a part of each other's.
static func _tied(t: SceneTree) -> void:
	var c := _by(t, [[0, "glaive_fern"]], [[0, "wolf"]])
	var o: RefCounted = c.sides[1]
	for x: Dictionary in o.units.slice(0, 3):
		x.merge({"knot": 1, "knot_to": o.tick + 9, "knot_part": 0.5})
	Venom.add(c.sides[0], _foe(c), 4.0)
	t.expect(o.units[0].venom == 4.0 and o.units[1].venom == 2.0 and o.units[2].venom == 2.0 and o.units[3].get("venom", 0.0) == 0.0, "a part for each he is tied to")


## A Nightshade's blade takes all of it at once.
static func _burst(t: SceneTree) -> void:
	var c := _by(t, [[0, "nightshade"]], [[0, "bear"]])
	var s: RefCounted = c.sides[0]
	var x: Dictionary = c.sides[1].units[0]
	Venom.add(s, _foe(c), 10.0)
	Venom.burst(s, _foe(c), D.stats("nightshade").passive.bursts)
	t.expect(is_equal_approx(1e4 - x.hp, 10.0 * D.stats("nightshade").passive.bursts) and x.get("venom", 0.0) == 0.0, "all poison at once")


## Near a Bindweed the poison of the dead goes on to those around them; elsewhere it is gone.
static func _seeds(t: SceneTree) -> void:
	for by: String in ["bindweed", "glaive_fern"]:
		var p: Dictionary = D.stats("bindweed").passive.seeds
		var c := _by(t, [[0, by]], [[0, "wolf"]])
		var s: RefCounted = c.sides[0]
		var o: RefCounted = c.sides[1]
		var x: Dictionary = o.units[0]
		x.venom = 8.0
		x.hp = 0.0
		o._reap()
		c._watch()
		s._fill_buckets()
		Venom.work(s)
		var sick: Array = o.units.filter(func(v: Dictionary) -> bool: return v.get("venom", 0.0) > 0.0)
		t.expect(sick.size() == (mini(int(p.n), o.units.size()) if by == "bindweed" else 0) and sick.all(func(v: Dictionary) -> bool: return v.venom == 8.0 * p.part), "it passes on with a %s near (%d)" % [by, sick.size()])


## A Blight Lord is quicker for each of them who is poisoned.
static func _reaps(t: SceneTree) -> void:
	var p: Dictionary = D.stats("blight_lord").passive.reaps
	var c := _by(t, [[0, "blight_lord"]], [[0, "wolf"]])
	var s: RefCounted = c.sides[0]
	var u: Dictionary = s.units[0]
	Venom.add(s, _foe(c, 0), 1.0)
	Venom.add(s, _foe(c, 1), 9.0)
	Bonds._look(s, Venom.COUNT)
	t.expect(is_equal_approx(s.boon(u, "rate"), p.rate * 2.0), "quicker for two")
	for x: Dictionary in c.sides[1].units:
		x.venom = 0.0
	Bonds._look(s, Venom.COUNT)
	t.expect(is_zero_approx(s.boon(u, "rate")), "and no longer")
