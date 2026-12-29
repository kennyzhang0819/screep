extends SceneTree
## Whether another grid of data/rounds/grids.json can be played (docs/rounds.md, "Another grid"): its plots, its levels and its labels.
## godot --headless --path . -s tests/grids_check.gd -- grid=nine4

const R := preload("res://sim/rounds_defs.gd")
const Rounds := preload("res://sim/rounds.gd")
const Bot := preload("res://sim/rounds_bot.gd")
const Clash := preload("res://sim/clash.gd")
const Native := preload("res://native/native.gd")
const View := preload("res://view/rounds_view.gd")

var failed := 0


func expect(ok: bool, what: String) -> void:
	if not ok:
		failed += 1
		print("FAILED: " + what)


func _initialize() -> void:
	expect(R.grid != "", "no grid was asked for")
	expect(is_equal_approx(R.EDGE + R.COLS * R.PLOT, 24.0), "the front of the plots is not on the line")
	var mid: float = range(R.ROWS).reduce(func(sum: float, r: int) -> float: return sum + R.plot_at(r)[1], 0.0) / R.ROWS
	expect(is_equal_approx(mid, R.MIDDLE), "the plots are not in the middle")
	var worth := 0.0
	for level in range(1, R.LEVELS + 1):
		var now: float = R.level_units("wolf", level) * R.level_mult("wolf", level) / maxf(1.0, R.need({}, level))
		expect(now > worth, "a copy in level %d does not do more than one in the level before" % level)
		worth = now
	for id: String in R.COMMANDERS:
		var who: Dictionary = R.COMMANDERS[id]
		expect(R.plots(who) % R.ROWS == 0 and R.plots(who) <= R.COLS * R.ROWS, "%s has %d plots, which are no whole columns" % [id, R.plots(who)])
		for n in range(1, R.most(who) + 1):
			var at := R.stage(who, n)
			expect(R.copies(who, at[0], at[1]) == n and at[1] <= R.most_parts(who, at[0]), "%s: %d copies are %s" % [id, n, at])
		var run := Rounds.new()
		run.start(id, 5)
		var bot := Bot.new(5)
		for i in 12:
			bot.build(run)
			expect(Rounds.fair(run.town()), "%s has no fair town in round %d" % [id, i + 1])
			run.settle(0, {})
	var v := View.new()
	v.picked = "marshal"
	root.add_child(v)
	await process_frame
	for n in range(1, R.most(v.run.who) + 1):
		var at := R.stage(v.run.who, n)
		var says: Array = v.label_of(at[0], at[1])
		expect(says[1] < says[2] or at[0] == R.LEVELS and says[2] == 0, "the label of %d copies says %s" % [n, says])
	var c: Clash = Native.clash(Bot.town_of(4, 3), Bot.town_of(4, 8), 1)
	print("fights are played by %s" % ("rust" if Native.why_not() == "" else "the scripts: " + Native.why_not()))
	var d := Clash.new()
	d.open(Bot.town_of(4, 3), Bot.town_of(4, 8), 1)
	for i in 300:
		c.step()
		d.step()
	expect(c.sides.map(func(s: RefCounted) -> float: return s.army_share()) == d.sides.map(func(s: RefCounted) -> float: return s.army_share()), "Rust and the scripts play this grid differently")
	print("%s: %s" % [R.grid, "ok" if failed == 0 else "%d failed" % failed])
	quit(mini(failed, 1))
