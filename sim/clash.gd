extends "res://sim/duel.gd"
## The fight of a round: two saved towns, all of whose units are there from the start, with no commands from anybody. Who
## has nobody left has lost. When the time is up, whoever has more of his army's health left has won. The same two towns
## and seed always end the same way.

const ClashSide := preload("res://sim/clash_side.gd")
const R := preload("res://sim/rounds_defs.gd")

var decided := false
var _stopped := 0 # ticks the clock stood still, or was put back by, and
var _cleared := 0 # those of them that went by while a side was cleared away
var result := 0 # for the left side: 1 won, -1 lost, 0 a draw


func open(left: Dictionary, right: Dictionary, game_seed := 1) -> void:
	sides = [ClashSide.new(), ClashSide.new()]
	sides[0].town = left
	sides[1].town = right
	for i in 2:
		sides[i].begin(sides[i].town.who, i, R.LAND, game_seed)
	sides[0].meet(sides[1])
	sides[1].meet(sides[0])
	for s: ClashSide in sides:
		s.settle_in()
		s.events.clear()
	_watch()


func give(_seat: int, _what: String, _args: Array) -> Variant:
	return false


func over() -> bool:
	return decided


func left() -> float:
	return maxf(0.0, R.FIGHT - float(tick - _stopped) / D.TICK_HZ)


## The clock stops while one side only has to be cleared away, for so long at most.
func _count() -> void:
	if sides[0].routed() != sides[1].routed() and _cleared < R.CLEARING * D.TICK_HZ:
		_cleared += 1
		_stopped += 1
	# A Mega Beast that comes late has some time to fight all the same.
	for s: ClashSide in sides:
		if s.called == tick:
			_stopped += maxi(0, roundi((R.PACKS[s.who.pack].mega.time - left()) * D.TICK_HZ))


## The middle means nothing here.
func _hold() -> void:
	pass


func _judge() -> void:
	for s: ClashSide in sides:
		s.call_beast()
	_count()
	var stands: Array = sides.map(func(s: ClashSide) -> bool: return s.stands())
	if not stands[0] or not stands[1]:
		result = int(stands[0]) - int(stands[1])
	elif left() <= 0.0:
		result = _ahead()
	elif tick % D.TICK_HZ == 0 and not sides[0].can_harm(sides[1]) and not sides[1].can_harm(sides[0]):
		if sides.any(func(s: ClashSide) -> bool: return not s.asleep.is_empty()):
			for s: ClashSide in sides:
				s.rouse_all()
			return
		result = _ahead()
	else:
		return
	decided = true
	for i in 2:
		var s: Mission = sides[i]
		s.state = "won" if (result > 0) == (i == 0) and result != 0 else "lost"
		s.events.append({"type": "over", "won": s.state == "won", "pos": s.core.pos})


## Who has the larger part of his army left, a sleeper with all he has. With none left on either side, what else there is counts, as
## two Mega Beasts.
func _ahead() -> int:
	var by: float = sides[0].army_share() - sides[1].army_share()
	return int(signf(by if by != 0.0 else sides[0].share() - sides[1].share()))


## Plays it out with nobody watching.
func finish() -> int:
	while not decided:
		step()
		for s: Mission in sides:
			s.events.clear()
	return result
