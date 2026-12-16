extends RefCounted
## Whole game state and a fixed 60 Hz tick. No Node, scene, Input or rendering here.
## Positions are in tiles; tile (c, r) spans c..c+1, r..r+1.

const Defs := preload("res://sim/defs.gd")

const TICK_HZ := 60
const DT := 1.0 / TICK_HZ
const WAVE_GAP := 4.0

var room_name := ""
var cols := 0
var rows := 0
var path := PackedVector2Array()
var path_cum := PackedFloat32Array()
var path_len := 0.0
var path_cells := {}
var bed_cells: Array[Vector2i] = []
var spawn_cell := Vector2i.ZERO
var waves: Array = []

var tick := 0
var money := 0
var score := 0
var lives := 0
var max_lives := 0
var wave := 0
var state := "build" # build, wave, between, won, lost
var gap_timer := 0.0
var spawn_queue: Array = []
var spawn_timer := 0.0
var focus_id := -1

var props: Array = []
var towers: Array = []
var enemies: Array = []
var shots: Array = []
## Things that happened this tick, for effects. Whoever reads them clears them.
var events: Array = []

var _next_id := 1
var _pending: Array = []


func load_file(file: String) -> void:
	load_room(JSON.parse_string(FileAccess.get_file_as_string(file)))


func load_room(data: Dictionary) -> void:
	room_name = data.name
	cols = int(data.cols)
	rows = int(data.rows)
	score = 0
	money = int(data.money)
	lives = int(data.lives)
	max_lives = lives
	waves = data.waves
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
	spawn_cell = pts[0]
	bed_cells = [pts[-1]]
	if not data.get("compact", false):
		bed_cells.append(pts[-1] + (pts[-1] - pts[-2]).sign())
	for p in data.props:
		var kind: String = p.kind
		var def: Dictionary = Defs.PROPS[kind]
		var cell := Vector2i(int(p.at[0]), int(p.at[1]))
		var size: Vector2i = def.size
		props.append({
			"id": _new_id(), "kind": kind, "cell": cell, "size": size,
			"pos": Vector2(cell) + Vector2(size) / 2.0, "hp": def.hp, "max_hp": def.hp, "dead": false,
		})


# --- queries ---

func in_bounds(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < cols and c.y < rows


func prop_at(c: Vector2i) -> Dictionary:
	for p in props:
		if Rect2i(p.cell, p.size).has_point(c):
			return p
	return {}


func tower_at(c: Vector2i) -> Dictionary:
	for t in towers:
		if t.cell == c:
			return t
	return {}


func cell_free(c: Vector2i) -> bool:
	return in_bounds(c) and not path_cells.has(c) and not bed_cells.has(c) \
		and prop_at(c).is_empty() and tower_at(c).is_empty()


func find(id: int) -> Dictionary:
	for e in enemies:
		if e.id == id:
			return e
	for p in props:
		if p.id == id:
			return p
	for t in towers:
		if t.id == id:
			return t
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


func upgrade_cost(t: Dictionary) -> int:
	if t.level >= 2:
		return -1
	return Defs.TOWERS[t.kind].cost[t.level + 1]


func sell_value(t: Dictionary) -> int:
	if t.kind == "piggy":
		return int(t.bank)
	return int(t.spent * Defs.SELL_RATE)


func wave_preview(n: int) -> Array:
	if n < 1 or n > waves.size():
		return []
	return waves[n - 1]


func stars() -> int:
	if state != "won":
		return 0
	if lives >= max_lives:
		return 3
	if lives * 2 >= max_lives:
		return 2
	return 1


static func dist_to(from: Vector2, ent: Dictionary) -> float:
	if ent.has("size"):
		var r := Rect2(Vector2(ent.cell), Vector2(ent.size))
		return from.distance_to(from.clamp(r.position, r.end))
	return from.distance_to(ent.pos)


# --- commands ---

func build(kind: String, c: Vector2i) -> bool:
	var cost: int = Defs.TOWERS[kind].cost[0]
	if state in ["won", "lost"] or not cell_free(c) or money < cost:
		return false
	money -= cost
	var t := {
		"id": _new_id(), "kind": kind, "cell": c, "pos": Vector2(c) + Vector2(0.5, 0.5),
		"level": 0, "spent": cost, "cd": 0.0, "bank": 0.0, "active": false,
	}
	if kind == "piggy":
		t.bank = float(cost)
	towers.append(t)
	events.append({"type": "build", "pos": t.pos})
	return true


func upgrade(id: int) -> bool:
	var t := find(id)
	if t.is_empty() or not t.has("spent") or state in ["won", "lost"]:
		return false
	var cost := upgrade_cost(t)
	if cost < 0 or money < cost:
		return false
	money -= cost
	t.spent += cost
	t.level += 1
	if t.kind == "piggy":
		t.bank += cost
	events.append({"type": "build", "pos": t.pos})
	return true


func sell(id: int) -> bool:
	var t := find(id)
	if t.is_empty() or not t.has("spent") or state in ["won", "lost"]:
		return false
	var value := sell_value(t)
	money += value
	towers.erase(t)
	events.append({"type": "payout", "pos": t.pos, "amount": value})
	return true


## Marks an enemy or prop as everyone's priority target; again to clear.
func set_focus(id: int) -> void:
	focus_id = -1 if focus_id == id else id


func start_wave() -> bool:
	if not state in ["build", "between"] or wave >= waves.size():
		return false
	wave += 1
	state = "wave"
	spawn_queue.clear()
	for group in waves[wave - 1]:
		for i in int(group[1]):
			spawn_queue.append(group[0])
	spawn_timer = 0.0
	for t in towers:
		if t.kind == "piggy":
			var def: Dictionary = Defs.TOWERS.piggy
			var before: float = t.bank
			t.bank = minf(def.cap[t.level], t.bank * (1.0 + def.interest[t.level]))
			if t.bank > before:
				events.append({"type": "interest", "pos": t.pos, "amount": int(t.bank) - int(before)})
	return true


# --- tick ---

func step() -> void:
	if state in ["won", "lost"]:
		return
	tick += 1
	if state == "between":
		gap_timer -= DT
		if gap_timer <= 0.0:
			start_wave()
	if state == "wave":
		_spawn()
	_move_enemies()
	if state == "lost":
		return
	# Towers hold fire until the first wave is started.
	if state != "build":
		_update_towers()
		_update_shots()
	_cleanup()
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


func _spawn() -> void:
	spawn_timer -= DT
	if spawn_timer > 0.0 or spawn_queue.is_empty():
		return
	var kind: String = spawn_queue.pop_front()
	enemies.append(_make_enemy(kind, 0.0, 1.0))
	spawn_timer = Defs.ENEMIES[kind].gap


func _make_enemy(kind: String, d: float, hp_frac: float) -> Dictionary:
	var def: Dictionary = Defs.ENEMIES[kind]
	var hp: float = def.hp * hp_mult() * hp_frac
	return {
		"id": _new_id(), "kind": kind, "d": d, "pos": point_at(d), "dir": Vector2.LEFT,
		"hp": hp, "max_hp": hp, "slow": 0.0, "slow_t": 0.0, "revealed": not def.get("hidden", false),
		"dead": false,
	}


func _move_enemies() -> void:
	for e in enemies:
		var def: Dictionary = Defs.ENEMIES[e.kind]
		if e.slow_t > 0.0:
			e.slow_t -= DT
		else:
			e.slow = 0.0
		e.d += def.speed * (1.0 - e.slow) * DT
		var p := point_at(e.d)
		if p != e.pos:
			e.dir = (p - e.pos).normalized()
		e.pos = p
		if e.d >= path_len and not e.dead:
			e.dead = true
			lives -= int(def.lives)
			events.append({"type": "leak", "pos": e.pos, "amount": int(def.lives)})
	if lives <= 0:
		lives = 0
		state = "lost"
		events.append({"type": "lost"})


func _targetable(e: Dictionary, ground_only: bool) -> bool:
	if e.dead:
		return false
	if e.has("size"):
		return true
	var def: Dictionary = Defs.ENEMIES[e.kind]
	if ground_only and def.get("flying", false):
		return false
	return e.revealed


func _update_towers() -> void:
	for e in enemies:
		e.revealed = not Defs.ENEMIES[e.kind].get("hidden", false)
	for t in towers:
		if t.kind == "nightlight":
			for e in enemies:
				if dist_to(t.pos, e) <= tower_range(t):
					e.revealed = true
	var focus := find(focus_id)
	if focus.is_empty() or focus.dead or focus.has("spent"):
		focus_id = -1
		focus = {}
	for t in towers:
		var def: Dictionary = Defs.TOWERS[t.kind]
		var r := tower_range(t)
		t.active = false
		if t.kind == "piggy":
			continue
		if t.kind == "nightlight":
			var dmg: float = def.dps[t.level] * DT
			for e in enemies:
				if not e.dead and dist_to(t.pos, e) <= r:
					_damage(e, dmg, true)
					t.active = true
			if not focus.is_empty() and focus.has("size") and dist_to(t.pos, focus) <= r:
				_damage(focus, dmg, true)
				t.active = true
			continue
		t.cd -= DT
		if t.cd > 0.0:
			continue
		var target := _pick_target(t, focus, r, def.get("ground_only", false))
		if target.is_empty():
			continue
		t.cd = 1.0 / def.rate[t.level]
		t.active = true
		_fire(t, def, target)


func _pick_target(t: Dictionary, focus: Dictionary, r: float, ground_only: bool) -> Dictionary:
	if not focus.is_empty() and _targetable(focus, ground_only) and dist_to(t.pos, focus) <= r:
		return focus
	var best: Dictionary = {}
	for e in enemies:
		if _targetable(e, ground_only) and dist_to(t.pos, e) <= r and (best.is_empty() or e.d > best.d):
			best = e
	return best


func _fire(t: Dictionary, def: Dictionary, target: Dictionary) -> void:
	var lv: int = t.level
	match t.kind:
		"robot":
			_damage(target, def.dmg[lv], true)
			events.append({"type": "punch", "from": t.pos, "to": target.pos})
		"mortar":
			shots.append({
				"kind": "mortar", "from": t.pos, "pos": t.pos, "aim": target.pos, "t": 0.0,
				"flight": def.flight, "dmg": def.dmg[lv], "splash": def.splash[lv], "done": false,
			})
		_:
			shots.append({
				"kind": t.kind, "pos": t.pos, "target": target.id, "aim": target.pos,
				"speed": def.shot_speed, "dmg": def.dmg[lv], "done": false,
				"splash": def.splash[lv] if def.has("splash") else 0.0,
				"slow": def.slow[lv] if def.has("slow") else 0.0,
				"slow_time": def.get("slow_time", 0.0),
			})


func _update_shots() -> void:
	for s in shots:
		if s.kind == "mortar":
			s.t += DT
			s.pos = s.from.lerp(s.aim, minf(1.0, s.t / s.flight))
			if s.t >= s.flight:
				s.done = true
				_explode(s.aim, s.splash, s.dmg, true, 0.0, 0.0)
			continue
		var tgt := find(s.target)
		if not tgt.is_empty() and not tgt.dead:
			s.aim = tgt.pos
		var to: Vector2 = s.aim - s.pos
		var step_len: float = s.speed * DT
		if to.length() > step_len:
			s.pos += to.normalized() * step_len
			continue
		s.pos = s.aim
		s.done = true
		if s.splash > 0.0:
			_explode(s.aim, s.splash, s.dmg, false, s.slow, s.slow_time)
		elif not tgt.is_empty():
			_damage(tgt, s.dmg, false)
	shots = shots.filter(func(s: Dictionary) -> bool: return not s.done)


func _explode(at: Vector2, radius: float, dmg: float, ground_only: bool, slow: float, slow_time: float) -> void:
	events.append({"type": "boom", "pos": at, "radius": radius, "slow": slow > 0.0})
	for e in enemies:
		if not e.dead and (not ground_only or not Defs.ENEMIES[e.kind].get("flying", false)) \
				and e.pos.distance_to(at) <= radius:
			_damage(e, dmg, false)
			if slow > 0.0:
				e.slow = maxf(e.slow, slow)
				e.slow_t = slow_time
	for p in props:
		if not p.dead and dist_to(at, p) <= radius:
			_damage(p, dmg, false)


func _damage(ent: Dictionary, amount: float, pierce: bool) -> void:
	if ent.dead:
		return
	if ent.has("size"):
		ent.hp -= amount
	else:
		var armor: float = 0.0 if pierce else Defs.ENEMIES[ent.kind].armor
		ent.hp -= maxf(amount - armor, amount * 0.25)
	if ent.hp > 0.0:
		return
	ent.dead = true
	if ent.has("size"):
		var pay: int = Defs.PROPS[ent.kind].pay
		money += pay
		events.append({"type": "payout", "pos": ent.pos, "amount": pay, "prop": true})
		return
	var def: Dictionary = Defs.ENEMIES[ent.kind]
	money += int(def.reward)
	score += 10 * int(def.reward)
	events.append({"type": "kill", "pos": ent.pos, "amount": int(def.reward), "kind": ent.kind})
	if def.has("splits"):
		for off in [-0.15, 0.15]:
			_pending.append(_make_enemy(def.splits, maxf(ent.d + off, 0.0), 0.5))


func _cleanup() -> void:
	enemies = enemies.filter(func(e: Dictionary) -> bool: return not e.dead)
	props = props.filter(func(p: Dictionary) -> bool: return not p.dead)
	enemies.append_array(_pending)
	_pending.clear()
