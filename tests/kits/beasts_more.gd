extends RefCounted
## Every gimmick of data/squad/packs/beasts.more.json. `t` is squad_check.gd: its expect, empty, a_bug and run.

const D := preload("res://sim/squad_defs.gd")
const Squad := preload("res://sim/squad.gd")
const Pro := preload("res://sim/squad_pro.gd")
const Kit := preload("res://sim/kit_beasts_more.gd")


static func check(t: SceneTree) -> void:
	_longneck(t)
	_whip_worm(t)
	_dart_wasp(t)
	_brood_egg(t)
	_plague_grub(t)
	_tunnel_worm(t)
	_pro(t)


## A wave in which nothing comes up by itself.
static func _wave(t: SceneTree) -> Squad:
	var sim: Squad = t.empty()
	sim.state = "wave"
	sim._queue = ["basic"]
	sim._spawn_t = 1e6
	sim._wave_t = 1e6
	return sim


static func _put(sim: Squad, kind: String, at: Vector2, room := 2) -> Dictionary:
	var u := sim._add_unit(kind, at, 1, room)
	for k: String in ["pos", "was", "last", "mark"]:
		u[k] = at
	u.order = sim._rest(at)
	return u


## A bug that stands still.
static func _still(t: SceneTree, sim: Squad, at: Vector2, kind := "basic", hp := 1e6) -> Dictionary:
	var b: Dictionary = t.a_bug(sim, at, hp)
	b.kind = kind
	b.stun = 1e6
	return b


static func _longneck(t: SceneTree) -> void:
	var s: Dictionary = D.stats("longneck")
	var walkers: Array = D.UNITS.keys().filter(func(k: String) -> bool: return D.UNITS[k].has("shop") and D.UNITS[k].speed > 0.0 and not D.UNITS[k].get("air", false))
	t.expect(walkers.all(func(k: String) -> bool: return D.UNITS[k].range <= s.range), "no troop shoots farther on foot than a longneck")
	t.expect(s.hp < D.stats("quillback").hp, "and few are thinner")
	var sim := _wave(t)
	var c: Vector2 = sim.rooms[2].centre
	var u := _put(sim, "longneck", c + Vector2(-5, 0))
	var foe := _still(t, sim, u.pos + Vector2(s.range + s.r + 0.3, 0))
	var bird := _still(t, sim, u.pos + Vector2(8.0, 1.0), "ghoul")
	sim.order([u.id], "hold")
	t.run(sim, 3.0)
	t.expect(foe.hp < 1e6 or bird.hp < 1e6, "it spits at bugs from that far")
	foe.hp = 0.0
	t.run(sim, 3.0)
	t.expect(bird.hp < 1e6 and u.pos == c + Vector2(-5, 0), "at flyers too, and stays put")
	sim._hurt_squad(u, 3.0 * (D.BUGS.basic.dmg + D.BUGS.basic.bonus.light))
	t.run(sim, 0.1)
	t.expect(not sim.units.has(u), "three bites and it is gone")


static func _whip_worm(t: SceneTree) -> void:
	var s: Dictionary = D.stats("whip_worm", true)
	var sim := _wave(t)
	var c: Vector2 = sim.rooms[2].centre
	var u := _put(sim, "whip_worm", c)
	var foe := _still(t, sim, c + Vector2(3.6, 0))
	t.run(sim, 3.0)
	t.expect(foe.hp == 1e6 and u.pos == c, "crawling, a whip worm does not fight")
	var side := _still(t, sim, c + Vector2(3.4, 1.4))
	var close := _still(t, sim, c + Vector2(1.5, 0.2))
	var brute := _still(t, sim, c + Vector2(4.2, -1.0), "brute")
	var behind := _still(t, sim, c + Vector2(-2.0, 0))
	var wide := _still(t, sim, c + Vector2(1.0, 3.4))
	var far := _still(t, sim, c + Vector2(s.range + s.r + 1.2, 0))
	var bird := _still(t, sim, c + Vector2(3.0, 0.4), "ghoul")
	t.expect(sim.set_mode(u.id, true) and u.shift > 0.0, "in battle it takes a moment to latch down")
	t.run(sim, s.mode.time - 0.2)
	t.expect(close.hp == 1e6, "and does not fight meanwhile")
	u.target = foe.id
	sim._hurt_bug(behind, 1e9)
	t.run(sim, 0.8)
	var hit: float = 1e6 - close.hp
	t.expect(hit > 0.0 and foe.hp == close.hp and side.hp == close.hp and brute.hp < 1e6, "its lash reaches everything in the arc at once (%s)" % hit)
	t.expect(is_equal_approx(hit, sim.unit_stat(u, "dmg")), "once a blow")
	t.expect(wide.hp == 1e6 and far.hp == 1e6 and bird.hp == 1e6, "but nothing beside it, beyond it or in the air")
	sim.order([u.id], "move", c + Vector2(-4, 0))
	t.run(sim, 1.0)
	t.expect(u.pos.distance_to(c) < 0.05, "latched down, it cannot walk")
	t.expect(sim.set_mode(u.id, false), "it can pull itself out")
	t.run(sim, s.mode.time + 0.1)
	for b: Dictionary in sim.bugs:
		b.hp = 0.0
	t.run(sim, 0.1)
	sim.order([u.id], "move", c + Vector2(-4, 0))
	t.run(sim, 3.0)
	t.expect(u.pos.distance_to(c + Vector2(-4, 0)) < 0.4 and sim.set_mode(u.id, true), "crawl elsewhere and latch down again")
	t.run(sim, s.mode.time + 0.1)
	foe = _still(t, sim, u.pos + Vector2(0, -3.0))
	t.run(sim, 3.0)
	t.expect(foe.hp < 1e6, "and fights there, whichever way they come")


static func _dart_wasp(t: SceneTree) -> void:
	var s: Dictionary = D.stats("dart_wasp")
	var span: float = s.passive.dive.range
	var sim: Squad = t.empty()
	sim.chips = 1000
	sim.menu = ["dart_wasp"]
	sim.buy("dart_wasp")
	t.expect(sim.units.size() == sim.rooms.size() * 3, "one buy of dart wasps gives every room three")
	sim = _wave(t)
	var c: Vector2 = sim.rooms[2].centre
	var u := _put(sim, "dart_wasp", c)
	var plain := _still(t, sim, c + Vector2(1.0, 0))
	t.run(sim, 2.0)
	t.expect(u.pos == c and plain.hp == 1e6, "a dart wasp leaves a plain zombie alone, however close")
	var out := _still(t, sim, c + Vector2(span + 2.0, 0), "brute")
	t.run(sim, 1.0)
	t.expect(u.pos == c, "and does not start for a brute out of reach")
	out.hp = 0.0
	var brute := _still(t, sim, c + Vector2(6.0, 1.0), "brute")
	var beside := _still(t, sim, brute.pos + Vector2(0, 1.2))
	var downs := 0
	for i in 4 * Squad.TICK_HZ:
		sim.events.clear()
		sim.step()
		downs += sim.events.filter(func(e: Dictionary) -> bool: return e.type == "down").size()
	t.expect(not sim.units.has(u) and downs == 1, "a brute in reach it dives at, and bursts once")
	t.expect(is_equal_approx(1e6 - brute.hp, (s.dmg + s.bonus.heavy) * D.ALLY_POWER - D.BUGS.brute.armor) and beside.hp == 1e6, "all of it on that one (%s)" % (1e6 - brute.hp))
	brute.hp = 0.0
	# Flyers, a move order, and Hold.
	u = _put(sim, "dart_wasp", c)
	var ghoul := _still(t, sim, c + Vector2(5.0, -2.0), "ghoul", D.BUGS.ghoul.hp)
	sim.order([u.id], "move", c + Vector2(-2.6, 3))
	t.run(sim, 0.7)
	t.expect(u.pos.x < c.x - 1.0 and ghoul.hp > 0.0, "a move order goes before the dive")
	t.run(sim, 3.5)
	t.expect(not sim.units.has(u) and ghoul.hp <= 0.0, "once there it dives at a ghoul")
	u = _put(sim, "dart_wasp", c)
	sim.order([u.id], "hold")
	ghoul = _still(t, sim, c + Vector2(4.0, 0), "ghoul", D.BUGS.ghoul.hp)
	t.run(sim, 2.0)
	t.expect(not sim.units.has(u) and ghoul.hp <= 0.0, "on Hold too")
	# No more wasps than it takes, and a cheated one goes home.
	sim = _wave(t)
	var swarm: Array = []
	for i in 6:
		swarm.append(_put(sim, "dart_wasp", c + Vector2(0, i * 0.6 - 1.5)))
	brute = _still(t, sim, c + Vector2(7.0, 0), "brute", D.BUGS.brute.hp)
	t.run(sim, 4.0)
	var need := ceili(D.BUGS.brute.hp / ((s.dmg + s.bonus.heavy) * D.ALLY_POWER - D.BUGS.brute.armor))
	t.expect(brute.hp <= 0.0 and sim.units.size() == 6 - need, "only as many go as it takes (%d left)" % sim.units.size())
	u = sim.units[0]
	var home: Vector2 = u.pos
	brute = _still(t, sim, c + Vector2(8.0, 0), "brute")
	t.run(sim, 0.5)
	t.expect(sim.units.any(func(v: Dictionary) -> bool: return v.order.type == "attack"), "they are off again at the next")
	brute.hp = 0.0
	t.run(sim, 4.0)
	t.expect(u.pos.distance_to(home) < 0.6 and sim.units.size() == 6 - need, "one whose prey is gone flies back")
	# Told to, it takes anything; and nothing stands it up to burst again.
	var grave := _put(sim, "grave_bloom", c + Vector2(-2, 0))
	grave.cd = 1e6
	plain = _still(t, sim, c + Vector2(3.0, 0))
	sim.order([u.id], "attack", plain.pos, plain.id)
	t.run(sim, 2.0)
	t.expect(is_equal_approx(1e6 - plain.hp, s.dmg * D.ALLY_POWER) and not sim.units.has(u) and grave.energy >= D.ENERGY.start, "ordered to, it spends itself on a plain one")


static func _brood_egg(t: SceneTree) -> void:
	var time: float = D.stats("brood_egg").passive.egg.time
	var pool := Kit.brood()
	t.expect(pool.size() >= 15 and not "brood_egg" in pool and pool.all(func(k: String) -> bool: return D.UNITS[k].pack == "beasts" and not D.CHAMPIONS.has(k) and not D.UNITS[k].get("hatch", false) and not D.UNITS[k].has("from")), "an egg holds any basic beast but an egg")
	var worth := 0.0
	for k: String in pool:
		worth += float(D.SHOP[k]) / pool.size()
	t.expect(worth > D.SHOP.brood_egg * 1.2, "worth more than the egg on average (%.0f)" % worth)
	var sim: Squad = t.empty()
	var c: Vector2 = sim.rooms[2].centre
	var eggs: Array = []
	for i in 6:
		eggs.append(sim._add_unit("brood_egg", c, 1, 2))
	t.run(sim, 10.0)
	var at: Array = eggs.map(func(u: Dictionary) -> Vector2: return u.pos)
	var tight := false
	for i in 6:
		for j in i:
			tight = tight or at[i].distance_to(at[j]) < 0.79
	t.expect(sim.units.size() == 6 and not tight and at.all(func(p: Vector2) -> bool: return sim.room_at(p) == 2), "eggs lie side by side and wait out the build phase")
	sim.order(eggs.map(func(u: Dictionary) -> int: return u.id), "move", c + Vector2(5, 0))
	t.run(sim, 1.0)
	t.expect(range(6).all(func(i: int) -> bool: return eggs[i].pos == at[i]), "they never move")
	sim.ready()
	t.run(sim, time - 0.2)
	t.expect(eggs.all(func(u: Dictionary) -> bool: return sim.units.has(u)), "the first wave does not open them at once")
	t.run(sim, 0.4)
	var young: Array = sim.units.filter(func(u: Dictionary) -> bool: return not u.has("expires")).map(func(u: Dictionary) -> String: return u.kind)
	t.expect(not eggs.any(func(u: Dictionary) -> bool: return sim.units.has(u)) and young.size() >= 6 and young.all(func(k: String) -> bool: return k in pool), "a moment later all have hatched: %s" % [young])
	var late := sim._add_unit("brood_egg", c, 1, 2)
	t.run(sim, time - 0.5)
	t.expect(sim.units.has(late), "one laid in battle takes as long")
	t.run(sim, 1.0)
	t.expect(not sim.units.has(late), "and then hatches too")
	# Broken before its time, and a passing copy.
	sim = _wave(t)
	sim.wave = 1
	var egg := _put(sim, "brood_egg", c)
	t.run(sim, time * 0.5)
	sim._hurt_squad(egg, 1e4)
	t.run(sim, time)
	t.expect(sim.units.is_empty(), "a broken egg hatches nothing")
	egg = _put(sim, "brood_egg", c)
	egg.expires = time + 2.0
	t.run(sim, time + 0.2)
	t.expect(not sim.units.is_empty() and sim.units.all(func(u: Dictionary) -> bool: return u.has("expires")), "out of a copy that will not last comes a troop that will not either")


static func _plague_grub(t: SceneTree) -> void:
	var a: Dictionary = D.stats("plague_grub").ability
	var sim := _wave(t)
	var c: Vector2 = sim.rooms[2].centre
	var grub := _put(sim, "plague_grub", c + Vector2(-4, 0))
	var foe := _still(t, sim, grub.pos + Vector2(-1.5, 0))
	var g := _put(sim, "bear", c)
	var out := _put(sim, "bear", c + Vector2(0, a.radius + 1.5))
	t.run(sim, 1.0)
	t.expect(foe.hp == 1e6, "a plague grub never attacks")
	grub.energy = a.energy - 1.0
	t.expect(not sim.cast(grub.id, c), "its breath needs energy")
	grub.energy = D.ENERGY.max
	t.expect(sim.cast(grub.id, c) and grub.energy <= D.ENERGY.max - a.energy, "it breathes a cloud on a spot")
	t.run(sim, 0.1)
	var bite := func(u: Dictionary) -> float:
		var was: float = u.hp
		sim._hurt_squad(u, 40.0)
		var lost: float = was - u.hp
		u.hp = u.max_hp
		return lost
	t.expect(is_equal_approx(bite.call(g), 40.0 * (1.0 - a.cut)) and is_equal_approx(bite.call(out), 40.0), "who stands in it takes half, who does not takes all")
	t.run(sim, a.cd)
	t.expect(sim.cast(grub.id, c + Vector2(0.5, 0)), "a second cloud can go over the first")
	t.run(sim, 0.1)
	t.expect(is_equal_approx(bite.call(g), 40.0 * (1.0 - a.cut)), "two are no better than one")
	sim.order([g.id], "move", c + Vector2(6, 0))
	t.run(sim, 2.5)
	t.expect(is_equal_approx(bite.call(g), 40.0), "one that walks out is as soft as ever")
	sim.order([g.id], "move", c)
	t.run(sim, 2.2)
	t.expect(is_equal_approx(bite.call(g), 40.0 * (1.0 - a.cut)), "and covered again once back")
	t.run(sim, a.time)
	t.expect(is_equal_approx(bite.call(g), 40.0) and sim.zones.is_empty(), "until the clouds are gone")


static func _tunnel_worm(t: SceneTree) -> void:
	var s: Dictionary = D.stats("tunnel_worm")
	t.expect(not "tunnel_worm" in D.basics() and not "dart_wasp" in D.basics(), "a tunnel worm takes troops across, so it is not for sale")
	var sim: Squad = t.empty()
	var c: Vector2 = sim.rooms[2].centre
	var d: Vector2 = sim.rooms[0].centre + Vector2(2, 2)
	var w := sim._add_unit("tunnel_worm", c, 1, 2)
	t.run(sim, 0.1)
	var stood: Vector2 = w.pos
	sim.order([w.id], "move", c + Vector2(5, 0))
	t.run(sim, 1.0)
	t.expect(w.pos == stood and sim.room_at(stood) == 2, "a tunnel worm stays where it lands")
	t.expect(not sim.cast(w.id, c + Vector2(3, 0)) and not sim.cast(w.id, Vector2(0.5, 0.5)), "its second mouth opens neither in its own room nor in rock")
	var g := _put(sim, "guard", c + Vector2(-4, 0))
	sim.order([g.id], "move", w.pos, w.id)
	t.run(sim, 2.0)
	t.expect(g.room == 2 and sim.units.has(g), "with one mouth there is nowhere to go")
	t.expect(sim.cast(w.id, d) and w.far_mouth.room == 0 and w.far_mouth.pos == d, "Q opens it on the floor of another room, however far")
	t.run(sim, s.ability.open + 0.1)
	# In at the worm, out at the hole: any faction, heroes too, but nobody who flies.
	var crowd: Array = [g]
	for k: String in ["wolf", "thornblade", "mammoth", "sage", "archer", "archer"]:
		crowd.append(_put(sim, k, c + Vector2(-4, crowd.size() - 3.0)))
	var bat := _put(sim, "bat", c + Vector2(-4, 4))
	sim.order(crowd.map(func(u: Dictionary) -> int: return u.id) + [bat.id], "move", w.pos, w.id)
	var under := 0.0
	for i in 7 * Squad.TICK_HZ:
		sim.step()
		sim.events.clear()
		for x: Dictionary in sim.away:
			under = maxf(under, x.time)
	t.expect(crowd.all(func(u: Dictionary) -> bool: return sim.units.has(u) and u.room == 0 and sim.room_at(u.pos) == 0 and u.pos.distance_to(d) < 4.0), "a right-click on the worm sends all on foot through: %s" % [crowd.map(func(u: Dictionary) -> int: return u.room)])
	t.expect(under > 0.0 and under < s.passive.maw.trip + 0.3 and bat.room == 2 and bat.pos.distance_to(w.pos) < 4.5, "the trip is short (%.1f s), and a flyer only comes near" % under)
	sim.order([g.id], "move", d + Vector2(-5, -2))
	t.run(sim, 3.0)
	t.expect(g.room == 0 and g.pos.distance_to(d + Vector2(-5, -2)) < 0.5, "they belong to that room now")
	# Back: from the room of the hole, by a click on either mouth.
	sim.order([g.id], "move", d + Vector2(0.4, 0))
	sim.order([crowd[1].id], "move", w.pos, w.id)
	t.run(sim, 7.0)
	t.expect(g.room == 2 and crowd[1].room == 2 and g.pos.distance_to(w.pos) < 3.5, "a click on either mouth brings them back")
	sim.order([g.id], "move", d)
	t.run(sim, 4.0)
	t.expect(g.room == 0, "and a click on the far one takes them there")
	var other := _put(sim, "guard", sim.rooms[4].centre, 4)
	sim.order([other.id], "move", w.pos, w.id)
	t.run(sim, 3.0)
	t.expect(other.room == 4, "from a third room there is no way in")
	# Queued, and orders that change on the way.
	sim.order([crowd[1].id], "move", c + Vector2(-5, 3))
	sim.order([crowd[1].id], "move", w.pos, w.id, true)
	t.run(sim, 9.0)
	t.expect(crowd[1].room == 0, "a queued order goes through as well")
	sim.order([crowd[1].id], "move", d)
	sim.order([crowd[1].id], "stop")
	t.run(sim, 1.0)
	t.expect(crowd[1].room == 0, "one told to stop stays")
	# Moving the mouth, and the worm's end, with somebody on the way.
	w.ab = 0.0
	t.expect(sim.cast(w.id, sim.rooms[1].centre) and w.far_mouth.room == 1, "Q again moves it")
	sim.order([other.id, g.id], "move", d)
	t.run(sim, 3.0)
	t.expect(g.room == 0 and sim.zones.filter(func(z: Dictionary) -> bool: return z.kind == "maw").size() == 1, "the old hole is gone")
	var last := _put(sim, "guard", w.pos + Vector2(-1.4, 0))
	sim.order([last.id], "move", w.pos, w.id)
	t.run(sim, 0.4)
	t.expect(sim.away.size() == 1, "(one is under way)")
	sim._hurt_squad(w, 1e6)
	t.run(sim, 3.0)
	t.expect(not sim.units.has(w) and sim.units.has(last) and last.room == 1 and not sim.zones.any(func(z: Dictionary) -> bool: return z.kind == "maw"), "when the worm dies both mouths close, and who was inside still comes out")
	# Zombies walk over the hole; two worms wear two marks; the round ends as ever.
	sim = _wave(t)
	w = _put(sim, "tunnel_worm", c)
	var x := _put(sim, "tunnel_worm", c + Vector2(0, 4))
	t.run(sim, 0.1)
	t.expect(w.brand != x.brand, "two worms are told apart")
	var way: Vector2 = sim.rooms[1].mouth + sim.rooms[1].into * 3.0
	sim.cast(w.id, way)
	t.run(sim, 2.0)
	var b: Dictionary = t.a_bug(sim, sim.rooms[1].mouth)
	b.kind = "basic"
	t.run(sim, 6.0)
	t.expect(sim.room_at(b.pos) <= 1 and b.pos.distance_to(way) > 1.0 and b.hp == 1e6, "a zombie walks over it and on")
	b.hp = 0.0
	sim._queue.clear()
	t.run(sim, 0.2)
	t.expect(sim.state != "wave" and sim.zones.is_empty() and sim.units.is_empty(), "the round ends with a mouth open")


## The scripted player latches its whip worms down, breathes clouds on whoever is bitten and opens the second mouth.
static func _pro(t: SceneTree) -> void:
	var sim: Squad = t.empty()
	var c: Vector2 = sim.rooms[2].centre
	var whip := sim._add_unit("whip_worm", c, 1, 2)
	var grub := sim._add_unit("plague_grub", c, 1, 2)
	var worm := sim._add_unit("tunnel_worm", c, 1, 2)
	for i in 5:
		sim._add_unit("bear", c, 1, 2)
	sim.chips = 0
	var pro := Pro.new()
	var cast := {}
	for i in 45 * Squad.TICK_HZ:
		pro.act(sim)
		if sim.state == "wave" and sim.tick % 600 == 0 and sim.bugs.size() < 60:
			for k in 12:
				var b: Dictionary = t.a_bug(sim, sim.rooms[2].mouth - sim.rooms[2].into * (1.0 + k / 4) + sim.rooms[2].into.orthogonal() * (k % 4 - 1.5), 400.0)
				b.cd = 0.0
		sim.step()
		for e: Dictionary in sim.events:
			if e.type == "cast":
				cast[e.ability] = true
		sim.events.clear()
		if cast.size() >= 2 and whip.moded:
			break
	t.expect(whip.moded, "a scripted player latches a whip worm down")
	t.expect(cast.has("murk") and cast.has("bore") and worm.has("far_mouth") and grub.kind == "plague_grub", "and uses the grub's breath and the worm's mouth: %s" % [cast.keys()])
