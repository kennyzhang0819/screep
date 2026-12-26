extends SceneTree
## A match between two scripted commanders, minute by minute.
## godot --headless --path . -s tools/mission_trace.gd -- [left] [right] [seed] [left plan] [right plan] [until=SECONDS]

const Duel := preload("res://sim/duel.gd")
const Rival := preload("res://sim/mission_rival.gd")
const Mission := preload("res://sim/mission.gd")
const Works := preload("res://sim/mission_works.gd")


func _initialize() -> void:
	var args := PackedStringArray()
	var until := 2100.0
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("until="):
			until = float(a.trim_prefix("until="))
		else:
			args.append(a)
	var word := func(i: int, other: String) -> String: return args[i] if args.size() > i else other
	var duel := Duel.new()
	duel.begin(word.call(0, "marshal"), word.call(1, "shepherd"), int(word.call(2, "1")))
	var minds := [Rival.new(0, word.call(3, "")), Rival.new(1, word.call(4, ""))]
	var worst := 0
	var began := Time.get_ticks_msec()
	while not duel.over() and duel.sides[0].clock < until:
		for r: Rival in minds:
			r.act(duel)
		var t := Time.get_ticks_usec()
		duel.step()
		worst = maxi(worst, Time.get_ticks_usec() - t)
		for s: Mission in duel.sides:
			s.events.clear()
		if duel.tick % (60 * Mission.TICK_HZ) == 0 or duel.over():
			print("%5s  %s  |  %s  worst %.1f ms" % [Mission.time_text(duel.sides[0].clock), _line(duel.sides[0]), _line(duel.sides[1]), worst / 1000.0])
			worst = 0
	for i in 2:
		var s: Mission = duel.sides[i]
		print("%s (%s): %s, sent %d, killed %d, earned %d" % [s.who.id, minds[i].plan, s.state, s.sent, s.kills, s.earned])
	print("%.0f s of work" % ((Time.get_ticks_msec() - began) / 1000.0))
	quit()


func _line(s: Mission) -> String:
	var have := {}
	var far := 0.0
	for u: Dictionary in s.units:
		have[u.kind] = have.get(u.kind, 0) + 1
		far = maxf(far, absf(u.pos.x - s.core.pos.x))
	var bunkers := s.turrets.filter(func(t: Dictionary) -> bool: return t.get("of", "") == "bunker").size()
	return "core %4d+%d cu %4d +%3d%s tier %d houses %2d front %3d %s" % [s.core.hp, bunkers, s.copper, Works.income(s).all, "*" if s.holds else " ", s.tier, Works.standing(s, "house").size(), far, have]
