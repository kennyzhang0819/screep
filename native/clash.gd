extends "res://sim/clash.gd"
## A Clash whose fight is run by the library in native/bin/ (docs/rust.md). It is opened as ever, then after every tick what the library
## says is written into the same dictionaries, so whoever reads a fight cannot tell. If it cannot, `why` says so and the scripts play the
## fight, or the rest of it. Whether the library may be asked at all is for native/native.gd to say.

const Casters := preload("res://sim/kit_casters.gd")
const ALIKE := 0.01 # how far off a unit may stand at the start: not every processor rounds the last digit alike

var why := "" # it is played by the scripts after all
var core: RefCounted


func open(left: Dictionary, right: Dictionary, game_seed := 1) -> void:
	super(left, right, game_seed)
	core = ClassDB.instantiate("RustClash")
	why = core.open(JSON.stringify(left, "", true, true), JSON.stringify(right, "", true, true), game_seed)
	if why == "" and not _alike():
		why = "the towns are not set down alike"
		super(left, right, game_seed)
	if why != "":
		core = null


## Links every unit to the one the library has in its place, if there is one.
func _alike() -> bool:
	for i in 2:
		var s: ClashSide = sides[i]
		var there: Array = core.newcomers(i)
		var all: Array = s.units + ClashSide._aboard(s.units)
		if there.size() != all.size():
			return false
		var were: Array = all.map(func(u: Dictionary) -> Array: return [u.pos, u.hp])
		for k in there.size():
			var u: Dictionary = all[k]
			if [u.id, u.kind, u.rank] != there[k]:
				return false
			core.link(i, u)
		core.write(i)
		for k in were.size():
			if were[k][0].distance_to(all[k].pos) > ALIKE or absf(were[k][1] - all[k].hp) > ALIKE:
				return false
	for i in 2:
		for id: int in sides[i].shades:
			core.link_shade(i, sides[i].shades[id])
		core.write_shades(i)
	return true


func step() -> void:
	if over():
		return
	if core != null:
		var lost: String = core.step()
		if lost != "":
			_hand_over(lost)
	if core == null:
		super()
		return
	tick += 1
	var moved := [_bodies(0), _bodies(1)]
	for i in 2:
		_stand_ins(i, moved[i])
	_stopped = core.stopped()
	if core.decided():
		decided = true
		result = core.result()
		for i in 2:
			var s: Mission = sides[i]
			s.state = "won" if (result > 0) == (i == 0) and result != 0 else "lost"
			s.events.append({"type": "over", "won": s.state == "won", "pos": s.core.pos})


## The scripts play the rest. What only the library knew of what was in the air is lost: it would miss half of its fields.
func _hand_over(lost: String) -> void:
	push_warning("the scripts go on with a fight at tick %d: %s" % [tick, lost])
	why = lost
	core = null
	for s: ClashSide in sides:
		for z: Dictionary in s.zones:
			if z.kind == "leash": # nobody would let them go
				for x: Dictionary in s.rival.taken.duplicate():
					if x.id == z.whose and not s._unit(z.target).is_empty():
						Casters.let_go(s, x, s._unit(z.target))
		s.shots = []
		s.zones = []
		for u: Dictionary in s.units:
			u.erase("drones")


## What side `i` has, as the library says. Everything keeps its dictionary for as long as it is there, as the view expects. Says whether
## anybody has come or gone.
func _bodies(i: int) -> bool:
	var s: ClashSide = sides[i]
	s.tick += 1
	s.clock += D.DT
	if s.events.size() > 4000:
		s.events.clear()
	var told := s.events.size()
	var new: Array = []
	for u: Array in core.newcomers(i):
		s._next_id = u[0] - 1
		new.append(s._add_unit(u[1], s.core.pos, u[2], 0))
		core.link(i, new[-1])
	s.events.resize(told) # that they came is among those of the library
	var moved: bool = core.write(i)
	for u: Dictionary in new:
		if u.has("sham"):
			u.form = D.sham(u.kind)
		if u.has("mega"):
			u.look = R.mega_look(R.PACKS[s.who.pack].mega, roundi(u.max_hp / D.stats(u.kind).hp))
	if moved:
		s.taken = core.taken(i)
		s.units = core.bodies(i, false)
		s.turrets = core.bodies(i, true)
	var before := {}
	for z: Dictionary in s.zones:
		before[z.serial] = z
	var zones: Array = []
	for z: Dictionary in core.zones(i):
		var known: Dictionary = before.get(z.serial, {})
		known.merge(z, true)
		zones.append(known)
	s.zones = zones
	s.shots = core.shots(i)
	s.asleep = core.asleep(i)
	s.rising = core.rising(i)
	s.husks = core.husks(i)
	var trees: Array = core.feeders(i)
	s.feeders = trees[0]
	s.roots = {0: trees[1]} if trees[1] != -1 else {}
	var stands: Array = core.standing(i)
	s.marching = stands[0]
	s._routed = stands[1]
	s._routed_at = s.tick
	s.rng.state = stands[2]
	s.kills = stands[3]
	s.gathered = stands[3]
	s._next_id = stands[4]
	s.lost = stands[5]
	s.woken = stands[6]
	s.began = stands[7]
	s.points = stands[8]
	s.all_points = stands[9]
	s.beast = stands[10]
	s.called = stands[11]
	s._fell = stands[12]
	s._falls = stands[13]
	var at := 0
	for plot: int in s.owed:
		s.owed[plot][1] = stands[14][at]
		at += 1
	s.whole = stands[15]
	s.events.append_array(core.events(i))
	return moved


## How side `i` has the bodies of the other.
func _stand_ins(i: int, moved: bool) -> void:
	var s: ClashSide = sides[i]
	for id: int in core.strangers(i):
		for x: Dictionary in s.rival.units + s.rival.turrets:
			if x.id == id:
				s.shades[id] = {"id": id, "kind": x.kind, "pos": x.pos, "was": x.pos, "seen_at": x.pos, "hp": x.hp, "max_hp": x.max_hp, "cd": 0.0, "stun": 0.0, "slow": 0.0, "slow_t": 0.0, "target": -1,
					"taunt": -1, "taunt_t": 0.0, "passed": 0, "aim": 0.0, "look": 0, "biting": true, "body": x}
				core.link_shade(i, s.shades[id])
	var bugs: Variant = core.bugs(i)
	var gone: PackedInt64Array = core.write_shades(i)
	if bugs != null:
		s.bugs = bugs
	if moved or bugs != null:
		s._index()
	for id: int in gone: # forget(): whoever is gone stays among the bugs until the next tick, as ever
		s.shades.erase(id)
		s._ids.erase(id)
	s._bucket = core.bucket(i) # near(), which the view asks as well
