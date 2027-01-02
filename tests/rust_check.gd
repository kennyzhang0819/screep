extends SceneTree
## Whether the fight in Rust (docs/rust.md) is the game's own: the same numbers in its rules, the same bodies, shots and events after
## every tick, nobody played whom it does not know, never by other rules, and still fast. Needs the library in native/bin/: tools/rust/build.py.
## godot --headless --path . -s tests/rust_check.gd     (`-- fights=N` for more than a few, `seed=N` for others, `only=N` for one of them)

const Home := preload("res://tests/home.gd")
const D := preload("res://sim/squad_defs.gd")
const R := preload("res://sim/rounds_defs.gd")
const Rounds := preload("res://sim/rounds.gd")
const Clash := preload("res://sim/clash.gd")
const Native := preload("res://native/native.gd")
const NativeClash := preload("res://native/clash.gd")
const Knacks := preload("res://sim/mission_knacks.gd")
const Worker := preload("res://tools/lab/worker.gd")
const View := preload("res://view/rounds_view.gd")
const Rich := preload("res://view/rich.gd")
const Towns := preload("res://view/towns.gd")
const Best := preload("res://view/best.gd")
const Attacks := preload("res://view/attacks.gd")
const PaintCheck := preload("res://tools/paint_check.gd")
const Zombies := preload("res://sim/zombies.gd")

## Fields the view does not get, since only the rules read them. Everything else is compared, so a new field is either passed on (rust/gd/src/lib.rs)
## or named here; and here it may not be if anything in view/ reads it (`check_inner`). A word behind a name says who else has one like it.
const INNER := {
	"unit": {"best": "", "since": "", "left": "a run of statuses", "trail": "", "path": "a way of its own", "shut": "", "tries": "", "slips": "", "idle": "a picture", "jam": "a stand-in", "rest": "", "rest_hp": "", "rolled": "", "roll_wait": "", "sip": "", "toss_cd": "", "waited": "", "drone_t": "", "urge": "", "post": "", "built": "a building", "rise_t": "", "fed_by": "", "served": "", "call_cd": "", "jolt_at": "", "dew_cd": "", "reaped": ""},
	"order": {"n": "all sorts", "round": "all sorts", "rounds": ""},
	"stand-in": {"bound": "", "hauled": "a lodestone's, which no round has", "sear": "", "sear_t": "", "mark": "a unit", "stuck": ""},
	"shot": {"been": "", "chill": "", "done": "a house", "edge": "", "stun": "a stand-in", "toss": "a unit's passive", "venom": "a unit"},
	"reel": {"then": ""},
	"gun": {"heal_by": "a unit", "heal_tick": "a unit"},
	"zone": {"been": "", "done": "a house", "venom": "a unit", "edge": "", "spell": "the stats of a mode"},
}
## Not said is as good as this, and so the view asks for it.
const UNSAID := {"raged": 0.0, "venom": 0.0, "stun": 0.0, "low": false, "holding": -1, "rides": -1, "firm": 0.0, "links": []}
## Of a side itself: what it reckons with during a tick, and how the match goes that a round is not.
const INNER_SIDE := ["_lusher", "sheltered_at", "upkeep", "kept_at", "_at", "_bug_body", "_looked", "_scouts", "_whose", "_wide", "_widest", "_prey", "_prey_at", "_prey_r", "_prey_box", "_shut", "_grips", "_fields", "_bucket", "_ids", "clung", "embers", "town", "events", "_bulk", "cosy", "cosy_at", "dead", "_ways"]
## A zone in the library has a value for these whatever it is, and the view asks for none that it need not have.
const ZONE_MORE := ["serial", "owner", "dps", "dmg", "stun", "slow", "low", "fuse"]
const RUNS_OUT := ["brace", "taunt_t"] # seconds left: how long ago it ended is of no account
static var ID := func(b: Dictionary) -> int: return b.id
const NEAR := 1.0 # around whom near() is asked
const WHO := ["stoker", "marshal", "architect", "duplicator", "brood_matron", "night_agent", "copyvine"]
const HUMANS := ["battle_bus", "battle_bus", "chemist", "chemist", "flamer", "welder", "mechanic", "bombardier", "war_engine", "hacker", "guard", "guard"] # guns, riders and oil in one fight
const FORT := ["harpooner", "saboteur", "minelayer", "guard_tower", "walking_keep", "prowler", "prowler", "rigger", "walker", "medic", "guard", "sergeant"] # mines, bombs and hooks
const WILD := ["pangolin", "mind_leech", "blowfly", "antlion", "antlion", "locust", "carrion_rat", "carrion_rat", "clutch_spider", "dragon", "devourer"]
const BONDS := ["nightshade", "snaptrap", "dewcup", "burstpod", "bindweed", "sporecaller", "sunbloom", "tangle_lily", "grove_mother", "dew_lens", "glaive_fern", "glaive_fern"] # who works on others
const PLANTS := ["grave_bloom", "grave_bloom", "blight_lord", "ember_poppy", "hush_moss", "gourd_roller", "ironthorn", "heartwood", "thornblade", "thornblade", "thornblade"]
const LANDS := [["tomb_guard", "zombie", "zombie_caller", "zombie_hurler", "dragon_wyvern", "dragon_far", "ice_lampling", "dragon_nest", "dragon_near", "sea_hermit", "tomb_scorpion", "ice_hunter"],
	["sea_king", "orc_drum", "sea_siren", "sea_jelly", "tomb_worm", "sea_trident", "ice_ray", "dragon_horn", "ice_lancer", "dragon_drake", "sea_crab", "orc_boar"]] # by plot, the enemies who have rules of their own
const ALL := ["night_agent"] # who can have anybody, as he steals
const WANTED := ["strike", "raise", "usurp", "ember", "hush", "shoot", "hit", "boom", "cast", "down", "over", "freed", "led astray", "sham", "deadeye", "leash", "sprout", "blackout", "backfire", "haze", "cling", "jam", "corrode", "mirage", "reveal", "oil", "ignite", "zap", "unload", "gone", "seeds", "venom", "pay", "stand"] # what has to come up in the fights
const DOES := {"ignite": "chemist", "usurp": "blight_lord", "zap": "mechanic", "seeds": "bindweed", "venom": "nightshade", "pay": "rover", "stand": "thunderer"} # whose doing it is, where it is no ability
const MORE := 8 # fights at most on top, until all of it has
const MOST := 1.5 # ms a tick may take the game with everything written back, for small armies: the scripts take several times that

var failures := 0
var opts := {"fights": "6", "seed": "1"}
var rng := RandomNumberGenerator.new()


func _initialize() -> void:
	var ears := Worker.Ears.new()
	OS.add_logger(ears)
	for a in OS.get_cmdline_user_args():
		opts[a.get_slice("=", 0)] = a.get_slice("=", 1)
	rng.seed = int(opts.seed)
	check_inner()
	expect(Native.why_not() == "", Native.why_not())
	if Native.why_not() == "":
		check_numbers()
		check_word()
		check_strangers()
		check_fair()
		check_fights(int(opts.fights))
		check_breaks()
		check_leaks()
		check_particles()
		await check_view()
		check_parts()
	expect(ears.heard == 0, "%d script errors" % ears.heard)
	print("rust check %s" % ("ok" if failures == 0 else "FAILED (%d)" % failures))
	quit(1 if failures else 0)


func expect(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", what)


## Nothing in view/ reads a field that it does not get.
func check_inner() -> void:
	var texts := ""
	var folders := ["res://view/"]
	while not folders.is_empty():
		var at: String = folders.pop_back()
		folders.append_array(Array(DirAccess.get_directories_at(at)).map(func(d: String) -> String: return at + d + "/"))
		for f in DirAccess.get_files_at(at):
			if f.ends_with(".gd"):
				texts += FileAccess.get_file_as_string(at + f)
	for of: String in INNER:
		for k: String in INNER[of]:
			var got := RegEx.create_from_string("\\.%s\\b(?!\\()|\\.(get|has)\\(\"%s\"" % [k, k]).search(texts)
			expect(got == null or INNER[of][k] != "", "the view reads %s of a %s, which the library does not pass on" % [k, of])
	for k: String in INNER_SIDE:
		expect(not k.begins_with("_") or RegEx.create_from_string("\\b(sim|m|rival|s)\\.%s\\b" % k).search(texts) == null, "the view reads %s of a side, which the library does not pass on" % k)


## Particles fly in the library as they do in the scripts (drawn they are compared by tools/paint_check.gd), and it holds to the limit.
func check_particles() -> void:
	var by := Attacks.new()
	var swarm: RefCounted = ClassDB.instantiate("RustSwarm")
	for i in 400:
		var vel := Vector2(rng.randf_range(-300, 300), rng.randf_range(-300, 300))
		expect(swarm.add(Attacks.KINDS[i % Attacks.KINDS.size()], vel * 2.0, vel, rng.randf_range(0.1, 1.5), {"g": rng.randf_range(-60, 500), "drag": rng.randf_range(0, 5), "spin": float(i % 3) * 4.0, "delay": 0.2 * (i % 2), "s": i % 4, "max": 4.0}), "%s is no particle to the library" % Attacks.KINDS[i % Attacks.KINDS.size()])
	by.parts = swarm.list()
	for i in 60:
		by._advance(0.021)
		swarm.advance(0.021)
		var theirs: Array = swarm.list()
		var off := by.parts.size() if by.parts.size() != theirs.size() else range(theirs.size()).filter(func(k: int) -> bool: return theirs[k].k != by.parts[k].k or theirs[k].p.distance_to(by.parts[k].p) > 0.01 or absf(theirs[k].t - by.parts[k].t) > 1e-9 or absf(theirs[k].rot - by.parts[k].rot) > 1e-9).size()
		expect(off == 0, "%d of %d particles are elsewhere after %d frames" % [off, theirs.size(), i + 1])
		if off > 0:
			return
	expect(by.parts.size() < 200, "particles go out")
	swarm.clear()
	swarm.limit(100)
	for i in 50:
		swarm.dust(Vector2.ZERO, 0, 9, 50.0, {})
		swarm.puffs(Vector2.ZERO, 0, 9, 50.0, i % 2 == 0, {"col": "leather"})
	expect(swarm.many() == 100, "there are %d particles where 100 may be" % swarm.many())


func check_numbers() -> void:
	var known := {}
	var all: Array = ClassDB.class_call_static("RustClash", "numbers")
	for n: Array in all:
		if not known.has(n[0]):
			known[n[0]] = (load("res://sim/%s.gd" % n[0]) as GDScript).get_script_constant_map()
		var v: Variant = known[n[0]]
		for k: String in n[1].split("."):
			v = v.get(k)
		expect(v != null and float(v) == n[2], "%s.%s is %s in the game and %s in Rust" % [n[0], n[1], v, n[2]])
	expect(all.size() > 60, "hardly any numbers")


## Other rules are noticed, and what is no rule, or read each time, is not taken for one.
func check_word() -> void:
	var bend := func(file: String, was: String, now: String) -> bool:
		var texts := Native.texts()
		expect(texts[file].contains(was), "%s has no %s any more" % [file, was])
		texts[file] = texts[file].replace(was, now)
		return Native.fits(texts)
	expect(Native.fits(Native.texts()), "the library does not fit")
	expect(not bend.call("sim/squad.gd", "b.stun -= DT", "b.stun -= DT * 2.0"), "a line of the rules may change unseen")
	expect(not bend.call("sim/mission.gd", "const FADES := [\"expose_t\", ", "const FADES := ["), "a constant that is not read may change unseen")
	expect(bend.call("sim/squad.gd", "extends", "# a word\n\nextends"), "a comment is taken for a rule")
	expect(bend.call("sim/rounds_defs.gd", "const CLEARING :=", "const CLEARING := 7.5 #"), "a number that is read each time is taken for another rule")
	var more := Native.texts()
	more["sim/new_rule.gd"] = "extends RefCounted\n"
	expect(not Native.fits(more), "a new script may come unseen")


## A town of these, or of somebody else of his shop for whom its commander cannot have. Everybody has gained something for good, or nothing.
func town(kinds: Array, who := "night_agent", level := 1, pack := "") -> Dictionary:
	var houses: Array = []
	var his := R.who(who, pack)
	var plots := range(R.plots(his))
	var pool: Array = his.pool.keys()
	for k: String in kinds:
		if not R.may_have(his, k): # not in his shop: somebody else
			k = pool[rng.randi() % pool.size()]
		if plots.is_empty():
			break
		var gained: Array = range(2).map(func(_i: int) -> int: return mini(R.most_gain(k), [0, 0, 10, 50, 100, 260][rng.randi() % 6]))
		var grown: int = gained[0]
		houses.append({"plot": plots.pop_at(rng.randi() % plots.size()), "kind": k, "makes": R.makes(k, grown), "level": level, "grown": grown, "honed": gained[1]})
	return {"v": R.VERSION, "id": "rust", "run": 0, "who": who, "pack": his.pack, "round": 1, "wins": 0, "losses": 0, "hero": false, "houses": houses}


## Whoever has one of the casters' abilities, wherever they were moved to.
func casters() -> Array:
	var out := {}
	for names: Array in Home.HOME.values():
		for name: String in names:
			out[Home.who(name)] = true
	out.erase("")
	return out.keys()


## Everybody in the pool is ported.
func check_strangers() -> void:
	for k: String in R.HOUSES:
		if R.house_of(k) != k:
			continue # nobody can buy it: it comes out of another's house
		var c := Native.clash(town([k]), town(["guard"]), 1)
		expect(Native.why_so(c) == "", "%s: %s" % [k, Native.why_so(c)])
	for who: String in R.COMMANDERS:
		var c := Native.clash(town(R.COMMANDERS[who].pool.keys().slice(0, 3), who), town(["wolf"]), 1)
		expect(Native.why_so(c) == "", "%s: %s" % [who, Native.why_so(c)])
		for pack: String in R.PACKS:
			var some := town([], who).merged({"pack": pack}, true)
			for k: String in R.who(who, pack).pool.keys().slice(-6):
				some.houses.append({"plot": some.houses.size(), "kind": k, "makes": k, "level": 1})
			c = Native.clash(some, town(["wolf", "guard"]), 1)
			expect(Native.why_so(c) == "" and c.finish() == _by_scripts(some, c.sides[1].town), "%s with %s: %s" % [who, pack, Native.why_so(c)])
	expect(Native.clash({"who": "marshal", "houses": [], "hero": false}, town(["wolf"]), 1).why != "", "half a town is fought in Rust")


func _by_scripts(a: Dictionary, b: Dictionary) -> int:
	var c := Clash.new()
	c.open(a, b, 1)
	return c.finish()


## What Rounds.fair turns down is turned down, and nothing else.
func check_fair() -> void:
	var bent := [["plot", -1], ["plot", 12], ["plot", 11], ["plot", 2.7], ["grown", 101], ["grown", 100], ["grown", -1], ["honed", 101], ["honed", 40.5], ["level", 0], ["level", 4], ["level", 3.0], ["kind", "nobody"], ["makes", "wolf"], ["plot", null], ["v", R.VERSION - 1], ["v", null], ["who", "nobody"], ["who", "duplicator"], ["id", null], ["hero", null], ["houses", null], ["pack", "beasts"], ["pack", "humans"], ["pack", ""], ["pack", "nobody"], ["pack", 5], ["", 0]]
	for b: Array in bent:
		var t := town([])
		t.houses = [{"plot": 5, "kind": "guard", "makes": "guard", "level": 1}, {"plot": 11, "kind": "bat", "makes": "bat", "level": 1}]
		var at: Dictionary = t.houses[0] if b[0] in ["plot", "level", "kind", "makes", "grown", "honed"] else t
		if b[1] == null:
			at.erase(b[0])
		elif b[0] != "":
			at[b[0]] = b[1]
		var core: RefCounted = ClassDB.instantiate("RustClash")
		var why: String = core.open(JSON.stringify(t), JSON.stringify(town(["wolf"])), 1)
		expect((why == "") == Rounds.fair(t), "%s: fair is %s, Rust says '%s'" % [b, Rounds.fair(t), why])


## So many copies on the way to the next level as there can be, and no more.
func check_parts() -> void:
	for who: String in ["stoker", "duplicator"]:
		for level in [1, 2, 3]:
			for parts in 5:
				var t := town([R.COMMANDERS[who].pool.keys()[0]], who, level)
				t.houses[0]["parts"] = parts
				var core: RefCounted = ClassDB.instantiate("RustClash")
				var why: String = core.open(JSON.stringify(t), JSON.stringify(town(["wolf"])), 1)
				expect((why == "") == Rounds.fair(t), "level %d with %d parts of %s: fair is %s, Rust says '%s'" % [level, parts, who, Rounds.fair(t), why])


func check_fights(n: int) -> void:
	var spent := 0
	var ticks := 0
	var seen := {}
	var pile: Array = []
	for f in n + MORE:
		var missing := WANTED.filter(func(what: String) -> bool: return not seen.has(what)) if n >= 6 else []
		if f >= n and missing.is_empty():
			break
		# Every house comes once before any comes twice.
		var kinds := func(who: String) -> Array:
			var out: Array = []
			for i in 5:
				var his: Array = pile.filter(func(k: String) -> bool: return R.may_have(R.COMMANDERS[who], k))
				if his.is_empty():
					his = R.HOUSES.keys().filter(func(k: String) -> bool: return R.may_have(R.COMMANDERS[who], k) and R.house_of(k) == k)
					pile.append_array(his)
				out.append(his[rng.randi() % his.size()])
				pile.erase(out[-1])
			return out
		var whos: Array = [WHO[f % WHO.size()], WHO[rng.randi() % WHO.size()]]
		var a := town(kinds.call(whos[0]), whos[0])
		var b := town(kinds.call(whos[1]), whos[1], 1 + f % 2)
		if f % 3 == 1 or f >= n: # casters, and somebody for each of their abilities
			a = town(casters() + [Home.who("blackout"), "bear", "guard", "rhino"], ALL[f % ALL.size()])
			b = town([Home.who("leash"), Home.who("mirage"), Home.who("backfire"), "bat", "ironbark", "mammoth", "cruiser", "archer"], ALL[rng.randi() % ALL.size()], 1 + f % 2)
		if f % 6 == 4: # plants that raise the dead, take lives, mark and hush
			a = town(PLANTS, "marshal", 1, "plants") # all of a pack is only for who has another by himself
			for h: Dictionary in a.houses:
				h.grown = R.FULL if R.GROWERS.has(h.kind) else 0
				h.makes = R.makes(h.kind, h.grown)
			b = town(["mammoth", "rhino", "bear", "devourer", "titan", "toad", "bear", "rhino"], "marshal", 2, "beasts")
		if f % 6 == 2:
			a = town(HUMANS, "copyvine", 1, "humans")
			b = town(["archer", "archer", "sapper", "guard", "rover", "marksman", "howitzer", "walker"], "stoker", 2, "humans")
		if f % 6 == 3: # an army of a run against zombies, whose dead get up again and whose giants step over them
			a = town(BONDS, "marshal", 1, "plants")
			b = Zombies.army(10 if f / 6 % 2 == 0 else 8, f / 12 % 2)
			if f / 6 % 3 < 2: # and those of all lands
				var all: Array = LANDS[f / 6 % 3]
				b.houses = range(12).map(func(p: int) -> Dictionary: return {"plot": p, "kind": all[p], "makes": all[p], "level": 1, "n": 1 if p > 4 else 3})
		if f % 6 == 0:
			a = town(WILD, "marshal", 1, "beasts")
		if f % 6 == 5:
			a = town(FORT, "copyvine", 1, "humans")
		if f % 6 in [1, 5]:
			b.houses.map(func(h: Dictionary) -> void: h["parts"] = h.level) # a charge on every level 2
		if f >= n: # one more for what nobody has done yet
			var who := missing.map(func(what: String) -> String: return DOES.get(what, Home.who(what))).filter(func(k: String) -> bool: return k != "")
			for i in 9:
				who.append(who[i % who.size()] if not who.is_empty() else "guard")
			a = town(who.slice(0, 9) + ["bear", "ironbark", "guard"], ALL[0])
		if opts.has("only") and f != int(opts.only):
			continue
		var game := Clash.new()
		game.open(a, b, f + 1)
		var ours := NativeClash.new()
		ours.open(a, b, f + 1)
		expect(ours.why == "", "fight %d is not in Rust: %s" % [f, ours.why])
		var fine := true
		while fine and not game.decided:
			game.step()
			var began := Time.get_ticks_usec()
			ours.step()
			spent += Time.get_ticks_usec() - began
			ticks += 1
			for s: RefCounted in game.sides:
				if not s.taken.is_empty():
					seen["led astray"] = true
				if s.units.any(func(u: Dictionary) -> bool: return u.has("sham")):
					seen.sham = true
				for e: Dictionary in s.events:
					if e.type == "cast":
						seen[e.ability] = true
			var apart := _apart(game, ours, seen)
			fine = apart == ""
			expect(fine, "fight %d, tick %d: %s" % [f, game.tick, apart])
		expect(ours.decided and ours.result == game.result and ours.print_of() == game.print_of() and ours.core.print_of() == game.print_of(), "fight %d ends otherwise" % f)
		expect(ours.sides[0].state == game.sides[0].state and ours.sides[1].kills == game.sides[1].kills, "fight %d is told otherwise" % f)
	for what: String in WANTED:
		expect(seen.has(what) or n < 6, "no %s in any fight" % what)
	print("%d fights, %d ticks, %.2f ms a tick with everything written back" % [n, ticks, spent / 1000.0 / ticks])
	expect(spent / 1000.0 / ticks < MOST, "slow: %.2f ms a tick" % (spent / 1000.0 / ticks))


## The library may break in the middle of a fight: then the scripts play the rest of it, without a word to the player.
func check_breaks() -> void:
	print("the library is made to break five times:")
	for f in 4:
		var c := NativeClash.new()
		var some := func(who: String) -> Dictionary:
			var kinds: Array = R.COMMANDERS[who].pool.keys()
			var from: int = f * 12 % (kinds.size() - 12)
			return town(kinds.slice(from, from + 12), who)
		c.open(some.call(WHO[f]), some.call(WHO[f + 1]), f)
		var at := 30 + f * 90
		while not c.over():
			if c.tick == at and c.core != null:
				c.core.spoil()
			c.step()
			c.sides[0].events.clear()
			c.sides[1].events.clear()
			if c.tick > at + 150: # that it goes on is what is looked at, not who wins
				break
		expect(c.core == null and c.why != "" and (c.tick > at + 150 or c.over()), "a broken fight ends at tick %d: %s" % [c.tick, c.why])
	# Whoever is led astray just then is let go: the scripts do not know who holds him.
	var c := NativeClash.new()
	c.open(town([Home.who("leash"), Home.who("leash"), "guard", "bear"]), town(["mammoth", "rhino", "archer", "cruiser"]), 1)
	while not c.over() and c.sides[0].taken.is_empty() and c.sides[1].taken.is_empty():
		c.step()
	var held: Array = c.sides[1].taken.duplicate()
	expect(not held.is_empty(), "nobody is led astray")
	c.core.spoil()
	for u: Dictionary in c.sides[0].units:
		u.energy = 0.0 # nobody takes them again at once
	c.step()
	expect(c.core == null and c.sides[1].taken.is_empty() and held.all(func(x: Dictionary) -> bool: return x in c.sides[1].units) and not c.sides[0].units.any(func(u: Dictionary) -> bool: return u.has("expires") and u.kind != "sporeling"), "whoever is led astray comes back when the library breaks")


## What a fight takes it gives back, also one that is left in the middle.
func check_leaks() -> void:
	var had := 0
	for f in 12:
		var c := NativeClash.new()
		c.open(town(R.HOUSES.keys().slice(0, 12)), town(R.HOUSES.keys().slice(12, 24)), f)
		for i in 60:
			c.step()
		c = null
		if f == 3:
			had = OS.get_static_memory_usage()
	var more := OS.get_static_memory_usage() - had
	expect(more < 400000, "eight fights leave %d KB behind" % (more / 1024))


## The screen of a run with the library: at every speed, paused, left in the middle, round after round, endless too, and every fight ends as
## the scripts would have it.
func check_view() -> void:
	Rich.enable(true)
	Towns.path = "user://rust_check_towns.json"
	Best.path = "user://rust_check_best.cfg"
	for p: String in [Towns.path, Best.path]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	var screen := func() -> View:
		var v := View.new()
		v.picked = "night_agent"
		root.add_child(v)
		return v
	var v: View = screen.call()
	await process_frame
	var gone: Array = [] # what a fight stands on, which nobody may keep
	for round in 5:
		for k: String in ["guard", "nurse", ["bat", "howitzer"][round % 2]]:
			var free: Array = v.run.free_plots() if not v.run.free_plots().is_empty() else range(R.plots(v.run.who))
			v.run.houses[free[rng.randi() % free.size()]] = {"kind": k, "makes": k, "level": 1 + round % 2, "parts": 1 + round % 3 * (round % 2), "paid": 3}
		v.run.endless = round > 2
		v.rebuild()
		v.admin = round % 2 == 0
		expect(v.duel.get("core") == null, "the town stands by the library")
		var stood: Array = v.m.units.map(func(u: Dictionary) -> Array: return [u.kind, u.pos, u.hp])
		v.act("r_ready")
		expect(v.duel.get("core") != null and Native.why_so(v.duel) == "", "round %d is fought by the scripts: %s" % [round, Native.why_so(v.duel)])
		expect(v.m.units.map(func(u: Dictionary) -> Array: return [u.kind, u.pos, u.hp]) == stood, "somebody jumps when the fight begins")
		gone.append_array([weakref(v.duel), weakref(v.duel.core), weakref(v.duel.sides[0])])
		var game := Clash.new()
		game.open(v.run.town(), v.foe, hash([v.run.town().id, v.foe.id]) % 1000000 + 1)
		v.speed = [1.0, 2.0, 4.0, 8.0, 4.0][round]
		for i in 4000:
			v._process(0.033)
			if i == 60:
				var at: int = v.duel.tick
				v.paused = true
				for k in 5:
					v._process(0.033)
				expect(v.duel.tick == at, "it goes on while it is paused")
				v.paused = false
			if i % 40 == 0:
				await process_frame
				expect(v.phase != "fight" or PaintCheck.unsaid(v) == "", "the library does not say of %s that it is special" % PaintCheck.unsaid(v))
			if v.phase != "fight":
				break
		while not game.over():
			game.step()
			for s: RefCounted in game.sides:
				s.events.clear()
		expect(v.phase == "result" and v.outcome == game.result and v.duel.tick == game.tick and is_equal_approx(v.duel.left(), game.left()), "round %d ends otherwise: %d at tick %d, %d at %d by the scripts" % [round, v.outcome, v.duel.tick, game.result, game.tick])
		await process_frame
		v.act("r_next")
		if v.phase == "end":
			break
	expect(v.phase == "build" and gone.size() == 15 and gone.all(func(w: WeakRef) -> bool: return w.get_ref() == null), "fights are kept: %s" % [gone.map(func(w: WeakRef) -> Variant: return w.get_ref())])
	# Left in the middle, and once more by the scripts.
	v.act("r_ready")
	for i in 60:
		v._process(0.033)
	v.queue_free()
	await process_frame
	Native.by_scripts = true
	v = screen.call()
	for i in 5: # it paints a few pictures first
		await process_frame
	v.run.houses = {5: {"kind": "guard", "makes": "guard", "level": 1, "parts": 1, "paid": 3}}
	v.act("r_ready")
	expect(v.duel.get("core") == null and Native.why_so(v.duel) == Native.ASKED, "the scripts cannot be asked for")
	v.act("fights")
	expect(not Native.by_scripts, "or not left again")
	v.queue_free()
	await process_frame


## The first thing that is not the same, or nothing.
func _apart(game: Clash, ours: Clash, seen: Dictionary) -> String:
	for i in 2:
		var g: RefCounted = game.sides[i]
		var o: RefCounted = ours.sides[i]
		# What the view asks a side about a body, which hangs on more than the body.
		for k in g.units.size() if g.units.size() == o.units.size() else 0:
			for ask: String in ["hidden", "undetected", "ustats", "haste", "fed", "amplified", "can_use", "rooted_by_mode"]:
				if g.call(ask, g.units[k]) != o.call(ask, o.units[k]):
					return "%s of unit %d of side %d is %s, %s in Rust" % [ask, k, i, g.call(ask, g.units[k]), o.call(ask, o.units[k])]
			for ask: Callable in [Knacks.rooted, Knacks.lit, Knacks.dug_in, func(s: RefCounted, u: Dictionary) -> float: return s.reach(u, s.ustats(u))]:
				if ask.call(g, g.units[k]) != ask.call(o, o.units[k]):
					return "the knacks of unit %d of side %d are otherwise" % [k, i]
	ours.core.settle()
	for i in 2:
		var g: RefCounted = game.sides[i]
		var o: RefCounted = ours.sides[i]
		if g.events != o.events:
			return "events of side %d: %s, %s in Rust" % [i, g.events, o.events]
		for e: Dictionary in g.events:
			seen[e.type] = true
		if g.shades.size() != o.shades.size():
			return "side %d has %d stand-ins, %d in Rust" % [i, g.shades.size(), o.shades.size()]
		for list: Array in [["unit", g.units, o.units], ["unit", g.taken, o.taken], ["unit", g.asleep, o.asleep], ["riser", g.rising, o.rising], ["stand-in", g.shades.values(), g.shades.keys().map(func(id: int) -> Dictionary: return o.shades.get(id, {}))], ["shot", g.shots, o.shots], ["stand-in", g.bugs, o.bugs], ["gun", g.turrets, o.turrets], ["shell", g.husks, o.husks], ["zone", g.zones, o.zones]]:
			if list[1].size() != list[2].size():
				return "side %d has %d %ss, %d in Rust: %s, %s" % [i, list[1].size(), list[0], list[2].size(), list[1].map(_brief), list[2].map(_brief)]
			for k in list[1].size():
				var bad := _other(list[0], list[1][k], list[2][k])
				if bad != "":
					return "%s %d (%s) of side %d: %s" % [list[0], k, list[1][k].get("kind"), i, bad]
		for p: Dictionary in g.get_property_list():
			if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE == 0 or p.name in INNER_SIDE or p.name in ["units", "taken", "shades", "shots", "bugs", "turrets", "husks", "zones", "asleep", "rising"]:
				continue
			var theirs: Variant = g.get(p.name)
			var mine: Variant = o.get(p.name)
			if theirs is Object:
				if theirs is RandomNumberGenerator and theirs.state != mine.state:
					return "side %d has other random numbers" % i
			elif theirs != mine:
				return "side %d: %s is %s, %s in Rust" % [i, p.name, theirs, mine]
		if g._ids.keys().any(func(id: int) -> bool: return not o.find(id).has("id")) or g._ids.size() != o._ids.size():
			return "side %d finds others: %d, %d in Rust" % [i, g._ids.size(), o._ids.size()]
		var found: Array = g.units.map(func(u: Dictionary) -> Array: return o.near(u.pos, NEAR))
		o._fill_buckets()
		for k in found.size():
			if found[k].map(ID) != o.near(g.units[k].pos, NEAR).map(ID):
				return "side %d finds others near %s" % [i, g.units[k].pos]
		g.events.clear()
		o.events.clear()
	return ""


func _brief(x: Dictionary) -> String:
	return "%s %s" % [x.get("kind"), x.get("id", "")]


## What differs between two of a sort, or nothing. Every field counts, but for those above.
func _other(of: String, theirs: Dictionary, mine: Dictionary) -> String:
	var inner: Dictionary = INNER.get(of, {})
	for k: String in theirs:
		if inner.has(k):
			continue
		if not mine.has(k):
			if UNSAID.has(k) and theirs[k] == UNSAID[k]:
				continue
			return "%s is %s, and not there in Rust" % [k, theirs[k]]
		var a: Variant = theirs[k]
		var b: Variant = mine[k]
		if k == "body":
			if a.id != b.id:
				return "it is another's"
		elif k == "cargo":
			if a.size() != b.size():
				return "%d ride in it, %d in Rust" % [a.size(), b.size()]
			for i in a.size():
				var bad := _other("unit", a[i], b[i])
				if bad != "":
					return "rider %d: %s" % [i, bad]
		elif a is Dictionary and b is Dictionary:
			var bad := _other(k, a, b)
			if bad != "":
				return "%s: %s" % [k, bad]
		elif (typeof(a) != typeof(b) or a != b) and not (k in RUNS_OUT and a <= 0.0 and b <= 0.0):
			return "%s is %s, %s in Rust" % [k, a, b]
	for k: String in mine:
		if not theirs.has(k) and not (of == "zone" and k in ZONE_MORE) and not (UNSAID.has(k) and mine[k] == UNSAID[k]):
			return "%s is %s in Rust, and not there in the game" % [k, mine[k]]
	return ""
