extends RefCounted
## Scripted player for headless checks and screenshots. Works through `plan` in order,
## waiting until each step is affordable, and keeps towers busy clearing clutter.
## Step: {"op": "build"|"upgrade"|"sell", "kind": String, "at": Vector2i, "wave": int (optional min wave)}

const Defs := preload("res://sim/defs.gd")
const Sim := preload("res://sim/sim.gd")

var plan: Array = []
var next := 0
var clear_clutter := true


func _init(steps: Array = []) -> void:
	plan = steps


func act(sim: Sim) -> void:
	if sim.state in ["won", "lost"]:
		return
	while next < plan.size():
		var s: Dictionary = plan[next]
		if sim.wave < int(s.get("wave", 0)):
			break
		var at: Vector2i = s.at
		var ok := false
		match s.op:
			"build":
				ok = sim.build(s.kind, at)
			"upgrade":
				var t := sim.tower_at(at)
				ok = not t.is_empty() and sim.upgrade(t.id)
			"sell":
				var t := sim.tower_at(at)
				ok = not t.is_empty() and sim.sell(t.id)
		if not ok:
			break
		next += 1
	var busy := _enemy_in_reach(sim)
	var focus := sim.find(sim.focus_id)
	if busy and focus.has("size"):
		sim.set_focus(focus.id)
	elif clear_clutter and not busy and sim.focus_id == -1:
		var p := _clutter_target(sim)
		if not p.is_empty():
			sim.set_focus(p.id)
	if sim.state == "build" and next > 0 and (sim.focus_id == -1 or sim.tick > Sim.TICK_HZ * 30):
		sim.start_wave()


func _enemy_in_reach(sim: Sim) -> bool:
	for t in sim.towers:
		if t.kind == "piggy":
			continue
		for e in sim.enemies:
			if Sim.dist_to(t.pos, e) <= sim.tower_range(t) + 0.5:
				return true
	return false


## Prefers clutter blocking the next build spot, then the weakest piece in reach.
func _clutter_target(sim: Sim) -> Dictionary:
	var want := Vector2i(-1, -1)
	if next < plan.size() and plan[next].op == "build":
		want = plan[next].at
	var best: Dictionary = {}
	var best_score := INF
	for p in sim.props:
		var reach := false
		for t in sim.towers:
			if t.kind != "piggy" and Sim.dist_to(t.pos, p) <= sim.tower_range(t):
				reach = true
				break
		if not reach:
			continue
		var score: float = p.hp
		if Rect2i(p.cell, p.size).has_point(want):
			score -= 100000.0
		if score < best_score:
			best_score = score
			best = p
	return best


static func lights_out_plan() -> Array:
	var s := func(op: String, kind: String, x: int, y: int, w: int = 0) -> Dictionary:
		return {"op": op, "kind": kind, "at": Vector2i(x, y), "wave": w}
	return [
		s.call("build", "slingshot", 8, 2),
		s.call("build", "slingshot", 3, 3),
		s.call("upgrade", "", 8, 2),
		s.call("upgrade", "", 3, 3),
		s.call("build", "piggy", 11, 1),
		s.call("build", "robot", 9, 5),
		s.call("build", "nightlight", 6, 3),
		s.call("build", "mortar", 2, 3),
		s.call("upgrade", "", 8, 2),
		s.call("upgrade", "", 3, 3),
		s.call("upgrade", "", 6, 3),
		s.call("build", "bubble", 7, 2),
		s.call("sell", "", 11, 1, 11),
		s.call("upgrade", "", 9, 5),
		s.call("upgrade", "", 2, 3),
		s.call("upgrade", "", 6, 3),
		s.call("upgrade", "", 9, 5),
		s.call("build", "slingshot", 6, 2),
		s.call("upgrade", "", 6, 2),
		s.call("upgrade", "", 6, 2),
		s.call("upgrade", "", 2, 3),
		s.call("build", "robot", 4, 5),
		s.call("upgrade", "", 4, 5),
		s.call("upgrade", "", 4, 5),
	]
