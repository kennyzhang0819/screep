extends SceneTree
## The scripted player's mission, minute by minute.
## godot --headless --path . -s tools/mission_trace.gd -- [commander] [seed] [level] [bonus=0] [until=SECONDS] [save=DIR] [from=FILE]
## A whole mission takes a minute or two; run commanders side by side. `save` keeps the mission every two
## minutes and as each phase opens (DIR/marshal_0840.sav), and `from` goes on from one of those.

const Mission := preload("res://sim/mission.gd")
const Bot := preload("res://sim/mission_bot.gd")
const Plot := preload("res://sim/mission_plot.gd")
const Works := preload("res://sim/mission_works.gd")
const M := preload("res://sim/mission_defs.gd")


func _initialize() -> void:
	var args := PackedStringArray()
	var opts := {}
	for a: String in OS.get_cmdline_user_args():
		if "=" in a:
			opts[a.get_slice("=", 0)] = a.get_slice("=", 1)
		else:
			args.append(a)
	var who: String = args[0] if args.size() > 0 else "marshal"
	var sim := Mission.new()
	sim.begin(who, M.FIRST_MISSION, int(args[2]) if args.size() > 2 else 1, int(args[1]) if args.size() > 1 else 1)
	if opts.has("from"):
		sim.thaw(FileAccess.get_file_as_bytes(opts.from))
	var bot := Bot.new()
	bot.bonus = opts.get("bonus", "1") != "0"
	var until := float(opts.get("until", "2700"))
	var began := Time.get_ticks_msec()
	var worst := 0
	var said: Array = []
	while not sim.over() and sim.clock < until:
		bot.act(sim)
		var t := Time.get_ticks_usec()
		sim.step()
		worst = maxi(worst, Time.get_ticks_usec() - t)
		for e: Dictionary in sim.events:
			if e.type in ["night", "dawn", "lit", "raid", "bonus", "bonus_won", "bonus_lost", "last", "boss", "fallen", "over", "rank"] or e.type == "rolled" and e.match != "":
				said.append("%s%s" % [e.type, ":" + str(e.get("id", e.get("kind", e.get("i", "")))) if e.has("id") or e.has("kind") or e.has("i") else ""])
		sim.events.clear()
		if opts.has("save") and (sim.tick % (120 * Mission.TICK_HZ) == 0 or said.size() > 0 and said[-1].get_slice(":", 0) in ["night", "dawn", "last", "boss"] and sim.spent < 0.1):
			var f := FileAccess.open("%s/%s_%s.sav" % [opts.save, who, Mission.time_text(sim.clock).replace(":", "").lpad(4, "0")], FileAccess.WRITE)
			f.store_buffer(sim.freeze())
		if sim.tick % (60 * Mission.TICK_HZ) == 0 or sim.over():
			_line(sim, worst, said)
			worst = 0
			said.clear()
	print("%s %s at %s, %d killed, bonuses %s, mined %s, %.0f s of work" % [who, sim.state.to_upper(), Mission.time_text(sim.clock), sim.kills, sim.bonuses.map(func(b: Dictionary) -> String: return b.state), sim.mined, (Time.get_ticks_msec() - began) / 1000.0])
	quit()


func _line(sim: Mission, worst: int, said: Array) -> void:
	var have := {}
	var ranked := 0
	for u: Dictionary in sim.units:
		have[u.kind] = have.get(u.kind, 0) + 1
		ranked += int(u.rank > 1)
	var town := {}
	for t: Dictionary in sim.turrets:
		if t.get("of", "") in ["node", "house", "hall", "gun"]:
			town[t.kind] = town.get(t.kind, 0) + 1
	var gain := Works.income(sim)
	var awake := sim.bugs.filter(func(b: Dictionary) -> bool: return not b.has("asleep")).size()
	print("%5s %-5s%d  way %5.1f lantern %4d core %4d  copper %4d +%.1f oil %3d +%.1f  troops %3d (%d ranked)  awake %3d asleep %3d  worst %4.1f ms  %s  %s  %s" % [Mission.time_text(sim.clock), sim.phase, sim.day, sim.lantern.way, sim.lantern.hp, sim.core.hp,
		sim.copper, gain.copper, sim.oil, gain.oil, sim.units.size(), ranked, awake, sim.bugs.size() - awake, worst / 1000.0, have, town, said])
