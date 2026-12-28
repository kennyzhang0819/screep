extends SceneTree
## Writes down fights as the game plays them, everything about every body after every tick, for `screep-fight compare` (docs/rust.md).
## godot --headless --path . -s tools/rust/trace.gd -- JOBS FOLDER [part] [of]     (FOLDER/<line>.bin; share `part` of so many, from 0)

const Clash := preload("res://sim/clash.gd")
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


## In the order of FIELDS and HEAD in rust/sim/src/trace.rs.
static func trace(job: Dictionary) -> PackedFloat64Array:
	var out := PackedFloat64Array()
	var c := Clash.new()
	c.open(job.a, job.b, int(job.seed))
	while not c.decided:
		c.step()
		for s: RefCounted in c.sides:
			s.events.clear()
			out.append_array([s.units.size(), s.shots.size(), int(s.marching), (s.rng.state >> 32) & 0xffffffff])
			for u: Dictionary in s.units:
				var b: Dictionary = s.rival.shades[u.id]
				out.append_array([u.id, u.pos.x, u.pos.y, u.hp, u.bark, u.cd, u.wind, u.aim, u.face, u.target, int(u.walking), u.push, u.still, u.stuck,
					int(u.order.type == "attack_move"), u.order.at.x, u.order.at.y, u.lock, b.slow, b.slow_t])
	out.append(1e9 + c.result)
	return out
