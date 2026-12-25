extends RefCounted
## What happens in a mission and when: days and nights, the Lantern on its rails, sleepers, hordes, raids, the
## bonus objectives, and the last stand at the Wound. `sim` is the Mission; it is untyped because Mission
## preloads this file. A zombie of a camp has `camp` and `post`; one that marches has `march` ("lantern", "core").

const D := preload("res://sim/squad_defs.gd")
const M := preload("res://sim/mission_defs.gd")
const Horde := preload("res://sim/horde.gd")
const DT := D.DT


static func open(sim: RefCounted) -> void:
	sim.phase = "day"
	sim.round = 1
	sim.day = 1
	sim.left = float(sim.plan.days[0])
	sim.spent = 0.0
	sim.clock = 0.0
	sim.burnt = 0.0
	sim.hush = 0.0
	sim.columns.clear()
	sim.raids.clear()
	sim.graves.clear()
	sim.zones.clear()
	sim.shots.clear()
	for i in sim.plan.camps.size():
		_camp(sim, i, sim.plan.camps[i])
	sim.bonuses = sim.plan.bonuses.map(func(b: Dictionary) -> Dictionary: return b.merged({"state": "shut", "t": 0.0}))


static func tick(sim: RefCounted) -> void:
	_clock(sim)
	_roll(sim)
	_climb(sim)
	_bonus(sim)
	_heal(sim)
	for b: Dictionary in sim.bugs:
		if b.has("dawn"):
			sim._hurt_bug(b, b.max_hp * M.DAWN * DT + D.BUGS[b.kind].get("armor", 0.0) * DT, DT)
		elif b.has("camp") and not b.has("asleep") and (sim.tick + b.id) % 30 == 0:
			_settle(sim, b)


# --- the clock ---

## The night's entry in the mission: past the last one it is that again, bigger each time.
static func night_of(sim: RefCounted, n: int) -> Dictionary:
	return sim.plan.nights[mini(n, sim.plan.nights.size()) - 1]


static func _clock(sim: RefCounted) -> void:
	sim.spent += DT
	if sim.phase == "last":
		_last_stand(sim)
		return
	sim.left -= DT
	if sim.phase == "day":
		var r: Dictionary = sim.plan.raids[mini(sim.day, sim.plan.raids.size()) - 1]
		if sim.spent >= r.at - M.WARNED and sim.spent - DT < r.at - M.WARNED or r.at < M.WARNED and sim.spent <= DT * 1.5:
			sim.raids.append({"gate": r.from, "goal": r.goal, "kinds": _mix(sim, r.mix), "t": minf(M.WARNED, r.at)})
			sim.events.append({"type": "raid", "pos": sim.gates[r.from], "gate": r.from, "goal": r.goal})
		if sim.left <= 0.0:
			_dusk(sim)
		return
	_horde(sim, night_of(sim, sim.day), sim.left > M.QUIET, maxi(0, sim.day - sim.plan.nights.size()))
	if sim.left <= 0.0:
		_dawn(sim)


static func _dusk(sim: RefCounted) -> void:
	sim.phase = "night"
	sim.round = D.CHARGE_ROUND if sim.day >= M.CHARGE_NIGHT else 1
	sim.spent = 0.0
	sim.left = float(night_of(sim, sim.day).time)
	# Whoever was left asleep behind gets up as well.
	for b: Dictionary in sim.bugs:
		if b.has("camp") and sim.plan.camps[b.camp].leg <= sim.day:
			b.erase("asleep")
			b.erase("camp")
			b.march = "lantern"
	for b: Dictionary in sim.bonuses:
		if b.state == "open":
			_close(sim, b, "lost")
	sim.events.append({"type": "night", "n": sim.day, "pos": sim.lantern.pos})


static func _dawn(sim: RefCounted) -> void:
	sim.phase = "day"
	sim.round = 1
	sim.day += 1
	sim.lantern.rests = false
	sim.spent = 0.0
	sim.left = float(sim.plan.days[mini(sim.day, sim.plan.days.size()) - 1])
	sim.columns.clear()
	for b: Dictionary in sim.bugs:
		if b.has("march"):
			b.dawn = true
	for b: Dictionary in sim.bonuses:
		if b.day == sim.day:
			b.state = "open"
			b.t = 0.0
			if b.has("bug"):
				b.body = _put(sim, b.bug, sim._spot(b.at)).id
			sim.events.append({"type": "bonus", "id": b.id, "pos": sim._spot(b.at)})
	sim.events.append({"type": "dawn", "n": sim.day, "pos": sim.lantern.pos})


## Hordes while `on`: one every `every` seconds from the night's gates in turn, growing from the first to the last.
static func _horde(sim: RefCounted, e: Dictionary, on: bool, more := 0) -> void:
	var before := floori((sim.spent - DT) / e.every)
	var now := floori(sim.spent / e.every)
	if not on or now == before and sim.spent > DT * 1.5:
		return
	var most := maxi(1, int(float(e.get("time", sim.plan.lantern.burn)) / e.every) - 1)
	var k := clampf(float(now) / most, 0.0, 1.0)
	var mix := {"basic": 0}
	var n := roundi(lerpf(e.n[0], e.n[1], k) * (1.0 + M.EXTRA * more))
	for kind: String in e.mix:
		mix[kind] = roundi(lerpf(e.mix[kind][0], e.mix[kind][1], k))
		n -= mix[kind]
	mix.basic = maxi(0, n)
	var from: Array = e.from
	var gate: String = from[now % from.size()]
	var kinds := _mix(sim, mix)
	# The bigger ones come from two sides at once.
	if kinds.size() > 20:
		var half: Array = []
		for i in range(kinds.size() - 1, -1, -1):
			if i % 5 >= 3:
				half.append(kinds.pop_at(i))
		send(sim, half, from[(now + 1) % from.size()], "lantern")
	send(sim, kinds, gate, "lantern")
	if e.home > 0 and now % 2 == 1:
		send(sim, _mix(sim, {"basic": e.home}), "nw", "core")


## The kinds of a horde, in the order they come up: every kind spread evenly, scaled by the difficulty and
## thinned by a silent Bell.
static func _mix(sim: RefCounted, mix: Dictionary) -> Array:
	var slots: Array = []
	for kind: String in mix:
		var m := roundi(mix[kind] * M.LEVELS[sim.level].horde * (1.0 - sim.hush))
		for i in m:
			slots.append([(i + 0.5) / m, kind])
	slots.sort()
	return slots.map(func(q: Array) -> String: return q[1])


static func send(sim: RefCounted, kinds: Array, gate: String, goal: String) -> void:
	if not kinds.is_empty():
		sim.columns.append({"gate": gate, "kinds": kinds, "goal": goal, "t": 0.0})


## Zombies climb out of the gates, each on the free spot nearest to it.
static func _climb(sim: RefCounted) -> void:
	for r: Dictionary in sim.raids:
		r.t -= DT
		if r.t <= 0.0:
			send(sim, r.kinds, r.gate, r.goal)
	sim.raids = sim.raids.filter(func(r: Dictionary) -> bool: return r.t > 0.0)
	for c: Dictionary in sim.columns:
		c.t -= DT
		if c.t > 0.0:
			continue
		c.t += M.CLIMB
		var at := _free_spot(sim, sim.gates[c.gate], D.BUGS[c.kinds[0]].r)
		if at == Vector2.INF:
			c.t = 0.3
			continue
		var b := _put(sim, c.kinds.pop_front(), at)
		b.march = c.goal
		sim.events.append({"type": "climb", "id": b.id, "kind": b.kind, "pos": at})
	sim.columns = sim.columns.filter(func(c: Dictionary) -> bool: return not c.kinds.is_empty())


static func _put(sim: RefCounted, kind: String, at: Vector2) -> Dictionary:
	sim._add_bug(kind, at)
	var b: Dictionary = sim.bugs[-1]
	b.was = at
	sim._file(b)
	return b


static func _free_spot(sim: RefCounted, mid: Vector2, r: float) -> Vector2:
	for q: Vector2 in Horde.spots().slice(0, 160):
		var p := mid + q
		if sim.passable(Vector2i(p.floor())) and sim.near(p, r - 0.1).is_empty():
			return p
	return Vector2.INF


# --- sleepers ---

static func _camp(sim: RefCounted, i: int, c: Dictionary) -> void:
	var mid: Vector2 = sim._spot(c.at)
	var kinds := _mix(sim, c.mix)
	for k in kinds.size():
		var at := mid
		for tries in 30:
			at = mid + Vector2.from_angle(sim.rng.randf() * TAU) * (0.6 + sim.rng.randf() * (1.0 + 0.75 * sqrt(kinds.size())))
			if sim.walkable(Vector2i(at.floor())) and sim.near(at, D.BUGS[kinds[k]].r).is_empty():
				break
		if not sim.walkable(Vector2i(at.floor())):
			at = mid
		var b := _put(sim, kinds[k], at)
		b.merge({"camp": i, "post": at, "asleep": true, "aim": sim.rng.randf() * TAU}, true)


## Whether a zombie sleeps through this tick. Somebody near, or a wound, wakes its whole camp.
static func sleeps(sim: RefCounted, b: Dictionary) -> bool:
	if not b.has("asleep"):
		return false
	if b.hp < b.max_hp or (sim.tick + b.id) % 8 == 0 and _sees(sim, b.pos):
		wake(sim, b.camp)
	return b.has("asleep")


static func _sees(sim: RefCounted, at: Vector2) -> bool:
	if not sim._prey_box.has_point(at):
		return false
	for i in sim._prey_at.size():
		if sim._prey_at[i].distance_squared_to(at) < M.WAKE * M.WAKE:
			return true
	return false


static func wake(sim: RefCounted, camp: int) -> void:
	for b: Dictionary in sim.bugs:
		if b.get("camp", -1) == camp:
			b.erase("asleep")
			b.calm = 0.0


## A camp with nobody left to fight goes back to its place and to sleep.
static func _settle(_sim: RefCounted, b: Dictionary) -> void:
	b.calm = b.get("calm", 0.0) + 1.0 if b.target == -1 and b.pos.distance_to(b.post) < 1.5 and b.hp >= b.max_hp * 0.99 else 0.0
	if b.calm >= M.DOZE:
		b.asleep = true


## Where a zombie with nobody to fight is going.
static func goal(sim: RefCounted, b: Dictionary) -> Vector2:
	if b.has("march"):
		return sim.lantern.pos if b.march == "lantern" else sim.core.pos
	return b.get("post", b.pos)


# --- the Lantern ---

## Sent on its way, it rolls by day while a troop of ours is near and nobody else is. It docks at each beacon,
## lights it and rests there till morning, then waits to be sent on; at the end of the rails it starts to burn.
static func _roll(sim: RefCounted) -> void:
	var l: Dictionary = sim.lantern
	l.was = l.pos
	l.rolling = false
	if l.has("fire"):
		for b: Dictionary in sim.near(l.pos, l.fire.radius):
			sim._hurt_bug(b, l.fire.dps * DT, DT)
	if sim.phase != "day" or l.held:
		return
	var next := goal_way(sim)
	if not escorted(sim) or blocked(sim):
		return
	l.rolling = true
	l.docked = -1
	l.way = minf(next, l.way + sim.plan.lantern.speed * DT)
	l.pos = sim.on_way(l.way)
	l.aim = (l.pos - l.was).angle() if l.pos != l.was else l.aim
	if l.way < next:
		return
	l.rolling = false
	for i in sim.beacons.size():
		if not sim.beacons[i].lit and is_equal_approx(sim.beacons[i].dock, next):
			sim.beacons[i].lit = true
			l.docked = i
			l.held = true
			l.rests = true
			sim.events.append({"type": "lit", "i": i, "pos": sim.beacons[i].pos})
			return
	_burn(sim)


## Tiles along the rails to the next beacon that is dark, or to their end.
static func goal_way(sim: RefCounted) -> float:
	for b: Dictionary in sim.beacons:
		if not b.lit:
			return b.dock
	return sim._road[-1]


static func escorted(sim: RefCounted) -> bool:
	return sim.units.any(func(u: Dictionary) -> bool: return u.kind != sim.who.worker.kind and u.pos.distance_to(sim.lantern.pos) <= sim.plan.lantern.near)


static func blocked(sim: RefCounted) -> bool:
	return sim.near(sim.lantern.pos, sim.plan.lantern.clear).any(func(b: Dictionary) -> bool: return not b.has("asleep"))


static func beacons_lit(sim: RefCounted) -> int:
	return sim.beacons.filter(func(b: Dictionary) -> bool: return b.lit).size()


# --- the last stand ---

static func _burn(sim: RefCounted) -> void:
	sim.phase = "last"
	sim.round = D.CHARGE_ROUND
	sim.spent = 0.0
	sim.left = float(sim.plan.lantern.burn)
	for b: Dictionary in sim.bonuses:
		if b.state == "open":
			_close(sim, b, "lost")
	for b: Dictionary in sim.bugs:
		if b.has("camp"):
			b.erase("asleep")
			b.erase("camp")
			b.march = "lantern"
	sim.events.append({"type": "last", "pos": sim.lantern.pos})


static func _last_stand(sim: RefCounted) -> void:
	sim.left -= DT
	sim.burnt += DT
	var e: Dictionary = sim.plan.last
	_horde(sim, e, sim.left > 6.0)
	if sim.spent >= e.boss and sim.spent - DT < e.boss:
		var b := _put(sim, "gravemaw", _free_spot(sim, sim.gates.wound, D.BUGS.gravemaw.r))
		b.march = "lantern"
		b.hp *= M.LEVELS[sim.level].horde
		b.max_hp = b.hp
		sim.events.append({"type": "boss", "id": b.id, "pos": b.pos})
	if sim.left <= 0.0:
		sim.state = "won"
		sim.events.append({"type": "over", "won": true, "pos": sim.nest})


# --- bonus objectives ---

static func _bonus(sim: RefCounted) -> void:
	for b: Dictionary in sim.bonuses:
		if b.state != "open":
			continue
		var at: Vector2 = sim._spot(b.at)
		if b.kind == "take":
			var ours: bool = sim.units.any(func(u: Dictionary) -> bool: return u.pos.distance_to(at) <= b.radius and u.kind != sim.who.worker.kind)
			var theirs: bool = not sim.near(at, b.radius + 1.0).is_empty()
			b.t = clampf(b.t + (DT if ours and not theirs else -DT * 0.5), 0.0, b.time)
			if b.t >= b.time:
				_win(sim, b)
		else:
			if sim.find(b.body).is_empty():
				_win(sim, b)
				continue
			b.t += DT
			if b.t >= M.TOLL:
				b.t = 0.0
				var near: bool = sim.units.any(func(u: Dictionary) -> bool: return u.pos.distance_to(at) < 11.0)
				sim.events.append({"type": "toll", "pos": at})
				for i in (3 if near else 0):
					var up := _put(sim, "basic", _free_spot(sim, at + Vector2.from_angle(sim.rng.randf() * TAU) * 2.2, 0.5))
					up.post = up.pos
					sim.events.append({"type": "risen", "id": up.id, "kind": up.kind, "pos": up.pos})


static func _win(sim: RefCounted, b: Dictionary) -> void:
	_close(sim, b, "won")
	sim.oil += b.get("oil", 0)
	if b.has("fire"):
		sim.lantern.fire = b.fire
	sim.hush = maxf(sim.hush, b.get("hush", 0.0))


static func _close(sim: RefCounted, b: Dictionary, how: String) -> void:
	b.state = how
	if how == "lost" and b.has("body"):
		var body: Dictionary = sim.find(b.body)
		if not body.is_empty():
			sim.bugs.erase(body)
			sim._ids.erase(body.id)
	sim.events.append({"type": "bonus_" + how, "id": b.id, "pos": sim._spot(b.at)})


# --- light ---

## Troops nobody has hurt for a while mend where there is light. The Lantern mends at a beacon, by day.
static func _heal(sim: RefCounted) -> void:
	if sim.tick % 5 != 0:
		return
	var lights: Array = sim.lights()
	var since := int(M.HEAL.after * D.TICK_HZ)
	for u: Dictionary in sim.units:
		if u.hp >= u.max_hp or sim.tick - int(u.get("sore", -999)) < since:
			continue
		for l: Array in lights:
			if u.pos.distance_squared_to(l[0]) <= l[1] * l[1]:
				u.hp = minf(u.max_hp, u.hp + u.max_hp * M.HEAL.share * DT * 5.0)
				break
	var l: Dictionary = sim.lantern
	if l.hp < l.max_hp and l.docked >= 0 and sim.tick - int(l.sore) > since:
		l.hp = minf(l.max_hp, l.hp + l.max_hp * M.HEAL.share * DT * 5.0)
