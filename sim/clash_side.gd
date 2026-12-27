extends "res://sim/mission.gd"
## One town of a round's fight: a side of a match without buildings or money. All it sends stands on the land from the
## start, each on the plot of his house, and marches to the middle. What its commander's rule does in a fight is here, or in mission_knacks.gd
## where a match has it too.

const R := preload("res://sim/rounds_defs.gd")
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
	var n := R.units(h.kind, int(h.level))
	var light: bool = who.has("brood") and D.stats(h.makes).weight == "light"
	if light:
		n = roundi(n * who.brood.units)
	var at: Vector2 = spot(R.plot_at(i))
	var digs: bool = who.has("digs") and i / R.ROWS == 0 and not rival.town.houses.is_empty()
	if digs:
		at = rival.spot([R.DUG, at.y])
	var r: float = D.stats(h.makes).r
	var apart: float = minf(r * APART, maxf(0.0, R.PLOT / 2.0 - r) / sqrt(maxf(1.0, n - 1))) # nobody stands off his plot
	var kin: float = R.KIN * R.kin(plots, i).size()
	for k in n:
		var off := Vector2.from_angle(k * 2.4) * apart * sqrt(k)
		var to := room_point(0, at + Vector2(off.x * ahead.x, off.y)) # a mirror of the other side's
		var u := _add_unit(h.makes, to, int(h.level))
		_set_down(u, to)
		sent += 1
		u.plot = i
		u.kin = kin
		u.gone = true # nobody waits
		u.max_hp *= (1.0 + kin) * (who.brood.hp if light else 1.0)
		u.hp = u.max_hp
		var more: float = kin + (who.line if who.has("line") and R.in_line(plots, i) else 0.0)
		if more > 0.0:
			Works._boost(u, {"dmg": more})


func rank_power(u: Dictionary) -> float:
	return R.power(u.kind, u.rank)


func _move_units() -> void:
	if marching:
		marching = not units.any(func(u: Dictionary) -> bool: return u.target != -1 or u.hp < u.max_hp or (u.pos.x - size.x / 2.0) * ahead.x > -0.5)
	super()


func _walk(u: Dictionary, to: Vector2, speed: float, chase: bool) -> void:
	super(u, to, minf(speed, pace) if marching else speed, chase)


## Whoever has begun on somebody goes on until he is dead or out of reach, however near another comes. So those who stand in
## front are the ones who are fought.
func _unit_target(u: Dictionary, s: Dictionary, o: Dictionary) -> Dictionary:
	var foe: Dictionary = _ids.get(u.target, {})
	if foe.has("slow") and foe.hp > 0.0 and foe.get("taunt_t", 0.0) <= 0.0 and not (s.role == "melee" and foe.get("lift", 0.0) > 0.0):
		var gap: float = foe.pos.distance_to(u.pos)
		if gap >= s.get("min", 0.0) and gap <= reach(u, s) + s.r + keep_r(foe) + (R.HOLD_ON if s.role == "melee" else 0.0):
			return foe
	return super(u, s, o)


func follow_at(u: Dictionary, lead: Dictionary) -> Vector2:
	var to := super(u, lead)
	return Vector2(to.x, u.pos.y) if marching else to


func behind(u: Dictionary) -> float:
	return u.get("behind", 0.0)


## Whether anybody is left who can hurt somebody: on the land, under it, or about to get up again. Who is only there for a while
## does not count, nor do healers and scouts, who would only wait for the clock.
func stands() -> bool:
	return not husks.is_empty() or _army().any(func(u: Dictionary) -> bool: return hurts(u.kind))


static var _hurts := {} # kind -> hurts


static func hurts(kind: String) -> bool:
	if not _hurts.has(kind):
		var s := D.stats(kind)
		var a: Dictionary = s.get("ability", {})
		var p: Dictionary = s.get("passive", {})
		_hurts[kind] = D.armed(s) or s.role != "heal" and D.armed(D.stats(kind, true)) or a.has("dmg") or a.has("turret") or p.has("drones") or p.has("spawn") or p.has("sting")
	return _hurts[kind]


## The part of the army's health that is left.
func share() -> float:
	return _army().reduce(func(sum: float, u: Dictionary) -> float: return sum + u.hp, 0.0) / whole if whole > 0.0 else 0.0


func _army() -> Array:
	var all := units + away.map(func(a: Dictionary) -> Dictionary: return a.get("unit", {}))
	return all.filter(func(u: Dictionary) -> bool: return u.get("hp", 0.0) > 0.0 and not u.has("expires"))


## Straight ahead to the middle at first, then whoever is nearest of those it can hit, or else of all.
func goal(u: Dictionary) -> Vector2:
	if marching:
		return Vector2(size.x / 2.0, u.pos.y)
	var s := ustats(u)
	var best := theirs()
	var least := INF
	for b: Dictionary in bugs:
		var d: float = b.pos.distance_squared_to(u.pos) + (0.0 if D.can_hit(s, D.BUGS[b.kind].get("air", false)) else 1e6)
		if d < least:
			least = d
			best = b.pos
	return best


func _set_down(u: Dictionary, at: Vector2) -> void:
	for k: String in ["pos", "was", "last", "trod"]:
		u[k] = at
