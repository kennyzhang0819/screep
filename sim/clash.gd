extends "res://sim/duel.gd"
## The fight of a round: two saved towns for R.FIGHT seconds, with no commands from anybody. It is won by bringing down the
## other base, or by being ahead when the time is up. The same two towns and seed always end the same way.

const ClashSide := preload("res://sim/clash_side.gd")
const R := preload("res://sim/rounds_defs.gd")

var decided := false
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
	return maxf(0.0, R.FIGHT - float(tick) / D.TICK_HZ)


## Seconds until the next wave, -1 when the last one has come.
func wave_in() -> float:
	return sides[0].waves * R.WAVE - float(tick) / D.TICK_HZ if sides[0].waves < R.WAVES else -1.0


## Who would win if the time were up: 1 the left side, -1 the right one, 0 nobody. Whose base has lost less, and between
## equals whoever holds the middle.
func ahead() -> int:
	var by: float = sides[0].core.hp - sides[1].core.hp
	if by != 0.0:
		return 1 if by > 0.0 else -1
	return 1 if sides[0].holds else -1 if sides[1].holds else 0


func _judge() -> void:
	var down: Array = sides.map(func(s: Mission) -> bool: return s.core.hp <= 0.0)
	if down[0] or down[1]:
		result = 0 if down[0] and down[1] else 1 if down[1] else -1
	elif left() <= 0.0:
		result = ahead()
	else:
		return
	decided = true
	for i in 2:
		var s: Mission = sides[i]
		s.state = "won" if (result > 0) == (i == 0) and result != 0 else "lost"
		s.events.append({"type": "over", "won": s.state == "won", "pos": s.core.pos})


## Plays it out with nobody watching.
func finish() -> int:
	while not decided:
		step()
		for s: Mission in sides:
			s.events.clear()
	return result
