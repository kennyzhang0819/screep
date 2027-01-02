extends SceneTree
## Players for tools/lab/banners.py: each goes shopping through a whole run with banners by a taste of his own and writes down his army of every round.
## godot --headless --path . -s tools/lab/banners.gd -- OUT RUNS SEED [swells] [grid: the run with a grid, by its own scripted player]
## Or `-- OUT foes [swells] [strength=X,X,...: one for each]` writes the armies of every round, as strong as data/rounds/banners.json has them or as it says, and as they are with a grid.

const D := preload("res://sim/squad_defs.gd")
const R := preload("res://sim/rounds_defs.gd")
const Banners := preload("res://sim/banners.gd")
const Zombies := preload("res://sim/zombies.gd")
const Bot := preload("res://sim/rounds_bot.gd")
const Side := preload("res://sim/clash_side.gd")
const TURNS := 17
const BY_TIER := [0.0, 1.0, 1.35, 1.8, 2.4, 3.1] # what a group is worth, by its tier

var run: Banners
var taste := {} # kind -> how much better or worse than its tier he thinks it is
var rng := RandomNumberGenerator.new()
var wide := 1.0 # how far apart he puts them


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out := FileAccess.open(args[0], FileAccess.WRITE)
	Banners.swells = "swells" in args
	if args[1] == "foes":
		var said: PackedStringArray = []
		for a: String in args:
			if a.begins_with("strength="):
				said = a.get_slice("=", 1).split(",")
		var of: Array = range(1, 4).map(func(p: int) -> String: return Zombies.lands(p)[0].id)
		for n in range(1, 16):
			for i in Zombies.armies(n, of).size():
				var a := Zombies.army(n, i, of)
				out.store_line(JSON.stringify({"n": n, "i": i, "name": Zombies.armies(n, of)[i].name, "grid": a, "army": Banners.host(n, i, of, said[n - 1].to_float() if not said.is_empty() else Banners.strength_of(n))}))
		quit()
		return
	for k in int(args[1]):
		for hero: String in R.COMMANDERS:
			rng.seed = hash([int(args[2]), k, hero])
			out.store_line(JSON.stringify({"who": hero, "towns": _grid(hero) if "grid" in args else _play(hero)}))
	quit()


func _grid(hero: String) -> Array:
	var z := Zombies.new()
	var bot := Bot.new(rng.randi())
	z.start(hero, rng.randi())
	var towns: Array = []
	for n in TURNS:
		bot.build(z)
		towns.append(z.town())
		z._next_round.call() if z.over() else z.settle(1, z.ahead(), z.likely())
	return towns


func _play(hero: String) -> Array:
	run = Banners.new()
	run.start(hero, rng.randi())
	for kind: String in R.HOUSES:
		taste[kind] = rng.randf_range(0.7, 1.3)
	wide = rng.randf_range(2.0, 8.0)
	var towns: Array = []
	for n in TURNS:
		_build()
		towns.append(run.town())
		run.settle(1 if n < 14 else -1, run.ahead(), run.likely())
	return towns


func _worth(kind: String) -> float:
	return BY_TIER[R.tier_of(run.who, kind)] * taste[kind] * (0.5 if not Side.hurts(kind) else 1.0)


func _has(i: int) -> float:
	var h: Dictionary = run.houses[i]
	return _worth(h.kind) * run._bought_in(h) * (1.0 + R.lush(h.grown))


func _build() -> void:
	for step in 40:
		var best := -1
		var most := 0.0
		var into := -1
		for i in run.shop.size() + run.gifts.size():
			var s := run.slot(i)
			if s.is_empty() or s.price > run.copper:
				continue
			var w := _worth(s.kind)
			var to := -1
			var mates := run.takers(s.kind)
			if not mates.is_empty():
				to = mates[0]
				w *= 1.0 + R.lush(run.houses[to].grown)
			elif run.free_plots().is_empty():
				to = _least()
				w = w - _has(to) - 0.15 if run.copper + run.worth(to) >= s.price else 0.0
			for e: int in run.houses:
				if run.eats(e, s.kind) and _has(e) * run.meal(e, s.kind) / 100.0 > w:
					w = _has(e) * run.meal(e, s.kind) / 100.0
					to = e
			if w > most:
				most = w
				best = i
				into = to
		if best >= 0 and most > 0.25:
			var kind: String = run.slot(best).kind
			if into < 0:
				run.place(best, _spot(kind))
			elif run.merges(kind, 1, into) or run.eats(into, kind):
				run.buy(best, into)
			else:
				run.sell(into)
				run.place(best, _spot(kind))
		elif run.copper >= run.reroll_cost() + (0 if run.reroll_cost() == 0 else R.PRICE - 1) and step < 30:
			run.reroll()
		else:
			return


func _least() -> int:
	return run.houses.keys().reduce(func(a: int, b: int) -> int: return b if _has(b) < _has(a) else a)


## In front, in the middle or behind as its kind asks for, somewhere across the land.
func _spot(kind: String) -> Vector2:
	return Vector2(Banners.COLUMNS[R.column_of({}, kind)] + rng.randf_range(-1.0, 1.0), R.MIDDLE + rng.randf_range(-wide, wide))
