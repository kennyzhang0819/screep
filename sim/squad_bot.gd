extends RefCounted
## Scripted squad player for checks and the title backdrop. Each build phase it rolls every coin,
## spends chips on heroes and then guards for the thinnest room, stands melee on the lane and the
## rest behind, then starts the wave. Builders set turrets beside the lane; each room casts at its bugs.
## `active` false makes the idle player that never draws, orders or casts.

const Squad := preload("res://sim/squad.gd")
const D := preload("res://sim/squad_defs.gd")

var active := true


func _init(plays := true) -> void:
	active = plays


func act(sim: Squad) -> void:
	if not active or sim.over():
		return
	if sim.state == "build":
		_build(sim)
		sim.ready()
		return
	if sim.tick % 20 == 0:
		_cast(sim)


func _build(sim: Squad) -> void:
	# Coins roll the basic gacha; the round's chips go on heroes.
	while sim.coins > 0 and sim.roll():
		pass
	for tier: int in [1, 0]:
		while sim.chips >= D.HERO_COST[tier]:
			sim.summon(tier)
	# Leftover chips buy guards for the room with the fewest bodies.
	while sim.chips >= D.SHOP.guard:
		sim.buy("guard", _thinnest(sim))
	_post(sim)


func _thinnest(sim: Squad) -> int:
	var count: Array = []
	count.resize(sim.rooms.size())
	count.fill(0)
	for u: Dictionary in sim.units:
		if u.room >= 0:
			count[u.room] += 1
	return count.find(count.min())


## In every room melee stand on the lane and everyone else a little toward the hive.
func _post(sim: Squad) -> void:
	for r in sim.rooms.size():
		var c: Vector2 = sim.rooms[r].centre
		var front: Array = []
		var back: Array = []
		for u: Dictionary in sim.units:
			if u.room == r:
				(front if D.stats(u.kind).role == "melee" else back).append(u.id)
		sim.order(front, "attack_move", c)
		sim.order(back, "attack_move", c + Vector2(3.0, 0))


func _cast(sim: Squad) -> void:
	# Builders keep a turret up beside the lane, alternating sides.
	for u: Dictionary in sim.units:
		if u.ab <= 0.0 and u.room >= 0 and D.stats(u.kind).ability.name == "build":
			var side := 2.5 if u.id % 2 == 0 else -2.5
			sim.cast(u.id, sim.rooms[u.room].centre + Vector2(-1.0 + (u.id % 3), side))
	# One other ability per room at a time, the way a player would use them.
	for r in sim.rooms.size():
		var near := sim.near(sim.rooms[r].centre, 5.0)
		if near.size() < 3:
			continue
		var aim: Vector2 = near[0].pos
		for u: Dictionary in sim.units:
			if u.room != r or u.ab > 0.0:
				continue
			var name: String = D.stats(u.kind).ability.name
			if name == "build" or name == "mend" and u.hp > u.max_hp * 0.8:
				continue
			sim.cast(u.id, aim)
			break
