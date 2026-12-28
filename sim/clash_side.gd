extends "res://sim/mission.gd"
## One town of a round's fight: a side of a match without buildings or money. All it sends stands on the land from the
## start, each on the plot of his house, and marches to the middle. What its commander's rule does in a fight is here, or in mission_knacks.gd
## where a match has it too.

const R := preload("res://sim/rounds_defs.gd")
const BIT := 0.05 # of a house that somebody without one is at stake for
const STEP_UP := 1.5 # times as much for every level: three houses send twice the units of one
const APART := 1.3 # how far units of one house stand apart, in radii

var town := {} # as sim/rounds.gd hands it out
var marching := true # straight ahead and in step, so that the formation holds, until the first of them has somebody to fight or is at the middle
var pace := INF # of the slowest, whom the others wait for
var whole := 0.0 # the health the army began with


func _who(commander: String) -> Dictionary:
	var c: Dictionary = R.COMMANDERS[commander]
	if c.has("hero") and not town.get("hero", false):
		c = c.duplicate()
		c.erase("hero")
	return c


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
	var plots := {}
	for h: Dictionary in town.houses:
		plots[int(h.plot)] = h
	var order := plots.keys()
	order.sort()
	for i: int in order:
		_send(plots, i)
	var front := units.reduce(func(x: float, u: Dictionary) -> float: return maxf(x, u.pos.x * ahead.x), -INF) as float
	for u: Dictionary in units:
		whole += u.max_hp
		u.behind = (front - u.pos.x * ahead.x) * R.DEEP / R.PLOT
		if ustats(u).speed > 0.0:
			pace = minf(pace, ustats(u).speed)


## Everybody house `i` has, side by side.
func _send(plots: Dictionary, i: int) -> void:
	var h: Dictionary = plots[i]
	var n := R.units(h.kind, int(h.level), int(h.get("parts", 1)))
	var light: bool = who.has("brood") and D.stats(h.makes).weight == "light"
	if light:
		n = roundi(n * who.brood.units)
	var at: Vector2 = spot(R.plot_at(i))
	var digs: bool = who.has("digs") and i / R.ROWS == 0 and not rival.town.houses.is_empty()
	if digs:
		at = rival.spot([R.DUG, at.y])
	var more: float = who.line * R.lines(plots, i) if who.has("line") else 0.0
	if digs:
		more += who.digs
	if light:
		more += who.brood.dmg
	var r: float = D.stats(h.makes).r
	var apart: float = minf(r * APART, maxf(0.0, R.PLOT / 2.0 - r) / sqrt(maxf(1.0, n - 1))) # nobody stands off his plot
	for k in n:
		var off := Vector2.from_angle(k * 2.4) * apart * sqrt(k)
		var to := room_point(0, at + Vector2(off.x * ahead.x, off.y)) # a mirror of the other side's
		var u := _add_unit(h.makes, to, int(h.level))
		_set_down(u, to)
		sent += 1
		u.plot = i
		u.gone = true # nobody waits
		if digs:
			u.max_hp = R.even(u.max_hp * (1.0 + who.digs))
		u.hp = u.max_hp
		if more > 0.0:
			Works._boost(u, {"dmg": more})


func rank_power(u: Dictionary) -> float:
	return R.power(u.kind, u.rank)


func unit_stat(u: Dictionary, key: String) -> float:
	return R.even(super(u, key)) if key == "hp" else super(u, key)


func evened(x: float) -> float:
	return R.even(x)


func _max_bark(u: Dictionary) -> float:
	return R.even(super(u))


func _move_units() -> void:
	if marching:
		marching = not units.any(func(u: Dictionary) -> bool: return u.target != -1 or u.hp < u.max_hp or (u.pos.x - size.x / 2.0) * ahead.x > -0.5)
	super()


func _walk(u: Dictionary, to: Vector2, speed: float, chase: bool) -> void:
	super(u, to, minf(speed, pace) if marching else speed, chase)


## Whom a unit fights, by the rules of StarCraft II (docs/rounds.md): it stays with whom it has in reach until he is dead or gone,
## unless somebody more dangerous comes in reach. Else it takes, of all in sight, the most dangerous, and of those the nearest.
func _unit_target(u: Dictionary, s: Dictionary, o: Dictionary) -> Dictionary:
	if s.has("circle") or s.get("passive", {}).has("dive") or _grip(u.id).get("taunt_t", 0.0) > 0.0 or not embers.is_empty():
		return super(u, s, o)
	var foe: Dictionary = _ids.get(u.target, {})
	var span: float = reach(u, s) + s.r
	var least: float = s.get("min", 0.0)
	var looks: bool = (tick + u.id) % 8 == 0
	var rank := -1
	if foe.has("slow") and foe.hp > 0.0 and not (s.role == "melee" and foe.get("lift", 0.0) > 0.0):
		var gap: float = foe.pos.distance_to(u.pos)
		if gap >= least and gap <= span + keep_r(foe):
			if not looks:
				return foe
			rank = danger(u, foe)
		elif not looks and gap <= maxf(R.SCAN + s.r, span) + keep_r(foe) and gap >= least:
			return foe # on the way to him
		else:
			foe = {}
	else:
		foe = {}
		if u.target == -1 and (tick + u.id) % 2 != 0:
			return {}
	var sight := span
	if rank < 0 and not marching: # in step they go on until somebody is in reach
		sight = maxf(R.SCAN + s.r, span)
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
		var k: int = danger(u, b)
		if k > rank or k == rank and foe.is_empty() and d < near_by:
			rank = k
			near_by = d
			best = b
			foe = {}
	u.target = best.get("id", -1)
	return best


static var _dangers := {} # [kind, moded, whether we fly] -> danger


## How much one of theirs is to be feared by `u`: 2 for who can hurt it, or casts what hurts, 1 for who is only there for a while, 0 for
## everybody else, as healers, scouts, and who cannot reach it.
func danger(u: Dictionary, b: Dictionary) -> int:
	var x: Dictionary = b.body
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


## Whether anything is left: every unit, supports and those who are only there for a while too, every gun and wall they set down,
## and shells about to get up again.
func stands() -> bool:
	return not husks.is_empty() or not _all().is_empty()


## Whether nobody with a weapon is left. Then those who hide are seen from everywhere and those who fly can be hit by all, so
## that a fight comes to its end.
func routed() -> bool:
	if _routed_at != tick:
		_routed_at = tick
		_routed = not (units + taken).any(func(u: Dictionary) -> bool: return u.hp > 0.0 and not u.has("expires") and Auto.fights(u))
	return _routed


var _routed_at := -1
var _routed := false


func _spots(x: Dictionary) -> bool:
	return rival.routed() or super(x)


func _low(list: Array) -> Array:
	return list if rival.routed() else super(list)


const HURTS := ["dmg", "turret", "sows"] # what an ability that hurts has: its damage, or whom it sets down
static var _hurts := {} # kind -> hurts


## Whether a kind has a weapon, or casts or sends out what hurts.
static func hurts(kind: String) -> bool:
	if not _hurts.has(kind):
		var s := D.stats(kind)
		var p: Dictionary = s.get("passive", {})
		_hurts[kind] = D.armed(s) or s.role != "heal" and D.armed(D.stats(kind, true)) or D.spells(s).any(func(a: Dictionary) -> bool: return HURTS.any(func(k: String) -> bool: return a.has(k))) or p.has("drones") or p.has("spawn") or p.has("sting")
	return _hurts[kind]


## How much health all that is left has, as a part of what the army began with. It is nothing only when nothing is left.
func share() -> float:
	return _all().reduce(func(sum: float, x: Dictionary) -> float: return sum + x.hp, 0.0) / whole if whole > 0.0 else 0.0


## The same of the units it came with only: what the clock goes by, or whoever sets down the most walls would win.
func army_share() -> float:
	return _all().reduce(func(sum: float, x: Dictionary) -> float: return sum + (x.hp if x.has("rank") and not x.has("expires") else 0.0), 0.0) / whole if whole > 0.0 else 0.0


func _all() -> Array:
	var all := units + taken + turrets + away.map(func(a: Dictionary) -> Dictionary: return a.get("unit", {}))
	return all.filter(func(x: Dictionary) -> bool: return x.get("hp", 0.0) > 0.0 and not x.has("sham"))


## Whether anybody here can hurt anything the other side has left.
func can_harm(other: RefCounted) -> bool:
	var there: Array = other._all().map(func(x: Dictionary) -> bool: return x.get("air", false))
	return not husks.is_empty() or not taken.is_empty() or units.any(func(u: Dictionary) -> bool:
		if not hurts(u.kind) or u.has("sham"):
			return false
		var s := ustats(u)
		return not D.armed(s) or other.routed() and not there.is_empty() or there.any(func(air: bool) -> bool: return D.can_hit(s, air))) or turrets.any(func(t: Dictionary) -> bool: return D.TURRETS.get(t.kind, {}).get("dmg", 0.0) > 0.0)


## By what a house cost and how many it sends. Whoever comes from none is worth BIT of one.
func stake(x: Dictionary) -> float:
	var part: float = (1.0 / R.HOUSES[x.kind].units if R.HOUSES.has(x.kind) else BIT) * pow(STEP_UP, x.rank - 1)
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
	if least >= 1e6: # nobody in sight whom it can hit: it goes and looks for those who hide
		for x: Dictionary in rival.units:
			var d: float = x.pos.distance_squared_to(u.pos)
			if d < least and D.can_hit(s, x.air):
				least = d
				best = x.pos
	return best


func _set_down(u: Dictionary, at: Vector2) -> void:
	for k: String in ["pos", "was", "last", "trod"]:
		u[k] = at
