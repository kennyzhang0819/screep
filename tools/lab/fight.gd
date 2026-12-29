extends RefCounted
## One fight of the lab (docs/balance-lab.md): two towns through sim/clash.gd as the game plays them, and what there is
## to know about how it went. It only looks: a fight ends as it would with nobody watching. Of the rules it asks no more than
## that a Clash has two sides with units, and says when it is decided and for whom.

const D := preload("res://sim/squad_defs.gd")
const Clash := preload("res://sim/clash.gd")

const LOOK := 2.0 # seconds from one look to the next


static func play(left: Dictionary, right: Dictionary, game_seed: int) -> Dictionary:
	var c := Clash.new()
	c.open(left, right, game_seed)
	var every := roundi(LOOK * D.TICK_HZ)
	var came: Array = [{}, {}] # id -> full health, of everybody who was ever there
	var looks: Array = []
	var prints := 0 # of the state at every look, to tell whether two versions of the game fight alike
	while not c.decided:
		c.step()
		for i in 2:
			c.sides[i].events.clear()
			for u: Dictionary in c.sides[i].units:
				if not came[i].has(u.id) and not u.has("expires"):
					came[i][u.id] = u.max_hp
		if c.tick % every == 0 and not c.decided:
			looks.append(_look(c, came))
			prints = hash([prints, c.print_of()])
	looks.append(_look(c, came))
	return {"r": c.result, "t": snappedf(c.tick / float(D.TICK_HZ), 0.1), "looks": looks, "came": came.map(func(all: Dictionary) -> int: return all.size()), "left": c.sides.map(_kinds), "mega": c.sides.map(func(s: RefCounted) -> bool: return s.get("beast") != null and s.beast != -1), "print": hash([prints, c.print_of()])}


## Which kinds a side still has, and how many of each.
static func _kinds(s: RefCounted) -> Dictionary:
	var out := {}
	for u: Dictionary in s.units:
		if u.hp > 0.0 and not u.has("expires"):
			out[u.kind] = out.get(u.kind, 0) + 1
	return out


## Both sides as they stand, left first: the share of its health an army has left, of all who came, and how many units. Where the
## game has a word of its own for either (`share`, `stands`), that counts.
static func _look(c: Clash, came: Array) -> Array:
	var out: Array = []
	for i in 2:
		var s: RefCounted = c.sides[i]
		var there: Array = s.units.filter(func(u: Dictionary) -> bool: return not u.has("expires") and u.hp > 0.0)
		var n := there.size()
		if s.has_method("stands"):
			n = maxi(1, n) if s.call("stands") else 0
		var left: float
		if s.has_method("share"):
			left = s.call("share")
		else:
			var all: float = came[i].values().reduce(func(sum: float, hp: float) -> float: return sum + hp, 0.0)
			left = there.reduce(func(sum: float, u: Dictionary) -> float: return sum + u.hp, 0.0) / maxf(all, 1.0)
		out.append_array([snappedf(left, 0.0001), n])
	return out
