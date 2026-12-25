extends RefCounted
## The scripted player of a mission, for tests and tools: opens the economy, escorts the Lantern by day, holds
## round it by night, and takes the bonuses it has time for. It plays plainly, with no micro but abilities.

const D := preload("res://sim/squad_defs.gd")
const M := preload("res://sim/mission_defs.gd")
const Mission := preload("res://sim/mission.gd")
const Works := preload("res://sim/mission_works.gd")
const Plot := preload("res://sim/mission_plot.gd")
const Powers := preload("res://sim/mission_powers.gd")
const Knacks := preload("res://sim/mission_knacks.gd")

## What share of the army each kind should be, and the order in which outlaws are hired.
const ARMY := {
	"marshal": {"archer": 10, "guard": 5, "medic": 2, "flamer": 2, "howitzer": 2, "walker": 2},
	"shepherd": {"wolf": 6, "quillback": 8, "rhino": 3, "nurse": 2, "puffer": 3, "mammoth": 1},
	"stoker": {"buggy": 6, "borer": 6, "walker": 5, "howitzer": 3, "snapmine": 2, "mammoth": 1},
	"architect": {"bramble": 7, "thornblade": 5, "ironbark": 4, "bulb": 2, "howitzer": 2, "sun_reed": 2, "storm_lotus": 1},
	"gardener": {"twinbud": 8, "thornblade": 4, "ironbark": 4, "bulb": 2, "sporecaller": 2, "sun_reed": 2, "dew_lens": 1},
}
const HIRE := ["grease_monk", "warden", "sage", "fuse_sister", "iron_sergeant", "night_agent"]
const STUDY := ["weapons", "armor", "patch", "entrench", "flock", "coals", "threads", "deep", "weapons", "barrels", "graves", "feed", "master", "tall", "boilers", "mirrors", "guns", "armor", "hot_pods", "litter", "weapons", "armor"]
const HOME_GUNS := [Vector2(15.5, 63.5), Vector2(28.5, 72.0), Vector2(20.5, 63.5), Vector2(28.5, 81.5), Vector2(18.0, 66.0), Vector2(26.5, 73.5)] # at the heads of the two ways up

var bonus := true # whether it goes for the bonus objectives
var _guns_at := {} # beacon -> guns asked for there


func act(sim: Mission) -> void:
	if sim.over():
		return
	if sim.tick % 15 == 0:
		_spend(sim)
	if sim.tick % 10 == 3:
		_command(sim)
	if sim.tick % 6 == 1:
		_cast(sim)
		_call(sim)


# --- money ---

static func army(sim: Mission) -> Array:
	return sim.units.filter(func(u: Dictionary) -> bool: return u.kind != sim.who.worker.kind and not u.has("expires") and not (u.moded and u.kind == "whip_worm") and D.stats(u.kind).speed > 0.0)


func _spend(sim: Mission) -> void:
	var hands := sim.units.filter(func(u: Dictionary) -> bool: return u.kind == sim.who.worker.kind)
	var lit := Plot.beacons_lit(sim)
	var want := 0
	for f in lit + 1:
		want += Works.crews(sim, f).y + Works.crews(sim, f, "oil").y
	want = mini(want, 19 if sim.clock < 260.0 else 24 if sim.clock < 520.0 else 30)
	if hands.size() + Works.ordered(sim, sim.who.worker.kind) * sim.who.worker.n < want:
		_train(sim, "core", sim.who.worker.kind)
	for f in lit + 1:
		var c := Works.crews(sim, f, "oil")
		if c.x < c.y and sim.mined.chips > 200 * (f + 1) and sim.oil < 300:
			for u: Dictionary in hands:
				if u.get("job", {}).get("do", "") == "mine" and Works.seam(sim, u.job.seam).what == "chips":
					for s: Dictionary in sim.seams:
						if s.field == f and s.what == "oil" and s.left > 0:
							sim.mine([u.id], s.id)
					break
	var works := sim.turrets.filter(func(t: Dictionary) -> bool: return t.get("of", "") == "works").size()
	var enough := 1 + int(sim.clock > 60.0) + int(sim.clock > 230.0) + int(sim.clock > 420.0) + int(sim.clock > 640.0)
	if works < mini(enough, sim.who.works.max):
		if sim.place(sim.who.works.kind, sim.core.pos + Vector2(7.0, [-6.0, -9.0, 6.0, 9.0, 12.0][works - 1])):
			return
		if sim.chips < sim.who.works.chips:
			return # saving for it
	if _set_guns(sim, lit):
		return
	var labs := sim.turrets.filter(func(t: Dictionary) -> bool: return t.get("of", "") == "lab").size()
	if labs < int(sim.clock > 150.0) + int(sim.clock > 600.0):
		if sim.place(sim.who.lab.kind, sim.core.pos + Vector2(3.5 + 3.5 * labs, 7.5)):
			return
		if sim.chips < sim.who.lab.chips:
			return
	for t: Dictionary in Works.makers(sim, "lab"):
		if not t.queue.is_empty():
			continue
		for id: String in STUDY:
			if not Works.next_level(sim, id).is_empty() and not Works.studying(sim, id):
				if sim.research(t.id, id):
					return
				break
	if sim.who.has("gang"):
		_hire(sim)
		return
	var mix: Dictionary = ARMY[sim.who.id]
	var have := {}
	for u: Dictionary in sim.units:
		if u.kind == "bigbloom": # was two Twinbuds
			have.twinbud = have.get("twinbud", 0) + 2
		else:
			have[u.kind] = have.get(u.kind, 0) + 1
	var best := ""
	var low := INF
	for k: String in mix:
		var e := M.roster(sim.who, k)
		var share: float = (have.get(k, 0) + Works.ordered(sim, k) * e.get("n", 1)) / float(mix[k])
		if share < low and sim.oil >= e.get("oil", 0):
			low = share
			best = k
	if best != "" and Works.makers(sim, "works").any(func(t: Dictionary) -> bool: return t.queue.size() < 2):
		_train(sim, "works", best)


## Orders one lot where it would be done first.
func _train(sim: Mission, of: String, kind: String) -> bool:
	var t := Works.quickest(sim, Works.makers(sim, of).map(func(w: Dictionary) -> int: return w.id), of)
	return not t.is_empty() and sim.train(t.id, kind)


func _hire(sim: Mission) -> void:
	for k: String in HIRE:
		if Works.outlaw(sim, k).is_empty() and sim.gang.size() < 5:
			_train(sim, "works", k)
			if sim.gang.size() + Works.ordered(sim, k) < Works.slots(sim):
				return
			break
	for t: Dictionary in Works.makers(sim, "lab"):
		if not t.queue.is_empty():
			continue
		var low := {}
		for g: Dictionary in sim.gang:
			if not Works.next_level(sim, "rank:" + g.kind).is_empty() and not Works.studying(sim, "rank:" + g.kind) and (low.is_empty() or g.rank < low.rank):
				low = g
		if not low.is_empty():
			sim.research(t.id, "rank:" + low.kind)


## Guns at the gates of the base first, then round every beacon while the Lantern stands there.
func _set_guns(sim: Mission, lit: int) -> bool:
	var home := 0
	for t: Dictionary in sim.turrets + sim.units:
		if (t.get("of", "") == "gun" or t.has("rank") and M.setup(sim.who, t.kind).has("unit") and (t.moded or not D.stats(t.kind).has("mode"))) and t.pos.distance_to(sim.core.pos) < 24.0:
			home += 1
	var want := int(sim.clock > 90.0) + int(sim.clock > 140.0) + int(sim.clock > 330.0) + int(sim.clock > 500.0) + int(sim.clock > 700.0) + int(sim.clock > 800.0)
	var kinds: Array = sim.who.guns.map(func(g: Dictionary) -> String: return g.get("kind", g.get("unit")))
	if home < want:
		if sim.place(kinds[home % 2 if sim.oil > 80 else 0], HOME_GUNS[home]):
			return true
	if sim.lantern.docked >= 0 and _guns_at.get(lit, 0) < 3 + lit and sim.phase == "day" and sim.left < 150.0:
		var n: int = _guns_at.get(lit, 0)
		var at: Vector2 = sim.lantern.pos + Vector2.from_angle(n * TAU / (3 + lit) + 0.6) * 4.5
		_guns_at[lit] = n + int(sim.place(kinds[n % 2 if sim.oil > 80 else 0], at) or Works.site(sim, kinds[0], at).x < 0.0)
	return false


# --- the army ---

func _command(sim: Mission) -> void:
	var all := army(sim)
	if all.is_empty():
		return
	var mid := Vector2.ZERO
	for u: Dictionary in all:
		mid += u.pos / all.size()
	var l: Dictionary = sim.lantern
	var goal: Vector2 = l.pos
	var near_core := sim.near(sim.core.pos, 15.0).filter(func(b: Dictionary) -> bool: return not b.has("asleep"))
	if sim.phase == "day":
		var open: Array = sim.bonuses.filter(func(b: Dictionary) -> bool: return b.state == "open")
		var there: Vector2 = sim._spot(open[0].at) if not open.is_empty() else Vector2.ZERO
		var trip := mid.distance_to(there) * 1.4 / 3.0
		var haul: float = (Plot.goal_way(sim) - l.way) / sim.plan.lantern.speed
		if near_core.size() >= 7 and mid.distance_to(sim.core.pos) < 45.0:
			goal = near_core[0].pos
		elif bonus and l.held and l.docked >= 0 and not open.is_empty() and sim.left > trip * 2.0 + 25.0 and sim.spent > 15.0 and l.docked + 1 == sim.day:
			goal = there
		elif l.held:
			if sim.day > 1 and l.docked + 1 < sim.day or sim.day == 1 and l.docked < 0 and sim.clock > 85.0:
				sim.hold_lantern(false)
		elif haul > 0.0:
			goal = sim.on_way(minf(l.way + 6.5, Plot.goal_way(sim) + 3.0))
			# Whoever is awake along the way first.
			for b: Dictionary in sim.near(goal, 7.0):
				goal = b.pos
				break
	else:
		var foes := sim.near(l.pos, 9.0)
		if foes.size() >= 3:
			goal = foes[0].pos
	for u: Dictionary in all:
		var siege: bool = D.stats(u.kind).has("mode") and u.kind in ["howitzer", "iron_sergeant", "snapmine"]
		var dug: bool = sim.phase != "day" and u.pos.distance_to(l.pos) < 7.0
		if siege and u.moded != dug and u.shift <= 0.0:
			sim.set_mode(u.id, dug)
		if siege and u.moded or u.has("reel"):
			continue
		if sim.phase != "day" and goal == l.pos:
			var at: Vector2 = l.pos + Vector2.from_angle(u.id * 2.4) * (3.2 + (u.id % 3) * 0.8)
			if u.order.type == "stop" and u.pos.distance_to(l.pos) > 7.0 or u.order.type == "attack_move" and u.order.at.distance_to(l.pos) > 7.5:
				sim.order([u.id], "attack_move", sim.room_point(0, at))
		elif u.order.type == "stop" and u.pos.distance_to(goal) > 3.0 or u.order.type != "stop" and u.order.at.distance_to(goal) > 3.5:
			sim.order([u.id], "attack_move", sim.room_point(0, goal + Vector2.from_angle(u.id * 2.4) * minf(2.0, 0.3 * sqrt(all.size()))))


func _cast(sim: Mission) -> void:
	for u: Dictionary in sim.units:
		var a: Dictionary = sim.ustats(u).get("ability", {})
		if a.is_empty() or a.get("auto", false) or not sim.can_use(u):
			continue
		var pick := {}
		match a.name:
			"dominate":
				for b: Dictionary in sim.near(u.pos, a.reach):
					if D.BUGS[b.kind].weight == "heavy" and not D.BUGS[b.kind].get("still", false) and b.kind != "gravemaw" and b.hp > pick.get("worth", 0.0):
						pick = {"at": b.pos, "worth": b.hp}
			"shield":
				if sim.near(u.pos, a.radius + 1.0).size() >= 4:
					pick = {"at": u.pos}
			"rampart":
				var foes := sim.near(u.pos, 4.0)
				if foes.size() >= 7:
					pick = {"at": u.pos.lerp(foes[0].pos, 0.6)}
			"barrage", "meteor", "toss_young":
				var at := _crowd(sim, u.pos, a.reach, a.radius, 4)
				if at != Vector2.INF:
					pick = {"at": at}
			"yamato":
				for b: Dictionary in sim.near(u.pos, a.reach):
					if b.hp > maxf(400.0, pick.get("worth", 0.0)):
						pick = {"at": b.pos, "worth": b.hp}
			_:
				for kit: GDScript in Mission.MORE:
					if pick.is_empty():
						pick = kit.advise(sim, u, a)
		if not pick.is_empty():
			sim.cast(u.id, pick.at)


## The place within `reach` of `mid` with the most zombies awake round it, INF under `least`.
func _crowd(sim: Mission, mid: Vector2, reach: float, r: float, least: int) -> Vector2:
	var foes := sim.near(mid, reach).filter(func(b: Dictionary) -> bool: return not b.has("asleep"))
	var best := Vector2.INF
	var most := least - 1
	for i in range(0, foes.size(), maxi(1, foes.size() / 10)):
		var n := sim.near(foes[i].pos, r).size()
		if n > most:
			most = n
			best = foes[i].pos
	return best


func _call(sim: Mission) -> void:
	for i in sim.who.powers.size():
		if Powers.bar(sim, i) != "":
			continue
		var p: Dictionary = sim.who.powers[i]
		for mid: Vector2 in [sim.lantern.pos, sim.core.pos]:
			var at := Vector2.INF
			match p.id:
				"shelling", "fog", "slag", "lance":
					at = _crowd(sim, mid, 14.0, p.radius, 8 if p.id != "lance" else 5)
				"still":
					at = _crowd(sim, mid, 10.0, p.radius, 14)
				"relight":
					var shells := Knacks.husks_at(sim, mid, 14.0)
					if shells.size() >= 2 and sim.chips >= shells[0].chips * 2:
						at = shells[0].pos
				"hedge":
					at = _crowd(sim, mid, 11.0, 2.5, 9)
					if at != Vector2.INF:
						at = at.lerp(mid, 0.35)
				"spring":
					var sore := sim.units.filter(func(u: Dictionary) -> bool: return u.pos.distance_to(mid) < 9.0 and u.hp < u.max_hp * 0.6)
					if sore.size() >= 5:
						at = sore[0].pos
				"bribe":
					at = _crowd(sim, mid, 12.0, p.radius, 10)
				"summon", "rain":
					if sim.near(mid, 12.0).filter(func(b: Dictionary) -> bool: return not b.has("asleep")).size() >= (18 if p.id == "summon" else 12):
						at = mid + Vector2(2.5, 0.0)
				"raise":
					var dead := sim.graves.filter(func(g: Dictionary) -> bool: return g.pos.distance_to(mid) < 9.0)
					if dead.size() >= 8 and sim.near(mid, 10.0).size() >= 5:
						at = dead[dead.size() / 2].pos
			if at != Vector2.INF and sim.power(i, at):
				break
