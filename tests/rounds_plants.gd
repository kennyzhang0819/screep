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
	r.houses[h[0]] = {"kind": h[1], "makes": R.makes(h[1], grown), "level": h[3] if h.size() > 3 else 1, "parts": h[4] if h.size() > 4 else 1, "paid": R.PRICE, "grown": grown}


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
	var ripe := R.ripe()
	t.expect(ripe == 5 and is_equal_approx(R.lush(ripe), 0.5) and R.lush(0) == 0.0, "a plant grows five steps, to half as much again")
	var growers: Array = R.PACKS.plants.houses.keys().filter(func(k: String) -> bool: return R.grows(R.COMMANDERS.copyvine, k))
	t.expect(growers.size() == 6 and growers.all(func(k: String) -> bool: return R.PACKS.plants.pool[k] <= 3), "six cheap plants grow")
	t.expect(not R.grows(R.COMMANDERS.marshal, "thornblade"), "and nobody of the shared shop")

	var r := _yard(t, "copyvine", [[0, "thornblade"], [1, "nightthorn"], [2, "glass_bud", 4]])
	r.shop[1] = {"kind": "thornblade", "price": R.PRICE}
	r.freeze(1)
	r.events.clear()
	for n in ripe + 2:
		r.settle([1, -1, 0][n % 3], {})
		r.losses = 0
		t.expect(r.houses[0].grown == mini(n + 1, ripe), "a round makes it grow a step, however it went (%d)" % n)
	t.expect(r.houses[1].grown == 0 and r.houses[2].grown == ripe, "nobody else, and nobody past the last step")
	t.expect(r.events.filter(func(e: Dictionary) -> bool: return e.type == "grow" and e.plot == 0).size() == ripe, "each is told once")
	r.copper = 10
	t.expect(r.slot(1).kind == "thornblade" and r.buy(1, 5) and r.houses[5].grown == 0, "one kept in ice has not grown")
	t.expect(r.move(0, 9) and r.houses[9].grown == ripe, "moving costs nothing")
	t.expect(r.move(5, 9) and r.houses[9].parts == 2 and r.houses[9].grown == ripe, "merged, the growth of the older one stays")
	_put(r, [4, "thornblade", 1])
	t.expect(r.move(9, 4) and r.houses[4].level == 2 and r.houses[4].grown == ripe, "whichever is put on the other")
	_put(r, [6, "thornblade", 3, 1, 2])
	_put(r, [7, "thornblade", 1, 1, 2])
	t.expect(r.move(6, 7) and r.houses[7].level == 2 and r.houses[7].parts == 2 and r.houses[7].grown == 3 and not r.houses.has(6), "or of another level")
	_put(r, [6, "thornblade", 2, 2, 3])
	t.expect(r.move(6, 7) and r.houses[7].level == 3 and r.houses[7].grown == 3 and r.houses[6].level == 2 and r.houses[6].parts == 1 and r.houses[6].grown == 2, "and what is left over keeps its own")
	t.expect(r.move(6, 7) and r.houses[6].level == 3 and r.houses[7].grown == 2, "past the highest level nothing merges, and nobody grows by it")
	_put(r, [8, "thornblade", 5])
	t.expect(r.worth(8) == R.PRICE / 2, "it sells for what it cost, grown or not")

	# Copies and free ones are young.
	r = _yard(t, "copyvine", [])
	t.get_one(r, "longthorn", 0)
	t.expect(r.shop[-1].kind == "longthorn", "the Copy Vine offers it again")
	for i in 2:
		r.settle(0, {})
	t.expect(r.shop[-1].kind == "longthorn" and r.buy(r.shop.size() - 1, 1) and r.houses[1].grown == 0 and r.houses[0].grown == 2, "and that one starts anew")
	r = _yard(t, "duplicator", [[0, "heartwood", 4], [1, "heartwood", 0]])
	t.expect(r.move(1, 0) and r.houses[0].level == 2 and r.houses[0].grown == 4, "the Duplicator's twins too have the growth of the older")
	r = _yard(t, "iron_sergeant", [[0, "thornblade", 2]])
	r.settle(0, {})
	t.expect(r.houses[0].grown == 2, "whoever has one without the pack keeps what it has grown, and no more")

	# A Twinbud turns, and is still one to merge with.
	r = _yard(t, "copyvine", [[0, "twinbud"]])
	for n in 4:
		t.expect((r.houses[0].makes == "bigbloom") == (n >= 3) and r.houses[0].kind == "twinbud", "after three rounds it sends out a Bigbloom (%d)" % n)
		r.settle(0, {})
	t.get_one(r, "twinbud", 0)
	t.expect(r.houses[0].parts == 2 and r.houses[0].makes == "bigbloom" and r.houses[0].grown == 4, "one more put on it is another half of that")
	_put(r, [1, "twinbud", 0, 2])
	t.expect(r.move(0, 1) and r.houses[1].level == 2 and r.houses[1].parts == 3 and r.houses[1].makes == "bigbloom", "and a grown one put on a young level 2 turns that")

	_smiths(t)
	_saved(t)


static func _smiths(t: SceneTree) -> void:
	var r := _yard(t, "copyvine", [[0, "thornblade", 1], [1, "longthorn", 2], [2, "glass_bud", 4], [3, "nightthorn"]])
	t.expect(r.tended().is_empty(), "nobody is tended without a Root Smith")
	_put(r, [8, "root_smith"])
	t.expect(r.tended() == [1], "one smith tends the plant that is furthest, but not the one that is full grown by itself")
	r.settle(0, {})
	t.expect(r.houses[0].grown == 2 and r.houses[1].grown == 4 and r.houses[2].grown == 5 and r.houses[3].grown == 0, "that one grows a step more")
	_put(r, [4, "thornblade", 0, 2])
	t.expect(r.tended() == [4], "the highest level comes first")
	_put(r, [9, "root_smith"])
	t.expect(r.tended() == [4, 0], "two smiths tend two plants")
	r.houses.erase(9)
	_put(r, [8, "root_smith", 0, 2])
	_put(r, [5, "twinbud", 1])
	t.expect(r.tended() == [4, 0, 5], "one of level 2 has as many hands as the three in it")
	r.houses[8].parts = 2
	_put(r, [6, "gourd_roller", 0])
	t.expect(r.tended().size() == 4, "and one more for a charge")
	r.houses[8].parts = 1
	r.houses.erase(6)
	var were: Dictionary = r.houses.duplicate(true)
	r.settle(0, {})
	t.expect(range(3).all(func(i: int) -> bool: return r.houses[[4, 0, 5][i]].grown == were[[4, 0, 5][i]].grown + 2), "never one plant twice")


static func _saved(t: SceneTree) -> void:
	var r := _yard(t, "architect", [[0, "twinbud", 4], [1, "thornblade", 0], [2, "gourd_roller", 5, 2]])
	var town: Dictionary = JSON.parse_string(JSON.stringify(r.town()))
	t.expect(Rounds.fair(town) and int(town.houses[0].grown) == 4 and town.houses[0].makes == "bigbloom" and not town.houses[1].has("grown"), "a saved town knows how far its plants have grown")
	for h: Dictionary in town.houses:
		h.erase("grown")
		h.makes = h.kind
	t.expect(Rounds.fair(town), "one from before anybody grew is still met")
	var c := Clash.new()
	c.open(town, r.town(), 1)
	t.expect(c.sides[0].units.all(func(u: Dictionary) -> bool: return u.grown == 0) and c.sides[1].units.size() == c.sides[0].units.size() - R.HOUSES.twinbud.units + R.HOUSES.bigbloom.units, "and fights with all its plants young")
	for bad: Array in [["thornblade", "thornblade", 6], ["thornblade", "thornblade", -1], ["nightthorn", "nightthorn", 2], ["twinbud", "bigbloom", 2], ["twinbud", "twinbud", 3], ["thornblade", "bigbloom", 5]]:
		var cheat := town.duplicate(true)
		cheat.houses = [{"plot": 0, "kind": bad[0], "makes": bad[1], "level": 1, "grown": bad[2]}]
		t.expect(not Rounds.fair(cheat), "nobody can have a %s that makes a %s at step %d" % bad)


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
			var c := _fight(t, who, range(4).map(func(i: int) -> Array: return [i, "thornblade", i + 2, level]), [])
			for u: Dictionary in c.sides[0].units:
				var one: float = R.power("thornblade", level) * u.get("bulk", 1.0)
				var more := 1.0 + R.lush(u.plot + 2)
				t.expect(is_equal_approx(u.max_hp, R.even(s.hp * one * more)) and is_equal_approx(u.max_bark, R.even(s.bark * one * more)) and fmod(u.max_hp, R.EVEN) == 0.0 and fmod(u.max_bark, R.EVEN) == 0.0, "grown %d steps it has that much more health, in fives (%s)" % [u.plot + 2, u.max_hp])
				t.expect(is_equal_approx(c.sides[0].unit_stat(u, "dmg"), s.dmg * one * (more + line) * D.ALLY_POWER), "and damage, which is added to what a full line gives, not times it")
	# Past the limit each stands for several, and has grown all the same.
	var crowd := _fight(t, "copyvine", range(16).map(func(i: int) -> Array: return [i, "thornblade", 5, 3]), [])
	var u: Dictionary = crowd.sides[0].units[0]
	t.expect(crowd.sides[0].units.size() == R.LIMIT and u.bulk > 1.0 and is_equal_approx(u.max_hp, R.even(s.hp * R.power("thornblade", 3) * u.bulk * 1.5)), "a crowd past the limit has grown too")
	var young := _fight(t, "copyvine", [[0, "seed_gate"], [12, "thornblade", 5]], [[12, "guard"], [13, "guard"]])
	_until(young, 20.0, func() -> bool: return young.sides[0].units.any(func(x: Dictionary) -> bool: return x.has("expires")))
	t.expect(young.sides[0].units.any(func(x: Dictionary) -> bool: return x.has("expires") and not x.has("grown")), "what a Seed Gate brings has not grown")


static func _finisher(t: SceneTree) -> void:
	var gain: float = D.stats("elder_bloom").passive.aura.dmg
	var list := [[0, "elder_bloom"], [12, "thornblade", 0], [13, "nightthorn"], [14, "twinbud", 4], [4, "sun_reed"]]
	var c := _fight(t, "copyvine", list, [])
	_until(c, 0.2)
	t.expect(c.sides[0].units.all(func(u: Dictionary) -> bool: return u.aura_dmg == (gain if u.has("grown") else 0.0)) and _of(c.sides[0], "bigbloom")[0].aura_dmg == gain, "an Elder Bloom lifts those who grow, young ones too, and nobody else")
	c = Clash.new()
	c.open(t.a_town("marshal", [[0, "elder_bloom"], [12, "thornblade"], [13, "nightthorn"]]), t.a_town("marshal", []), 1)
	_until(c, 0.2)
	t.expect(c.sides[0].units.all(func(u: Dictionary) -> bool: return u.aura_dmg == (0.0 if u.kind == "elder_bloom" else gain)), "in the shared shop still every plant")


static func _dead(t: SceneTree) -> void:
	var c := _fight(t, "copyvine", [[0, "grave_bloom"], [12, "thornblade", 5], [13, "thornblade", 4], [14, "nightthorn"]], [[0, "guard"]])
	var s: RefCounted = c.sides[0]
	var p: Dictionary = D.stats("grave_bloom").passive.revive
	var bloom: Dictionary = _of(s, "grave_bloom")[0]
	for u: Dictionary in _of(s, "grave_bloom").slice(1):
		s._hurt_squad(u, INF)
	_until(c, 0.1)
	var ripe: Dictionary = s.units.filter(func(u: Dictionary) -> bool: return u.plot == 12)[0]
	var nearly: Dictionary = s.units.filter(func(u: Dictionary) -> bool: return u.plot == 13)[0]
	var had: float = bloom.energy
	s._hurt_squad(ripe, INF)
	s._hurt_squad(nearly, INF)
	s._hurt_squad(_of(s, "nightthorn")[0], INF)
	var seen := _until(c, 0.05)
	t.expect(ripe in s.units and ripe.hp == R.even(ripe.max_hp * p.hp) and bloom.energy < had - p.energy + 1.0, "a Grave Bloom raises one that is full grown, for energy")
	t.expect(not nearly in s.units and seen.filter(func(e: Dictionary) -> bool: return e.type == "raise").size() == 1, "nobody who is not")
	s._hurt_squad(ripe, INF)
	_until(c, 0.05)
	t.expect(not ripe in s.units, "and nobody twice")


## Doubles of a plant are as far grown as it is.
static func _likes(t: SceneTree) -> void:
	var c := _fight(t, "copyvine", [[12, "gourd_roller", 5]], [])
	var s: RefCounted = c.sides[0]
	var u: Dictionary = s.units[0]
	var y: Dictionary = s._add_like(u, u.kind, u.pos, u.rank, 0)
	t.expect(y.max_hp == u.max_hp and y.max_bark == u.max_bark and s.unit_stat(y, "dmg") == s.unit_stat(u, "dmg") and y.grown == 5, "whoever stands in for one has grown as far")
	t.expect(not s._add_unit("gourd_roller", u.pos, 1, 0).has("grown"), "and who comes after it has not")


## Under a Hush Moss's web nobody on the ground attacks.
static func _web(t: SceneTree) -> void:
	var c := _fight(t, "copyvine", [[12, "ironthorn"], [13, "ironthorn"], [8, "hush_moss"]], [[12, "guard"], [13, "guard"], [14, "guard"], [9, "bat"]])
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
	var c := _fight(t, "copyvine", [[8, "ember_poppy"], [4, "longthorn"], [5, "longthorn"], [13, "thornblade"]], [[12, "mammoth"], [13, "guard"]], "marshal")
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
	var c := _fight(t, "copyvine", [[13, "ironthorn"], [8, "glaive_fern"], [10, "glaive_fern"]], [[12, "wolf"], [13, "wolf"], [14, "wolf"]])
	var s: RefCounted = c.sides[1]
	var pulled := func() -> Array: return s.units.filter(func(u: Dictionary) -> bool: return s._grip(u.id).get("taunt_t", 0.0) > 0.1)
	_until(c, 12.0, func() -> bool: return pulled.call().size() >= 5)
	c.step()
	var list: Array = pulled.call()
	t.expect(list.size() >= 5 and list.all(func(u: Dictionary) -> bool: return u.target == s._grip(u.id).taunt or s.find(s._grip(u.id).taunt).is_empty() or s._held(u)), "whoever an Ironthorn taunts goes for it (%d)" % list.size())


## A Heartwood gives plants near it their shields back while they fight, and walks along.
static func _feeds(t: SceneTree) -> void:
	var c := _fight(t, "copyvine", [[8, "heartwood"], [9, "thornblade"], [13, "ironthorn"]], [[13, "mammoth"]], "marshal")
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
	var c := _fight(t, "copyvine", [[5, "glass_bud"], [12, "thornblade"]], [[13, "bear"], [12, "bear"]])
	var s: RefCounted = c.sides[0]
	var l: Dictionary = D.stats("glass_bud").passive.link
	_until(c, 1.5)
	var buds := _of(s, "glass_bud")
	t.expect(buds.size() == R.HOUSES.glass_bud.units and buds.all(func(u: Dictionary) -> bool: return is_equal_approx(u.linked, l.rate * (buds.size() - 1))), "Glass Buds quicken each other on the way")
	c = _fight(t, "copyvine", [[4, "gourd_roller"], [12, "thornblade"], [13, "thornblade"]], [[12, "guard"], [13, "guard"], [14, "guard"]])
	var seen := _until(c, 25.0)
	t.expect(seen.any(func(e: Dictionary) -> bool: return e.type == "boom" and e.kind == "gourd"), "a Gourd Roller's gourds go off in a round")


## A stolen plant is as far grown as it was, in the shop, on the plot and in a fight, and grows no further.
static func _stolen(t: SceneTree) -> void:
	var r: Rounds = t.a_run("night_agent")
	var theirs := _yard(t, "copyvine", [[3, "twinbud", 4]]).town()
	r.settle(1, theirs)
	t.expect(r.gifts.size() == 1 and r.gifts[0].kind == "twinbud" and r.gifts[0].get("grown", 0) == 4, "whoever steals a plant takes its growth with it (%s)" % [r.gifts])
	r.buy(R.SHOP, 6)
	t.expect(r.houses[6].grown == 4 and r.houses[6].makes == "bigbloom", "it stands there as it was")
	r.settle(1, t.a_town("mole", []))
	t.expect(r.houses[6].grown == 4, "and grows no further with him")
	var town: Dictionary = JSON.parse_string(JSON.stringify(r.town()))
	t.expect(Rounds.fair(town), "his town can be met")
	var c := Clash.new()
	c.open(town, t.a_town("mole", [[12, "wolf"]]), 1)
	var own := _fight(t, "copyvine", [[6, "twinbud", 4]], [])
	t.expect(c.sides[0].units.size() == 1 and c.sides[0].units[0].kind == "bigbloom" and c.sides[0].units[0].grown == 4, "and it fights as far grown")
	var share: float = R.PACKS.plants.houses.twinbud.get("might", 1.0)
	t.expect(share != 1.0 or c.sides[0].units[0].max_hp == own.sides[0].units[0].max_hp, "as strong as at home")
	r.settle(1, _yard(t, "copyvine", [[3, "nightthorn"]]).town())
	t.expect(not r.gifts[0].has("grown"), "whoever does not grow has none")


## Plants beside units of the other packs, as only he has them together who steals.
static func _strangers(t: SceneTree) -> void:
	# Whoever rides in a bus that is under a web does not shoot.
	var c := Clash.new()
	c.open(t.a_town("night_agent", [[12, "battle_bus"]]), t.a_town("marshal", [[12, "guard"]]), 1)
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
	c = _fight(t, "copyvine", [[0, "grave_bloom"], [12, "thornblade", 5]], [[0, "guard"]])
	var thorn: Dictionary = _of(c.sides[0], "thornblade")[0]
	thorn.hp = -INF
	thorn.eaten = true
	t.expect(not _until(c, 0.1).any(func(e: Dictionary) -> bool: return e.type == "raise"), "whoever was eaten is not raised")
	# On one gun a War Engine and a smith who tends do not add up.
	for tended: float in [0.2, 5.0]:
		c = Clash.new()
		c.open(t.a_town("marshal", [[12, "war_engine"], [13, "hacker"]]), t.a_town("copyvine", [[0, "ironbark"]]), 1)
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
	for tap: String in ["freeplay", "pick:copyvine", "start"]:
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
			t.expect(("Grows" in names) == R.GROWERS.has(k) and ("each round you keep it" in v.says(k)) == (R.GROWERS.has(k) or k == "bigbloom"), "%s says whether it grows" % k)
			var wide := 0.0
			for tag: String in v.unit_tags(got[1]) + ["Lv. 2", "2/3 to Lv. 3"]:
				wide += Ui.text_w(tag, Ui.TINY) + 16.0
			t.expect(wide <= v.card.seat.size.x - v.card.TEXT_X - 14.0 - v.card.aside, "%s has room for its tags" % k))
	t.expect("grow" in v.says("elder_bloom") and "grow" in v.R.COMMANDERS.copyvine.says.elder_bloom, "an Elder Bloom tells whom it lifts in this pack")
	v.looked = {}
	_put(v.run, [12, "thornblade", 1])
	_put(v.run, [8, "twinbud", 2])
	_put(v.run, [4, "root_smith"])
	v.run.settle(0, {})
	v.restart()
	t.expect(v._grew.keys() == [8, 12] and v._grew[8][1] == 2 and v._grew[12][1] == 1 and v.run.events.is_empty(), "a new round opens a petal on every plant that has grown, two where the smith was (%s)" % [v._grew])
	await t.frames(3)
	var big: Array = v.m.units.filter(func(u: Dictionary) -> bool: return u.kind == "bigbloom")
	t.expect(big.size() == R.HOUSES.bigbloom.units and v._size(big[0]) > v._size(v.m.units.filter(func(u: Dictionary) -> bool: return u.plot == 12)[0]) and ["Grown", "4/5"] in v.unit_facts(big[0]), "the Twinbud's plot has its Bigbloom, bigger for every step")
	app.queue_free()
	await t.frames(2)
