extends RefCounted
## Every gimmick of the plants in docs/units/kits.md. `t` is squad_check.gd: its expect, empty, a_bug and run.

const D := preload("res://sim/squad_defs.gd")
const Squad := preload("res://sim/squad.gd")
const Pro := preload("res://sim/squad_pro.gd")


static func check(t: SceneTree) -> void:
	_shade(t)
	_stride(t)
	_sweep(t)
	_burst(t)
	_night(t)
	_watch(t)
	_kite(t)
	_beams(t)
	_stasis(t)
	_gate(t)
	_lotus(t)
	_ark(t)
	_drones(t)
	_pro(t)


## A wave on that never ends by itself, and the middle of room 2.
static func _wave(t: SceneTree) -> Squad:
	var sim: Squad = t.empty()
	sim.state = "wave"
	sim._queue = ["basic"]
	sim._spawn_t = 1e6
	return sim


static func _still(t: SceneTree, sim: Squad, at: Vector2, kind := "basic", hp := 1e6) -> Dictionary:
	var b: Dictionary = t.a_bug(sim, at, hp)
	b.kind = kind
	b.stun = 1e6
	return b


## Bugs awake and hungry.
static func _live(t: SceneTree, sim: Squad, at: Vector2, hp := 1e6) -> Dictionary:
	var b: Dictionary = t.a_bug(sim, at, hp)
	b.cd = 0.0
	return b


static func _put(sim: Squad, kind: String, at: Vector2, room := 2) -> Dictionary:
	var u := sim._add_unit(kind, at, 1, room)
	u.pos = at
	u.last = at
	u.order = {"type": "hold", "at": at, "target": -1}
	return u


static func _shade(t: SceneTree) -> void:
	var sim := _wave(t)
	var c: Vector2 = sim.rooms[2].centre
	var u := _put(sim, "glaive_fern", c)
	var a: Dictionary = D.stats("glaive_fern").ability
	var to := c + Vector2(-4, 1)
	_still(t, sim, c + Vector2(3, 0))
	var foe: Dictionary = sim.bugs[0]
	t.expect(sim.cast(u.id, to) and u.has("shade") and u.pos == c, "a glaive fern sends out a shade and stays where she is")
	t.run(sim, a.time * 0.5)
	t.expect(u.shade.pos.distance_to(c.lerp(to, 0.5)) < 0.1 and u.pos == c and sim.units.size() == 1, "the shade goes there with no body")
	t.expect(foe.hp < 1e6, "while she keeps fighting")
	t.run(sim, a.time * 0.5 + 0.05)
	t.expect(u.pos.distance_to(to) < 0.3 and not u.has("shade") and u.order.type == "stop" and u.order.at.distance_to(to) < 0.05, "then she is where it stood")
	t.expect(not sim.cast(u.id, c), "and waits before the next")
	sim = _wave(t)
	u = _put(sim, "glaive_fern", Vector2(sim.rooms[1].hi.x - 0.5, sim.rooms[1].centre.y), 1)
	sim.cast(u.id, Vector2(sim.rooms[2].lo.x + 0.8, sim.rooms[1].centre.y))
	t.run(sim, a.time + 0.05)
	t.expect(u.room == 2 and sim.room_at(u.pos) == 2, "a shade reaches into the next area")
	u.ab = 0.0
	sim.cast(u.id, u.pos + Vector2(0, 9))
	t.expect(sim.room_at(u.shade.to) == 2, "and one sent into rock stands on her own area's floor")
	t.expect(D.edge(D.stats("glaive_fern"), "light") > 1.5, "she is strong against light")


static func _stride(t: SceneTree) -> void:
	var sim: Squad = t.empty()
	var c: Vector2 = sim.rooms[2].centre
	var u := _put(sim, "sun_reed", c)
	var walls: Array = []
	for i in 7:
		walls.append(_put(sim, "bulwark", c + Vector2(2, i - 3.0)))
	var spots: Array = walls.map(func(w: Dictionary) -> Vector2: return w.pos)
	sim.order([u.id], "move", c + Vector2(4, 0))
	t.run(sim, 4.0 / D.stats("sun_reed").speed + 0.3)
	t.expect(u.pos.distance_to(c + Vector2(4, 0)) < 0.3, "a sun reed walks straight over a row of units")
	t.expect(range(7).all(func(i: int) -> bool: return walls[i].pos.distance_to(spots[i]) < 0.02), "and moves none of them")
	# From one area's top corner to another's: over the rock between them.
	var from := Vector2(sim.rooms[2].hi.x - 0.7, sim.rooms[2].lo.y + 0.7)
	var to := Vector2(sim.rooms[3].lo.x + 0.7, sim.rooms[3].lo.y + 0.7)
	u.pos = from
	sim.order([u.id], "move", to)
	var rock := false
	for i in int((from.distance_to(to) / D.stats("sun_reed").speed + 0.5) * Squad.TICK_HZ):
		sim.step()
		rock = rock or not sim.walkable(Vector2i(u.pos.floor()))
	t.expect(rock and u.room == 3 and u.pos.distance_to(to) < 0.3, "it crosses rock into another area and belongs to it")
	var low: float = (sim.rooms[2].hi.x + sim.rooms[3].lo.x) / 2.0
	sim.order([u.id], "move", Vector2(low, to.y))
	t.expect(sim.room_at(u.order.at) >= 0, "an order onto rock goes to the nearest floor")
	sim.order([u.id], "move", from)
	while sim.walkable(Vector2i(u.pos.floor())):
		sim.step()
	sim.order([u.id], "stop")
	t.run(sim, 3.0)
	t.expect(sim.room_at(u.pos) == u.room and u.room >= 0, "stopped over rock it walks on to a floor")
	sim.order([u.id], "move", from if u.room == 3 else to)
	while sim.walkable(Vector2i(u.pos.floor())):
		sim.step()
	sim.ready()
	sim._queue = ["basic"]
	sim._spawn_t = 1e6
	t.run(sim, 3.0)
	t.expect(sim.room_at(u.pos) == u.room and u.room >= 0, "so does one the wave catches there")
	var g := _put(sim, "guard", sim.rooms[1].centre, 1)
	sim.state = "build"
	sim.order([g.id], "move", sim.rooms[2].centre)
	t.run(sim, 5.0)
	t.expect(g.room == 1, "other ground units still keep to their area")
	# Bitten like anything on the ground.
	sim = _wave(t)
	u = _put(sim, "sun_reed", c)
	_live(t, sim, c + Vector2(1.4, 0))
	t.run(sim, 1.5)
	t.expect(u.bark < u.max_bark, "bugs bite it as a ground unit")


static func _sweep(t: SceneTree) -> void:
	var sim := _wave(t)
	var c: Vector2 = sim.rooms[2].centre
	var u := _put(sim, "sun_reed", c)
	var row: Array = []
	for y: float in [0.0, -2.0, 2.0]:
		row.append(_still(t, sim, c + Vector2(4, y)))
	var out: Array = [_still(t, sim, c + Vector2(4, 4)), _still(t, sim, c + Vector2(6, 0))]
	var seen := {}
	for i in 60:
		sim.step()
		for e: Dictionary in sim.events:
			if e.type == "sweep":
				seen = e
		sim.events.clear()
		if not seen.is_empty():
			break
	t.expect(row.all(func(b: Dictionary) -> bool: return b.hp < 1e6) and out.all(func(b: Dictionary) -> bool: return b.hp == 1e6), "its beam burns the whole row beside its target and nothing behind or beyond")
	t.expect(seen.has("a") and absf(seen.a.distance_to(seen.b) - 2.0 * D.stats("sun_reed").sweep.half) < 0.01 and u.id == seen.id, "and says where it swept")


static func _burst(t: SceneTree) -> void:
	var sim := _wave(t)
	var c: Vector2 = sim.rooms[2].centre
	var u := _put(sim, "burstpod", c + Vector2(-3, 0))
	var a: Dictionary = D.stats("burstpod").ability
	var close := _still(t, sim, c + Vector2(-1, 0))
	t.run(sim, 1.5)
	t.expect(close.hp == 1e6, "a burstpod has no attack")
	var far: Array = [_still(t, sim, c + Vector2(4, 0)), _still(t, sim, c + Vector2(4, 2.4))]
	t.expect(sim.cast(u.id, c + Vector2(4, 0)) and sim.zones.size() == 1 and sim.zones[0].kind == "nova_ball", "it rolls out a ball")
	t.run(sim, 7.0 / a.speed * 0.5)
	t.expect(sim.zones[0].pos.distance_to(c + Vector2(0.5, 0)) < 0.2 and far[0].hp == 1e6, "that takes its time to get there")
	t.run(sim, 7.0 / a.speed * 0.5 + 0.1)
	t.expect(sim.zones.is_empty() and far.all(func(b: Dictionary) -> bool: return is_equal_approx(1e6 - b.hp, a.dmg)) and close.hp == 1e6, "and goes off where it was sent, not on the way")
	t.expect(a.dmg > D.BUGS.basic.hp, "and fells a zombie")
	u.ab = 0.0
	u.pos = Vector2(sim.rooms[2].centre.x, sim.rooms[2].lo.y + 1.0)
	sim.cast(u.id, u.pos + Vector2(0, -8))
	t.run(sim, 1.0)
	t.expect(sim.zones.is_empty(), "rock stops it early")


static func _night(t: SceneTree) -> void:
	var sim := _wave(t)
	var c: Vector2 = sim.rooms[2].centre
	var u := _put(sim, "nightthorn", c)
	var b := _live(t, sim, c + Vector2(1.2, 0.0))
	sim._fill_buckets()
	b.target = u.id
	t.expect(sim.undetected(u) and sim._bug_target(b, D.BUGS.basic).get("id", -1) == u.id, "a bug goes for a nightthorn it does not detect")
	b.stun = 1e6
	var hits := 0
	var most := 0.0
	for i in 5 * Squad.TICK_HZ:
		var had: float = b.hp
		sim.step()
		if b.hp < had:
			hits += 1
			most = maxf(most, had - b.hp)
	t.expect(hits <= 3 and hits >= 2 and most * 2.0 >= D.BUGS.basic.hp, "its cuts are slow, and two fell a zombie (%d of %.0f)" % [hits, most])
	t.expect(sim.cast(u.id, c + Vector2(-9, 0)) and absf(u.pos.distance_to(c) - D.stats("nightthorn").ability.range) < 0.1, "it blinks a short way")
	# A gate plugged by bodies with stealth is not a wall for ever.
	sim = _wave(t)
	var gate := Vector2(sim.rooms[2].hi.x - 0.5, sim.rooms[2].centre.y)
	var plug: Array = []
	for y in 3:
		plug.append(_put(sim, "nightthorn", gate + Vector2(0, y - 1.0)))
	for i in 9:
		_live(t, sim, gate + Vector2(1.5 + i / 3, i % 3 - 1.0))
	t.run(sim, 6.0)
	t.expect(plug.any(func(v: Dictionary) -> bool: return v.bark < v.max_bark), "since bugs gnaw at them")


static func _watch(t: SceneTree) -> void:
	var sim := _wave(t)
	var c: Vector2 = sim.rooms[2].centre
	var u := _put(sim, "watchpod", c)
	var near := _still(t, sim, c + Vector2(3, 0))
	var far := _still(t, sim, c + Vector2(7, 0))
	var b := _live(t, sim, c + Vector2(0.6, 0))
	t.run(sim, 0.3)
	t.expect(near.get("expose_t", 0.0) > 0.0 and far.get("expose_t", 0.0) <= 0.0, "a watchpod exposes bugs near it")
	t.expect(u.air and sim._bug_target(b, D.BUGS.basic).is_empty() and near.hp == 1e6, "out of their reach and unarmed")
	sim._hurt_bug(near, 100.0)
	t.expect(is_equal_approx(1e6 - near.hp, 100.0 * (1.0 + D.stats("watchpod").passive.sight.more)), "every hit on one does more")
	t.expect(sim.set_mode(u.id, true), "it can stand still")
	t.run(sim, D.stats("watchpod").mode.time + 0.3)
	t.expect(u.moded and sim.hidden(u) and far.get("expose_t", 0.0) > 0.0, "and see much farther")
	sim.state = "build"
	sim.order([u.id], "move", c + Vector2(4, 0))
	t.run(sim, 1.0)
	t.expect(u.pos.distance_to(c) < 0.05, "rooted while it does")


static func _kite(t: SceneTree) -> void:
	var sim := _wave(t)
	var c: Vector2 = sim.rooms[2].centre
	var u := _put(sim, "kite_bloom", c)
	var a: Dictionary = D.stats("kite_bloom").ability
	var foe := _still(t, sim, c + Vector2(3, 0))
	var shots := 0
	for i in 40:
		sim.step()
		if not sim.shots.is_empty():
			shots = maxi(shots, sim.shots.size())
	t.expect(shots == 2 and foe.hp < 1e6, "a kite bloom shoots twice at one bug")
	t.expect(D.base_kinds().all(func(k: String) -> bool: return D.stats(k).speed <= D.stats("kite_bloom").speed), "and nothing is faster")
	sim = _wave(t)
	u = _put(sim, "kite_bloom", c)
	t.expect(not sim.cast(u.id, c + Vector2(4, 0)) and u.energy == D.ENERGY.start, "a lift needs a bug")
	var big := _live(t, sim, c + Vector2(4, 0))
	big.kind = "brute"
	var by := _still(t, sim, c + Vector2(1, 2.5))
	t.expect(sim.cast(u.id, big.pos) and u.holding == big.id, "it lifts even a brute")
	var g := _put(sim, "guard", c + Vector2(2.7, 0))
	var at: Vector2 = big.pos
	t.run(sim, 2.0)
	t.expect(big.lift > 0.0 and big.pos == at and not big.biting and g.hp == g.max_hp, "which hangs there helpless")
	t.expect(by.hp == 1e6 and u.pos.distance_to(c) < 0.01 and big.hp == 1e6, "while the kite does nothing else and no blade reaches it")
	sim.order([u.id], "move", c + Vector2(-2, 0))
	t.run(sim, 0.4)
	t.expect(u.holding == -1 and big.get("lift", 0.0) <= 0.0 and u.pos.x < c.x - 0.3, "told to move, it lets go and flies off")
	u.pos = c
	sim.order([u.id], "hold")
	big.pos = at
	sim._fill_buckets()
	u.energy = D.ENERGY.max
	t.expect(sim.cast(u.id, big.pos) and u.holding == big.id, "and can lift again")
	_put(sim, "sapper", c + Vector2(0, 1))
	_still(t, sim, c + Vector2(20, 0))
	by.hp = 0.0
	sim._reap()
	t.run(sim, 1.5)
	t.expect(big.hp < 1e6, "but guns do")
	t.run(sim, a.time - 1.5 + 0.1)
	t.expect(big.get("lift", 0.0) <= 0.0 and u.holding == -1, "it drops when the time is up")
	t.expect(big.pos.distance_to(at) < 0.5, "where it was")
	u.ab = 0.0
	u.energy = a.energy + 5.0
	sim.cast(u.id, big.pos)
	t.run(sim, 1.5)
	t.expect(u.holding == -1 and big.lift <= 0.0, "or when the energy is gone")
	u.ab = 0.0
	u.energy = 100.0
	sim.cast(u.id, big.pos)
	t.run(sim, 0.5)
	t.expect(big.lift > 0.0, "it lifts again")
	sim._hurt_squad(u, 1e6)
	t.run(sim, 0.3)
	t.expect(big.lift <= 0.0, "or when the kite falls")


static func _beams(t: SceneTree) -> void:
	var took := func(kind: String, bug: String, wait: float, cast: bool) -> float:
		var sim := _wave(t)
		var u := _put(sim, kind, sim.rooms[2].centre)
		var b := _still(t, sim, u.pos + Vector2(2.5, 0), bug)
		t.run(sim, wait)
		if cast:
			t.expect(sim.cast(u.id) and u.aligned > 0.0, "a dew lens aligns")
		var had: float = b.hp
		t.run(sim, 1.0)
		return had - b.hp
	var cold: float = took.call("dew_lens", "brute", 0.2, false)
	var hot: float = took.call("dew_lens", "brute", 8.0, false)
	t.expect(hot > cold * 2.0, "a dew lens burns hotter the longer it stays on one bug (%.0f, %.0f)" % [cold, hot])
	t.expect(took.call("dew_lens", "brute", 8.0, true) > hot * 1.6 and absf(took.call("dew_lens", "basic", 8.0, true) - took.call("dew_lens", "basic", 8.0, false)) < 0.5, "aligned, much more against heavy bugs only")
	t.expect(took.call("snapvine", "basic", 0.5, false) > took.call("snapvine", "brute", 0.5, false) * 2.0, "a snapvine shreds light bugs")
	var sim := _wave(t)
	var u := _put(sim, "dew_lens", sim.rooms[2].centre)
	var one := _still(t, sim, u.pos + Vector2(2.5, 0))
	t.run(sim, 4.0)
	var two := _still(t, sim, u.pos + Vector2(-3, 0))
	one.hp = 0.0
	t.run(sim, 0.3)
	t.expect(u.beam == two.id and u.heat < 0.2, "a new bug starts it cold")
	sim.cast(u.id)
	t.run(sim, D.stats("dew_lens").ability.time + 0.1)
	t.expect(u.aligned <= 0.0, "aligning ends")


static func _stasis(t: SceneTree) -> void:
	var sim: Squad = t.empty()
	var c: Vector2 = sim.rooms[2].centre
	var u := _put(sim, "snapvine", c)
	var a: Dictionary = D.stats("snapvine").ability
	var at := c + Vector2(5, 0)
	t.expect(sim.cast(u.id, at) and sim.zones[-1].kind == "stasis" and not sim.zones[-1].armed, "a snapvine lays a trap before the wave")
	t.run(sim, 60.0)
	t.expect(sim.zones.size() == 1 and sim.zones[0].armed, "it arms, and waits")
	for i in 3:
		u.ab = 0.0
		u.energy = 100.0
		sim.cast(u.id, c + Vector2(0, 2))
	t.expect(sim.zones.size() == int(a.max), "each keeps only so many")
	sim.zones.clear()
	u.ab = 0.0
	u.energy = 100.0
	sim.cast(u.id, at)
	sim.units.clear()
	sim._index()
	t.run(sim, 2.0)
	sim.state = "wave"
	sim._queue = ["basic"]
	sim._spawn_t = 1e6
	var walker := _live(t, sim, at + Vector2(1.9, 0))
	var pal := _live(t, sim, at + Vector2(1.9, 1.0))
	var out := _live(t, sim, at + Vector2(7, 0))
	var froze := false
	for i in 120:
		sim.step()
		if walker.get("stasis", 0.0) > 0.0:
			froze = true
			break
	t.expect(froze and pal.stun > 0.0 and out.stun <= 0.0 and sim.zones.is_empty(), "the first bug to touch it freezes with everything round it, and the trap is spent")
	var was: Vector2 = walker.pos
	t.run(sim, a.time - 0.5)
	t.expect(walker.pos.distance_to(was) < 0.3, "frozen for a while")
	t.run(sim, 1.5)
	t.expect(walker.pos.distance_to(was) > 0.5 and walker.stasis <= 0.0, "then they walk on")
	sim.zones.append({"kind": "stasis", "owner": 0, "pos": c, "radius": 1.0, "time": 1.0, "t": 1e6, "arm": 1.0, "armed": false})
	sim._end_round()
	t.expect(sim.zones.is_empty(), "no trap outlasts its round")


static func _gate(t: SceneTree) -> void:
	var sim: Squad = t.empty()
	var c: Vector2 = sim.rooms[2].centre
	var u := _put(sim, "seed_gate", c)
	var g := _put(sim, "thornblade", c + Vector2(1, 0))
	sim.order([g.id], "board", u.pos, u.id)
	t.run(sim, 1.0)
	t.expect(u.cargo.size() == 1, "a seed gate carries")
	var spot := Vector2(sim.rooms[3].lo.x + 2.0, sim.rooms[3].lo.y + 2.0)
	sim.order([u.id], "move", spot)
	t.run(sim, 7.0)
	sim.unload(u.id)
	t.expect(g.room == 3 and u.pos.distance_to(spot) < 0.5, "over rock into another area")
	var reach: float = D.stats("seed_gate", true).passive.warp.radius + 0.9
	var come := func(what: Callable) -> Array:
		var had := sim.units.duplicate()
		what.call()
		return sim.units.filter(func(v: Dictionary) -> bool: return v.room == 3 and not had.has(v))
	var under := func(v: Dictionary) -> bool: return v.pos.distance_to(u.pos) < reach + 0.5
	sim.menu = ["guard"]
	sim.chips = 100000
	t.expect(come.call(sim.buy.bind("guard")).all(func(v: Dictionary) -> bool: return v.pos.distance_to(sim.rooms[3].centre) < 1.0), "with its field shut troops land in the middle of the room")
	sim.set_mode(u.id, true)
	sim.order([u.id], "move", c)
	var got: Array = come.call(sim.buy.bind("guard")) + come.call(sim.roll) + come.call(sim.summon.bind(0))
	t.expect(got.size() >= 3 and got.all(under), "with it open everything bought, rolled or summoned for that area arrives under it")
	t.expect(sim.units.any(func(v: Dictionary) -> bool: return v.room == 2 and v.kind == "guard" and v.pos.distance_to(c) < 1.0), "and the other areas' troops on their own tiles")
	t.run(sim, 1.0)
	t.expect(u.pos.distance_to(spot) < 0.5, "it is rooted meanwhile")
	sim.ready()
	sim._spawn_t = 1e6
	t.run(sim, 1.0)
	got = come.call(sim.buy.bind("guard")) + come.call(sim.roll)
	t.expect(sim.state == "wave" and got.size() >= 2 and got.all(under) and got.all(func(v: Dictionary) -> bool: return sim.room_at(v.pos) == 3), "even in the middle of a wave")
	sim._hurt_squad(u, 1e6)
	sim._reap()
	t.expect(come.call(sim.buy.bind("guard")).all(func(v: Dictionary) -> bool: return v.pos.distance_to(sim.rooms[3].centre) < 1.0), "until it falls")


static func _lotus(t: SceneTree) -> void:
	var far: float = D.stats("storm_lotus").range
	t.expect(D.UNITS.keys().all(func(k: String) -> bool: return k == "storm_lotus" or (D.stats(k).range < far and D.stats(k, true).range < far)), "a storm lotus has the longest reach of all")
	var sim := _wave(t)
	var u := _put(sim, "storm_lotus", sim.rooms[2].centre)
	var b := _still(t, sim, u.pos + Vector2(13.5, 0), "brute")
	t.run(sim, 2.0)
	t.expect(b.hp < 1e6 - 120.0 and D.edge(D.stats("storm_lotus"), "heavy") > 2.0 and D.stats("storm_lotus").rate < 0.5, "and strikes heavy bugs hard, now and then")


static func _ark(t: SceneTree) -> void:
	var sim := _wave(t)
	var c: Vector2 = sim.rooms[2].centre
	var u := _put(sim, "canopy_ark", c + Vector2(0, -4))
	var near := _put(sim, "guard", c + Vector2(1.5, 0))
	var far := _put(sim, "guard", c + Vector2(-6, 0))
	t.run(sim, 0.1)
	t.expect(sim.hidden(near) and not sim.hidden(far) and not sim.hidden(u), "a canopy ark hides the allies under it, never itself")
	var b := _live(t, sim, near.pos + Vector2(1.1, 0))
	b.target = near.id
	t.expect(sim._bug_target(b, D.BUGS.basic).get("id", -1) == near.id, "bugs stay with the ones they were after")
	var had: float = near.hp
	sim._hurt_squad(near, 40.0)
	var half: float = had - near.hp
	near.hp = had
	near.seen = 1.0
	sim._hurt_squad(near, 40.0)
	t.expect(is_equal_approx(half * 2.0, had - near.hp), "and do half as much to them until they detect them")
	sim._hurt_squad(u, 1e6)
	t.run(sim, 0.4)
	t.expect(not sim.hidden(near), "the canopy goes with the ark")
	sim = _wave(t)
	u = _put(sim, "canopy_ark", c + Vector2(-5, 0))
	var a: Dictionary = D.stats("canopy_ark").ability
	sim.cast(u.id, c + Vector2(3, 0))
	var slow := _live(t, sim, c + Vector2(4, 0))
	var free := _live(t, sim, sim.rooms[4].centre)
	var from := [slow.pos, free.pos]
	t.run(sim, 2.0)
	t.expect(slow.pos.distance_to(from[0]) < free.pos.distance_to(from[1]) * (1.0 - a.slow) * 1.3, "bugs crawl in its time field")
	t.run(sim, a.time)
	t.expect(sim.zones.is_empty(), "while it lasts")


static func _drones(t: SceneTree) -> void:
	var sim := _wave(t)
	var c: Vector2 = sim.rooms[2].centre
	var u := _put(sim, "pollen_mother", c)
	var p: Dictionary = D.stats("pollen_mother").passive.drones
	t.run(sim, 0.5)
	t.expect(u.drones.size() == int(p.n) and u.drones.all(func(d: Dictionary) -> bool: return d.target == -1 and d.pos.distance_to(c) < 2.0), "a pollen mother keeps her drones by her")
	var foes: Array = []
	for i in int(p.n):
		foes.append(_still(t, sim, c + Vector2(6, 0) + Vector2.from_angle(i * TAU / p.n) * 1.8))
	t.run(sim, 1.0)
	var prey: int = u.target
	t.expect(prey != -1 and u.drones.all(func(d: Dictionary) -> bool: return d.target == prey and d.pos.distance_to(c) > 3.0), "they fly out, all at one bug")
	t.run(sim, 9.0)
	t.expect(foes.filter(func(b: Dictionary) -> bool: return b.hp < 1e6).map(func(b: Dictionary) -> int: return b.id) == [prey], "and shoot him and nobody else")
	var sum := 0.0
	for b: Dictionary in foes:
		sum += 1e6 - b.hp
	var dps := sum / 9.3
	var before: float = p.n * p.dmg * p.rate * D.ALLY_POWER
	t.expect(dps > before * 0.75 and dps < before * 1.25, "and do together about what their numbers say (%.0f a second, %.0f on paper)" % [dps, before])
	var least := 99
	for i in 60:
		t.run(sim, 1.0)
		least = mini(least, u.drones.size())
	t.expect(least < int(p.n) and least >= int(p.n) / 2, "drones wear out and are grown again (never fewer than %d)" % least)
	# Out of reach of a launch they stay with him as far as the leash, unless somebody else is in reach.
	var him: Dictionary = sim.find(prey)
	for b: Dictionary in foes:
		if b.id != prey:
			b.hp = 0.0
	him.pos = u.pos + Vector2(float(p.leash) - 0.5, 0.0)
	t.run(sim, 1.0)
	t.expect(u.target == prey and u.drones.all(func(d: Dictionary) -> bool: return d.target == prey), "they stay with him as far as the leash")
	him.pos = u.pos + Vector2(float(p.leash) + 4.0, 0.0)
	t.run(sim, 0.5)
	t.expect(u.target == -1, "and no farther")
	for b: Dictionary in foes:
		b.hp = 0.0
	t.run(sim, 5.0)
	t.expect(u.drones.all(func(d: Dictionary) -> bool: return d.target == -1 and d.pos.distance_to(u.pos) < 2.0), "idle, they come home")
	t.run(sim, p.rebuild * p.n)
	t.expect(u.drones.size() == int(p.n), "all of them in time")


## The scripted player puts these to use.
static func _pro(t: SceneTree) -> void:
	for kind: String in ["burstpod", "kite_bloom", "dew_lens", "snapvine", "canopy_ark"]:
		var sim := _wave(t)
		var u := _put(sim, kind, sim.rooms[2].centre)
		for i in 12:
			var b := _still(t, sim, u.pos + Vector2(3.5 + i / 4, i % 4 - 1.5), "brute" if i < 2 else "basic", 500.0)
			b.max_hp = 500.0
		var used := false
		var pro := Pro.new()
		for i in 60:
			pro.act(sim)
			sim.step()
			used = used or sim.events.any(func(e: Dictionary) -> bool: return e.type == "cast" and e.id == u.id)
			sim.events.clear()
		t.expect(used, "the scripted player uses a %s" % D.stats(kind).name)
	for kind: String in ["sun_reed", "nightthorn", "glaive_fern", "dew_lens", "snapvine", "storm_lotus", "burstpod", "kite_bloom"]:
		t.expect(Pro.worth(kind, "hurt") > 0.0, "and knows what a %s is worth" % D.stats(kind).name)
