extends RefCounted
## A strong scripted squad player, for balance: what a good player does, with a player's commands
## and a quick player's hands. Each room makes its stand at the hall mouth the bugs come through:
## the toughest bodies in an arc round it, cones and healers behind them, everyone else as close as
## their range asks. Coins become chips, and chips buy enough front, enough healers,
## then whatever hurts a crowd most. Abilities go one at a time at the thickest bunch in reach, never at bugs that are
## already as good as dead.

const Squad := preload("res://sim/squad.gd")
const D := preload("res://sim/squad_defs.gd")

const HANDS := 10 # ticks between two casts
const WAIT := 14.0 # seconds of the build phase it waits at most for units to reach their places

## Knobs the balance tool can turn.
var opts := {"arc": 2.2, "buy": "crowd", "front": 0.2, "heal": 0.14, "hero": false, "cash": 2.0}
var _built := ""
var _since := 0
var _slots := {} # unit id -> where it should stand
var _next_cast := 0
var _seen := {} # bug id -> where it was at the last look, for leading a shot


func act(sim: Squad) -> void:
	if sim.over():
		return
	if sim.state == "draft":
		sim.pick(0)
		return
	if sim.state == "build":
		var key := "%d:%d" % [sim.get_instance_id(), sim.round]
		if _built != key:
			_built = key
			_since = sim.tick
			_spend(sim)
			_form(sim)
		if sim.tick % 6 == 0 and (_walk(sim) or sim.tick - _since > WAIT * Squad.TICK_HZ):
			_dig_in(sim)
			sim.ready()
		return
	if sim.tick >= _next_cast and not sim.bugs.is_empty():
		_next_cast = sim.tick + HANDS
		_cast(sim)


# --- the build phase ---

func _spend(sim: Squad) -> void:
	var front := sim.rooms.size() - 1
	while sim.coins > 0:
		if sim.coins <= opts.cash:
			sim.exchange()
		else:
			sim.roll()
	if opts.hero:
		while sim.chips >= sim.hero_cost(1) and sim.summon(1):
			pass
	var shop: Array = D.SHOP.keys().filter(func(k: String) -> bool: return sim.allows(k) and not D.stats(k).has("carry") and D.stats(k).speed > 0.0)
	while true:
		var body := 0.0
		var heal := 0.0
		var all := 0.0
		for u: Dictionary in sim.units:
			if u.room != front:
				continue
			var cost := _cost(u.kind)
			all += cost
			if _is_front(u.kind):
				body += cost
			elif D.stats(u.kind).role == "heal":
				heal += cost
		var want := "hurt"
		if body < all * opts.front:
			want = "body"
		elif heal < all * opts.heal:
			want = "heal"
		var best := ""
		var top := 0.0
		for k: String in shop:
			if D.SHOP[k] > sim.chips:
				continue
			var w := worth(k, want)
			if w > top:
				top = w
				best = k
		if best == "" or not sim.buy(best):
			break


## Chips a unit is worth: its price, or a hero roll's.
func _cost(kind: String) -> float:
	var b := D.base_of(kind)
	return float(D.SHOP[b]) / D.UNITS[b].get("brood", 1) if D.SHOP.has(b) else (0.0 if D.UNITS[b].get("hatch", false) else float(D.HERO_COST[int(D.UNITS[b].get("tier", 0))]))


static func _tough(kind: String) -> float:
	var s: Dictionary = D.stats(kind)
	var bite: float = D.BUGS.basic.dmg + D.BUGS.basic.bonus.get(s.get("weight", ""), 0.0)
	return (float(s.hp) + float(s.get("bark", 0.0))) * bite / maxf(1.0, bite - s.get("passive", {}).get("armor", 0.0))


static func _is_front(kind: String) -> bool:
	var s: Dictionary = D.stats(kind)
	return not s.get("air", false) and not s.has("mode") and s.role in ["melee", "cone"] and not s.get("hatch", false) and _tough(kind) >= 180.0


## What a chip of `kind` buys: toughness, healing, or damage a second to a crowd.
static func worth(kind: String, want: String) -> float:
	var s: Dictionary = D.stats(kind)
	var cost: float = float(D.SHOP.get(kind, 1000)) / s.get("brood", 1)
	if want == "body":
		return _tough(kind) / cost if _is_front(kind) else 0.0
	if want == "heal":
		return s.dmg / cost * (1.3 if s.get("air", false) else 1.0) if s.role == "heal" else 0.0
	if s.role == "heal":
		return 0.0
	if s.has("mode"):
		s = D.stats(kind, true)
	var hits := 1.0
	if s.role == "cone":
		hits = 2.0 * s.range
	elif s.has("line"):
		hits = clampf(s.range * 0.6, 1.0, 5.0)
	elif s.has("multi") or s.has("bounce"):
		hits = float(s.get("multi", 1)) + 0.8 * s.get("bounce", 0)
	elif s.get("splash", 0.0) > 0.0 or s.has("cleave"):
		hits = bunch(s.get("splash", s.get("cleave", 0.0)))
	var out: float = s.dmg * (1.0 if s.role == "cone" else float(s.rate)) * hits * D.ALLY_POWER * D.edge(s, D.BUGS.basic.weight)
	var a: Dictionary = s.get("ability", {})
	if a.has("dmg") and a.has("radius"):
		out += minf(a.dmg, D.BUGS.basic.hp) * bunch(a.radius) / maxf(a.cd, a.get("energy", 0.0) / D.ENERGY.regen)
	return out / cost


## Bugs a blast of radius `r` catches in a thick crowd.
static func bunch(r: float) -> float:
	return clampf(PI * (r + 0.3) * (r + 0.3) * 0.8, 1.0, 14.0)


## Builders set their turret on a plinth in range of the mouth, else beside the line; guns siege.
func _dig_in(sim: Squad) -> void:
	sim.order(sim.units.map(func(u: Dictionary) -> int: return u.id), "hold")
	for u: Dictionary in sim.units.duplicate():
		if u.room < 0:
			continue
		var s := sim.ustats(u)
		if D.stats(u.kind).has("mode"):
			sim.set_mode(u.id, true)
		var a: Dictionary = s.get("ability", {})
		if a.get("name", "") == "build" and sim.find(u.get("built", -1)).is_empty():
			var mouth := _mouth(sim, u.room)
			var gun: Dictionary = D.TURRETS[a.turret]
			var aim: Vector2 = u.pos.move_toward(mouth, 1.0)
			for c: Vector2i in sim.rooms[u.room].cells:
				var p := Vector2(c) + Vector2(0.5, 0.5)
				if sim.feature_at(p) == "plinth" and sim.can_place(c) and p.distance_to(mouth) < gun.range and p.distance_to(u.pos) < a.reach + 1.0:
					aim = p
			sim.cast(u.id, aim)


# --- the line ---

## Where the hall from the nest opens into room `r`.
func _mouth(sim: Squad, r: int) -> Vector2:
	return Vector2(sim.rooms[r].hi.x, D.LANE_ROW + 0.5)


func _form(sim: Squad) -> void:
	_slots.clear()
	for r in sim.rooms.size():
		_form_room(sim, r)


## Gives every unit of room `r` a place, the front first, each on the free spot that suits it best.
func _form_room(sim: Squad, r: int) -> void:
	var mouth := _mouth(sim, r)
	var spots: Array = []
	for c: Vector2i in sim.rooms[r].cells:
		for o: Vector2 in [Vector2(0.25, 0.25), Vector2(0.75, 0.25), Vector2(0.25, 0.75), Vector2(0.75, 0.75)]:
			var p := Vector2(c) + o
			if p.distance_to(mouth) < 11.0:
				spots.append(p)
	var taken: Array = [] # [place, radius]
	var ground: Array = []
	var air: Array = []
	for u: Dictionary in sim.units:
		if u.room != r or u.has("expires"):
			continue
		if u.moded or D.stats(u.kind).speed <= 0.0:
			taken.append([u.pos, D.stats(u.kind).r])
		elif u.air:
			air.append(u)
		else:
			ground.append(u)
	var rank := func(u: Dictionary) -> float:
		if _is_front(u.kind):
			return 1e6 + _tough(u.kind) * u.hp / u.max_hp
		return -_stand(u.kind)
	ground.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return rank.call(a) > rank.call(b))
	for u: Dictionary in ground:
		var s: Dictionary = D.stats(u.kind)
		var want: float = opts.arc if _is_front(u.kind) else maxf(opts.arc + 1.0, _stand(u.kind))
		var best: Vector2 = u.pos
		var low := INF
		for p: Vector2 in spots:
			var d := p.distance_to(mouth)
			# Off its distance, and off the lane's line: the arc closes round the middle first.
			var off := absf(d - want) * (1.0 if d > want else 3.0) + absf(p.y - mouth.y) * 0.12
			if off >= low:
				continue
			var free := true
			for t: Array in taken:
				if p.distance_to(t[0]) < s.r + t[1] - 0.05:
					free = false
					break
			if free:
				low = off
				best = p
		taken.append([best, s.r])
		_slots[u.id] = best
	for i in air.size():
		var u: Dictionary = air[i]
		_slots[u.id] = mouth + Vector2(-0.8 - 0.8 * (i / 5), (i % 5 - 2) * 0.8)


## How far from the mouth a unit that is not in the front stands: as close as it needs to be.
func _stand(kind: String) -> float:
	var s: Dictionary = D.stats(kind, true)
	match s.role:
		"cone":
			return opts.arc + 1.0
		"heal":
			return opts.arc + 2.0
	return clampf(s.range - 1.5, opts.arc + 1.0, 6.5)


## Walks everyone to their place; true once all are there.
func _walk(sim: Squad) -> bool:
	var done := true
	for id: int in _slots.keys():
		var u := sim.find(id)
		if u.is_empty():
			_slots.erase(id)
		elif not u.moded and u.pos.distance_to(_slots[id]) > 0.35:
			done = false
			if u.order.type != "move" or u.order.at.distance_to(_slots[id]) > 0.1:
				sim.order([id], "move", _slots[id])
	return done


# --- abilities ---

## The one cast worth most right now, over every kind of caster in every room.
func _cast(sim: Squad) -> void:
	var speed := {}
	for b: Dictionary in sim.bugs:
		if _seen.has(b.id):
			speed[b.id] = (b.pos - _seen[b.id]) / (HANDS * Squad.DT)
	_seen.clear()
	for b: Dictionary in sim.bugs:
		_seen[b.id] = b.pos
	var doom := {} # damage already on its way to each bug
	for z: Dictionary in sim.zones:
		if z.get("dmg", 0.0) > 0.0:
			for b: Dictionary in sim.near(z.pos, z.radius):
				doom[b.id] = doom.get(b.id, 0.0) + z.dmg
	var asked := {}
	var best := {}
	for u: Dictionary in sim.units:
		var s := sim.ustats(u)
		var a: Dictionary = s.get("ability", {})
		if a.is_empty() or not sim.can_use(u) or a.get("auto", false) or a.get("rebuild", false) or asked.has([u.kind, u.room]):
			continue
		asked[[u.kind, u.room]] = true
		var pick := {}
		match a.name:
			"volley", "charge", "meteor", "barrage", "storm":
				pick = _aim(sim, u, a, speed, doom)
			"dominate":
				# The heavy ones are worth turning.
				for b: Dictionary in sim.near(u.pos, a.reach):
					if D.BUGS[b.kind].weight == "heavy" and b.hp > pick.get("worth", 0.0):
						pick = {"at": b.pos, "worth": b.hp}
			"shield":
				var n := sim.near(u.pos, a.radius + 1.0).size()
				if n >= 5:
					pick = {"at": u.pos, "worth": n * 60.0}
			"nova", "quake", "fear":
				var n := sim.near(u.pos, a.radius).size()
				if n >= 6:
					pick = {"at": u.pos, "worth": n * 100.0}
			"rampart":
				var n := sim.near(u.pos, 4.0).size()
				if n >= 8:
					pick = {"at": _mouth(sim, u.room) + Vector2(0.6, 0.0), "worth": n * 60.0}
		if not pick.is_empty() and pick.worth > best.get("worth", 0.0):
			best = pick
			best.id = u.id
	if not best.is_empty():
		sim.cast(best.id, best.at)


## The spot in reach where a blast does the most, counting only damage a bug still needs.
func _aim(sim: Squad, u: Dictionary, a: Dictionary, speed: Dictionary, doom: Dictionary) -> Dictionary:
	var foes := sim.near(u.pos, a.reach + a.radius)
	if foes.size() < 3:
		return {}
	var fuse: float = a.get("fuse", 0.35)
	var at := PackedVector2Array()
	for b: Dictionary in foes:
		at.append(b.pos + speed.get(b.id, Vector2.ZERO) * fuse)
	var top := 0.0
	var spot := Vector2.ZERO
	var skip := maxi(1, foes.size() / 14)
	for i in range(0, foes.size(), skip):
		if at[i].distance_to(u.pos) > a.reach:
			continue
		var sum := 0.0
		for j in foes.size():
			if at[j].distance_to(at[i]) <= a.radius + 0.4:
				sum += clampf(foes[j].hp - doom.get(foes[j].id, 0.0), 0.0, a.dmg)
		if sum > top:
			top = sum
			spot = at[i]
	# Not worth it for a few strays, unless they are all that is left.
	if top < minf(a.dmg, 150.0) * minf(4.0, foes.size() * 0.5):
		return {}
	return {"at": spot, "worth": top}
