extends RefCounted
## Scripted squad player for checks. It takes the first room each draft. Each build phase it rolls
## every room's coins into that room, spends chips on heroes for the thinnest room, a share of the
## rest on paths and the rest on guards for the thinnest room, stands melee on the lane and the
## rest behind, sieges its howitzers once they stand, then starts the wave. Builders set turrets on
## plinths or beside the lane in the build phase and rebuild them there by themselves; each room
## casts at its bugs.
## `active` false makes the idle player that never draws, orders or casts; it still drafts rooms.

const Squad := preload("res://sim/squad.gd")
const D := preload("res://sim/squad_defs.gd")

const PATH_SHARE := 0.4 # of the chips left after heroes, the most spent on paths
const SETTLE := 8.0 # seconds of the build phase the bot waits at most for units to reach their posts

var active := true
var _built := "" # the sim and round whose build phase is done


func _init(plays := true) -> void:
	active = plays


func act(sim: Squad) -> void:
	if sim.state == "draft":
		sim.pick(0)
		return
	if not active or sim.over():
		return
	if sim.state == "build":
		var key := "%d:%d" % [sim.get_instance_id(), sim.round]
		if _built != key:
			_built = key
			_build(sim)
		if _settled(sim):
			for u: Dictionary in sim.units:
				if D.stats(u.kind).has("mode"):
					sim.set_mode(u.id, true)
			sim.ready()
		return
	if sim.tick % 20 == 0:
		_cast(sim)


func _build(sim: Squad) -> void:
	# Each room's coins roll the basic gacha there; the round's chips go on heroes.
	for r in sim.rooms.size():
		while sim.coins_in(r) > 0 and sim.roll(r):
			pass
	for tier: int in [1, 0]:
		while sim.chips >= D.HERO_COST[tier] and sim.summon(tier, _thinnest(sim)):
			pass
	_paths(sim, int(sim.chips * PATH_SHARE))
	# Leftover chips buy guards for the room with the fewest bodies.
	while sim.chips >= D.SHOP.guard and sim.buy("guard", _thinnest(sim)):
		pass
	_post(sim)
	# Builders without a turret set one on a free plinth, else beside the lane, alternating sides;
	# in the wave they rebuild there.
	for u: Dictionary in sim.units:
		var s := sim.ustats(u)
		if u.room >= 0 and s.get("ability", {}).get("name", "") == "build" and sim.find(u.get("built", -1)).is_empty():
			var side := 2.5 if u.id % 2 == 0 else -2.5
			var aim: Vector2 = sim.room_point(u.room, sim.rooms[u.room].centre + Vector2(-1.0 + (u.id % 3), side))
			for c: Vector2i in sim.rooms[u.room].cells:
				if sim.feature_at(Vector2(c)) == "plinth" and sim.can_place(c):
					aim = Vector2(c) + Vector2(0.5, 0.5)
					break
			sim.cast(u.id, aim)


## Each kind's first path, a unit at a time and a room at a time, while the budget lasts.
func _paths(sim: Squad, budget: int) -> void:
	var by_room: Array = []
	for r in sim.rooms.size():
		by_room.append(sim.units.filter(func(u: Dictionary) -> bool: return u.room == r and not D.stats(u.kind).get("paths", []).is_empty()))
	var most := 0
	for list: Array in by_room:
		most = maxi(most, list.size())
	for i in most:
		for list: Array in by_room:
			if i >= list.size():
				continue
			var u: Dictionary = list[i]
			var v: String = D.stats(u.kind).paths[0]
			var cost: int = D.stats(v).cost
			if cost <= budget and sim.specialize(u.id, v):
				budget -= cost


## Ready once every unit with a mode has reached its post, or the bot has waited long enough.
func _settled(sim: Squad) -> bool:
	if sim.build_left < D.BUILD_TIME - SETTLE:
		return true
	for u: Dictionary in sim.units:
		if D.stats(u.kind).has("mode") and not u.moded and u.order.type != "stop":
			return false
	return true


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
			if u.room == r and not u.moded:
				(front if D.stats(u.kind).role == "melee" else back).append(u.id)
		sim.order(front, "attack_move", c)
		sim.order(back, "attack_move", sim.room_point(r, (sim.hive - c).normalized() * 3.0 + c))


func _cast(sim: Squad) -> void:
	# One other ability per room at a time, the way a player would use them.
	for r in sim.rooms.size():
		var near := sim.near(sim.rooms[r].centre, 5.0)
		if near.size() < 3:
			continue
		var aim: Vector2 = near[0].pos
		for u: Dictionary in sim.units:
			if u.room != r or u.ab > 0.0:
				continue
			var s := sim.ustats(u)
			if not s.has("ability") or s.ability.get("auto", false) or s.ability.get("rebuild", false):
				continue
			sim.cast(u.id, aim)
			break
