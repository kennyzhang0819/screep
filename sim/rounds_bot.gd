extends RefCounted
## A scripted player of a run: it fills the pool of towns while there are few of people, and plays the tests. It buys what
## it has already, then what is best, and some scouts for as long as the tiers rise.

const D := preload("res://sim/squad_defs.gd")
const R := preload("res://sim/rounds_defs.gd")
const Rounds := preload("res://sim/rounds.gd")
const Side := preload("res://sim/clash_side.gd")

const GROWN := 14 # rounds a scripted player gets better for
const PACE := 10.0 # what a round adds to its town in copper, free units too, as it is until then

var rng := RandomNumberGenerator.new()
var _scouts := 0 # it wants while the tiers rise


func _init(game_seed: int) -> void:
	rng.seed = game_seed
	_scouts = rng.randi_range(0, 6)


## Plays one build phase, all but the Ready.
func build(run: Rounds) -> void:
	_buy(run)
	_keep(run)
	arrange(run)


## Moves the houses about, two at a time, as long as more of them come nearer to their columns.
static func arrange(run: Rounds) -> void:
	var n := R.plots(run.who)
	var better := true
	while better:
		better = false
		for i in n:
			for j in range(i + 1, n):
				var a := i if run.houses.has(i) else j
				var b := j if a == i else i
				var was := _order(run)
				if run.houses.has(a) and run.merges(run.houses[a].kind, run.houses[a].level, b, a) or not run.move(a, b):
					continue
				if _order(run) > was + 0.001:
					better = true
				else:
					run.move(b, a)


static func _order(run: Rounds) -> float:
	var sum := 0.0
	for i: int in run.houses:
		var h: Dictionary = run.houses[i]
		sum += -h.level * absi(i / R.ROWS - R.column_of(run.who, h.kind))
	return sum


func _buy(run: Rounds) -> void:
	for step in 60:
		_merge(run)
		var keep: int = run.who.get("hoard", 0) if run.round > 3 else 0
		var best := -1
		var most := 0.0
		for i in run.shop.size() + run.gifts.size():
			if run.slot(i).is_empty() or run.slot(i).price > maxi(0, run.copper - keep):
				continue
			var w := _wants(run, run.slot(i).kind)
			if w > 4.0 and _full(run, run.slot(i).kind):
				_make_room(run, run.slot(i).kind)
			if not _full(run, run.slot(i).kind) and w > most:
				most = w
				best = i
		if most < 3.0 and run.free_plots().size() < R.COLS * R.ROWS / 2 and _feed(run, keep): # better eaten than on one of the last plots
			continue
		if best >= 0 and most > 1.5:
			_place(run, best)
		elif run.copper - keep > run.reroll_cost() + 2 or run.reroll_cost() == 0 and step < 12:
			if not run.reroll():
				return
		elif not _feed(run, keep):
			if best < 0 or most <= 0.5: # else it is copper that would be gone with the round
				return
			_place(run, best)


## Freezes what a new level has offered, if it wants that and had no copper left for it.
func _keep(run: Rounds) -> void:
	for i in range(run.shop.size(), run.shop.size() + run.gifts.size()):
		if not run.frozen(i) and not _full(run, run.slot(i).kind) and _wants(run, run.slot(i).kind) > 1.5:
			run.freeze(i)


## Whether there is no place for one more of a kind.
func _full(run: Rounds, kind: String) -> bool:
	return run.free_plots().is_empty() and run.takers(kind).is_empty()


## Buys what is in slot `i`, onto the furthest merged of its kind if there is one, else where most gain by it, or where it suits.
func _place(run: Rounds, i: int) -> void:
	var kind: String = run.slot(i).kind
	var same := run.takers(kind)
	var to := run.suits(kind)
	for p: int in run.free_plots():
		if run.trained(kind, p).size() > run.trained(kind, to).size():
			to = p
	run.buy(i, same[0] if not same.is_empty() else to)


## With what is left, something for whoever eats: the furthest merged of them gets it.
func _feed(run: Rounds, keep: int) -> bool:
	for i in range(run.shop.size() + run.gifts.size() - 1, -1, -1): # what is free first
		if run.slot(i).is_empty() or run.slot(i).price > maxi(0, run.copper - keep) or i >= run.shop.size() and run.slot(i).price > 0: # what a new level offers is too good for that
			continue
		var at := run.houses.keys().filter(func(p: int) -> bool: return run.eats(p, run.slot(i).kind))
		at.sort_custom(func(a: int, b: int) -> bool: return run._copies(a) > run._copies(b) if run._copies(a) != run._copies(b) else a < b)
		if not at.is_empty():
			return run.buy(i, at[0])
	return false


## Merges whatever can be.
func _merge(run: Rounds) -> void:
	for kind: String in run.who.pool:
		var same := run.takers(kind)
		while same.size() > 1 and run.move(same[1], same[0]):
			same = run.takers(kind)


func _wants(run: Rounds, kind: String) -> float:
	var mine: Array = run.houses.values()
	if not Side.hurts(kind) and not mine.any(func(h: Dictionary) -> bool: return Side.hurts(h.kind)):
		return 0.4 # a town of nobody but scouts and healers is a free win
	if _speeds(run, kind):
		return 9.0 if run.scouts < _scouts else 0.5
	var same := run.begun(kind)
	var heals := mine.filter(func(h: Dictionary) -> bool: return D.stats(h.kind).role == "heal").size()
	if D.stats(kind).role == "heal" and (heals > 0 and same == 0 or mine.size() < 3):
		return 0.5
	return R.tier_of(run.who, kind) * 0.7 + same * 2.5 + rng.randf()


## Whether it is a scout and there still is a tier to come.
func _speeds(run: Rounds, kind: String) -> bool:
	return R.HOUSES[kind].get("scout", false) and run.tier < R.TIERS


## Sells the least of what stands there, if it is less than `kind`.
func _make_room(run: Rounds, kind: String) -> bool:
	var worst := -1
	var least := float(R.tier_of(run.who, kind))
	for i: int in run.houses:
		var h: Dictionary = run.houses[i]
		var worth: float = R.tier_of(run.who, h.kind) * (1.0 + R.lush(h.get("grown", 0))) * (1.0 + R.lush(h.get("honed", 0))) # a grown one is hard to come by again
		if h.level == 1 and h.kind != kind and h.parts < 2 and worth < least:
			least = worth
			worst = i
	return worst >= 0 and run.sell(worst)


## A town of a scripted player who has come to this round, for when the pool has none. By itself it stops getting better after
## some GROWN rounds; from there on its houses gain levels, as many as the copper of the later rounds pays for.
static func town_of(round: int, game_seed: int) -> Dictionary:
	var run := Rounds.new()
	run.start(R.COMMANDERS.keys()[absi(game_seed) % R.COMMANDERS.size()], game_seed)
	var bot = new(game_seed)
	var played := mini(round, GROWN)
	for i in played:
		bot.build(run)
		if i < played - 1:
			run.settle(int(run.who.has("steals") and i % 2 == 1), run.town(), run.likely()) # a thief has won some, against towns like his own
			run.wins = 0
	var t := run.town()
	t.bot = true
	if round > GROWN:
		t.round = round
		t.id = "%d-%d" % [t.run, round]
		_grow(t, int(round * PACE), run.who, bot.rng)
	return t


## Raises houses, the lowest first, until the town has cost `copper` or all are of the highest level.
static func _grow(t: Dictionary, copper: int, who: Dictionary, rng: RandomNumberGenerator) -> void:
	var spent: int = t.houses.reduce(func(sum: int, h: Dictionary) -> int: return sum + _cost(h, who), 0)
	while spent < copper:
		var least: int = t.houses.map(func(h: Dictionary) -> int: return h.level).min()
		if least >= R.LEVELS:
			return
		var low: Array = t.houses.filter(func(h: Dictionary) -> bool: return h.level == least)
		var h: Dictionary = low[rng.randi_range(0, low.size() - 1)]
		var next := _cost({"level": h.level + 1, "parts": 1}, who)
		spent += next - _cost(h, who)
		if spent > copper:
			return
		h.level += 1
		h.parts = 1


static func _cost(h: Dictionary, who: Dictionary) -> int:
	return R.PRICE * R.copies(who, h.level, h.parts)
