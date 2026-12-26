extends RefCounted
## A simple scripted commander, to play against until there is a person on the other side. It has the same money, the same
## commands and the same view as a player, and follows one of a few plain plans from start to end: so many miners, pumps
## and houses in this order, then more houses as long as the money lasts.

const M := preload("res://sim/mission_defs.gd")
const Duel := preload("res://sim/duel.gd")
const Mission := preload("res://sim/mission.gd")
const Works := preload("res://sim/mission_works.gd")

const THINK := 15 # ticks between two looks at its money
const ROAD := 1.6 # tiles to either side of the middle it leaves free, for its troops
## What a plan builds in turn: m a miner, p a pump, ^ the next tier, and a house by its place in the commander's list (1 to 4). `then`
## goes round and round once the list is done.
const PLANS := {
	"rush": {"name": "Rush", "first": "1112m12^3m4", "then": "1m2p34^12"},
	"steady": {"name": "Steady", "first": "1m1mp2m^3m4p", "then": "14m2p3^m"},
	"greedy": {"name": "Greedy", "first": "m1mpmmp1m^p4", "then": "4m3^24pm"},
}

var seat := 1
var plan := "steady"
var _at := 0 # how far along the plan it is
var _turn := {} # house kind -> how many of them it has set up, to go through what they make


func _init(on := 1, how := "") -> void:
	seat = on
	plan = how


func act(duel: Duel) -> void:
	var s: Mission = duel.sides[seat]
	if plan == "":
		plan = PLANS.keys()[s.rng.randi_range(0, PLANS.size() - 1)]
	if (duel.tick + seat) % THINK != 0 or s.over():
		return
	var kind := next(s)
	if kind == "^":
		if s.tier >= 1 + M.TIERS.size():
			_at += 1
		elif duel.give(seat, "advance", []):
			_at += 1
			_reassign(duel, s)
		return
	if Works.bar_place(s, kind) == "most":
		_at += 1
		return
	if Works.bar_place(s, kind) != "":
		return
	var at := where(s, kind)
	if at.x < 0.0:
		_at += 1 # no room for it: on to the next thing
		return
	if not duel.give(seat, "place", [kind, at, true]):
		return
	_at += 1
	if M.setup(s.who, kind).of == "house":
		var makes: Array = M.setup(s.who, kind).makes.filter(func(k: String) -> bool: return Works.open_to(s, k))
		duel.give(seat, "set_makes", [s.turrets[-1].id, makes[_turn.get(kind, 0) % makes.size()]])
		_turn[kind] = _turn.get(kind, 0) + 1


## What it saves for now.
func next(s: Mission) -> String:
	var p: Dictionary = PLANS[plan]
	var step: String = p.first[_at] if _at < p.first.length() else p.then[(_at - p.first.length()) % p.then.length()]
	match step:
		"m":
			return s.who.nodes.miner
		"p":
			return s.who.nodes.pump
		"^":
			return "^"
	var houses := M.setups(s.who, "house")
	var house: String = houses[(int(step) - 1) % houses.size()]
	return house if Works.first_of(s, house) != "" else "^" # what it wants is not open yet


## With a new tier every other house that can goes over to it.
func _reassign(duel: Duel, s: Mission) -> void:
	var n := 0
	for t: Dictionary in Works.standing(s, "house"):
		for k: String in M.setup(s.who, t.kind).makes:
			if M.roster(s.who, k).tier == s.tier:
				if n % 2 == 0:
					duel.give(seat, "set_makes", [t.id, k])
				n += 1
				break


## Miners and pumps at the back, houses behind the line, each by the road first.
func where(s: Mission, kind: String) -> Vector2:
	var e: Dictionary = M.setup(s.who, kind)
	var from: Vector2 = s.spot([5.0 if e.of == "node" else s.plan.line - 4.0, s.size.y / 2.0])
	var best := Vector2(-1, -1)
	var bd := INF
	for c: Vector2i in Works.plots(s):
		var at := Vector2(c) + Vector2.ONE * (0.5 if e.wide == 1 else 1.0)
		if absf(at.y - s.size.y / 2.0) < ROAD + e.wide * 0.5 - 0.1:
			continue
		var d := at.distance_squared_to(from)
		if d < bd and Works.fits(s, kind, at):
			bd = d
			best = at
	return best
