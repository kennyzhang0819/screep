extends RefCounted
## A match: two commanders on one land, and the one clock both run on. All a player can do goes through `give`, for a
## person and for the scripted commander (mission_rival.gd) alike, and the same commands on the same ticks play the same
## match again: what two machines would need to play each other.

const D := preload("res://sim/squad_defs.gd")
const M := preload("res://sim/mission_defs.gd")
const Mission := preload("res://sim/mission.gd")
const Works := preload("res://sim/mission_works.gd")

const Auto := preload("res://sim/mission_auto.gd")

const HOLD_LOOKS := 15 # ticks between two looks at who holds the middle
const COMMANDS := ["place", "scrap", "set_makes", "advance", "order", "cast", "set_mode"] # methods of a side

var sides: Array = []
var tick := 0


## The commander on the left, and the one on the right.
func begin(left: String, right: String, game_seed := 1, land := M.FIRST_MISSION) -> void:
	sides = [Mission.new(), Mission.new()]
	sides[0].begin(left, 0, land, game_seed)
	sides[1].begin(right, 1, land, game_seed)
	sides[0].meet(sides[1])
	sides[1].meet(sides[0])
	for s: Mission in sides:
		Works.open(s)
		s.events.clear()
	_watch()


## One command of one side. Troops told something by hand stop acting by themselves.
func give(seat: int, what: String, args: Array) -> Variant:
	if not what in COMMANDS or over():
		return false
	var s: Mission = sides[seat]
	if what in ["order", "cast", "set_mode"]:
		if not M.MICRO:
			return false
		for id: int in args[0] if args[0] is Array else [args[0]]:
			if not s._unit(id).is_empty():
				s._unit(id).led = true
	return s.callv(what, args)


func over() -> bool:
	return sides.any(func(s: Mission) -> bool: return s.over())


func step() -> void:
	if over():
		return
	tick += 1
	# Who goes first changes every tick, so neither side is the quicker.
	var turn: Array = sides if tick % 2 == 0 else [sides[1], sides[0]]
	for s: Mission in turn:
		s.open_tick()
	_watch()
	for s: Mission in turn:
		s.act()
	_watch()
	for s: Mission in turn:
		s.settle()
	_watch()
	for s: Mission in turn:
		s.shoot()
	for s: Mission in turn:
		s._reap()
	for s: Mission in turn:
		s.forget()
	_hold()
	_judge()


## Whoever has more fighters on the other's half holds the middle, and keeps it until the other has more.
func _hold() -> void:
	if tick % HOLD_LOOKS != 0:
		return
	var there: Array = sides.map(func(s: Mission) -> int:
		return s.units.filter(func(u: Dictionary) -> bool: return Auto.fights(u) and not u.has("expires") and (u.pos.x - s.size.x / 2.0) * s.ahead.x > 0.0).size())
	for i in 2:
		if there[i] > there[1 - i] and not sides[i].holds:
			sides[i].holds = true
			sides[1 - i].holds = false
			for s: Mission in sides:
				s.events.append({"type": "middle", "ours": s.holds, "pos": Vector2(s.size) / 2.0})


func _watch() -> void:
	for s: Mission in sides:
		s.watch()


func _judge() -> void:
	if sides.all(func(s: Mission) -> bool: return s.core.hp > 0.0):
		return
	for s: Mission in sides:
		s.state = "lost" if s.core.hp <= 0.0 else "won"
		s.events.append({"type": "over", "won": s.state == "won", "pos": s.core.pos if s.state == "lost" else s.rival.core.pos})


## All that decides how the match goes on, as one number: two machines that agree on it are in step.
func print_of() -> int:
	var all: Array = [tick]
	for s: Mission in sides:
		all.append_array([s.copper, s.tier, s.rng.state])
		for x: Dictionary in s.units + s.turrets:
			all.append_array([x.id, x.pos, x.hp])
	return hash(all)
