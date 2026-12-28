extends SceneTree
## Whether the fight in Rust (docs/rust.md) is the game's own: the same numbers in its rules, the same bodies, shots and events after
## every tick, nobody played whom it does not know, and still fast. Needs the library: cargo build --release -p screep-gd in rust/.
## godot --headless --path . -s tests/rust_check.gd     (`-- fights=N` for more than a few, `seed=N` for others)

const D := preload("res://sim/squad_defs.gd")
const R := preload("res://sim/rounds_defs.gd")
const Rounds := preload("res://sim/rounds.gd")
const Clash := preload("res://sim/clash.gd")
const RustClash := preload("res://tools/rust/clash_rust.gd")
const Worker := preload("res://tools/lab/worker.gd")

const UNIT := ["id", "kind", "rank", "pos", "was", "last", "hp", "max_hp", "bark", "max_bark", "cd", "ab", "energy", "wind", "aim", "face", "target", "walking", "firing", "push", "still", "stuck", "lock", "sore", "air", "moded", "mode_to", "shift",
	"stim", "dash", "veil", "ward", "ward_t", "heat", "beam", "expires", "holding", "aligned", "cloaked", "relit", "raised", "sown", "drones", "firm", "mark", "busy_to", "copied_to", "waits", "sham", "form"]
const SHADE := ["id", "kind", "pos", "was", "hp", "aim", "target", "biting", "stun", "slow", "slow_t", "lift", "pin", "stasis", "expose_t", "jam", "blind", "rend_t", "spotted", "fetched"]
const SHOT := ["kind", "pos", "from", "to", "target", "by", "dmg", "t", "flight", "splash", "lob", "hop", "yamato", "sham"]
const GUN := ["id", "kind", "pos", "hp", "max_hp", "cd", "life", "max_life", "aim", "firing", "owner", "power", "maker", "sore"]
const HUSK := ["kind", "pos", "face", "rank", "t", "time"]
const ZONE := ["kind", "pos", "radius", "t", "owner", "target", "from", "to", "speed", "time", "arm", "armed", "charge", "energy"] # of those a zone has in the scripts
const WHO := ["stoker", "marshal", "architect", "mole", "brood_matron"]
const MOST := 1.5 # ms a tick may take the game with everything written back, for small armies: the scripts take several times that

var failures := 0
var rng := RandomNumberGenerator.new()


func _initialize() -> void:
	var ears := Worker.Ears.new()
	OS.add_logger(ears)
	var opts := {"fights": "6", "seed": "1"}
	for a in OS.get_cmdline_user_args():
		opts[a.get_slice("=", 0)] = a.get_slice("=", 1)
	rng.seed = int(opts.seed)
	if RustClash.there():
		check_numbers()
		check_strangers()
		check_fair()
		check_fights(int(opts.fights))
	else:
		expect(false, "%s is not built: cargo build --release -p screep-gd in rust/" % RustClash.library())
	expect(ears.heard == 0, "%d script errors" % ears.heard)
	print("rust check %s" % ("ok" if failures == 0 else "FAILED (%d)" % failures))
	quit(1 if failures else 0)


func expect(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", what)


func check_numbers() -> void:
	var known := {}
	var c := RustClash.new()
	c.open(town(["guard"]), town(["wolf"]))
	expect(c.why == "", c.why)
	var all: Array = c.core.numbers() if c.core != null else []
	for n: Array in all:
		if not known.has(n[0]):
			known[n[0]] = (load("res://sim/%s.gd" % n[0]) as GDScript).get_script_constant_map()
		var v: Variant = known[n[0]]
		for k: String in n[1].split("."):
			v = v.get(k)
		expect(v != null and float(v) == n[2], "%s.%s is %s in the game and %s in Rust" % [n[0], n[1], v, n[2]])
	expect(all.size() > 60, "hardly any numbers")


func town(kinds: Array, who := "night_agent", level := 1) -> Dictionary:
	var houses: Array = []
	var plots := range(R.plots(R.COMMANDERS[who]))
	for k: String in kinds:
		houses.append({"plot": plots.pop_at(rng.randi() % plots.size()), "kind": k, "makes": k, "level": level})
	return {"v": R.VERSION, "id": "rust", "run": 0, "who": who, "round": 1, "wins": 0, "losses": 0, "hero": false, "houses": houses}


## Everybody in the pool is ported.
func check_strangers() -> void:
	for k: String in R.HOUSES:
		var c := RustClash.new()
		c.open(town([k]), town(["guard"]))
		expect(c.why == "", "%s: %s" % [k, c.why])
	for who: String in R.COMMANDERS:
		var c := RustClash.new()
		c.open(town(["guard"], who), town(["wolf"]))
		expect(c.why == "", "%s: %s" % [who, c.why])


## What Rounds.fair turns down is turned down, and nothing else.
func check_fair() -> void:
	var bent := [["plot", -1], ["plot", 16], ["plot", 12], ["plot", 2.7], ["level", 0], ["level", 4], ["level", 3.0], ["kind", "nobody"], ["makes", "wolf"], ["plot", null], ["v", R.VERSION - 1], ["v", null], ["who", "nobody"], ["who", "duplicator"], ["id", null], ["hero", null], ["houses", null], ["", 0]]
	for b: Array in bent:
		var t := town([])
		t.houses = [{"plot": 5, "kind": "guard", "makes": "guard", "level": 1}, {"plot": 12, "kind": "bat", "makes": "bat", "level": 1}]
		var at: Dictionary = t.houses[0] if b[0] in ["plot", "level", "kind", "makes"] else t
		if b[1] == null:
			at.erase(b[0])
		elif b[0] != "":
			at[b[0]] = b[1]
		var core: RefCounted = ClassDB.instantiate("RustClash")
		var why: String = core.open(RustClash._read(), JSON.stringify(t), JSON.stringify(town(["wolf"])), 1)
		expect((why == "") == Rounds.fair(t), "%s: fair is %s, Rust says '%s'" % [b, Rounds.fair(t), why])


func check_fights(n: int) -> void:
	var spent := 0
	var ticks := 0
	var seen := {}
	var pile: Array = []
	for f in n:
		# Every house comes once before any comes twice.
		var kinds := func() -> Array:
			var out: Array = []
			for i in 5:
				if pile.is_empty():
					pile = R.HOUSES.keys()
				out.append(pile.pop_at(rng.randi() % pile.size()))
			return out
		var a := town(kinds.call(), WHO[f % WHO.size()])
		var b := town(kinds.call(), WHO[rng.randi() % WHO.size()], 1 + f % 2)
		var ours := RustClash.new()
		var game := Clash.new()
		ours.open(a, b, f + 1)
		game.open(a, b, f + 1)
		expect(ours.why == "", "fight %d is not in Rust: %s" % [f, ours.why])
		var fine := true
		while fine and not game.decided:
			game.step()
			var began := Time.get_ticks_usec()
			ours.step()
			spent += Time.get_ticks_usec() - began
			ticks += 1
			var apart := _apart(game, ours, seen)
			fine = apart == ""
			expect(fine, "fight %d, tick %d: %s" % [f, game.tick, apart])
		expect(ours.decided and ours.result == game.result and ours.print_of() == game.print_of() and ours.core.print_of() == game.print_of(), "fight %d ends otherwise" % f)
		expect(ours.sides[0].state == game.sides[0].state and ours.sides[1].kills == game.sides[1].kills, "fight %d is told otherwise" % f)
	for what: String in ["strike", "shoot", "hit", "boom", "cast", "down", "over"]:
		expect(seen.has(what) or n < 6, "no %s in any fight" % what)
	print("%d fights, %d ticks, %.2f ms a tick with everything written back" % [n, ticks, spent / 1000.0 / ticks])
	expect(spent / 1000.0 / ticks < MOST, "slow: %.2f ms a tick" % (spent / 1000.0 / ticks))


## The first thing that is not the same, or nothing.
func _apart(game: Clash, ours: Clash, seen: Dictionary) -> String:
	for i in 2:
		var g: RefCounted = game.sides[i]
		var o: RefCounted = ours.sides[i]
		for list: Array in [["unit", g.units, o.units, UNIT], ["unit that is led astray", g.taken, o.taken, ["id", "hp", "pos"]], ["shot", g.shots, o.shots, SHOT], ["stand-in", g.bugs, o.bugs, SHADE], ["gun", g.turrets, o.turrets, GUN], ["shell", g.husks, o.husks, HUSK], ["zone", g.zones, o.zones, ZONE]]:
			if list[1].size() != list[2].size():
				return "%d %ss, %d in Rust" % [list[1].size(), list[0], list[2].size()]
			for k in list[1].size():
				for key: String in list[3]:
					var theirs: Variant = list[1][k].get(key)
					var mine: Variant = list[2][k].get(key)
					if theirs != mine and not (list[0] == "zone" and theirs == null) and not (theirs == null and (mine is bool and not mine or key == "firm" and mine == 0.0)) and not (key == "holding" and list[1][k].get(key, -1) == list[2][k].get(key, -1)):
						return "%s %d (%s) of side %d: %s is %s, %s in Rust" % [list[0], k, list[1][k].get("kind"), i, key, theirs, mine]
				if list[0] == "unit" and [list[1][k].order.type, list[1][k].order.at, list[1][k].order.target] != [list[2][k].order.type, list[2][k].order.at, list[2][k].order.target]:
					return "unit %d of side %d is told otherwise" % [k, i]
		if g.marching != o.marching or g._ids.size() != o._ids.size() or g.shades.size() != o.shades.size():
			return "side %d stands otherwise: %s, %s in Rust" % [i, [g.marching, g._ids.size(), g.shades.size()], [o.marching, o._ids.size(), o.shades.size()]]
		var ids := func(b: Dictionary) -> int: return b.id
		# Whoever was thrown in this very tick is still looked for where he was.
		var thrown: bool = g.events.any(func(e: Dictionary) -> bool: return e.type == "fling")
		for u: Dictionary in [] if thrown else g.rival.units:
			if g.near(u.pos, 0.1).map(ids) != o.near(u.pos, 0.1).map(ids):
				return "side %d finds others near %s" % [i, u.pos]
		if g.events != o.events:
			return "events of side %d: %s, %s in Rust" % [i, g.events, o.events]
		for e: Dictionary in g.events:
			seen[e.type] = true
		g.events.clear()
		o.events.clear()
	return ""
