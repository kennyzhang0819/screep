extends SceneTree
## Writes down fights as the game plays them, everything about every body after every tick, for `screep-fight compare` (docs/rust.md).
## godot --headless --path . -s tools/rust/trace.gd -- JOBS FOLDER [part] [of]     (FOLDER/<line>.bin; share `part` of so many, from 0)

const Clash := preload("res://sim/clash.gd")
const D := preload("res://sim/squad_defs.gd")
const Worker := preload("res://tools/lab/worker.gd")


func _initialize() -> void:
	var ears := Worker.Ears.new()
	OS.add_logger(ears)
	Worker.enlist_plain()
	var args := OS.get_cmdline_user_args()
	var part := int(args[2]) if args.size() > 2 else 0
	var of := int(args[3]) if args.size() > 3 else 1
	var jobs := FileAccess.get_file_as_string(args[0]).split("\n", false)
	for i in range(part, jobs.size(), of):
		var f := FileAccess.open("%s/%d.bin" % [args[1], i], FileAccess.WRITE)
		f.store_buffer(trace(JSON.parse_string(jobs[i])).to_byte_array())
	quit(1 if ears.heard > 0 else 0)


## In the order of HEAD, BODY and so on in rust/sim/src/trace.rs.
static func trace(job: Dictionary) -> PackedFloat64Array:
	var out := PackedFloat64Array()
	var c := Clash.new()
	c.open(job.a, job.b, int(job.seed))
	while not c.decided:
		c.step()
		for s: RefCounted in c.sides:
			s.events.clear()
			write(s, out)
	out.append(1e9 + c.result)
	return out


static func write(s: RefCounted, out: PackedFloat64Array) -> void:
	out.append_array([s.taken.size(), s.units.size(), s.turrets.size(), s.shots.size(), s.zones.size(), s.husks.size(), int(s.marching), (s.rng.state >> 32) & 0xffffffff, s.rng.state & 0xffffffff, s.asleep.size(), s.rising.size(), s.lost, s.woken, s.scent, s.whole, s.lasted])
	for u: Dictionary in s.units:
		var b: Dictionary = s.rival.shades.get(u.id, {})
		var o: Dictionary = u.order
		out.append_array([u.id, kind(u.kind), u.pos.x, u.pos.y, u.last.x, u.last.y, u.hp, u.max_hp, u.bark, u.cd, u.ab, u.energy, u.wind, u.aim, u.face, int(u.firing), u.target,
			int(u.walking), int(u.air), u.push, u.still, u.stuck, ["stop", "attack_move", "move", "hold", "attack"].find(o.type), o.at.x, o.at.y, o.target, u.lock, u.beam, u.heat, u.shift, int(u.moded), u.stim, u.dash, u.veil, u.ward, u.ward_t,
			u.lay_cd, u.aura_dmg, u.aura_rate, u.aura_armor, u.aura_cut, u.aura_speed, u.aura_heal, u.get("expires", -1.0), u.get("holding", -1), minf(u.left, 1e9), b.get("stun", 0.0), b.get("slow", 0.0), b.get("slow_t", 0.0), b.get("lift", 0.0), b.get("pin", 0.0),
			b.get("stasis", 0.0), b.get("expose", 0.0), b.get("expose_t", 0.0), b.get("sear", 0.0), u.get("sore", -1), u.get("bulk", 1.0), u.get("murk", 0.0), u.get("murk_until", -1), b.get("fear", 0.0), u.queue.size(), u.get("warm", 0.0), u.get("scraps", 0), u.get("sewn", 0), u.get("size", 1.0), u.max_bark, u.bark_t, u.locked, u.was.x, u.was.y,
			_wait(u, 0), _wait(u, 1), u.get("busy_to", -1), u.get("urge", 0), u.get("sham", 0.0), maxf(0.0, u.get("seen", 0.0)), u.get("copied_to", -1),
			b.get("jam", 0.0), b.get("blind", 0.0), b.get("rend", 0.0), b.get("rend_t", 0.0), b.get("spotted", 0.0), b.get("fetched", 0.0),
			u.get("grown", 0), u.get("honed", 0), sim_boon(u, "dmg"), sim_boon(u, "rate"), u.taunt_cd, maxi(-1, u.get("ember", -1)), u.get("lives", 0), u.get("court", 0), maxf(0.0, b.get("taunt_t", 0.0)), b.get("hush", 0),
			u.get("risen", 0), sim_boon(u, "hp"), u.get("lay_t", 0.0), u.get("call_t", 0.0), u.get("holds", -1), b.get("doze", 0.0), int(b.get("dim", false))])
	for p: Dictionary in s._aboard(s.units):
		out.append_array([p.id, kind(p.kind), p.pos.x, p.pos.y, p.hp, p.max_hp, p.cd, p.energy, p.wind, p.aim, p.face, p.target, p.aura_dmg, p.aura_rate])
	for t: Dictionary in s.turrets:
		out.append_array([t.id, kind(t.kind), t.pos.x, t.pos.y, t.hp, t.aim, t.cd, t.life, int(t.firing), t.get("haste", 0.0)])
	for x: Dictionary in s.shots:
		out.append_array([kind(x.kind), x.pos.x, x.pos.y, x.from.x, x.from.y, x.to.x, x.to.y, x.target, x.dmg, x.t, x.flight, x.splash, x.get("bounce", 0)])
	for z: Dictionary in s.zones:
		out.append_array([z.pos.x, z.pos.y, z.radius, z.t, z.get("fly", 0.0), int(z.get("lit", false)), z.get("wade", 0.0)])
	for h: Dictionary in s.husks:
		out.append_array([h.pos.x, h.pos.y, h.face, h.t, h.bulk])
	for r: Dictionary in s.rising:
		out.append_array([r.pos.x, r.pos.y, r.t])


static func sim_boon(u: Dictionary, what: String) -> float:
	return u.boon.get(what, 0.0) if u.has("boon") else 0.0


static func _wait(u: Dictionary, i: int) -> float:
	return u.waits[i] if u.has("waits") and u.waits.size() > i else 0.0


## A kind as a number: the sum of its letters.
static func kind(name: String) -> int:
	var sum := 0
	for ch in name.to_ascii_buffer():
		sum = (sum * 31 + ch) % 1000003
	return sum
