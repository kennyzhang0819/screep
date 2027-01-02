extends RefCounted
## What the bosses do from far off (sim/kit_wrath.gd): seen before it hurts, only where it is drawn, flyers too, at the crowd, and over when it is over.

const D := preload("res://sim/squad_defs.gd")
const Wrath := preload("res://sim/kit_wrath.gd")
const Rich := preload("res://view/rich.gd")
const Clash := preload("res://sim/clash.gd")
const BOSSES := {"orc_warlord": "fissure", "zombie_gravemaw": "spiral", "dragon_near": "lobs", "dragon_far": "swathe"}


## The boss with his attack alone, at (28, 13), and ours where they are told to stand; nobody else does anything.
static func _stage(t: Object, kind: String, spots: Array, of := "guard") -> Array:
	var c: Clash = t.bosses([kind])
	var s: RefCounted = c.sides[1]
	var boss: Dictionary = t.named(c, kind)
	s.units = [boss]
	boss.pos = Vector2(28, 13)
	var ours: RefCounted = c.sides[0]
	var first: Dictionary = ours.units[0]
	ours.units = []
	for at: Vector2 in spots:
		var u: Dictionary = ours._add_like(first, of, at, 1)
		u.max_hp = 1e6
		u.hp = 1e6
		u.pos = at
	c.sides.map(func(x: RefCounted) -> void: x.marching = false)
	c._watch()
	s._fill_buckets()
	return [c, boss, ours.units.duplicate(), D.spell(D.stats(kind), BOSSES[kind])]


## Runs his attack as the only thing in the fight: {n of a unit: [seconds at which he was hit]}, and what is left of it.
static func _run(t: Object, kind: String, spots: Array, of := "guard", dies := -1.0) -> Dictionary:
	var f := _stage(t, kind, spots, of)
	var s: RefCounted = f[0].sides[1]
	var out := {"hits": {}, "wrong": 0, "time": 0.0, "ok": false, "left": 0}
	s.tick = 1000
	for i in s.D.spells(s.ustats(f[1])).size():
		out.ok = s._use(f[1], f[1].pos, i)
	if not out.ok:
		return out
	var z: Dictionary = s.zones[-1]
	out.time = z.time
	while not s.zones.is_empty() and out.left < 600:
		out.left += 1
		if dies >= 0.0 and z.time - z.t >= dies:
			f[1].hp = 0.0
			s.units.clear()
		var had: Array = f[2].map(func(u: Dictionary) -> float: return u.hp)
		var done: int = z.done
		s.tick += 1
		s._update_zones()
		for i in f[2].size():
			if f[2][i].hp >= had[i]:
				continue
			if not out.hits.has(i):
				out.hits[i] = []
			out.hits[i].append(z.time - z.t)
			var r: float = z.radius + D.stats(of).r + 0.01
			var on: bool = Geometry2D.get_closest_point_to_segment(f[2][i].pos, z.from, z.to).distance_to(f[2][i].pos) <= r if z.kind == "swathe" else \
				range(done, z.done).any(func(k: int) -> bool: return z.spots[k].distance_to(f[2][i].pos) <= r)
			out.wrong += int(not on)
	out.left = s.zones.size()
	return out


static func all(t: Object) -> void:
	for kind: String in BOSSES:
		var a: Dictionary = D.spell(D.stats(kind), BOSSES[kind])
		t.expect(not a.is_empty() and not a.has("hits") and not Rich.art(kind) == "", "%s has his attack" % kind)
		t.expect(Rich.count(kind, "cast") > 4, "%s has a pose for it" % kind)
		var crowd: Array = []
		for y in 5:
			for x in 4:
				crowd.append(Vector2(13.5 + x * 1.3, 10.5 + y * 1.2))
		for of: String in ["guard", "moth", "archer"]:
			if not D.UNITS.has(of):
				continue
			var got := _run(t, kind, crowd, of)
			t.expect(got.ok and got.hits.size() >= 3, "%s reaches a crowd of %s, %d of %d" % [kind, of, got.hits.size(), crowd.size()])
			t.expect(got.wrong == 0, "%s hurts only where it is drawn" % kind)
			var when: Array = got.hits.values().map(func(l: Array) -> float: return l[0])
			t.expect(not when.is_empty() and when.min() >= a.lands - 0.001, "%s is seen before it hurts" % kind)
			t.expect(not when.is_empty() and when.max() - when.min() > 0.1, "%s does not hit all at once" % kind)
			t.expect(got.hits.values().all(func(l: Array) -> bool: return l.size() == 1) or kind == "dragon_near", "%s hits each once" % kind)
			t.expect(got.left == 0, "%s leaves nothing" % kind)
		t.expect(D.stats("moth").get("air", true), "a flyer was among them")
		t.expect(not _run(t, kind, [Vector2(2, 2), Vector2(2, 3), Vector2(2, 4)]).ok, "%s does not waste it on nobody" % kind)
		t.expect(_run(t, kind, crowd, "guard", a.lands * 0.5).hits.is_empty(), "%s fallen before it begins does nothing" % kind)
		# One alone to one side, and the crowd to the other: it goes for the crowd.
		var z: Dictionary = {}
		var f := _stage(t, kind, [Vector2(20, 7)] + crowd.map(func(p: Vector2) -> Vector2: return p + Vector2(3, 3)))
		f[0].sides[1].tick = 1000
		z = Wrath.plan(f[0].sides[1], f[1], f[3])
		t.expect(not z.is_empty(), "%s sees the crowd" % kind)
		if kind in ["orc_warlord", "dragon_far"] and not z.is_empty():
			t.expect(z.aim > 0.0, "%s aims at the crowd and not at the one" % kind)
		f[0].sides[1].tick = 0
		t.expect(Wrath.plan(f[0].sides[1], f[1], f[3]).is_empty(), "%s waits a moment first" % kind)
	for i in 5:
		t.expect(Rich.count("dragon_far", "loop@%d" % i) > 0, "his beam has a pose for every way he looks")
	# In a fight he does it by himself as soon as there is a crowd far enough off.
	for kind: String in BOSSES:
		var spots: Array = range(8).map(func(i: int) -> Vector2: return Vector2(15.0 + i % 2, 10.0 + i * 0.8))
		var f := _stage(t, kind, spots)
		var seen := false
		for i in 7 * D.TICK_HZ:
			for k in spots.size():
				f[2][k].pos = spots[k]
			f[1].pos = Vector2(28, 13)
			f[0].step()
			seen = seen or f[0].sides[1].events.any(func(e: Dictionary) -> bool: return e.type == "cast" and e.ability == BOSSES[kind])
			f[0].sides[1].events.clear()
		t.expect(seen, "%s does it by himself" % kind)
