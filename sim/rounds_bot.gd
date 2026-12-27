extends RefCounted
## A scripted player of a run: it fills the pool of towns while there are few of people, and plays the tests. It buys what
## it has already, then what goes with its faction, and raises its tier on a schedule of its own.

const D := preload("res://sim/squad_defs.gd")
const R := preload("res://sim/rounds_defs.gd")
const Rounds := preload("res://sim/rounds.gd")

const OFF := 0.3 # what a column off its own is worth to a house, as neighbours are R.KIN

var rng := RandomNumberGenerator.new()
var _tiers: Array = [] # the rounds from which it wants tier 2 and 3
var _keeps := 0.0 # how much it is drawn to its faction


func _init(game_seed: int) -> void:
	rng.seed = game_seed
	_tiers = [rng.randi_range(2, 4), rng.randi_range(5, 8)]
	_keeps = rng.randf_range(0.0, 3.0)


## Plays one build phase, all but the Ready.
func build(run: Rounds) -> void:
	_buy(run)
	arrange(run)


## Moves the houses about, two at a time, as long as more of them are in their column or next to their own.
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
				if run.houses.has(a) and run._mates(run.houses[a].kind, run.houses[a].level, b) or not run.move(a, b):
					continue
				if _order(run) > was + 0.001:
					better = true
				else:
					run.move(b, a)


static func _order(run: Rounds) -> float:
	var sum := 0.0
	for i: int in run.houses:
		var h: Dictionary = run.houses[i]
		sum += h.level * (R.KIN * R.kin(run.houses, i).size() - OFF * absi(i / R.ROWS - R.column_of(run.who, h.kind)))
	return sum


func _buy(run: Rounds) -> void:
	for step in 60:
		_merge(run)
		var keep: int = run.who.get("hoard", 0) if run.round > 3 else 0
		if run.tier_cost() >= 0 and run.round >= _tiers[run.tier - 1] and run.advance():
			continue
		var best := -1
		var most := 0.0
		for i in run.shop.size() + run.gifts.size():
			if run.slot(i).is_empty() or run.slot(i).price > maxi(0, run.copper - keep):
				continue
			var w := _wants(run, run.slot(i).kind)
			if run.bar_buy(i) == "full" and w > 4.0 and _make_room(run, run.slot(i).kind):
				pass
			if run.bar_buy(i) == "" and w > most:
				most = w
				best = i
		if best >= 0 and most > 1.5:
			_place(run, best)
		elif run.copper - keep > run.reroll_cost() + 2 or run.reroll_cost() == 0 and step < 12:
			if not run.reroll():
				return
		else:
			return


## Buys what is in slot `i`, onto one of its kind if they merge, else where it suits.
func _place(run: Rounds, i: int) -> void:
	var kind: String = run.slot(i).kind
	var same := run._same(kind, 1)
	run.buy(i, same[0] if not same.is_empty() and run.merges(kind, 1, same[0]) else run.suits(kind))


## Merges whatever can be.
func _merge(run: Rounds) -> void:
	for level in range(1, R.LEVELS):
		for kind: String in R.HOUSES:
			var same := run._same(kind, level)
			while same.size() >= R.merge(run.who) and run.move(same[1], same[0]):
				same = run._same(kind, level)


func _wants(run: Rounds, kind: String) -> float:
	var mine: Array = run.houses.values()
	var same := mine.filter(func(h: Dictionary) -> bool: return h.kind == kind and h.level == 1).size()
	var kin := mine.filter(func(h: Dictionary) -> bool: return R.pack(h.kind) == R.pack(kind)).size()
	var heals := mine.filter(func(h: Dictionary) -> bool: return D.stats(h.kind).role == "heal").size()
	if D.stats(kind).role == "heal" and (heals > 0 and same == 0 or mine.size() < 3):
		return 0.5
	return R.HOUSES[kind].tier * 1.2 + same * 2.5 + _keeps * kin / maxf(1.0, mine.size()) + rng.randf()


## Sells the least of what stands there, if it is less than `kind`.
func _make_room(run: Rounds, kind: String) -> bool:
	var worst := -1
	var least := float(R.HOUSES[kind].tier)
	for i: int in run.houses:
		var h: Dictionary = run.houses[i]
		if h.level == 1 and h.kind != kind and run._same(h.kind, 1).size() < 2 and R.HOUSES[h.kind].tier < least:
			least = R.HOUSES[h.kind].tier
			worst = i
	return worst >= 0 and run.sell(worst)


## A town of a scripted player who has come to this round, for when the pool has none.
static func town_of(round: int, game_seed: int) -> Dictionary:
	var run := Rounds.new()
	run.start(R.COMMANDERS.keys()[absi(game_seed) % R.COMMANDERS.size()], game_seed)
	var bot = new(game_seed)
	for i in round:
		bot.build(run)
		if i < round - 1:
			run.settle(0, {})
	var t := run.town()
	t.bot = true
	return t
