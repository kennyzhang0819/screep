extends SceneTree
## The part of the balance lab that runs the game (docs/balance-lab.md): takes jobs from a file, a JSON to a line, and adds an answer to
## another for each. tools/lab/lab.py starts it, on a copy of sim/ and data/.
## godot --headless --path COPY -s res://lab/<scripts>/worker.gd -- JOBS OUT

const D := preload("res://sim/squad_defs.gd")
const R := preload("res://sim/rounds_defs.gd")
const Rounds := preload("res://sim/rounds.gd")
const Clash := preload("res://sim/clash.gd")
const Fight := preload("fight.gd")
const Player := preload("player.gd")

const PLAIN := "lab_plain" # a commander with no rule and no hero, to measure the others by


## Godot goes on after a script error: a fight with one is no result.
class Ears extends Logger:
	var heard := 0

	func _log_error(_function: String, _file: String, _line: int, _code: String, _rationale: String, _notify: bool, type: int, _traces: Array[ScriptBacktrace]) -> void:
		heard += int(type == ERROR_TYPE_SCRIPT)


func _initialize() -> void:
	var ears := Ears.new()
	OS.add_logger(ears)
	enlist_plain()
	var args := OS.get_cmdline_user_args()
	var out := FileAccess.open(args[1], FileAccess.WRITE)
	for line in FileAccess.get_file_as_string(args[0]).split("\n", false):
		var job: Dictionary = JSON.parse_string(line)
		var began := Time.get_ticks_usec()
		var got := answer(job)
		if ears.heard > 0:
			got = {"error": "%d script errors" % ears.heard}
		got.key = job.key
		got.ms = (Time.get_ticks_usec() - began) / 1000
		out.store_line(JSON.stringify(got, "", false))
		out.flush()
		if got.has("error"):
			quit(1)
			return
	quit()


static func answer(job: Dictionary) -> Dictionary:
	match job.do:
		"info":
			return info()
		"fight":
			for t: Dictionary in [job.a, job.b]:
				if not Rounds.fair(t) and t.get("who", "") != "zombies": # an army of theirs is no town that was bought
					return {"error": "Rounds.fair turns down a town of the lab: %s" % JSON.stringify(t)}
			return Fight.play(job.a, job.b, int(job.seed))
		"run":
			return Player.play(job)
		"settle":
			return {"town": Player.settle(job.town, job.plan)}
		"scripted":
			# The game's own scripted player, as a yardstick.
			var bot: GDScript = load("res://sim/rounds_bot.gd")
			R.COMMANDERS.erase(PLAIN) # he picks one of them
			var t: Dictionary = bot.town_of(int(job.round), int(job.seed))
			enlist_plain()
			return {"town": t}
	return {"error": "nobody knows how to %s" % job.do}


## The variants a merged house may become, in a version of the game that has any.
static func paths(base: String) -> Array:
	var defs: GDScript = R
	return defs.call("variants", base) if defs.has_method("variants") else []


## What all commanders have in common is what one needs to be there at all; the rest is his rule.
static func enlist_plain() -> void:
	var all: Array = R.COMMANDERS.values()
	var c: Dictionary = all[0].duplicate()
	for k: String in all[0]:
		if not all.all(func(x: Dictionary) -> bool: return x.has(k)):
			c.erase(k)
	c.key = PLAIN
	var defs: GDScript = R
	if c.has("pool"): # he has everybody of every pack
		c.pool = defs.get("SHARED").duplicate()
		if defs.has_method("is_zombie"):
			c.pool = {}
			for k: String in R.HOUSES:
				if not defs.call("is_zombie", k):
					c.pool[k] = defs.call("tier_of", {}, k)
	c.erase("pack") # all may have one
	c.id = "rounds_" + PLAIN
	R.COMMANDERS[PLAIN] = c


## How many units a house of a kind has on the land as a fight begins. It is counted, not read, so that it does not matter how the
## rules say it.
static func _sends(base: String, makes: String) -> int:
	var town := {"v": R.VERSION, "id": "lab", "run": 0, "who": PLAIN, "round": 1, "wins": 0, "losses": 0, "hero": false}
	var c := Clash.new()
	c.open(town.merged({"houses": [{"plot": R.ROWS, "kind": base, "makes": makes, "level": 1}]}), town.merged({"houses": []}), 1)
	c.step()
	var began: Variant = c.sides[0].get("began") # some may lie below the land by now
	return began if began is int else c.sides[0].units.size()


## The game as the lab sees it: who can be bought for what, the commanders, and every number of the rules.
static func info() -> Dictionary:
	var kinds := {}
	var rules: GDScript = R
	for base: String in R.HOUSES:
		if rules.has_method("is_zombie") and rules.call("is_zombie", base): # nobody buys them
			continue
		for k: String in [base] + paths(base):
			kinds[k] = {"base": base, "tier": R.tier_of({}, base), "price": Player.price(base), "sends": _sends(base, k), "pack": R.pack(k), "column": Player.column(k), "stats": D.stats(k)}
	var who := {}
	var plain: Dictionary = R.COMMANDERS[PLAIN]
	for id: String in R.COMMANDERS:
		var c: Dictionary = R.COMMANDERS[id]
		if id == PLAIN:
			continue
		var rule := {}
		for k: String in c:
			if not plain.has(k) and k != "hero":
				rule[k] = c[k]
		var hero: Dictionary = c.hero.merged({"stats": D.stats(c.hero.kind)}) if c.has("hero") else {}
		who[id] = {"name": c.name, "trait": c.get("trait", ""), "hero": hero, "plots": R.plots(c), "merge": R.merge(c), "rule": rule}
	var numbers := {}
	var defs: GDScript = R
	var all := defs.get_script_constant_map()
	for k: String in all:
		var v: Variant = all[k]
		if v is int or v is float or v is Array or v is Dictionary:
			numbers[k] = v
	return _finite({"version": R.VERSION, "plain": PLAIN, "kinds": kinds, "commanders": who, "rules": numbers, "hz": D.TICK_HZ})


## The same without what is infinite, which JSON cannot say.
static func _finite(v: Variant) -> Variant:
	if v is Dictionary:
		var out := {}
		for k: Variant in v:
			if not (v[k] is float and not is_finite(v[k])):
				out[k] = _finite(v[k])
		return out
	return v.map(_finite) if v is Array else v
