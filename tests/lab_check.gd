extends SceneTree
## The balance lab (docs/balance-lab.md): what of it runs inside the game, on the game as it is, and its driver if there is a Python.
## godot --headless --path . -s tests/lab_check.gd     (`-- part=game`, `driver`: shares to run side by side)

const R := preload("res://sim/rounds_defs.gd")
const D := preload("res://sim/squad_defs.gd")
const Rounds := preload("res://sim/rounds.gd")
const Clash := preload("res://sim/clash.gd")
const Worker := preload("res://tools/lab/worker.gd")
const Fight := preload("res://tools/lab/fight.gd")

const PLAN := {"worth": {}, "path": {}, "scouts": 1, "rolls": 2, "bar": 0.8, "pair": 0.3, "kin": 0.4, "saves": 3, "order": 1.0, "column": {}}

var failures := 0


func _initialize() -> void:
	var ears := Worker.Ears.new()
	OS.add_logger(ears)
	var args := OS.get_cmdline_user_args()
	Worker.enlist_plain()
	if args.is_empty() or "part=game" in args:
		check_info()
		check_player()
		check_fight()
	if args.is_empty() or "part=driver" in args:
		check_driver()
	expect(ears.heard == 0, "%d script errors" % ears.heard)
	print("lab check %s" % ("ok" if failures == 0 else "FAILED (%d)" % failures))
	quit(1 if failures else 0)


func expect(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", what)


## Everything the driver goes by is there, whatever units and commanders the game has.
func check_info() -> void:
	var info: Dictionary = Worker.answer({"do": "info"})
	expect(R.HOUSES.keys().all(func(k: String) -> bool: return info.kinds.has(k) != R.is_zombie(k)), "every house of the pool is known")
	for k: String in info.kinds:
		var e: Dictionary = info.kinds[k]
		expect(R.tier_of({}, e.base) == e.tier and e.price > 0 and e.sends > 0 and e.column in range(R.COLS) and e.stats.has("role"), "%s has all the lab asks for" % k)
	expect(R.COMMANDERS.keys().all(func(w: String) -> bool: return w == info.plain or info.commanders.has(w)), "every commander too")
	for k: String in ["COLS", "ROWS", "MERGE", "LEVELS", "WINS", "LIVES", "INCOME", "PRICE", "TIERS", "TIER_OPENS", "TIER_ROUND", "TIER_SCOUT"]:
		expect(info.rules.has(k), "the rules have %s; without it tools/lab/ needs a change" % k)
	expect(JSON.parse_string(JSON.stringify(info)) is Dictionary, "and it goes through JSON")


## Plans are played out in the real shop, for every commander, and pay for what they get.
func check_player() -> void:
	for who: String in R.COMMANDERS:
		var got: Dictionary = Worker.answer({"do": "run", "plan": PLAN.merged({"who": who}), "seed": 3, "rounds": [2.0, 7.0, 11.0], "foes": [town([["", 5]])]})
		expect(got.has("towns") and got.towns.size() == 3, "%s plays a run (%s)" % [who, got.get("error", "")])
		var income: int = 11 * (R.INCOME + int(R.COMMANDERS[who].get("income", 0)))
		var end: Dictionary = got.towns[-1]
		expect(Rounds.fair(end.town) and end.town.houses.size() > 5, "%s ends with a town that can be fought" % who)
		expect(end.left >= 0 and end.paid + end.left + end.spent.rolls <= income, "%s spends no more than he gets (%s)" % [who, end.spent])
	var laid: Dictionary = Worker.answer({"do": "settle", "town": town([["", 0], ["", 7], ["", 10]]), "plan": PLAN}).town
	expect(Rounds.fair(laid) and laid.houses.size() == 3, "a town is laid out with nothing lost")


## A fight goes the way it goes in the game, looked at or not.
func check_fight() -> void:
	var a := town([["", 8], ["", 5]])
	var b := town([["", 9], ["", 4]])
	var seen: Dictionary = Worker.answer({"do": "fight", "a": a, "b": b, "seed": 1})
	var c := Clash.new()
	c.open(a, b, 1)
	expect(c.finish() == seen.r and absf(c.tick / float(D.TICK_HZ) - seen.t) < 0.1, "a fight ends as Clash.finish has it")
	expect(seen.looks.size() == 1 + int((seen.t - 0.05) / Fight.LOOK) and seen.looks.all(func(x: Array) -> bool: return x.size() == 4), "with a look at it every few seconds (%d in %.1f s)" % [seen.looks.size(), seen.t])
	expect(seen.came.min() > 0 and (seen.r == 0 or seen.looks[-1][0 if seen.r > 0 else 2] > 0.0), "and whoever wins has somebody left")
	expect(Worker.answer({"do": "fight", "a": {}, "b": b, "seed": 1}).has("error"), "a town that cannot be is refused")


## A town of nobody's: [kind, plot], where no kind is any of the pool.
func town(list: Array) -> Dictionary:
	var pool: Array = R.SHARED.keys()
	var houses: Array = []
	for h: Array in list:
		var kind: String = h[0] if h[0] != "" else pool[(h[1] * 7) % pool.size()]
		houses.append({"plot": h[1], "kind": kind, "makes": kind, "level": 1})
	return {"v": R.VERSION, "id": "lab", "run": 0, "who": Worker.PLAIN, "round": 1, "wins": 0, "losses": 0, "hero": false, "houses": houses}


## The driver tests itself; without a Python there is nothing to test.
func check_driver() -> void:
	for python: String in ["python3", "python", "py"]:
		var out: Array = []
		if OS.execute(python, ["--version"], out, true) != 0:
			continue
		var code := OS.execute(python, [ProjectSettings.globalize_path("res://tools/lab/lab.py"), "--godot", OS.get_executable_path(), "check", "--quick"], out, true)
		expect(code == 0, "the driver's own checks:\n%s" % out[-1])
		return
	print("no Python here: tools/lab/lab.py was not checked")
