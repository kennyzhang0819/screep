extends RefCounted
## A run of rounds against other players' towns: the shop, the grid of plots, merging, and the score. One round is a build phase
## without a clock, `ready`, which hands out the town as plain data, and a fight of two towns (sim/clash.gd) whose end
## goes to `settle`. No fight pays anything, so a town can be checked from what was bought alone. Deterministic: only `rng`.
## Commands: buy, move, sell, reroll, advance, choose, ready.

const D := preload("res://sim/squad_defs.gd")
const R := preload("res://sim/rounds_defs.gd")

var who := {} # the commander
var round := 1
var wins := 0
var losses := 0
var copper := 0
var tier := 1 # houses of up to this tier are on offer
var waited := 0 # rounds since the tier was bought
var shop: Array = [] # {kind, price} by slot, {} once bought
var gifts: Array = [] # the same, on offer until taken, whatever is rerolled
var houses := {} # plot -> {kind, makes, level, paid}: what stands there
var choice := {} # {plot, of}: a merged house waits to be told which variant it becomes
var bought := false # something, this round
var last := "" # the kind bought last
var run := 0 # what tells this run from others
var met: Array = [] # ids of the towns fought
var history: Array = [] # 1 for a win, -1 for a loss, 0 for a draw
var events: Array = [] # {type, plot}, for the view to show and clear
var rng := RandomNumberGenerator.new()


func start(commander: String, game_seed: int) -> void:
	who = R.COMMANDERS[commander]
	run = game_seed
	rng.seed = game_seed
	_open()


## Four commanders to pick from, by the seed of the run, each bending another part of the game.
static func offer(game_seed: int, n := 4) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = game_seed
	var pool: Array = R.COMMANDERS.keys()
	var out: Array = []
	while out.size() < n and not pool.is_empty():
		var id: String = pool[r.randi_range(0, pool.size() - 1)]
		out.append(id)
		pool = pool.filter(func(k: String) -> bool: return R.COMMANDERS[k].bends != R.COMMANDERS[id].bends)
	return out


func _open() -> void:
	copper += R.income(round)
	bought = false
	_stock()


func over() -> bool:
	return wins >= R.WINS or losses >= R.LIVES


# --- the shop ---

func _stock() -> void:
	shop.clear()
	var pool := R.HOUSES.keys().filter(func(k: String) -> bool: return R.HOUSES[k].tier <= tier)
	for i in R.SHOP:
		shop.append(_on_offer(pool[rng.randi_range(0, pool.size() - 1)]))
	_repeat()


func _on_offer(kind: String, free := false) -> Dictionary:
	return {"kind": kind, "price": 0 if free else R.PRICE[R.HOUSES[kind].tier]}


func _repeat() -> void:
	if who.has("repeats") and last != "":
		shop[-1] = _on_offer(last)


## What is in a slot: the shop's from 0, and the gifts after them.
func slot(i: int) -> Dictionary:
	return shop[i] if i < shop.size() else gifts[i - shop.size()] if i < shop.size() + gifts.size() else {}


func reroll_cost() -> int:
	return 0 if who.has("free_rolls") and not bought else R.REROLL


func reroll() -> bool:
	if not _may() or copper < reroll_cost():
		return false
	copper -= reroll_cost()
	_stock()
	return true


func tier_cost() -> int:
	return maxi(0, R.TIER_COST[tier + 1] - waited) if R.TIER_COST.has(tier + 1) else -1


func advance() -> bool:
	if not _may() or tier_cost() < 0 or copper < tier_cost():
		return false
	copper -= tier_cost()
	tier += 1
	waited = 0
	return true


## Whether a command counts now.
func _may() -> bool:
	return choice.is_empty() and not over()


# --- houses ---

func free_plots() -> Array:
	return range(R.plots(who)).filter(func(i: int) -> bool: return not houses.has(i))


## Why a slot cannot be bought now: "" when it can, else none, copper or full.
func bar_buy(i: int) -> String:
	var s := slot(i)
	if not _may() or s.is_empty():
		return "none"
	if copper < s.price:
		return "copper"
	return "full" if free_plots().is_empty() and _same(s.kind, 1).size() + 1 < R.merge(who) else ""


## Buys the house in slot `i` and puts it on `plot`, or on the free one that suits it.
func buy(i: int, plot := -1) -> bool:
	if bar_buy(i) != "" or plot >= R.plots(who):
		return false
	var s := slot(i)
	var full := free_plots().is_empty()
	if full:
		plot = _same(s.kind, 1)[0] # it merges with those there
	elif plot < 0 or houses.has(plot):
		plot = suits(s.kind)
	copper -= s.price
	if i < shop.size():
		shop[i] = {}
	else:
		gifts.remove_at(i - shop.size())
	last = s.kind
	bought = true
	_repeat()
	var h := {"kind": s.kind, "makes": s.kind, "level": 1, "paid": s.price}
	if full:
		var same := _same(s.kind, 1).slice(0, R.merge(who) - 1)
		_fuse(same, s.price)
		return true
	houses[plot] = h
	events.append({"type": "place", "plot": plot})
	_merge_all(s.kind, 1)
	return true


## The free plot for a kind: those who fight up close in front, healers and guns behind.
func suits(kind: String) -> int:
	var s := D.stats(kind)
	var want := 0 if s.role == "heal" or s.range >= 7.0 else R.COLS - 1 if s.role in ["melee", "cone"] else R.COLS - 2
	var best := -1
	var least := 99.0
	for i: int in free_plots():
		var far := absf(i / R.ROWS - want) + absf(i % R.ROWS - 1.5) * 0.1
		if far < least:
			least = far
			best = i
	return best


func _same(kind: String, level: int) -> Array:
	var out := houses.keys().filter(func(i: int) -> bool: return houses[i].kind == kind and houses[i].level == level)
	out.sort()
	return out


func _merge_all(kind: String, level: int) -> void:
	var same := _same(kind, level)
	if level < R.LEVELS and same.size() >= R.merge(who):
		_fuse(same.slice(0, R.merge(who)), 0)


## These plots become one house of the next level, where the first of them stood; `paid` is what one more had cost.
func _fuse(same: Array, paid: int) -> void:
	var keep: Dictionary = houses[same[0]]
	for i: int in same:
		paid += houses[i].paid
		houses.erase(i)
	houses[same[0]] = {"kind": keep.kind, "makes": keep.makes, "level": keep.level + 1, "paid": paid}
	events.append({"type": "merge", "plot": same[0]})
	if who.has("rewards"):
		var up := mini(R.TIER_COST.size() + 1, R.HOUSES[keep.kind].tier + 1)
		var pool := R.HOUSES.keys().filter(func(k: String) -> bool: return R.HOUSES[k].tier == up)
		gifts.append(_on_offer(pool[rng.randi_range(0, pool.size() - 1)], true))
	if keep.level == 1 and not R.variants(keep.kind).is_empty():
		choice = {"plot": same[0], "of": R.variants(keep.kind)}
	else:
		_merge_all(keep.kind, keep.level + 1)


## Which variant the merged house sends from now on.
func choose(i: int) -> bool:
	if choice.is_empty() or i < 0 or i >= choice.of.size():
		return false
	var h: Dictionary = houses[choice.plot]
	h.makes = choice.of[i]
	choice = {}
	_merge_all(h.kind, h.level)
	return true


## Puts the house on plot `from` on another, and what stands there in its place.
func move(from: int, to: int) -> bool:
	if not _may() or not houses.has(from) or to < 0 or to >= R.plots(who) or from == to:
		return false
	var h: Dictionary = houses[from]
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
		list.append({"plot": i, "kind": h.kind, "makes": h.makes, "level": h.level})
	return {"v": R.VERSION, "id": "%d-%d" % [run, round], "run": run, "who": who.key, "round": round, "wins": wins, "losses": losses, "tier": tier,
		"hero": who.has("hero") and copper >= who.get("hoard", 0), "houses": list}


## The fight is over: 1 for a win, -1 for a loss, 0 for a draw, against this town. The next round opens.
func settle(result: int, against: Dictionary) -> void:
	met.append(against.get("id", ""))
	history.append(result)
	if result > 0:
		wins += 1
	elif result < 0:
		losses += 1
	if who.has("steals") and not against.get("houses", []).is_empty():
		gifts = [_on_offer(against.houses[rng.randi_range(0, against.houses.size() - 1)].kind, true)]
	if over():
		return
	round += 1
	waited += 1
	_open()


## Whom to fight out of `pool`: a town of these rules and this round, or the nearest round there is, never of this run
## or met before, and of those one of the three whose record is closest to ours.
func pick_foe(pool: Array) -> Dictionary:
	var fit := pool.filter(func(t: Dictionary) -> bool: return fair(t) and int(t.run) != run and not t.id in met)
	if fit.is_empty():
		return {}
	var off := func(t: Dictionary) -> int: return absi(int(t.round) - round) * 100 + absi(int(t.wins) - wins)
	fit.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return off.call(a) < off.call(b) if off.call(a) != off.call(b) else str(a.id) < str(b.id))
	return fit[rng.randi_range(0, mini(3, fit.size()) - 1)]


## Whether a saved town can be fought: of these rules, with kinds, plots and levels that exist.
static func fair(t: Dictionary) -> bool:
	if int(t.get("v", 0)) != R.VERSION or not R.COMMANDERS.has(t.get("who", "")) or not t.has_all(["id", "run", "round", "wins", "houses", "hero"]) or not t.houses is Array:
		return false
	var most := R.plots(R.COMMANDERS[t.who])
	var used := {}
	for h: Variant in t.houses:
		if not h is Dictionary or not h.has_all(["plot", "kind", "makes", "level"]) or not R.HOUSES.has(h.kind) or used.has(int(h.plot)):
			return false
		used[int(h.plot)] = true
		if int(h.plot) < 0 or int(h.plot) >= most or int(h.level) < 1 or int(h.level) > R.LEVELS or not h.makes in [h.kind] + R.variants(h.kind):
			return false
	return true
