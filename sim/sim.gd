extends RefCounted
## Whole game state and a fixed 60 Hz tick. No Node, scene, Input or rendering here.
## Positions are in tiles; tile (c, r) spans c..c+1, r..r+1.
## The board has no edge: any cell off the path is buildable. Every tower can be bought from the
## start: buy() places one for money, upgrade() levels it, sell() refunds.

const Defs := preload("res://sim/defs.gd")

const TICK_HZ := 60
const DT := 1.0 / TICK_HZ
const FIRST_GAP := 8.0
const WAVE_GAP := 5.0
const BOLT_R := 0.35

var rng := RandomNumberGenerator.new()

var room_name := ""
var path := PackedVector2Array()
var path_cum := PackedFloat32Array()
var path_len := 0.0
var path_cells := {}
var base_cell := Vector2i.ZERO
var waves: Array = [] # per wave: [[kind, count], ...]

var tick := 0
var money := 0
var lives := 0
var max_lives := 0
var wave := 0
var state := "between" # between, wave, won, lost
var gap_timer := 0.0
var spawn_queue: Array = []
var spawn_t := 0.0

var towers: Array = []
var props: Array = []
var enemies: Array = [] # furthest along first
var shots: Array = []
## Things that happened this tick, for effects. Whoever reads them clears them.
var events: Array = []

var _next_id := 1


func load_file(file: String, game_seed := 1) -> void:
	load_room(JSON.parse_string(FileAccess.get_file_as_string(file)), game_seed)


func load_room(data: Dictionary, game_seed := 1) -> void:
	rng.seed = game_seed
	room_name = data.name
	money = int(data.money)
	lives = int(data.lives)
	max_lives = lives
	waves = data.waves
	gap_timer = FIRST_GAP
	var pts: Array[Vector2i] = []
	for p in data.path:
		pts.append(Vector2i(int(p[0]), int(p[1])))
	path_cum.append(0.0)
	for i in pts.size():
		path.append(Vector2(pts[i]) + Vector2(0.5, 0.5))
		if i > 0:
			path_cum.append(path_cum[i - 1] + path[i].distance_to(path[i - 1]))
			var c := pts[i - 1]
			var dir := (pts[i] - pts[i - 1]).sign()
			while c != pts[i]:
				path_cells[c] = true
				c += dir
	path_cells[pts[-1]] = true
	path_len = path_cum[-1]
	base_cell = pts[-1]
	for p: Array in data.get("props", []):
		var c := Vector2i(int(p[1]), int(p[2]))
		if not cell_free(c):
			continue
		_add_prop(p[0], c)


# --- queries ---

func over() -> bool:
	return state == "won" or state == "lost"


func tower_at(c: Vector2i) -> Dictionary:
	for t in towers:
		if t.cell == c:
			return t
	return {}


func prop_at(c: Vector2i) -> Dictionary:
	for p in props:
		if p.cell == c and not p.dead:
			return p
	return {}


func cell_free(c: Vector2i) -> bool:
	return not path_cells.has(c) and tower_at(c).is_empty() and prop_at(c).is_empty()


func find(id: int) -> Dictionary:
	for list: Array in [enemies, towers, props]:
		for x in list:
			if x.id == id:
				return x
	return {}


func point_at(d: float) -> Vector2:
	d = clampf(d, 0.0, path_len)
	for i in range(1, path.size()):
		if d <= path_cum[i]:
			var seg := path_cum[i] - path_cum[i - 1]
			return path[i - 1].lerp(path[i], (d - path_cum[i - 1]) / seg)
	return path[-1]


func hp_mult() -> float:
	return 1.0 + Defs.HP_GROWTH * maxi(wave - 1, 0)


func tower_range(t: Dictionary) -> float:
	return Defs.TOWERS[t.kind].range[t.level]


func sell_value(t: Dictionary) -> int:
	return int(t.spent * Defs.SELL_RATE)


func prop_value(p: Dictionary) -> int:
	var def: Dictionary = Defs.PROPS[p.kind]
	return int(def.pay) + int(def.get("grow", 0)) * (wave - int(p.wave0))


func price(kind: String) -> int:
	return Defs.TOWERS[kind].price


## What taking `t` up one level costs, or -1 at the top level.
func upgrade_cost(t: Dictionary) -> int:
	if t.level >= 2:
		return -1
	return price(t.kind) * (1 << t.level)


func can_buy(kind: String) -> bool:
	return not over() and Defs.TOWERS.has(kind) and money >= price(kind)


# --- commands ---

func buy(kind: String, c: Vector2i) -> bool:
	if not can_buy(kind) or not cell_free(c):
		return false
	money -= price(kind)
	var pos := Vector2(c) + Vector2(0.5, 0.5)
	var t := {
		"id": _new_id(), "kind": kind, "cell": c, "pos": pos, "level": 0, "spent": price(kind),
		"cd": 0.0, "aim": 0.0, "active": false, "beam_on": false, "beam": pos, "lock": -1, "held": 0.0,
	}
	towers.append(t)
	events.append({"type": "place", "id": t.id, "pos": pos, "kind": kind})
	return true


func upgrade(id: int) -> bool:
	var t := find(id)
	if over() or t.is_empty() or not t.has("level"):
		return false
	var cost := upgrade_cost(t)
	if cost < 0 or money < cost:
		return false
	money -= cost
	t.level += 1
	t.spent += cost
	events.append({"type": "upgrade", "id": t.id, "pos": t.pos, "kind": t.kind, "level": t.level})
	return true


func sell(id: int) -> bool:
	var t := find(id)
	if over() or t.is_empty() or not t.has("level"):
		return false
	var value := sell_value(t)
	money += value
	towers.erase(t)
	events.append({"type": "sell", "pos": t.pos, "amount": value})
	return true


func step() -> void:
	if over():
		return
	tick += 1
	if state == "between":
		gap_timer -= DT
		if gap_timer <= 0.0:
			_start_wave()
	if state == "wave":
		_spawn()
	_move_enemies()
	if state == "lost":
		return
	_update_towers()
	_update_shots()
	enemies = enemies.filter(func(e: Dictionary) -> bool: return not e.dead)
	props = props.filter(func(p: Dictionary) -> bool: return not p.dead)
	if state == "wave" and spawn_queue.is_empty() and enemies.is_empty():
		if wave >= waves.size():
			state = "won"
			events.append({"type": "won"})
		else:
			state = "between"
			gap_timer = WAVE_GAP


func _new_id() -> int:
	_next_id += 1
	return _next_id - 1


func _add_prop(kind: String, c: Vector2i) -> Dictionary:
	var hp: float = Defs.PROPS[kind].hp
	var p := {
		"id": _new_id(), "kind": kind, "cell": c, "pos": Vector2(c) + Vector2(0.5, 0.5), "hp": hp,
		"max_hp": hp, "wave0": wave, "dead": false, "prop": true,
	}
	props.append(p)
	return p


## Each wave a few new props turn up on free cells near the lane.
## New props take the free cells closest to the lane first, one ring of tiles at a time.
func _grow_props() -> void:
	var ring := {} # cell -> tiles from the lane
	for cell: Vector2i in path_cells:
		for dx in range(-Defs.PROP_NEAR, Defs.PROP_NEAR + 1):
			for dy in range(-Defs.PROP_NEAR, Defs.PROP_NEAR + 1):
				var c := cell + Vector2i(dx, dy)
				var d := maxi(absi(dx), absi(dy))
				if cell_free(c) and d < int(ring.get(c, 99)):
					ring[c] = d
	for i in mini(Defs.PROP_WAVE, Defs.PROP_MAX - props.size()):
		if ring.is_empty():
			return
		var best: int = ring.values().min()
		var spots: Array = ring.keys().filter(func(c: Vector2i) -> bool: return ring[c] == best)
		spots.sort()
		var c: Vector2i = spots[rng.randi_range(0, spots.size() - 1)]
		ring.erase(c)
		var roll := rng.randf()
		var rar := 0 if roll < Defs.PROP_ODDS[0] else (1 if roll < Defs.PROP_ODDS[0] + Defs.PROP_ODDS[1] else 2)
		var kinds: Array = Defs.PROP_ORDER.filter(func(k: String) -> bool: return Defs.PROPS[k].rar == rar)
		var p := _add_prop(kinds[rng.randi_range(0, kinds.size() - 1)], c)
		events.append({"type": "prop", "pos": p.pos, "kind": p.kind})


func _start_wave() -> void:
	wave += 1
	state = "wave"
	_grow_props()
	spawn_t = 0.0
	spawn_queue = []
	for group: Array in waves[wave - 1]:
		for i in int(group[1]):
			spawn_queue.append(group[0])


func _spawn() -> void:
	if spawn_queue.is_empty():
		return
	spawn_t -= DT
	if spawn_t > 0.0:
		return
	var kind: String = spawn_queue.pop_front()
	var def: Dictionary = Defs.ENEMIES[kind]
	var hp := roundf(def.hp * hp_mult())
	spawn_t = def.gap
	enemies.append({
		"id": _new_id(), "kind": kind, "d": 0.0, "pos": point_at(0.0), "hp": hp, "max_hp": hp,
		"slow": 0.0, "cold": 0.0, "dead": false,
	})


func _move_enemies() -> void:
	for e in enemies:
		var def: Dictionary = Defs.ENEMIES[e.kind]
		e.d += def.speed * (1.0 - e.slow) * DT
		e.pos = point_at(e.d)
		# Freezers re-apply their slow every tick; `cold` is last tick's, for drawing.
		e.cold = e.slow
		e.slow = 0.0
		if e.d >= path_len:
			e.dead = true
			lives -= int(def.lives)
			events.append({"type": "leak", "pos": e.pos, "amount": int(def.lives)})
	if lives <= 0:
		lives = 0
		state = "lost"
		events.append({"type": "lost"})
		return
	enemies.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a.d > b.d or (a.d == b.d and a.id < b.id))


func _update_towers() -> void:
	for t in towers:
		var def: Dictionary = Defs.TOWERS[t.kind]
		var lv: int = t.level
		var r: float = def.range[lv]
		t.active = false
		t.beam_on = false
		t.cd = maxf(0.0, t.cd - DT)
		if t.kind == "mint":
			if not t.has("timer"):
				t.timer = def.every[lv]
			t.timer -= DT
			if t.timer <= 0.0:
				t.timer += def.every[lv]
				money += int(def.pay[lv])
				events.append({"type": "mint", "id": t.id, "pos": t.pos, "amount": int(def.pay[lv])})
			continue
		var foes: Array = []
		for e in enemies:
			if not e.dead and t.pos.distance_to(e.pos) <= r:
				foes.append(e)
		if t.kind == "arc":
			t.active = t.cd <= 0.0
			if t.active and not foes.is_empty():
				_zap(t, foes)
			continue
		if t.kind == "freezer":
			for e in foes:
				e.slow = maxf(e.slow, def.slow[lv])
			t.active = not foes.is_empty()
			continue
		var near: Array = []
		for p in props:
			if not p.dead and t.pos.distance_to(p.pos) <= r:
				near.append(p)
		near.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return a.hp < b.hp or (a.hp == b.hp and a.id < b.id))
		# Enemies come first; with none in reach a tower shoots the weakest prop it can reach.
		var idle: Array = near.slice(0, 1) if foes.is_empty() else []
		if t.kind == "pulse":
			var all: Array = foes + idle
			for x in all:
				_damage(x, def.dps[lv] * DT)
			t.active = not all.is_empty()
			continue
		var pool: Array = foes if not foes.is_empty() else idle
		if pool.is_empty():
			t.lock = -1
			t.held = 0.0
			continue
		var target: Dictionary = pool[0]
		if t.kind == "needle":
			# The sniper takes the toughest enemy in reach, not the one in front.
			for x in pool:
				if x.hp > target.hp:
					target = x
		if t.kind == "laser":
			# The beam stays on its target while it is in reach, and burns hotter the longer it holds.
			for x in pool:
				if x.id == t.lock:
					target = x
			if target.id != t.lock:
				t.lock = target.id
				t.held = 0.0
			t.held = minf(t.held + DT, def.ramp_time)
			t.beam_on = true
			t.beam = target.pos
			_damage(target, def.dps[lv] * lerpf(1.0, def.ramp, t.held / def.ramp_time) * DT)
			continue
		if t.cd > 0.0:
			continue
		t.cd = 1.0 / def.rate[lv]
		var bolt: bool = def.has("pierce") or def.has("bolts")
		var speed: float = Defs.SHOT_SPEED * float(def.get("speed", 1.0))
		var to: Vector2 = (_lead(t.pos, target, speed) if bolt else target.pos) - t.pos
		t.aim = to.angle()
		events.append({"type": "fire", "id": t.id, "kind": t.kind, "pos": t.pos, "aim": t.aim})
		if bolt:
			var n: int = def.bolts[lv] if def.has("bolts") else 1
			var fan: float = deg_to_rad(def.fan[lv]) if def.has("fan") else 0.0
			for i in n:
				shots.append({
					"kind": "bolt", "src": t.kind, "pos": t.pos, "dir": t.aim + fan * (i - (n - 1) / 2.0),
					"speed": speed, "left": r + 0.6, "dmg": def.dmg[lv], "target": target.id,
					"pierce": def.pierce[lv] if def.has("pierce") else 0, "hit": [], "done": false, "lv": lv,
					"push": def.push[lv] if def.has("push") else 0.0,
				})
		elif t.kind == "cannon":
			var n: int = def.shells[lv]
			var side := Vector2.from_angle(t.aim).orthogonal() * 0.3
			for i in n:
				var at: Vector2 = target.pos + side * (i - (n - 1) / 2.0)
				shots.append({
					"kind": "cannon", "from": t.pos, "pos": t.pos, "aim": at, "t": 0.0, "lv": lv,
					"dmg": def.dmg[lv], "splash": def.splash[lv], "done": false,
				})
		else:
			var n: int = def.twin[lv]
			var side := Vector2.from_angle(t.aim).orthogonal() * 0.22
			for i in n:
				shots.append({
					"kind": "blaster", "pos": t.pos + side * (i - (n - 1) / 2.0), "target": target.id, "aim": target.pos,
					"dir": t.aim, "dmg": def.dmg[lv], "lv": lv, "done": false,
				})


## Where `x` will be when a shot of `speed` from `from` reaches it.
func _lead(from: Vector2, x: Dictionary, speed: float) -> Vector2:
	if not x.has("d"):
		return x.pos
	var at: Vector2 = x.pos
	var pace: float = Defs.ENEMIES[x.kind].speed * (1.0 - x.cold)
	for i in 2:
		at = point_at(x.d + pace * from.distance_to(at) / speed)
	return at


## Strikes the toughest enemy in reach; whatever the budget has left chains to its neighbours.
func _zap(t: Dictionary, foes: Array) -> void:
	var def: Dictionary = Defs.TOWERS.arc
	var lv: int = t.level
	var target: Dictionary = foes[0]
	for e in foes:
		if e.hp > target.hp:
			target = e
	var near: Array = []
	for e in enemies:
		if not e.dead and e != target and e.pos.distance_to(target.pos) <= def.chain_r:
			near.append(e)
	near.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a.pos.distance_to(target.pos) < b.pos.distance_to(target.pos))
	var budget: float = def.dmg[lv]
	var hit := minf(clampf(target.hp, def.first[0], def.first[1]), budget)
	budget -= hit
	var links: Array = []
	var chained: Array = []
	for e in near:
		if budget <= 0.0:
			break
		var take := minf(clampf(e.hp, def.chain[0], def.chain[1]), budget)
		budget -= take
		chained.append([e, take])
		links.append(e.pos)
	t.cd = def.recharge[lv]
	t.aim = (target.pos - t.pos).angle()
	events.append({"type": "fire", "id": t.id, "kind": "arc", "pos": t.pos, "aim": t.aim})
	events.append({"type": "zap", "pos": t.pos, "to": target.pos, "links": links})
	_damage(target, hit)
	for pair: Array in chained:
		_damage(pair[0], pair[1])


func _update_shots() -> void:
	for s in shots:
		if s.kind == "bolt":
			var travel: float = s.speed * DT
			s.pos += Vector2.from_angle(s.dir) * travel
			s.left -= travel
			for x in enemies + props:
				if x.dead or x.id in s.hit or s.pos.distance_to(x.pos) > BOLT_R:
					continue
				# Bolts fly over props unless the tower was aiming at them.
				if x.has("prop") and x.id != s.target:
					continue
				s.hit.append(x.id)
				_damage(x, s.dmg)
				var shove: bool = s.push > 0.0 and not x.has("prop") and not x.dead and not Defs.ENEMIES[x.kind].get("steady", false)
				if shove:
					x.d = maxf(0.0, x.d - s.push)
					x.pos = point_at(x.d)
				events.append({"type": "hit", "pos": x.pos, "dir": s.dir, "kind": s.src, "lv": s.lv, "shove": shove})
				if s.hit.size() > s.pierce:
					s.done = true
					break
			if s.left <= 0.0:
				s.done = true
			continue
		if s.kind == "cannon":
			s.t += DT
			s.pos = s.from.lerp(s.aim, minf(1.0, s.t / Defs.SHELL_FLIGHT))
			if s.t >= Defs.SHELL_FLIGHT:
				s.done = true
				events.append({"type": "boom", "pos": s.aim, "radius": s.splash})
				# Splash hurts every prop it touches.
				for x in enemies + props:
					if not x.dead and x.pos.distance_to(s.aim) <= s.splash:
						_damage(x, s.dmg)
			continue
		var tgt := find(s.target)
		if not tgt.is_empty() and not tgt.dead:
			s.aim = tgt.pos
		var to: Vector2 = s.aim - s.pos
		var step_len: float = Defs.SHOT_SPEED * DT
		if to.length() > step_len:
			s.dir = to.angle()
			s.pos += to.normalized() * step_len
			continue
		s.pos = s.aim
		s.done = true
		events.append({"type": "hit", "pos": s.aim, "dir": s.dir, "kind": "blaster", "lv": s.lv})
		if not tgt.is_empty():
			_damage(tgt, s.dmg)
	shots = shots.filter(func(s: Dictionary) -> bool: return not s.done)


func _damage(x: Dictionary, amount: float) -> void:
	if x.dead:
		return
	x.hp -= amount
	if x.hp > 0.0:
		return
	x.dead = true
	var pay := 0
	if x.has("prop"):
		pay = prop_value(x)
	else:
		pay = int(Defs.ENEMIES[x.kind].reward)
	money += pay
	events.append({"type": "kill", "pos": x.pos, "kind": x.kind, "prop": x.has("prop"), "amount": pay})
