extends RefCounted
## Every gimmick of data/squad/packs/beasts.heroes.json. `t` is squad_check.gd: its expect, empty, a_bug and run.

const D := preload("res://sim/squad_defs.gd")
const Squad := preload("res://sim/squad.gd")
const Pro := preload("res://sim/squad_pro.gd")
const Kit := preload("res://sim/kit_beasts_heroes.gd")
const B := preload("res://tests/kits/beasts.gd")


static func check(t: SceneTree) -> void:
	_meal(t)
	_tricks(t)
	_tailor(t)
	_shepherd(t)
	_matron(t)
	_frenzy(t)
	_pro(t)
	_ends(t)


static func _has(events: Array, type: String) -> Array:
	return events.filter(func(e: Dictionary) -> bool: return e.type == type)


## A fresh wave with a Devourer that has just swallowed a zombie of `kind`.
static func _fed(t: SceneTree, kind: String) -> Array:
	var sim := B._wave(t)
	var c: Vector2 = sim.rooms[2].centre
	var u := B._put(sim, "devourer", c)
	var b := B._still(t, sim, c + Vector2(2, 0), kind, D.BUGS[kind].hp)
	b.hp = b.max_hp * 0.3
	sim.step()
	sim.cast(u.id, b.pos, b.id)
	return [sim, u, c]


static func _meal(t: SceneTree) -> void:
	var a: Dictionary = D.stats("devourer").ability
	t.expect(D.BUGS.keys().all(func(k: String) -> bool: return a.tricks.has(k)), "there is a trick in every kind of zombie")
	var sim := B._wave(t)
	var c: Vector2 = sim.rooms[2].centre
	var u := B._put(sim, "devourer", c)
	u.hp = 300.0
	var far := B._still(t, sim, c + Vector2(a.reach + 1.5, 0), "runner")
	var brute := B._still(t, sim, c + Vector2(0, 2.5), "brute", 500.0)
	sim.step()
	t.expect(not sim.cast(u.id, far.pos, far.id) and u.ab <= 0.0, "a Devourer cannot reach a far zombie, and the cast is not spent")
	t.expect(not sim.cast(u.id, brute.pos, brute.id) and not sim.cast(u.id, brute.pos), "nor swallow a healthy brute")
	brute.hp = brute.max_hp * a.giant * 0.9
	var bloat := B._still(t, sim, c + Vector2(-2, 0), "bloater")
	sim.step()
	var kills := sim.kills
	sim.events.clear()
	var hp: float = u.hp
	t.expect(sim.cast(u.id, brute.pos, brute.id) and not brute in sim.bugs and sim.find(brute.id).is_empty() and sim.kills == kills + 1, "a badly hurt one goes down whole")
	t.expect(u.hp == hp + a.heal and _has(sim.events, "swallow").size() == 1 and u.trick.kind == "brute", "it heals and has the brute's trick")
	t.expect(not sim.cast(u.id, bloat.pos, bloat.id), "it has to digest first")
	u.ab = 0.0
	t.expect(sim.cast(u.id, bloat.pos, bloat.id) and u.trick.kind == "bloater" and sim.ustats(u).passive.armor == D.stats("devourer").passive.armor, "a new meal replaces the last")
	t.run(sim, 1.0)
	t.expect(sim.zones.is_empty() and sim.graves.is_empty(), "what it swallowed neither bursts nor can be raised")
	t.run(sim, a.time)
	t.expect(not u.has("trick") and not u.has("form") and not u.has("look") and sim.ustats(u) == D.stats("devourer") and u.size == 1.0, "a trick wears off after %s s" % a.time)


static func _tricks(t: SceneTree) -> void:
	var base: Dictionary = D.stats("devourer")
	for kind: String in base.ability.tricks:
		var q := _fed(t, kind)
		t.expect(q[1].get("trick", {}).get("kind", "") == kind and q[1].look == "devourer_" + kind and sim_ok(q[0], q[1]), "it takes the %s's trick" % kind)
	t.expect(base.speed == 3.3 and not base.get("air", false), "and its own stats stay as they were")
	# basic: heals.
	var got := _fed(t, "basic")
	got[1].hp = 200.0
	t.run(got[0], 2.0)
	t.expect(got[1].hp > 260.0, "a plain zombie's flesh heals it fast")
	# runner: speed.
	got = _fed(t, "runner")
	var slow := B._put(got[0], "devourer", got[2] + Vector2(0, 3))
	got[0].order([got[1].id], "move", got[2] + Vector2(-6, 0))
	got[0].order([slow.id], "move", got[2] + Vector2(-6, 3))
	t.run(got[0], 0.8)
	t.expect(got[2].x - got[1].pos.x > (got[2].x - slow.pos.x) * 1.5, "a runner's makes it run")
	# brute: armor.
	got = _fed(t, "brute")
	got[1].hp = 400.0
	got[0]._hurt_squad(got[1], 16.0)
	t.expect(is_equal_approx(got[1].hp, 400.0 - (16.0 - base.ability.tricks.brute.passive.armor)), "a brute's is armor")
	# slinger: reaches flyers.
	got = _fed(t, "slinger")
	var ghoul := B._still(t, got[0], got[2] + Vector2(5.5, 0), "ghoul")
	t.run(got[0], 1.5)
	t.expect(ghoul.hp < 1e6 and got[1].pos.distance_to(got[2]) < 0.1, "a slinger's hooks reach a flyer from where it stands")
	# spitter: splash at range.
	got = _fed(t, "spitter")
	var front := B._still(t, got[0], got[2] + Vector2(4.5, 0))
	var mate := B._still(t, got[0], got[2] + Vector2(5.4, 0.6))
	t.run(got[0], 1.5)
	t.expect(front.hp < 1e6 and mate.hp < 1e6, "a spitter's acid splashes from afar")
	# bloater: one bite bursts.
	got = _fed(t, "bloater")
	front = B._still(t, got[0], got[2] + Vector2(1.4, 0))
	mate = B._still(t, got[0], got[2] + Vector2(2.9, 1.2))
	t.run(got[0], 0.6)
	var bloat: Dictionary = base.ability.tricks.bloater.passive.bloat
	t.expect(is_equal_approx(1e6 - mate.hp, bloat.dmg) and not got[1].has("trick"), "a bloater's makes one bite burst, and is used up (%s)" % (1e6 - mate.hp))
	# seer: exposes.
	got = _fed(t, "seer")
	front = B._still(t, got[0], got[2] + Vector2(4.5, 0))
	t.run(got[0], 0.3)
	t.expect(front.get("expose_t", 0.0) > 0.0 and is_equal_approx(front.expose, base.ability.tricks.seer.passive.sight.more), "a seer's eye exposes zombies near it")
	# ghoul: wings, and down again in a room.
	got = _fed(t, "ghoul")
	t.expect(got[1].air, "a ghoul's lifts it off the ground")
	ghoul = B._still(t, got[0], got[2] + Vector2(1.3, 0), "ghoul")
	t.run(got[0], 1.0)
	t.expect(ghoul.hp < 1e6, "where it bites flyers")
	ghoul.hp = 0.0
	got[0].order([got[1].id], "move", Vector2(got[0].rooms[2].hi.x + 1.6, got[2].y))
	t.run(got[0], 3.0)
	var out: bool = got[0].room_at(got[1].pos) == -1
	got[1].trick.t = 0.01
	t.run(got[0], 0.5)
	t.expect(out and not got[1].air and got[0].room_at(got[1].pos) == got[1].room and got[1].room >= 0, "over a hall it comes down in the nearest room")
	# caller: raises.
	got = _fed(t, "caller")
	for i in 3:
		got[0].graves.append({"pos": got[2] + Vector2(-2, i), "tick": got[0].tick})
	t.run(got[0], 1.0)
	var up: Array = got[0].units.filter(func(v: Dictionary) -> bool: return v.has("husk"))
	t.expect(up.size() == int(base.ability.tricks.caller.passive.calls.n) and got[0].graves.size() == 1, "a caller's raises the fallen, on our side")
	# hulk: size and splash.
	got = _fed(t, "hulk")
	front = B._still(t, got[0], got[2] + Vector2(1.4, 0))
	mate = B._still(t, got[0], got[2] + Vector2(2.4, 1.2))
	t.run(got[0], 1.0)
	t.expect(got[1].size > 1.2 and mate.hp < 1e6, "a hulk's makes it huge, with fists for a crowd")


## The form is one of its kind's: nothing a unit needs is missing.
static func sim_ok(sim: Squad, u: Dictionary) -> bool:
	return D.stats(u.kind).keys().all(func(k: String) -> bool: return k == "cleave" or sim.ustats(u).has(k))


static func _tailor(t: SceneTree) -> void:
	var s: Dictionary = D.stats("flesh_tailor")
	var sim := B._wave(t)
	var c: Vector2 = sim.rooms[2].centre
	var u := B._put(sim, "flesh_tailor", c)
	var g := B._put(sim, "wolf", c + Vector2(-2, 0))
	g.order.type = "hold"
	u.cd = 1e6
	t.expect(not sim.cast(u.id, g.pos, g.id) and u.ab <= 0.0, "a Flesh Tailor with no scraps cannot sew")
	for q: Array in [["basic", 3.0], ["brute", 4.0], ["basic", s.passive.scraps.radius + 2.0]]:
		var b := B._still(t, sim, c + Vector2(0, -1).rotated(q[1] * 0.1) * q[1], q[0])
		b.hp = 0.0
	sim.events.clear()
	sim.step()
	t.expect(u.get("scraps", 0) == 1 + int(s.passive.scraps.heavy) and _has(sim.events, "scrap").size() == 2, "kills near it leave scraps, a heavy one more (%d)" % u.get("scraps", 0))
	t.expect(not sim.cast(u.id, u.pos, u.id), "it does not sew at itself")
	var foe := B._still(t, sim, c + Vector2(3, 3))
	t.expect(not sim.cast(u.id, foe.pos, foe.id), "nor at zombies")
	var hp: float = g.max_hp
	var dmg := sim.unit_stat(g, "dmg")
	t.expect(sim.cast(u.id, g.pos, g.id) and u.scraps == 0 and g.sewn == 5, "Q sews all of them onto one ally")
	t.expect(is_equal_approx(g.max_hp, hp + 5 * s.ability.hp) and g.hp == g.max_hp and is_equal_approx(sim.unit_stat(g, "dmg"), dmg * (1.0 + 5 * s.ability.dmg)) and g.size > 1.09, "which is tougher, hits harder and is bigger")
	sim._apply_effect("vigor")
	t.expect(is_equal_approx(g.max_hp, hp * (1.0 + D.EFFECTS.vigor.hp) + 5 * s.ability.hp) and g.hp > 0.0, "a bundle's health comes on top")
	u.scraps = int(s.passive.scraps.max)
	u.ab = 0.0
	sim.cast(u.id, g.pos)
	t.expect(g.sewn == int(s.ability.max) and u.scraps == 5 and is_equal_approx(g.size, 1.0 + s.ability.size * s.ability.max), "up to a limit; what is left over it keeps")
	u.ab = 0.0
	t.expect(not sim.cast(u.id, g.pos, g.id) and u.scraps == 5, "more will not hold")
	for i in 40:
		var b := B._still(t, sim, c + Vector2(1, 1))
		b.hp = 0.0
	sim.step()
	t.expect(u.scraps == int(s.passive.scraps.max), "its bag is full at %d" % int(s.passive.scraps.max))
	var ghost := B._put(sim, "thrall", c + Vector2(1, -1))
	ghost.expires = 5.0
	t.expect(not sim.can_take(u, s.ability, ghost), "nothing that is about to go is worth a stitch")


static func _shepherd(t: SceneTree) -> void:
	var h: Dictionary = D.stats("husk_shepherd").passive.herd
	var sim := B._wave(t)
	var c: Vector2 = sim.rooms[2].centre
	var u := B._put(sim, "husk_shepherd", c)
	u.cd = 1e6
	var small := B._still(t, sim, c + Vector2(2, 0), "basic", 150.0)
	var big := B._still(t, sim, c + Vector2(3, 2), "brute", 520.0)
	var far := B._still(t, sim, c + Vector2(-h.radius - 1.5, 0), "basic", 150.0)
	sim._fill_buckets()
	for b: Dictionary in [small, big, far]:
		sim._hurt_bug(b, 1e6)
	sim.step()
	var up: Array = sim.units.filter(func(v: Dictionary) -> bool: return v.has("husk"))
	t.expect(up.size() == 2 and up.any(func(v: Dictionary) -> bool: return v.kind == "thrall_brute") and up.all(func(v: Dictionary) -> bool: return v.husk == u.id), "zombies that fall near a Husk Shepherd get up on our side")
	t.expect(sim.graves.size() == 1, "and no caller can raise those again")
	var foe := B._still(t, sim, c + Vector2(4.5, 0))
	t.run(sim, 3.0)
	t.expect(foe.hp < 1e6, "they fight")
	var hp: float = foe.hp
	for v: Dictionary in up:
		v.pos = foe.pos + Vector2(-1.1, 0)
		v.expires = minf(v.expires, 0.05)
	sim.step()
	var booms := B._watch(sim, 0.5, "boom")
	t.expect(_has(booms, "boom").size() == 2 and booms.all(func(e: Dictionary) -> bool: return e.kind == "husk") and hp - foe.hp >= h.dmg * 2.0 and not up.any(func(v: Dictionary) -> bool: return v in sim.units), "then burst over the zombies round them")
	for i in 20:
		var b := B._still(t, sim, c + Vector2(1.0 + i % 5, i / 5 - 2.0))
		b.hp = 0.0
	sim.step()
	t.expect(sim.units.filter(func(v: Dictionary) -> bool: return v.has("husk")).size() == int(h.max), "%d at once" % int(h.max))
	t.run(sim, h.time + 0.3)
	t.expect(not sim.units.any(func(v: Dictionary) -> bool: return v.has("husk")), "none outlives its time")
	var bloat := B._still(t, sim, c + Vector2(2, 0), "bloater", 10.0)
	sim._hurt_bug(bloat, 100.0)
	sim.step()
	t.expect(not sim.units.any(func(v: Dictionary) -> bool: return v.has("husk")), "a bloater leaves nothing to get up")


static func _matron(t: SceneTree) -> void:
	var a: Dictionary = D.stats("brood_matron").ability
	var sim := B._wave(t)
	var c: Vector2 = sim.rooms[2].centre
	var u := B._put(sim, "brood_matron", c + Vector2(-4, 0))
	u.whip = 1e6
	var pack: Array = []
	for i in 9:
		pack.append(B._still(t, sim, c + Vector2(1.0 + i % 3, i / 3 - 1.0)))
	sim.step()
	t.expect(sim.cast(u.id, c + Vector2(2, 0)) and is_equal_approx(u.energy, D.ENERGY.start - a.energy + D.ENERGY.regen * Squad.DT), "a Brood Matron pays energy for a toss")
	t.expect(sim.zones.size() == int(a.n), "%d young in the air" % int(a.n))
	var booms := B._watch(sim, 2.0, "boom")
	t.expect(booms.size() == int(a.n) and booms.all(func(e: Dictionary) -> bool: return e.kind == "puffer") and pack.all(func(b: Dictionary) -> bool: return b.hp < 1e6), "each bursts in the crowd it lands in")
	sim.bugs.clear()
	u.energy = 100.0
	u.ab = 0.0
	sim.cast(u.id, c + Vector2(2, 0))
	t.run(sim, 1.5)
	var young: Array = sim.units.filter(func(v: Dictionary) -> bool: return v.kind == a.kind)
	t.expect(young.size() == int(a.n), "with nobody there they wait, alive")
	var late := B._still(t, sim, c + Vector2(5, 0))
	t.run(sim, 2.5)
	t.expect(late.hp < 1e6, "and roll at whoever comes")
	t.run(sim, a.life)
	t.expect(not sim.units.any(func(v: Dictionary) -> bool: return v.kind == a.kind), "but not for ever")
	# At a wall and in a hall they still come down on floor.
	u.energy = 100.0
	u.ab = 0.0
	sim.bugs.clear()
	u.pos = sim.rooms[2].lo + Vector2(1.5, 1.5)
	sim.cast(u.id, sim.rooms[2].lo + Vector2(-3, -3))
	t.run(sim, 1.5)
	t.expect(sim.units.all(func(v: Dictionary) -> bool: return sim.walkable(Vector2i(v.pos.floor()))), "thrown at rock, they land on floor")


static func _frenzy(t: SceneTree) -> void:
	var f: Dictionary = D.stats("brood_matron").passive.frenzy
	var sim := B._wave(t)
	var c: Vector2 = sim.rooms[2].centre
	var u := B._put(sim, "brood_matron", c + Vector2(-4, 0))
	var near := B._put(sim, "archer", c + Vector2(-5, 3))
	var far := B._put(sim, "guard", sim.rooms[0].centre, 0)
	var burner := B._put(sim, "flamer", sim.rooms[0].centre + Vector2(0, 2), 0)
	var rate := sim.unit_stat(far, "rate")
	var dps := sim.unit_stat(burner, "dmg")
	u.whip = 0.0
	for i in int(f.crowd) - 1:
		B._still(t, sim, c + Vector2(2.0 + i % 4, i / 4 - 1.0))
	t.expect(B._watch(sim, 1.0, "frenzy").is_empty() and not far.has("frenzy"), "no frenzy over a few zombies")
	B._still(t, sim, c + Vector2(2.0, 3.0))
	var cries := B._watch(sim, 1.0, "frenzy")
	t.expect(cries.size() == 1 and near.has("frenzy") and far.has("frenzy") and u.has("frenzy"), "a big fight whips up every ally on the map")
	t.expect(is_equal_approx(sim.unit_stat(far, "rate"), rate * (1.0 + f.rate)) and is_equal_approx(sim.haste(far), 1.0 + f.speed) and is_equal_approx(sim.unit_stat(burner, "dmg"), dps * (1.0 + f.rate)), "they attack and walk faster, and a flame burns hotter")
	Kit._spur(sim, far, f)
	t.expect(is_equal_approx(sim.unit_stat(far, "rate"), rate * (1.0 + f.rate)), "two do not add up")
	var late := B._put(sim, "guard", sim.rooms[0].centre + Vector2(2, 0), 0)
	sim.units.erase(u)
	t.run(sim, f.time + 0.1)
	t.expect(not far.has("frenzy") and sim.unit_stat(far, "rate") == rate and sim.haste(far) == 1.0 and sim.unit_stat(burner, "dmg") == dps and not late.has("frenzy"), "it ends for everyone, even with her gone")


## The scripted player uses all three.
static func _pro(t: SceneTree) -> void:
	var sim := B._wave(t)
	var c: Vector2 = sim.rooms[2].centre
	var d := B._put(sim, "devourer", c)
	var tailor := B._put(sim, "flesh_tailor", c + Vector2(-2, 1))
	B._put(sim, "brood_matron", c + Vector2(-4, 0))
	for i in 10:
		B._still(t, sim, c + Vector2(2.0 + i % 3 * 0.9, i / 3 * 0.9 - 1.0), "basic", 5000.0)
	tailor.scraps = 12
	var pro := Pro.new()
	var used := {}
	for i in 3 * Squad.TICK_HZ:
		pro.act(sim)
		for e: Dictionary in _has(sim.events, "cast"):
			used[e.ability] = true
		sim.events.clear()
		sim.step()
	t.expect(used.has("devour") and used.has("sew") and used.has("toss_young") and d.has("trick"), "a scripted player eats, sews and tosses: " + str(used.keys()))


## Husks and waiting young do not keep a round from ending.
static func _ends(t: SceneTree) -> void:
	var sim := B._wave(t)
	var c: Vector2 = sim.rooms[2].centre
	B._put(sim, "husk_shepherd", c)
	var b := B._still(t, sim, c + Vector2(2, 0), "basic", 10.0)
	sim._queue.clear()
	sim._hurt_bug(b, 100.0)
	t.run(sim, 0.2)
	t.expect(sim.state != "wave", "a round ends with husks still up")
	# Many of everything at once stays cheap enough and sound.
	sim = B._wave(t)
	for i in 12:
		B._put(sim, ["devourer", "flesh_tailor", "husk_shepherd", "brood_matron"][i % 4], c + Vector2(-5 + i % 4, i / 4 * 2.0 - 2.0))
	for i in 120:
		B._bug(t, sim, c + Vector2(3.0 + (i % 12) * 0.35, i / 12 * 0.8 - 3.5), D.BUGS.keys()[i % D.BUGS.size()], 200.0)
	var pro := Pro.new()
	for i in 12 * Squad.TICK_HZ:
		pro.act(sim)
		sim.events.clear()
		sim.step()
	t.expect(sim.units.all(func(v: Dictionary) -> bool: return is_finite(v.pos.x) and v.hp > 0.0) and sim.bugs.size() < 120, "a great brawl of them all runs sound (%d zombies left)" % sim.bugs.size())
