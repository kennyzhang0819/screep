extends RefCounted
## The scripted player of a mission, for tests and tools: lays out a town, fills its slots, escorts the Lantern by day, holds
## round it by night, and takes the bonuses it has time for. It plays plainly, with no micro but abilities.

const D := preload("res://sim/squad_defs.gd")
const M := preload("res://sim/mission_defs.gd")
const Mission := preload("res://sim/mission.gd")
const Works := preload("res://sim/mission_works.gd")
const Slots := preload("res://sim/mission_slots.gd")
const Plot := preload("res://sim/mission_plot.gd")
const Powers := preload("res://sim/mission_powers.gd")
const Knacks := preload("res://sim/mission_knacks.gd")

## The houses it builds in turn.
const HOUSES := {
	"marshal": ["archer_range", "infirmary", "archer_range", "fire_hall", "motor_pool", "archer_range", "archer_range", "motor_pool", "archer_range", "archer_range"],
	"shepherd": ["kennel", "nurse_comb", "great_den", "puffer_pit", "great_den", "kennel", "great_den", "kennel", "great_den", "nurse_comb"],
	"stoker": ["gun_brood", "drill_nest", "roll_yard", "great_mould", "gun_brood", "gun_brood", "drill_nest", "great_mould", "gun_brood", "great_mould"],
	"architect": ["halo_shrine", "prism_bed", "ring_dock", "prism_bed", "mirror_court", "ring_dock", "halo_shrine", "ring_dock", "prism_bed", "ring_dock"],
	"gardener": ["twin_bed", "spore_house", "old_grove", "twin_bed", "old_grove", "thorn_ring", "spore_house", "old_grove", "twin_bed", "old_grove"],
	"fence": ["safehouse", "safehouse", "still", "safehouse", "gun_locker", "still", "gun_locker", "safehouse", "gun_locker", "still"],
}
## And what it wants in each slot.
const FORMS := {
	"marshal": ["howitzer", "walker", "archer", "archer", "medic", "flamer", "archer", "walker", "guard", "archer"],
	"shepherd": ["wolf", "wolf", "wolf", "rhino", "rhino", "rhino", "nurse", "puffer", "quillback", "quillback", "quillback", "mammoth"],
	"stoker": ["walker", "", "howitzer", "", "mammoth", "", "buggy", "borer", "bomber", ""],
	"architect": ["thornblade", "bramble", "ironbark", "bramble", "sun_reed", "bulb", "howitzer", "storm_lotus", "sun_reed", "storm_lotus"],
	"gardener": ["twinbud", "ironbark", "sun_reed", "sporecaller", "twinbud", "bulb", "dew_lens", "sun_reed", "thornblade", "ironbark"],
	"fence": ["harpooner", "grease_monk", "sage", "warden", "fuse_sister", "iron_sergeant", "night_agent", "job"],
}
## Where its halls stand, from the middle of the base: miners go round the first, houses round the second. And when it
## wants each of its halls, houses and pumps, in seconds.
const HALL_AT := [Vector2(-8, -1), Vector2(0, -7), Vector2(-6, 7), Vector2(2, 8)]
const HALLS_BY := [150, 250, 370, 480]
const HOUSES_BY := [40, 85, 140, 200, 265, 330, 410, 500, 600, 700]
const PUMPS_BY := [45, 100, 180, 300, 450, 620]
const MINERS := 20 # more than there are at the start
const HOME_GUNS := [Vector2(10.5, 28.5), Vector2(26.5, 28.5), Vector2(6.5, 28.5), Vector2(18.5, 28.5), Vector2(8.5, 26.5), Vector2(15.5, 28.5)] # at the heads of the two ways up

var bonus := true # whether it goes for the bonus objectives
var _guns_at := {} # beacon -> guns asked for there
var _more := 0 # houses built past those of its plan
var _plan: Array = [] # what it builds, [when, kind, where from the middle of the base]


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

## Whether this is a living gun that stands where it was set.
static func _planted(sim: Mission, u: Dictionary) -> bool:
	return M.setup(sim.who, u.kind).has("unit") and (u.moded or not D.stats(u.kind).has("mode"))


## Everybody it leads.
static func army(sim: Mission) -> Array:
	return sim.units.filter(func(u: Dictionary) -> bool: return not u.has("expires") and not _planted(sim, u) and D.stats(u.kind).speed > 0.0)


func _spend(sim: Mission) -> void:
	_line_up(sim)
	if _set_guns(sim, Plot.beacons_lit(sim)):
		return
	var due := _due(sim)
	if due.is_empty() and sim.copper > 350: # and then more of the same
		var list: Array = HOUSES[sim.who.id]
		due = [0, list[_more % list.size()], sim.core.pos + HALL_AT[1]]
	if due.is_empty():
		return
	var at := _spot(sim, due[1], due[2])
	if at.x >= 0.0 and sim.place(due[1], at, true) and due[0] == 0:
		_more += 1


## Puts what it wants into every open slot, or the first of its list that it can have.
func _line_up(sim: Mission) -> void:
	var can := Slots.allowed(sim)
	var form: Array = FORMS[sim.who.id]
	for i in Slots.count(sim):
		var want: String = form[i % form.size()]
		if want != "" and not want in can:
			if sim.who.has("gang"):
				continue
			want = sim.who.faces[i % sim.who.faces.size()]
		if sim.core.slots[i].kind != want:
			sim.fill(i, want)


## What it should have by now and has not, the oldest first: [since when, kind, where about], or [].
func _due(sim: Mission) -> Array:
	if _plan.is_empty():
		var halls := M.setups(sim.who, "hall")
		for i in MINERS:
			_plan.append([10 + i * 11, sim.who.nodes.copper, HALL_AT[0]])
		for t: int in PUMPS_BY:
			_plan.append([t, sim.who.nodes.oil, HALL_AT[0]])
		for i in HALLS_BY.size():
			_plan.append([HALLS_BY[i], halls[i], HALL_AT[i]])
		for i in HOUSES_BY.size():
			_plan.append([HOUSES_BY[i], HOUSES[sim.who.id][i], HALL_AT[1]])
		_plan.sort()
	var wants := {sim.who.nodes.copper: sim.plan.home.miners.size()}
	for p: Array in _plan:
		if p[0] > sim.clock:
			break
		wants[p[1]] = wants.get(p[1], 0) + 1
		if Works.count(sim, p[1]) < wants[p[1]] and Works.bar_place(sim, p[1]) != "oil":
			return [p[0], p[1], sim.core.pos + p[2]]
	return []


## The free place for this nearest to `mid` that leaves the ground of its halls free.
func _spot(sim: Mission, kind: String, mid: Vector2) -> Vector2:
	var hall: bool = M.setup(sim.who, kind).of == "hall"
	for d: Vector2 in Works.around(9.0):
		var cells := sim.footprint(mid + d, M.setup(sim.who, kind).wide)
		if not hall and HALL_AT.any(func(h: Vector2) -> bool: return sim.footprint(sim.core.pos + h, 3).intersects(cells)):
			continue
		var at := Vector2(cells.position) + Vector2(cells.size) / 2.0
		if Works.fits(sim, kind, at):
			return at
	return Vector2(-1, -1)


## Guns at the gates of the base first, then round every beacon while the Lantern stands there.
func _set_guns(sim: Mission, lit: int) -> bool:
	var home := 0
	for t: Dictionary in sim.turrets + sim.units:
		if (t.get("of", "") == "gun" or t.has("rank") and _planted(sim, t)) and t.pos.distance_to(sim.core.pos) < 24.0:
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
		elif bonus and not l.rolling and not l.rests and not open.is_empty() and Plot.leaves_in(sim) > trip + 12.0:
			goal = there
		elif not l.rests and haul > 0.0 and Plot.leaves_in(sim) < 25.0:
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
					if shells.size() >= 2 and sim.copper >= shells[0].copper * 2:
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
