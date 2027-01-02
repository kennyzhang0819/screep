extends SceneTree
## The run of rounds: the shop, the plots and merging, every commander's rule, the fight, the pool, and a whole run through
## the real screens.
## godot --headless --path . -s tests/rounds_check.gd     (`-- part=run`, `rules`, `kinds`, `view`: shares to run side by side)

const Home := preload("res://tests/home.gd")
const Plants := preload("res://tests/rounds_plants.gd")
const Gains := preload("res://tests/rounds_gains.gd")
const Humans := preload("res://tests/packs/humans.gd")
const Late := preload("res://tests/packs/late.gd")
const Wild := preload("res://tests/packs/wild.gd")
const Fort := preload("res://tests/packs/fort.gd")
const Bonds := preload("res://tests/packs/bonds.gd")
const Venom := preload("res://tests/packs/venom.gd")
const Blood := preload("res://tests/packs/blood.gd")
const Ranks := preload("res://tests/packs/ranks.gd")
const Pairs := preload("res://tests/rounds_pairs.gd")
const Heroes := preload("res://tests/rounds_heroes.gd")
const Tips := preload("res://tests/rounds_tips.gd")
const Picks := preload("res://tests/rounds_picks.gd")
const Idle := preload("res://tests/rounds_idle.gd")
const D := preload("res://sim/squad_defs.gd")
const R := preload("res://sim/rounds_defs.gd")
const Rounds := preload("res://sim/rounds.gd")
const Bot := preload("res://sim/rounds_bot.gd")
const Clash := preload("res://sim/clash.gd")
const Native := preload("res://native/native.gd")
const Fights := preload("res://tests/fights.gd")
const Saves := preload("res://view/saves.gd")
const Towns := preload("res://view/towns.gd")
const Arena := preload("res://view/arena.gd")
const Ambience := preload("res://view/ambience.gd")
const TILE_ART := 16.0 # art pixels to a tile
const Brief := preload("res://view/rounds_brief.gd")
const View := preload("res://view/rounds_view.gd")
const Rich := preload("res://view/rich.gd")
const Settings := preload("res://view/settings.gd")
const Best := preload("res://view/best.gd")
const Words := preload("res://view/words.gd")
const Texts := preload("res://view/texts.gd")
const Ui := preload("res://view/ui.gd")
const Sprites := preload("res://view/sprites.gd")
const Hud := preload("res://view/mission_hud.gd")

var failures := 0


## Godot goes on after a script error, so without this a crash while drawing would pass.
class Ears extends Logger:
	var heard := 0

	func _log_error(_function: String, _file: String, _line: int, _code: String, _rationale: String, _notify: bool, type: int, _traces: Array[ScriptBacktrace]) -> void:
		heard += int(type == ERROR_TYPE_SCRIPT)


func _initialize() -> void:
	var ears := Ears.new()
	OS.add_logger(ears)
	var part := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("part="):
			part = a.trim_prefix("part=")
	Rich.enable(true)
	Towns.path = "user://rounds_check_%s.json" % part
	Best.path = "user://rounds_check_best_%s.cfg" % part
	for p: String in [Towns.path, Best.path]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	if part in ["", "run"]:
		check_data()
		check_texts()
		check_shop()
		check_packs()
		Plants.run(self)
		Gains.run(self)
		check_plots()
		check_score()
		check_pool()
		Pairs.run(self)
		Heroes.run(self)
		Idle.check(self)
	if part in ["", "rules"]:
		Tips.all(self)
		check_saves()
		check_worth() # these two before anything is dealt out anew: the fast copy plays the units as they are in the packs
		check_order()
		Home.deal()
		check_same()
		check_shop_rules()
		check_limit()
		Plants.rules(self)
		check_scent()
		check_sleepers()
		check_eggs()
		check_scraps()
		check_meals()
		check_wasps()
		check_fight_rules()
		check_formation()
		check_ends()
		check_march()
		check_step()
		check_storms()
		check_spells()
		check_block()
		check_eyes()
		check_stealth()
		check_auras()
		check_even()
		check_surround()
		check_targets()
		check_carrier()
		check_dealt()
		check_three()
		check_same_target()
		check_leash()
		check_shut_off()
		check_mirages()
		check_drinks()
		check_pack()
		Humans.run(self)
		Late.run(self)
		Pairs.rules(self)
		Home.back()
		Wild.run(self)
		Fort.run(self)
		Bonds.run(self)
		Venom.run(self)
		Blood.run(self)
		Ranks.run(self)
	if part in ["", "kinds"]:
		check_kinds()
	if part in ["", "view"]:
		check_faces()
		await check_view()
		await Plants.view(self)
		await Gains.view(self)
		await check_quick()
		await Picks.of_mode(self, "versus", true)
		await check_keys()
		await check_pause()
		await check_land()
		await check_ambience()
		await check_slider()
	expect(ears.heard == 0, "%d script errors" % ears.heard)
	if part in ["", "view"] and Native.why_not() != "":
		print("note: the scripts play the fights: ", Native.why_not()) # slower, but no failure: not everybody has Rust
	print("rounds check %s" % ("ok" if failures == 0 else "FAILED (%d)" % failures))
	quit(1 if failures else 0)


func expect(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", what)


func a_run(who := "marshal", copper := 500, pack := "") -> Rounds:
	var r := Rounds.new()
	r.start(who, 5, pack)
	r.copper = copper
	return r


## Puts one of `kind` in the first slot and buys it, onto the plot that suits it if none is named.
func get_one(r: Rounds, kind: String, plot := -1) -> bool:
	r.shop[0] = {"kind": kind, "price": R.PRICE}
	return r.buy(0, plot if plot >= 0 else r.suits(kind))


const SAMPLE := "grease_monk" # whose rule is about money alone, for a town of which only the pack matters


## A town of a hero, or of anybody with all of a pack.
func a_town(who: String, list: Array, hero := false) -> Dictionary:
	if R.PACKS.has(who):
		return a_town(SAMPLE, list, hero).merged({"pack": who})
	var houses: Array = []
	for h: Array in list:
		expect(not houses.any(func(o: Dictionary) -> bool: return o.plot == h[0]) and h[0] < R.COLS * R.ROWS, "a test puts every house on a plot of its own: %s" % [list])
		houses.append({"plot": h[0], "kind": h[1] if R.HOUSES.has(h[1]) else D.base_of(h[1]), "makes": h[1], "level": h[2] if h.size() > 2 else 1})
		if D.spells(D.stats(h[1])).any(func(a: Dictionary) -> bool: return a.has("rank")):
			houses[-1].grown = R.RANK * R.RANKS # or a Marksman has no abilities
	return {"v": R.VERSION, "id": who, "run": 1, "who": who, "round": 1, "wins": 0, "losses": 0, "tier": 1, "hero": hero, "houses": houses}


func a_clash(a: Dictionary, b: Dictionary, seconds: float) -> Clash:
	var c := Clash.new()
	c.open(a, b, 3)
	for i in int(seconds * D.TICK_HZ):
		c.step()
	return c


## Brings back the commanders with a hero, whose rules are kept working.
func unshelve() -> void:
	R.COMMANDERS.merge(R.commanders("res://data/rounds/shelved.json"))


## What was saved under the game's old name comes along once, and the old folder keeps it.
func check_saves() -> void:
	var home := ProjectSettings.globalize_path("user://saves_check_%d" % OS.get_process_id())
	var old := home.path_join("old")
	var new := home.path_join("new")
	for at: String in [old, new, new.path_join("logs")]:
		DirAccess.make_dir_recursive_absolute(at)
	var put := func(at: String, what: String) -> void: FileAccess.open(at, FileAccess.WRITE).store_string(what)
	var files := func(at: String) -> Array: return Array(DirAccess.get_files_at(at))
	Saves.take_over(old, new)
	expect(files.call(new).is_empty(), "nobody who is new has anything to take over")
	for f: String in Saves.FILES:
		put.call(old.path_join(f), "old " + f)
	put.call(old.path_join("rounds_check_last.cfg"), "a test's")
	Saves.take_over(old, new)
	expect(files.call(new).size() == 4 and Saves.FILES.all(func(f: String) -> bool: return FileAccess.get_file_as_string(new.path_join(f)) == "old " + f), "settings, towns, best and last pick come along from the old folder")
	expect(files.call(old).size() == 5, "which keeps them")
	put.call(new.path_join("towns.json"), "new")
	DirAccess.remove_absolute(new.path_join("best.cfg"))
	Saves.take_over(old, new)
	expect(FileAccess.get_file_as_string(new.path_join("towns.json")) == "new" and not FileAccess.file_exists(new.path_join("best.cfg")), "but only once")
	for at: String in [old, new]:
		for f: String in files.call(at):
			DirAccess.remove_absolute(at.path_join(f))
	for at: String in [new.path_join("logs"), new, old, home]:
		DirAccess.remove_absolute(at)


# --- the run ---

## All that is read of a unit is in data/rounds/texts.json, and nothing else is there.
func check_texts() -> void:
	var units: Dictionary = Texts.ALL.units
	var wanted: Array = R.HOUSES.keys()
	for k: String in R.HOUSES:
		var s := D.stats(k)
		for part: String in ["spawn", "sow", "lays", "breeds"]:
			if s.get("passive", {}).get(part, {}).has("kind"):
				wanted.append(s.passive[part].kind)
				wanted.append_array(D.stats(s.passive[part].kind).get("passive", {}).get("egg", {}).get("of", {}).keys())
		for a: Dictionary in D.spells(s):
			if a.has("sows"):
				wanted.append(a.sows)
			if a.name == "changeling":
				wanted.append("changeling")
	expect(wanted.all(func(k: String) -> bool: return not Texts._its(k).is_empty()), "everybody one can buy or who comes out of him has his texts: %s" % [wanted.filter(func(k: String) -> bool: return Texts._its(k).is_empty())])
	for k: String in units:
		expect(k in wanted, "%s has texts, and is a unit of the game" % k)
		if not D.UNITS.has(k):
			continue
		var t: Dictionary = units[k]
		var spells: Array = D.stats(k).get("abilities", []).map(func(a: Dictionary) -> String: return a.name)
		var squares: Array = spells + (["Trait"] if not spells.is_empty() else ["Ability"]) + Texts.ALL.shared.keys()
		expect(t.keys().all(func(x: String) -> bool: return x in ["says", "tips", "without"]) and t.get("tips", {}).keys().all(squares.has) and t.get("tips", {}).has_all(spells), "%s has a text for each of its squares and no other: %s" % [k, t.get("tips", {}).keys()])
		expect(t.get("without", {}).keys().all(func(x: String) -> bool: return x in ["says", "tips"]) and t.get("without", {}).get("tips", {}).keys().all(func(x: String) -> bool: return t.get("tips", {}).has(x)), "%s has the same squares without what its pack gives it" % k)
		expect(D.UNITS[k].has("from") or not D.UNITS[k].has("desc"), "%s is told in that one place, not in its pack too" % k)
		for who: Dictionary in [{}] + R.PACKS.keys().map(func(p: String) -> Dictionary: return R.who("marshal", p)):
			var said: Array = [View.says_of(who, k)]
			for square: String in ["Ability", "Trait"]:
				if Texts.tip(who, k, square) != "":
					said.append(Words.tip(Texts.tip(who, k, square), k))
			for a: Dictionary in D.spells(D.stats(k)) if not spells.is_empty() else []:
				said.append(Words.ability(a, k))
			var entry := R.entry(who, R.house_of(k))
			for x: Array in [["grows", "Grows"], ["feeds", "Eats"], ["trains", "Trains"], ["joins", "Joins"], ["drills", "Drills"], ["learns", "Learns"]]:
				if entry.has(x[0]):
					said.append(Words.fill(Texts.shared(k, x[1]), View._gains(entry, R.house_of(k))))
			expect(said.all(func(x: String) -> bool: return x != "" and not "{" in x and not "}" in x), "%s has all its texts and numbers: %s" % [k, said])


func check_data() -> void:
	for k: String in R.HOUSES:
		expect(D.UNITS.has(k) and R.tier_of({}, k) in range(1, R.TIERS + 1) and R.HOUSES[k].units > 0 and R.HOUSES[k].might > 0.0 and Rich.has(R.HOUSES[k].house), "%s has a tier, units and a house that is drawn" % k)
	# Whoever fights in StarCraft II's ladder game has his like in the shop (docs/units/parity.md).
	for k: String in ["archer", "sapper", "raider", "marksman", "buggy", "flamer", "snapmine", "howitzer", "rover", "thunderer", "skyhawk", "ambulance", "bomber", "hacker", "chopper", "cruiser",
			"wolf", "puffer", "snapper", "toad", "quillback", "croc", "nurse", "sporecap", "nest", "rhino", "bat", "blightwing", "moth", "mosquito", "gazer",
			"thornblade", "bramble", "bulb", "glaive_fern", "sporecaller", "nightthorn", "ironbark", "sun_reed", "burstpod", "elder_bloom", "watchpod", "seed_gate", "kite_bloom", "dew_lens", "snapvine", "storm_lotus", "pollen_mother", "canopy_ark"]:
		expect(R.HOUSES.has(k), "%s can be bought" % k)
	var bends := {}
	for id: String in R.COMMANDERS:
		var c: Dictionary = R.COMMANDERS[id]
		bends[c.bends] = true
		expect(Rich.has(c.face), "%s has a face" % id)
	expect(Arena.ALL.all(func(n: String) -> bool: return Rich._load("maps/arena_%s.png" % n) != null) and range(1, Arena.ALL.size() + 1).map(Arena.of_round) == Arena.ALL, "the arenas are painted, and come in turn")
	var ground: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/missions/maps/arena.json"))
	expect(is_equal_approx(R.EDGE + R.COLS * R.PLOT + 4.0, ground.size[0] / 2.0) and is_equal_approx(R.MIDDLE * 2.0, ground.size[1]) and R.MIDDLE - R.ROWS / 2.0 * R.PLOT >= 5.0, "eight tiles of ground are between the armies, and five or more above and below them")
	expect(is_equal_approx((R.plot_at(0)[1] + R.plot_at(R.ROWS - 1)[1]) / 2.0, R.MIDDLE) and R.DUG < R.EDGE, "the rows lie round the middle, and who digs comes up behind the last plots")
	expect(R.HOUSES.keys().all(func(k: String) -> bool: return View.TIERS.has(R.tier_of({}, k))), "every tier has a colour")
	for k: String in R.HOUSES:
		var more: Dictionary = D.stats(k).get("bonus", D.stats(k).get("passive", {}).get("death", {}).get("bonus", {}))
		for said: String in [Texts._its(k).says, Texts.says({}, k)]:
			expect(not range(10).any(func(n: int) -> bool: return str(n) in said) and not "house" in said, "%s is told without numbers: %s" % [k, said])
			for w: String in Words.WEIGHTS:
				expect(("Extra damage vs %s." % Words.WEIGHTS[w] in said) == (float(more.get(w, 0.0)) > 0.0), "%s says right what it is good against: %s" % [k, said])
	Words.power = 0.5
	expect("20 damage within 1.6 tiles" in Words.about("puffer"), "a card tells the damage of a weaker unit (%s)" % Words.about("puffer"))
	Words.power = 1.0
	expect(bends.size() == 7, "the commanders bend seven parts of the game")
	expect(not R.COMMANDERS.values().any(func(c: Dictionary) -> bool: return c.has("hero")), "nobody who can be picked has a hero")
	expect(R.column_of(R.COMMANDERS.marshal, "guard") == 2 and R.column_of(R.COMMANDERS.marshal, "archer") == 1 and R.column_of(R.COMMANDERS.marshal, "medic") == 1 and R.column_of(R.COMMANDERS.marshal, "sapper") == 0, "walls are proposed for the front and long guns for the back")
	var few := {"plots": 8, "pool": R.SHARED} # nobody has fewer plots now, but one may
	expect(R.column_of(few, "guard") == 1 and R.column_of(few, "medic") == 0 and R.column_of(few, "sapper") == 0, "of however many columns")


func check_shop() -> void:
	var r := a_run("marshal", 0)
	r.copper = R.INCOME
	expect(r.shop.size() == R.SHOP and r.shop.all(func(s: Dictionary) -> bool: return R.tier_of(r.who, s.kind) == 1), "the first shop has houses of the first tier only")
	var price: int = r.shop[0].price
	expect(price == R.PRICE and not r.buy(0, -1) and r.copper == R.INCOME, "nothing is bought without a plot to put it on")
	expect(r.buy(0, 5) and r.copper == R.INCOME - price and r.houses.size() == 1 and r.shop[0].is_empty(), "a house costs its price and leaves its slot")
	expect(not r.buy(0, 6), "an empty slot sells nothing")
	r.copper = 0
	expect(not r.buy(1, 6) and not r.reroll(), "nothing without copper")
	r.settle(0, {})
	expect(r.tier == 1 and r.grown == R.TIER_ROUND, "a round brings the next tier nearer")
	expect(R.TIER_OPENS.size() == R.TIERS - 1, "every tier but the first has a round")
	while r.round < R.TIER_OPENS[0]:
		expect(r.tier == 1, "not before its round")
		r.settle(0, {})
	expect(r.tier == 2 and r.grown == 0, "in which it opens")
	var seen := {}
	for i in 40:
		r.copper = 10
		r.reroll()
		for s: Dictionary in r.shop:
			seen[R.tier_of(r.who, s.kind)] = true
	expect(seen.has(2) and not seen.has(3), "then its houses turn up, and no higher ones")
	expect(r.shop.all(func(s: Dictionary) -> bool: return s.price == R.PRICE), "at the same price")
	# Scouts.
	for n: Array in [[0, 12], [4, 11], [8, 10]]:
		r = a_run()
		var rounds := 1
		while r.tier < R.TIERS:
			for i in 2:
				if r.scouts < n[0]:
					get_one(r, ["watchpod", "gazer"][i], i)
					r.sell(i)
			r.settle(0, {})
			rounds += 1
		expect(rounds == n[1], "with %d scouts the last tier comes in round %d (%d)" % [n[0], n[1], rounds])
	r = a_run()
	for i in r.step() / R.TIER_SCOUT:
		get_one(r, "watchpod", i)
	expect(r.tier == 2 and r.grown == 0 and r.reroll(), "enough of them open the next tier at once")
	for i in 40:
		get_one(r, "watchpod", 0 if r.houses.has(0) and r.merges("watchpod", 1, 0) else r.suits("watchpod"))
		r.houses.clear()
	expect(r.tier == R.TIERS and r.grown == 0, "but none past the last")
	# Freezing.
	r = a_run()
	r.shop[2] = {"kind": "cruiser", "price": R.PRICE} # of a tier that cannot turn up by itself
	expect(r.freeze(2) and r.frozen(2), "a slot is frozen")
	r.reroll()
	expect(r.shop[2].kind == "cruiser" and r.shop.size() == R.SHOP, "and is still there after a reroll")
	var had := r.copper
	r.settle(0, {})
	expect(r.shop[2].kind == "cruiser" and r.frozen(2) and had > R.INCOME and r.copper == R.INCOME, "and in the next round, which brings as much copper as any, whatever was left")
	expect(r.freeze(2) and not r.frozen(2) and r.reroll() and r.shop[2].kind != "cruiser", "until it is unfrozen")
	r.freeze(1)
	expect(r.buy(1, 0) and not r.frozen(1) and not r.freeze(1) and r.reroll() and not r.shop[1].is_empty(), "or bought, and an empty slot cannot be frozen")


## A commander with a pack shops, wins and steals out of it, and nobody else sees what is only in there.
func check_packs() -> void:
	expect(R.SHARED.size() == 55 and range(1, R.TIERS + 1).all(func(t: int) -> bool: return R.SHARED.values().count(t) == 11), "the shared shop is the one it was")
	for id: String in R.PACKS:
		var p: Dictionary = R.PACKS[id]
		expect(p.pool.keys().all(func(k: String) -> bool: return R.HOUSES.has(k)) and range(1, R.TIERS + 1).all(func(t: int) -> bool: return p.pool.values().count(t) >= 4), "%s has units in every tier" % id)
		expect(p.has_all(["name", "icon"]) and Sprites.pixel(p.icon) != null, "%s has a name and a picture" % id)
		expect(p.pool.keys().any(func(k: String) -> bool: return p.pool[k] == 1 and R.HOUSES[k].get("scout", false)), "%s has a scout in the first tier" % id)
	for who: String in R.COMMANDERS:
		var c: Dictionary = R.COMMANDERS[who]
		var r := a_run(who, 0)
		var seen := {}
		for n in 12:
			for i in 6:
				r.copper = 50
				r.reroll()
				for s: Dictionary in r.shop:
					seen[s.kind] = true
					expect(c.pool.get(s.kind, 99) <= r.tier, "%s is offered nobody of another shop or a tier to come (%s)" % [who, s.kind])
			r.settle(0, {})
		expect(seen.keys().all(func(k: String) -> bool: return c.pool.has(k)) and seen.size() > c.pool.size() / 2 and (c.pool == R.SHARED) != c.has("pack"), "%s shops in his pack, or else in the shared shop" % who)
	# What a new level offers comes out of the same shop. What is stolen does not (tests/packs/humans.gd).
	var strangers: Array = R.PACKS.beasts.pool.keys().filter(func(k: String) -> bool: return not R.SHARED.has(k))
	var given := a_run("marshal", 500, "beasts")
	given.tier = 3
	for i in R.COLS * R.ROWS:
		for n in 3:
			get_one(given, "snapper", i)
	expect(given.gifts.size() == R.COLS * R.ROWS and given.gifts.all(func(g: Dictionary) -> bool: return R.PACKS.beasts.pool.get(g.kind, 0) == given.tier + R.GIFT), "what a new level offers is of the pack he plays, and of its tiers")
	expect(not Rounds.fair(a_town("marshal", [[1, strangers[0]]])) and not Rounds.fair(a_town("beasts", [[1, "guard"]])) and Rounds.fair(a_town("beasts", [[1, strangers[0]]])), "a town has only units of its commander's shop")
	for i in 30:
		var t := Bot.town_of(1 + i % 3, i)
		expect(Rounds.fair(t) and could_be(t), "a scripted player of %s builds from his own shop" % t.who)
		expect(t.houses.any(func(h: Dictionary) -> bool: return Clash.ClashSide.hurts(h.kind)), "no scripted town is without a weapon (%s)" % [t.houses])


## Past the limit a town sends fewer and stronger ones, worth the same, whatever they are.
func check_limit() -> void:
	expect(R.muster([4, 50, 10]) == [4, 50, 10], "nothing changes up to the limit")
	expect(R.muster([4, 300, 10]) == [4, R.LIMIT - 14, 10], "past it the biggest house shrinks first")
	for wants: Array in [[300, 300, 7], [1, 1, 400], range(1, 10).map(func(i: int) -> int: return i * 12), range(9).map(func(_i: int) -> int: return 80)]:
		var got := R.muster(wants)
		expect(got.reduce(func(a: int, b: int) -> int: return a + b, 0) == R.LIMIT and range(wants.size()).all(func(i: int) -> bool: return got[i] >= 1 and got[i] <= wants[i]), "it is used up, and everybody sends somebody (%s)" % [got])
	var list: Array = range(R.COLS * R.ROWS).map(func(i: int) -> Array: return [i, ["wolf", "puffer", "rhino", "nurse"][i % 4], 1 + i % 3])
	var c := a_clash(a_town("brood_matron", list), a_town("marshal", [[1, "guard"]]), 0.0)
	var s: RefCounted = c.sides[0]
	expect(s.units.size() + s.husks.size() == R.LIMIT, "a town of too many sends just as many as may be, her second wave too (%d)" % s.units.size())
	for h: Dictionary in s.town.houses:
		var there: Array = s.units.filter(func(u: Dictionary) -> bool: return u.plot == h.plot)
		var one: float = R.even(D.stats(h.kind).hp * R.power(h.kind, h.level))
		var all: float = there.reduce(func(sum: float, u: Dictionary) -> float: return sum + u.max_hp, 0.0)
		var want: int = s._wants(h)[0][1]
		var late: Array = s.husks.filter(func(x: Dictionary) -> bool: return maxf(absf(x.pos.x - R.plot_at(h.plot)[0]), absf(x.pos.y - R.plot_at(h.plot)[1])) < R.PLOT / 2.0)
		all *= 1.0 + float(late.size()) / there.size() # her second wave is as strong
		expect(absf(all / (one * want) - 1.0) < 0.06 and there.all(func(u: Dictionary) -> bool: return fmod(u.max_hp, R.EVEN) == 0.0), "%s have the health of all of them, in fives (%s of %s)" % [h.kind, all, one * want])
		expect(is_equal_approx(there[0].get("bulk", 1.0) * (there.size() + late.size()), want), "and their damage")
	expect(s.began == s.units.size() and s.lost == 0, "who was never sent is not missed")


## Kills so many of a side's units, those of `kind` if one is named, and lets a tick or two pass.
func fell(c: Clash, s: RefCounted, n: int, kind := "") -> void:
	for u: Dictionary in s.units.filter(func(x: Dictionary) -> bool: return not x.has("expires") and (kind == "" or x.kind == kind)).slice(0, n):
		s._hurt_squad(u, INF)
	for i in 2:
		c.step()


## Nobody can hurt anybody for a while, so that a test says who dies.
func calm(c: Clash) -> void:
	for s: RefCounted in c.sides:
		for u: Dictionary in s.units + s.asleep:
			u.hp = 1e6
			u.max_hp = 1e6


func of_kind(s: RefCounted, kind: String) -> Dictionary:
	return s.units.filter(func(u: Dictionary) -> bool: return u.kind == kind).front()


## Blood Scent: a step for every tenth of the army that is gone, for those it is for and only in a pack that has it.
func check_scent() -> void:
	var rule: Dictionary = R.PACKS.beasts.scent
	var foe := a_town("marshal", [[8, "watchpod"]])
	var list := [[8, "wolf"], [7, "wolf"], [4, "rhino"], [5, "devourer"], [1, "bat"], [2, "nurse"]]
	var c := a_clash(a_town("beasts", list), foe, 0.1)
	var s: RefCounted = c.sides[0]
	calm(c)
	var n: int = s.began
	expect(n == s.units.size() and s.scent == 0 and of_kind(s, "rhino").aura_rate == 0.0, "nothing to smell while all are there")
	for i in 6:
		fell(c, s, ceili(n * (i + 1) / 10.0) - s.lost, "wolf")
		var want := mini(s.lost * 10 / n, roundi(rule.most / rule.rate))
		expect(s.scent == want and is_equal_approx(of_kind(s, "rhino").aura_rate, want * rule.rate) and is_equal_approx(of_kind(s, "devourer").aura_rate, want * rule.rate), "step %d for %d of %d gone (%s)" % [want, s.lost, n, of_kind(s, "rhino").aura_rate])
		expect(of_kind(s, "bat").aura_rate == 0.0 and of_kind(s, "nurse").aura_rate == 0.0, "only for some")
	expect(is_equal_approx(s.scented(), rule.most), "and no more than the most (%s)" % s.scented())
	# With an aura it adds up, it does not multiply.
	c = a_clash(a_town("beasts", [[8, "wolf"], [7, "wolf"], [4, "bat"], [1, "nest"]]), foe, 0.1)
	s = c.sides[0]
	calm(c)
	fell(c, s, ceili(s.began * 0.3), "wolf")
	expect(is_equal_approx(of_kind(s, "wolf").aura_rate, D.stats("nest").passive.aura.rate + s.scented()) and s.scented() > 0.2, "it adds to a Brood Nest's")
	# The same rhino for a commander with no pack.
	c = a_clash(a_town("marshal", [[8, "wolf"], [7, "wolf"], [4, "rhino"]]), foe, 0.1)
	calm(c)
	fell(c, c.sides[0], 12, "wolf")
	expect(c.sides[0].scent == 0 and of_kind(c.sides[0], "rhino").aura_rate == 0.0, "out of the shared shop nobody has it")
	# Young, mirages and whoever is led astray.
	c = a_clash(a_town("beasts", [[8, "wolf"], [4, "bear"]]), foe, 0.1)
	s = c.sides[0]
	calm(c)
	n = s.began
	for i in 30:
		var y: Dictionary = s._add_unit("wolf", Vector2(6, 6))
		y.expires = 0.2
		if i % 2 == 0:
			y.form = D.sham("wolf")
			y.sham = 2.0
	c.step()
	expect(s.began == n and s.lost == 0, "whoever comes only for a while is not one of the army")
	for i in 12:
		c.step()
	expect(s.units.size() == n and s.lost == 0 and s.scent == 0, "and is not missed when it goes")
	var gone: Array = s.units.filter(func(u: Dictionary) -> bool: return u.kind == "wolf").slice(0, 5)
	for u: Dictionary in gone:
		s.units = s.units.filter(func(x: Dictionary) -> bool: return x.id != u.id)
		s._ids.erase(u.id)
		s.taken.append(u)
	c.step()
	expect(s.lost == 0 and s.scent == 0, "who is led astray is not gone")
	# Whoever gets up again is not either.
	c = a_clash(a_town("stoker", [[8, "bear"], [7, "bear"], [4, "bat"]]), foe, 0.1)
	s = c.sides[0]
	calm(c)
	fell(c, s, 4, "bear")
	var most: int = s.scent
	for i in int(R.COMMANDERS.stoker.husks.time * D.TICK_HZ) + 3:
		c.step()
	expect(most >= 3 and s.lost == 0 and s.scent == 0, "the Stoker's dead take it back when they get up (%d, %d)" % [most, s.scent])


## A Titan lies under the land until half of the army is gone, then comes up behind the enemy.
func check_sleepers() -> void:
	var w: Dictionary = D.stats("titan").passive.wakes
	var foe := a_town("marshal", [[8, "guard"], [7, "guard"], [4, "archer"], [0, "medic"]])
	var c := a_clash(a_town("beasts", [[8, "wolf"], [7, "wolf"], [2, "titan"], [1, "titan"]]), foe, 0.0)
	var s: RefCounted = c.sides[0]
	expect(s.units.size() == s.began and s.asleep.is_empty(), "while one builds he stands on his plot")
	c.step()
	calm(c)
	var him: Dictionary = s.asleep[0]
	expect(s.asleep.size() == 2 and not s.units.any(func(u: Dictionary) -> bool: return u.kind == "titan") and s.find(him.id).is_empty() and not c.sides[1].shades.has(him.id), "then he sleeps, and nobody finds him")
	expect(c.sides[1].near(him.pos, 3.0).is_empty() and s.stands() and s._all().has(him), "but he is one of those who are left")
	var hp: float = him.hp
	for i in 60:
		c.step()
	expect(him.hp == hp and s.asleep.size() == 2, "nothing happens to him")
	var half := ceili(s.began * w.at)
	fell(c, s, half - 1 - s.lost, "wolf")
	expect(s.rising.is_empty() and s.lost == half - 1, "one short of half he sleeps on")
	fell(c, s, 1, "wolf")
	expect(s.rising.size() == 1 and s.asleep.size() == 1 and s.woken == 1, "at half of the army he stirs, and the second does not")
	var at: Vector2 = s.rising[0].pos
	var last: float = c.sides[1].units.map(func(u: Dictionary) -> float: return u.pos.x).max()
	expect(at.x > last and s._open_cell(Vector2i(at.floor())), "behind the last of the enemy (%s, %.1f)" % [at, last])
	for i in int(R.RISE * D.TICK_HZ) + 2:
		c.step()
	expect(s.rising.is_empty() and s.units.has(him) and c.sides[1].shades.has(him.id) and him.pos.distance_to(at) < 1.5, "after a moment he is there, and can be fought")
	fell(c, s, ceili(s.began * (w.at + w.later)) - s.lost, "wolf")
	expect(s.woken == 2, "the next one comes a tenth of the army later")
	# Everybody else falls at once.
	c = a_clash(a_town("beasts", [[8, "wolf"], [2, "titan"], [1, "titan"], [3, "nurse"]]), foe, 0.1)
	s = c.sides[0]
	for u: Dictionary in s.units:
		s._hurt_squad(u, INF)
	c.step()
	c.step()
	expect(not c.over() and not s.routed() and s.rising.size() == 2, "with nobody left he does not lose the fight, he comes, and all of them")
	c.finish()
	expect(s.woken == 2, "they were there")
	# Nobody left who can fight.
	c = a_clash(a_town("beasts", [[8, "wolf"], [2, "titan"], [1, "nurse", 3]]), foe, 0.1)
	s = c.sides[0]
	fell(c, s, 10, "wolf")
	expect(s.woken == 1, "healers alone do not let him sleep")
	# Alone from the start, and against one of his own.
	c = a_clash(a_town("beasts", [[2, "titan"]]), a_town("beasts", [[2, "titan"]]), 0.1)
	expect(c.sides.all(func(x: RefCounted) -> bool: return x.woken == 1), "a town of nobody else has him at once")
	c.finish()
	expect(c.left() > 1.0, "and two of them do find each other")
	# If neither side can hurt the other, he comes up before anybody counts.
	c = a_clash(a_town("beasts", [[8, "titan"], [2, "eagle"]]), a_town("beasts", [[8, "moth"]]), 0.9)
	expect(c.sides[0].woken == 0 and not c.sides[0].can_harm(c.sides[1]) and not c.sides[1].can_harm(c.sides[0]), "flyers that only hit the ground cannot hurt each other")
	for i in 10:
		c.step()
	expect(c.sides[0].woken == 1 and not c.over(), "a stalemate wakes him")
	# When the time is up he counts with the health he has.
	c = a_clash(a_town("beasts", [[8, "wolf"], [2, "titan"]]), foe, 0.1)
	s = c.sides[0]
	var share: float = s.army_share()
	expect(is_equal_approx(share, 1.0) and s.asleep.size() == 1, "asleep he counts for the clock (%s)" % share)
	expect(s.pace > D.stats("titan").speed or s.pace == s.ustats(s.units[0]).speed, "nobody marches at a sleeper's pace")


## Eggs open into beasts of the tiers the town has reached.
func check_eggs() -> void:
	var foe := a_town("marshal", [[8, "watchpod"]])
	var time: float = D.stats("brood_egg").passive.egg.time
	var seen := {}
	for tier in [1, 3, 5]:
		for i in 12:
			var t := a_town("beasts", [[8, "brood_egg", 1 + i % 2], [7, "wolf"]])
			t.tier = tier
			var c := Clash.new()
			c.open(t, foe, 100 * tier + i)
			var s: RefCounted = c.sides[0]
			var eggs: int = s.units.size() - R.units("wolf", 1)
			for u: Dictionary in c.sides[1].units: # or it is over before they hatch
				u.hp = 1e6
			for k in int(time * D.TICK_HZ) - 5:
				c.step()
			expect(s.units.filter(func(u: Dictionary) -> bool: return u.kind == "brood_egg").size() == eggs, "an egg lies still at first")
			for k in 10:
				c.step()
			var born: Array = s.units.filter(func(u: Dictionary) -> bool: return u.get("plot", -1) == 8 and not u.has("expires"))
			expect(not born.is_empty() and born.all(func(u: Dictionary) -> bool: return R.PACKS.beasts.pool[u.kind] <= tier and u.rank == 1 + i % 2 and not u.kind in ["brood_egg", "titan", "gazer"]), "then beasts of no more than tier %d come out (%s)" % [tier, born.map(func(u: Dictionary) -> String: return u.kind)])
			expect(s.lost == 0 and s.began == s.units.filter(func(u: Dictionary) -> bool: return not u.has("expires")).size(), "who are of the army as anybody")
			for u: Dictionary in born:
				seen[u.kind] = R.PACKS.beasts.pool[u.kind]
	expect(seen.size() > 10 and 5 in seen.values(), "all sorts of them (%s)" % [seen.keys()])
	unshelve()
	var hidden := a_clash(a_town("mole", [[1, "brood_egg"]]), a_town("marshal", [[1, "medic"]]), time + 0.5)
	var dug: Array = hidden.sides[0].units.filter(func(u: Dictionary) -> bool: return u.get("plot", -1) == 1)
	expect(not dug.is_empty() and dug.all(func(u: Dictionary) -> bool: return is_equal_approx(u.boon.dmg, R.COMMANDERS.mole.digs)), "what the egg was given they have too")


## A Flesh Tailor sews her own dead onto the toughest unit there is, and not those of the enemy or the young.
func check_scraps() -> void:
	var a: Dictionary = D.spell(D.stats("flesh_tailor"), "sew")
	var p: Dictionary = D.stats("flesh_tailor").passive.scraps
	var c := a_clash(a_town("beasts", [[8, "wolf"], [7, "bear"], [6, "bear"], [4, "flesh_tailor"]]), a_town("marshal", [[0, "watchpod"], [1, "conscript"]]), 0.1)
	var s: RefCounted = c.sides[0]
	calm(c)
	for u: Dictionary in s.units:
		u.pos = Vector2(14, 9) + Vector2.from_angle(u.id) * 1.5
	var her := of_kind(s, "flesh_tailor")
	for u: Dictionary in c.sides[1].units.filter(func(x: Dictionary) -> bool: return x.kind == "conscript"):
		u.pos = her.pos
		c.sides[1]._hurt_squad(u, INF)
	var y: Dictionary = s._add_unit("bear", her.pos)
	y.expires = 0.01
	c.step()
	expect(her.get("scraps", 0) == 0, "she takes nothing from the enemy, nor from who was there for a while")
	var bears: Array = s.units.filter(func(u: Dictionary) -> bool: return u.kind == "bear")
	s._hurt_squad(bears[0], INF)
	s._hurt_squad(of_kind(s, "wolf"), INF)
	s._reap()
	expect(her.scraps == 1 + int(p.heavy), "but from her own side, more from an armored one (%s)" % her.scraps)
	her.scraps = int(a.max)
	bears[1].max_hp = 2e6
	var was: float = bears[1].max_hp
	var hit: float = s.unit_stat(bears[1], "dmg")
	for i in 40:
		c.step()
	expect(bears[1].get("sewn", 0) >= int(a.max) and is_equal_approx(bears[1].max_hp, was + a.hp * a.max) and is_equal_approx(s.unit_stat(bears[1], "dmg"), hit * (1.0 + a.dmg * a.max)), "the toughest gets more health and damage for it")
	expect(bears[2].get("sewn", 0) == 0 or s.units.filter(func(u: Dictionary) -> bool: return u.kind == "flesh_tailor").size() > 1, "and nobody else does")


## A Devourer eats who is light, and who is armored once he is badly hurt: whole, so nothing of him is left.
func check_meals() -> void:
	var a: Dictionary = D.spell(D.stats("devourer"), "devour")
	var c := a_clash(a_town("beasts", [[8, "devourer"]]), a_town("stoker", [[8, "bear"], [7, "bear"]]), 0.1)
	var s: RefCounted = c.sides[0]
	var t: RefCounted = c.sides[1]
	calm(c)
	var him: Dictionary = s.units[0]
	s.units = [him]
	t.units = t.units.slice(0, 3)
	t.began = 3
	var bear: Dictionary = t.units[0]
	for i in 3:
		t.units[i].pos = him.pos + Vector2(1.6 + i, 0)
	him.hp = him.max_hp / 2.0
	for i in 20:
		c.step()
	expect(t.units.size() == 3, "a healthy bear is too much")
	bear.hp = bear.max_hp * a.giant * 0.9
	var had: float = him.hp
	c.sides[0].events.clear()
	for i in 12:
		c.step()
	expect(t.units.size() == 2 and not bear in t.units and s.events.any(func(e: Dictionary) -> bool: return e.type == "swallow"), "a badly hurt one goes down")
	expect(t.husks.is_empty() and him.hp > had, "body and all: the Stoker gets no shell, and he heals")
	expect(t.lost == 1, "and is missed")


## Dart Wasps with nobody left to dive at take whoever there is, or a fight would never end.
func check_wasps() -> void:
	var c := a_clash(a_town("beasts", [[8, "dart_wasp"], [7, "dart_wasp"]]), a_town("beasts", [[8, "wolf"]]), 0.1)
	c.finish()
	expect(c.left() > R.FIGHT / 2.0, "wasps against wolves do not wait for the clock (%.0f s left)" % c.left())


## Any level goes onto any other: copies add up, three to a level, until the highest.
func check_charges() -> void:
	var r := a_run()
	var state := func(i: int) -> Array: return [r.houses[i].level, r.houses[i].parts, r.houses[i].paid / R.PRICE] if r.houses.has(i) else []
	var put := func(i: int, copies: int) -> void:
		var s := R.stage(r.who, copies)
		r.houses[i] = {"kind": "guard", "makes": "guard", "level": s[0], "parts": s[1], "paid": copies * R.PRICE, "grown": 0}
	for n in range(1, 7):
		get_one(r, "guard", 5)
		expect(state.call(5) == [[], [1, 1, 1], [1, 2, 2], [2, 1, 3], [2, 2, 4], [2, 3, 5], [3, 1, 6]][n], "single ones make level 2 and then level 3 (%d: %s)" % [n, state.call(5)])
		expect(R.copies(r.who, r.houses[5].level, r.houses[5].parts) == n and R.stage(r.who, n) == [r.houses[5].level, r.houses[5].parts] and Rounds.fair(r.town()), "and are counted")
	expect(r.events.map(func(e: Dictionary) -> String: return e.type) == ["place", "part", "merge", "part", "part", "merge"], "what makes a level is told apart")
	r.events.clear()
	var had := r.copper
	r.shop[0] = {"kind": "guard", "price": R.PRICE}
	expect(r.takers("guard").is_empty() and r.bar_buy(0, 5) == "taken" and not r.buy(0, 5) and r.copper == had, "the highest takes nothing from the shop, and nothing is paid")
	put.call(6, 1)
	expect(r.move(6, 5) and state.call(6) == [3, 1, 6] and state.call(5) == [1, 1, 1] and r.move(6, 5) and state.call(5) == [3, 1, 6], "nor from a plot, either way: the two change places")
	# from, to -> what is left on the first plot, and what is on the other.
	for t: Array in [[1, 3, 0, 4], [3, 1, 0, 4], [3, 3, 0, 6], [2, 2, 0, 4], [2, 5, 1, 6], [5, 2, 1, 6], [4, 4, 2, 6], [5, 4, 3, 6], [5, 5, 4, 6], [3, 2, 0, 5]]:
		r.houses.clear()
		put.call(0, t[0])
		put.call(7, t[1])
		expect(r.merges("guard", r.houses[0].level, 7, 0) and r.move(0, 7), "%d go onto %d" % [t[0], t[1]])
		expect(state.call(7) == R.stage(r.who, t[3]) + [t[3]] and state.call(0) == ([] if t[2] == 0 else R.stage(r.who, t[2]) + [t[2]]) and Rounds.fair(r.town()), "%d onto %d: %d stay, %d are there" % t)
	r.events.clear()
	r.houses.clear()
	put.call(0, 3)
	put.call(7, 1)
	r.move(0, 7)
	expect(r.events[0].type == "part", "a level 2 on a level 1 is no new level")
	# A full board still takes one of a kind on any level but the highest.
	for i in R.plots(r.who):
		r.houses[i] = {"kind": "archer", "makes": "archer", "level": 3, "parts": 1, "paid": 18, "grown": 0}
	put.call(3, 4)
	r.shop[0] = {"kind": "guard", "price": R.PRICE}
	r.shop[1] = {"kind": "archer", "price": R.PRICE}
	expect(r.bar_buy(0) == "" and r.bar_buy(1) == "full" and r.buy(0, 3) and state.call(3) == [2, 3, 5], "on a full board one more goes on a level 2")
	# A scripted player puts what he buys on the furthest of its kind.
	var tall := 0
	for i in 20:
		var one := a_run(["marshal", "stoker", "copyvine", "duplicator"][i % 4], 0)
		one.start(one.who.key, 300 + i)
		var bot := Bot.new(300 + i)
		for n in 8:
			bot.build(one)
			one.settle(0, {})
		for k: String in one.who.pool:
			expect(one.takers(k).size() <= 1, "a scripted player leaves no two of a kind apart")
		tall += one.houses.values().filter(func(h: Dictionary) -> bool: return h.level == 2 and h.parts > 1 or h.level == 3).size()
	expect(tall > 10, "and puts single ones on a level 2 (%d)" % tall)


## No charge makes a town weaker, nor does the level it ends in: health times damage of what a house sends only grows, and the
## town with one more never does worse against the one without.
func check_worth() -> void:
	Fights.by() # asked before anybody is brought back: it wants the game as it ships
	unshelve()
	var by_head := ["puffer", "dart_wasp", "marksman", "sporecaller", "drowsebell"] # a charge that is one blow, or an ability each has once
	for n in range(1, 7):
		expect(R.HOUSES.keys().all(func(k: String) -> bool: return R.units(k, R.stage({}, n)[0], R.stage({}, n)[1]) == n * R.HOUSES[k].units), "%d copies send the units of %d" % [n, n])
		var two := R.stage(R.COMMANDERS.duplicator, mini(n, 4))
		expect(R.units("wolf", two[0], two[1], 2) == (n if n < 4 else 6) * R.HOUSES.wolf.units, "with the Duplicator too, and his level 3 is as many as anybody's (%d)" % n)
	for level in range(1, R.LEVELS + 1):
		var his: int = a_clash(a_town("duplicator", [[8, "thornblade", level]]), a_town("marshal", [[8, "guard"]]), 0.0).sides[0].units.size()
		expect(his == R.HOUSES.thornblade.units * [1, 2, 6][level - 1], "a level %d of his sends %d to a fight" % [level, his])
	for k: String in ["wolf", "archer", "bear", "mammoth", "conscript", "titan"] + by_head:
		var was := 0.0
		var units := 0
		for n in range(1, 7):
			var at := R.stage({}, n)
			var worth := 0.0
			for g: Array in R.sends(k, at[0], at[1]):
				worth += g[1] * R.power(k, g[0])
			expect(worth > was, "%s: %d copies are worth more than %d (%.2f, %.2f)" % [k, n, n - 1, worth, was])
			expect(R.sends(k, at[0], at[1]).reduce(func(sum: int, g: Array) -> int: return sum + g[1], 0) == R.units(k, at[0], at[1]), "and all are counted")
			was = worth
			units = R.units(k, at[0], at[1])
			expect(at[1] == 1 or units == R.units(k, at[0]) + (at[1] - 1) * R.HOUSES[k].units, "%s: every charge sends its own units (%d)" % [k, units])
		expect(R.units(k, 3) > R.units(k, 2) and R.power(k, 3) > R.power(k, 2) and R.power(k, 2) > R.power(k, 1), "%s: every level is more units, and stronger ones" % k)
	# One fight says little, however it is laid out, so of some each. Night Agent may have anybody, and gives nobody anything.
	for n in [4, 5, 6]:
		var pairs: Array = []
		for k: String in ["wolf", "bear", "snapper", "mammoth"]:
			for beside: Array in [[], [[5, "toad"]], [[8, "rhino"], [2, "quillback"]], [[5, "nurse"]], [[4, "hound"], [1, "bat"]], [[6, "nest"]]]:
				var ours := a_town("night_agent", [[7, k]] + beside)
				var theirs := ours.duplicate(true)
				for side: Array in [[ours, n], [theirs, n - 1]]:
					var at := R.stage({}, side[1])
					side[0].houses[0].level = at[0]
					side[0].houses[0].parts = at[1]
				pairs += [[ours, theirs], [theirs, ours]]
		var of := pairs.size() / 2
		var won := _won(pairs)
		expect(won > of * 0.6, "a town with %d copies beats one with %d (%.1f of %d)" % [n, n - 1, won, of])
	# Those who count by the head, with what a fight against themselves needs beside them.
	var pairs: Array = []
	for k: String in by_head:
		for beside: Array in [[[5, "archer"], [8, "bear"], [2, "bat"]], [[8, "rhino"], [2, "quillback"], [4, "rover"]], [[8, "guard"], [6, "wolf"], [1, "mammoth"]]]:
			var ours := a_town("night_agent", [[7 if k == "puffer" else 5 if k == "dart_wasp" else 0, k, 3]] + beside.filter(func(b: Array) -> bool: return b[0] != 5 or k != "dart_wasp"))
			var theirs := ours.duplicate(true)
			theirs.houses[0].level = 2
			theirs.houses[0]["parts"] = R.MERGE
			pairs += [[ours, theirs], [theirs, ours]]
	var played := pairs.size() / 2
	var last := _won(pairs)
	expect(last > played * 0.5, "and are better off for the last copy (%.1f of %d)" % [last, played])
	# A level 2 with a charge: the units of both levels, on one plot, none on top of another.
	var town := a_town("beasts", [[7, "wolf", 2]])
	town.houses[0].parts = 2
	var s: RefCounted = a_clash(town, a_town("marshal", []), 0.0).sides[0]
	var ranks: Array = s.units.map(func(u: Dictionary) -> int: return u.rank)
	expect(ranks.count(2) == 3 * R.HOUSES.wolf.units and ranks.count(1) == R.HOUSES.wolf.units and s.units[0].rank == 2, "a charge stands beside the level 2 with units of its own")
	var mid := Vector2(R.plot_at(7)[0], R.plot_at(7)[1])
	expect(s.units.all(func(u: Dictionary) -> bool: return maxf(absf(u.pos.x - mid.x), absf(u.pos.y - mid.y)) <= R.PLOT / 2.0) and range(s.units.size()).all(func(i: int) -> bool: return range(i).all(func(j: int) -> bool: return s.units[i].pos.distance_to(s.units[j].pos) > 0.1)), "all on the plot, each in a place of his own")
	# Past the limit both groups shrink, and nothing is lost.
	town = a_town("brood_matron", range(8).map(func(i: int) -> Array: return [i, "wolf", 2]))
	for h: Dictionary in town.houses:
		h.parts = 3
	s = a_clash(town, a_town("marshal", []), 0.0).sides[0]
	var bulk: float = (s.units + s.husks).reduce(func(sum: float, u: Dictionary) -> float: return sum + u.get("bulk", 1.0) * R.power("wolf", u.rank), 0.0)
	expect(s.units.size() + s.husks.size() == R.LIMIT and is_equal_approx(bulk, 8 * 2 * R.HOUSES.wolf.units * (R.level_units(2) * R.power("wolf", 2) + 2.0 * R.power("wolf", 1))), "past the limit the units of both levels are worth what they were")


## How many of these fights the first town won, each of them fought once from either side.
func _won(pairs: Array) -> float:
	var got := Fights.results(pairs, 3)
	return range(0, got.size(), 2).reduce(func(sum: float, i: int) -> float: return sum + (got[i] - got[i + 1]) / 4.0 + 0.5, 0.0)


func check_plots() -> void:
	var r := a_run()
	get_one(r, "guard", 5)
	expect(r.houses.has(5), "a house goes where it is put")
	get_one(r, "archer", 6)
	expect(r.move(5, 6) and r.houses[6].kind == "guard" and r.houses[5].kind == "archer", "two houses change places")
	expect(r.move(5, 0) and r.houses.has(0) and not r.houses.has(5), "one moves to a free plot")
	expect(not r.move(0, R.COLS * R.ROWS) and not r.move(9, 1), "not off the grid, and nothing from an empty plot")
	r.move(0, 2)
	get_one(r, "wolf", 7)
	var had := r.copper
	expect(r.sell(6) and r.copper == had + R.PRICE / 2, "a house sells for half")
	# Merging.
	r = a_run()
	for i in 3:
		get_one(r, "guard", i)
	expect(r.houses.size() == 3 and r.houses.values().all(func(h: Dictionary) -> bool: return h.level == 1), "three of a kind side by side stay three")
	expect(r.move(0, 2) and r.houses.size() == 2 and r.houses[2].level == 1 and r.houses[2].parts == 2 and r.houses.has(1), "one dropped on another merges with it alone, and leaves the third where it is")
	expect(r.takers("guard") == [2, 1] and r.begun("guard") == 2 and r.houses[2].paid == 2 * R.PRICE, "two of three are paid for as two, and the next one goes to them")
	expect(r.move(1, 2) and r.houses.keys() == [2] and r.houses[2].level == 2 and r.houses[2].parts == 1 and r.houses[2].makes == "guard", "the third, dropped there too, makes one of the next level")
	check_charges()
	# A full town.
	r = a_run()
	var kinds := ["guard", "archer", "medic", "buggy", "wolf", "quillback", "puffer", "snapper"]
	var full := R.COLS * R.ROWS
	for i in full:
		get_one(r, kinds[i / 2], i)
	r.shop[0] = {"kind": "bulb", "price": R.PRICE}
	expect(r.houses.size() == full and r.bar_buy(0) == "full" and not r.buy(0, 3), "a full town takes nothing new")
	expect(get_one(r, "guard", 1) and r.houses.size() == full and r.houses[1].parts == 2 and r.houses[0].parts == 1, "but one of a kind still merges")


## Whether a town can have been bought by its round: what stands there costs no more than all the copper there was, and nothing
## is of a tier that was not open. A thief has more.
func could_be(t: Dictionary) -> bool:
	var who := R.who_of(t)
	var free: bool = who.has("steals")
	# Tiers that did not come by themselves took scouts, who sell for less than they cost.
	var scouts := maxi(0, (R.TIER_OPENS[int(t.tier) - 2] if int(t.tier) > 1 else 1) - int(t.round)) * R.TIER_ROUND / R.TIER_SCOUT
	for h: Dictionary in t.houses:
		if R.HOUSES[h.kind].get("scout", false):
			scouts -= R.copies(who, int(h.level), int(h.get("parts", 1))) # who still stands there is paid for below
	var spent := maxi(0, scouts) * (R.PRICE - R.PRICE / 2)
	for h: Dictionary in t.houses:
		if R.tier_of(who, h.kind) > maxi(t.tier, mini(t.tier + R.GIFT, R.GIFT_LAST)) and not free: # one tier ahead for a new level, but for the last
			return false
		spent += mini(R.PRICE, who.get("repeats", R.PRICE)) * R.copies(who, int(h.level), int(h.get("parts", 1)))
	# Of every so many copies that make a level, the one that brings may be cheaper.
	var all := R.PRICE * R.merge(who)
	spent = spent * (all - R.PRICE + int(who.get("level_price", R.PRICE))) / all
	return Rounds.fair(t) and t.wins + t.losses < t.round and t.losses < R.LIVES + 8 and (free or spent <= (R.INCOME + int(who.get("income", 0))) * int(t.round))


func check_score() -> void:
	var r := a_run()
	for i in R.WINS:
		expect(not r.over(), "the run goes on")
		r.settle(1, {})
	expect(r.over() and r.won() and r.round == R.WINS, "ten wins end it")
	# Endless.
	expect(r.go_on() and not r.over() and r.round == R.WINS + 1 and r.copper == R.INCOME and not r.go_on(), "or go on, once, with the next round")
	for i in 20:
		r.settle(1, {})
	expect(not r.over() and r.wins == R.WINS + 20, "for as many wins as it takes")
	for i in R.LIVES:
		r.settle(-1, {})
	expect(r.over() and not r.go_on(), "until the lives are gone")
	r = a_run()
	expect(not r.go_on(), "nobody goes on before he has won")
	r = a_run()
	for i in R.LIVES:
		r.settle(-1, {})
	expect(r.over() and not r.reroll(), "five losses end it, and nothing is bought after")


func check_pool() -> void:
	var all := Towns.all()
	expect(all.size() > 100, "towns ship with the game (%d)" % all.size())
	var odd := all.filter(func(t: Dictionary) -> bool: return not could_be(t))
	expect(odd.is_empty(), "every one of them can have been bought: %s" % [odd.slice(0, 2)])
	expect(all.all(func(t: Dictionary) -> bool: return t.houses.any(func(h: Dictionary) -> bool: return Clash.ClashSide.hurts(h.kind))), "none of them is without a weapon")
	for n in range(1, 15):
		expect(all.filter(func(t: Dictionary) -> bool: return int(t.round) == n).size() >= 12, "enough of them for round %d" % n)
	var r := a_run("marshal", 0)
	r.round = 6
	r.wins = 3
	for i in 12:
		var foe := r.pick_foe(all)
		expect(int(foe.round) == 6 and absi(int(foe.wins) - r.wins) <= 1, "a foe of the same round with a record like ours")
		expect(not foe.id in r.met, "and nobody twice")
		r.met.append(foe.id)
	get_one(r, "guard")
	r.copper = 9
	get_one(r, "guard")
	var mine := r.ready()
	Towns.keep(mine)
	Towns.keep(mine)
	expect(Towns.all().size() == all.size() + 1, "a town that is locked in goes into the pool, once")
	expect(r.pick_foe([mine]).is_empty(), "nobody meets himself")
	var other := a_run()
	other.run = 99
	other.round = r.round
	expect(other.pick_foe(Towns._read(Towns.path)).get("id", "") == mine.id, "another run does")
	var bad: Array = [a_town("nobody", []), a_town("duplicator", [[7, "guard"]]), a_town("marshal", [[1, "guard"], [2, "wolf"]]), a_town("marshal", [[1, "guard", 9]]), {}]
	bad[2].houses[1].plot = 1
	for n in [0, 3]:
		bad.append(a_town("marshal", [[1, "guard"]]))
		bad[-1].houses[0].parts = n
	for odd_one: Array in [["marshal", 2, 0], ["marshal", 2, 4], ["marshal", 3, 2], ["duplicator", 1, 2], ["duplicator", 2, 3]]:
		bad.append(a_town(odd_one[0], [[1, "thornblade" if odd_one[0] == "duplicator" else "conscript", odd_one[1]]]))
		bad[-1].houses[0].parts = odd_one[2]
		var good: Dictionary = bad[-1].duplicate(true)
		good.houses[0].parts = clampi(odd_one[2], 1, R.most_parts(R.COMMANDERS[odd_one[0]], odd_one[1]))
		expect(Rounds.fair(good), "%s can have a house of level %d with %d parts" % [odd_one[0], odd_one[1], good.houses[0].parts])
	bad.append(a_town("marshal", [[1, "guard"]]))
	bad[-1].houses[0].makes = "dragon"
	expect(bad.all(func(t: Dictionary) -> bool: return not Rounds.fair(t)), "a town that cannot be is not fought")
	# Past what the pool has, scripted players stand in, and they get better for as long as one goes on.
	r = a_run()
	r.round = 25
	expect(r.pick_foe(all).is_empty(), "nobody of round 12 is met in round 25")
	var worth := func(n: int) -> int: return Bot.town_of(n, 6).houses.reduce(func(sum: int, h: Dictionary) -> int: return sum + R.copies({}, h.level, h.parts), 0)
	expect(worth.call(11) < worth.call(14) and worth.call(14) < worth.call(16) and worth.call(16) < worth.call(20) and worth.call(20) == 6 * R.COLS * R.ROWS and worth.call(45) == worth.call(20), "later ones are stronger, until every plot is of the highest level (%s)" % [[11, 14, 16, 20, 45].map(worth)])
	for n in [15, 22, 40, 90]:
		expect(could_be(Bot.town_of(n, 11)) and Bot.town_of(n, 11).round == n, "a stand-in of round %d can have been bought" % n)
	expect(Rounds.fair(Bot.town_of(7, 3)) and not Bot.town_of(7, 3).houses.is_empty(), "a scripted player can stand in")


# --- the rules ---

## The same towns and seed give the same fight, on either machine and after a journey through JSON.
func check_same() -> void:
	var a := Bot.town_of(7, 11)
	var b := Bot.town_of(7, 12)
	var one := a_clash(a, b, 25.0)
	var two := a_clash(JSON.parse_string(JSON.stringify(a)), JSON.parse_string(JSON.stringify(b)), 25.0)
	expect(one.print_of() == two.print_of(), "a fight from saved towns is the same fight")
	var alone := Clash.new()
	alone.open(a_town("marshal", [[8, "guard"], [7, "archer"]]), a_town("marshal", []), 1)
	expect(alone.finish() == 1, "an empty town loses")
	var nobody := Clash.new()
	nobody.open(a_town("marshal", []), a_town("marshal", []), 1)
	expect(nobody.finish() == 0 and nobody.left() > R.FIGHT - 1.0, "two empty ones draw at once")


## Night Agent takes from whom he has beaten, in Versus the units of the other town (tests/zombies_check.gd has the armies of Start).
func check_theft() -> void:
	var r := a_run("night_agent")
	var some: int = r.who.steals
	var wolves := a_town("marshal", [[3, "wolf"]])
	for got: int in [-1, 0]:
		r.settle(got, wolves)
		expect(r.gifts.is_empty(), "Night Agent steals nothing after a fight he has not won (%d)" % got)
	r.settle(1, wolves)
	expect(r.gifts.size() == some and r.gifts.all(func(g: Dictionary) -> bool: return g.kind == "wolf" and g.price == 0), "after a win units of one kind out of the army he beat, for nothing (%s)" % [r.gifts])
	r.freeze(R.SHOP)
	r.reroll()
	var first: Dictionary = r.gifts[0]
	r.settle(1, a_town("marshal", [[3, "bear"]]))
	var had := r.copper
	expect(r.frozen(R.SHOP) and is_same(r.gifts[0], first) and r.gifts.size() == 1 + some, "what he stole can be frozen too, and stays when the next comes")
	expect(r.freeze(R.SHOP) and not r.frozen(R.SHOP), "and unfrozen")
	expect(r.buy(R.SHOP, 0) and r.copper == had and r.houses.values()[0].kind == first.kind and Rounds.fair(r.town()), "he has it for nothing, and may")
	r.settle(1, a_town("marshal", []))
	expect(r.gifts.is_empty(), "an empty town has nothing to steal")
	# A scout only where there is nobody else, and a unit of his own pack too.
	r.settle(1, a_town("stoker", [[2, "gazer"], [3, "guard"]]))
	expect(r.gifts.size() == some and r.gifts.all(func(g: Dictionary) -> bool: return g.kind == "guard"), "a scout stays where he is")
	r.settle(1, a_town("stoker", [[2, "gazer"]]))
	expect(r.gifts.size() == some and r.gifts[0].kind == "gazer", "unless there is nobody else")
	# Of several any, but first the one that is the furthest merged, and one of the highest level last.
	var three := a_town("stoker", [[1, "wolf"], [2, "bear"], [3, "bat"]])
	var seen := {}
	for i in 60:
		r = Rounds.new()
		r.start("night_agent", 100 + i)
		r.settle(1, three)
		seen[r.gifts[0].kind] = true
	expect(seen.size() == 3, "any of them (%s)" % [seen.keys()])
	var at := func(kind: String, level: int, parts: int) -> Dictionary: return {"kind": kind, "makes": kind, "level": level, "parts": parts, "paid": 0, "grown": 0, "honed": 0}
	for i in 20:
		r = Rounds.new()
		r.start("night_agent", 200 + i)
		r.houses = {0: at.call("wolf", 1, 1), 1: at.call("bat", 2, 1)}
		r.settle(1, three)
		expect(r.gifts.all(func(g: Dictionary) -> bool: return g.kind == "bat"), "he steals more of the kind he has most of (%s)" % [r.gifts])
		r.houses[1] = at.call("bat", R.LEVELS, 1)
		r.settle(1, three)
		expect(r.gifts.all(func(g: Dictionary) -> bool: return g.kind == "wolf"), "as long as it can still be merged (%s)" % [r.gifts])
		r.houses = {0: at.call("wolf", R.LEVELS, 1), 1: at.call("bat", R.LEVELS, 1)}
		r.settle(1, three)
		expect(r.gifts.all(func(g: Dictionary) -> bool: return g.kind == "bear"), "and then another (%s)" % [r.gifts])
	# A town with units he stole under the rule of before, out of another faction whoever he met, is as good as ever; one with an enemy in it never was bought.
	expect(Rounds.fair(a_town("night_agent", [[1, "sapling", 2], [6, "snapper"], [8, "stolen_grunt"]])) and not Rounds.fair(a_town("night_agent", [[1, "orc_grunt"]])) and not Rounds.fair(a_town("marshal", [[1, "stolen_grunt"]])), "what he has stolen is fair, by the old rule too, but no enemy as he was")


func check_shop_rules() -> void:
	unshelve()
	check_theft()
	var r := a_run("copyvine")
	get_one(r, "wolf")
	expect(r.shop[-1].kind == "wolf" and r.reroll() and r.shop[-1].kind == "wolf", "Copy Vine's last house is the last one bought")
	var paid := r.copper
	expect(r.buy(R.SHOP - 1, 5) and r.copper == paid - R.COMMANDERS.copyvine.repeats and R.COMMANDERS.copyvine.repeats < R.PRICE, "for less than others")
	expect(r.shop[-1].is_empty() and r.reroll() and r.shop[-1].price == R.PRICE and not r.shop[-1].get("echo", false), "once a round, and then the slot is like any other")
	get_one(r, "archer")
	expect(r.shop[-1].kind != "archer" or r.shop[-1].price == R.PRICE, "whatever else he buys")
	get_one(r, "wolf", 5)
	r.settle(0, {})
	expect(r.shop[-1].kind == "wolf" and r.shop[-1].price == R.COMMANDERS.copyvine.repeats, "and the next round again")
	r.shop[-1] = {"kind": "bear", "price": R.PRICE}
	expect(r.freeze(R.SHOP - 1) and get_one(r, "bulb") and r.shop[-1].kind == "bear", "unless he froze that slot")
	r = a_run("grease_monk", 50)
	var had := r.copper
	for i in R.COMMANDERS.grease_monk.free_rolls:
		get_one(r, "wolf")
		had = r.copper
		expect(r.reroll_cost() == 0 and r.reroll() and r.copper == had, "Grease Monk's first rerolls of a round cost nothing, whatever he buys")
	expect(r.reroll_cost() == R.REROLL and r.reroll() and r.copper == had - R.REROLL, "and those after them do")
	r.settle(0, {})
	expect(r.reroll_cost() == 0 and r.copper == R.INCOME + r.who.income and r.who.income > 0, "until the next round, which brings him more copper than others")
	r = a_run("dragon", 10)
	expect(r.town().hero, "the Dragon wakes for ten copper")
	r.copper = 9
	expect(not r.town().hero, "and not for nine")
	r = a_run("duplicator")
	get_one(r, "wolf", 0)
	get_one(r, "wolf", 0)
	expect(r.houses.size() == 1 and r.houses[0].level == 2, "Duplicator merges two")
	get_one(r, "wolf", 0)
	expect(r.houses[0].level == 2 and r.houses[0].parts == 2 and get_one(r, "wolf", 0) and r.houses[0].level == 3 and r.houses[0].paid == 4 * R.PRICE, "and two more make the highest level")
	r.houses[1] = {"kind": "wolf", "makes": "wolf", "level": 2, "parts": 2, "paid": 9}
	r.houses[2] = r.houses[1].duplicate()
	expect(r.move(1, 2) and r.houses[2].level == 3 and r.houses[1].level == 2 and r.houses[1].parts == 1 and r.houses[1].paid == 6 and r.houses[2].paid == 12, "what is over is a pair again")
	r.houses.erase(1)
	r.houses.erase(2)
	expect(r.free_plots().size() == R.COLS * R.ROWS - 1, "and has as many plots as anybody")
	check_gifts()


## A unit that reaches a new level brings another to the shop at the full price, a tier above the one the shop has open.
func check_gifts() -> void:
	var r := a_run("marshal")
	var tier := func(i: int) -> int: return R.tier_of(r.who, r.gifts[i].kind)
	get_one(r, "conscript", 1)
	expect(r.gifts.is_empty(), "a house alone brings nothing")
	get_one(r, "conscript", 1)
	expect(r.gifts.is_empty() and r.houses[1].parts == 2, "nor do two of three")
	get_one(r, "conscript", 1)
	expect(r.houses[1].level == 2 and r.gifts.size() == 1 and r.gifts[0].price == R.PRICE and tier.call(0) == 2, "a new level 2 brings one at the full price, of the next tier")
	expect(R.commanders("res://data/rounds/commanders.json").values().all(func(c: Dictionary) -> bool: return not c.has("level_price")), "at that price for every hero in the game")
	expect(r.events[-1].type == "merge" and r.events[-1].gifts.size() == 1 and is_same(r.events[-1].gifts[0], r.gifts[0]), "and says which")
	for i in 2:
		get_one(r, "conscript", 1)
	expect(r.houses[1].parts == 3 and r.gifts.size() == 1, "a charge brings none")
	r.tier = 3
	get_one(r, "conscript", 1)
	expect(r.houses[1].level == 3 and r.gifts.size() == 2 and tier.call(1) == 4, "a new level 3 does, by the tier the shop has by then and not by its own")
	for i in 3:
		get_one(r, "sapper", 2)
	expect(r.gifts.size() == 3, "so does another kind")
	get_one(r, "sapper", 3)
	expect(r.move(2, 3) and r.houses[3].level == 2 and r.houses[3].parts == 2 and r.gifts.size() == 3, "a level 2 put on a level 1 is no new level, and brings none")
	get_one(r, "conscript", 4)
	expect(r.move(4, 1) and r.move(4, 1) and r.gifts.size() == 3, "nor does changing places with a level 3")
	r.houses[5] = {"kind": "sapper", "makes": "sapper", "level": 2, "parts": 3, "paid": 15}
	expect(r.move(5, 3) and r.houses[3].level == 3 and r.houses[5].level == 2 and r.gifts.size() == 4, "one that fills a level 3 and leaves a level 2 behind brings one")
	r = a_run("marshal")
	for n in range(1, R.TIERS + 1):
		r.tier = n
		r.houses.clear()
		for i in 3:
			get_one(r, "archer", 1)
		expect(R.tier_of(r.who, r.gifts[-1].kind) == [2, 3, 4, 4, 5][n - 1], "with tier %d open it is of the next, but of the last only once that is open" % n)
	r.settle(0, {})
	expect(r.gifts.is_empty(), "it is gone with the round, unless it is frozen")
	check_offered()


## A run in which two units have reached a new level, so two more are on offer, with the copper for one.
func two_levels(who := "marshal") -> Rounds:
	var r := a_run(who)
	for kind: String in ["conscript", "guard"]:
		for i in 3:
			get_one(r, kind, 1 if kind == "guard" else 2)
	r.copper = R.PRICE
	return r


func check_offered() -> void:
	var r := two_levels()
	var was := r.gifts.duplicate()
	expect(was.size() == 2 and r.reroll() and r.gifts == was, "a reroll leaves both")
	r.copper = R.PRICE
	expect(r.buy(R.SHOP + 1, 5) and r.copper == 0 and r.houses[5].kind == was[1].kind and r.houses[5].paid == R.PRICE and r.gifts == was.slice(0, 1), "one is bought at the full price, and the other stays")
	expect(r.bar_buy(R.SHOP) == "copper" and not r.buy(R.SHOP, 6) and r.gifts.size() == 1, "without the copper it is not bought and not gone")
	expect(r.freeze(R.SHOP), "it can be frozen")
	r.settle(0, {})
	expect(r.gifts.size() == 1 and is_same(r.gifts[0], was[0]) and r.frozen(R.SHOP) and r.buy(R.SHOP, 6) and r.gifts.is_empty(), "so it can be bought in the next round")
	# A full board: it can go on its kind, and else waits until there is room.
	r = two_levels()
	for p: int in r.free_plots():
		r.houses[p] = {"kind": "medic", "makes": "medic", "level": 1, "parts": 1, "paid": R.PRICE, "grown": 0, "honed": 0}
	expect(r.bar_buy(R.SHOP) == "full" and not r.buy(R.SHOP, 0) and r.gifts.size() == 2 and r.copper == R.PRICE, "on a full board nothing is bought and nothing is gone")
	var kind: String = r.gifts[0].kind
	var other: Dictionary = r.gifts[1]
	r.houses[0] = {"kind": kind, "makes": kind, "level": 1, "parts": 2, "paid": 2 * R.PRICE, "grown": 0, "honed": 0}
	expect(r.buy(R.SHOP, 0) and r.houses[0].level == 2 and r.houses[0].paid == 3 * R.PRICE and r.gifts.size() == 2 and is_same(r.gifts[0], other), "it merges with its kind, and brings another if that is a new level")
	# The Iron Sergeant pays nothing for it.
	r = two_levels("iron_sergeant")
	r.copper = 0
	expect(r.gifts.size() == 2 and r.gifts.all(func(g: Dictionary) -> bool: return g.price == 0) and r.buy(R.SHOP, 5) and r.gifts.size() == 1 and r.houses[5].paid == 0, "the Iron Sergeant gets it for nothing")
	# What Night Agent steals is still free.
	r = two_levels("night_agent")
	r.freeze(R.SHOP)
	r.settle(1, a_town("marshal", [[3, "wolf"]]))
	expect(r.gifts[0].price == R.PRICE and r.gifts.size() == 1 + int(r.who.steals) and r.gifts.slice(1).all(func(g: Dictionary) -> bool: return g.price == 0), "what Night Agent steals is free, beside what a level has offered")
	# What is on offer is in no saved town, and one tier ahead is still a fair one.
	r = two_levels()
	expect(JSON.parse_string(JSON.stringify(r.ready())).houses.size() == 2, "what is only on offer is in no saved town")
	expect(r.buy(R.SHOP, 5) and R.tier_of(r.who, r.houses[5].kind) == r.tier + 1 and Rounds.fair(JSON.parse_string(JSON.stringify(r.ready()))), "a saved town may have a unit of a tier that is not open yet")
	# The scripted player freezes what it wants and cannot pay.
	r = two_levels()
	r.copper = 0
	for g: Dictionary in r.gifts:
		g.kind = "howitzer"
	Bot.new(1)._keep(r)
	expect(r.frozen(R.SHOP) and r.frozen(R.SHOP + 1), "a scripted player keeps what it has no copper for")


func check_fight_rules() -> void:
	unshelve()
	var foe := a_town("marshal", [[1, "guard"]])
	var row: Array = [[0, "guard"], [3, "wolf"], [6, "archer"]]
	var boon := func(c: Clash) -> Array: return c.sides[0].units.map(func(u: Dictionary) -> float: return u.get("boon", {}).get("dmg", 0.0))
	var line: float = R.COMMANDERS.architect.line
	expect(boon.call(a_clash(a_town("architect", row), foe, 0.0)).all(func(x: float) -> bool: return is_equal_approx(x, line)), "the Architect's unbroken row hits harder")
	var cross := row + [[4, "guard"], [5, "guard"]]
	expect(is_equal_approx(boon.call(a_clash(a_town("architect", cross), foe, 0.0)).max(), 2.0 * line), "and twice as much where a column crosses it")
	expect(boon.call(a_clash(a_town("architect", row.slice(1)), foe, 0.0)).max() == 0.0, "a broken one does not")
	var c := a_clash(a_town("mole", [[0, "guard"], [8, "guard"]]), foe, 0.0)
	var at: Array = c.sides[0].units.map(func(u: Dictionary) -> float: return u.pos.x)
	expect(at.max() > c.sides[1].units.map(func(u: Dictionary) -> float: return u.pos.x).max() and at.min() < 25.0, "Old Mole's back column comes up behind the enemy (%s)" % [at])
	var dug: Array = c.sides[0].units.filter(func(u: Dictionary) -> bool: return u.plot == 0)
	var marched: Array = c.sides[0].units.filter(func(u: Dictionary) -> bool: return u.plot == 8)
	var worth := func(u: Dictionary) -> Array: return [u.max_hp, c.sides[0].unit_stat(u, "dmg")]
	for i in 2:
		expect(absf(worth.call(dug[0])[i] - worth.call(marched[0])[i] * (1.0 + R.COMMANDERS.mole.digs)) <= [R.EVEN / 2.0, 0.001][i], "with more %s" % ["health", "damage"][i])
	var old := a_town("mole", [[0, "guard"], [8, "guard"]])
	old.round = 10
	c = a_clash(old, foe, 0.0)
	dug = c.sides[0].units.filter(func(u: Dictionary) -> bool: return u.plot == 0)
	marched = c.sides[0].units.filter(func(u: Dictionary) -> bool: return u.plot == 8)
	expect(absf(worth.call(dug[0])[0] - worth.call(marched[0])[0] * (1.0 + 10.0 * R.COMMANDERS.mole.digs)) <= R.EVEN / 2.0, "and the more the later in the run")
	var few := a_clash(a_town("marshal", [[8, "archer"]]), foe, 0.0)
	var many := a_clash(a_town("brood_matron", [[8, "archer"]]), foe, 0.0)
	var hers: RefCounted = many.sides[0]
	var first: int = hers.units.size()
	expect(hers.sent == 2 * few.sides[0].sent and first == few.sides[0].units.size() and hers.husks.size() == first, "half of Brood Matron's light units wait on their plots")
	calm(many)
	for i in int(R.COMMANDERS.brood_matron.brood.after * D.TICK_HZ) + 2:
		many.step()
	expect(hers.husks.is_empty() and hers.units.size() == 2 * first and hers.began == 2 * first and hers.units[-1].hp == R.even(few.sides[0].units[0].max_hp * R.COMMANDERS.brood_matron.brood.hp), "and come with a part of their health, some time into the fight")
	expect(a_clash(a_town("brood_matron", [[8, "rhino"]]), foe, 0.0).sides[0].husks.is_empty(), "but no others")
	many = a_clash(a_town("brood_matron", [[8, "archer"]]), foe, 0.2)
	for u: Dictionary in many.sides[0].units:
		many.sides[0]._hurt_squad(u, INF)
	many.step()
	expect(not many.over(), "she has not lost while they are still to come")
	# Who stands next to whom means nothing.
	c = a_clash(a_town("marshal", [[8, "guard"], [7, "archer"], [3, "guard"]]), foe, 0.0)
	var guards: Array = c.sides[0].units.filter(func(u: Dictionary) -> bool: return u.kind == "guard")
	expect(guards[0].max_hp == guards[-1].max_hp and not guards.any(func(u: Dictionary) -> bool: return u.has("boon")), "a neighbour of the same faction gives nothing")
	# All get up for the Stoker, or only those of a weight if his rule names one.
	for only: String in ["heavy", ""]:
		if only != "":
			R.COMMANDERS.stoker.husks.weight = only
		c = a_clash(a_town("stoker", [[8, "rhino"], [2, "guard"]]), foe, 0.2)
		for u: Dictionary in c.sides[0].units:
			c.sides[0]._hurt_squad(u, INF)
		c.step()
		R.COMMANDERS.stoker.husks.erase("weight")
		expect(c.sides[0].husks.size() == R.HOUSES.rhino.units + (R.HOUSES.guard.units if only == "" else 0) and c.sides[0].husks.any(func(h: Dictionary) -> bool: return h.kind == "rhino"), "the Stoker's units leave a shell, light ones too (%s)" % only)
	expect(not c.over(), "which is not the end of him")
	for i in 5 * D.TICK_HZ:
		c.step()
	expect(c.sides[0].husks.is_empty() and c.sides[0].units.any(func(u: Dictionary) -> bool: return u.has("relit")) and c.sides[0].units.all(func(u: Dictionary) -> bool: return u.hp < u.max_hp), "and they get up again, with part of their health")
	c = a_clash(a_town("shepherd", [[8, "guard"]], true), foe, 1.0)
	expect(c.sides[0].units.any(func(u: Dictionary) -> bool: return u.kind == "husk_shepherd"), "the Shepherd walks along")
	c = a_clash(a_town("dragon", [[8, "guard"]], false), foe, 1.0)
	expect(not c.sides[0].units.any(func(u: Dictionary) -> bool: return u.kind == "dragon"), "a Dragon who was not paid stays at home")
	c = a_clash(a_town("marshal", [[8, "guard", 2]]), foe, 0.1)
	var plain := a_clash(a_town("marshal", [[8, "guard", 1]]), foe, 0.1)
	var top := a_clash(a_town("marshal", [[8, "guard", 3]]), foe, 0.1)
	expect(top.sides[0].units.size() == plain.sides[0].units.size() * R.level_units(3) and is_equal_approx(top.sides[0].unit_stat(top.sides[0].units[0], "dmg"), plain.sides[0].unit_stat(plain.sides[0].units[0], "dmg") * R.TOP_MULT), "one of the highest level sends still more, and stronger ones")
	expect(c.sides[0].units.size() == plain.sides[0].units.size() * R.level_units(2) and plain.sides[0].units.size() == R.HOUSES.guard.units, "a merged house sends more units")
	var half := a_town("marshal", [[8, "guard"]])
	half.houses[0].parts = 2
	var part := a_clash(half, a_town("marshal", []), 0.0)
	expect(part.sides[0].units.size() == plain.sides[0].units.size() * 2 and part.sides[0].units[0].max_hp == plain.sides[0].units[0].max_hp, "one merged of two of three sends what both did")
	expect(plain.sides[0].units[0].max_hp == R.even(D.UNITS.guard.hp * R.HOUSES.guard.might), "each as strong as the house says")
	for key: String in ["hp", "dmg"]:
		expect(absf(c.sides[0].unit_stat(c.sides[0].units[0], key) - plain.sides[0].unit_stat(plain.sides[0].units[0], key) * R.LEVEL_MULT) <= (R.EVEN if key == "hp" else 0.001), "and they have more %s" % key)


## Everybody is there from the start, where his house's plot puts him, and nobody comes later.
func check_formation() -> void:
	unshelve()
	var list: Array = [[0, "guard"], [2, "archer"], [4, "conscript"], [7, "wolf"], [6, "cruiser"]]
	var c := a_clash(a_town("shepherd", list, true), a_town("shepherd", list, true), 0.0)
	var there := func(i: int) -> Array: return c.sides[i].units.map(func(u: Dictionary) -> Array: return [u.kind, Vector2(u.pos.x if i == 0 else c.sides[i].size.x - u.pos.x, u.pos.y).snappedf(0.01)])
	expect(there.call(0).hash() == there.call(1).hash(), "equal towns stand as mirror images")
	for e: Array in list:
		var at: Array = R.plot_at(e[0])
		var mine: Array = there.call(0).filter(func(x: Array) -> bool: return x[0] == e[1])
		expect(mine.size() == R.units(e[1], 1) and mine[0][1].distance_to(Vector2(at[0], at[1])) < 0.01, "%s stands where its plot is in the formation" % e[1])
	var all: int = c.sides[0].units.size()
	expect(all == c.sides[0].sent + 1, "with the hero among them")
	expect(c.sides.all(func(s: RefCounted) -> bool: return s.turrets.is_empty()), "and nothing is built on the land")
	var hero: int = c.sides[0].gang[0].id
	c.sides[0]._hurt_squad(c.sides[0]._unit(hero), INF)
	var came := 0
	while not c.over():
		c.step()
		for e: Dictionary in c.sides[0].events:
			came += int(e.type in ["trained", "back"])
		c.sides[0].events.clear()
	expect(came == 0, "nobody comes later, not even a hero")


## Two armies march straight ahead from their plots and meet about the middle.
func check_march() -> void:
	var list: Array = [[8, "guard"], [7, "bear"], [5, "archer"], [2, "medic"]]
	var c := a_clash(a_town("marshal", list), a_town("marshal", list), 0.0)
	var from := {}
	for u: Dictionary in c.sides[0].units:
		var at: Array = R.plot_at(u.plot)
		expect(absf(u.pos.x - at[0]) <= R.PLOT / 2.0 and absf(u.pos.y - at[1]) <= R.PLOT / 2.0, "%s starts on its plot" % u.kind)
		from[u.id] = u.pos
	for i in D.TICK_HZ:
		c.step()
	expect(c.sides.all(func(s: RefCounted) -> bool: return s.marching), "nobody fights in the first second")
	for u: Dictionary in c.sides[0].units:
		var way: Vector2 = u.pos - from[u.id]
		expect(way.x > 1.0 and absf(way.y) < 0.5, "%s marches straight ahead (%s)" % [u.kind, way])
	while c.sides[0].marching and not c.over():
		c.step()
	var first: float = c.sides[0].units.map(func(u: Dictionary) -> float: return u.pos.x).max()
	expect(absf(first - c.sides[0].size.x / 2.0) < 4.0, "they meet about the middle (%.1f)" % first)
	# Towns whose rows do not meet still find each other.
	c = a_clash(a_town("marshal", [[8, "guard"]]), a_town("marshal", [[7, "conscript"]]), 0.0)
	c.finish()
	expect(c.result != 0 and c.left() > 0.0, "those who miss each other on the way turn round")


## The army walks in step until it meets somebody, and healers stay as far behind as they were put.
func check_step() -> void:
	var c := a_clash(a_town("marshal", [[7, "wolf"], [4, "archer"], [1, "medic"], [2, "bear"]]), a_town("marshal", [[2, "guard"]]), 0.0)
	var xs := func() -> Array: return c.sides[0].units.filter(func(u: Dictionary) -> bool: return u.kind != "medic").map(func(u: Dictionary) -> float: return u.pos.x)
	var medic: Dictionary = c.sides[0].units.filter(func(u: Dictionary) -> bool: return u.kind == "medic")[0]
	var from: Array = xs.call()
	for i in D.TICK_HZ:
		c.step()
	var gone: Array = range(from.size()).map(func(i: int) -> float: return xs.call()[i] - from[i])
	expect(c.sides[0].marching and gone.min() > 1.0 and gone.max() - gone.min() < 1.0, "fast and slow ones walk in step (%s)" % [gone])
	for i in 2 * D.TICK_HZ:
		c.step()
	expect(medic.pos.x > float(R.plot_at(1)[0]) + 2.0 and medic.pos.x < xs.call().max() - 2.0, "a healer comes along, but keeps his distance (%.1f, the first is at %.1f)" % [medic.pos.x, xs.call().max()])


## An army with its walls in front, its long guns at the back and the others between beats the same one back to front, by what its
## units are and nothing else (docs/rounds.md). A change of unit numbers must keep that.
func check_order() -> void:
	var walls := ["guard", "bear", "rhino", "thornblade", "snapper", "mammoth"]
	var mids := ["archer", "quillback", "bramble", "conscript", "glaive_fern", "buggy"]
	var longs := ["rover", "walker", "ironbark", "sapper"]
	var lead := 0.0
	for i in 8:
		var list: Array = []
		for k in 3:
			list.append([6 + k, walls[(i + k) % walls.size()]])
			list.append([3 + k, mids[(i * 5 + k) % mids.size()]])
		list.append([0, "medic"])
		list.append_array([[1, longs[i % 4]], [2, longs[(i + 1) % 4]]])
		var c := Native.clash(a_town("night_agent", list), a_town("night_agent", list.map(func(e: Array) -> Array: return [(R.COLS - 1 - e[0] / R.ROWS) * R.ROWS + e[0] % R.ROWS, e[1]])), i + 1)
		Fights.finish(c)
		lead += c.sides[0].share() - c.sides[1].share()
	expect(lead / 8.0 > 0.1, "a planned formation is worth something (%.2f of an army)" % (lead / 8.0))


## Whoever fires stands fast, so that those behind have to walk round him.
func check_block() -> void:
	var c := a_clash(a_town("marshal", [[8, "archer"]]), a_town("marshal", [[8, "mammoth"]]), 0.0)
	var foe: Dictionary = c.sides[1].units[0]
	var gun: Dictionary = c.sides[0].units[0]
	for u: Dictionary in c.sides[0].units:
		if u.id != gun.id:
			u.hp = 0.0
	foe.hp = 1e6
	foe.max_hp = 1e6
	gun.hp = 1e6
	gun.max_hp = 1e6
	while gun.target == -1 or gun.walking:
		c.step()
	var at: Vector2 = gun.pos
	var late: Dictionary = c.sides[0]._add_unit("guard", at - Vector2(2.0, 0.0), 1)
	late.gone = true
	var least := INF
	for i in 3 * D.TICK_HZ:
		c.step()
		least = minf(least, late.pos.distance_to(gun.pos))
	expect(gun.pos.distance_to(at) < 0.05, "one who fires is not shoved (%.2f)" % gun.pos.distance_to(at))
	expect(least > (D.UNITS.guard.r + D.UNITS.archer.r) * 0.8 and late.pos.x > at.x, "one from behind goes round him, not through (%.2f, %s past %s)" % [least, late.pos, at])


## A crowd round somebody who fights back moves neither him nor one another.
func check_surround() -> void:
	var c := a_clash(a_town("marshal", [[7, "wolf"], [6, "wolf"]]), a_town("marshal", [[7, "bear"]]), 0.0)
	for u: Dictionary in c.sides[1].units:
		u.hp = 1e6
		u.max_hp = 1e6
	var slid := 0.0
	var most := 0
	var was := {}
	for i in 10 * D.TICK_HZ:
		c.step()
		var biting := 0
		for s: RefCounted in c.sides:
			for u: Dictionary in s.units:
				var stands: bool = u.target != -1 and not u.walking
				biting += int(stands and u.kind == "wolf")
				if stands and was.get(u.id, Vector2.INF) != Vector2.INF:
					slid = maxf(slid, u.pos.distance_to(was[u.id]))
				was[u.id] = u.pos if stands else Vector2.INF
		most = maxi(most, biting)
	expect(slid < 0.02, "whoever attacks is moved by nobody (%.3f)" % slid)
	expect(most >= 12, "and wolves find their way all round (%d of 20 bite)" % most)
	# A front of guards on both sides, and wolves behind ours: there is room to come round it, and they do, soon.
	c = a_clash(a_town("marshal", [[3, "wolf"], [4, "wolf"], [5, "wolf"], [6, "guard"], [7, "guard"], [8, "guard"]]), a_town("marshal", [[6, "guard"], [7, "guard"], [8, "guard"]]), 0.0)
	var wide := 0.0
	most = 0
	for i in 8 * D.TICK_HZ:
		for s: RefCounted in c.sides:
			for u: Dictionary in s.units:
				u.hp = u.max_hp * 0.99
		c.step()
		var biting := 0
		for u: Dictionary in c.sides[0].units:
			var foe: Dictionary = c.sides[0].find(u.target) if u.kind == "wolf" else {}
			biting += int(not foe.is_empty() and foe.pos.distance_to(u.pos) < 1.3)
			wide = maxf(wide, absf(u.pos.y - R.MIDDLE))
		if i < 6 * D.TICK_HZ:
			most = maxi(most, biting)
	expect(most >= 11 and wide > R.ROWS * R.PLOT / 2.0, "those behind a front go round it (%d of 30 bite after 6 s, %.1f tiles from the middle)" % [most, wide])


## Whom a unit goes for: who can hurt it before who cannot, and of those the nearest; and it stays with him.
func check_targets() -> void:
	var pick := func(near_kind: String, far_kind: String) -> Array:
		var c := a_clash(a_town("marshal", [[8, "archer"]]), a_town("marshal", [[8, near_kind], [7, far_kind]]), 0.0)
		var gun: Dictionary = c.sides[0].units[0]
		for s: RefCounted in c.sides:
			for u: Dictionary in s.units:
				s._set_down(u, Vector2(2, 2) if s.seat == 0 and u.id != gun.id else Vector2(20.0, 9.5) if s.seat == 0 else Vector2(23.0 if u.kind == near_kind else 23.8, 9.5))
				u.hp = 1e6
				u.max_hp = 1e6
		c._watch()
		for i in 3:
			c.step()
		return [c, gun, func() -> String: return c.sides[0].find(gun.target).get("kind", "nobody")]
	expect(pick.call("medic", "guard")[2].call() == "guard", "who fights comes before a healer who is nearer")
	expect(pick.call("guard", "bear")[2].call() == "guard", "of two who fight it is the nearer")
	var got: Array = pick.call("guard", "bear")
	var c: Clash = got[0]
	for u: Dictionary in c.sides[1].units:
		if u.kind == "bear":
			u.pos = c.sides[0]._unit(got[1].id).pos + Vector2(1.5, 0.0)
	c._watch()
	for i in 12:
		c.step()
	expect(got[2].call() == "guard", "and it stays with him when another comes nearer")


## A carrier goes forward until its drones have somebody, and stands there: never back, whoever falls before it.
func check_carrier() -> void:
	var c := a_clash(a_town("marshal", [[1, "pollen_mother"], [7, "guard"]]), a_town("marshal", [[7, "bear"], [6, "bear"], [5, "archer"]]), 0.0)
	var u: Dictionary = c.sides[0].units.filter(func(x: Dictionary) -> bool: return x.kind == "pollen_mother")[0]
	var far: float = u.pos.x
	var back := 0.0
	var idle := 0
	while not c.over() and u.hp > 0.0:
		c.step()
		back = maxf(back, far - u.pos.x)
		far = maxf(far, u.pos.x)
		idle += int(u.target == -1 and not c.sides[0].near(u.pos, 8.0).is_empty())
	expect(back < 0.3 and far > R.plot_at(1)[0], "a carrier does not go back (%.1f)" % back)
	expect(idle < D.TICK_HZ, "nor idle with somebody in reach (%d ticks)" % idle)


## Stealth ends by those whose job it is, in their radius or for their time, and by nothing else.
func check_eyes() -> void:
	var here := Vector2(20.0, 9.5)
	# One with stealth five tiles from `scout`, and `gap` more than its radius off when it has one.
	var faced := func(scout: String, gap: float) -> Array:
		var c := a_clash(a_town("marshal", [[4, "guard"]]), a_town("marshal", [[8, "nightthorn"], [0, "guard"]]), 0.0)
		for s: RefCounted in c.sides:
			for u: Dictionary in s.units:
				s._set_down(u, Vector2(50.0, 9.5))
		var eye: Dictionary = c.sides[0]._add_unit(scout, here)
		c.sides[0]._set_down(eye, here)
		var x := of_kind(c.sides[1], "nightthorn")
		var far: float = D.stats(scout).get("passive", {}).get("sight", {}).get("radius", 0.0)
		c.sides[1]._set_down(x, here + Vector2(far + D.stats("nightthorn").r + gap if far > 0.0 else 5.0, 0.0))
		c._watch()
		return [c, x]
	var scouts: Array = R.HOUSES.keys().filter(func(k: String) -> bool: return D.stats(k).get("passive", {}).has("sight")) + ["changeling", "zombie_seer"]
	expect(["spotter", "watchpod", "gazer"].all(scouts.has), "the scouts are among them: %s" % [scouts])
	for k: String in scouts:
		var got: Array = [-0.1, 0.1].map(func(gap: float) -> bool:
			var f: Array = faced.call(k, gap)
			return f[0].sides[1].undetected(f[1]))
		expect(got == [false, true], "a %s detects as far as its radius and no farther (%s)" % [k, got])
	for k: String in R.HOUSES.keys():
		if not k in scouts:
			var f: Array = faced.call(k, 0.0)
			f[0].sides[1]._set_down(f[1], here + Vector2(0.3, 0.0))
			f[0]._watch()
			expect(f[0].sides[1].undetected(f[1]), "a %s detects nobody, however near" % k)
	# Whatever it does and whatever is done to it, in a fight to the end.
	for k: String in ["nightthorn", "nightshade", "marksman", "saboteur"]:
		var c := a_clash(a_town("marshal", [[8, k, 3], [7, k, 2]]), a_town("marshal", [[8, "guard", 2], [7, "sapper"], [3, "mosquito"], [4, "thunderer"], [5, "hacker"], [6, "flamer"]]), 0.0)
		var was := {}
		while not c.decided and c.tick < 40 * D.TICK_HZ:
			c.step()
			for u: Dictionary in c.sides[0].units:
				if u.kind == k and not c.sides[0].undetected(u):
					was[c.tick] = [u.wind, u.dash, u.shift, u.hp]
		expect(was.is_empty() and c.tick > 60, "a %s is never detected by those who are no detectors (%s)" % [k, was])
	# Underground, between two shots.
	var c := a_clash(a_town("marshal", [[8, "snapmine", 3]]), a_town("marshal", [[8, "guard", 3], [7, "guard", 3]]), 0.0)
	var fired := 0
	var bare := 0
	while not c.decided:
		c.step()
		for u: Dictionary in c.sides[0].units:
			if u.kind == "snapmine" and u.moded:
				fired += int(u.cd > 0.0)
				bare += int(not c.sides[0].undetected(u))
	expect(fired > 0 and bare == 0, "a Snap Mine keeps its stealth while it reloads (%d, %d)" % [fired, bare])


## One with stealth is attacked like any other, for half as much until it is detected; what a spell does besides damage gets it too.
func check_stealth() -> void:
	var here := Vector2(20.0, 9.5)
	var there := Vector2(25.0, 9.5)
	# `kind` and a scout's worth of others far off, `foe` five tiles from him. Gives [the fight, him, the other].
	var meet := func(kind: String, foe: String) -> Array:
		var c := a_clash(a_town("copyvine", [[4, kind]]), a_town("copyvine", [[8, foe], [0, "guard"]]), 0.0)
		for s: RefCounted in c.sides:
			for v: Dictionary in s.units:
				s._set_down(v, Vector2(50.0, 9.5))
			s.marching = false
		var u: Dictionary = c.sides[0].units[0]
		var x: Dictionary = of_kind(c.sides[1], foe)
		c.sides[0]._set_down(u, here)
		c.sides[1]._set_down(x, there)
		x.merge({"max_hp": 1e5, "hp": 1e5, "bark": 0.0, "max_bark": 0.0, "energy": 50.0}, true)
		c._watch()
		return [c, u, x]
	for kind: String in ["archer", "marksman"]:
		var got: Array = meet.call(kind, "nightthorn")
		var c: Clash = got[0]
		var s: RefCounted = c.sides[0]
		s._fill_buckets()
		expect(c.sides[1].undetected(got[2]) and s._unit_target(got[1], s.ustats(got[1]), got[1].order).get("id", -1) == got[2].id, "a %s picks one it does not detect" % kind)
	# The same blow, on one with armor: undetected, detected, near to somebody or the last of its side, and as a spell.
	var lost := {}
	for how: String in ["not", "seen", "near", "scout", "routed", "spell"]:
		var got: Array = meet.call("archer", "nightthorn")
		var c: Clash = got[0]
		var x: Dictionary = got[2]
		x.aura_armor = 5.0
		match how:
			"seen":
				x.seen = 9.0
			"near":
				c.sides[0]._set_down(got[1], there + Vector2(-2.0, 0.0))
			"scout":
				c.sides[0]._add_unit("gazer", there + Vector2(-5.0, 0.0))
			"routed":
				c.sides[1].units = [x]
				c.sides[1]._routed_at = c.sides[1].tick
				c.sides[1]._routed = true
		c._watch()
		expect(c.sides[1].undetected(x) == (how in ["not", "spell", "near", "routed"]), "it is detected or not (%s)" % how)
		c.sides[0]._hurt_bug(c.sides[0].find(x.id), 45.0, 1.0, how == "spell")
		lost[how] = 1e5 - x.hp
	var armor: float = D.stats("nightthorn").get("passive", {}).get("armor", 0.0) + 5.0
	expect(is_equal_approx(lost.not, (45.0 - armor) * (1.0 - D.STEALTH)) and is_equal_approx(lost.spell, 45.0), "undetected it takes half of an attack and all of a spell (%s)" % [lost])
	expect(["seen", "scout"].all(func(how: String) -> bool: return is_equal_approx(lost[how], 45.0 - armor)), "detected it takes all (%s)" % [lost])
	expect(["near", "routed"].all(func(how: String) -> bool: return is_equal_approx(lost[how], lost.not)), "somebody beside it does not detect it, nor is it when it is the last (%s)" % [lost])
	# What a gun, a steady flame and burning ground do is an attack.
	for how: String in ["gun", "fire", "ground"]:
		var took: Array = []
		for hides: bool in [true, false]:
			var got: Array = meet.call("archer", "nightthorn")
			var c: Clash = got[0]
			var s: RefCounted = c.sides[0]
			if not hides:
				got[2].seen = 99.0
			match how:
				"gun":
					s.turrets.append({"id": s._id(), "kind": "autogun", "pos": there + Vector2(-4.0, 0), "hp": 200.0, "max_hp": 200.0, "cd": 0.0, "life": 14.0, "max_life": 14.0, "aim": 0.0, "firing": false, "beam": Vector2.ZERO, "room": 0, "plinth": false, "owner": -1, "power": 1.0})
				"ground":
					s.zones.append({"kind": "napalm", "pos": there, "radius": 1.0, "dps": 60.0, "t": 2.0})
			c._watch()
			if how == "fire":
				for i in 60:
					s._hurt_bug(s.find(got[2].id), 60.0 * D.DT, D.DT)
			else:
				let_burn(c, 2.0)
			took.append(1e5 - got[2].hp)
		expect(took[0] > 0.0 and absf(took[0] * 2.0 - took[1]) < took[1] * 0.02, "a %s does half as much to an undetected one (%s)" % [how, took])
	# Every effect of a spell, on one who stays undetected but for the Spotlight.
	var on := func(mark: String) -> Callable: return func(c: Clash, x: Dictionary) -> bool: return c.sides[0].shades[x.id].get(mark, 0.0) > 0.0
	var works := {
		"fungus": ["sporecap", "bear", on.call("pin")], "leash": ["sporecap", "bear", func(c: Clash, x: Dictionary) -> bool: return x in c.sides[1].taken],
		"blackout": ["marksman", "medic", func(_c: Clash, x: Dictionary) -> bool: return x.energy < 1.0], "backfire": ["sporecaller", "medic", func(_c: Clash, x: Dictionary) -> bool: return x.energy < 1.0],
		"abduct": ["mosquito", "bear", on.call("fetched")], "haze": ["mosquito", "bear", on.call("blind")], "cling": ["mosquito", "bat", func(_c: Clash, x: Dictionary) -> bool: return x.hp < 1e5],
		"jam": ["hacker", "bear", on.call("jam")], "corrode": ["hacker", "bear", on.call("rend_t")], "stasis": ["snapvine", "bear", on.call("stasis")], "lull": ["drowsebell", "bear", on.call("doze")],
		"timewarp": ["canopy_ark", "bear", on.call("slow_t")], "hush": ["hush_moss", "bear", func(c: Clash, x: Dictionary) -> bool: return c.sides[0].shades[x.id].get("hush", -1) >= c.sides[0].tick],
		"oil": ["chemist", "bear", on.call("slow_t")], "quake": ["mammoth", "bear", on.call("stun")], "nova": ["elder_bloom", "bear", on.call("stun")], "barrage": ["war_engine", "bear", on.call("stun")],
		"lift": ["kite_bloom", "bear", func(c: Clash, x: Dictionary) -> bool: return c.sides[0].units[0].holding == x.id], "reveal": ["snapvine", "bear", func(c: Clash, x: Dictionary) -> bool: return x.seen > 0.0 and not c.sides[1].undetected(x)],
		"fear": ["gobbler", "bear", on.call("fear")], "dominate": ["night_agent", "bear", func(c: Clash, x: Dictionary) -> bool: return not x in c.sides[1].units],
	}
	for name: String in works:
		var from: Array = works[name]
		var a := spell(from[0], name)
		if a.is_empty():
			expect(false, "nobody has %s" % name)
			continue
		deal("archer", [a])
		var got: Array = meet.call("archer", from[1])
		var c: Clash = got[0]
		var x: Dictionary = got[2]
		x.veil = 99.0
		if not a.get("aim", false):
			c.sides[1]._set_down(x, here + Vector2(2.6, 0.0))
		c._watch()
		c.sides[0]._fill_buckets()
		got[1].energy = 100.0
		expect(c.sides[1].undetected(x) and c.sides[0]._use(got[1], x.pos, 0), "%s is cast at one it does not detect" % name)
		var done := false
		for i in 5 * D.TICK_HZ:
			if done:
				break
			let_burn(c, 1.01 / D.TICK_HZ)
			done = from[2].call(c, x)
		expect(done, "%s works on it" % name)
		deal("archer", [])


## Whoever ends a build lifts those of its kind near it: not the others, not those far off, not itself, and two no more than one.
func check_auras() -> void:
	for x: Array in [["canopy_ark", "bat", "archer", "aura_rate"], ["nest", "wolf", "bear", "aura_rate"], ["elder_bloom", "bramble", "archer", "aura_dmg"], ["mammoth", "bear", "archer", "aura_cut"]]:
		var got: Array = []
		for n in [1, 2]:
			var c := a_clash(a_town("marshal", [[4, x[0]], [5, x[1]], [6, x[2]], [0, x[1]]] + ([[1, x[0]]] if n == 2 else [])), a_town("marshal", [[8, "guard"]]), 0.0)
			var s: RefCounted = c.sides[0]
			for u: Dictionary in s.units:
				s._set_down(u, Vector2(6.0 if u.plot == 0 else 18.0, 9.5))
			s._passives()
			got.append([x[1], x[2], x[0]].map(func(k: String) -> Array: return s.units.filter(func(u: Dictionary) -> bool: return u.kind == k).map(func(u: Dictionary) -> float: return u[x[3]])))
		var much: float = D.stats(x[0]).passive.aura[x[3].trim_prefix("aura_")]
		expect(got[0][0].count(much) == R.units(x[1], 1) * 2 and got[0][1].max() == 0.0 and got[0][2].max() == 0.0, "%s lifts every %s, wherever it stands, no %s and not itself (%s)" % [x[0], x[1], x[2], got[0]])
		expect(got[1][0] == got[0][0], "two of %s no more than one" % x[0])
		var c := a_clash(a_town("marshal", [[0, x[1]], [4, x[0]]]), a_town("marshal", [[8, "guard"]]), 0.0)
		var s: RefCounted = c.sides[0]
		for u: Dictionary in s.units.duplicate():
			if u.kind == x[0]:
				s._hurt_squad(u, INF)
		s._reap()
		s._passives()
		expect(s.units.all(func(u: Dictionary) -> bool: return u[x[3]] == 0.0), "it ends with %s" % x[0])
	var hurt: Array = []
	for cut in [0.0, 0.5]:
		var c := a_clash(a_town("marshal", [[8, "wolf"]]), a_town("marshal", [[8, "guard"]]), 0.0)
		var u: Dictionary = c.sides[0].units[0]
		u.aura_cut = cut
		c.sides[0]._hurt_squad(u, 20.0)
		hurt.append(u.max_hp - u.hp)
	expect(is_equal_approx(hurt[1], hurt[0] * 0.5), "who is guarded takes less damage (%s)" % [hurt])


## Whoever hunts in a pack bites the faster the more bite the same one, whatever kind he is.
func check_pack() -> void:
	var g: Dictionary = D.stats("wolf").passive.gang
	for who: String in ["wolf", "bat"]:
		var was: Variant = D.UNITS[who].get("passive")
		D.UNITS[who].passive = {"gang": g}
		var c := a_clash(a_town("marshal", [[8, who], [7, who]]), a_town("marshal", [[8, "mammoth"]]), 0.0)
		var s: RefCounted = c.sides[0]
		var u: Dictionary = s.units[0]
		var got: Array = []
		for n in [0, 1, 3, 7]:
			for i in s.units.size():
				s.units[i].target = 1000002
				s.units[i].cd = 0.5 if i <= n else 0.0
			got.append(s.unit_stat(u, "rate") / D.stats(who).rate - 1.0)
		expect(is_zero_approx(got[0]) and is_equal_approx(got[1], g.rate) and is_equal_approx(got[2], g.rate * 3) and is_equal_approx(got[3], g.most), "a %s bites faster in a pack (%s)" % [who, got])
		if was == null:
			D.UNITS[who].erase("passive")
		else:
			D.UNITS[who].passive = was


## Players read health, shields and energy in fives: of every house at every level, wherever it comes up, and of whoever is spawned in
## a fight, whatever it costs.
func check_even() -> void:
	var odd := {}
	var note := func(what: String, all: Array) -> void:
		if all.any(func(x: float) -> bool: return fmod(x, 5.0) != 0.0):
			odd[what] = all
	note.call("energy", [D.ENERGY.start, D.ENERGY.max])
	var young := {}
	for k: String in R.HOUSES:
		for moded in [false, true]:
			var s := D.stats(k, moded)
			var p: Dictionary = s.get("passive", {})
			note.call(k + " costs", [p.get("consume", {}).get("energy", 0.0), p.get("consume", {}).get("hp", 0.0), p.get("consume", {}).get("below", 0.0)])
			for a: Dictionary in D.spells(s):
				note.call("%s's %s" % [k, a.name], [a.get("energy", 0.0), a.get("drain", 0.0) if a.has("soak") else 0.0, a.get("soak", 0.0)])
			for of: Dictionary in [p.get("spawn", {}), p.get("sow", {})] + D.spells(s):
				var who: String = of.get("sows", of.get("kind", ""))
				if D.UNITS.has(who):
					young[who] = true
		for level in range(1, R.LEVELS + 1):
			var c := a_clash(a_town("beasts", [[0, k, level], [8, k, level]]), a_town("marshal", [[8, "guard"]]), 0.0)
			for u: Dictionary in c.sides[0].units:
				note.call("%s %d" % [k, level], [u.hp, u.max_hp, u.max_bark, u.energy])
				expect(u.max_hp >= 5.0, "%s has health" % k)
	expect(young.size() >= 3, "some units spawn others (%s)" % [young.keys()])
	for k: String in young:
		for level in range(1, R.LEVELS + 1):
			var s: RefCounted = a_clash(a_town("marshal", [[8, "guard"]]), a_town("marshal", [[8, "guard"]]), 0.0).sides[0]
			var u: Dictionary = s._add_unit(k, s.units[0].pos, level)
			note.call("%s %d" % [k, level], [u.hp, u.max_hp, u.max_bark, u.energy])
	for level in range(1, R.LEVELS + 1):
		var c := a_clash(a_town("marshal", [[4, "bulb"], [8, "thornblade", level]]), a_town("marshal", [[8, "guard"]]), 0.0)
		var s: RefCounted = c.sides[0]
		var x: Dictionary = s.units[-1]
		s.units[0].energy = 100.0
		s._set_down(x, s.units[0].pos)
		expect(s.cast(s.units[0].id, Vector2.ZERO, x.id, 1), "a mirage to count")
		note.call("a mirage of level %d" % level, [s.units[-1].hp, s.units[-1].max_bark])
	expect(odd.is_empty(), "health, shields and energy are multiples of 5 (%s)" % odd)


## Storms on the same spot do not add up.
func check_storms() -> void:
	var lost: Array = []
	for n in [1, 3]:
		var c := a_clash(a_town("marshal", [[8, "guard"]]), a_town("marshal", [[8, "mammoth"]]), 0.1)
		var b: Dictionary = c.sides[1].units[0]
		for i in n:
			c.sides[0].zones.append({"kind": "storm", "pos": b.pos, "radius": 6.0, "dps": 50.0, "t": 2.0, "slow": 0.0})
		for i in D.TICK_HZ:
			c.step()
		lost.append(b.max_hp - b.hp)
	expect(lost[0] > 0.0 and is_equal_approx(lost[0], lost[1]), "three storms on one spot hurt as much as one (%s)" % [lost])


## The fire of our side goes on for so many seconds, while nobody moves or attacks.
func let_burn(c: Clash, seconds: float) -> void:
	for i in int(seconds * D.TICK_HZ):
		for s: RefCounted in c.sides:
			s.open_tick()
		c._watch()
		c.sides[0].shoot()


## Damage of a spell is dealt in full, whoever is hit and detected or not; that of an attack is not (docs/units/kits.md).
func check_spells() -> void:
	var here := Vector2(20.0, 9.5)
	var there := Vector2(25.0, 9.5)
	# `kind` alone on the land with a Sporecaller's rain on him. Gives [health and shield lost, what the rain deals, whether he was detected].
	var rained := func(kind: String, who: String, before: Callable, armed := false) -> Array:
		var c := a_clash(a_town("copyvine", [[4, "sporecaller"]]), a_town(who, [[8, kind], [0, "mammoth"]] if kind != "mammoth" else [[8, kind]]), 0.0)
		var s: RefCounted = c.sides[0]
		var u: Dictionary = s.units[0]
		var x: Dictionary = of_kind(c.sides[1], kind)
		for v: Dictionary in s.units:
			s._set_down(v, here)
		for v: Dictionary in c.sides[1].units:
			c.sides[1]._set_down(v, there if v == x else Vector2(50.0, 9.5))
		x.max_hp = 1e4
		x.hp = 1e4
		c.sides[1]._passives()
		before.call(x)
		c._watch()
		var seen: bool = not c.sides[1].undetected(x)
		var had: float = x.hp + x.bark
		if armed: # an attack that would do as much
			s.shots.append({"kind": "sporecaller", "pos": there, "from": here, "to": there, "target": x.id, "dmg": 30.0, "edge": {}, "splash": 1.0, "t": 0.0, "flight": 0.1, "lob": false})
			let_burn(c, 0.5)
			return [had - x.hp - x.bark, 30.0, seen]
		u.energy = 100.0
		expect(s.cast(u.id, there, -1, 0), "it rains on a %s" % kind)
		let_burn(c, 4.0)
		return [had - x.hp - x.bark, spell("sporecaller", "storm").dmg * s.rank_power(u), seen]
	var full := func(got: Array) -> bool: return absf(got[0] - got[1]) < got[1] * 0.02
	var as_he_is := func(_x: Dictionary) -> void: pass
	var firm := func(x: Dictionary) -> void: x.firm = 99.0
	var below := func(x: Dictionary) -> void: x.moded = true
	for t: Array in [["rhino", "beasts", as_he_is, true, "armored"], ["bear", "beasts", as_he_is, true, "under a Mammoth's cut"], ["mammoth", "marshal", firm, true, "standing for The Marshal"],
			["nightthorn", "copyvine", as_he_is, false, "in stealth"], ["snapper", "beasts", below, false, "underground"]]:
		var got: Array = rained.call(t[0], t[1], t[2])
		expect(full.call(got) and got[2] == t[3], "rain on a %s who is %s deals all it has (%s)" % [t[0], t[4], got])
		got = rained.call(t[0], t[1], t[2], true)
		expect(got[0] < got[1] * 0.95 and got[2] == t[3] and got[0] > 0.0, "a shot does not (%s, %s)" % [t[0], got])
	var left: Array = []
	var got: Array = rained.call("heartwood", "copyvine", func(x: Dictionary) -> void:
		x.bark = 60.0
		left.append(x))
	expect(full.call(got) and left[0].bark == 0.0 and is_equal_approx(left[0].max_hp - left[0].hp, got[0] - 60.0), "a shield takes it first (%s)" % [got])
	# Every ability that deals damage, whoever has it, on somebody with everything that keeps some off.
	var tried := {}
	for kind: String in R.HOUSES:
		var list := D.spells(D.stats(kind))
		for i in list.size():
			var a: Dictionary = list[i]
			if tried.has(a.name) or not strikes(a):
				continue
			tried[a.name] = true
			for hides: bool in [false, true]:
				var c := a_clash(a_town("marshal", [[4, kind]]), a_town("marshal", [[8, "bat" if a.name == "cling" else "medic" if a.name == "backfire" else "bear"], [0, "guard"]]), 0.0)
				var s: RefCounted = c.sides[0]
				var u: Dictionary = s.units[0]
				var x: Dictionary = c.sides[1].units.filter(func(v: Dictionary) -> bool: return v.kind != "guard")[0]
				for v: Dictionary in s.units:
					s._set_down(v, here)
				for v: Dictionary in c.sides[1].units:
					c.sides[1]._set_down(v, Vector2(50.0, 9.5))
				c.sides[1]._set_down(x, here + Vector2(5.0 if a.get("aim", false) else 2.7, 0.0))
				if a.has("tip"): # of a boss: it leaves him far ahead, and not in the first moments
					c.sides[1]._set_down(x, here + Vector2(a.tip[0] + (1.0 if a.name == "spiral" else 3.0), a.tip[1]))
					c.sides[1].units = [x] # nor for one alone out of many
					s.tick += 1000
				x.merge({"max_hp": 1e5, "hp": 1e5, "aura_armor": 50.0, "aura_cut": 0.5, "firm": 99.0, "murk": 0.5, "murk_until": 1 << 30, "veil": 99.0 if hides else 0.0, "energy": 50.0}, true)
				c._watch()
				s._fill_buckets()
				u.energy = 100.0
				expect(c.sides[1].undetected(x) == hides and s._use(u, x.pos, i), "%s is cast" % a.name)
				var much: float = a.get("dmg", a.get("dps", 0.0) * a.get("burn", 0.0)) * s.rank_power(u) * (50.0 if a.name == "backfire" else 1.0)
				if a.name == "oil":
					let_burn(c, 1.0)
					s.zones[0].lit = true
					s.zones[0].t = a.burn
				if a.name == "harpoon": # he has to get there
					for n in 60:
						s._passives()
				let_burn(c, 9.0)
				expect(full.call([1e5 - x.hp, much]), "%s deals %s of %s%s" % [a.name, 1e5 - x.hp, much, " to an undetected one" if hides else ""])
	expect(tried.size() >= 11, "all of them are tried (%s)" % [tried.keys()])
	# So does what is aimed at one body.
	for hides: bool in [false, true]:
		var c := a_clash(a_town("marshal", [[4, "marksman"]]), a_town("marshal", [[8, "nightthorn"]]), 0.0)
		var s: RefCounted = c.sides[0]
		s._set_down(s.units[0], here)
		c.sides[1]._set_down(c.sides[1].units[0], there)
		c.sides[1].units[0].seen = 0.0 if hides else 9.0
		c._watch()
		s._fill_buckets()
		s.units[0].energy = 100.0
		expect(c.sides[1].undetected(c.sides[1].units[0]) == hides and s._use(s.units[0], there, 1), "a snipe takes an undetected target too")
	# Whoever falls to it undetected is counted as any other.
	var c := a_clash(a_town("beasts", [[4, "mammoth"]]), a_town("marshal", [[8, "snapmine"], [0, "guard"]]), 0.0)
	var mine := of_kind(c.sides[1], "snapmine")
	c.sides[0]._set_down(c.sides[0].units[0], here)
	for v: Dictionary in c.sides[1].units:
		c.sides[1]._set_down(v, here + Vector2(2.7, 0.0) if v == mine else Vector2(50.0, 9.5))
	mine.merge({"moded": true, "mode_to": true, "hp": 1.0}, true)
	c._watch()
	expect(c.sides[1].undetected(mine) and c.sides[0]._use(c.sides[0].units[0], here, 0), "it stomps on an undetected one")
	for s: RefCounted in c.sides:
		s._reap()
	expect(c.sides[0].kills == 1 and not mine in c.sides[1].units, "who falls undetected is counted")
	expect(D.stats("snapmine", true).spell and strikes(spell("cruiser", "yamato")) and not strikes(spell("bulb", "mirage")) and not strikes(D.stats("howitzer").mode), "a pit's coal is a spell, a mirage and the Howitzer's mode deal none")
	# Players find that out by themselves: it is told nowhere.
	var texts: Array = [FileAccess.get_file_as_string("res://data/rounds/packs.json"), FileAccess.get_file_as_string("res://data/rounds/commanders.json"), FileAccess.get_file_as_string("res://data/rounds/texts.json")]
	for kind: String in R.HOUSES:
		texts.append(Words.about(kind))
		for a: Dictionary in D.spells(D.stats(kind)):
			texts.append(Words.ability(a, kind))
	expect(not texts.any(func(t: String) -> bool: return "gnores armor" in t or "gnores stealth" in t), "that spells ignore armor and stealth is said nowhere")


## Whether an ability or mode deals damage as a spell does.
func strikes(a: Dictionary) -> bool:
	var hits: Dictionary = a.get("set", a)
	return a.name != "sew" and (not a.has("set") or hits.has("spell")) and (hits.has("dmg") or hits.has("dps"))


## Gives a kind these abilities, or its own back with none: as if they stood in its pack.
func deal(kind: String, list: Array) -> void:
	var s: Dictionary = D.UNITS[kind]
	if not s.has("own"):
		s.own = [s.get("abilities"), s.get("ability")]
	for i in 2:
		var key: String = ["abilities", "ability"][i]
		var now: Variant = s.own[i] if list.is_empty() else list if i == 0 else list[0]
		if now == null:
			s.erase(key)
		else:
			s[key] = now
	for known: Dictionary in [D._casters, D._shams, D._moded, Clash.ClashSide._hurts, Clash.ClashSide._dangers, Clash.Mission._ticks]:
		known.clear()


func spell(kind: String, name: String) -> Dictionary:
	return D.spell(D.stats(kind), name)


## Two armies that live for ever, `who` among ours with a full bar. `look` is asked after every tick, until it says true or `seconds` are over.
func a_brawl(who: String, theirs: Array, seconds: float, look: Callable) -> bool:
	var c := a_clash(a_town("marshal", [[4, who], [8, "bear"], [7, "ironbark"]]), a_town("marshal", theirs), 0.0)
	for s: RefCounted in c.sides:
		for u: Dictionary in s.units:
			u.energy = 100.0
			if u.kind == who and s == c.sides[0]:
				u.max_hp = 1e4
	for i in int(seconds * D.TICK_HZ):
		for s: RefCounted in c.sides:
			s.events.clear()
			for u: Dictionary in s.units:
				u.hp = u.max_hp
				u.bark = u.max_bark
		c.step()
		if look.call(c):
			return true
	return false


## Every ability of a caster does what it does whoever has it: a wall of another pack, and a flyer (docs/units/kits.md).
func check_dealt() -> void:
	var here := func(c: Clash) -> RefCounted: return c.sides[0]
	var marked := func(c: Clash, mark: String) -> bool: return c.sides[0].shades.values().any(func(b: Dictionary) -> bool: return b.get(mark, 0.0) > 0.0)
	var lies := func(c: Clash, kind: String) -> bool: return c.sides[0].zones.any(func(z: Dictionary) -> bool: return z.kind == kind)
	var told := func(c: Clash, type: String, kind := "") -> bool: return c.sides[0].events.any(func(e: Dictionary) -> bool: return e.type == type and (kind == "" or e.kind == kind))
	var works := {
		"fungus": func(c: Clash) -> bool: return marked.call(c, "pin"),
		"leash": func(c: Clash) -> bool: return c.sides[1].taken.size() == 1,
		"sprout": func(c: Clash) -> bool: return here.call(c).units.filter(func(u: Dictionary) -> bool: return u.kind == "sporeling").size() >= int(spell("sporecap", "sprout").n),
		"nuke": func(c: Clash) -> bool: return told.call(c, "boom", "nuke"),
		"deadeye": func(c: Clash) -> bool: return told.call(c, "deadeye"),
		"blackout": func(c: Clash) -> bool: return told.call(c, "boom", "blackout") and c.sides[1].units.any(func(u: Dictionary) -> bool: return u.max_bark > 0.0 and u.bark == 0.0 or u.energy < 1.0),
		"storm": func(c: Clash) -> bool: return lies.call(c, "storm"),
		"backfire": func(c: Clash) -> bool: return told.call(c, "cast") and c.sides[1].units.any(func(u: Dictionary) -> bool: return u.energy < 1.0 and u.hp < u.max_hp) or c.sides[1].events.any(func(e: Dictionary) -> bool: return e.type == "down" and e.kind == "medic"),
		"abduct": func(c: Clash) -> bool: return told.call(c, "fling") and marked.call(c, "fetched"),
		"haze": func(c: Clash) -> bool: return c.sides[1].units.any(func(u: Dictionary) -> bool: return not u.air and D.stats(u.kind).range > 1.0 and c.sides[1].reach(u, D.stats(u.kind)) == spell("mosquito", "haze").range),
		"cling": func(c: Clash) -> bool: return lies.call(c, "cling") and c.sides[1].units.any(func(u: Dictionary) -> bool: return u.kind == "bat" and u.hp < u.max_hp),
		"build": func(c: Clash) -> bool: return here.call(c).turrets.any(func(t: Dictionary) -> bool: return t.kind == "autogun"),
		"jam": func(c: Clash) -> bool: return c.sides[1].units.any(func(u: Dictionary) -> bool: return D.stats(u.kind).weight == "heavy" and c.sides[1].silenced(u) and c.sides[1].shut_off(u)),
		"corrode": func(c: Clash) -> bool: return c.sides[1].units.any(func(u: Dictionary) -> bool: return c.sides[1].frail(u) == spell("hacker", "corrode").armor),
		"rampart": func(c: Clash) -> bool: return here.call(c).turrets.any(func(t: Dictionary) -> bool: return t.kind == "stone"),
		"mirage": func(c: Clash) -> bool: return here.call(c).units.filter(func(u: Dictionary) -> bool: return u.has("sham")).size() >= int(spell("bulb", "mirage").n),
		"stasis": func(c: Clash) -> bool: return lies.call(c, "stasis"),
		"lull": func(c: Clash) -> bool: return marked.call(c, "doze"),
		"reveal": func(c: Clash) -> bool: return marked.call(c, "spotted") and marked.call(c, "expose_t"),
	}
	var seen := {}
	for from: String in ["sporecap", "marksman", "sporecaller", "mosquito", "hacker", "bulb", "snapvine", "drowsebell"]:
		for a: Dictionary in D.spells(D.stats(from)):
			seen[a.name] = true
			for who: String in ["guard", "bat"]:
				deal(who, [a])
				expect(a_brawl(who, [[4, "medic"], [5, "sapper"], [6, "archer"], [8, "thornblade"], [7, "rhino"], [3, "bat"]], 14.0, works[a.name]), "a %s with %s uses it, and it works" % [who, a.name])
				expect(Words.ability(a, who) != "" and not "{" in Words.ability(a, who) and Words.ability_icon(a) != "icon_nova", "%s has its words and its picture on a %s" % [a.name, who])
				deal(who, [])
	expect(seen.size() == works.size() and seen.keys().all(func(k: String) -> bool: return works.has(k)), "all of them are tried (%s)" % [seen.keys()])
	expect(D.spells(D.stats("guard")).is_empty(), "and nobody keeps what was lent")


## Three abilities on one unit: one bar for all, a cooldown of its own for each, and all of them come to be used.
func check_three() -> void:
	deal("bear", [spell("sporecap", "fungus"), spell("hacker", "jam"), spell("snapvine", "reveal")])
	var used := {}
	var fine := [true]
	a_brawl("bear", [[4, "archer"], [5, "sapper"], [8, "mammoth"], [7, "rhino"], [6, "conscript"]], 50.0, func(c: Clash) -> bool:
		for e: Dictionary in c.sides[0].events:
			if e.type == "cast" and e.kind == "bear":
				used[e.ability] = true
				var u: Dictionary = c.sides[0].find(e.id)
				var i := ["fungus", "jam", "reveal"].find(e.ability)
				fine[0] = fine[0] and u.energy <= 100.0 - float(D.spells(D.stats("bear"))[i].energy) + 0.2 and c.sides[0].wait_of(u, i) > 0.9 and c.sides[0].wait_of(u, (i + 1) % 3) <= 0.9
		fine[0] = fine[0] and c.sides[0].units.all(func(u: Dictionary) -> bool: return u.energy >= 0.0)
		return used.size() == 3)
	expect(used.size() == 3 and fine[0], "one unit uses three abilities out of one bar (%s)" % [used.keys()])
	deal("bear", [])


## Many casters at once do not spend the same ability on the same body, nor on the same spot.
func check_same_target() -> void:
	for x: Array in [["hacker", "jam", "mammoth"], ["mosquito", "cling", "storm_lotus"], ["sporecap", "fungus", "guard"], ["mosquito", "haze", "archer"], ["sporecaller", "storm", "guard"]]:
		deal("conscript", [spell(x[0], x[1])])
		var most := [0]
		a_brawl("conscript", [[8, x[2]]], 9.0, func(c: Clash) -> bool:
			most[0] = maxi(most[0], c.sides[0].events.filter(func(e: Dictionary) -> bool: return e.type == "cast" and e.ability == x[1]).size())
			for z: Dictionary in c.sides[0].zones:
				var near: Array = c.sides[0].zones.filter(func(o: Dictionary) -> bool: return o.kind == z.kind and o.pos.distance_to(z.pos) < z.radius * 0.5)
				most[0] = maxi(most[0], near.size())
			return false)
		expect(most[0] == 1, "twelve with %s waste none on one %s (%d at once)" % [x[1], x[2], most[0]])
		deal("conscript", [])


## Whoever is led astray fights for the other side, and is given back as he is when the time is up or his captor is gone. If he falls there, he
## has fallen, with all that his commander makes of it; and nobody has lost while one of his is only led astray.
func check_leash() -> void:
	var a := spell("sporecap", "leash")
	for how: String in ["time", "captor", "stun", "falls", "last", "alone"]:
		var c := a_clash(a_town("marshal", [[0, "sporecap"], [8, "guard"]]), a_town("stoker", [[0, "archer"], [8, "bear"]]), 0.0)
		var s: RefCounted = c.sides[0]
		var t: RefCounted = c.sides[1]
		var u: Dictionary = s.units.filter(func(v: Dictionary) -> bool: return v.kind == "sporecap")[0]
		var x: Dictionary = t.units.filter(func(v: Dictionary) -> bool: return v.kind == "bear")[0]
		for v: Dictionary in s.units:
			v.energy = 0.0 # nobody casts by himself
		u.energy = 100.0
		s._set_down(u, x.pos + Vector2(-5.0, 0.0))
		x.hp = x.max_hp * 0.5
		var share: float = t.army_share()
		c.step()
		expect(s.cast(u.id, Vector2.ZERO, x.id, 1) and t.taken == [x] and not x in t.units, "a bear is led astray")
		var p: Dictionary = s.units[-1]
		expect(p.kind == "bear" and p.has("expires") and absf(p.hp / p.max_hp - 0.5) < 0.05 and not s.cast(u.id, Vector2.ZERO, t.units[0].id, 1), "it stands on our side as it was, and its captor has his hands full")
		expect(absf(t.army_share() - share) < 0.05 and t.stands() and not t.routed(), "it still counts for its own side")
		match how:
			"captor":
				s._hurt_squad(u, INF)
			"stun":
				t.shades[u.id].stun = 0.5
			"falls":
				s._hurt_squad(p, INF)
			"last":
				for v: Dictionary in t.units:
					t._hurt_squad(v, INF)
			"alone":
				for v: Dictionary in s.units:
					if v.id != p.id:
						s._hurt_squad(v, INF)
		var ticks := 0
		while not t.taken.is_empty() and ticks < 400 and not c.decided:
			c.step()
			ticks += 1
		if how == "falls":
			expect(t.taken.is_empty() and not x in t.units and t.husks.any(func(h: Dictionary) -> bool: return h.kind == "bear"), "a bear that falls on the wrong side leaves the Stoker his shell")
			continue
		expect(x in t.units and t._ids.has(x.id) and not s.units.any(func(v: Dictionary) -> bool: return v.id == p.id) and x.hp > 0.0 and x.hp <= x.max_hp * 0.6, "it comes back as it is (%s)" % how)
		if how == "time":
			expect(absf(ticks - a.time * D.TICK_HZ) <= 3, "after %s s (%d ticks)" % [a.time, ticks])
		elif how != "last":
			expect(ticks <= 3, "at once (%s, %d ticks)" % [how, ticks])
		if how == "last":
			expect(not c.decided or c.result != 1, "nobody has lost whose last one is only led astray")
		if how == "alone":
			expect(c.decided and c.result == -1 or not s.stands(), "whoever has only somebody else's left has lost")
	# The last one of a side is not taken at all.
	var c := a_clash(a_town("marshal", [[0, "sporecap"]]), a_town("marshal", [[8, "mammoth"]]), 0.1)
	expect(not c.sides[0].can_take(c.sides[0].units[0], a, c.sides[0].bugs[0]), "the last one is not led astray")


## Who is shut off neither moves, attacks nor casts, and sends nobody out; it ends. A fog takes the reach of who stands in it, not of who flies.
func check_shut_off() -> void:
	var c := a_clash(a_town("marshal", [[8, "guard"]]), a_town("marshal", [[4, "nest"], [8, "ironbark"]]), 0.5)
	var s: RefCounted = c.sides[0]
	var t: RefCounted = c.sides[1]
	for u: Dictionary in t.units:
		s.shades[u.id].jam = 2.0
	var was: Array = t.units.map(func(u: Dictionary) -> Vector2: return u.pos)
	var n: int = t.units.size()
	for i in 50:
		c.step()
	expect(t.units.size() == n and range(n).all(func(i: int) -> bool: return t.units[i].pos.distance_to(was[i]) < 0.5) and t.shots.is_empty(), "whoever is shut off stands still and sends nobody out")
	for i in 200:
		c.step()
	expect(t.units.size() > n, "and is himself again after it")
	c = a_clash(a_town("marshal", [[8, "guard"]]), a_town("marshal", [[4, "sapper"], [8, "bat"]]), 0.1)
	t = c.sides[1]
	c.sides[0].zones.append({"kind": "haze", "pos": Vector2(t.size) / 2.0, "radius": 60.0, "far": 0.5, "t": 1.0, "time": 1.0})
	c.step()
	c.step()
	var far := func(kind: String) -> float: return t.reach(t.units.filter(func(u: Dictionary) -> bool: return u.kind == kind)[0], D.stats(kind))
	expect(far.call("sapper") == 0.5 and far.call("bat") == D.stats("bat").range, "a fog blinds who stands in it, not who flies")
	for i in 45:
		c.step()
	expect(far.call("sapper") == D.stats("sapper").range, "and lifts again")
	# A sniper hit hard loses his aim.
	for hurt: bool in [false, true]:
		c = a_clash(a_town("marshal", [[0, "marksman"], [8, "guard"]]), a_town("marshal", [[8, "bear"]]), 0.1)
		s = c.sides[0]
		var u: Dictionary = s.units.filter(func(v: Dictionary) -> bool: return v.kind == "marksman")[0]
		var x: Dictionary = c.sides[1].units[0]
		s._set_down(u, x.pos + Vector2(-8.0, 0.0))
		c.step()
		expect(s.cast(u.id, Vector2.ZERO, x.id, 1) and s.busy(u), "a sniper takes aim, and does nothing else meanwhile")
		if hurt:
			s._hurt_squad(u, u.max_hp * 0.5, {}, true)
		var hit := false
		for i in 60:
			s.events.clear()
			c.step()
			hit = hit or s.events.any(func(e: Dictionary) -> bool: return e.type == "deadeye")
		expect(hit != hurt, "he fires unless he is hit hard")


## A mirage does no harm, takes more, is feared like the real one, and is nobody once the real ones are gone.
func check_mirages() -> void:
	var a := spell("bulb", "mirage")
	var c := a_clash(a_town("marshal", [[4, "bulb"], [8, "rhino"]]), a_town("marshal", [[8, "archer"]]), 0.1)
	var s: RefCounted = c.sides[0]
	var u: Dictionary = s.units.filter(func(v: Dictionary) -> bool: return v.kind == "bulb")[0]
	var x: Dictionary = s.units.filter(func(v: Dictionary) -> bool: return v.kind == "rhino")[0]
	u.energy = 100.0
	s._set_down(u, x.pos + Vector2(-2.0, 0.0))
	expect(s.cast(u.id, Vector2.ZERO, x.id, 1), "a bulb makes mirages")
	var twins: Array = s.units.filter(func(v: Dictionary) -> bool: return v.has("sham"))
	expect(twins.size() == int(a.n) and absf(twins[0].max_hp - x.max_hp * a.hp) <= R.EVEN / 2.0, "two rhinos who are none")
	c.step()
	var t: RefCounted = c.sides[1]
	var foe: Dictionary = t.units[0]
	expect(t.danger(foe, t.shades[twins[0].id]) == t.danger(foe, t.shades[x.id]), "nobody sees which is which")
	var lost: Array = [x, twins[0]].map(func(v: Dictionary) -> float:
		v.max_hp = 1e5
		v.hp = 1e5
		s._hurt_squad(v, 103.0)
		return 1e5 - v.hp)
	expect(lost[1] > lost[0] * a.more, "a mirage is hit harder (%s)" % [lost])
	for v: Dictionary in s.units.duplicate():
		if not v.has("sham"):
			s._hurt_squad(v, INF)
	for v: Dictionary in t.units:
		v.dmg_seen = v.hp
	c.step()
	expect(not s.stands() and c.decided and c.result == -1, "mirages alone hold nothing")
	c = a_clash(a_town("marshal", [[8, "rhino"], [4, "archer"]]), a_town("marshal", [[8, "bear"]]), 0.0)
	s = c.sides[0]
	for v: Dictionary in s.units:
		v.form = D.sham(v.kind)
		v.sham = 2.0
		v.hp = 1e5
	for i in 300:
		c.step()
	expect(c.sides[1].units.all(func(v: Dictionary) -> bool: return v.hp == v.max_hp), "a mirage does no harm")


## A Bloodsucker drinks early, and only from who can spare it.
func check_drinks() -> void:
	var c := a_clash(a_town("marshal", [[4, "mosquito"], [8, "bear"], [7, "archer"]]), a_town("marshal", [[8, "guard"]]), 0.0)
	var s: RefCounted = c.sides[0]
	var by := func(kind: String) -> Array: return s.units.filter(func(u: Dictionary) -> bool: return u.kind == kind)
	for u: Dictionary in by.call("mosquito"):
		s._set_down(u, by.call("bear")[0].pos)
		u.energy = 30.0
	for u: Dictionary in by.call("bear").slice(1):
		u.hp = u.max_hp * 0.4
	for u: Dictionary in by.call("archer"):
		s._set_down(u, by.call("bear")[0].pos)
	s._passives()
	expect(by.call("mosquito").any(func(u: Dictionary) -> bool: return u.energy > 35.0) and by.call("bear")[0].hp < by.call("bear")[0].max_hp, "it drinks from a healthy ally")
	expect(by.call("bear").slice(1).all(func(u: Dictionary) -> bool: return u.hp >= u.max_hp * 0.4) and by.call("archer").all(func(u: Dictionary) -> bool: return u.hp == u.max_hp), "and leaves the hurt and the frail alone")


## Whoever has nobody left loses, and the clock ends what would never end.
func check_ends() -> void:
	unshelve()
	var c := Clash.new()
	c.open(a_town("marshal", range(4).map(func(i: int) -> Array: return [i + 5, "bear", 2])), a_town("marshal", [[8, "guard"]]), 1)
	expect(c.finish() == 1 and c.left() > 0.0 and not c.sides[1].stands() and c.sides[0].stands(), "an army without anybody left has lost (%.0f s left)" % c.left())
	c = Clash.new()
	c.open(a_town("marshal", [[8, "medic"]]), a_town("marshal", [[8, "medic"]]), 1)
	expect(c.finish() == 0 and c.left() > R.FIGHT - 1.5, "two sides who cannot hurt anybody draw at once")
	c = a_clash(a_town("marshal", [[8, "guard"]]), a_town("marshal", [[8, "moth"]]), 0.0) # it flies, and they cannot reach it
	for x: RefCounted in c.sides:
		for u: Dictionary in x.units:
			u.max_hp = 1e6
			u.hp = 1e6 if x.seat == 1 else 1e4
	c.finish()
	expect(c.left() == 0.0, "the clock ends what would never end")
	expect(c.sides[0].share() < c.sides[1].share() and c.result == -1, "with less health left one loses then")
	# Everybody has to go: supports and those who are only there for a while too. A gun that is left holds nothing.
	for last: String in ["medic", "gazer", "borrowed", "gun"]:
		c = a_clash(a_town("marshal", [[8, "archer"]]), a_town("marshal", [[8, last if D.UNITS.has(last) else "guard"]]), 0.5)
		var s: RefCounted = c.sides[1]
		if last == "borrowed":
			for u: Dictionary in s.units:
				u.expires = 9.0
		elif last == "gun":
			s.units.clear()
			s.turrets.append({"id": s._id(), "kind": "autogun", "pos": Vector2(30, 9.5), "hp": 200.0, "max_hp": 200.0, "cd": 0.0, "life": 14.0, "max_life": 14.0, "aim": 0.0, "firing": false, "beam": Vector2.ZERO, "room": 0, "plinth": false, "owner": -1, "power": 1.0})
		c.step()
		if last == "gun":
			expect(c.over() and c.result == 1 and s.share() == 0.0, "with only a gun left it is over at once, and the bar is empty")
			continue
		expect(not c.over() and s.share() > 0.0, "%s left: it is not over, and the bar is not empty" % last)
		c.finish()
		expect(c.result == 1 and not s.stands() and s.share() == 0.0 and c.left() > 0.0, "it is once that is gone too (%s, %.2f left, %.0f s)" % [last, s.share(), c.left()])
	c = a_clash(a_town("marshal", [[8, "archer"]]), a_town("marshal", [[8, "watchpod"]]), 0.0)
	expect(c.finish() == 1 and c.left() > 0.0, "nor does hiding save the last ones")
	# A hero alone goes for the enemy, wherever he is.
	c = a_clash(a_town("shepherd", [], true), a_town("marshal", [[0, "spotter"]]), 0.0)
	expect(c.finish() == 1 and c.sides[0].units[0].pos.x > 15.0, "a hero with nobody left before him goes on by himself")


## Everybody in the pool comes out of a house and takes part.
func check_kinds() -> void:
	var all: Array = R.HOUSES.keys()
	var full := R.COLS * R.ROWS
	for n in range(0, all.size(), full):
		var list: Array = []
		for i in mini(full, all.size() - n):
			list.append([i, all[n + i]])
		var c := Clash.new()
		c.open(a_town("marshal", list), a_town("stoker", [[8, "guard", 2], [7, "sapper", 2], [4, "bear", 2], [5, "archer", 3], [6, "bat"]]), n + 1)
		var came := {}
		var fought := 0.0
		for i in 34 * D.TICK_HZ:
			if c.over():
				break
			c.step()
			for u: Dictionary in c.sides[0].units:
				came[u.kind] = true
			for s in c.sides:
				s.events.clear()
		fought = c.sides[0].kills
		for e: Array in list:
			expect(came.has(e[1]), "%s comes out" % e[1])
		expect(fought > 0.0 or c.over(), "and they fight")


# --- through the screens ---

## Portraits show all of everybody, with the same padding, at any size of the window.
func check_faces() -> void:
	var was := Rich.on
	Rich.enable(true)
	for kind: String in D.UNITS:
		var size := Vector2((Rich.still(kind) as CanvasTexture).diffuse_texture.get_image().get_used_rect().size)
		for side: float in [36.0, 70.0, 105.0, 140.0]: # a tile, and a slot of the shop at 720, 1080 and 1440 lines
			var r := Hud.face_rect(Rect2(0, 0, side, side), size)
			var pad := roundf(side * Hud.EDGE)
			expect(absf(maxf(r.size.x, r.size.y) - (side - pad * 2.0)) <= 1.0 and Rect2(0, 0, side, side).grow(1.0 - pad).encloses(r), "the portrait of %s has the padding of all in %d pixels" % [kind, side])
	Rich.enable(was)


func frames(n: int) -> void:
	for i in n:
		await process_frame


func click_at(at: Vector2, down := true, up := true) -> void:
	var to := root.get_final_transform()
	for press in ([true] if down else []) + ([false] if up else []):
		var move := InputEventMouseMotion.new()
		move.position = to * at
		root.push_input(move)
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = press
		e.position = to * at
		root.push_input(e)
	await frames(2)


func right_click(at: Vector2) -> void:
	for press in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_RIGHT
		e.pressed = press
		e.position = root.get_final_transform() * at
		root.push_input(e)
	await frames(2)


## A press of a key, or a click of a button with a modifier held, as Godot sends them.
func key(code: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.pressed = down
		root.push_input(e)
	await frames(2)


func click_with(at: Vector2, held: String, button := MOUSE_BUTTON_LEFT) -> void:
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = button
		e.set(held + "_pressed", true)
		e.pressed = down
		e.position = root.get_final_transform() * at
		root.push_input(e)
	await frames(2)


func point_at(at: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = root.get_final_transform() * at
	root.push_input(e)
	await frames(2)


func tap_action(screen: Node, action: String) -> void:
	for h: Array in screen._hits:
		if h[1] == action:
			await click_at(h[0].get_center())
			return
	expect(false, "there is a button for %s" % action)


## The library plays on by its own numbers, so before a test changes any the scripts take over (docs/rust.md).
func by_hand(v: Node) -> void:
	if v.duel.get("core") != null:
		v.duel._hand_over("a test")


## Fells the other side, and whoever of it gets up again.
func wipe_out(v: Node) -> void:
	by_hand(v)
	for i in 25 * D.TICK_HZ: # a second wave of the Brood Matron takes its time
		if v.duel.over():
			return
		for u: Dictionary in v.m.rival.units:
			u.hp = 0.0
		v._advance()


## The knob of a slider follows the pointer for as long as it is held, off its row too, and no other one does.
func check_slider() -> void:
	var kept := Settings.path
	Settings.path = "user://rounds_check_slider.cfg"
	var v := View.new()
	root.add_child(v)
	v.menu = true
	v.settings.open = true
	v.settings.tab = "Game"
	await frames(3)
	var zone := func(action: String) -> Vector2:
		for h: Array in v._hits:
			if h[1] == action:
				return h[0].get_center()
		return Vector2.INF
	var send := func(at: Vector2, down: bool, press: bool) -> void:
		var e: InputEventMouse = InputEventMouseButton.new() if press else InputEventMouseMotion.new()
		if press:
			e.button_index = MOUSE_BUTTON_LEFT
			e.pressed = down
		e.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		e.position = root.get_final_transform() * at
		e.global_position = e.position
		Input.parse_input_event(e)
		Input.flush_buffered_events()
	var knob: Vector2 = zone.call("dial:bar_opacity:20")
	var low: Vector2 = zone.call("dial:bar_opacity:12")
	send.call(knob, true, true)
	await frames(2)
	send.call(Vector2(low.x, zone.call("dial:shake:5").y if zone.call("dial:shake:5") != Vector2.INF else low.y - 84.0), true, false)
	await frames(2)
	expect(Settings.get_value("bar_opacity") == 12 and Settings.get_value("shake") == 10, "a held knob follows the pointer over another row (%s, %s)" % [Settings.get_value("bar_opacity"), Settings.get_value("shake")])
	send.call(Vector2(3, 3), true, false)
	await frames(2)
	expect(Settings.get_value("bar_opacity") == 2, "and stops at its end")
	send.call(Vector2(3, 3), false, true)
	await frames(2)
	send.call(zone.call("dial:bar_opacity:15"), false, false)
	await frames(2)
	expect(Settings.get_value("bar_opacity") == 2 and v.settings._held == "", "let go, it stays")
	Settings._values.clear()
	DirAccess.remove_absolute(Settings.path)
	Settings.path = kept
	v.queue_free()
	await frames(2)


## The fog goes on past every window and lets nothing be seen of where the picture ends; the camera does not go there.
func check_land() -> void:
	var v := View.new()
	root.add_child(v)
	await frames(2)
	v.set_process(false)
	var home := Rect2(Vector2.ZERO, Vector2(v.m.size))
	expect(Ambience.LOW.x > 40.0 and (Ambience.SHUT - Ambience.LOW.x) / (Ambience.LOW.y - Ambience.LOW.x) > 1.035, "the fog begins well outside the floor, and is shut where it says")
	for n: String in Arena.ALL:
		v.ambience.open(n, v.m.size, int(v.m.plan.pad))
		var pic := Rect2(Vector2.ZERO, Ambience._tex("arena_%s" % n).get_size())
		var floor_box: Rect2 = v.ambience.floor_box
		expect(pic.encloses(floor_box.grow(Ambience.SHUT)), "the picture of %s goes on until the fog is shut" % n)
		var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Rich.DIR + "maps/arena_%s_things.json" % n))
		var sheet := Rect2(Vector2.ZERO, Ambience._tex("arena_%s_things" % n).get_size())
		expect(plan.cards.all(func(c: Array) -> bool: return sheet.encloses(Rect2(c[0], c[1], c[2], c[3]))) and plan.things.all(func(t: Array) -> bool: return t[0] < plan.cards.size()), "%s has a card for all that stands there" % n)
		expect(not plan.things.any(func(t: Array) -> bool: return floor_box.grow(-TILE_ART).has_point(Vector2(t[1], t[2]))), "and nothing of it stands on the floor")
		expect(Arena.DRIFTS[n].all(func(d: Array) -> bool: return d[0] in Ambience.SHEET and d[1] in Ambience.WAYS) and Arena.FOG[n].size() == 6 and Arena.WIND.has(n), "what drifts there is known")
	for phase: String in ["build", "fight"]:
		v.phase = phase
		for size: Vector2 in [Vector2(1280, 720), Vector2(1280, 960), Vector2(1558, 720), Vector2(1720, 720), Vector2(2560, 720), Vector2(1280, 2276), Vector2(1280, 2560)]:
			v.screen = Rect2(Vector2.ZERO, size)
			v.zoom = v._zoom_out()
			expect(v.zoom >= 0.26 and v.zoom <= 0.3, "it zooms out as far as ever on %s" % size)
			var fog: Rect2 = v.ambience.transform * v.ambience.covered()
			for way: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
				v.pan = way * 1e6
				v._clamp()
				var seen := Rect2(-v.pan / v.zoom, size / v.zoom)
				expect(fog.encloses(seen), "the fog fills a window of %s (%s)" % [size, phase])
				expect(seen.intersects(Rect2(Vector2.ZERO, Vector2(v.m.size) * v.TILE)) and home.grow(0.01).has_point(v.board_at(v._open_view().get_center())), "and the land stays in the middle of it")
	v.queue_free()
	await frames(2)


## The maps live, or stand still: by the setting, with reduced motion and under the pause menu. No fight knows of it.
func check_ambience() -> void:
	var v := View.new()
	root.add_child(v)
	await frames(2)
	var goes_on := func() -> bool:
		var was: float = v.ambience.time
		v._process(0.2)
		return v.ambience.time > was
	var drifts := func() -> bool: return v.ambience._moving.any(func(c: Node2D) -> bool: return c.visible)
	expect(Settings.on("living_maps") and goes_on.call() and drifts.call(), "the maps live unless told otherwise")
	v.menu = true
	expect(not goes_on.call(), "the pause menu stops them")
	v.menu = false
	v.paused = true
	expect(goes_on.call(), "a paused fight does not")
	v.paused = false
	for set_to: Array in [["living_maps", 0], ["motion", "reduced"]]:
		Settings._values[set_to[0]] = set_to[1]
		expect(not goes_on.call() and not drifts.call(), "%s %s stops them, and nothing drifts about" % set_to)
		Settings._values.erase(set_to[0])
	expect(goes_on.call() and drifts.call(), "and they go on again")
	v.ambience.advance(0.1, Vector2.ZERO, 20.0)
	expect(v.ambience.shiver > 0.0, "a heavy blow shakes the trees")
	for i in 20:
		v.ambience.advance(0.1, Vector2.ZERO, 20.0)
	expect(v.ambience.shiver == 0.0, "for a moment, however many follow")
	v.queue_free()
	await frames(2)
	var ends: Array = []
	for lives: int in [0, 1]:
		Settings._values["living_maps"] = lives
		v = View.new()
		root.add_child(v)
		await frames(2)
		v.set_process(false)
		v.run.houses[0] = {"kind": "guard", "makes": "guard", "level": 2, "parts": 1}
		v._go()
		seed(3)
		for i in 90:
			v.duel.step()
			v.ambience.advance(1.0 / 30.0, Vector2(i, 0), 9.0)
		ends.append([v.duel.print_of(), randi()])
		v.queue_free()
		await frames(2)
	Settings._values.erase("living_maps")
	expect(ends[0] == ends[1], "a fight goes the same on a living map, and no dice are thrown for it")


## The keys that select a slot of the shop, and the clicks that buy and place at once.
func check_quick() -> void:
	for who: String in ["marshal", "duplicator"]:
		var v := View.new()
		v.picked = who
		root.add_child(v)
		await frames(3)
		var n := R.plots(v.run.who)
		var slot := func(i: int) -> Vector2: return v.hud.slot_rect(i, v.run.shop.size() + v.run.gifts.size()).get_center()
		var offer := func(kinds: Array) -> void:
			for i in kinds.size():
				v.run.shop[i] = {"kind": kinds[i], "price": R.PRICE}
		offer.call(["guard", "guard", "archer", "wolf", "medic"])
		v.run.copper = 200
		await frames(2)
		if who == "marshal":
			await key(KEY_SPACE)
			await key(KEY_P)
			expect(v.phase == "build" and not v.paused, "Space does nothing while building")
			await point_at(slot.call(4))
			await key(KEY_3)
			expect(v.marked(2) and v.looked_at()[1].kind == "archer" and v.run.houses.is_empty(), "3 selects the third slot, whatever the pointer rests on")
			await key(KEY_KP_1)
			expect(v.marked(0) and not v.marked(1) and not v.marked(2) and v.looked_at()[1].kind == "guard", "the number pad too, and only one is selected, of two alike as well")
			await key(KEY_1)
			expect(v.looked.is_empty() and v.looked_at().is_empty(), "the same key puts it away")
			await point_at(slot.call(3))
			expect(v.looked_at()[1].kind == "wolf", "after which pointing at the shop works as ever")
			v.run.gifts.append({"kind": "puffer", "price": 0})
			v.run.shop[1] = {}
			await point_at(v.screen.get_center())
			await key(KEY_5)
			expect(v.marked(5) and v.looked_at()[1].kind == "puffer", "numbers go by what is seen: a gift is the fifth once one is bought")
			await key(KEY_6)
			await key(KEY_7)
			await key(KEY_0)
			expect(v.marked(5), "a number without a slot does nothing")
			await click_at(slot.call(0))
			expect(v.marked(0) and not v.marked(5), "a click marks its slot like a key")
			await key(KEY_R)
			expect(not v.marked(0) and v.run.houses.is_empty(), "and what is rerolled is selected no more")
			v.run.gifts.clear()
			offer.call(["guard", "guard", "archer", "wolf", "medic"])
			await frames(2)
		offer.call(["guard", "guard", "archer", "archer", "medic"])
		v.rebuild()
		await frames(2)
		var purse: int = v.run.copper
		v._take([])
		await click_with(slot.call(0), "shift")
		await click_with(slot.call(1), "ctrl")
		await click_with(slot.call(2), "meta")
		await click_with(slot.call(3), "ctrl", MOUSE_BUTTON_RIGHT)
		expect(range(R.ROWS).map(func(i: int) -> String: return v.run.houses.get(n - R.ROWS + i, {}).get("kind", "")) == ["guard", "archer", ""] and v.run._copies(n - R.ROWS) == 2 and v.run._copies(n - R.ROWS + 1) == 2, "%s: a Shift, Ctrl or Cmd click, and a right click with Ctrl, buys to the front, top to bottom, and two alike merge: %s" % [who, v.run.houses])
		expect(v.run.copper == purse - 4 * R.PRICE and v.carry.is_empty() and v.looked.is_empty() and v._chosen().is_empty() and v._box.is_empty(), "%s: with nothing in the hand and nothing selected" % who)
		v.run.gifts.clear() # a new level of the Duplicator brings one
		v.run.gifts.append({"kind": "puffer", "price": 0})
		v.run.freeze(4)
		await frames(2)
		purse = v.run.copper
		await click_with(slot.call(5), "shift")
		expect(v.run.houses.get(n - 1, {}).get("kind", "") == "puffer" and v.run.gifts.is_empty() and v.run.copper == purse, "%s: a gift goes to the front too, for nothing" % who)
		await click_with(slot.call(4), "shift")
		expect(v.run.houses.get(n - 2 * R.ROWS, {}).get("kind", "") == "medic", "%s: and a frozen one after it, in the next column" % who)
		v.run.gifts.append({"kind": "buggy", "price": R.PRICE})
		await frames(2)
		purse = v.run.copper
		await click_with(slot.call(5), "shift")
		expect(v.run.houses.get(n - 2 * R.ROWS + 1, {}).get("kind", "") == "buggy" and v.run.copper == purse - R.PRICE and v.run.gifts.is_empty(), "%s: what a new level offers too, at its price" % who)
		v.run.houses.erase(n - 2 * R.ROWS + 1)
		v.run.houses.erase(n - 2)
		offer.call(["buggy", "guard", "guard"])
		v.run.copper = R.PRICE - 1
		v.rebuild()
		await frames(2)
		var was: Dictionary = v.run.houses.duplicate(true)
		await click_with(slot.call(0), "shift")
		expect(v.run.houses == was and v.run.copper == R.PRICE - 1 and v.hud._refused.text == "Not enough copper", "%s: without the copper nothing is bought" % who)
		v.run.copper = 50
		await click_with(slot.call(0), "shift")
		expect(v.run.houses.get(n - 2, {}).get("kind", "") == "buggy", "%s: a gap at the front is filled first" % who)
		for i in n:
			if not v.run.houses.has(i):
				v.run.houses[i] = {"kind": "archer", "makes": "archer", "level": 1, "parts": 1, "paid": 3}
		offer.call(["guard", "wolf", "guard"])
		v.rebuild()
		await frames(2)
		purse = v.run.copper
		await click_with(slot.call(0), "ctrl")
		expect(v.run.houses.size() == n and v.run._copies(n - R.ROWS) == 3 and v.run.copper == purse - R.PRICE, "%s: on a full board it still merges" % who)
		was = v.run.houses.duplicate(true)
		purse = v.run.copper
		var wolf: int = range(3).filter(func(i: int) -> bool: return v.run.slot(i).get("kind", "") == "wolf")[0]
		await click_with(slot.call(wolf), "shift")
		await click_with(slot.call(wolf), "ctrl", MOUSE_BUTTON_RIGHT)
		expect(v.run.houses == was and v.run.copper == purse and v.run.shop[wolf].kind == "wolf" and not v.run.frozen(wolf) and v.hud._refused.text == "Board full", "%s: but without one of its kind nothing happens there" % who)
		await right_click(slot.call(wolf))
		expect(v.run.frozen(wolf), "%s: a plain right click still freezes" % who)
		v.queue_free()
		await frames(2)


## No key of the old modes does anything, in the shop or in a fight, with somebody selected.
func check_keys() -> void:
	var v := View.new()
	root.add_child(v)
	await frames(3)
	v.run.houses = {12: {"kind": "howitzer", "makes": "howitzer", "level": 1, "parts": 1, "paid": 3}, 4: {"kind": "guard", "makes": "guard", "level": 1, "parts": 1, "paid": 3}}
	v.rebuild()
	for fights in [false, true]:
		if fights:
			await key(KEY_ENTER)
			v.opening = 9.0
			v._glide()
			v.paused = true
		await frames(2)
		v._take([v.m.units[0].id])
		var as_is := func() -> Array: return [v.mode, v.selected.duplicate(), v.sites.duplicate(), v.watched, v.zoom, v.pan, v.paused, v.menu, v.phase, v.run.copper, v.groups.duplicate(true), v.m.units.map(func(u: Dictionary) -> Array: return [u.get("order", {}).duplicate(), u.get("moded", false)])]
		var before: Array = as_is.call()
		for code: Key in range(KEY_A, KEY_Z + 1) + [KEY_TAB, KEY_F2, KEY_F3, KEY_F5] + (range(KEY_1, KEY_9 + 1) if fights else []):
			if code == (KEY_P if fights else KEY_R): # pause, and Reroll
				continue
			await key(code)
			expect(as_is.call() == before, "%s does nothing %s" % [OS.get_keycode_string(code), "in a fight" if fights else "in the shop"])
	for way: Array in [[KEY_A, Vector2.RIGHT], [KEY_W, Vector2.DOWN], [KEY_RIGHT, Vector2.LEFT], [KEY_DOWN, Vector2.UP]]:
		var e := InputEventKey.new()
		e.keycode = way[0]
		for down in [true, false]:
			e = e.duplicate()
			e.pressed = down
			Input.parse_input_event(e)
			Input.flush_buffered_events()
			expect(v._scroll_dir() == (way[1] if down else Vector2.ZERO), "held, %s moves the camera" % OS.get_keycode_string(way[0]))
	v.queue_free()
	await frames(2)


## Space stops a fight, and one can look round in it meanwhile.
func check_pause() -> void:
	var v := View.new()
	root.add_child(v)
	await frames(3)
	v.run.houses = {12: {"kind": "guard", "makes": "guard", "level": 1, "parts": 1, "paid": 3}, 4: {"kind": "archer", "makes": "archer", "level": 1, "parts": 1, "paid": 3}}
	v.rebuild()
	await key(KEY_ENTER)
	expect(v.phase == "fight" and not v.paused, "Enter is Ready")
	v.opening = -v.GLIDE * 0.5
	await key(KEY_SPACE)
	var opening: float = v.opening
	var at: Array = [v.zoom, v.pan]
	expect(v.paused and opening < 0.0, "Space pauses while the camera is on its way")
	await frames(5)
	expect(v.opening == opening and [v.zoom, v.pan] == at, "which it then is no more")
	v.zoom *= 1.2
	v._zoom_to = v.zoom
	v.pan += Vector2(-30, 10)
	v._clamp()
	at = [v.zoom, v.pan]
	await frames(3)
	expect(v.opening == opening and v.zoom == at[0] and v.pan.distance_to(at[1]) < 1.0 and not v._way.is_empty(), "the player moves it")
	v._pause()
	v._glide()
	expect(absf(v.zoom - at[0]) < 0.001 and v.pan.distance_to(at[1]) < 1.0, "and it goes on from there")
	for i in 60:
		v._process(0.03)
		if v.duel.sides[0].tick > 20:
			break
	expect(v._way.is_empty() and v.opening >= v.OPENED, "to where it was going")
	await key(KEY_SPACE)
	var tick: int = v.duel.sides[0].tick
	var stood: Array = (v.m.units + v.m.rival.units).map(func(u: Dictionary) -> Vector2: return u.pos)
	var time: float = v._time
	var still := func() -> bool: return v.paused and v.duel.sides[0].tick == tick and v._time == time and (v.m.units + v.m.rival.units).map(func(u: Dictionary) -> Vector2: return u.pos) == stood
	expect(tick > 0, "they fight")
	for i in 10:
		v._process(0.05)
	expect(still.call(), "paused, nothing moves")
	await tap_action(v, "speed:3")
	expect(v.speed == v.SPEEDS[3] and still.call(), "another speed does not start it again")
	await key(KEY_ESCAPE)
	expect(v.menu, "Escape opens the menu")
	await key(KEY_SPACE)
	await key(KEY_ESCAPE)
	expect(not v.menu and still.call(), "and it is paused when one comes back")
	await key(KEY_1)
	await key(KEY_ENTER)
	expect(still.call() and v.looked.is_empty(), "digits and Enter do nothing in a fight")
	var ours: Dictionary = v.m.units[0]
	var ones: Array = v.m.units.filter(func(u: Dictionary) -> bool: return u.kind == ours.kind)
	expect(ones.size() > 1, "there are some alike")
	for i in ones.size():
		ones[i].pos = Vector2(8 + i * 2, 4)
	var foe: Dictionary = v.m.rival.units[0]
	for u: Dictionary in v.m.rival.units:
		u.pos = Vector2(30, 12) if u.id == foe.id else Vector2(24, 4)
	v._was.clear()
	v.duel._watch()
	await frames(2)
	var body := func(x: Dictionary) -> Vector2: return v.hud_at_tile(v._unit_drawn(x))
	await click_at(body.call(ours))
	expect(v.selected == [ours.id] and v.card.seat.has_area(), "a click selects a unit meanwhile")
	await create_timer(0.4).timeout
	await click_at(body.call(ours))
	expect(v.selected == [ours.id], "and a second one, later, is no double click")
	await click_at(body.call(ours))
	expect(v.selected.size() == ones.size(), "but one right after it is")
	await click_at(v.hud_at_tile(Vector2(5, 2)), true, false)
	await click_at(v.hud_at_tile(Vector2(9, 6)), false, true)
	expect(ours.id in v.selected and v.selected.size() < v.m.units.size(), "a box selects those in it")
	await click_at(v.hud_at_tile(Vector2(28, 9)), true, false)
	await click_at(v.hud_at_tile(Vector2(32, 14)), false, true)
	expect(v.selected.is_empty() and v.watched == foe.id, "one round theirs shows one of them")
	var pan: Vector2 = v.pan
	v._zoom_at(v.screen.get_center(), 1.5)
	await frames(3)
	expect(v.pan != pan, "one can zoom")
	expect(v.paused and v.duel.sides[0].tick == tick, "and all the while it stands still")
	v.speed = 1.0
	await key(KEY_P)
	v._process(0.1)
	expect(not v.paused and v.duel.sides[0].tick > tick, "P goes on as well")
	await key(KEY_SPACE)
	await key(KEY_SPACE)
	expect(not v.paused, "and so does Space")
	wipe_out(v)
	v._ending = v.ENDS
	await frames(2)
	await key(KEY_SPACE)
	expect(v.phase == "result" and not v.paused, "Space does not skip the result")
	await key(KEY_ENTER)
	expect(v.phase == "build" and v.run.round == 2, "Enter does")
	await key(KEY_ENTER)
	await key(KEY_SPACE)
	expect(v.phase == "fight" and v.paused, "the next fight can be paused")
	v.restart()
	expect(not v.paused, "and none begins so")
	v.queue_free()
	await frames(2)


func check_view() -> void:
	var kept := Settings.path
	Settings.path = "user://rounds_check_settings.cfg"
	Brief.path = "user://rounds_check_last.cfg"
	DirAccess.remove_absolute(Brief.path)
	var app: Node = load("res://scenes/app.tscn").instantiate()
	root.add_child(app)
	await frames(4)
	var cfg := ConfigFile.new()
	cfg.set_value("last", "commander", "mole")
	cfg.save(Brief.path)
	await tap_action(app.screen, "versus")
	await frames(3)
	expect(app.current == "rounds_brief", "Start opens the heroes")
	var page: Node = app.screen
	var on := func() -> Array: return page._hits.map(func(h: Array) -> String: return h[1])
	expect(R.COMMANDERS.keys().all(func(id: String) -> bool: return "pick:" + id in on.call()) and "start" in on.call(), "all of them, and Start")
	expect(page.picked == R.COMMANDERS.keys()[0], "with the first picked, for whoever was played last has left")
	expect(R.COMMANDERS.values().all(func(c: Dictionary) -> bool: return Rich._info[c.face].n == page.BUST), "their faces are all drawn at one scale")
	for id: String in R.COMMANDERS:
		await tap_action(page, "pick:" + id)
		expect(page.picked == id, "a click picks %s" % id)
	expect(page._hits.all(func(h: Array) -> bool: return page.screen.encloses(h[0])), "and all of it is on the screen")
	for c: Dictionary in R.COMMANDERS.values():
		expect(Ui.lines_of(Words.fill(c.rule, c), page.screen.end.x - page.face_rect(page.ACROSS - 1).end.x - 30.0 - 24.0 - page.EDGE, page.SAID).size() <= 2, "what %s does fits under the name" % c.name)
	var first := "stoker"
	await tap_action(page, "pick:" + first)
	await tap_action(page, "start")
	await frames(4)
	var v: Node = app.screen
	expect(app.current == "rounds" and v.run.who.key == first, "Start starts the run with him")
	await tap_action(v, "r_ready")
	expect(v.phase == "build", "nobody goes without a house")
	var spot := func(i: int) -> Vector2: return v.hud_at_tile(v.m.spot(R.plot_at(i)))
	var purse: int = v.run.copper
	await tap_action(v, "slot:0")
	expect(v.run.houses.is_empty() and v.run.copper == purse, "a click on the shop buys nothing")
	for at: Vector2 in [v.hud.slot_rect(3, R.SHOP).get_center(), v.hud_at_tile(Vector2(1.0, 9.5)), v.hud_at_tile(Vector2(25.5, 9.5)), v.hud.mid_block().get_center()]:
		await click_at(v.hud.slot_rect(0, R.SHOP).get_center(), true, false)
		await click_at(at, false, true)
	expect(v.run.houses.is_empty() and v.run.copper == purse and v.carry.is_empty(), "nor does letting go of it anywhere but over a plot")
	v.run.shop[0].kind = "quillback" # who eats nobody
	await click_at(v.hud.slot_rect(0, R.SHOP).get_center(), true, false)
	await click_at(spot.call(5), false, true)
	expect(v.run.houses.keys() == [5] and v.run.copper == purse - R.PRICE, "over a plot it is bought")
	v.run.shop[1].kind = "wolf" if v.run.houses[5].kind != "wolf" else "guard" # two alike would merge
	await click_at(v.hud.slot_rect(1, R.SHOP).get_center(), true, false)
	await click_at(spot.call(5), false, true)
	expect(v.run.houses.size() == 1 and v.run.copper == purse - R.PRICE, "over a taken one it is not")
	await right_click(v.hud.slot_rect(1, R.SHOP).get_center())
	expect(v.run.frozen(1) and v.run.houses.size() == 1, "a right click freezes a slot")
	var kept_kind: String = v.run.shop[1].kind
	await tap_action(v, "r_reroll")
	expect(v.run.shop[1].kind == kept_kind, "which a reroll leaves alone")
	await right_click(v.hud.slot_rect(1, R.SHOP).get_center())
	expect(not v.run.frozen(1), "and another unfreezes it")
	var stood: Dictionary = v.m.units[-1]
	expect(stood.kind == v.run.houses.values()[0].makes and v.m.turrets.is_empty(), "and its units stand in the formation, the house itself off the land")
	var mid: Rect2 = v.hud.mid_block()
	expect(absf(mid.get_center().x - v.screen.get_center().x) <= 1.0 and mid.size.x <= v.hud.CARD_W, "the box is in the middle of the screen, beside the shop too")
	var fresh := {"hp": 10.0, "max_hp": 10.0, "bark": 5.0, "max_bark": 5.0}
	var worn := fresh.merged({"bark": 1.0}, true)
	for e: Array in [["all", true, true], ["hurt", false, true], ["off", false, false]]:
		Settings._values.hp_bars = e[0]
		expect(v._barred(fresh) == e[1] and v._barred(worn) == e[2], "the bars over units follow the setting (%s)" % e[0])
	Settings._values.erase("hp_bars")
	expect(not v._barred(fresh) and v._barred(worn) and not Settings.on("energy_bars") and not Settings.on("statuses") and not v.kits.marks(), "only the damaged have bars at first, and no energy, statuses or marks beside the bars show")
	Settings._values.statuses = 1
	expect(v.kits.marks(), "the marks come with the statuses")
	Settings._values.erase("statuses")
	for e: int in [2, 20, 8]:
		Settings._values.bar_opacity = e
		v._measure_bars()
		expect(is_equal_approx(v._bar_seen, e / 20.0), "their opacity too (%d)" % e)
	Settings._values.erase("bar_opacity")
	for size in [5, 9, 12, 17, 24]:
		var icon: Texture2D = Sprites.sized("status_slowed", size)
		expect(icon != null and (icon.get_width() == size or size % 12 == 0 and icon.get_width() == 12), "a status is drawn at %d pixels" % size)
	# The pointer fills the box in the shop, elsewhere only a click does.
	var house_at: Vector2 = v.hud_at_tile(v.m.spot(R.plot_at(v.run.houses.keys()[0])))
	var floor_at: Vector2 = v.hud_at_tile(Vector2(1.0, v.m.size.y - 0.5))
	await click_at(floor_at)
	expect(v.looked_at().is_empty(), "a click on the floor puts it away")
	for at: Vector2 in [v.hud.slot_rect(1, R.SHOP).get_center(), floor_at, house_at, v.hud_at_tile(v._unit_drawn(stood))]:
		var move := InputEventMouseMotion.new()
		move.position = root.get_final_transform() * at
		root.push_input(move)
		await frames(2)
		if v.hud.slot_under(at) == 1:
			expect(v.looked_at()[1].kind == v.run.slot(1).kind and v.looked.is_empty() and v.card.seat.has_area(), "pointing at the shop shows what is on offer")
		else:
			expect(v.looked_at().is_empty() and v._chosen().is_empty(), "elsewhere the pointer alone shows nobody")
	for i in R.SHOP:
		if not v.run.slot(i).is_empty():
			await click_at(v.hud.slot_rect(i, R.SHOP).get_center())
			expect(v.looked_at()[1].kind == v.run.slot(i).kind and v.run.houses.size() == 1, "a click shows what is on offer and buys nothing")
	v._take([]) # a selected one of its kind would merge with it
	await click_at(v.hud_at_tile(v._unit_drawn(stood)))
	expect(v.selected == [stood.id] and v.looked.is_empty(), "a click selects a unit in the formation")
	v.rebuild()
	expect(v.selected.size() == 1 and v.m.find(v.selected[0]).get("plot", -1) == stood.plot, "which stays selected when the town changes")
	await click_at(v.hud_at_tile(Vector2(0.1, 0.1)), true, false)
	await click_at(Vector2(v.screen.end.x - 4.0, v.hud_at_tile(Vector2(v.m.size)).y), false, true)
	expect(v.selected.size() == v._ours().size(), "a box selects all it touches")
	expect(v.many(stood) == v._by_plot()[stood.plot].size() and v.unit_tags(stood).all(func(t: String) -> bool: return not t.begins_with("Spawns")), "how many a house sends is with its numbers, not a tag")
	await click_at(v.hud_at_tile(v.m.spot(R.plot_at(v.run.houses.keys()[0])) - Vector2(1.85, 1.85)))
	expect(v.selected.is_empty() and v.looked_at()[1].plot == v.run.houses.keys()[0], "a click on a plot beside its units shows who is in it")
	await frames(2)
	expect(v.card.seat.has_area() and v.hud.mid_block().encloses(v.card.seat) and v.hud._tip.is_empty(), "with no tooltip")
	for k: String in R.HOUSES:
		v.looked = {"kind": k, "level": 1}
		var got: Array = v.looked_at()
		v.with_side(got[0], func() -> void:
			var names: Array = v.card.squares_of(got[1]).map(func(q: Dictionary) -> String: return q.name)
			expect(v._fades(got[1]) == D.stats(k).get("passive", {}).get("hidden", false), "%s is half transparent in the shop phase if it has stealth" % k)
			var wide := 0.0
			for t: String in v.unit_tags(got[1]) + ["Lv. 2", "2/3 to Lv. 3"]:
				wide += Ui.text_w(t, Ui.TINY) + 16.0
			expect(wide <= v.card.seat.size.x - v.card.TEXT_X - 14.0 - v.card.aside, "%s has room for its tags" % k)
			expect(Ui.lines_of(v.says(k), v.card.aside - 26.0, v.card.SAID).size() <= 5, "%s has room for its words: shorten its `says` in texts.json" % k)
			expect(v.card.left_of(got[1]).size() == 1 + int(got[1].max_bark > 0.0) + int(v.card._cost(got[1]) > 0.0), "%s has its health, shield and energy under its picture" % k)
			expect("Defense" in names and ("Attack" in names or "Healing" in names or "Ability" in names or D.stats(k).has("abilities")), "%s has its numbers under squares: %s" % [k, names])
			expect(not D.stats(k).has("abilities") or D.spells(D.stats(k)).all(func(a: Dictionary) -> bool: return Words.ability_name(a.name, k) in names), "%s has a square for each ability: %s" % [k, names])
			var n: Dictionary = v.card.numbers(got[1])
			expect(n.has_all(["hp", "armor", "speed"]) and n.values().all(func(x: Dictionary) -> bool: return v.card.parts_of(x)[2] == 0), "%s as it is bought has nothing in brackets: %s" % [k, n.values().map(v.card.said_of)])
			expect(v.card.squares_of(got[1]).all(func(q: Dictionary) -> bool: return not "From:" in q.tip), "%s has nothing from anybody" % k)
			var tips := "\n".join(v.card.squares_of(got[1]).map(func(q: Dictionary) -> String: return q.tip))
			expect(n.values().all(func(x: Dictionary) -> bool: return "%s: %s" % [x.name, v.card.said_of(x)] in tips), "%s has every number under a square" % k)
			var last: float = v.card.TEXT_X + names.size() * (v.card.SQUARE + 6.0)
			expect(last <= v.card.seat.size.x - v.card.aside, "and room for them"))
	expect(not v.hud.mid_block().intersects(v.hud.shop_rect()) and v.hud.list_rect().end.y <= v.screen.end.y - v.hud.UNDER, "and nothing on top of another")
	v._mouse = Vector2(-99, -99)
	var from: int = v.run.houses.keys()[0]
	var to: int = v.run.free_plots()[0]
	v._take([v.m.units.filter(func(u: Dictionary) -> bool: return u.get("plot", -1) == from)[0].id])
	await click_at(spot.call(from), true, false)
	await click_at(spot.call(to), false, true)
	expect(v.run.houses.has(to) and not v.run.houses.has(from), "a drag moves it")
	var one: Dictionary = v.m.units.filter(func(u: Dictionary) -> bool: return u.get("plot", -1) == to)[0]
	var before: Vector2 = v.stands(one)
	var bare: Vector2 = v.hud_at_tile(Vector2(25.5, 9.5))
	await click_at(spot.call(to), true, false)
	var move := InputEventMouseMotion.new()
	move.position = root.get_final_transform() * bare
	root.push_input(move)
	expect(v.dragging() and v.stands(one).is_equal_approx(before) and v.target().to == "", "its units wait at home while the arrow points nowhere")
	var trial: int = v.run.free_plots()[0]
	move.position = root.get_final_transform() * spot.call(trial)
	root.push_input(move)
	expect(v.target().tone == "free" and (v.stands(one) - before).distance_to(v._plot(trial) - v._plot(to)) < v.T * 2, "and try the plot it points at")
	await click_at(bare, false, true)
	expect(v.run.houses.has(to) and v.stands(one).is_equal_approx(before), "and back when it is let go elsewhere")
	expect(v.selected.size() == 1 and v.m.find(v.selected[0]).get("plot", -1) == to, "and its selected unit stays selected")
	v.run.copper = 50
	var plot: int = v.run.free_plots()[3]
	await click_at(v.hud.slot_rect(1, R.SHOP).get_center(), true, false)
	await click_at(spot.call(plot), false, true)
	expect(v.run.houses.has(plot), "a drag from the shop puts it on a plot")
	var had: int = v.run.copper
	await click_at(spot.call(plot), true, false)
	await click_at(v.hud.shop_rect().get_center(), false, true)
	expect(v.run.houses.has(plot) and v.run.copper == had, "a drag to the shop does nothing")
	await click_at(spot.call(plot), true, false)
	await click_at(v.hud.pad_rect().get_center(), false, true)
	expect(not v.run.houses.has(plot) and v.run.copper > had, "one to Sell beside it sells it")
	for i in 3:
		v.run.gifts.append({"kind": "bear", "price": 0}) # nothing of tier 2 can stand there yet
	v.run.shop.fill({})
	await frames(2)
	var den: Array = v.run.free_plots().slice(0, 2)
	for i in 3:
		await click_at(v.hud.slot_rect(R.SHOP, R.SHOP + 3 - i).get_center(), true, false)
		await click_at(spot.call(den[mini(i, 1)]), false, true)
	var bears := func() -> int: return v._by_plot()[den[1]].size()
	expect(v.run.houses[den[1]].level == 1 and v.run.houses[den[1]].parts == 2 and v.run.houses.has(den[0]), "the third gift of a kind, dropped on the second, merges with that one alone")
	expect(bears.call() == 2 * R.HOUSES.bear.units and "2/3 to Lv. 2" in v.unit_tags(v.m.find(v._by_plot()[den[1]][0])), "both send their units from there, and the card says so")
	await click_at(spot.call(den[0]), true, false)
	await click_at(spot.call(den[1]), false, true)
	expect(v.run.houses[den[1]].level == 2 and v.run.houses[den[1]].makes == "bear" and not v.run.houses.has(den[0]) and bears.call() == 3 * R.HOUSES.bear.units, "the first dragged there too makes the next level")
	expect(v.run.gifts.size() == 1 and v.run.gifts[0].price == R.PRICE and v.hud._flights.size() == 1 and is_same(v.hud._flights[0][0], v.run.gifts[0]), "and another unit flies to the shop, at its price")
	expect(v.hud.slot_under(v.hud.slot_rect(R.SHOP, R.SHOP + 1).get_center()) == R.SHOP and v._hits.any(func(h: Array) -> bool: return h[1] == "slot:%d" % R.SHOP), "where it can be taken before it has landed")
	v.run.gifts.clear()
	# Single ones go on a level 2, from the shop and from a plot, and the label says beforehand what comes of it.
	for i in 3:
		v.run.gifts.append({"kind": "bear", "price": 0})
	await frames(2)
	await click_at(v.hud.slot_rect(R.SHOP, R.SHOP + 3).get_center(), true, false)
	var over := InputEventMouseMotion.new()
	over.position = root.get_final_transform() * spot.call(den[1])
	root.push_input(over)
	await frames(1)
	expect(v.dragging() and v.fits(den[1]) and v.would_be(den[1]) == [2, 2], "over a level 2 the label shows the charge it would get")
	await click_at(spot.call(den[1]), false, true)
	var those: Array = v._by_plot()[den[1]].map(v.m.find)
	expect(v.run.houses[den[1]].parts == 2 and v.would_be(den[1]) == [2, 2] and those.size() == 4 * R.HOUSES.bear.units, "it is dropped there, and its units stand beside those of level 2")
	expect("Lv. 2" in v.unit_tags(those[0]) and "1/3 to Lv. 3" in v.unit_tags(those[0]) and "Lv. 1" in v.unit_tags(those[-1]) and v.many(those[0]) == 3 * R.HOUSES.bear.units and v.many(those[-1]) == R.HOUSES.bear.units, "the card tells the two apart")
	for i in 2:
		await click_at(v.hud.slot_rect(R.SHOP, R.SHOP + 2 - i).get_center(), true, false)
		await click_at(spot.call(den[0]), false, true)
	await click_at(spot.call(den[0]), true, false)
	root.push_input(over)
	await frames(1)
	expect(v.in_hand().parts == 2 and v.would_be(den[1]) == [3, 1], "over it with two more, the highest level")
	await click_at(spot.call(den[1]), false, true)
	expect(v.run.houses[den[1]].level == 3 and not v.run.houses.has(den[0]) and v._by_plot()[den[1]].size() == 6 * R.HOUSES.bear.units and v.run.gifts.size() == 1, "and so it is")
	v.run.gifts.clear()
	v.run.gifts.append({"kind": "bear", "price": 0})
	await frames(2)
	await click_at(v.hud.slot_rect(R.SHOP, R.SHOP + 1).get_center(), true, false)
	root.push_input(over)
	expect(v.dragging() and not v.fits(den[1]), "which takes nothing")
	await click_at(spot.call(den[1]), false, true)
	expect(v.run.gifts.size() == 1 and v.hud._refused.text == "Plot taken", "and says so")
	v.run.gifts.clear()
	# What the label of a house says for every number of copies in it: its level, the full boxes, all the boxes.
	var label := func(who: Dictionary) -> Array:
		var was: Dictionary = v.run.who
		v.run.who = who
		var out: Array = range(1, R.most(who) + 1).map(func(n: int) -> Array: return v.label_of.callv(R.stage(who, n)))
		v.run.who = was
		return out
	expect(label.call({}) == [["Lv. 1", 1, 3], ["Lv. 1", 2, 3], ["Lv. 2", 0, 3], ["Lv. 2", 1, 3], ["Lv. 2", 2, 3], ["Lv. 3", 0, 0]], "a label says how far a house is, with three boxes to a level: %s" % [label.call({})])
	expect(label.call(R.COMMANDERS.duplicator) == [["Lv. 1", 1, 2], ["Lv. 2", 0, 2], ["Lv. 2", 1, 2], ["Lv. 3", 0, 0]], "and with two for the Duplicator: %s" % [label.call(R.COMMANDERS.duplicator)])
	expect(not v._dotted(), "while building, no unit has the dots of its level")
	# On a full board the shop can still be dragged from; nothing takes it.
	var town_was: Dictionary = v.run.houses.duplicate(true)
	var full := ["guard", "archer", "medic", "buggy", "wolf", "quillback", "puffer", "croc"] # none of them eats what is dropped on it
	for i in R.plots(v.run.who):
		v.run.houses[i] = {"kind": full[i % 8], "makes": full[i % 8], "level": 1, "parts": 1, "paid": 3}
	v.run.shop[0] = {"kind": "bulb", "price": R.PRICE}
	v.run.copper = 50
	v.rebuild()
	await frames(2)
	expect(v.run.bar_buy(0) == "full" and v.hud.takes(0), "on a full board a slot still looks as if it can be taken")
	await click_at(v.hud.slot_rect(0, R.SHOP).get_center(), true, false)
	var drag := InputEventMouseMotion.new()
	drag.position = root.get_final_transform() * spot.call(5)
	root.push_input(drag)
	expect(v.dragging() and range(R.plots(v.run.who)).all(func(i: int) -> bool: return not v.fits(i)), "and is dragged, but fits nowhere")
	await click_at(spot.call(5), false, true)
	expect(v.run.copper == 50 and v.run.houses.size() == R.plots(v.run.who) and v.run.shop[0].kind == "bulb", "so nothing is bought")
	v.run.copper = 0
	expect(not v.hud.takes(0), "without the copper it does not")
	# Bodies get new numbers when the town changes: nobody may take over the height of whoever had his before.
	var plain := {"level": 1, "parts": 1, "paid": 0}
	v.run.houses = {0: plain.merged({"kind": "watchpod", "makes": "watchpod"}), 5: plain.merged({"kind": "buggy", "makes": "buggy"})}
	v.rebuild()
	v._animate(0.1)
	v.run.houses = {0: v.run.houses[5], 5: v.run.houses[0]}
	v.rebuild({0: 5, 5: 0})
	v._animate(0.1)
	expect(v.m.units.all(func(u: Dictionary) -> bool: return v.kits.high(u) == (1.0 if u.air else 0.0)), "flyers fly and the others stand, whoever was moved")
	v.run.houses = town_was
	v.rebuild()
	await frames(2)
	v.speed = 5.0
	expect(v._rate() == 1.0, "the speed of the fight leaves the town alone")
	var seen := v.board_at(v.screen.end).x as float
	expect(v._mark_at.x + v.WIDE / 2.0 < seen and v._mark_at.x > R.EDGE + R.COLS * R.PLOT, "a question mark lies past our plots and whole in the window, even in a square one (%.1f of %.1f)" % [v._mark_at.x, seen])
	var camera := [v.zoom, v.pan, v.position, v.scale]
	v.act("r_ready")
	expect(v.zoom == camera[0] and v.pan.distance_to(camera[1]) < 1.0 and v.position.distance_to(camera[2]) < 1.0 and v.scale.is_equal_approx(camera[3]) and v.leaving() == 1.0, "the camera starts from where it was")
	expect(v._rate() == 5.0, "and counts in the fight")
	v.speed = 1.0
	expect(v.phase == "fight" and not v.foe.is_empty(), "Ready brings somebody to fight")
	expect(Towns._read(Towns.path).size() == 1, "and keeps our town for others")
	expect(v.OPENED < 1.0 and v.GLIDE < 0.6, "all of it is short")
	var far := []
	for i in 200:
		var at_pan: Vector2 = v.position
		v._process(0.02)
		if v.opening < v.READY:
			expect(v.duel.sides[0].tick == 0, "nobody moves until it has said Ready")
		if v.opening < 0.0:
			far.append(v.position.distance_to(at_pan))
		if v.opening >= v.OPENED:
			break
	expect(v.opening >= v.OPENED and not v._still() and v.duel.sides[0].tick > 0, "then they fight")
	expect(far.size() > 15 and far.max() < camera[2].distance_to(v.position) * 0.15 and v._way.is_empty(), "and it glides there, with no jump")
	for i in 3:
		v._advance()
		v._animate(0.03)
		await frames(1)
	expect(v.m.units.size() > 0 and v.m.rival.units.size() > 0, "both armies are there")
	var body := func(x: Dictionary) -> Vector2: return v.hud_at_tile(v._unit_drawn(x))
	by_hand(v)
	var ours: Dictionary = v.m.units.filter(func(u: Dictionary) -> bool: return not u.has("expires"))[-1]
	var foe: Dictionary = v.m.rival._add_unit("guard", Vector2(30, 12), 0, 0) # the town that comes may have nobody who can be seen, or fights
	v.m.rival._routed_at = -1
	ours.pos = Vector2(22, 3)
	foe.pos = Vector2(30, 12)
	for u: Dictionary in v.m.units + v.m.rival.units:
		if u.id != ours.id and u.id != foe.id:
			u.pos = Vector2(4 if D.stats(u.kind).get("passive", {}).has("sight") else 26, 11) # a scout would see who hides
	v.paused = true
	v._was.clear()
	v.duel._watch()
	await frames(2)
	await click_at(body.call(ours))
	expect(v.selected == [ours.id] and v.card.seat.has_area(), "a click on a unit of ours shows it")
	await click_at(body.call(foe))
	expect(v.selected.is_empty() and v.watched == foe.id, "and one on theirs shows that instead")
	expect(v._hits.filter(func(h: Array) -> bool: return h[1].begins_with("speed:")).all(func(h: Array) -> bool: return not h[0].intersects(v.hud.mid_block()) and h[0].end.y < v._open_view().position.y), "the speed is out of the way at the top")
	var drawn := {}
	for id: String in v.card.STATUS.values() + ["steady", "other"]:
		var pic: Texture2D = Sprites.pixel("status_" + id)
		expect(pic != null, "there is an icon for %s" % id)
		if pic != null:
			drawn[id] = (pic as CanvasTexture).diffuse_texture.get_image().get_data()
	expect(drawn.keys().all(func(a: String) -> bool: return drawn.keys().all(func(b: String) -> bool: return a == b or drawn[a] != drawn[b])), "and no two are the same")
	var laid: Dictionary = v.m.rival.shades[ours.id]
	laid.hush = v.m.rival.tick + 99
	laid.merge({"slow": 0.4, "slow_t": 5.0, "stun": 2.0, "pin": 3.0, "expose_t": 0.0}, true)
	ours.veil = 5.0
	laid.dim = true
	expect(v.card.statuses(ours).map(v.card.icon_of) == ["stunned", "rooted", "silenced", "slowed", "invisible"], "what the enemy lays on a unit is among its statuses, the bad ones first: %s" % [v.card.statuses(ours).map(v.card.icon_of)])
	ours.veil = 0.0
	laid.dim = false
	laid.erase("hush")
	laid.merge({"slow_t": 0.0, "stun": 0.0, "pin": 0.0}, true)
	await _numbers(v, ours, laid)
	expect(Ui.board_px(Ui.HEAD, 2.0) > Ui.board_px(Ui.HEAD, 1.0) and Ui.board_px(Ui.HEAD, 1.0) > Ui.board_px(Ui.HEAD, 0.3) and Ui.board_px(Ui.BODY, 0.1) == 1, "numbers over units shrink with them as one zooms out")
	foe.veil = 1e6
	v.duel._watch()
	await frames(2)
	expect(v.m.find(foe.id).get("dim", false) and v.m.rival.undetected(foe), "one of theirs with stealth can be aimed at")
	v._as_rival(func() -> void: expect(v._on_screen(foe) and v._fades(foe), "and is drawn half transparent"))
	await click_at(body.call(foe))
	expect(v.watched == foe.id, "and can be looked at")
	await click_at(v.hud_at_tile(Vector2(8, 15.5)))
	expect(v.selected.is_empty() and v.sites.is_empty() and v.watched == v.NOTHING, "a click on the floor shows nobody")
	v.paused = false
	wipe_out(v)
	v._ending = v.ENDS
	await frames(2)
	expect(v.phase == "result" and v.run.wins == 1, "an army that falls wins the round")
	await tap_action(v, "r_next")
	expect(v.phase == "build" and v.run.round == 2, "Next opens the next one")
	v.run.wins = R.WINS - 1
	v.act("r_ready")
	wipe_out(v)
	v._ending = v.ENDS
	await frames(2)
	await tap_action(v, "r_next")
	expect(v.phase == "end" and v.may_go_on() and Best.of(first) == R.WINS, "the tenth win ends the run, and is written down")
	await tap_action(v, "r_on")
	expect(v.phase == "build" and v.run.endless and v.run.round == 3, "or one goes on")
	await frames(3)
	v.run.losses = R.LIVES - 1
	v.act("r_ready")
	expect(v.phase == "fight" and not v.foe.is_empty(), "and meets the next")
	by_hand(v)
	v.duel.sides[0].units.clear()
	v.duel.sides[0].turrets.clear()
	v.duel.step()
	v._ending = v.ENDS
	await frames(2)
	await tap_action(v, "r_next")
	expect(v.phase == "end" and not v.may_go_on(), "until the last life")
	await tap_action(v, "r_next")
	await frames(3)
	expect(app.current == "rounds_brief" and app.screen.picked == first, "and Leave goes back to the commanders, with him still picked")
	app.queue_free()
	await frames(2)
	await check_modes()
	Settings.path = kept


## From the title page to the end of a run, and what a mode does with the page of heroes.
func check_modes() -> void:
	var app: Node = load("res://scenes/app.tscn").instantiate()
	root.add_child(app)
	await frames(4)
	var title: Node = app.screen
	expect(title._hits.map(func(h: Array) -> String: return h[1]) == ["start", "versus", "settings", "quit"], "the title page has Start, Versus, Settings and Quit")
	for i in 3:
		expect(title.screen.encloses(title.button_rect(i)) and range(i).all(func(k: int) -> bool: return not title.button_rect(i).intersects(title.button_rect(k))), "each in a place of its own")
	await tap_action(title, "versus")
	await frames(3)
	var page: Node = app.screen
	expect(app.current == "rounds_brief" and page.ids == R.COMMANDERS.keys() and page.mode == "versus", "Versus opens all heroes")
	page.tap("pick:mole")
	expect(page.picked in page.ids and page.picked != "mole", "who is not there cannot be picked")
	await tap_action(page, "pick:" + page.ids[0])
	for x: Array in [[KEY_RIGHT, 1], [KEY_DOWN, 4], [KEY_LEFT, 3], [KEY_UP, 0]]:
		await key(x[0])
		expect(page.picked == page.ids[x[1]], "the arrow keys go along the faces")
	await check_told(page)
	await tap_action(page, "back")
	await frames(3)
	expect(app.current == "title", "Back goes back to the title")
	await tap_action(app.screen, "versus")
	await frames(3)
	await tap_action(app.screen, "pick:marshal")
	await key(KEY_ENTER)
	await frames(3)
	var v: Node = app.screen
	expect(app.current == "rounds" and v.run.who == R.COMMANDERS.marshal and v.mode_of_run == "versus" and v.run.shop.all(func(s: Dictionary) -> bool: return R.PACKS.humans.pool.has(s.kind)), "Enter begins with the picked one and the pack of his faction")
	var was: int = v.run_seed
	await key(KEY_ESCAPE)
	await tap_action(v, "restart")
	await frames(3)
	expect(app.current == "rounds" and app.screen != v and app.screen.run.who.key == "marshal" and app.screen.run_seed != was and app.screen.run.round == 1 and app.screen.mode_of_run == "versus", "Restart begins another with the same hero, in the same mode")
	v = app.screen
	v.run.houses[0] = {"kind": "guard", "makes": "guard", "level": 1, "parts": 1, "paid": 3, "grown": 0}
	v.act("r_ready")
	expect(v.m.who.pack == "humans" and v.m.rival.who.pool == R.who_of(v.m.rival.town).pool, "both sides of the fight have the packs of their towns")
	await frames(2)
	var mine := Towns._read(Towns.path)
	expect(mine.back().id == v.run.town().id and mine.back().mode == "versus" and mine.back().pack == "humans", "a town is kept with the mode and the pack of its run")
	for mode: String in ["versus", "start", "freeplay"]:
		expect(Rounds.fair(mine.back().merged({"mode": mode}, true)), "and can be met, whatever mode it is from")
	expect(Rounds.fair(v.run.town()), "or without one")
	v.phase = "end"
	await frames(2)
	await tap_action(v, "restart")
	await frames(3)
	expect(app.current == "rounds" and app.screen != v and app.screen.run.who.key == "marshal", "Play again does the same at the end")
	await key(KEY_ESCAPE)
	await tap_action(app.screen, "leave")
	await frames(3)
	expect(app.current == "rounds_brief" and app.screen.picked == "marshal" and app.screen.mode == "versus", "Leave goes back to the heroes")
	await key(KEY_ESCAPE)
	await frames(3)
	expect(app.current == "title", "from which Escape leads to the title")
	app.show_heroes("another")
	await frames(3)
	await tap_action(app.screen, "start")
	await frames(3)
	expect(app.current == "rounds" and app.screen.mode_of_run == "another", "a mode that opens the page has it handed on to the run")
	app.queue_free()
	await frames(2)


## What is said of each hero, on the screen and clear of what is pressed: his name, his rule and his pack.
func check_told(page: Node) -> void:
	for id: String in R.COMMANDERS:
		page.tap("pick:" + id)
		await create_timer(0.8).timeout
		Ui.seen_text = []
		page.queue_redraw()
		await frames(2)
		var seen: Array = Ui.seen_text
		Ui.seen_text = null
		var c: Dictionary = R.COMMANDERS[id]
		var said: String = " ".join(seen.map(func(t: Array) -> String: return t[0]))
		expect([c.name, R.PACKS[c.pack].name].all(func(s: String) -> bool: return s in said) and not "{" in said, "the page tells of %s (%s)" % [id, said])
		expect(seen.all(func(t: Array) -> bool: return page.screen.encloses(t[1])), "all of it on the screen")


## The box tells a number as it was bought, and in a bracket what has come to it or gone, as StarCraft II does. `laid` is what the other side has laid on the unit.
func _numbers(v: Node2D, u: Dictionary, laid: Dictionary) -> void:
	var said := func(key: String) -> String: return Ui.bare(v.card.said_of(v.card.numbers(u)[key]))
	var base: Dictionary = v.card.numbers(u)
	var kept: Array = [u.aura_dmg, u.aura_rate, u.aura_armor, u.max_hp]
	expect(base.values().all(func(n: Dictionary) -> bool: return v.card.parts_of(n)[0] == Words.num(roundf(n.base) if n.base >= 10.0 else snappedf(n.base, 0.1))), "the first number is the one it was bought with")
	laid.merge({"rend": 2.0, "rend_t": 4.0}, true)
	expect(said.call("armor") == "%s (-2)" % Words.num(base.armor.base) and Ui.MARKS.keys()[1] in v.card.said_of(v.card.numbers(u).armor), "armor taken off stands in a red bracket (%s)" % said.call("armor"))
	expect("Corroded" in v.card.statuses(u).map(func(c: Dictionary) -> String: return c.name), "and the status says who does it, and for how long")
	u.aura_armor = 5.0
	expect(said.call("armor") == "%s (+3)" % Words.num(base.armor.base) and Ui.MARKS.keys()[0] in v.card.said_of(v.card.numbers(u).armor), "with what an ally gives, it is the sum of both, green when it is for the better (%s)" % said.call("armor"))
	laid.rend_t = 0.0
	u.aura_armor = kept[2]
	expect(said.call("armor") == Words.num(base.armor.base), "and it is gone with them")
	laid.merge({"slow": 0.5, "slow_t": 4.0}, true)
	var slow: Dictionary = v.card.numbers(u).speed
	expect(is_equal_approx(slow.now, base.speed.now * 0.5) and "(-" in said.call("speed"), "one who is slowed has less move speed (%s)" % said.call("speed"))
	laid.slow_t = 0.0
	u.max_hp += 40.0
	expect(said.call("hp") == "%s (+%s)" % [Words.num(base.hp.base), Words.num(40.0 + base.hp.now - base.hp.base)], "health is raw too, never a percentage (%s)" % said.call("hp"))
	u.max_hp = kept[3]
	# An open square keeps up, and the pointer on it does not bring back what a click has put away.
	v._take([u.id])
	await frames(2)
	var at := func() -> Vector2: return v._hits.filter(func(h: Array) -> bool: return h[1] == "square:Defense")[0][0].get_center()
	var told := func() -> bool:
		Ui.seen_text = []
		v.ui.queue_redraw()
		await frames(3)
		var out := "".join(Ui.seen_text.map(func(t: Array) -> String: return Ui.bare(t[0]))) # a bracket is written by itself
		Ui.seen_text = null
		return ("Health: " + said.call("hp")) in out
	await click_at(at.call())
	expect(v.card.opened() == "Defense" and v.selected == [u.id] and await told.call(), "a click on Defense shows its numbers")
	var first: String = said.call("hp")
	u.max_hp += 40.0
	expect(await told.call() and said.call("hp") != first, "as they are now (%s)" % said.call("hp"))
	u.max_hp = kept[3]
	await click_at(at.call())
	expect(v.card.opened() == "" and not await told.call(), "and another puts them away, with the pointer still there")
	# Who gives it is in the tooltip of the square, and the statuses say nothing twice.
	var ark: Dictionary = v.m._add_unit("canopy_ark", u.pos, 1, 0)
	var flyer: Dictionary = v.m._add_unit("bat", u.pos, 1, 0)
	flyer.aura_rate = D.stats("canopy_ark").passive.aura.rate
	var tips := "\n".join(v.card.squares_of(flyer).map(func(q: Dictionary) -> String: return q.tip))
	expect("From: Canopy Ark" in tips and Ui.MARKS.keys()[0] + "(+" in tips and not "%" in Ui.bare(tips).get_slice("Attack speed: ", 1).get_slice("\n", 0), "a finisher is named by what it gives: %s" % tips)
	expect(not v.card.statuses(flyer).any(func(c: Dictionary) -> bool: return c.name in ["Rate", "Damage"]), "and is no status besides")
	for x: Dictionary in [ark, flyer]:
		v.m.units.erase(x)
		v.m._ids.erase(x.id)
	expect(Ui.bare("2 " + Ui.marked("(+1)", true)) == "2 (+1)" and Ui.prose_w("2 " + Ui.marked("(+1)", true)) == Ui.prose_w("2 (+1)") and Ui.lines_of("a " + Ui.marked("(+1)", false), 999.0) == ["a " + Ui.marked("(+1)", false)], "the marks for a colour take no room, and a line of words keeps them")
