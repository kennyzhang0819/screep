extends RefCounted
## A player of the lab (docs/balance-lab.md): plays the build phases of a run through the real shop (sim/rounds.gd) by a plan, which is
## plain data, so that a search can change it. It knows no kind and no commander by name. A plan:
##   who     the commander
##   pack    the pack he plays, if it is not the one of his entry
##   worth   base kind -> what a copper of it is worth to him, 1 where nothing is said
##   path    base kind -> which of its variants he picks, by number
##   scouts  how many scouts he buys, before anything else, while the tiers still rise
##   rolls   rerolls a round, at most
##   bar     what a copper of an offer must be worth to be bought while he can still reroll
##   wait    the same while rerolls cost nothing, if he is pickier then
##   pair    how much more an offer is worth for each part of the same that is on its way to the next level: below 0 he keeps clear of merging
##   swap    how much he minds what a house is worth that has to go for a new one, on a full yard: 0 when nothing is said
##   kin     how much more for a yard all of its faction
##   saves   from this round on he keeps what his commander wants to see saved
##   order   how much he minds a house out of its column
##   column  base kind -> its column, else by how it fights
##   later   [{from, worth}], if he thinks otherwise from some rounds on

const D := preload("res://sim/squad_defs.gd")
const R := preload("res://sim/rounds_defs.gd")
const Rounds := preload("res://sim/rounds.gd")

const STEPS := 120 # commands in one build phase, at most
const FAR := 7.0 # tiles of range from which a unit stands at the back
const CLOSE := 2.5 # and up to which in front


## Plays `job.rounds` (rising) build phases and gives the town at each, with where the copper went. `job.foes` are the towns or armies
## beaten on the way, one for each round and {} for a fight that was not won, for commanders who take something from them.
static func play(job: Dictionary) -> Dictionary:
	var plan: Dictionary = job.plan
	var run := Rounds.new()
	_start(run, plan, int(job.seed))
	var out: Array = []
	var spent := {"rolls": 0, "rerolls": 0, "sold": 0}
	var foes: Array = job.get("foes", [])
	var rounds: Array = job.rounds.map(func(n: float) -> int: return int(n))
	for n in range(1, rounds.max() + 1):
		for change: Dictionary in job.plan.get("later", []):
			if int(change.from) == n:
				plan = plan.merged({"worth": change.worth}, true)
		_build(run, plan, spent)
		_keep(run, plan)
		if n in rounds:
			arrange(run, plan)
			var t := run.ready()
			if t.is_empty() or not Rounds.fair(t):
				return {"error": "a player of the lab ended round %d with no town" % n}
			out.append({"round": n, "town": t, "left": run.copper, "spent": spent.duplicate(), "paid": run.houses.values().reduce(func(sum: int, h: Dictionary) -> int: return sum + h.paid, 0)})
		var foe: Dictionary = foes[(n - 1) % foes.size()] if not foes.is_empty() else {}
		if run.has_method("likely"):
			run.call("settle", int(not foe.is_empty()), foe, run.call("likely", int(job.get("fate", 0))))
		else:
			run.settle(int(not foe.is_empty()), foe)
		run.wins = 0 # or the run would end
	return {"towns": out}


## By name, as a version of the game in which every commander has one pack takes no other.
static func _start(run: Rounds, of: Dictionary, game_seed: int) -> void:
	run.callv("start", [of.who, game_seed] + ([of.pack] if of.get("pack", "") != "" else []))


static func _build(run: Rounds, plan: Dictionary, spent: Dictionary) -> void:
	var rolled := 0
	for step in STEPS:
		if _picks(run, plan):
			continue
		var purse: int = run.copper - (int(run.who.get("hoard", 0)) if run.round >= int(plan.saves) else 0)
		var best := -1
		var most := 0.0
		var meal := -1 # the plot of who is to eat it
		for i in run.shop.size() + run.gifts.size():
			var s := run.slot(i)
			if s.is_empty() or s.price > maxi(0, purse):
				continue
			var w: float = (_wants(run, plan, s.kind) + _teaches(run, plan, s.kind)) * (float(price(s.kind)) / s.price if s.price > 0 else 3.0)
			var goes := _worst(run, plan, s.kind) if run.free_plots().is_empty() and run.takers(s.kind).is_empty() else -1
			if goes >= 0:
				w -= float(plan.get("swap", 0.0)) * _held(run, plan, goes)
			if w > most and (run.bar_buy(i) == "" and (not run.free_plots().is_empty() or not run.takers(s.kind).is_empty()) or goes >= 0):
				most = w
				best = i
				meal = -1
			var eater := _eater(run, plan, s.kind)
			if eater >= 0:
				w = _held(run, plan, eater) * float(run.meal(eater, s.kind)) / (100.0 + run.houses[eater].grown) * (float(price(s.kind)) / s.price if s.price > 0 else 3.0)
				if w > most:
					most = w
					best = i
					meal = eater
		var can_roll: bool = (rolled < int(plan.rolls) or best < 0) and run.reroll_cost() + R.HOUSES.keys().map(price).min() <= purse or run.reroll_cost() == 0 and rolled < 15
		if best >= 0 and (most >= float(plan.get("wait", plan.bar) if run.reroll_cost() == 0 else plan.bar) or not can_roll and most > 0.0):
			if meal >= 0:
				run.buy(best, meal)
				continue
			if run.free_plots().is_empty() and run.takers(run.slot(best).kind).is_empty():
				var plot := _worst(run, plan, run.slot(best).kind)
				spent.sold += run.houses[plot].paid - run.worth(plot)
				run.sell(plot)
			_put(run, plan, best)
		elif can_roll:
			spent.rolls += run.reroll_cost()
			spent.rerolls += 1
			rolled += 1
			run.reroll()
		else:
			return


## Freezes what a new level has offered, if he would buy it, had he the copper left.
static func _keep(run: Rounds, plan: Dictionary) -> void:
	for i in range(run.shop.size(), run.shop.size() + run.gifts.size()):
		var kind: String = run.slot(i).kind
		var room: bool = not run.free_plots().is_empty() or not run.takers(kind).is_empty() or _worst(run, plan, kind) >= 0
		if not run.frozen(i) and room and _wants(run, plan, kind) + _teaches(run, plan, kind) >= float(plan.bar):
			run.freeze(i)


## What a house costs, in a version of the game where that goes by tier and in one where all cost the same.
static func price(kind: String) -> int:
	var all: Variant = (R as GDScript).get_script_constant_map().PRICE
	return int(all[R.HOUSES[kind].tier]) if all is Dictionary else int(all)


## Buys what is in slot `i`: onto the furthest merged of its kind, else where it suits.
static func _put(run: Rounds, plan: Dictionary, i: int) -> void:
	var kind: String = run.slot(i).kind
	var same := run.takers(kind)
	if run.buy(i, same[0] if not same.is_empty() else _school(run, plan, kind) if R.entry(run.who, kind).has("trains") else run.suits(kind)):
		_merge(run)


## Merges whatever can be, as nothing does by itself.
static func _merge(run: Rounds) -> void:
	for kind: String in R.HOUSES:
		var same := run.takers(kind)
		while same.size() > 1 and run.move(same[1], same[0]):
			same = run.takers(kind)


## Tells a merged house which variant it becomes, in a version of the game that asks.
static func _picks(run: Rounds, plan: Dictionary) -> bool:
	var choice: Variant = run.get("choice")
	if not choice is Dictionary or choice.is_empty():
		return false
	return run.call("choose", clampi(int(plan.path.get(run.houses[choice.plot].kind, 0)), 0, choice.of.size() - 1))


## What a copper of a kind is worth to him now.
static func _wants(run: Rounds, plan: Dictionary, kind: String) -> float:
	if _scouts(run, kind) and run.scouts < int(plan.scouts):
		return 99.0
	var same := run.begun(kind)
	var kin := 0
	for h: Dictionary in run.houses.values():
		kin += int(R.pack(h.kind) == R.pack(kind))
	return float(plan.worth.get(kind, 1.0)) * maxf(0.05, 1.0 + float(plan.pair) * same) * (1.0 + float(plan.kin) * kin / maxf(1.0, run.houses.size()))


## Whether buying a kind brings the next tier nearer.
static func _scouts(run: Rounds, kind: String) -> bool:
	return R.HOUSES[kind].get("scout", false) and run.tier < R.TIERS


## How many of a kind he can have by taking it: all that are free, as what was stolen is, or one.
static func _heap(run: Rounds, kind: String) -> int:
	return maxi(1, run.gifts.filter(func(g: Dictionary) -> bool: return g.kind == kind and g.price == 0).size())


## The house a full yard does best without, if it is worth less than what one gets of `kind`: its plot, or -1.
static func _worst(run: Rounds, plan: Dictionary, kind: String) -> int:
	var worst := -1
	var least: float = float(plan.worth.get(kind, 1.0)) * price(kind) * _heap(run, kind)
	for i: int in run.houses:
		var h: Dictionary = run.houses[i]
		var w: float = float(plan.worth.get(h.kind, 1.0)) * price(h.kind) * R.copies(run.who, h.level, int(h.get("parts", 1))) * _grown(h) * 1.15
		if w < least:
			least = w
			worst = i
	return worst


## The plot of who gains most by eating a kind, -1 for nobody.
static func _eater(run: Rounds, plan: Dictionary, kind: String) -> int:
	var best := -1
	var most := 0.0
	for i: int in run.houses:
		if run.eats(i, kind):
			var w: float = _held(run, plan, i) * float(run.meal(i, kind)) / (100.0 + run.houses[i].grown)
			if w > most:
				most = w
				best = i
	return best


## What those beside plot `i` gain if a kind that trains is placed there.
static func _lesson(run: Rounds, plan: Dictionary, _kind: String, i: int) -> float:
	var sum := 0.0
	for j: int in R.beside(i):
		var by := int(run.call("rises", j)) if run.has_method("rises") else 0
		if by > 0:
			sum += _held(run, plan, j) * float(by) / (100.0 + run.houses[j].grown)
	return sum


## The free plot where it teaches most: the last of them if it is nowhere better.
static func _school(run: Rounds, plan: Dictionary, kind: String) -> int:
	var best := -1
	var most := -1.0
	for i: int in run.free_plots():
		var w := _lesson(run, plan, kind, i)
		if w >= most:
			most = w
			best = i
	return best


static func _teaches(run: Rounds, plan: Dictionary, kind: String) -> float:
	if not R.entry(run.who, kind).has("trains"):
		return 0.0
	var same := run.takers(kind)
	var at: int = same[0] if not same.is_empty() else _school(run, plan, kind)
	return _lesson(run, plan, kind, at) if at >= 0 else 0.0


## What the house on a plot is worth to him, in copies of one that is worth 1.
static func _held(run: Rounds, plan: Dictionary, i: int) -> float:
	var h: Dictionary = run.houses[i]
	return float(plan.worth.get(h.kind, 1.0)) * R.copies(run.who, h.level, int(h.get("parts", 1))) * _grown(h)


## How much more a house is worth for what it has gained for good.
static func _grown(h: Dictionary) -> float:
	var defs: GDScript = R
	return sqrt((1.0 + float(defs.call("lush", int(h.get("grown", 0))))) * (1.0 + float(defs.call("lush", int(h.get("honed", 0)))))) if defs.has_method("lush") else 1.0


## A town with its houses put where such a player would have them.
static func settle(town: Dictionary, plan: Dictionary) -> Dictionary:
	var run := Rounds.new()
	_start(run, town, 1)
	for h: Dictionary in town.houses:
		run.houses[int(h.plot)] = {"kind": h.kind, "makes": h.makes, "level": int(h.level), "parts": int(h.get("parts", 1)), "paid": 0, "grown": int(h.get("grown", 0)), "honed": int(h.get("honed", 0))}
	arrange(run, plan)
	return town.merged({"houses": run.town().houses}, true)


## The column a kind stands best in: who fights up close in front, long guns at the back, healers before them.
static func column(kind: String) -> int:
	var defs: GDScript = R
	if defs.has_method("column_of"):
		return defs.call("column_of", {}, kind)
	var s := D.stats(kind)
	return 1 if s.role == "heal" else 0 if s.range >= FAR else R.COLS - 1 if s.role in ["melee", "cone"] or s.range <= CLOSE else R.COLS - 2


## Moves the houses about, two at a time, as long as it gets better: neighbours of a faction together, everybody in his column, and
## whole lines for a commander who asks for them.
static func arrange(run: Rounds, plan: Dictionary) -> void:
	var n := R.plots(run.who)
	var worth := PackedFloat32Array()
	var want := PackedInt32Array()
	var pack := PackedInt32Array() # -1 where nothing stands
	worth.resize(n)
	want.resize(n)
	pack.resize(n)
	pack.fill(-1)
	for i: int in run.houses:
		var h: Dictionary = run.houses[i]
		worth[i] = float(plan.worth.get(h.kind, 1.0)) * price(h.kind) * R.copies(run.who, h.level, int(h.get("parts", 1)))
		want[i] = int(plan.column.get(h.kind, column(h.makes)))
		pack[i] = D.PACK_IDS.find(R.pack(h.makes))
	var by: Array = range(n).map(func(i: int) -> Array: return _beside(i).filter(func(j: int) -> bool: return j < n))
	var line := float(run.who.line) if run.who.has("line") else 0.0
	var minds := float(plan.order) * 0.1
	for turn in 6:
		var better := false
		for i in n:
			for j in range(i + 1, n):
				if pack[i] < 0 and pack[j] < 0 or _alike(run, i, j):
					continue
				var was := _around(i, j, worth, want, pack, by, minds) + _lines(n, worth, pack, line)
				_swap(i, j, worth, want, pack)
				if _around(i, j, worth, want, pack, by, minds) + _lines(n, worth, pack, line) > was + 0.0001:
					run.move(i, j) if run.houses.has(i) else run.move(j, i)
					better = true
				else:
					_swap(i, j, worth, want, pack)
		if not better:
			return


## Whether one put on the other would merge with it.
static func _alike(run: Rounds, i: int, j: int) -> bool:
	return run.houses.has(i) and run.houses.has(j) and run.merges(run.houses[i].kind, run.houses[i].level, j, i)


static func _swap(i: int, j: int, worth: PackedFloat32Array, want: PackedInt32Array, pack: PackedInt32Array) -> void:
	var w := worth[i]
	worth[i] = worth[j]
	worth[j] = w
	var c := want[i]
	want[i] = want[j]
	want[j] = c
	var p := pack[i]
	pack[i] = pack[j]
	pack[j] = p


## What changes when plots `i` and `j` change places: how both and those beside them stand.
static func _around(i: int, j: int, worth: PackedFloat32Array, want: PackedInt32Array, pack: PackedInt32Array, by: Array, minds: float) -> float:
	var sum := 0.0
	var seen: Array = [i, j]
	for k: int in by[i] + by[j]:
		if not k in seen:
			seen.append(k)
	for k: int in seen:
		if pack[k] < 0:
			continue
		var kin := 0
		for b: int in by[k]:
			kin += int(pack[b] == pack[k])
		sum += worth[k] * (_kin_worth() * kin - minds * absi(k / R.ROWS - want[k]))
	return sum


## What a neighbour of its faction adds, in a version of the game where it adds anything.
static func _kin_worth() -> float:
	return float((R as GDScript).get_script_constant_map().get("KIN", 0.0))


static func _beside(i: int) -> Array:
	return [i - 1, i + 1, i - R.ROWS, i + R.ROWS].filter(func(j: int) -> bool: return j >= 0 and j < R.ROWS * R.COLS and (j / R.ROWS == i / R.ROWS or j % R.ROWS == i % R.ROWS))


static func _lines(n: int, worth: PackedFloat32Array, pack: PackedInt32Array, line: float) -> float:
	if line == 0.0:
		return 0.0
	var sum := 0.0
	var cols := n / R.ROWS
	var row_full: Array = range(R.ROWS).map(func(r: int) -> bool: return cols == R.COLS and range(cols).all(func(c: int) -> bool: return pack[c * R.ROWS + r] >= 0))
	var col_full: Array = range(cols).map(func(c: int) -> bool: return range(R.ROWS).all(func(r: int) -> bool: return pack[c * R.ROWS + r] >= 0))
	for k in n:
		if pack[k] >= 0:
			sum += worth[k] * line * (int(row_full[k % R.ROWS]) + int(col_full[k / R.ROWS]))
	return sum
