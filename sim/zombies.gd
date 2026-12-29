extends "res://sim/rounds.gd"
## A run against zombies (docs/zombie-run.md): the shop, the grid and the heroes of rounds, and ten armies one after the other, each of
## which is seen before it is fought. Whoever is not beaten waits where he is, and costs a life. The armies are in data/rounds/zombies.json;
## which of a stage's come is drawn as the run starts, apart from the shop's luck.

const LIVES := 3
const PLACES := ["back", "middle", "front"] # the columns of an army, as plots go

var picks: Array = [] # which of its armies every stage has


func start(commander: String, game_seed: int, pack := "") -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([game_seed, "zombies"])
	picks = R.ZOMBIES.rounds.map(func(some: Array) -> int: return dice.randi_range(0, some.size() - 1))
	super(commander, game_seed, pack)


func lives() -> int:
	return LIVES


## The one of the ten that is next; the last once all are beaten.
func stage() -> int:
	return mini(wins + 1, R.WINS)


func ahead() -> Dictionary:
	return army(stage(), picks[stage() - 1])


## Nobody else is met.
func pick_foe(_pool: Array) -> Dictionary:
	return ahead()


## The armies end with the tenth.
func go_on() -> bool:
	return false


## Not to win is to lose: a draw would bring copper for nothing.
func verdict(result: int) -> int:
	return 1 if result > 0 else -1


## Nobody takes a boss home.
func settle(result: int, against: Dictionary) -> void:
	var loot := against.duplicate()
	loot.houses = against.get("houses", []).filter(func(h: Dictionary) -> bool: return not R.HOUSES[h.kind].get("boss", false))
	super(verdict(result), loot)


## Army `i` of a stage as the town it fights as. A place in the file is "KIND HOW_MANY", or "KIND HOW_MANY LEVEL", or "" for nobody.
static func army(stage: int, i: int) -> Dictionary:
	var its: Dictionary = R.ZOMBIES.rounds[stage - 1][i]
	var houses: Array = []
	for c in PLACES.size():
		var column: Array = its.get(PLACES[c], [])
		for r in column.size():
			var words: PackedStringArray = column[r].split(" ", false)
			if not words.is_empty():
				houses.append({"plot": c * R.ROWS + r, "kind": words[0], "makes": words[0], "level": int(words[2]) if words.size() > 2 else 1, "n": int(words[1])})
	return {"v": R.VERSION, "id": "zombies-%d-%d" % [stage, i], "run": 0, "who": R.ZOMBIES.who.key, "round": stage, "wins": stage - 1, "losses": 0, "tier": R.TIERS, "hero": false, "houses": houses}


## Whom an army has and how many, the most dangerous first: [[kind, how many]].
static func roll_call(town: Dictionary) -> Array:
	var many := {}
	for h: Dictionary in town.houses:
		many[h.kind] = many.get(h.kind, 0) + int(h.n)
	var out: Array = many.keys().map(func(k: String) -> Array: return [k, many[k]])
	var order: Array = R.ZOMBIES.houses.keys()
	out.sort_custom(func(a: Array, b: Array) -> bool: return order.find(a[0]) > order.find(b[0]))
	return out
