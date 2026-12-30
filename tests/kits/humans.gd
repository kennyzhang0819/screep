extends RefCounted
## Every gimmick of the humans in docs/units/kits.md. `t` is squad_check.gd: its expect, empty, a_bug and run.

const Squad := preload("res://sim/squad.gd")
const D := preload("res://sim/squad_defs.gd")
const Pro := preload("res://sim/squad_pro.gd")


static func check(t: SceneTree) -> void:
	_raider(t)
	_snapmine(t)
	_hacker(t)
	_ambulance(t)
	_skyhawk(t)
	_bomber(t)
	_chopper(t)
	_cruiser(t)
	_nuke(t)
	_pro(t)


## A wave in which nothing comes up by itself.
static func _wave(t: SceneTree) -> Squad:
	var sim: Squad = t.empty()
	_fight(sim)
	return sim


static func _fight(sim: Squad) -> void:
	sim.state = "wave"
	sim._queue = ["basic"]
	sim._spawn_t = 1e6
	sim._wave_t = 1e6
	for u: Dictionary in sim.units:
		if u.order.type != "hold":
			u.order = sim._rest(u.pos)


## A bug that stands still.
static func _still(t: SceneTree, sim: Squad, at: Vector2, hp := 1e6, kind := "basic") -> Dictionary:
	var b: Dictionary = t.a_bug(sim, at, hp)
	b.kind = kind
	b.stun = 1e6
	return b


## A unit exactly at `at`.
static func _put(sim: Squad, kind: String, at: Vector2, room: int) -> Dictionary:
	var u := sim._add_unit(kind, at, 1, room)
	u.pos = at
	u.was = at
	u.last = at
	u.mark = at
	u.order = sim._rest(at)
	return u


## Steps for `seconds`, gathering every event.
static func _watch(sim: Squad, seconds: float) -> Array:
	var out: Array = []
	for i in int(seconds * Squad.TICK_HZ):
		sim.step()
		out.append_array(sim.events)
		sim.events.clear()
	return out


static func _of(events: Array, type: String) -> Array:
	return events.filter(func(e: Dictionary) -> bool: return e.type == type)


static func _raider(t: SceneTree) -> void:
	var toss: Dictionary = D.stats("raider").passive.toss
	var sim := _wave(t)
	var c: Vector2 = sim.rooms[2].centre
	var u := _put(sim, "raider", c, 2)
	var b := _still(t, sim, c + Vector2(3, 0))
	var brute := _still(t, sim, c + Vector2(3.4, 0.9), 1e6, "brute")
	var was: Array = [b.pos, brute.pos]
	var seen := _watch(sim, 1.5)
	t.expect(_of(seen, "toss").size() == 1 and _of(seen, "fling").size() == 2, "a raider lobs one charge by itself")
	t.expect(b.pos.x - was[0].x > toss.push * 0.6 and b.hp <= 1e6 - toss.dmg, "and it throws bugs back and hurts them (%.2f)" % (b.pos.x - was[0].x))
	t.expect(brute.pos.distance_to(was[1]) > 0.3 and brute.pos.distance_to(was[1]) < b.pos.distance_to(was[0]), "a brute not as far")
	seen = _watch(sim, toss.every - 2.0)
	t.expect(_of(seen, "toss").is_empty(), "the next charge takes a while")
	# Over a wall into the next area.
	sim = _wave(t)
	u = _put(sim, "raider", Vector2(sim.rooms[2].hi.x - 1.0, c.y), 2)
	var over: Vector2 = Vector2(sim.rooms[3].lo.x + 1.0, sim.rooms[3].centre.y)
	var from: Vector2 = u.pos
	t.expect(sim.cast(u.id, over), "Q leaps in battle")
	t.expect(u.pos.distance_to(from) > 1.0 and sim.room_at(u.pos) == u.room and u.ab > 0.0, "and lands on floor it can stand on")
	var ledge: Squad = t.fresh(1, [], "pillars")
	ledge.units.clear()
	var rock := Vector2(-1, -1)
	for y in ledge.size.y:
		for x in range(3, ledge.size.x - 3):
			var p := Vector2(x + 0.5, y + 0.5)
			var a := ledge.room_at(p - Vector2(1, 0))
			if rock.x < 0.0 and a >= 0 and not ledge.walkable(Vector2i(x, y)) and ledge.room_at(p + Vector2(2, 0)) == a:
				rock = p
	t.expect(rock.x >= 0.0, "the pillars room has a rock to leap over")
	u = _put(ledge, "raider", rock - Vector2(1, 0), ledge.room_at(rock - Vector2(1, 0)))
	t.expect(ledge.cast(u.id, rock + Vector2(2, 0)) and u.pos.distance_to(rock + Vector2(2, 0)) < 0.1, "a raider leaps straight over rock")
	# Rest.
	sim = _wave(t)
	u = _put(sim, "raider", c, 2)
	var rest: Dictionary = D.stats("raider").passive.rest_regen
	u.hp = 40.0
	t.run(sim, 0.2)
	sim._hurt_squad(u, 10.0)
	var low: float = u.hp
	t.run(sim, rest.after - 0.3)
	t.expect(u.hp == low, "a raider that was just hit does not heal")
	t.run(sim, 2.3)
	t.expect(absf(u.hp - low - rest.hp * 2.0) < 1.0, "left alone it heals fast (%.1f)" % (u.hp - low))
	sim._hurt_squad(u, 5.0)
	low = u.hp
	t.run(sim, 1.0)
	t.expect(u.hp == low, "and a hit stops that")


static func _snapmine(t: SceneTree) -> void:
	var set_: Dictionary = D.stats("snapmine", true)
	var sim: Squad = t.empty()
	var c: Vector2 = sim.rooms[2].centre
	var m := _put(sim, "snapmine", c, 2)
	var far := _still(t, sim, c + Vector2(4, 0))
	t.run(sim, 1.5)
	t.expect(far.hp == far.max_hp and sim.shots.is_empty(), "a snap mine above ground is harmless")
	sim.order([m.id], "attack", far.pos, far.id)
	t.run(sim, 1.0)
	t.expect(far.hp == far.max_hp, "even when told to attack")
	sim.bugs.clear()
	sim._index()
	m.pos = c
	t.expect(sim.set_mode(m.id, true) and m.moded and sim.under(m) and sim.hidden(m), "burrowed in the build phase it is under the floor and has stealth")
	# Allies walk over it, and stand on it.
	var g := _put(sim, "guard", c + Vector2(-3, 0), 2)
	var top := INF
	sim.order([g.id], "move", c + Vector2(3, 0))
	for i in 240:
		sim.step()
		top = minf(top, g.pos.distance_to(m.pos))
	t.expect(g.pos.distance_to(c + Vector2(3, 0)) < 0.35 and top < 0.1, "an ally walks straight over it (%.2f)" % top)
	sim.order([g.id], "move", c)
	t.run(sim, 3.0)
	t.expect(g.pos.distance_to(c) < 0.3 and m.pos == c, "and stands on it without moving it")
	sim.units.erase(g)
	sim._index()
	# Bugs go for it, and do half as much to it.
	sim.state = "wave"
	sim._queue = ["basic"]
	sim._spawn_t = 1e6
	m.cd = 0.0
	var b: Dictionary = t.a_bug(sim, c + Vector2(2.0, 0))
	b.cd = 0.0
	var whole: float = m.hp
	for i in 300:
		m.wind = 0.0 # loaded, but never let off
		sim.step()
		if m.hp < whole:
			break
	t.expect(b.target == m.id and is_equal_approx(whole - m.hp, (D.BUGS.basic.dmg + D.BUGS.basic.bonus.light) * (1.0 - D.STEALTH)), "a bug bites it for half its damage (%s)" % [whole - m.hp])
	m.hp = m.max_hp
	# One missile homes on its bug and splashes; then the long reload.
	sim.bugs.clear()
	sim._index()
	m.cd = 0.0
	b = _still(t, sim, c + Vector2(5, 0))
	var mate := _still(t, sim, c + Vector2(5, 2.9))
	var out := _still(t, sim, c + Vector2(5, -3))
	while sim.shots.is_empty() and sim.tick < 100000:
		sim.step()
	var shot: Dictionary = sim.shots[0]
	var aim: Dictionary = sim.find(shot.target)
	aim.pos = c + Vector2(4.5, 1.9)
	sim.events.clear()
	var seen := _watch(sim, 1.0)
	var booms := _of(seen, "boom")
	t.expect(aim.id == b.id and booms.size() == 1 and booms[0].pos.distance_to(b.pos) < 0.1 and b.hp <= 1e6 - set_.dmg, "its missile follows the bug it was sent at")
	t.expect(mate.hp < 1e6 and out.hp == 1e6, "and bursts on those beside it only")
	t.expect(1.0 / set_.rate > 8.0 and 1.0 / set_.rate < 29.0, "the reload is long, but shorter than its source's")
	seen = _watch(sim, 1.0 / set_.rate - 2.0)
	t.expect(_of(seen, "shoot").is_empty(), "nothing is fired while it reloads")
	seen = _watch(sim, 2.0)
	t.expect(_of(seen, "shoot").size() == 1, "then the next one goes")
	# Switched during a wave.
	sim = _wave(t)
	m = _put(sim, "snapmine", c, 2)
	b = _still(t, sim, c + Vector2(4, 0))
	t.expect(sim.set_mode(m.id, true) and not m.moded, "in a wave digging in takes a moment")
	t.run(sim, D.stats("snapmine").mode.time - 0.2)
	t.expect(b.hp == 1e6 and not sim.hidden(m), "in which it has no stealth and is harmless")
	t.run(sim, 1.5)
	t.expect(m.moded and sim.under(m) and b.hp < 1e6, "then it fires")
	t.expect(m.cd > 0.0 and sim.undetected(m), "and its shot does not give it away")
	m.max_hp = 1000.0
	m.hp = 1000.0
	var biter: Dictionary = t.a_bug(sim, c + Vector2(1.5, 0))
	biter.cd = 0.0
	t.run(sim, 3.0)
	t.expect(m.hp < m.max_hp, "and a bug goes for it")
	sim.bugs.erase(biter)
	sim._index()
	m.hp = m.max_hp
	m.cd = 0.02
	b.pos = c + Vector2(9, 0)
	t.run(sim, 0.2)
	t.expect(sim.hidden(m), "it has stealth all along")
	b.pos = c + Vector2(4, 0)
	t.expect(sim.set_mode(m.id, false), "and it can come up again")
	t.run(sim, D.stats("snapmine").mode.time + 0.1)
	var left: float = b.hp
	t.run(sim, 1.0 / set_.rate + 1.0)
	t.expect(not sim.hidden(m) and b.hp == left, "without stealth and harmless once more")


static func _hacker(t: SceneTree) -> void:
	var a: Dictionary = D.stats("hacker").ability
	var sim: Squad = t.empty()
	var c: Vector2 = sim.rooms[2].centre
	var h := _put(sim, "hacker", c, 2)
	var b := _still(t, sim, c + Vector2(2, 0))
	sim.order([h.id], "attack", b.pos, b.id)
	var seen := _watch(sim, 1.0)
	t.expect(h.air and _of(seen, "shoot").is_empty() and h.target == -1 and b.hp == 1e6, "a hacker flies and never attacks")
	h.energy = 100.0
	_fight(sim)
	t.expect(sim.cast(h.id, c + Vector2(0, 2)) and sim.turrets.size() == 1, "Q drops an auto-gun in battle")
	t.expect(absf(h.energy - (100.0 - a.energy)) < 0.01, "for energy")
	var g: Dictionary = sim.turrets[0]
	t.expect(g.kind == "autogun" and sim.room_at(g.pos) == 2 and g.pos.distance_to(c + Vector2(0, 2)) < 1.0, "where it was pointed")
	seen = _watch(sim, 2.0)
	t.expect(b.hp < 1e6 - 40.0 and _of(seen, "shoot").all(func(e: Dictionary) -> bool: return e.kind == "autogun"), "the gun shoots by itself")
	h.energy = 0.0
	seen = _watch(sim, a.life - 1.8)
	t.expect(sim.turrets.is_empty() and _of(seen, "gone").size() == 1, "and falls when its time is up")
	t.expect(_of(_watch(sim, 5.0), "place").is_empty() and h.energy > a.energy, "a hacker sets no new one by itself")
	sim = t.empty()
	h = _put(sim, "hacker", c, 2)
	for i in 5:
		h.energy = 100.0
		h.ab = 0.0
		sim.cast(h.id, c + Vector2(-2 + i, 2))
	t.expect(sim.turrets.size() == int(a.max), "it keeps up only so many guns")
	# Over another area it serves that one.
	h.energy = 100.0
	sim.turrets.clear()
	sim.order([h.id], "move", sim.rooms[1].centre)
	t.run(sim, 8.0)
	h.ab = 0.0
	t.expect(h.pos.distance_to(sim.rooms[1].centre) < 0.5 and sim.cast(h.id, h.pos) and sim.room_at(sim.turrets[0].pos) == 1, "a hacker that flew to another area sets its gun there")


static func _ambulance(t: SceneTree) -> void:
	var sim: Squad = t.empty()
	var c: Vector2 = sim.rooms[2].centre
	var h := _put(sim, "ambulance", c, 2)
	var g := _put(sim, "guard", c + Vector2(2, 0), 2)
	h.hp = 50.0
	g.hp = 100.0
	_fight(sim)
	t.run(sim, 2.0)
	t.expect(g.hp > 100.0 + D.stats("ambulance").dmg and h.hp == 50.0, "an ambulance heals others and not itself")
	sim.state = "build"
	var crew: Array = [g]
	for i in 5:
		crew.append(_put(sim, "archer", c + Vector2(-1.5 + i * 0.7, 2), 2))
	sim.order(crew.map(func(u: Dictionary) -> int: return u.id), "board", h.pos, h.id)
	t.run(sim, 5.0)
	t.expect(h.cargo.size() == int(D.stats("ambulance").carry), "it carries four troops (%d)" % h.cargo.size())
	for u: Dictionary in sim.units:
		if u.id != h.id:
			u.hp = u.max_hp * 0.5
	sim.order([h.id], "move", sim.rooms[1].centre)
	t.run(sim, 9.0)
	t.expect(h.pos.distance_to(sim.rooms[1].centre) < 0.5, "and flies off even with hurt ones about")
	var riders: Array = h.cargo.duplicate()
	riders[0].hp = 20.0
	t.expect(sim.unload(h.id) and riders.all(func(u: Dictionary) -> bool: return u.room == 1), "they get out in the area under it")
	t.run(sim, 2.0)
	t.expect(riders[0].hp > 30.0, "where it heals them")


static func _skyhawk(t: SceneTree) -> void:
	var up: Dictionary = D.stats("skyhawk")
	var down: Dictionary = D.stats("skyhawk", true)
	t.expect(up.range > down.range and up.rate < down.rate and up.bonus.has("heavy") and not up.bonus.has("light") and down.bonus.has("light") and not down.bonus.has("heavy"), "a skyhawk's two forms differ in range, rate and what they are for")
	var sim := _wave(t)
	var c: Vector2 = sim.rooms[2].centre
	var u := _put(sim, "skyhawk", c, 2)
	var b := _still(t, sim, c + Vector2(up.range + 0.8, 0), 1e6, "brute")
	var seen := _watch(sim, 1.0 / up.rate)
	t.expect(u.air and _of(seen, "shoot").size() == 1 and _of(seen, "hit").size() == 2, "in the air it fires two missiles at once from very far")
	b.pos = c + Vector2(1.4, 0)
	b.kind = "basic"
	b.stun = 0.0
	b.cd = 0.0
	var g := _put(sim, "guard", c + Vector2(1.4, 1.2), 2)
	g.hp = 1e6
	t.run(sim, 1.0)
	t.expect(b.target == g.id, "with a guard about bugs leave the flyer alone")
	sim.units.erase(g)
	sim.bugs.clear()
	sim._index()
	t.expect(sim.set_mode(u.id, true) and u.air, "landing in a wave takes time")
	t.run(sim, up.mode.time + 0.1)
	t.expect(not u.air and sim.room_at(u.pos) == 2, "then it stands on the ground of its area")
	b = t.a_bug(sim, c + Vector2(2.4, 0))
	b.cd = 0.0
	var had: float = u.hp
	t.run(sim, 1.5)
	t.expect(b.target == u.id and u.hp < had and b.hp < 1e6 and b.pos.distance_to(u.pos) > 0.9, "bugs go for it as for any ground body, and it is solid to them")
	seen = _watch(sim, 2.0)
	t.expect(_of(seen, "shoot").size() >= 3, "the walker's gun is fast")
	sim.bugs.clear()
	sim._index()
	var there := c + Vector2(-2.5, 1.0)
	sim.order([u.id], "move", there)
	t.run(sim, 2.0)
	t.expect(not u.air and u.moded and u.pos.distance_to(there) < 0.5, "and it walks where it is told")
	t.expect(sim.set_mode(u.id, false), "it takes off again")
	t.run(sim, up.mode.time + 0.1)
	t.expect(u.air, "and flies")
	# Landing over rock puts it down on the nearest area's floor.
	sim = t.empty()
	u = _put(sim, "skyhawk", (sim.rooms[2].hi + sim.rooms[3].lo) / 2.0 + Vector2(0.8, -5), 0)
	var from: Vector2 = u.pos
	t.expect(sim.set_mode(u.id, true) and not u.air and sim.room_at(u.pos) == u.room and u.room in [2, 3] and u.pos.distance_to(from) < 6.0, "it lands in the area nearest it, never on rock")


static func _bomber(t: SceneTree) -> void:
	var s: Dictionary = D.stats("bomber", true)
	var ring: Dictionary = D.stats("bomber").mode.circle
	t.expect(s.circle.radius == ring.radius and s.range >= ring.reach + ring.radius - s.r, "a bomber's reach covers its whole circle")
	var sim: Squad = t.empty()
	var c: Vector2 = sim.rooms[2].centre
	var u := _put(sim, "bomber", c, 2)
	var pair: Array = [_still(t, sim, c + Vector2(3, 0)), _still(t, sim, c + Vector2(3, 1.0))]
	t.run(sim, 1.0)
	t.expect(u.air and pair[0].hp < 1e6 and pair[1].hp < 1e6, "in the air its shots splash")
	sim.bugs.clear()
	sim.shots.clear()
	sim._index()
	t.expect(sim.set_mode(u.id, true, c + Vector2(20, 0)) and absf(u.mark.x - c.x - ring.reach) < 0.01, "the circle goes where it is put, within reach")
	t.expect(sim.set_mode(u.id, true, c + Vector2(ring.reach, 0)) and u.moded, "and can be put elsewhere")
	_fight(sim)
	var beside := _still(t, sim, c + Vector2(0.9, 0))
	var edge := _still(t, sim, u.mark + Vector2(ring.radius + 0.75, 0))
	t.run(sim, 3.0)
	t.expect(beside.hp == 1e6 and edge.hp == 1e6, "it ignores what is outside, even right beside it")
	var inside := _still(t, sim, u.mark + Vector2(ring.radius + 0.4, 0), 5e5)
	var near := _still(t, sim, inside.pos - Vector2(1.0, 0), 4e5)
	t.run(sim, 1.0 / s.rate)
	t.expect(inside.hp <= 5e5 - s.dmg and near.hp == 4e5 and beside.hp == 1e6, "inside, to the far edge, it hits one bug and very hard")
	t.expect(sim.set_mode(u.id, true, c + Vector2(-4, 0)) and u.mark.distance_to(c + Vector2(-4, 0)) < 0.01, "in battle the circle can be moved too")
	t.run(sim, 0.5)
	var held: float = inside.hp
	t.run(sim, 2.0)
	t.expect(inside.hp == held, "and the old place is safe")
	t.expect(sim.set_mode(u.id, false), "it packs up")
	t.run(sim, D.stats("bomber").mode.time + 1.5)
	t.expect(beside.hp < 1e6, "and shoots around itself again")


static func _chopper(t: SceneTree) -> void:
	var a: Dictionary = D.stats("chopper").ability
	var sim := _wave(t)
	var c: Vector2 = sim.rooms[2].centre
	var u := _put(sim, "chopper", c, 2)
	var far := _still(t, sim, c + Vector2(5, 0))
	var seen := _watch(sim, 1.0)
	t.expect(_of(seen, "shoot").size() == 1 and _of(seen, "boom").size() == int(D.stats("chopper").passive.salvo) and far.hp < 1e6, "a gunship fires a volley of rockets")
	var b: Dictionary = t.a_bug(sim, c + Vector2(1.0, 0))
	b.kind = "slinger"
	t.run(sim, 0.5)
	t.expect(b.target == u.id, "a slinger goes for a lone gunship")
	u.energy = 60.0
	t.expect(sim.cast(u.id), "Q cloaks it")
	t.run(sim, 0.3)
	t.expect(sim.undetected(u) and b.target == u.id, "and bugs still go for it")
	var had: float = u.energy
	far.hp = 1e6
	t.run(sim, 2.0)
	t.expect(absf(had - u.energy - a.drain * 2.0) < 0.2 and far.hp + b.hp < 2e6, "its energy drains while it goes on shooting")
	t.run(sim, u.energy / a.drain - 0.5)
	t.expect(sim.hidden(u), "it lasts as long as the energy")
	t.run(sim, 0.8)
	t.expect(not sim.hidden(u) and not sim.cast(u.id), "and no longer")
	u.energy = 40.0
	t.expect(sim.cast(u.id), "with energy it cloaks again")
	t.run(sim, 0.3)
	u.energy = 5.0
	t.expect(sim.hidden(u) and sim.cast(u.id), "casting again")
	t.run(sim, 0.2)
	t.expect(not sim.hidden(u) and u.energy > 5.0, "ends it, free of charge")


static func _cruiser(t: SceneTree) -> void:
	var a: Dictionary = D.stats("cruiser").ability
	var sim := _wave(t)
	var c: Vector2 = sim.rooms[2].centre
	var u := _put(sim, "cruiser", c, 2)
	var brute := _still(t, sim, c + Vector2(5, 0), 5000.0, "brute")
	var seen := _watch(sim, 2.0)
	t.expect(u.air and _of(seen, "shoot").size() >= 5, "a cruiser fires a stream of small lasers (%d)" % _of(seen, "shoot").size())
	u.energy = 100.0
	t.expect(not sim.cast(u.id, c + Vector2(-5, 0)) and u.energy == 100.0, "its great shot needs a bug, or costs nothing")
	t.expect(sim.cast(u.id, brute.pos) and sim.zones.size() == 1 and sim.zones[0].kind == "yamato" and u.energy == 100.0 - a.energy, "Q starts the charge")
	t.run(sim, 0.5)
	var had: float = brute.hp
	seen = _watch(sim, a.charge - 0.7)
	t.expect(brute.hp == had and _of(seen, "shoot").is_empty(), "while it charges it holds its fire")
	seen = _watch(sim, 0.7)
	t.expect(_of(seen, "yamato").size() == 1 and had - brute.hp >= a.dmg - 4.0 and sim.zones.is_empty(), "then one shot does it all (%.0f)" % (had - brute.hp))
	t.expect(_of(_watch(sim, 1.0), "shoot").size() > 1, "and the lasers go on")
	# The target dies during the charge.
	u.energy = 100.0
	u.ab = 0.0
	sim.cast(u.id, brute.pos)
	t.run(sim, 0.5)
	var weak := _still(t, sim, brute.pos + Vector2(0, 1.6), 1e5)
	var tough := _still(t, sim, brute.pos + Vector2(0, -1.6), 2e5)
	brute.hp = 0.0
	t.run(sim, 0.1)
	t.expect(sim.zones.size() == 1 and sim.zones[0].target == tough.id, "if its target dies it turns to the toughest near")
	t.run(sim, a.charge)
	t.expect(tough.hp <= 2e5 - a.dmg and weak.hp > 1e5 - a.dmg, "and hits that")
	u.energy = 100.0
	u.ab = 0.0
	sim.cast(u.id, tough.pos)
	t.run(sim, 0.2)
	sim.bugs.clear()
	t.run(sim, 0.1)
	t.expect(sim.zones.is_empty() and u.energy == 100.0, "with none left the energy comes back")
	tough = _still(t, sim, c + Vector2(4, 0))
	u.ab = 0.0
	sim.cast(u.id, tough.pos)
	u.hp = 0.0
	t.run(sim, a.charge + 0.5)
	t.expect(sim.zones.is_empty() and tough.hp > 1e6 - a.dmg, "a fallen cruiser fires no more")


static func _nuke(t: SceneTree) -> void:
	var a: Dictionary = D.stats("marksman").ability
	var sim := _wave(t)
	var c: Vector2 = sim.rooms[2].centre
	var u := _put(sim, "marksman", c + Vector2(-3, 0), 2)
	var at := c + Vector2(6, 0)
	var row: Array = [_still(t, sim, at), _still(t, sim, at + Vector2(-a.radius, 0)), _still(t, sim, at + Vector2(0, a.radius + 0.8))]
	u.cd = 1e6
	t.expect(sim.cast(u.id, at) and sim.zones.size() == 1 and sim.zones[0].kind == "nuke" and sim.zones[0].fuse == a.fuse, "a marksman marks a spot for a nuke")
	t.run(sim, a.fuse - 0.2)
	t.expect(row.all(func(b: Dictionary) -> bool: return b.hp == 1e6), "nothing happens for a long while")
	var seen := _watch(sim, 0.4)
	t.expect(_of(seen, "boom").any(func(e: Dictionary) -> bool: return e.kind == "nuke") and row[0].hp <= 1e6 - a.dmg and row[1].hp <= 1e6 - a.dmg and row[2].hp == 1e6, "then an enormous blast")
	t.expect(not sim.cast(u.id, at), "and the next is a long way off")


## The scripted player gets something out of each of them.
static func _pro(t: SceneTree) -> void:
	var sim: Squad = t.empty()
	sim.chips = 0
	for r in sim.rooms.size():
		for k: String in ["guard", "guard", "guard", "raider", "snapmine", "hacker", "ambulance", "skyhawk", "skyhawk", "bomber", "chopper", "cruiser", "marksman"]:
			sim._add_unit(k, sim.rooms[r].centre, 1, r)
	sim.round = 4
	var pro := Pro.new()
	var cast := {}
	var forms := {}
	var want: Array = ["hacker:build", "cruiser:yamato", "marksman:nuke"]
	for i in 90 * Squad.TICK_HZ:
		pro.act(sim)
		sim.step()
		for e: Dictionary in sim.events:
			if e.type == "cast":
				cast[e.kind + ":" + e.ability] = cast.get(e.kind + ":" + e.ability, 0) + 1
			elif e.type == "mode":
				forms[e.kind] = true
		sim.events.clear()
		if want.all(func(k: String) -> bool: return cast.has(k)):
			break
	for k: String in want:
		t.expect(cast.has(k), "the scripted player uses %s %s" % [k, cast])
	for k: String in ["snapmine", "bomber", "skyhawk"]:
		t.expect(forms.has(k), "the scripted player sets the %s's mode" % k)
