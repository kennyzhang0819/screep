extends "res://sim/rounds.gd"
## A run against zombies (docs/zombie-run.md): the shop, the grid and the heroes of rounds, and three acts of five armies, each of which is
## seen before it is fought. Whoever is not beaten waits where he is, and costs a life. The acts are in data/rounds/zombies.json: which land
## each has, and which of a stage's armies come, is drawn as the run starts, apart from the shop's luck.

const LIVES := 3
const LONG := 5 # rounds of an act, the last its boss
const PLACES := ["back", "middle", "front"] # the columns of an army, as plots go

static var early := false # for tools and tests: every land with its own enemies, drawn or not

var acts: Array = [] # the ids of those it goes through
var picks: Array = [] # which of its armies every stage has


func start(commander: String, game_seed: int, pack := "") -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([game_seed, "zombies"])
	acts = range(1, how_many() + 1).map(func(place: int) -> String:
		var some := lands(place)
		return some[dice.randi_range(0, some.size() - 1)].id)
	picks = range(1, goal() + 1).map(func(n: int) -> int: return dice.randi_range(0, armies(n, acts).size() - 1))
	super(commander, game_seed, pack)


## The lands a run may draw for an act: all but the parked ones.
static func lands(place: int) -> Array:
	return R.ZOMBIES.acts.filter(func(a: Dictionary) -> bool: return int(a.place) == place and not a.get("parked", false))


## How many acts one after the other make a run.
static func how_many() -> int:
	return R.ZOMBIES.acts.reduce(func(most: int, a: Dictionary) -> int: return maxi(most, int(a.place)), 0)


func goal() -> int:
	return how_many() * LONG


## The act the next army belongs to, as the data has it.
func act() -> Dictionary:
	return act_at(stage(), acts)


## The act a stage is in; without `of`, ids by place, the first there is for it.
static func act_at(n: int, of: Array = []) -> Dictionary:
	var place := (n - 1) / LONG + 1
	return lands(place)[0] if of.is_empty() else R.ZOMBIES.acts.filter(func(a: Dictionary) -> bool: return a.id == of[place - 1])[0]


## Whether the enemies of a land are those of another time, as its own are not drawn yet.
static func waits(a: Dictionary) -> bool:
	return a.has("until") and not early


## Those that may come in a stage. A round that is only the id of another act has the armies of that one.
static func armies(n: int, of: Array = []) -> Array:
	var a := act_at(n, of)
	var key := "until" if waits(a) else "rounds"
	var its: Variant = a[key][(n - 1) % LONG]
	return its if its is Array else R.ZOMBIES.acts.filter(func(x: Dictionary) -> bool: return x.id == its)[0][key][(n - 1) % LONG]


func lives() -> int:
	return LIVES


## The army that is next, counted from the first; the last once all are beaten.
func stage() -> int:
	return mini(wins + 1, goal())


func ahead() -> Dictionary:
	return army(stage(), picks[stage() - 1], acts)


## Nobody else is met.
func pick_foe(_pool: Array) -> Dictionary:
	return ahead()


## The armies end with the last boss.
func go_on() -> bool:
	return false


## Not to win is to lose: a draw would bring copper for nothing.
func verdict(result: int) -> int:
	return 1 if result > 0 else -1


func settle(result: int, against: Dictionary, kept: Array = []) -> void:
	super(verdict(result), against, kept)


## Army `i` of a stage as the town it fights as. A place in the file is "KIND HOW_MANY", or "KIND HOW_MANY LEVEL", or "" for nobody.
static func army(n: int, i: int, of: Array = []) -> Dictionary:
	var its: Dictionary = armies(n, of)[i]
	var houses: Array = []
	for c in PLACES.size():
		var column: Array = its.get(PLACES[c], [])
		for r in column.size():
			var words: PackedStringArray = column[r].split(" ", false)
			if not words.is_empty():
				houses.append({"plot": c * R.ROWS + r, "kind": words[0], "makes": words[0], "level": int(words[2]) if words.size() > 2 else 1, "n": int(words[1])})
	var land := act_at(n, of)
	return {"foes": {} if waits(land) else land.foes, "v": R.VERSION, "id": "zombies-%s-%d-%d" % [land.id, n, i], "run": 0, "who": R.ZOMBIES.who.key, "round": n, "wins": n - 1, "losses": 0, "tier": R.TIERS, "hero": false, "houses": houses}
