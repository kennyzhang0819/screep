extends RefCounted
## Nobody stands about (docs/rounds.md): as long as there is somebody he can hit, whoever has a weapon strikes, casts, or gets nearer to one. Four
## fights in which whole armies once stood behind their own front or walked home, by the scripts. tools/lab/idle.py does the same for a thousand.

const D := preload("res://sim/squad_defs.gd")
const Clash := preload("res://sim/clash.gd")
const R := preload("res://sim/rounds_defs.gd")
const FIGHTS := "res://tests/idle_fights.json"
const LONG := 2 * D.TICK_HZ # ticks without any of it, if he has not gone anywhere either
const WALK := 5 * D.TICK_HZ # and if he has: a way round a front takes its time
const MOST := 0.01 # of the time of all who have somebody to hit
const EVER := 8.0 # seconds for any one of them


static func check(t: Object) -> void:
	for f: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(FIGHTS)):
		var fits := func(h: Dictionary) -> bool: return h.plot < R.COLS * R.ROWS
		t.expect(f.a.houses.all(fits) and f.b.houses.all(fits), "%s is of another grid: take other fights from tools/lab/idle.py" % f.key)
		var c := Clash.new()
		c.open(f.a, f.b, int(f.seed))
		var got := watch(c)
		t.expect(got.part <= MOST, "%s: nobody stands about, but %.1f%% of their time they do" % [f.key, got.part * 100.0])
		t.expect(got.longest <= EVER, "%s: %s does nothing for %.1f s from tick %d" % [f.key, got.who, got.longest, got.from])


## Plays a fight and says which part of their time units do nothing while there is somebody they can hit, and who did so longest.
static func watch(c: Clash) -> Dictionary:
	var eyes := {}
	var all := 0
	var idle := 0
	var out := {"longest": 0.0, "who": "", "from": 0}
	while not c.decided:
		c.step()
		for side: RefCounted in c.sides:
			side.events.clear()
			if side.marching:
				continue
			for u: Dictionary in side.units:
				var s: Dictionary = side.ustats(u)
				var p: Dictionary = s.get("passive", {})
				if u.hp <= 0.0 or u.has("sham") or u.has("limb") or not D.armed(s) or s.speed <= 0.0 or p.has("dive") or s.has("circle"):
					continue
				var foe := _nearest(side, u, s)
				if foe.is_empty():
					eyes.erase(u.id)
					continue
				all += 1
				var e: Dictionary = eyes.get(u.id, {"since": c.tick, "at": u.pos, "cd": u.cd, "energy": u.energy, "seen": c.tick})
				eyes[u.id] = e
				if e.seen < c.tick - 1: # he was led astray, or below the land
					e.since = c.tick
				e.seen = c.tick
				var b: Dictionary = side._grip(u.id)
				var held: bool = ["stun", "lift", "jam", "doze", "fear", "pin"].any(func(k: String) -> bool: return b.get(k, 0.0) > 0.0) or b.get("bound", false) or b.get("hush", -1) >= c.tick
				var aim: Dictionary = side.find(u.target) if u.target != -1 else {}
				var nearer := func(to: Vector2) -> bool: return u.pos.distance_to(to) < e.at.distance_to(to) - 0.3
				if (held or side.busy(u) or u.shift > 0.0 or side.rooted_by_mode(u) or u.get("holding", -1) != -1 or u.has("reel") or u.firing or u.cd > e.cd or u.wind > 0.0
						or u.cd > 0.0 and aim.has("slow") and not u.walking or u.energy < e.energy - 1.0 or nearer.call(foe.pos) or aim.has("slow") and nearer.call(aim.pos)):
					e.since = c.tick
					e.at = u.pos
				elif c.tick - e.since >= (LONG if u.pos.distance_to(e.at) < 0.5 else WALK):
					idle += 1
					if float(c.tick - e.since) / D.TICK_HZ > out.longest:
						out.merge({"longest": float(c.tick - e.since) / D.TICK_HZ, "who": u.kind, "from": e.since}, true)
				e.cd = u.cd
				e.energy = u.energy
	return out.merged({"part": float(idle) / maxi(all, 1)})


static func _nearest(side: RefCounted, u: Dictionary, s: Dictionary) -> Dictionary:
	var best := {}
	var least := INF
	var routed: bool = side.rival.routed()
	for b: Dictionary in side.bugs:
		if b.hp <= 0.0 or not (D.can_hit(s, D.BUGS[b.kind].get("air", false)) or routed) or s.role == "melee" and b.get("lift", 0.0) > 0.0:
			continue
		var gap: float = b.pos.distance_to(u.pos) - D.BUGS[b.kind].r
		if gap < least:
			least = gap
			best = b
	return best
