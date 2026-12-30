extends "res://sim/mission.gd"
## One town of a round's fight: a side of a match without buildings or money. All it sends stands on the land from the
## start, each on the plot of his house, and marches to the middle. What its commander's rule does in a fight is here, or in mission_knacks.gd
## where a match has it too.

const R := preload("res://sim/rounds_defs.gd")
const Wild := preload("res://sim/kit_beasts_wild.gd")
const Bosses := preload("res://sim/kit_bosses.gd")
const Camps := preload("res://sim/kit_camps.gd")
const Venom := preload("res://sim/kit_plants_venom.gd")
const Ranks := preload("res://sim/kit_humans_ranks.gd")
const BIT := 0.05 # of a house that somebody without one is at stake for
const APART := 1.3 # how far units of one house stand apart, in radii
const VEER_SEES := 5.0 # tiles ahead a walker looks for allies who stand in its way
const VEER_STEP := 0.5 # radians between two ways it tries
const VEER_STEPS := 4 # of them to either side
const VEER_LOOKS := 16 # ticks between two looks

var town := {} # as sim/rounds.gd hands it out
var marching := true # straight ahead and in step, so that the formation holds, until the first of them has somebody to fight or is at the middle
var lineage := false # whether one of them has a form still to come (kit_bosses.gd)
var pace := INF # of the slowest, whom the others wait for
var whole := 0.0 # the health the army began with
var began := 0 # units it began with
var lost := 0 # how many of them are gone now; whoever gets up again is not
var asleep: Array = [] # units of ours that lie below the land (`wakes`), who are nobody's to hurt, heal or count on yet
var rising: Array = [] # those on their way up, {unit, pos, t, time}
var woken := 0 # sleepers that have come up, or are about to
var scent := 0 # steps of Blood Scent, a tenth of the army each (`scent` of the commander's pack)
var sheltered_at := -1 # the last tick somebody made the ground round our buildings safer (kit_humans_fort.gd)
var grove := 0.0 # the share of its shield everybody gets back a second, and
var grove_at := -9 # the last tick somebody saw to that (kit_plants_bonds.gd)
var _lusher := 0.0 # how much more shield all others of the army have for a tree in it
var dead: Array = [] # who of ours fell last tick, [place, whether he was of the army, how much poison was in him, whether he can be infected, whether he burned]
var lasted := -1 # the plot of the house whose last unit fell last, of two at once the one in front
var camp := {} # the rule of a faction of enemies (kit_camps.gd), and
var cry_in := 0.0 # seconds to their next War Cry
var veterans := false # whether units of this army have ranks
var _bulk := 1.0 # how much stronger than one of his house whoever is added now is
var _grown := 0 # what he has gained of health for good, in percent, and
var _honed := 0 # of damage


func _who(commander: String) -> Dictionary:
	var c := R.who(commander, town.get("pack", ""))
	if c.has("hero") and not town.get("hero", false):
		c = c.duplicate()
		c.erase("hero")
	return c if town.get("foes", {}).is_empty() else c.merged(town.foes, true)


## Puts everybody the town sends in his place.
func settle_in() -> void:
	payday = INF
	alone = true
	plants = 0.0 # as in StarCraft II: whoever fires stands fast, and holds up those behind him
	core = {"id": -1, "kind": "", "pos": spot(plan.home.core), "hp": 1.0, "max_hp": 1.0} # no building, only where home is
	if who.has("hero"):
		var u := _add_unit(who.hero.kind, spot(plan.home.front), 1)
		_set_down(u, spot(plan.home.front))
		u.gone = true
		gang.append({"kind": u.kind, "id": u.id, "rank": 1, "back": INF})
	veterans = who.has("pack") and R.PACKS[who.pack].get("ranks", false)
	var plots := {}
	for h: Dictionary in town.houses:
		plots[int(h.plot)] = h
		_lusher = maxf(_lusher, D.stats(h.makes).get("passive", {}).get("grove", {}).get("more", 0.0))
	var order := plots.keys()
	order.sort()
	var groups: Array = [] # [plot, level, how many]
	for i: int in order:
		for g: Array in _wants(plots[i]):
			groups.append([i] + g)
	var many := R.muster(groups.map(func(g: Array) -> int: return g[2]))
	var all := {} # plot -> how many stand there in the end, and
	var there := {} # so far
	for k in groups.size():
		all[groups[k][0]] = all.get(groups[k][0], 0) + many[k]
	for k in groups.size():
		var i: int = groups[k][0]
		_send(plots, i, groups[k][1], groups[k][2], many[k], there.get(i, 0), all[i])
		there[i] = there.get(i, 0) + many[k]
	Bosses.open(self)
	camp = who.get("camp", {})
	cry_in = camp.get("cry", {}).get("first", 0.0)
	began = units.size() + _aboard(units).size()
	var front := units.reduce(func(x: float, u: Dictionary) -> float: return maxf(x, u.pos.x * ahead.x), -INF) as float
	for u: Dictionary in units:
		whole += _aboard([u]).reduce(func(sum: float, p: Dictionary) -> float: return sum + p.max_hp, u.max_hp)
		u.behind = (front - u.pos.x * ahead.x) * R.DEEP / R.PLOT
		if ustats(u).speed > 0.0 and not _sleeps(u):
			pace = minf(pace, ustats(u).speed)
	lineage = units.any(func(u: Dictionary) -> bool: return D.stats(u.kind).get("passive", {}).has("next"))
	if lineage:
		whole += Bosses.coming(self)


## Whether a kind spawns once more later in the fight.
func _twice(kind: String) -> bool:
	return who.has("brood") and D.stats(kind).weight == "light"


## Whom house `h` would send if there were no limit: [level, how many].
func _wants(h: Dictionary) -> Array:
	if h.has("n"): # an army of zombies says how many stand there
		return [[int(h.level), int(h.n)]]
	var times := 2 if _twice(h.makes) else 1
	return R.sends(h.makes, int(h.level), int(h.get("parts", 1)), R.merge(who)).map(func(g: Array) -> Array: return [g[0], g[1] * times])


## The `n` units of a level house `i` sends, side by side, with `before` of its others in the middle and `all` of them on the plot.
## If it would send more (`want`), they have the health and damage of all of them together.
func _send(plots: Dictionary, i: int, level: int, want: int, n: int, before: int, all: int) -> void:
	var h: Dictionary = plots[i]
	var now := (n + 1) / 2 if _twice(h.makes) else n
	var share: Dictionary = R.entry(who, h.makes)
	_bulk = float(want) / n * (share.might / R.HOUSES[h.makes].might if share.has("might") else 1.0)
	if h.has("n") and R.is_zombie(h.makes): # a zombie's `might` is for those who fight for somebody else
		_bulk /= R.HOUSES[h.makes].might
	_grown = int(h.get("grown", 0))
	_honed = int(h.get("honed", 0))
	var at: Vector2 = spot(R.plot_at(i))
	var digs: bool = who.has("digs") and i / R.ROWS == 0 and not rival.town.houses.is_empty()
	if digs:
		at = rival.spot([R.DUG, at.y])
	var more: float = who.line * R.lines(plots, i) if who.has("line") else 0.0
	if digs:
		more += who.digs * town.round
	var r: float = D.stats(h.makes).r
	var apart: float = minf(r * APART, maxf(0.0, R.PLOT / 2.0 - r) / sqrt(maxf(1.0, all - 1))) # nobody stands off his plot
	for k in range(before, before + n):
		var off := Vector2.from_angle(k * 2.4) * apart * sqrt(k)
		var to := room_point(0, at + Vector2(off.x * ahead.x, off.y)) # a mirror of the other side's
		if k >= before + now:
			husks.append({"kind": h.makes, "pos": to, "face": ahead.x, "rank": level, "bulk": _bulk, "t": float(who.brood.after), "time": float(who.brood.after), "wave": true})
			_note_gains(husks[-1])
			sent += 1
			continue
		var u := _add_unit(h.makes, to, level)
		_set_down(u, to)
		sent += 1
		u.plot = i
		u.gone = true # nobody waits
		_man(u)
		for x: Dictionary in [u] + u.cargo:
			if digs:
				x.max_hp = R.even(x.max_hp * (1.0 + who.digs * town.round / (1.0 + R.lush(_grown)))) # the two add up
			x.hp = x.max_hp
			if more > 0.0:
				Works._boost(x, {"dmg": more})
	_bulk = 1.0
	_grown = 0
	_honed = 0


## Writes down on a body what it has gained for good.
func _note_gains(x: Dictionary) -> void:
	if _grown > 0:
		x["grown"] = _grown
	if _honed > 0:
		x["honed"] = _honed


## One of the second wave is there: from now on he is of the army as anybody.
func join(u: Dictionary) -> void:
	u.hp = R.even(u.max_hp * who.brood.hp)
	u.gone = true
	began += 1
	whole += u.hp


## How many full lines the house on a plot of ours is in.
func lines_at(plot: int) -> int:
	var plots := {}
	for h: Dictionary in town.houses:
		plots[int(h.plot)] = h
	return R.lines(plots, plot)


## Puts those it comes with (`crew`) into a bus. They are as strong for their kind as the bus is for its own.
func _man(u: Dictionary) -> void:
	var crew: Dictionary = D.stats(u.kind).get("passive", {}).get("crew", {})
	if crew.is_empty():
		return
	var its := [_bulk, _grown, _honed]
	_bulk = rank_power(u) / R.power(crew.kind, u.rank)
	if crew.has("best"): # they have the rank of the best house there is
		_grown = maxi(_grown, Ranks.best(self) * R.RANK)
		_honed = maxi(_honed, _grown)
	for i in int(crew.n):
		var p := _add_unit(crew.kind, u.pos, u.rank)
		units.erase(p)
		_ids.erase(p.id)
		p.plot = u.plot
		p.gone = true
		p.behind = 0.0
		p.rides = u.id
		u.cargo.append(p)
	_bulk = its[0]
	_grown = its[1]
	_honed = its[2]


## Whoever rides in one of these.
static func _aboard(list: Array) -> Array:
	return list.reduce(func(out: Array, u: Dictionary) -> Array: return out if u.cargo.is_empty() else out + u.cargo, [])


## One of ours that fell while it fought for the other side: those inside get out.
func mourn(x: Dictionary) -> void:
	if not x.cargo.is_empty():
		_drop(x, 0)
	super(x)


func _use(u: Dictionary, at: Vector2, which := 0) -> bool:
	if _routed and husks.is_empty() and D.spells(ustats(u))[which].name == "build":
		return false
	if not super(u, at, which):
		return false
	keep_structures()
	return true


## In a pack with a limit on `guns`, or on the other structures (`walls`), the oldest go once there are more.
func keep_structures() -> void:
	if not who.has("pack"):
		return
	for sort: Array in [["guns", true], ["walls", false]]:
		var most: int = int(R.PACKS[who.pack].get(sort[0], 0))
		if most > 0 and turrets.size() > most:
			var list := turrets.filter(func(t: Dictionary) -> bool: return t.has("owner") and t.life > 0.0 and _shoots(t, true) == sort[1])
			for i in maxi(0, list.size() - most):
				list[i].life = 0.0


## `bulk` is what a unit is worth more than one of its house: it stands for several (R.muster), or is another in this pack.
func _add_unit(kind: String, at: Vector2, rank := 1, room := -2) -> Dictionary:
	var u := super(kind, at, rank, room)
	if _bulk != 1.0:
		u.bulk = _bulk
	_note_gains(u)
	if _honed > 0:
		Works._boost(u, {"dmg": R.lush(_honed)}) # beside whatever else he is given, not times it
	if veterans:
		Ranks.enlist(self, u)
	return u


## Some spells are for those of a rank, in an army that has any.
func can_use(u: Dictionary, which := 0) -> bool:
	return super(u, which) and not (veterans and D.spells(ustats(u))[which].get("rank", 0) > vet(u))


## The plots of the houses of which somebody still stands.
func standing() -> Array:
	var out := {}
	for u: Dictionary in _aboard(units) + units:
		if u.hp > 0.0 and _of_house(u):
			out[int(u.plot)] = true
	var at := out.keys()
	at.sort()
	return at


static func _of_house(u: Dictionary) -> bool:
	return u.has("plot") and not u.has("sham") and not u.has("expires")


## The plot furthest in front, of two beside each other the upper one.
static func _front(at: Array) -> int:
	return at.reduce(func(a: int, b: int) -> int: return b if b / R.ROWS > a / R.ROWS or b / R.ROWS == a / R.ROWS and b < a else a)


## Whose houses the fight has made better: all that still stand, but after a lost one only the one that lasted longest.
func honored(result: int) -> Array:
	var at := standing()
	if at.is_empty():
		return [lasted] if lasted >= 0 else []
	return at if result >= 0 else [_front(at)]


## The rank of one of ours, 0 in an army that has none.
func vet(u: Dictionary) -> int:
	return R.ranks(who, u.get("grown", 0))


func rank_power(u: Dictionary) -> float:
	return R.power(u.kind, u.rank) * u.get("bulk", _bulk)


func _add_like(u: Dictionary, kind: String, at: Vector2, rank := 1, room := -2) -> Dictionary:
	_bulk = u.get("bulk", 1.0)
	_grown = u.get("grown", 0)
	_honed = u.get("honed", 0)
	var y := _add_unit(kind, at, rank, room)
	_bulk = 1.0
	_grown = 0
	_honed = 0
	return y


## How much more health one has for what its house has gained for good.
func lush(u: Dictionary) -> float:
	return R.lush(u.get("grown", _grown))


## A finisher of a pack may lift only those who grow, or only those who eat.
func lifts(u: Dictionary, whom: String, v: Dictionary) -> bool:
	match R.entry(who, u.kind).get("lifts", ""):
		"grows":
			return R.GROWERS.has(v.kind)
		"feeds":
			return R.EATERS.has(v.kind)
	return super(u, whom, v)


## In the rounds only those who have grown so far may be worth getting up again.
func may_raise(u: Dictionary, p: Dictionary) -> bool:
	return not u.has("eaten") and (not p.get("ripe", false) or u.get("grown", 0) >= R.RIPE)


## What comes out of an egg: as many beasts as a house of them sends, any that this commander can have by now but another egg, a sleeper,
## a bus or a scout. They take its place in the army, so they are missed when they fall, and what the egg was given is theirs.
func hatch_out(u: Dictionary) -> void:
	units = units.filter(func(v: Dictionary) -> bool: return v.id != u.id)
	_ids.erase(u.id)
	var reached := int(town.get("tier", R.TIERS))
	var pool: Array = who.pool.keys().filter(func(k: String) -> bool: return who.pool[k] <= reached and not R.HOUSES[k].get("scout", false) and not D.stats(k).get("passive", {}).has("egg") and not D.stats(k).get("passive", {}).has("crew") and not D.stats(k).get("passive", {}).has("wakes"))
	if pool.is_empty():
		return
	var kind: String = D.stats(u.kind).passive.egg.of.keys()[u.holds] if u.has("holds") else pool[rng.randi_range(0, pool.size() - 1)]
	var more: float = u.max_hp / unit_stat(u, "hp") # those who dig have more health than their kind
	var of: Dictionary = D.stats(u.kind).passive.egg.get("of", {})
	var n := int(of[kind] if of.has(kind) else R.HOUSES[kind].units)
	if not u.has("expires"):
		whole -= u.max_hp
	for i in n:
		_bulk = u.get("bulk", 1.0) * (R.entry(who, kind).get("might", R.HOUSES[kind].might) / R.HOUSES[kind].might if R.HOUSES.has(kind) else 1.0)
		_grown = u.get("grown", 0)
		_honed = u.get("honed", 0)
		var y := _add_unit(kind, u.pos, u.rank, u.room)
		_bulk = 1.0
		_grown = 0
		_honed = 0
		y.max_hp = R.even(y.max_hp * more)
		y.hp = y.max_hp
		y.gone = true
		if not u.has("expires"):
			whole += y.max_hp # what is left of the army is a part of all that was ever in it
		for k: String in ["plot", "behind", "expires", "boon", "sown"]:
			if u.has(k):
				y[k] = u[k].duplicate() if u[k] is Dictionary else u[k]
	if not u.has("expires"):
		began += n - 1
	events.append({"type": "hatch", "id": u.id, "kind": u.kind, "pos": u.pos, "born": kind})


# --- those who sleep below the land (`wakes`), and Blood Scent ---

func open_tick() -> void:
	super()
	if tick == 1:
		_lie_down()
	_count_lost()
	_rouse()
	if routed() and husks.is_empty(): # what was set up falls in once nobody who can fight is left, or healers behind their posts would hold a fight up
		for t: Dictionary in turrets:
			if t.has("owner"):
				t.life = 0.0


## Whether a unit has a weapon, or will: an egg has.
func _will_fight(u: Dictionary) -> bool:
	return Auto.fights(u) or D.stats(u.kind).get("passive", {}).has("egg")


func _sleeps(u: Dictionary) -> bool:
	return D.stats(u.kind).get("passive", {}).has("wakes")


## Whoever sleeps goes under as the fight begins. He is in none of the lists that others look for somebody in.
func _lie_down() -> void:
	for u: Dictionary in units:
		if _sleeps(u):
			asleep.append(u)
			_ids.erase(u.id)
			events.append({"type": "sleep", "id": u.id, "kind": u.kind, "pos": u.pos})
	if not asleep.is_empty():
		units = units.filter(func(u: Dictionary) -> bool: return not _sleeps(u))


## Who is there only for a while never counts, neither as one of the army nor for one of it. Whoever is led astray or sleeps is not gone.
func _count_lost() -> void:
	var here := rising.size()
	for list: Array in [units, taken, asleep]:
		for u: Dictionary in list:
			here += int(u.hp > 0.0 and not u.has("expires")) + u.cargo.size()
	lost = maxi(0, began - here)
	var rule: Dictionary = R.PACKS[who.pack].get("scent", {}) if who.has("pack") else {}
	if rule.is_empty() or began == 0:
		return
	var step := mini(lost * 10 / began, roundi(rule.most / rule.rate))
	if step > scent:
		events.append({"type": "scent", "step": step})
	scent = step


func _reap() -> void:
	var down := units.filter(func(u: Dictionary) -> bool: return u.hp <= 0.0)
	super()
	dead = down.filter(func(u: Dictionary) -> bool: return u.hp <= 0.0 and not u.has("sham") and not u.has("eaten")).map(func(u: Dictionary) -> Array: return [u.pos, not u.has("expires"), u.get("venom", 0.0), Camps.soft(u.kind), u.get("alight", 0.0) > 0.0])
	var fell := down.filter(func(u: Dictionary) -> bool: return u.hp <= 0.0 and _of_house(u)).map(func(u: Dictionary) -> int: return int(u.plot))
	if not fell.is_empty():
		lasted = _front(fell)
	for u: Dictionary in down:
		if u.hp <= 0.0:
			Bosses.fell(self, u)
		if u.has("venom"):
			u.venom = 0.0 # whoever gets up again is rid of it
		if u.has("alight"):
			u.alight = 0.0


## Whoever lays mines in a fight throws them `ahead` tiles short of the nearest on the ground within `reach`, in the middle and to either side.
func mine_spot(u: Dictionary, p: Dictionary) -> Vector2:
	if marching:
		return Vector2.INF
	if not p.has("ahead"):
		return u.pos
	var foe := NOBODY
	var bd := INF
	for b: Dictionary in _low(near(u.pos, p.reach)):
		var d: float = b.pos.distance_to(u.pos)
		if d < bd and b.body.has("rank"):
			bd = d
			foe = b
	if foe.is_empty():
		return Vector2.INF
	return room_point(0, foe.pos.move_toward(u.pos, p.ahead) + Vector2(0.0, p.radius * [0.0, 1.2, -1.2][(tick + u.id) % 3]))


## A door (`door`: `cut`, and `front`, the cosine of how far to the side it reaches) takes most of a single shot from the front. Splash, rays,
## blows and spells pass it.
func stopped(b: Dictionary, from: Vector2) -> float:
	var x: Dictionary = b.body
	if not x.has("rank"):
		return 1.0
	var door: Dictionary = ustats(x).get("passive", {}).get("door", {})
	if door.is_empty() or Vector2.from_angle(x.face).dot((from - x.pos).normalized()) < door.front:
		return 1.0
	return 1.0 - door.cut


func sealed(x: Dictionary) -> bool:
	return Bosses.sealed(self, x)


func _keep_in_rooms() -> void:
	super()
	Bosses.hang(self)


func untouched(u: Dictionary) -> bool:
	return u.has("limb") or super(u)


func barbs(x: Dictionary) -> float:
	return rank_power(x)


## Whether Blood Scent is for this one.
func keen(u: Dictionary) -> bool:
	return not u.has("expires") and R.entry(who, u.kind).get("scent", false)


## How much faster those attack now.
func scented() -> float:
	return scent * R.PACKS[who.pack].scent.rate if scent > 0 else 0.0


func _passives() -> void:
	super()
	Wild.after(self, dead, rival.dead)
	Venom.work(self)
	if veterans:
		Ranks.honor(self)
	if scent > 0:
		for u: Dictionary in units:
			if keen(u):
				u.aura_rate += scented()
	if not camp.is_empty():
		Camps.work(self)
	if rival.camp.has("ignite"):
		Camps.burn(self, rival.camp.ignite)


## Sleepers wake one after another, each at his share of the army lost, or all at once when nobody else who can fight is left.
func _rouse() -> void:
	for r: Dictionary in rising.duplicate():
		r.t -= DT
		if r.t <= 0.0:
			rising.pop_front()
			_come_up(r.unit, r.pos)
	if asleep.is_empty():
		return
	if not units.any(func(u: Dictionary) -> bool: return not u.has("expires") and _will_fight(u)):
		rouse_all()
	while not asleep.is_empty():
		var w: Dictionary = D.stats(asleep[0].kind).passive.wakes
		if lost < began * (w.at + w.later * woken):
			return
		_stir()


func rouse_all() -> void:
	while not asleep.is_empty():
		_stir()


## The first of the sleepers is on his way. Where he comes up is settled now, and the ground there shakes.
func _stir() -> void:
	var u: Dictionary = asleep.pop_front()
	var at := _behind_them(rising.size())
	woken += 1
	rising.append({"unit": u, "pos": at, "t": R.RISE, "time": R.RISE})
	events.append({"type": "stir", "id": u.id, "kind": u.kind, "pos": at, "time": R.RISE})


## A place behind the last of the enemy's army, for the `k`th who comes up now. A straggler is left behind him.
func _behind_them(k: int) -> Vector2:
	var n := 0
	var x := 0.0
	var y := 0.0
	var last := -INF
	for v: Dictionary in rival.units:
		if v.hp > 0.0 and not v.has("expires"):
			n += 1
			x += v.pos.x * ahead.x
			y += v.pos.y
			last = maxf(last, v.pos.x * ahead.x)
	if n == 0:
		return theirs()
	var to := (minf(last, x / n + R.STRAY) + R.PAST) * ahead.x
	var off := R.BESIDE * float((k + 1) / 2) * (1.0 if k % 2 == 0 else -1.0)
	return room_point(0, Vector2(clampf(to, 1.5, size.x - 1.5), clampf(y / n + off, 1.5, size.y - 1.5)))


func _come_up(u: Dictionary, at: Vector2) -> void:
	_set_down(u, at)
	u.mark = at
	u.order = _rest(at)
	u.target = -1
	u.face = (-ahead).angle()
	u.aim = u.face
	units.append(u)
	_ids[u.id] = u
	events.append({"type": "breach", "id": u.id, "kind": u.kind, "pos": at})


func unit_stat(u: Dictionary, key: String) -> float:
	var x := super(u, key)
	if key == "hp":
		return R.even(x * (1.0 + lush(u)))
	if key == "rate" and wild(u):
		x *= 1.0 + camp.cry.rate
	return Camps.dulled(self, u, key, x)


func haste(u: Dictionary) -> float:
	return super(u) * (1.0 + camp.cry.speed) if wild(u) else super(u)


func _hurt_bug(b: Dictionary, dmg: float, over := 1.0, spell := false) -> void:
	if Camps.bursts(self, b, over):
		return
	var by := _author
	var was: float = b.get("body", {}).get("hp", 0.0)
	super(b, dmg, over, spell)
	if was > 0.0 and b.body.hp < was and not (camp.is_empty() and rival.camp.is_empty()):
		Camps.struck(self, b, by)


## Whether a War Cry drives him on.
func wild(u: Dictionary) -> bool:
	return u.get("wild", 0.0) > 0.0 and camp.has("cry")


func evened(x: float) -> float:
	return R.even(x)


func _max_bark(u: Dictionary) -> float:
	return R.even(super(u) * (1.0 + lush(u)) * (1.0 + (0.0 if D.stats(u.kind).get("passive", {}).has("grove") else _lusher)))


func _poison(b: Dictionary, n: float) -> void:
	Venom.add(self, b, n)


func _envenom(b: Dictionary, u: Dictionary, s: Dictionary) -> void:
	var p: Dictionary = s.get("passive", {})
	if p.has("bursts"):
		Venom.burst(self, b, p.bursts)
	if p.has("venom"):
		Venom.add(self, b, p.venom * rank_power(u))


func _bleed(u: Dictionary, n: float) -> void:
	Blood.pay(self, u, n)


func _again(u: Dictionary, s: Dictionary) -> bool:
	var p: Dictionary = s.get("passive", {}).get("twice", {})
	if p.is_empty() or u.hp <= p.pays * rank_power(u) * Blood.SPARE:
		return false
	Blood.pay(self, u, p.pays * rank_power(u))
	return true


## Nothing hurts one who has fallen and still stands.
func _hurt_squad(x: Dictionary, dmg: float, from := {}, spell := false) -> void:
	if x.get("last_stand", -9) < tick:
		super(x, dmg, from, spell)


func _cured(u: Dictionary, healed: float) -> void:
	Venom.cure(u, healed)
	Camps.thaw(self, u, healed)


func fed(u: Dictionary) -> float:
	return maxf(super(u), grove if grove_at >= tick - 1 else 0.0)


func _move_units() -> void:
	if marching:
		marching = not units.any(func(u: Dictionary) -> bool: return u.target != -1 or u.hp < u.max_hp or (u.pos.x - size.x / 2.0) * ahead.x > -0.5)
	super()


func _walk(u: Dictionary, to: Vector2, speed: float, chase: bool) -> void:
	super(u, _bear_off(u, to) if strides(u) and not marching else to, minf(speed, pace) if marching and not ustats(u).get("passive", {}).get("leads", false) else speed, chase)


## Behind allies who stand and fight nobody queues: he bears off until his way is clear, and so comes round the enemy's flank. Long legs are
## only held up by others who have them.
func _way_round(u: Dictionary, to: Vector2, aim: Vector2, speed: float, plain: bool) -> Vector2:
	return super(u, to, aim if marching else _bear_off(u, aim), speed, plain)


func _bear_off(u: Dictionary, aim: Vector2) -> Vector2:
	var way: Vector2 = aim - u.pos
	var far := way.length()
	if far < 0.5:
		return aim
	if (tick + u.id) % VEER_LOOKS == 0:
		u.veer = _veer(u, way, minf(far, VEER_SEES))
	if u.get("veer", 0.0) == 0.0:
		return aim
	return u.pos + Vector2.from_angle(way.angle() + u.veer) * minf(far, VEER_SEES)


## The least angle off its way at which `u` can go `span` tiles past the allies who stand: to the side it already goes, or else away from
## the middle of the land. 0 if there is none.
func _veer(u: Dictionary, way: Vector2, span: float) -> float:
	var r: float = D.stats(u.kind).r
	var over := strides(u)
	var posts: Array = [] # [where from here, distance to keep]
	for list: Array in [units, turrets]:
		for x: Dictionary in list:
			if x.id == u.id or (x.push > 0.0 or x.air or untouched(x) or strides(x) != over if x.has("rank") else over):
				continue
			var keep: float = r + _radius(x) - HUG
			if x.pos.distance_to(u.pos) < span + keep:
				posts.append([x.pos - u.pos, keep])
	if posts.is_empty():
		return 0.0
	var side: float = signf(u.veer) if u.get("veer", 0.0) != 0.0 else (-1.0 if u.pos.y < R.MIDDLE else 1.0) * (1.0 if way.x > 0.0 else -1.0)
	var ahead_at := way.angle()
	for n in VEER_STEPS + 1:
		for turn: float in [side] if n == 0 else [side, -side]:
			var off := turn * n * VEER_STEP
			var to := Vector2.from_angle(ahead_at + off)
			if n > 0 and not _open_cell(Vector2i((u.pos + to * span).floor())):
				continue
			var free := true
			for p: Array in posts:
				var along: float = p[0].dot(to)
				if along > 0.0 and along <= span and (p[0] - to * along).length() < p[1]:
					free = false
					break
			if free:
				return off
	return 0.0


## Whom a unit fights, by the rules of StarCraft II (docs/rounds.md): it stays with whom it has in reach until he is dead or gone,
## unless somebody more dangerous comes in reach. Else it takes, of all in sight, the most dangerous, and of those the nearest.
func _unit_target(u: Dictionary, s: Dictionary, o: Dictionary) -> Dictionary:
	if s.has("circle") or s.get("passive", {}).has("dive"):
		return super(u, s, o)
	var pull := _puller(u, s)
	if not pull.is_empty():
		u.target = pull.id
		return pull
	var held: int = u.target
	var best := _pick(u, s)
	if embers.is_empty() or held == -1 and (tick + u.id) % 2 != 0 or not best.is_empty() and best.pos.distance_to(u.pos) <= reach(u, s) + s.r + keep_r(best):
		return best
	# With nobody in its own reach it takes one that an Ember Poppy has marked, rather than walk.
	var lit := find(held)
	if lit.is_empty() or lit.hp <= 0.0 or ember_reach(u, s, lit) <= 0.0 or not D.can_hit(s, D.BUGS[lit.kind].get("air", false)) or lit.pos.distance_to(u.pos) - s.r - keep_r(lit) > reach(u, s) + ember_reach(u, s, lit):
		lit = _ember_target(u, s)
	if lit.is_empty():
		return best
	u.target = lit.id
	return lit


## A kind with `stalks` sees as far as that, and goes for whoever fights from far off or not at all before all others.
func _pick(u: Dictionary, s: Dictionary) -> Dictionary:
	var foe: Dictionary = _ids.get(u.target, {})
	var stalks: float = s.get("passive", {}).get("stalks", 0.0)
	var scan: float = maxf(R.SCAN, stalks)
	if foe.get("doze", 0.0) > 0.0:
		foe = {}
	var span: float = reach(u, s) + s.r
	var least: float = s.get("min", 0.0)
	var looks: bool = (tick + u.id) % 8 == 0
	var rank := -1
	if foe.has("slow") and foe.hp > 0.0 and not (s.role == "melee" and foe.get("lift", 0.0) > 0.0):
		var gap: float = foe.pos.distance_to(u.pos)
		if gap >= least and gap <= span + keep_r(foe):
			if not looks:
				return foe
			rank = danger(u, foe) + (3 if stalks > 0.0 and _rear(foe) else 0)
		elif not looks and gap <= maxf(scan + s.r, span) + keep_r(foe) and gap >= least:
			return foe # on the way to him
		else:
			foe = {}
	else:
		foe = {}
		if u.target == -1 and (tick + u.id) % 2 != 0:
			return {}
	var sight := span
	if rank < 0 and not marching: # in step they go on until somebody is in reach
		sight = maxf(scan + s.r, span)
		if u.dash > 0.0 or u.dash_cd <= 0.0:
			sight = maxf(sight, s.get("passive", {}).get("charge", {}).get("range", 0.0) + s.r + 0.6)
	var best: Dictionary = foe
	var near_by := INF
	var able := [D.can_hit(s, false), D.can_hit(s, true) or D.armed(s) and rival.routed()]
	for b: Dictionary in near(u.pos, sight):
		if not able[int(D.BUGS[b.kind].get("air", false))] or s.role == "melee" and b.get("lift", 0.0) > 0.0:
			continue
		var d: float = b.pos.distance_to(u.pos)
		if d < least:
			continue
		var k: int = danger(u, b) + (3 if stalks > 0.0 and _rear(b) else 0)
		if k > rank or k == rank and foe.is_empty() and d < near_by:
			rank = k
			near_by = d
			best = b
			foe = {}
	u.target = best.get("id", -1)
	return best


static var _rears := {} # kind -> rear


## Whether one of theirs belongs behind his front: he reaches far, or has no weapon. Nobody goes for him while he sleeps.
static func _rear(b: Dictionary) -> bool:
	if not b.body.has("rank") or b.get("doze", 0.0) > 0.0:
		return false
	if not _rears.has(b.kind):
		var s := D.stats(b.kind)
		_rears[b.kind] = not D.armed(s) and not D.armed(D.stats(b.kind, true)) or maxf(s.range, D.stats(b.kind, true).range) >= R.FAR
	return _rears[b.kind]


static var _dangers := {} # [kind, moded, whether we fly] -> danger


## How much one of theirs is to be feared by `u`: 2 for who can hurt it, or casts what hurts, 1 for who is only there for a while, 0 for
## everybody else, as healers, scouts, and who cannot reach it.
func danger(u: Dictionary, b: Dictionary) -> int:
	if b.get("doze", 0.0) > 0.0: # nobody wakes him while somebody else is about
		return 0
	var x: Dictionary = b.body
	if x.has("owner") and not _shoots(x, true):
		return 0 # a barricade or a repair post: whom one wants to hit behind it is no less near
	if not x.has("rank") or x.has("expires") and not x.has("sham"): # nobody sees through a mirage
		return 1
	var key := [x.kind, x.moded, u.air]
	if not _dangers.has(key):
		var e := D.stats(x.kind, x.moded)
		_dangers[key] = 2 if D.armed(e) and D.can_hit(e, u.air) or not D.armed(e) and hurts(x.kind) else 0
	return _dangers[key]


## Whoever heals stands as fast as one who fires.
func _heal(u: Dictionary, s: Dictionary) -> bool:
	var busy := super(u, s)
	if u.firing:
		u.push = plants
	return busy


func follow_at(u: Dictionary, lead: Dictionary) -> Vector2:
	var to := super(u, lead)
	return Vector2(to.x, u.pos.y) if marching else to


## Nobody runs home here: who is left alone goes on toward the enemy, up to where he can still cast.
func left_alone(u: Dictionary) -> Vector2:
	var to := goal(u)
	return u.pos if to.distance_to(u.pos) < 6.0 else to


func behind(u: Dictionary) -> float:
	return u.get("behind", 0.0)


## Whether anybody is left: every unit, supports and those who are only there for a while too, and shells about to get up again. Structures
## alone hold nothing.
func stands() -> bool:
	return not husks.is_empty() or not _all().is_empty()


## Whether nobody with a weapon is left. Then those who fly can be hit by all, so
## that a fight comes to its end.
func routed() -> bool:
	if _routed_at != tick:
		_routed_at = tick
		_routed = not (units + taken + _below()).any(func(u: Dictionary) -> bool: return u.hp > 0.0 and not u.has("expires") and _will_fight(u))
	return _routed


var _routed_at := -1
var _routed := false


func _low(list: Array) -> Array:
	return list if rival.routed() else super(list)


static var _hurts := {} # kind -> hurts


## Whether an ability has a damage, sends out young, or sets down a gun.
static func _harms(a: Dictionary) -> bool:
	return a.has("dmg") or a.has("sows") or a.has("turret") and _shoots({"kind": a.turret}, true)


## Whether a kind has a weapon, or casts or sends out what hurts.
static func hurts(kind: String) -> bool:
	if not _hurts.has(kind):
		var s := D.stats(kind)
		var p: Dictionary = s.get("passive", {})
		_hurts[kind] = D.armed(s) or s.role != "heal" and D.armed(D.stats(kind, true)) or D.spells(s).any(_harms) or p.has("drones") or p.has("crew") or p.has("egg") or p.has("spawn") or p.has("sting") or p.has("lays") or p.has("calls")
	return _hurts[kind]


## How much health all that is left has, as a part of what the army began with. It is nothing only when nothing is left.
func share() -> float:
	return _all().reduce(func(sum: float, x: Dictionary) -> float: return sum + x.hp, Bosses.coming(self) if lineage else 0.0) / whole if whole > 0.0 else 0.0


## The same of the units it came with only: what the clock goes by.
func army_share() -> float:
	return _all().reduce(func(sum: float, x: Dictionary) -> float: return sum + (x.hp if x.has("rank") and not x.has("expires") else 0.0), Bosses.coming(self) if lineage else 0.0) / whole if whole > 0.0 else 0.0


func _all() -> Array:
	return _standing(units + taken + _below() + _aboard(units + taken))


## Those of ours who sleep, or are on their way up.
func _below() -> Array:
	return asleep + rising.map(func(r: Dictionary) -> Dictionary: return r.unit)


func _standing(all: Array) -> Array:
	return all.filter(func(x: Dictionary) -> bool: return x.get("hp", 0.0) > 0.0 and not x.has("sham"))


## Whether anybody here can hurt anything the other side has left. Whoever sleeps does not count on either side: if nobody can, he is
## woken (clash.gd).
func can_harm(other: RefCounted) -> bool:
	var there: Array = other._standing(other.units + other.taken + other.turrets).map(func(x: Dictionary) -> bool: return x.get("air", false))
	return not husks.is_empty() or not taken.is_empty() or not rising.is_empty() or units.any(func(u: Dictionary) -> bool:
		if not hurts(u.kind) or u.has("sham") or u.cargo.is_empty() and D.stats(u.kind).get("passive", {}).has("crew"):
			return false
		var s := ustats(u)
		return not D.armed(s) or other.routed() and not there.is_empty() or there.any(func(air: bool) -> bool: return D.can_hit(s, air))) or turrets.any(func(t: Dictionary) -> bool: return _shoots(t, there.has(false) or other.routed() and not there.is_empty()))


## Whether a gun of ours is any use: some hit only what is on the ground, if there is anything (`low`).
static func _shoots(t: Dictionary, low: bool) -> bool:
	var s: Dictionary = D.TURRETS.get(t.kind, {})
	return (s.has("dmg") or s.has("dps")) and (low or s.get("hits", "") != "ground")


## By what a house cost, how many it sends and its level. Whoever comes from none is worth BIT of one.
func stake(x: Dictionary) -> float:
	var part: float = (1.0 / R.HOUSES[x.kind].units if R.HOUSES.has(x.kind) else BIT) * R.level_mult(x.rank) * x.get("bulk", 1.0)
	return part * 0.5 if x.has("expires") and not x.has("sham") else part


## Straight ahead to the middle at first, then whoever is nearest of those it can hit, or else of all.
func goal(u: Dictionary) -> Vector2:
	if marching:
		return Vector2(size.x / 2.0, u.pos.y)
	var s := ustats(u)
	var best := theirs()
	var least := INF
	for b: Dictionary in bugs:
		var d: float = b.pos.distance_squared_to(u.pos) + (0.0 if D.can_hit(s, D.BUGS[b.kind].get("air", false)) or rival.routed() else 1e6)
		if d < least:
			least = d
			best = b.pos
	return best


func _set_down(u: Dictionary, at: Vector2) -> void:
	for k: String in ["pos", "was", "last", "trod"]:
		u[k] = at
