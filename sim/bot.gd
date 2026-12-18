extends RefCounted
## Scripted player for headless checks and screenshots. It uses `LOADOUT`, buys its towers in
## turn onto `spots` in order, and once it has `first_build` towers it spends on upgrading the
## lowest-level tower before building more. `builds` false makes the lazy player that only
## spends its starting money once.

const Sim := preload("res://sim/sim.gd")

const LOADOUT := ["blaster", "cannon", "freezer", "laser", "pulse", "seer"]

var spots: Array = []
var builds := true
var first_build := 4
var _next := 0
var _done_once := false


func _init(tower_spots: Array = [], keep_building := true) -> void:
	spots = tower_spots
	builds = keep_building


func act(sim: Sim) -> void:
	if sim.over() or (not builds and _done_once):
		return
	while _spend(sim):
		pass
	if not builds:
		_done_once = true


func _spend(sim: Sim) -> bool:
	if sim.towers.size() >= first_build or _next >= spots.size():
		var low := {}
		for t: Dictionary in sim.towers:
			if t.level < 2 and (low.is_empty() or t.level < low.level):
				low = t
		if not low.is_empty():
			return sim.upgrade(low.id)
	while _next < spots.size() and not sim.cell_free(spots[_next]):
		_next += 1
	if _next >= spots.size():
		return false
	var kind: String = LOADOUT[_next % LOADOUT.size()]
	if sim.buy(kind, spots[_next]):
		_next += 1
		return true
	return false


## Free cells beside any lane, spread along it from the portal on: for screenshots and the
## title page, where no hand-picked spots exist.
static func rim_spots(sim: Sim) -> Array:
	var lane: Array[Vector2i] = []
	for i in range(1, sim.path.size()):
		var a := Vector2i(sim.path[i - 1].floor())
		var b := Vector2i(sim.path[i].floor())
		var d := (b - a).sign()
		while a != b:
			lane.append(a)
			a += d
	var out: Array = []
	for i in range(1, lane.size(), 3):
		for d: Vector2i in [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]:
			var c := lane[i] + d
			if sim.cell_free(c) and not c in out:
				out.append(c)
				break
	return out


static func switchback_spots() -> Array:
	return [[6, 5], [6, 6], [6, 4], [6, 7], [10, 3], [12, 3], [15, 7], [15, 5], [18, 8], [19, 7], [6, 3], [6, 8], [10, 5], [11, 6], [11, 4]].map(
		func(p: Array) -> Vector2i: return Vector2i(p[0], p[1]))
