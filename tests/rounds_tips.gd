extends RefCounted
## What a tooltip says is what happens: the number in its sentence against the damage dealt, the health paid or healed, at two levels.

const D := preload("res://sim/squad_defs.gd")
const Clash := preload("res://sim/clash.gd")
const Words := preload("res://view/words.gd")
const Texts := preload("res://view/texts.gd")
const More := preload("res://sim/kit_humans_more.gd")
const Humans := preload("res://sim/kit_humans.gd")

const VENOM := ["glaive_fern", "nightthorn", "snaptrap", "maneater"]
const PAYS := {"rover": "passive.twice.pays", "raider": "passive.toss.pays", "thunderer": "ability.pays", "harpooner": "ability.pays"}


static func all(t: Object) -> void:
	for level in [1, 2]:
		_mine(t, level)
		_thorns(t, level)
		_venom(t, level)
		_near(t, level)
		_built(t, level)
		for kind: String in PAYS:
			_pays(t, kind, level)


## The number a player reads for the hole `{path}` in the texts of a kind, with the mark it has there.
static func promised(t: Object, sim: RefCounted, u: Dictionary, path: String) -> float:
	var hole := RegEx.create_from_string("\\{" + path.replace(".", "\\.") + "[!%]?\\}").search(JSON.stringify(Texts.ALL.units[u.kind]))
	t.expect(hole != null, "%s tells %s" % [u.kind, path])
	if hole == null:
		return -1.0
	Words.power = sim.rank_power(u)
	var said := Words.tip(hole.get_string(), u.kind)
	Words.power = 1.0
	return said.to_float()


static func _held(t: Object, what: String, said: float, did: float) -> void:
	t.expect(did > 0.0 and absf(said - did) <= (0.51 if said >= 10.0 else 0.06), "%s: the tip says %s, and it is %s" % [what, said, did])


## A fight of units of this kind against one soft body who does not die, both standing close.
static func _fight(t: Object, kind: String, level: int, foe := "guard") -> Array:
	var c := Clash.new()
	c.open(t.a_town("marshal", [[5, kind, level], [6, "guard"]]), t.a_town("marshal", [[5, foe, 2]]), 3)
	c.sides[0].marching = false
	var u: Dictionary = c.sides[0].units.filter(func(x: Dictionary) -> bool: return x.kind == kind)[0]
	for x: Dictionary in c.sides[1].units:
		x.max_hp = 1e6
		x.hp = 1e6
	var b: Dictionary = c.sides[1].units[0]
	u.pos = Vector2(20, 13)
	b.pos = Vector2(20.8, 13)
	c._watch()
	return [c, u, b]


static func _mine(t: Object, level: int) -> void:
	var f := _fight(t, "minelayer", level, "medic")
	var s: RefCounted = f[0].sides[0]
	s.zones.clear()
	f[2].pos = Vector2(25, 13)
	f[0]._watch()
	s._fill_buckets()
	s._lay_mine(f[1], D.stats("minelayer").passive.mine)
	var z: Dictionary = s.zones[0]
	f[2].pos = z.pos
	f[0]._watch()
	s._fill_buckets()
	s._blow(z)
	_held(t, "a mine, level %d" % level, promised(t, s, f[1], "passive.mine.dmg"), 1e6 - f[2].hp)


static func _thorns(t: Object, level: int) -> void:
	var f := _fight(t, "pangolin", level, "medic")
	var s: RefCounted = f[0].sides[0]
	s._hurt_squad(f[1], 1.0, s.shades[f[2].id])
	_held(t, "thorns, level %d" % level, promised(t, s, f[1], "passive.thorns"), 1e6 - f[2].hp)


static func _venom(t: Object, level: int) -> void:
	for kind: String in VENOM:
		var f := _fight(t, kind, level)
		var s: RefCounted = f[0].sides[0]
		s._envenom(s.shades[f[2].id], f[1], D.stats(kind))
		_held(t, "poison of a %s, level %d" % [kind, level], promised(t, s, f[1], "passive.venom"), f[2].get("venom", 0.0))


## What does get what every attack gets: a bomb thrown, a shock.
static func _near(t: Object, level: int) -> void:
	var f := _fight(t, "prowler", level, "medic")
	var s: RefCounted = f[0].sides[0]
	s._fill_buckets()
	More._jolt(s, f[1], s.ustats(f[1]), D.stats("prowler").passive.jolt)
	_held(t, "a shock, level %d" % level, promised(t, s, f[1], "passive.jolt.dmg"), 1e6 - f[2].hp)
	f = _fight(t, "raider", level)
	s = f[0].sides[0]
	s._fill_buckets()
	Humans._toss(s, f[1], s.ustats(f[1]), D.stats("raider").passive.toss)
	_held(t, "a bomb, level %d" % level, promised(t, s, f[1], "passive.toss.dmg"), s.shots[-1].dmg)


static func _built(t: Object, level: int) -> void:
	for what: Array in [["ambulance", "turret:heal", "repair"], ["barricader", "turret:hp", "barricade"]]:
		var f := _fight(t, what[0], level)
		var c: Clash = f[0]
		var gun := {}
		f[1].hp = f[1].max_hp * 0.5
		while gun.is_empty() and c.tick < 20 * D.TICK_HZ:
			c.step()
			for x: Dictionary in c.sides[0].turrets:
				if x.kind == what[2]:
					gun = x
		t.expect(not gun.is_empty(), "%s sets up a %s" % [what[0], what[2]])
		if gun.is_empty():
			continue
		var did: float = gun.max_hp
		if what[2] == "repair":
			var u: Dictionary = c.sides[0].units[0]
			c.sides[0].units.assign([u])
			u.merge({"pos": gun.pos, "max_hp": 1e5, "hp": 1.0, "fed_by": gun.id}, true)
			var n := 0
			while n < D.TICK_HZ * 2:
				More.simmer(c.sides[0], gun, D.TURRETS.repair)
				c.sides[0].tick += 1
				n += 1
			did = (u.hp - 1.0) / 2.0
		_held(t, "a %s, level %d" % [what[2], level], promised(t, c.sides[0], f[1], what[1]), did)


static func _pays(t: Object, kind: String, level: int) -> void:
	var f := _fight(t, kind, level)
	var c: Clash = f[0]
	c.sides[0].units.assign([f[1]])
	var said := promised(t, c.sides[0], f[1], PAYS[kind])
	f[2].merge({"cd": 1e6}, true)
	for x: Dictionary in c.sides[1].units:
		x.pos = f[1].pos + Vector2(4, 0.3 * c.sides[1].units.find(x)) # a group
	var paid := 0.0
	for i in 25 * D.TICK_HZ:
		c.step()
		for e: Dictionary in c.sides[0].events:
			if e.type == "pay":
				paid = e.n
		c.sides[0].events.clear()
		if paid > 0.0:
			break
	_held(t, "what a %s pays, level %d" % [kind, level], said, paid)
