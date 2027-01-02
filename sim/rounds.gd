extends RefCounted
## A run of rounds against other players' towns: the shop, the grid of plots, merging, and the score. One round is a build phase
## without a clock, `ready`, which hands out the town as plain data, and a fight of two towns (sim/clash.gd) whose end
## goes to `settle`. No fight pays anything, so a town can be checked from what was bought alone. Deterministic: only `rng`.
## Which houses there are, and of which tier, is for the pack he plays to say (`pool`).
## Commands: buy, freeze, move, sell, reroll, ready.

const D := preload("res://sim/squad_defs.gd")
const R := preload("res://sim/rounds_defs.gd")

const NEAR := 1 # rounds a town may be off; past what the pool has, a scripted player stands in

var who := {} # the commander, as he plays the pack of this run (R.who)
var round := 1
var wins := 0
var losses := 0
var endless := false # on after the victory
var copper := 0
var tier := 1 # houses of up to this tier are on offer
var grown := 0 # towards the next tier, of `step`
var scouts := 0 # bought so far
var shop: Array = [] # {kind, price, frozen} by slot, {} once bought
var gifts: Array = [] # the same, on offer for a round, whatever is rerolled, or for as long as they are frozen
var houses := {} # plot -> {kind, makes, level, parts, paid, grown, honed}: what stands there, how far it is to its next level (R.copies), and the percent of health and of damage it has gained for good (`gain`)
var rolled := 0 # rerolls, this round
var copied := false # whether the last one bought was bought again this round (`repeats`)
var last := "" # the kind bought last
var run := 0 # what tells this run from others
var met: Array = [] # ids of the towns fought
var beaten := {} # the town or the army of the last fight, if it was won
var history: Array = [] # 1 for a win, -1 for a loss, 0 for a draw
var events: Array = [] # {type, plot}, for the view to show and clear
var rng := RandomNumberGenerator.new()


## Without a `pack` he plays the one of his entry.
func start(commander: String, game_seed: int, pack := "") -> void:
	who = R.who(commander, pack)
	run = game_seed
	rng.seed = game_seed
	_open()


func _open() -> void:
	copper = R.INCOME + who.get("income", 0) # what was left of the last round is gone
	rolled = 0
	copied = false
	_stock()


func over() -> bool:
	return losses >= lives() or won() and not endless


## The losses that end the run.
func lives() -> int:
	return R.LIVES


## The wins that end it well.
func goal() -> int:
	return R.WINS


## Whether the run is a victory, however it goes on.
func won() -> bool:
	return wins >= goal()


## What the player sees counted as rounds.
func stage() -> int:
	return round


## What a fight that ended so for our side counts as: 1 won, -1 lost, 0 neither.
func verdict(result: int) -> int:
	return result


## The town that waits for this one and may be seen before Ready, {} where nobody knows whom he will meet.
func ahead() -> Dictionary:
	return {}


## After the victory: on with the same town and lives, for as many wins as it takes to lose them.
func go_on() -> bool:
	if endless or not won() or losses >= lives():
		return false
	endless = true
	_next_round()
	return true


# --- the shop ---

## Fills the shop anew, all but what is frozen.
func _stock() -> void:
	while shop.size() < R.SHOP:
		shop.append({})
	var pool: Array = who.pool.keys().filter(func(k: String) -> bool: return who.pool[k] <= tier)
	for i in R.SHOP:
		if not frozen(i):
			shop[i] = _on_offer(pool[rng.randi_range(0, pool.size() - 1)])
	_repeat()


func _on_offer(kind: String, price := R.PRICE) -> Dictionary:
	return {"kind": kind, "price": price}


func _repeat() -> void:
	if who.has("repeats") and last != "" and not copied and not frozen(shop.size() - 1):
		shop[-1] = _on_offer(last, who.repeats)
		shop[-1]["echo"] = true


func frozen(i: int) -> bool:
	return i >= 0 and slot(i).get("frozen", false)


## Keeps what is in slot `i`, a gift too, through rerolls and into the next rounds, until it is bought or unfrozen the same way.
func freeze(i: int) -> bool:
	if not _may() or i < 0 or slot(i).is_empty():
		return false
	slot(i).frozen = not frozen(i)
	return true


## One unit for one of `kind` that has reached a new level, at the price of any.
func _offer_next(kind: String) -> void:
	var of := mini(maxi(tier, mini(tier + R.GIFT, R.GIFT_LAST)), R.TIERS) if R.GIFT_FROM == 1 else mini(R.tier_of(who, kind) + R.GIFT, tier)
	var pool: Array = who.pool.keys().filter(func(k: String) -> bool: return who.pool[k] == of)
	gifts.append(_on_offer(pool[rng.randi_range(0, pool.size() - 1)], who.get("level_price", R.PRICE)))


## What is in a slot: the shop's from 0, and the gifts after them.
func slot(i: int) -> Dictionary:
	return shop[i] if i < shop.size() else gifts[i - shop.size()] if i < shop.size() + gifts.size() else {}


func reroll_cost() -> int:
	return 0 if rolled < who.get("free_rolls", 0) else R.REROLL


func reroll() -> bool:
	if not _may() or copper < reroll_cost():
		return false
	copper -= reroll_cost()
	rolled += 1
	_stock()
	return true


## What the next tier takes: what the rounds from this one to it bring.
func step() -> int:
	return (R.TIER_OPENS[tier - 1] - (R.TIER_OPENS[tier - 2] if tier > 1 else 1)) * R.TIER_ROUND


## Brings the next tier nearer, and opens it.
func _grow(by: int) -> void:
	grown += by
	while tier < R.TIERS and grown >= step():
		grown -= step()
		tier += 1
	if tier >= R.TIERS:
		grown = 0


## Whether a command counts now.
func _may() -> bool:
	return not over()


# --- houses ---

func free_plots() -> Array:
	return range(R.plots(who)).filter(func(i: int) -> bool: return not houses.has(i))


## Why slot `i` cannot be bought onto `plot`: "" when it can, else none, copper or taken. Without a plot, whether it can go anywhere at all: "", none, copper or full.
func bar_buy(i: int, plot := -1) -> String:
	var s := slot(i)
	if not _may() or s.is_empty() or plot >= R.plots(who):
		return "none"
	if copper < s.price:
		return "copper"
	if plot < 0:
		return "full" if free_plots().is_empty() and takers(s.kind).is_empty() and not houses.keys().any(func(p: int) -> bool: return eats(p, s.kind)) else ""
	return "" if not houses.has(plot) or merges(s.kind, 1, plot) or eats(plot, s.kind) else "taken"


## Buys the house in slot `i` and puts it on `plot`: a free one, or one with a house it merges with, or with somebody who eats it.
func buy(i: int, plot: int) -> bool:
	if plot < 0 or bar_buy(i, plot) != "":
		return false
	var s := slot(i)
	copper -= s.price
	if i < shop.size():
		shop[i] = {}
	else:
		gifts.remove_at(i - shop.size())
	last = s.kind
	if R.HOUSES[s.kind].get("scout", false):
		scouts += 1
		_grow(R.TIER_SCOUT)
	copied = copied or s.get("echo", false)
	_repeat()
	if eats(plot, s.kind):
		var more := meal(plot, s.kind)
		events.append({"type": "eat", "plot": plot, "kind": s.kind})
		gain(plot, more, more)
		return true
	if houses.has(plot):
		_fuse(plot, 1, s.price)
	else:
		houses[plot] = _bought(s, plot)
		events.append({"type": "place", "plot": plot})
	_train(plot)
	return true


func _bought(s: Dictionary, _plot: int) -> Dictionary:
	return {"kind": s.kind, "makes": s.kind, "level": 1, "parts": 1, "paid": s.price, "grown": 0, "honed": 0}


## The plots next to one.
func beside(plot: int) -> Array:
	return R.beside(plot)


## The free plot for a kind: in position if there is one, else as near to it as can be.
func suits(kind: String) -> int:
	var want := R.column_of(who, kind)
	var best := -1
	var least := 99.0
	for i: int in free_plots():
		var far := absf(i / R.ROWS - want) + absf(i % R.ROWS - (R.ROWS - 1) / 2.0) * 0.1
		if far < least:
			least = far
			best = i
	return best


## How many were bought for a house.
func _bought_in(h: Dictionary) -> int:
	return R.copies(who, h.level, h.parts)


func _copies(plot: int) -> int:
	return R.copies(who, houses[plot].level, houses[plot].parts)


## The plots of a kind with a house that takes one more, the furthest merged first.
func takers(kind: String) -> Array:
	var out := houses.keys().filter(func(i: int) -> bool: return houses[i].kind == kind and houses[i].level < R.LEVELS)
	out.sort_custom(func(a: int, b: int) -> bool: return _copies(a) > _copies(b) if _copies(a) != _copies(b) else a < b)
	return out


## The parts of the house of a kind that is the furthest merged and takes one more, 0 for none.
func begun(kind: String) -> int:
	var to := takers(kind)
	return 0 if to.is_empty() else houses[to[0]].parts


## Whether a house dropped on `plot` merges with the one there: the house on plot `from`, or one from the shop. Their levels need
## not be the same, only the highest takes nothing and goes into nothing.
func merges(kind: String, level: int, plot: int, from := -1) -> bool:
	return plot != from and houses.has(plot) and houses[plot].kind == kind and maxi(level, houses[plot].level) < R.LEVELS


## Adds `copies` more to the house on `plot`, which cost `paid` and were merged up to level `had`. Of what the two have
## gained for good it keeps the more, of health and of damage.
func _fuse(plot: int, copies: int, paid: int, grown := 0, honed := 0, had := 1) -> void:
	var h: Dictionary = houses[plot]
	h["grown"] = maxi(grown, h.get("grown", 0))
	h["honed"] = maxi(honed, h.get("honed", 0))
	h.makes = R.makes(h.kind, h.grown)
	var most := maxi(had, h.level)
	var now := R.stage(who, _copies(plot) + copies)
	h.level = now[0]
	h.parts = now[1]
	h.paid += paid
	if h.level > most:
		_offer_next(h.kind)
	events.append({"type": "merge" if h.level > most else "part", "plot": plot, "level": h.level, "gifts": gifts.slice(-1) if h.level > most else []})


## Puts the house on plot `from` on another. It merges with one of its kind there, and what is more than the highest level takes
## stays on `from`, as a house of so many copies; any other changes places with it.
func move(from: int, to: int) -> bool:
	if not _may() or not houses.has(from) or to < 0 or to >= R.plots(who) or from == to:
		return false
	var h: Dictionary = houses[from]
	if merges(h.kind, h.level, to, from):
		var has := _copies(from)
		var n := mini(has, R.most(who) - _copies(to))
		var paid: int = h.paid * n / has
		var had: int = h.level
		if n == has:
			houses.erase(from)
		else:
			var left := R.stage(who, has - n)
			h.level = left[0]
			h.parts = left[1]
			h.paid -= paid
		_fuse(to, n, paid, h.get("grown", 0), h.get("honed", 0), had)
		return true
	houses.erase(from)
	if houses.has(to):
		houses[from] = houses[to]
	houses[to] = h
	return true


func worth(plot: int) -> int:
	return houses[plot].paid / 2


func sell(plot: int) -> bool:
	if not _may() or not houses.has(plot):
		return false
	copper += worth(plot)
	houses.erase(plot)
	return true


# --- a round ---

## Ends the build phase: the town as it goes into the fight, and into the pool for others to meet. Plain data.
func ready() -> Dictionary:
	return {} if not _may() else town()


func town() -> Dictionary:
	var list: Array = []
	var at := houses.keys()
	at.sort()
	for i: int in at:
		var h: Dictionary = houses[i]
		list.append({"plot": i, "kind": h.kind, "makes": h.makes, "level": h.level, "parts": h.parts})
		for key: String in ["grown", "honed"]:
			if h.get(key, 0) > 0:
				list[-1][key] = h[key]
	return {"v": R.VERSION, "id": "%d-%d" % [run, round], "run": run, "who": who.key, "pack": who.get("pack", ""), "round": round, "wins": wins, "losses": losses, "tier": tier,
		"hero": who.has("hero") and copper >= who.get("hoard", 0), "houses": list}


## The fight is over: 1 for a win, -1 for a loss, 0 for a draw, against this town. The next round opens. `kept` are the plots of the
## houses it has made better (`honored` in sim/clash_side.gd).
func settle(result: int, against: Dictionary, kept: Array = []) -> void:
	met.append(against.get("id", ""))
	history.append(result)
	beaten = against if result > 0 else {}
	if result > 0:
		wins += 1
	elif result < 0:
		losses += 1
	gifts = gifts.filter(func(g: Dictionary) -> bool: return g.get("frozen", false))
	if not over():
		for i: int in kept:
			promote(i)
		_next_round()


func _next_round() -> void:
	round += 1
	_grow(R.TIER_ROUND)
	_steal()
	_ripen()
	_drill()
	_open()


## A thief has a few of one kind for nothing out of the army he has just beaten: of the one that is the furthest merged of those he has, or of any, but
## one that is of the highest level already only if there is no other.
func _steal() -> void:
	if not who.has("steals"):
		return
	var has := {}
	for k: String in R.spoils(beaten):
		var to := takers(k)
		has[k] = _copies(to[0]) if not to.is_empty() else -1 if houses.values().any(func(h: Dictionary) -> bool: return h.kind == k) else 0
	if has.is_empty():
		return
	var most: int = has.values().max()
	var some := has.keys().filter(func(k: String) -> bool: return has[k] == most)
	var kind: String = some[rng.randi_range(0, some.size() - 1)]
	for i in who.steals:
		gifts.append(_on_offer(kind, 0))


# --- what a house gains for good ---

## So many percent more health and damage for the house on `plot`, for as long as it is kept, up to what its kind can gain.
func gain(plot: int, hp: int, dmg: int) -> void:
	var h: Dictionary = houses[plot]
	var was := [h.get("grown", 0), h.get("honed", 0)]
	h["grown"] = mini(R.most_gain(h.kind), was[0] + hp)
	h["honed"] = mini(R.most_gain(h.kind), was[1] + dmg)
	if was == [h.grown, h.honed]:
		return
	events.append({"type": "grow", "plot": plot})
	if h.makes != R.makes(h.kind, h.grown):
		h.makes = R.makes(h.kind, h.grown)
		events.append({"type": "turn", "plot": plot})


## Percent of health and damage the house on `plot` gains with a promotion, 0 if it has every rank or none is to be had: only units of a
## pack with `ranks` have them, and some of those gain two at a time (`learns`).
func rises(plot: int) -> int:
	if not houses.has(plot) or not who.has("pack") or not R.PACKS[who.pack].get("ranks", false):
		return 0
	var mine := R.entry(who, houses[plot].kind)
	return 0 if mine.is_empty() else mini(R.RANK * int(mine.get("learns", 1)), R.most_gain(houses[plot].kind) - houses[plot].get("grown", 0))


func promote(plot: int) -> void:
	var by := rises(plot)
	if by > 0:
		gain(plot, by, by)


## Whom the scripted players take a fight nobody has played to have made better: the higher half of the houses if it was won, else the
## highest. `fate` is 1 to win them all and -1 to lose them all, and without it they win every other one.
func likely(fate := 0) -> Array:
	var at := houses.keys()
	at.sort_custom(func(a: int, b: int) -> bool: return houses[a].level > houses[b].level if houses[a].level != houses[b].level else a < b)
	return at.slice(0, (at.size() + 1) / 2 if fate > 0 or fate == 0 and round % 2 == 0 else 1)


## The plots of those who rise when a unit of `kind` is placed on `plot`: beside one who `trains`, or he himself, if he `joins` those with a rank.
func trained(kind: String, plot: int) -> Array:
	var mine := R.entry(who, kind)
	if mine.has("trains"):
		return beside(plot).filter(func(i: int) -> bool: return rises(i) > 0)
	return [plot] if mine.has("joins") and beside(plot).any(func(i: int) -> bool: return houses.has(i) and R.ranks(who, houses[i].get("grown", 0)) > 0) \
			and (not houses.has(plot) or houses[plot].get("grown", 0) == 0) else []


func _train(plot: int) -> void:
	for i: int in trained(houses[plot].kind, plot):
		promote(i)


## Whether what stands on `plot` eats a unit of `kind` that is dropped on it from the shop: any but its own kind, which merges, until it has gained all it can.
func eats(plot: int, kind: String) -> bool:
	return houses.has(plot) and houses[plot].kind != kind and R.entry(who, houses[plot].kind).has("feeds") and mini(houses[plot].get("grown", 0), houses[plot].get("honed", 0)) < R.most_gain(houses[plot].kind)


## What the house on `plot` gains by eating a unit of `kind`, in percent.
func meal(plot: int, kind: String) -> int:
	return int(R.entry(who, houses[plot].kind).feeds) * int(R.entry(who, kind).get("food", 1))


## Whoever `drills` promotes one of those beside it each round, one more at every level: the lowest rank first, then the highest level.
func _drill() -> void:
	var at := houses.keys()
	at.sort()
	for i: int in at:
		for j: int in drilled(i):
			promote(j)


## Whom the house on `plot` would promote as a round ends.
func drilled(plot: int) -> Array:
	var n := int(R.entry(who, houses[plot].kind).get("drills", 0)) * int(houses[plot].level)
	if n <= 0:
		return []
	var some := beside(plot).filter(func(k: int) -> bool: return rises(k) > 0)
	some.sort_custom(func(a: int, b: int) -> bool:
		var x: Dictionary = houses[a]
		var y: Dictionary = houses[b]
		return x.get("grown", 0) < y.get("grown", 0) if x.get("grown", 0) != y.get("grown", 0) else x.level > y.level if x.level != y.level else a < b)
	return some.slice(0, n)


## Everybody who grows gains by the round he was kept, and whom a Root Smith tends twice as much.
func _ripen() -> void:
	var care := tended()
	var at := houses.keys()
	at.sort()
	for i: int in at:
		var by := R.grows(who, houses[i].kind) * (2 if i in care else 1)
		if by > 0:
			gain(i, by, by)


## The plots whose plants grow twice as this round ends, one for every copy of a unit that `nurtures`: the highest level first, then
## whoever is furthest. Nobody is tended who will be full grown by himself.
func tended() -> Array:
	var hands := 0
	for h: Dictionary in houses.values():
		if D.stats(h.makes).get("passive", {}).get("nurtures", false):
			hands += _bought_in(h)
	if hands == 0:
		return []
	var at := houses.keys().filter(func(i: int) -> bool: return R.grows(who, houses[i].kind) > 0 and houses[i].get("grown", 0) + R.grows(who, houses[i].kind) < R.most_gain(houses[i].kind))
	at.sort_custom(func(a: int, b: int) -> bool:
		var x: Dictionary = houses[a]
		var y: Dictionary = houses[b]
		return x.level > y.level if x.level != y.level else x.parts > y.parts if x.parts != y.parts else x.get("grown", 0) > y.get("grown", 0) if x.get("grown", 0) != y.get("grown", 0) else a < b)
	return at.slice(0, hands)


## Whom to fight out of `pool`: a town of these rules and this round, or of one at most NEAR rounds off, never of this run
## or met before, and of those one of the three whose record is closest to ours.
func pick_foe(pool: Array) -> Dictionary:
	var fit := pool.filter(func(t: Dictionary) -> bool: return fair(t) and int(t.run) != run and not t.id in met and absi(int(t.round) - round) <= NEAR)
	if fit.is_empty():
		return {}
	var off := func(t: Dictionary) -> int: return absi(int(t.round) - round) * 100 + absi(int(t.wins) - wins)
	fit.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return off.call(a) < off.call(b) if off.call(a) != off.call(b) else str(a.id) < str(b.id))
	return fit[rng.randi_range(0, mini(3, fit.size()) - 1)]


## Whether a saved town can be fought: of these rules, with a pack there is, kinds its commander can have out of it, and plots, levels, parts and growth that exist.
static func fair(t: Dictionary) -> bool:
	if int(t.get("v", 0)) != R.VERSION or not R.COMMANDERS.has(t.get("who", "")) or not t.has_all(["id", "run", "round", "wins", "houses", "hero"]) or not t.houses is Array:
		return false
	var pack: Variant = t.get("pack", "")
	if not pack is String or pack != "" and not R.PACKS.has(pack):
		return false
	var his := R.who_of(t)
	var most := R.plots(his)
	var used := {}
	for h: Variant in t.houses:
		if not h is Dictionary or not h.has_all(["plot", "kind", "makes", "level"]) or not R.may_have(his, h.kind) or used.has(int(h.plot)):
			return false
		used[int(h.plot)] = true
		if int(h.plot) < 0 or int(h.plot) >= most or int(h.level) < 1 or int(h.level) > R.LEVELS:
			return false
		for key: String in ["grown", "honed"]:
			if int(h.get(key, 0)) < 0 or int(h.get(key, 0)) > R.most_gain(h.kind):
				return false
		if h.makes != R.makes(h.kind, int(h.get("grown", 0))):
			return false
		var parts := int(h.get("parts", 1))
		if parts < 1 or not h.has("at") and parts > R.most_parts(his, int(h.level)):
			return false
	return true
