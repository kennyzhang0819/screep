extends SceneTree
## Scripted players fight one another's towns round by round, for the pool a new game starts with and to see how commanders do.
## godot --headless --path . -s tools/rounds_league.gd -- out.json [seed] [rounds]
## Every hero plays once, with his own pack. Run several seeds side by side and join them with tools/rounds_join.py.

const R := preload("res://sim/rounds_defs.gd")
const Rounds := preload("res://sim/rounds.gd")
const Bot := preload("res://sim/rounds_bot.gd")
const Fights := preload("res://tests/fights.gd")
const Native := preload("res://native/native.gd")


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var game_seed := int(args[1]) if args.size() > 1 else 1
	var rounds := int(args[2]) if args.size() > 2 else 14 # as many as a run can have
	var runs: Array = []
	var bots: Array = []
	for id: String in R.COMMANDERS:
		var r := Rounds.new()
		r.start(id, game_seed * 1000 + runs.size())
		runs.append(r)
		bots.append(Bot.new(r.run))
	var towns: Array = []
	var began := Time.get_ticks_msec()
	var draws := 0
	for n in rounds:
		var now: Array = []
		for i in runs.size():
			bots[i].build(runs[i])
			now.append(runs[i].ready())
			now[-1].bot = true
			towns.append(now[-1].duplicate(true))
		# Those with the closest records meet.
		var order := range(runs.size())
		order.sort_custom(func(a: int, b: int) -> bool: return runs[a].wins * 100 + (a * 7 + n * 5) % 12 > runs[b].wins * 100 + (b * 7 + n * 5) % 12)
		for k in range(0, order.size() - 1, 2):
			var a: int = order[k]
			var b: int = order[k + 1]
			var c := Native.clash(now[a], now[b], n + 1)
			var got: int = Fights.finish(c)
			var kept: Array = [c.sides[0].honored(got), c.sides[1].honored(-got)] # whose houses it has made better
			draws += int(got == 0)
			for who: Array in [[a, b, got, kept[0]], [b, a, -got, kept[1]]]:
				# Nobody is out: the pool needs late towns with poor records too.
				runs[who[0]].losses = mini(runs[who[0]].losses, R.LIVES - 2)
				runs[who[0]].wins = mini(runs[who[0]].wins, R.WINS - 2)
				runs[who[0]].settle(who[2], now[who[1]], who[3])
	for i in runs.size():
		var r: Rounds = runs[i]
		print("%s@%s %d %d" % [r.who.key, r.who.pack, r.history.count(1), r.history.count(-1)])
	print("# %d draws of %d fights, %.0f s" % [draws, rounds * (runs.size() / 2), (Time.get_ticks_msec() - began) / 1000.0])
	var f := FileAccess.open(args[0], FileAccess.WRITE)
	f.store_string(JSON.stringify(towns))
	quit()
