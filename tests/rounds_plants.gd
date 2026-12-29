extends RefCounted
## What only the Plants pack has: growth from round to round, whoever looks at it, and its units from the shelf in a fight of a round.
## `t` is rounds_check.gd: its expect, a_run and get_one.

const D := preload("res://sim/squad_defs.gd")
const R := preload("res://sim/rounds_defs.gd")
const Rounds := preload("res://sim/rounds.gd")
const Clash := preload("res://sim/clash.gd")
const View := preload("res://view/rounds_view.gd")
const Ui := preload("res://view/ui.gd")
const Words := preload("res://view/words.gd")


## A run of a commander of the pack with houses [plot, kind, grown, level, parts].
static func _yard(t: SceneTree, who: String, list: Array) -> Rounds:
	var r: Rounds = t.a_run(who)
	for h: Array in list:
		_put(r, h)
	return r


static func _put(r: Rounds, h: Array) -> void:
	var grown: int = h[2] if h.size() > 2 else 0
	r.houses[h[0]] = {"kind": h[1], "makes": R.makes(h[1], grown), "level": h[3] if h.size() > 3 else 1, "parts": h[4] if h.size() > 4 else 1, "paid": R.PRICE, "grown": grown, "honed": grown}


## A side with these houses, as `_yard` takes them, against [plot, kind] of the shared shop.
static func _fight(t: SceneTree, who: String, list: Array, theirs: Array, foe := "night_agent") -> Clash:
	var c := Clash.new()
	c.open(_yard(t, who, list).town(), t.a_town(foe, theirs), 3)
	return c


static func _of(s: RefCounted, kind: String) -> Array:
	return s.units.filter(func(u: Dictionary) -> bool: return u.kind == kind)


## Steps until `done` or the end; every event of both sides.
static func _until(c: Clash, seconds: float, done := Callable()) -> Array:
	var seen: Array = []
	for i in int(seconds * D.TICK_HZ):
		if c.over() or done.is_valid() and done.call():
			break
		c.step()
		for s: RefCounted in c.sides:
			seen.append_array(s.events)
			s.events.clear()
	return seen


# --- the run ---

static func run(t: SceneTree) -> void:
	var full := R.FULL
	var by := R.grows(R.COMMANDERS.copyvine, "thornblade")
	t.expect(by == 10 and is_equal_approx(R.lush(full), 1.0) and R.lush(0) == 0.0, "a plant grows a tenth a round, to twice as much")
	var growers: Array = R.PACKS.plants.houses.keys().filter(func(k: String) -> bool: return R.grows(R.COMMANDERS.copyvine, k) > 0)
	t.expect(growers.size() == 6 and growers.all(func(k: String) -> bool: return R.PACKS.plants.pool[k] <= 3), "six cheap plants grow")
	t.expect(R.grows(R.COMMANDERS.marshal, "thornblade") == 0, "and nobody of the shared shop")

	var r := _yard(t, "copyvine", [[0, "thornblade"], [1, "nightthorn"], [2, "glass_bud", 80]])
	r.shop[1] = {"kind": "thornblade", "price": R.PRICE}
	r.freeze(1)
	r.events.clear()
	for n in full / by + 2:
		r.settle([1, -1, 0][n % 3], {})
		r.losses = 0
		t.expect(r.houses[0].grown == mini((n + 1) * by, full) and r.houses[0].honed == r.houses[0].grown, "a round makes it grow, however it went (%d)" % n)
	t.expect(r.houses[1].get("grown", 0) == 0 and r.houses[2].grown == full, "nobody else, and nobody past what a unit can gain")
	t.expect(r.events.filter(func(e: Dictionary) -> bool: return e.type == "grow" and e.plot == 0).size() == full / by, "each time is told once")
	r.copper = 10
	t.expect(r.slot(1).kind == "thornblade" and r.buy(1, 5) and r.houses[5].grown == 0, "one kept in ice has not grown")
	t.expect(r.move(0, 9) and r.houses[9].grown == full, "moving costs nothing")
	t.expect(r.move(5, 9) and r.houses[9].parts == 2 and r.houses[9].grown == full, "merged, the growth of the older one stays")
	_put(r, [0, "thornblade", 20])
	t.expect(r.move(9, 0) and r.move(0, 8) and r.houses[8].level == 2 and r.houses[8].grown == full, "whichever is put on the other")
	_put(r, [6, "thornblade", 30, 1, 2])
	_put(r, [7, "thornblade", 10, 1, 2])
	r.houses[7].honed = 70
	t.expect(r.move(6, 7) and r.houses[7].level == 2 and r.houses[7].parts == 2 and [r.houses[7].grown, r.houses[7].honed] == [30, 70] and not r.houses.has(6), "of health and of damage the more is kept")
	_put(r, [6, "thornblade", 20, 2, 3])
	t.expect(r.move(6, 7) and r.houses[7].level == 3 and r.houses[7].grown == 30 and r.houses[6].level == 2 and r.houses[6].parts == 1 and r.houses[6].grown == 20, "and what is left over keeps its own")
	t.expect(r.move(6, 7) and r.houses[6].level == 3 and r.houses[7].grown == 20, "past the highest level nothing merges, and nobody grows by it")
	_put(r, [8, "thornblade", 50])
	t.expect(r.worth(8) == R.PRICE / 2, "it sells for what it cost, grown or not")

	# Copies and free ones are young.
	r = _yard(t, "copyvine", [])
	t.get_one(r, "longthorn", 0)
	t.expect(r.shop[-1].kind == "longthorn", "the Copy Vine offers it again")
	for i in 2:
		r.settle(0, {})
	t.expect(r.shop[-1].kind == "longthorn" and r.buy(r.shop.size() - 1, 1) and r.houses[1].grown == 0 and r.houses[0].grown == 20, "and that one starts anew")
	r = _yard(t, "duplicator", [[0, "heartwood", 40], [1, "heartwood", 0]])
	t.expect(r.move(1, 0) and r.houses[0].level == 2 and r.houses[0].grown == 40, "the Duplicator's twins too have the growth of the older")
	r = _yard(t, "marshal", [[0, "thornblade", 20]])
	r.settle(0, {})
	t.expect(r.houses[0].grown == 20, "whoever has one without the pack keeps what it has grown, and no more")

	# A Twinbud turns, and is still one to merge with.
	r = _yard(t, "copyvine", [[0, "twinbud"]])
	for n in 4:
		t.expect((r.houses[0].makes == "bigbloom") == (n >= 3) and r.houses[0].kind == "twinbud", "after three rounds it sends out a Bigbloom (%d)" % n)
		r.settle(0, {})
	t.get_one(r, "twinbud", 0)
	t.expect(r.houses[0].parts == 2 and r.houses[0].makes == "bigbloom" and r.houses[0].grown == 60, "one more put on it is another half of that")
	_put(r, [1, "twinbud", 0, 2])
	t.expect(r.move(0, 1) and r.houses[1].level == 2 and r.houses[1].parts == 3 and r.houses[1].makes == "bigbloom", "and a grown one put on a young level 2 turns that")

	_smiths(t)
	_saved(t)


static func _smiths(t: SceneTree) -> void:
	var r := _yard(t, "copyvine", [[0, "thornblade", 10], [1, "longthorn", 70], [2, "glass_bud", 90], [3, "nightthorn"]])
	t.expect(r.tended().is_empty(), "nobody is tended without a Root Smith")
	_put(r, [8, "root_smith"])
	t.expect(r.tended() == [1], "one smith tends the plant that is furthest, but not the one that is full grown by itself")
	r.settle(0, {})
	t.expect(r.houses[0].grown == 20 and r.houses[1].grown == 90 and r.houses[2].grown == 100 and r.houses[3].grown == 0, "that one grows twice as much")
	_put(r, [4, "thornblade", 0, 2])
	t.expect(r.tended() == [4], "the highest level comes first")
	_put(r, [9, "root_smith"])
	t.expect(r.tended() == [4, 0], "two smiths tend two plants")
	r.houses.erase(9)
	_put(r, [8, "root_smith", 0, 2])
	_put(r, [5, "twinbud", 10])
	t.expect(r.tended() == [4, 0, 5], "one of level 2 has as many hands as the three in it")
	r.houses[8].parts = 2
	_put(r, [6, "gourd_roller", 0])
	t.expect(r.tended().size() == 4, "and one more for a charge")
	r.houses[8].parts = 1
	r.houses.erase(6)
	var were: Dictionary = r.houses.duplicate(true)
	r.settle(0, {})
	t.expect(range(3).all(func(i: int) -> bool: return r.houses[[4, 0, 5][i]].grown == were[[4, 0, 5][i]].grown + 2 * R.grows(r.who, were[[4, 0, 5][i]].kind)), "never one plant twice")


static func _saved(t: SceneTree) -> void:
	var r := _yard(t, "architect", [[0, "twinbud", 60], [1, "thornblade", 0], [2, "gourd_roller", 50, 2]])
	var town: Dictionary = JSON.parse_string(JSON.stringify(r.town()))
	t.expect(Rounds.fair(town) and int(town.houses[0].grown) == 60 and int(town.houses[0].honed) == 60 and town.houses[0].makes == "bigbloom" and not town.houses[1].has("grown"), "a saved town knows how far its plants have grown")
	for h: Dictionary in town.houses:
		h.erase("grown")
		h.erase("honed")
		h.makes = h.kind
	t.expect(Rounds.fair(town), "one from before anybody grew is still met")
	var c := Clash.new()
	c.open(town, r.town(), 1)
	t.expect(c.sides[0].units.all(func(u: Dictionary) -> bool: return not u.has("grown") and not u.has("honed")) and c.sides[1].units.size() == c.sides[0].units.size() - R.HOUSES.twinbud.units + R.HOUSES.bigbloom.units, "and fights with all its plants young")
	for bad: Array in [["thornblade", "thornblade", 101, 0], ["thornblade", "thornblade", 0, 101], ["thornblade", "thornblade", -10, 0], ["twinbud", "bigbloom", 301, 0], ["twinbud", "bigbloom", 44, 0], ["twinbud", "twinbud", 45, 0], ["thornblade", "bigbloom", 50, 50]]:
		var cheat := town.duplicate(true)
		cheat.houses = [{"plot": 0, "kind": bad[0], "makes": bad[1], "level": 1, "grown": bad[2], "honed": bad[3]}]
		t.expect(not Rounds.fair(cheat), "nobody can have a %s that makes a %s with %d%% and %d%%" % bad)
	for good: Array in [["thornblade", "thornblade", 100, 0], ["twinbud", "bigbloom", 300, 300], ["burstpod", "burstpod", 20, 0]]:
		var there := town.duplicate(true)
		there.houses = [{"plot": 0, "kind": good[0], "makes": good[1], "level": 1, "grown": good[2], "honed": good[3]}]
		t.expect(Rounds.fair(there), "but a %s that makes a %s with %d%% and %d%%" % good)


# --- the fight ---

static func rules(t: SceneTree) -> void:
	_strength(t)
	_finisher(t)
	_dead(t)
	_likes(t)
	_web(t)
	_mark(t)
	_taunt(t)
	_feeds(t)
	_together(t)
	_stolen(t)
	_strangers(t)


static func _strength(t: SceneTree) -> void:
	var s := D.stats("thornblade")
	for who: String in ["copyvine", "architect"]:
		var line: float = R.COMMANDERS[who].get("line", 0.0)
		for level in [1, 2, 3]:
			var c := _fight(t, who, range(4).map(func(i: int) -> Array: return [i, "thornblade", 10 * (i + 2), level]), [])
			for u: Dictionary in c.sides[0].units:
				var one: float = R.power("thornblade", level) * u.get("bulk", 1.0)
				var more := 1.0 + R.lush(10 * (u.plot + 2))
				t.expect(is_equal_approx(u.max_hp, R.even(s.hp * one * more)) and is_equal_approx(u.max_bark, R.even(s.bark * one * more)) and fmod(u.max_hp, R.EVEN) == 0.0 and fmod(u.max_bark, R.EVEN) == 0.0, "grown by %d%% it has that much more health, in fives (%s)" % [10 * (u.plot + 2), u.max_hp])
				t.expect(is_equal_approx(c.sides[0].unit_stat(u, "dmg"), s.dmg * one * (more + line) * D.ALLY_POWER), "and damage, which is added to what a full line gives, not times it")
	# Past the limit each stands for several, and has grown all the same.
	var crowd := _fight(t, "copyvine", range(12).map(func(i: int) -> Array: return [i, "thornblade", 50, 3]), [])
	var u: Dictionary = crowd.sides[0].units[0]
	t.expect(crowd.sides[0].units.size() == R.LIMIT and u.bulk > 1.0 and is_equal_approx(u.max_hp, R.even(s.hp * R.power("thornblade", 3) * u.bulk * 1.5)), "a crowd past the limit has grown too")
	var young := _fight(t, "copyvine", [[0, "seed_gate"], [8, "thornblade", 50]], [[8, "guard"], [9, "guard"]])
	_until(young, 20.0, func() -> bool: return young.sides[0].units.any(func(x: Dictionary) -> bool: return x.has("expires")))
	t.expect(young.sides[0].units.any(func(x: Dictionary) -> bool: return x.has("expires") and not x.has("grown")), "what a Seed Gate brings has not grown")


static func _finisher(t: SceneTree) -> void:
	var gain: float = D.stats("elder_bloom").passive.aura.dmg
	var list := [[4, "elder_bloom"], [8, "thornblade", 0], [9, "nightthorn"], [10, "twinbud", 60], [0, "sun_reed"]]
	var c := _fight(t, "copyvine", list, [])
	_until(c, 0.2)
	t.expect(c.sides[0].units.all(func(u: Dictionary) -> bool: return u.aura_dmg == (gain if u.kind in ["thornblade", "bigbloom"] else 0.0)) and _of(c.sides[0], "bigbloom")[0].aura_dmg == gain, "an Elder Bloom lifts those who grow, young ones too, and nobody else")
	c = Clash.new()
	c.open(t.a_town("marshal", [[0, "elder_bloom"], [8, "thornblade"], [9, "nightthorn"]]), t.a_town("marshal", []), 1)
	_until(c, 0.2)
	t.expect(c.sides[0].units.all(func(u: Dictionary) -> bool: return u.aura_dmg == (0.0 if u.kind == "elder_bloom" else gain)), "in the shared shop still every plant")


static func _dead(t: SceneTree) -> void:
	var c := _fight(t, "copyvine", [[0, "grave_bloom"], [8, "thornblade", 50], [9, "thornblade", 40], [10, "nightthorn"]], [[0, "guard"]])
	var s: RefCounted = c.sides[0]
	var p: Dictionary = D.stats("grave_bloom").passive.revive
	var bloom: Dictionary = _of(s, "grave_bloom")[0]
	for u: Dictionary in _of(s, "grave_bloom").slice(1):
		s._hurt_squad(u, INF)
	_until(c, 0.1)
	var ripe: Dictionary = s.units.filter(func(u: Dictionary) -> bool: return u.plot == 8)[0]
	var nearly: Dictionary = s.units.filter(func(u: Dictionary) -> bool: return u.plot == 9)[0]
	var had: float = bloom.energy
	s._hurt_squad(ripe, INF)
	s._hurt_squad(nearly, INF)
	s._hurt_squad(_of(s, "nightthorn")[0], INF)
	var seen := _until(c, 0.05)
	t.expect(ripe in s.units and ripe.hp == R.even(ripe.max_hp * p.hp) and bloom.energy < had - p.energy + 1.0, "a Grave Bloom raises one that has grown enough, for energy")
	t.expect(not nearly in s.units and seen.filter(func(e: Dictionary) -> bool: return e.type == "raise").size() == 1, "nobody who is not")
	s._hurt_squad(ripe, INF)
	_until(c, 0.05)
	t.expect(not ripe in s.units, "and nobody twice")


## Doubles of a plant are as far grown as it is.
static func _likes(t: SceneTree) -> void:
	var c := _fight(t, "copyvine", [[8, "gourd_roller", 50]], [])
	var s: RefCounted = c.sides[0]
	var u: Dictionary = s.units[0]
	var y: Dictionary = s._add_like(u, u.kind, u.pos, u.rank, 0)
	t.expect(y.max_hp == u.max_hp and y.max_bark == u.max_bark and s.unit_stat(y, "dmg") == s.unit_stat(u, "dmg") and y.grown == 50 and y.honed == 50, "whoever stands in for one has grown as far")
	t.expect(not s._add_unit("gourd_roller", u.pos, 1, 0).has("grown"), "and who comes after it has not")


## Under a Hush Moss's web nobody on the ground attacks.
static func _web(t: SceneTree) -> void:
	var c := _fight(t, "copyvine", [[8, "ironthorn"], [9, "ironthorn"], [4, "hush_moss"]], [[8, "guard"], [9, "guard"], [10, "guard"], [5, "bat"]])
	var s: RefCounted = c.sides[0]
	var web := func() -> bool: return s.zones.any(func(z: Dictionary) -> bool: return z.kind == "hush")
	_until(c, 20.0, web)
	t.expect(web.call(), "a Hush Moss hangs its web over a crowd")
	_until(c, 0.3)
	var under: Array = c.sides[1].units.filter(func(u: Dictionary) -> bool: return s.shades[u.id].get("hush", -1) >= c.tick)
	var ids: Array = under.map(func(u: Dictionary) -> int: return u.id)
	t.expect(under.size() >= 3 and under.all(func(u: Dictionary) -> bool: return not u.air), "whoever stands under it, but no flyer (%d)" % under.size())
	var still := func() -> bool: return not ids.all(func(id: int) -> bool: return s.shades.get(id, {}).get("hush", -1) >= c.tick)
	var struck := _until(c, 1.0, still).filter(func(e: Dictionary) -> bool: return e.type == "strike" and e.id in ids)
	t.expect(struck.is_empty(), "strikes nobody")
	_until(c, 12.0, func() -> bool: return not web.call())
	t.expect(_until(c, 3.0).any(func(e: Dictionary) -> bool: return e.type == "strike" and e.id in ids), "until it is gone")


## The mark of an Ember Poppy is for those with nobody in their own reach.
static func _mark(t: SceneTree) -> void:
	var c := _fight(t, "copyvine", [[4, "ember_poppy"], [0, "longthorn"], [1, "longthorn"], [9, "thornblade"]], [[8, "mammoth"], [9, "guard"]], "marshal")
	var s: RefCounted = c.sides[0]
	var lit := func() -> bool: return _of(s, "ember_poppy").any(func(u: Dictionary) -> bool: return s.find(u.get("ember", -1)).get("kind", "") == "mammoth")
	_until(c, 10.0, lit)
	t.expect(lit.call(), "an Ember Poppy marks the toughest")
	var farther := 0
	var strays := 0
	for i in 300:
		c.step()
		for u: Dictionary in s.units:
			var foe: Dictionary = s.find(u.target)
			var st := D.stats(u.kind)
			if foe.is_empty() or st.role != "ranged":
				continue
			var gap: float = foe.pos.distance_to(u.pos) - st.r - s.keep_r(foe)
			if gap <= s.reach(u, st):
				continue
			if gap <= s.reach(u, st) + s.ember_reach(u, st, foe):
				farther += 1
				# Whoever could be hit without the mark goes first; the reckoning is a tick old, so with some room.
				strays += int(s.near(u.pos, s.reach(u, st) + st.r - 0.3).any(func(b: Dictionary) -> bool: return D.can_hit(st, D.BUGS[b.kind].get("air", false)) and b.pos.distance_to(u.pos) - st.r - s.keep_r(b) < s.reach(u, st) - 0.3))
	t.expect(farther > 0, "who has nobody in reach shoots at the marked one from farther (%d)" % farther)
	t.expect(strays * 20 <= farther, "but nobody lets go of an enemy at hand for it (%d of %d)" % [strays, farther])


static func _taunt(t: SceneTree) -> void:
	var c := _fight(t, "copyvine", [[9, "ironthorn"], [4, "glaive_fern"], [6, "glaive_fern"]], [[8, "wolf"], [9, "wolf"], [10, "wolf"]])
	var s: RefCounted = c.sides[1]
	var pulled := func() -> Array: return s.units.filter(func(u: Dictionary) -> bool: return s._grip(u.id).get("taunt_t", 0.0) > 0.1)
	_until(c, 12.0, func() -> bool: return pulled.call().size() >= 5)
	c.step()
	var list: Array = pulled.call()
	t.expect(list.size() >= 5 and list.all(func(u: Dictionary) -> bool: return u.target == s._grip(u.id).taunt or s.find(s._grip(u.id).taunt).is_empty() or s._held(u)), "whoever an Ironthorn taunts goes for it (%d)" % list.size())


## A Heartwood gives plants near it their shields back while they fight, and walks along.
static func _feeds(t: SceneTree) -> void:
	var c := _fight(t, "copyvine", [[4, "heartwood"], [5, "thornblade"], [9, "ironthorn"]], [[9, "mammoth"]], "marshal")
	var s: RefCounted = c.sides[0]
	var tree: Dictionary = _of(s, "heartwood")[0]
	var from: Vector2 = tree.pos
	_until(c, 4.0)
	t.expect(tree.pos.distance_to(from) > 3.0, "a Heartwood walks")
	var u: Dictionary = _of(s, "thornblade")[0]
	u.pos = tree.pos + Vector2(2, 0)
	u.last = u.pos
	u.bark = 0.0
	u.bark_t = 0.0
	c.step()
	c.step()
	t.expect(u.bark > 0.0 and u.bark_t < D.BARK_DELAY and s.fed(u) == D.stats("heartwood").passive.root.feed, "the shields near it come back in the fight")
	u.pos = tree.pos + Vector2(-9, 0)
	t.expect(s.fed(u) == 0.0, "but not far off")


static func _together(t: SceneTree) -> void:
	var c := _fight(t, "copyvine", [[1, "glass_bud"], [8, "thornblade"]], [[9, "bear"], [8, "bear"]])
	var s: RefCounted = c.sides[0]
	var l: Dictionary = D.stats("glass_bud").passive.link
	_until(c, 1.5)
	var buds := _of(s, "glass_bud")
	t.expect(buds.size() == R.HOUSES.glass_bud.units and buds.all(func(u: Dictionary) -> bool: return is_equal_approx(u.linked, l.rate * (buds.size() - 1))), "Glass Buds quicken each other on the way")
	c = _fight(t, "copyvine", [[0, "gourd_roller"], [8, "thornblade"], [9, "thornblade"]], [[8, "guard"], [9, "guard"], [10, "guard"]])
	var seen := _until(c, 25.0)
	t.expect(seen.any(func(e: Dictionary) -> bool: return e.type == "boom" and e.kind == "gourd"), "a Gourd Roller's gourds go off in a round")


## A stolen plant is as far grown as it was, in the shop, on the plot and in a fight, and grows no further.
static func _stolen(t: SceneTree) -> void:
	var r: Rounds = t.a_run("night_agent")
	var theirs := _yard(t, "copyvine", [[3, "twinbud", 60]]).town()
	r.settle(1, theirs)
	t.expect(r.gifts.size() == 1 and r.gifts[0].kind == "twinbud" and not r.gifts[0].has("grown"), "a copy of a plant is a young one (%s)" % [r.gifts])
	r.buy(R.SHOP, 6)
	t.expect(r.houses[6].grown == 0 and r.houses[6].makes == "twinbud", "it stands there as if bought")
	r.settle(1, t.a_town("beasts", []))
	t.expect(r.houses[6].grown == 0, "and does not grow with him, who has another pack")
	var town: Dictionary = JSON.parse_string(JSON.stringify(r.town()))
	t.expect(Rounds.fair(town), "his town can be met")
	var c := Clash.new()
	c.open(town, t.a_town("beasts", [[8, "wolf"]]), 1)
	var own := _fight(t, "copyvine", [[2, "twinbud"]], [])
	t.expect(c.sides[0].units.size() == R.HOUSES.twinbud.units and c.sides[0].units[0].max_hp == own.sides[0].units[0].max_hp, "and it fights as strong as at home")


## Plants beside units of the other packs, as only he has them together who steals.
static func _strangers(t: SceneTree) -> void:
	# Whoever rides in a bus that is under a web does not shoot.
	var c := Clash.new()
	c.open(t.a_town("night_agent", [[8, "battle_bus"]]), t.a_town("marshal", [[8, "guard"]]), 1)
	var s: RefCounted = c.sides[0]
	for u: Dictionary in s.units + c.sides[1].units:
		u.max_hp = 1e6
		u.hp = 1e6
	var bus: Dictionary = s.units[0]
	var riders: Array = bus.cargo.map(func(u: Dictionary) -> int: return u.id)
	var fires := func(e: Dictionary) -> bool: return e.type == "shoot" and e.id in riders
	t.expect(_until(c, 15.0, func() -> bool: return bus.target != -1).any(fires) or _until(c, 2.0).any(fires), "those in a bus shoot")
	var shots := 0
	for i in 2 * D.TICK_HZ:
		c.sides[1].shades[bus.id].hush = c.tick + 4
		c.step()
		shots += s.events.filter(fires).size()
		s.events.clear()
	t.expect(shots == 0, "but not under a web (%d)" % shots)
	# Whoever was eaten does not get up again.
	c = _fight(t, "copyvine", [[0, "grave_bloom"], [8, "thornblade", 50]], [[0, "guard"]])
	var thorn: Dictionary = _of(c.sides[0], "thornblade")[0]
	thorn.hp = -INF
	thorn.eaten = true
	t.expect(not _until(c, 0.1).any(func(e: Dictionary) -> bool: return e.type == "raise"), "whoever was eaten is not raised")
	# On one gun a War Engine and a smith who tends do not add up.
	for tended: float in [0.2, 5.0]:
		c = Clash.new()
		c.open(t.a_town("marshal", [[8, "war_engine"], [9, "hacker"]]), t.a_town("copyvine", [[0, "ironbark"]]), 1)
		s = c.sides[0]
		var more: float = D.stats("war_engine").passive.battery.more
		var hacker: Dictionary = _of(s, "hacker")[0]
		hacker.energy = 100.0
		var which: int = D.spells(D.stats("hacker")).find_custom(func(a: Dictionary) -> bool: return a.has("turret"))
		s.cast(hacker.id, hacker.pos + s.ahead, -1, which)
		var g: Dictionary = s.turrets[-1]
		s.zones.append({"kind": "tend", "room": g.room, "pos": g.pos, "more": tended, "t": 9.0})
		_until(c, 0.2)
		t.expect(g.haste == maxf(more, tended), "of a War Engine and a smith the larger counts (%s)" % g.haste)



# --- on screen ---

static func view(t: SceneTree) -> void:
	var app: Node = load("res://scenes/app.tscn").instantiate()
	t.root.add_child(app)
	await t.frames(4)
	for tap: String in ["versus", "pick:copyvine", "start"]:
		await t.tap_action(app.screen, tap)
		await t.frames(3)
	var v: View = app.screen
	v.looked = {"kind": "twinbud", "level": 1}
	await t.frames(3) # the card has its place once it is drawn
	for k: String in R.PACKS.plants.pool.keys() + ["bigbloom"]:
		v.looked = {"kind": k, "level": 1}
		var got: Array = v.looked_at()
		v.with_side(got[0], func() -> void:
			var names: Array = v.card.squares_of(got[1]).map(func(q: Dictionary) -> String: return q.name)
			t.expect(Ui.lines_of(v.says(k), v.card.aside - 26.0, v.card.SAID).size() <= 5, "%s has room for its words in its pack" % k)
			t.expect(not "{" in Words.about(k), "%s has all its numbers: %s" % [k, Words.about(k)])
			t.expect(("Grows" in names) == R.GROWERS.has(k) and ("Gets stronger each round." in v.says(k)) == (R.GROWERS.has(k) or k == "bigbloom"), "%s says whether it grows" % k)
			var wide := 0.0
			for tag: String in v.unit_tags(got[1]) + ["Lv. 2", "2/3 to Lv. 3"]:
				wide += Ui.text_w(tag, Ui.TINY) + 16.0
			t.expect(wide <= v.card.seat.size.x - v.card.TEXT_X - 14.0 - v.card.aside, "%s has room for its tags" % k))
	t.expect("stronger each round" in v.says("elder_bloom") and "grow" in t.Texts.tip(v.R.COMMANDERS.copyvine, "elder_bloom", "Ability"), "an Elder Bloom tells whom it lifts in this pack")
	v.looked = {}
	_put(v.run, [8, "thornblade", 10])
	_put(v.run, [4, "twinbud", 20])
	_put(v.run, [0, "root_smith"])
	v.run.settle(0, {})
	v.restart()
	t.expect(v._hops.has(4) and v._hops.has(8) and v.run.events.is_empty(), "as a new round begins, every plant that has grown hops")
	await t.frames(3)
	var big: Array = v.m.units.filter(func(u: Dictionary) -> bool: return u.kind == "bigbloom")
	t.expect(big.size() == R.HOUSES.bigbloom.units and v._size(big[0]) > v._size(v.m.units.filter(func(u: Dictionary) -> bool: return u.plot == 8)[0]), "the Twinbud's plot has its Bigbloom, bigger for every step")
	app.queue_free()
	await t.frames(2)
