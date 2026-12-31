extends RefCounted
## The card about one body, bottom middle: a selected unit of ours, or the zombie or structure looked at.
## Picture, name, health, damage, stats, tags, and a chip for every effect on it, all read live.

const Ui := preload("res://view/ui.gd")
const D := preload("res://sim/squad_defs.gd")
const Words := preload("res://view/words.gd")
const Texts := preload("res://view/texts.gd")
const Sprites := preload("res://view/sprites.gd")
const Horde := preload("res://sim/horde.gd")
const Squad := preload("res://sim/squad.gd")

const HIGH := 144.0 # with one row of chips, which is always kept free so the card stays put
const ROW := 22.0 # one more row of chips
const TEXT_X := 98.0
const SAID := 18 # the size of the words about a unit in its seat
const SQUARE := 42.0 # what the numbers are under, as in StarCraft II: attack, defense, ability
const TRAIT_ICONS := {"rise": "icon_rise", "lays": "icon_lays", "calls": "icon_calls", "aura": "icon_rally", "consume": "icon_stim", "feasts": "icon_feasts", "drags": "icon_drags", "breeds": "icon_breeds", "thorns": "icon_barbs", "stalks": "icon_stalks", "mine": "icon_mine", "jolt": "icon_jolt", "shelter": "icon_shelter", "building": "icon_building", "twice": "icon_blood", "rage": "icon_blood", "tithe": "icon_blood", "stands": "icon_blood", "venom": "icon_venom", "seeds": "icon_bond", "reaps": "icon_venom", "bursts": "icon_venom", "dew": "icon_dew", "gleam": "icon_gleam", "grove": "icon_grove"} # what the square for a trait shows
## The icon of every status, by its name (tools/pixel/status.py draws them). Whatever is not here has a star.
const STATUS := {"Frozen": "frozen", "Stunned": "stunned", "Lifted": "lifted", "Rooted": "rooted", "Slowed": "slowed", "Exposed": "exposed", "Taunted": "taunted", "Afraid": "afraid", "Silenced": "silenced",
	"Temporary": "temporary", "Changing": "changing", "Underground": "underground", "Anchor": "anchored", "Kill Circle": "anchored", "Walker Form": "landed", "Detected": "seen", "Stealth": "invisible",
	"Barrier": "barrier", "Braced": "braced", "Battle Brew": "brew", "Charging": "charging", "Focused": "focused", "Heat": "heat", "Homed in": "homed", "Damage": "damage", "Rate": "rate", "Blood Scent": "scent", "Shrouded": "guarded", "Hatching": "changing", "Brooding": "changing", "Scraps": "scraps", "Sewn Up": "sewn", "Health": "health", "Armor": "armor",
	"Guarded": "guarded", "Recharge": "recharge", "Den": "den", "Fed": "fed", "Healed": "healed", "Web": "web", "Fortified": "fortified", "Growing": "growing", "Winding Up": "winding", "Surging": "surging", "Laying": "laying", "Calling": "calling", "Warm": "warm", "Asleep": "asleep",
	"Shut down": "shut", "Blinded": "blinded", "Corroded": "corroded", "Poisoned": "poisoned", "Tangled": "tangled", "Last Stand": "laststand", "Mirage": "mirage", "Controlled": "controlled", "War Cry": "rate", "Bubble": "barrier", "Burning": "heat", "Cursed": "afraid", "Frost": "frozen"}
const GAP := 16.0 # between two columns of numbers
const SHORT := {"rate": "Rate", "speed": "Speed"} # beside the squares
const TOLD := ["Damage", "Rate", "Health", "Armor"] # what the numbers in brackets say, and who gives it is by them: no status of its own
const CRYSTAL_SAYS := "Lose it and the run ends. Attacks the closest enemy."
const WALL_SAYS := "Blocks enemies."

var v: Node2D # the squad view
var top := 0.0 # the upper edge of the card as last drawn
var seat := Rect2() # where it has an area, the card fills it and draws no panel of its own
var aside := 0.0 # how much of the seat's right end is for the words about the unit, or about the chip pointed at; 0 for tooltips
var chips: Array = [] # what is shown: {rect, name, tip}, for tooltips


## A unit, with a red `edge` when it is the other side's.
func unit(u: Dictionary, edge := Ui.INK) -> void:
	Words.power = v.sim.rank_power(u)
	var said: String = v.says(u.kind) if aside > 0.0 else Words.desc(u.kind)
	if aside > 0.0:
		_draw_short(u, squares_of(u), said, edge)
	Words.power = 1.0
	if aside <= 0.0:
		_draw(u, v._name(u.kind), v.damage_text(u), unit_stats(u), v.unit_tags(u), on_unit(u), said, edge)


## One of theirs.
func bug(b: Dictionary) -> void:
	var s: Dictionary = D.BUGS[b.kind]
	_draw(b, s.name, bug_damage(b.kind), bug_stats(b), bug_tags(b.kind), on_bug(b), Words.fill(s.desc, s), Ui.BAD)


## A structure of ours, named as in the view's `sites`.
func site(id: int) -> void:
	if id == v.CRYSTAL:
		crystal()
	elif id <= v.RELIC:
		artifact(v.sim.artifacts[v.RELIC - id])
	else:
		turret(v._turret(id))


## What its tile in the selection panel shows: {kind, hp, max_hp, name, desc}.
func site_tile(id: int) -> Dictionary:
	var sim: Squad = v.sim
	if id == v.CRYSTAL:
		return {"kind": "hive", "hp": sim.hive_hp, "max_hp": D.HIVE_HP, "name": "Crystal", "desc": CRYSTAL_SAYS}
	if id <= v.RELIC:
		var kind: String = sim.artifacts[v.RELIC - id]
		var a: Dictionary = D.ARTIFACTS[kind]
		return {"kind": "artifact_" + kind, "hp": 1.0, "max_hp": 1.0, "name": a.name, "desc": Words.fill(a.desc, a)}
	var t: Dictionary = v._turret(id)
	return {"kind": t.kind, "hp": t.hp, "max_hp": t.max_hp, "name": turret_name(t),
		"desc": WALL_SAYS if t.kind == "stone" else Words.fill(Words.TURRET[t.kind], {"turret": t.kind})}


static func turret_name(t: Dictionary) -> String:
	match t.kind:
		"stone":
			var grown: bool = t.get("maker", "warden") != "warden"
			return "Thorn Wall" if grown else "Wall"
	return Words.GUNS.get(t.kind, t.kind.capitalize() + " Turret")


func crystal() -> void:
	var sim: Squad = v.sim
	var g: Dictionary = D.HIVE_GUN
	var more: float = sim.perk("cannon")
	var fx: Array = [_fx("Amplifier", "Ranged units within %s tiles: +%s range." % [Words.num(D.AMPLIFY.radius), Words.num(D.AMPLIFY.range)], 1, -1.0, "+%s range" % Words.num(D.AMPLIFY.range))]
	if more > 0.0:
		fx.append(_fx("Damage", "+%s damage (artifact)." % _pct(more), 1, -1.0, "+" + _pct(more)))
	if sim.perk("repair") > 0.0:
		fx.append(_fx("Repairs", "+%d health each round (artifact)." % roundi(sim.perk("repair")), 1, -1.0, "+%d" % roundi(sim.perk("repair"))))
	_draw({"kind": "hive", "hp": sim.hive_hp, "max_hp": D.HIVE_HP}, "Crystal", "%s damage" % Words.num(g.dmg * (1.0 + more)),
		[["Hits", "Ground and air"], ["Rate", Words.num(g.rate) + "/s"], ["Range", "Whole map"], ["Splash", Words.num(g.splash)]],
		["Structure", "Ranged", "Splash"], fx, CRYSTAL_SAYS, Ui.INK)


## A builder's turret, a dropped auto-gun, or a piece of wall.
func turret(t: Dictionary, edge := Ui.INK) -> void:
	if aside > 0.0:
		_structure(t, edge)
		return
	var sim: Squad = v.sim
	var fx: Array = []
	if t.life < 1e5:
		var waits: bool = t.has("max_life") and sim.state != "wave"
		fx.append(_fx("Stands", "Temporary." + (" Timer runs only in battle." if t.has("max_life") else ""), 0, t.life))
		if waits:
			fx[-1].tip += " Not counting yet."
	elif t.kind != "stone":
		fx.append(_fx("Lasting", "Lasts all round.", 1))
	if t.kind == "stone":
		_draw(t, turret_name(t), "No attack", [["Hits", "Nothing"]], ["Structure", "Wall"], fx, WALL_SAYS, Ui.INK)
		return
	var s: Dictionary = D.TURRETS[t.kind]
	if s.has("heal"):
		var cook: Dictionary = sim.find(t.get("owner", -1))
		_draw(t, turret_name(t), "Heals %s/s" % Words.num(s.heal * t.get("power", 1.0)), [["Hits", "Allies"], ["Range", Words.num(s.range)]],
			["Structure", "Healer"] + (["Built by " + v._name(cook.kind)] if cook.has("rank") else []), fx, Words.fill(Words.TURRET[t.kind], {"turret": t.kind}), Ui.INK)
		return
	if s.has("hold"):
		_draw(t, turret_name(t), "No attack", [["Hits", "Nothing"], ["Taunts", "%s tiles" % Words.num(s.range)]], ["Structure", "Wall"], fx, Words.fill(Words.TURRET[t.kind], {"turret": t.kind}), Ui.INK)
		return
	var power: float = sim.turret_power(t)
	var stats: Array = [["Hits", D.reach_name(true, s.get("hits", "") != "ground")]]
	if s.has("rate"):
		stats.append(["Rate", Words.num(s.rate * (1.0 + sim.buffs.rate + t.get("haste", 0.0))) + "/s"])
	stats.append(["Range", "%s-%s" % [Words.num(s.min), Words.num(s.range)] if s.has("min") else Words.num(s.range)])
	if s.has("splash"):
		stats.append(["Splash", Words.num(s.splash)])
	if s.has("reach"):
		stats.append(["Line", Words.num(s.reach)])
	if s.has("slow"):
		stats.append(["Slow", _pct(s.slow)])
	var tags: Array = ["Structure", {"flame": "Cone", "mortar": "Splash", "laser": "Line", "glue": "Slows"}.get(t.kind, "One target")]
	var by: Dictionary = sim.find(t.get("owner", -1))
	if by.has("rank"):
		tags.append("Built by " + v._name(by.kind))
	if t.get("plinth", false):
		fx.append(_fx("Plinth", "%sx damage." % Words.num(D.FEATURES.plinth.power), 1))
	if sim.perk("turret") > 0.0:
		fx.append(_fx("Workshop", "+%s damage (artifact)." % _pct(sim.perk("turret")), 1, -1.0, "+" + _pct(sim.perk("turret"))))
	if t.get("haste", 0.0) > 0.0:
		fx.append(_fx("Rate", "+%s attack speed." % _pct(t.haste), 1, -1.0, "+" + _pct(t.haste)))
	_boost(fx, "Damage", "damage", sim.buffs.dmg, 0.0)
	_boost(fx, "Rate", "attack speed", sim.buffs.rate if s.has("rate") else 0.0, 0.0)
	var hurts: String = "%s damage/s" % Words.num(s.dps * power * (1.0 + t.get("haste", 0.0))) if s.has("dps") else "%s damage" % Words.num(s.dmg * power)
	_draw(t, turret_name(t), hurts, stats, tags, fx, Words.fill(Words.TURRET[t.kind], {"turret": t.kind}), Ui.INK)


## A structure in the box units have, with its numbers as they are now.
func _structure(t: Dictionary, edge: Color) -> void:
	var sim: Squad = v.sim
	var s: Dictionary = D.TURRETS.get(t.kind, {})
	var said: Dictionary = Texts.structure(t.kind)
	var power: float = t.get("power", 1.0)
	var all := {}
	var add := func(key: String, name: String, base: float, now: float, tail := "") -> void: all[key] = {"name": name, "base": base, "now": now, "tail": tail}
	var hit: Array = []
	if s.has("heal"):
		add.call("dmg", "Heals", s.heal * power, s.heal * power, "/s")
	elif s.has("dps"):
		add.call("dmg", "Damage", s.dps * power * D.ALLY_POWER, s.dps * sim.turret_power(t) * (1.0 + t.get("haste", 0.0)), "/s")
	elif s.has("dmg"):
		add.call("dmg", "Damage", s.dmg * power * D.ALLY_POWER, s.dmg * sim.turret_power(t))
		add.call("rate", "Attack speed", s.rate, s.rate * (1.0 + sim.buffs.rate + t.get("haste", 0.0)), "/s")
	if all.has("dmg"):
		add.call("range", "Range", s.range, s.range)
		for key: String in ["dmg", "rate", "range"]:
			if all.has(key):
				hit.append("%s: %s" % [all[key].name, said_of(all[key])])
		if not s.has("heal"):
			hit.append("Hits: " + ("ground" if s.get("hits", "") == "ground" else "ground and air"))
		if s.has("splash"):
			hit.append("Splash: %s tiles" % Words.num(s.splash))
	add.call("hp", "Health", t.max_hp, t.max_hp)
	var squares: Array = []
	if not hit.is_empty():
		squares.append({"icon": "icon_mend" if s.has("heal") else "icon_attack", "name": "Healing" if s.has("heal") else "Attack", "tip": "\n".join(hit)})
	squares.append({"icon": "icon_shield", "name": "Defense", "tip": "Health: " + said_of(all.hp)})
	if said.has("tip"):
		squares.append({"icon": "icon_building", "name": "Ability", "tip": Words.fill(said.tip, {"turret": t.kind})})
	var tags: Array = ["Structure"]
	if t.life < 1e5:
		tags.append("%d s left" % ceili(t.life))
	var k: float = clampf(t.hp / t.max_hp, 0.0, 1.0)
	var left := [[ceili(t.hp - 0.01), ceili(t.max_hp - 0.01), Ui.BAD if edge == Ui.BAD or k <= 0.25 else v.AMBER if k <= 0.5 else v.SELECT]]
	_draw_short(t, squares, said.get("says", ""), edge, {"name": turret_name(t), "left": left, "numbers": all, "tags": tags})


## A mine on the ground, which has no health.
func mine(z: Dictionary) -> void:
	var said: Dictionary = Texts.structure("mine")
	var all := {"dmg": {"name": "Damage", "base": z.dmg, "now": z.dmg, "tail": ""}}
	var hit := "Damage: %s\nHits: ground\nSplash: %s tiles" % [said_of(all.dmg), Words.num(z.radius)]
	_draw_short(z, [{"icon": "icon_attack", "name": "Attack", "tip": hit}], said.says, Ui.INK, {"name": "Mine", "icon": TRAIT_ICONS.mine, "left": [], "numbers": all, "tags": ["Structure"]})


## Where the zombies come from: how many waves, and a chip for each kind this round sends.
func spawner() -> void:
	var sim: Squad = v.sim
	var waves: int = sim.waves_in(sim.round)
	var fx: Array = [_fx(D.BUGS.basic.name, Words.fill(D.BUGS.basic.desc, D.BUGS.basic), 0)]
	var kinds: Dictionary = D.HORDE[clampi(sim.round, 1, D.HORDE.size()) - 1]
	for kind: String in kinds:
		var n: Array = kinds[kind]
		fx.append(_fx(D.BUGS[kind].name, "%d to %d in a wave.\n%s" % [n[0], n[1], Words.fill(D.BUGS[kind].desc, D.BUGS[kind])], 0))
	_draw({"kind": "wound"}, "Zombie Spawner", "Invulnerable. This round:", [["Waves", str(waves)], ["A wave", str(D.WAVE_SIZE)], ["Still inside", str(sim._queue.size())], ["On the map", str(sim.bugs.size())]],
		["Structure"], fx, "Enemies spawn here.", Ui.BAD)


func artifact(id: String) -> void:
	var a: Dictionary = D.ARTIFACTS[id]
	_draw({"kind": "artifact_" + id}, a.name, Words.fill(a.desc, a), [], ["Structure", "Artifact"], [], "Lasts the whole run.", Ui.INK)


## A body without `hp` cannot be hurt: it has a sentence where the others have a bar and their damage.
func _draw(b: Dictionary, name: String, hurts: String, stats: Array, tags: Array, fx: Array, desc: String, edge: Color) -> void:
	var ui: Node2D = v.ui
	var screen: Rect2 = v.screen
	var tags_w := -4.0
	for t: String in tags:
		tags_w += Ui.text_w(t, Ui.TINY) + 16
	var stats_w := -14.0
	for st: Array in stats:
		stats_w += Ui.text_w(st[0], Ui.TINY) + 6 + Ui.text_w(st[1], Ui.TINY) + 14
	var inner := maxf(maxf(v.PANEL_W - TEXT_X - 14, stats_w), maxf(tags_w, maxf(Ui.text_w(name), Ui.text_w(hurts) if b.has("hp") else Ui.prose_w(hurts))))
	var seated := seat.has_area()
	if seated:
		inner = seat.size.x - TEXT_X - 14 - aside
	var rows := 1
	var x := 0.0
	var places: Array = []
	for c: Dictionary in fx:
		var w := Ui.text_w(c.text, Ui.TINY) + 12
		if x > 0.0 and x + w > inner:
			rows += 1
			x = tags_w + 8 if seated else 0.0
		# A seated card cannot grow: its second row goes on after the tags, over the first, and that is all.
		if seated and (rows > 2 or rows == 2 and x + w > inner):
			break
		places.append(Rect2(x, (rows - 1) * ROW * (-1.0 if seated else 1.0), w, 18))
		x += w + 4
	var size := Vector2(TEXT_X + inner + 14, HIGH + (rows - 1) * ROW)
	var box := seat if seated else Rect2(Vector2(v.centred(size.x), screen.end.y - 20 - size.y), size)
	top = box.position.y
	if not seated:
		Ui.panel(ui, box)
	v._hits.append([box, "panel"])
	var pic := Rect2(box.position + Vector2(10, 12), Vector2(76, 76))
	Ui.slot(ui, pic, edge)
	v._icon(ui, b.kind, pic.get_center(), 56)
	var at := box.position + Vector2(TEXT_X, 0)
	Ui.text(ui, at + Vector2(0, 20), name, Ui.BODY, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	if b.has("hp"):
		var k: float = clampf(b.hp / b.max_hp, 0.0, 1.0)
		var wide := inner
		var shield: float = b.get("max_bark", 0.0)
		if shield > 0.0:
			# The shield has the right end of the row, as long as its share of the two, within reason.
			var part := roundf(inner * clampf(shield / (shield + b.max_hp), 0.3, 0.5))
			wide = inner - part - 12.0
			_gauge(at + Vector2(wide + 12.0, 0), part, b.bark, shield, v.BARK)
		var hue: Color = Ui.BAD if edge == Ui.BAD or k <= 0.25 else v.AMBER if k <= 0.5 else v.SELECT
		_gauge(at, wide, b.hp, b.max_hp, hue)
		Ui.text(ui, at + Vector2(0, 59), hurts, Ui.BODY, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	else:
		Ui.prose(ui, at + Vector2(0, 48), hurts, Ui.TEXT)
	x = 0.0
	for st: Array in stats:
		Ui.text(ui, at + Vector2(x, 78), st[0], Ui.TINY, Ui.FAINT, HORIZONTAL_ALIGNMENT_LEFT)
		x += Ui.text_w(st[0], Ui.TINY) + 6
		Ui.text(ui, at + Vector2(x, 78), st[1], Ui.TINY, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
		x += Ui.text_w(st[1], Ui.TINY) + 14
	x = 0.0
	for t: String in tags:
		var r := Rect2(at + Vector2(x, 89), Vector2(Ui.text_w(t, Ui.TINY) + 12, 18))
		Ui.slot(ui, r)
		Ui.text(ui, r.get_center(), t, Ui.TINY, Ui.MUTED)
		x += r.size.x + 4
	chips.clear()
	var over := {}
	for i in places.size():
		var c: Dictionary = fx[i]
		var r := Rect2(at + places[i].position + Vector2(0, 111), places[i].size)
		var col: Color = [Ui.BAD, Ui.FAINT, Ui.GOOD][int(c.good) + 1]
		Ui.slot(ui, r, col, Ui.EMPTY.lerp(col, 0.25))
		Ui.text(ui, r.get_center(), c.text, Ui.TINY, Ui.TEXT)
		chips.append({"rect": r, "name": c.name, "tip": c.tip})
		if v._hot(r):
			over = chips[-1]
	if aside > 0.0:
		_say(Rect2(box.end.x - aside + 12, box.position.y + 12, aside - 26, box.size.y - 20), over.get("tip", desc), over.get("name", ""))
	elif not over.is_empty():
		v._draw_tip(Rect2(over.rect.position.x, top, over.rect.size.x, 0), over.name, over.tip)
	elif v._hot(box):
		v._draw_tip(box, name, desc)


## A unit in its seat as StarCraft II shows one: what it has left under its picture, squares that tell the rest
## when pointed at, and what it is for.
## `built` has what a structure shows in place of what is asked of a unit: {name, left, numbers, tags}.
func _draw_short(u: Dictionary, squares: Array, desc: String, edge: Color, built := {}) -> void:
	var ui: Node2D = v.ui
	var name: String = built.get("name", "") if not built.is_empty() else v._name(u.kind)
	var hue: Color = v.name_color(u.kind) if built.is_empty() else Ui.TEXT
	top = seat.position.y
	v._hits.append([seat, "panel"])
	var pic := Rect2(seat.position + Vector2(10, 8), Vector2(76, 72))
	Ui.slot(ui, pic, Ui.INK, (hue if built.is_empty() else Ui.MUTED).darkened(0.72))
	if built.has("icon"):
		v._pixel_icon(ui, Sprites.pixel(built.icon), pic.get_center(), 48.0)
	else:
		v.hud.face(ui, u.kind, pic.grow(-Ui.P))
	var left: Array = left_of(u, edge) if built.is_empty() else built.left
	var said := left.map(func(l: Array) -> String: return "%d/%d" % [l[0], l[1]])
	if Ui.low: # what it has at most is among the numbers
		said = range(left.size()).map(func(i: int) -> String: return said[i] if Ui.text_w(said[i]) <= TEXT_X - 14.0 else str(left[i][0]))
	var big: float = Ui.TINY if said.any(func(t: String) -> bool: return Ui.text_w(t) > TEXT_X - 14.0) else Ui.BODY
	for i in left.size():
		Ui.text(ui, Vector2(pic.get_center().x, pic.end.y + 13 + i * 17), said[i], big, left[i][2])
	var at := seat.position + Vector2(TEXT_X, 0)
	var room := seat.size.x - TEXT_X - 14 - aside
	Ui.text(ui, at + Vector2(0, 20), name, Ui.BODY, hue, HORIZONTAL_ALIGNMENT_LEFT)
	var many: int = v.many(u) if built.is_empty() else 0
	if many > 0:
		Ui.text(ui, at + Vector2(Ui.text_w(name) + 12.0, 20), "×%d" % many, Ui.BODY, Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT)
	var asked: Array = []
	for i in squares.size():
		var r := Rect2(at + Vector2(i * (SQUARE + 6.0), 36), Vector2(SQUARE, SQUARE))
		Ui.slot(ui, r, Ui.ACCENT if v._hot(r) else Ui.INK)
		v._pixel_icon(ui, Sprites.pixel(squares[i].icon), r.get_center(), 28.0)
		if v._hot(r):
			asked = [r, squares[i].name, squares[i].tip]
	var x := squares.size() * (SQUARE + 6.0) + 6.0
	# On a phone the numbers have the room under the squares, as they are bigger: the tags are beside the squares then, and the statuses beside the name.
	var tag := Ui.BODY if Ui.low else Ui.TINY
	var tags := Rect2(at + Vector2(x, 36), Vector2(room - x, SQUARE)) if Ui.low else Rect2(at + Vector2(0, 87), Vector2(INF, 18))
	_draw_numbers(Rect2(at + Vector2(0, 84), Vector2(room, 57)) if Ui.low else Rect2(at + Vector2(x, 36), Vector2(room - x, SQUARE)), numbers(u) if built.is_empty() else built.numbers)
	var to := tags.position
	for t: String in v.unit_tags(u) if built.is_empty() else built.tags:
		var r := Rect2(to, Vector2(Ui.text_w(t, tag) + 12, 20 if Ui.low else 18))
		if r.end.x > tags.end.x and to.x > tags.position.x:
			to = Vector2(tags.position.x, to.y + 22)
			r.position = to
		if r.end.x > tags.end.x or r.end.y > tags.end.y:
			continue
		Ui.slot(ui, r)
		Ui.text(ui, r.get_center(), t, tag, Ui.MUTED)
		to.x += r.size.x + 4
	chips.clear()
	x = Ui.text_w(name) + 12.0 + (Ui.text_w("×%d" % many) + 12.0 if many > 0 else 0.0) if Ui.low else 0.0
	for c: Dictionary in statuses(u) if built.is_empty() else []:
		var r := Rect2(at + Vector2(x, 5 if Ui.low else 109), Vector2(28, 28))
		if x + r.size.x > room:
			break
		var col: Color = [Ui.BAD, Ui.FAINT, Ui.GOOD][int(c.good) + 1]
		Ui.slot(ui, r, col, Ui.EMPTY.lerp(col, 0.18))
		v._pixel_icon(ui, Sprites.pixel("status_" + icon_of(c)), r.get_center(), 20.0)
		chips.append({"rect": r, "name": c.name, "tip": c.tip})
		if v._hot(r):
			asked = [r, c.name, c.tip + (("\n%.1f s left" % c.left) if c.left > 0.0 else "")]
		x += r.size.x + 4
	_say(Rect2(seat.end.x - aside + 12, seat.position.y + 12, aside - 26, seat.size.y - 20), desc, "", SAID)
	if not asked.is_empty():
		v._draw_tip(Rect2(asked[0].position.x, top, asked[0].size.x, 0), asked[1], asked[2])


## Every status of a unit, what is bad for it first: what the enemy has laid on it, and its own. Its energy is none.
func statuses(u: Dictionary) -> Array:
	var out: Array = []
	if "m" in v and v.m != null:
		var b: Dictionary = v.m.rival.shades.get(u.id, {})
		if not b.is_empty():
			out = on_bug(b, v.m.rival)
	out.append_array(on_unit(u).filter(func(c: Dictionary) -> bool: return c.name != "Energy" and not c.name in TOLD))
	var bad := out.filter(func(c: Dictionary) -> bool: return c.good < 0)
	return bad + out.filter(func(c: Dictionary) -> bool: return c.good >= 0)


static func icon_of(c: Dictionary) -> String:
	if c.name == "Rooted" and c.good > 0: # a Gardener's, who holds his ground
		return "steady"
	return STATUS.get("Web" if c.name.begins_with("Web of") else c.name, "other")


## What a unit has left of its health, its shield and its energy: [now, at most, colour], without what it has none of.
func left_of(u: Dictionary, edge := Ui.INK) -> Array:
	var k: float = clampf(u.hp / u.max_hp, 0.0, 1.0)
	var out: Array = [[ceili(u.hp - 0.01), ceili(u.max_hp - 0.01), Ui.BAD if edge == Ui.BAD or k <= 0.25 else v.AMBER if k <= 0.5 else v.SELECT]]
	if u.max_bark > 0.0:
		out.append([ceili(u.bark - 0.01), ceili(u.max_bark - 0.01), v.BARK])
	if _cost(u) > 0.0 or v.sim.ustats(u).get("passive", {}).has("consume"):
		out.append([floori(u.energy), roundi(D.ENERGY.max), v.ENERGY])
	return out


## The least energy one of its abilities takes, 0 for none.
func _cost(u: Dictionary) -> float:
	var s: Dictionary = v.sim.ustats(u)
	var least := INF
	for a: Dictionary in D.spells(s):
		if a.get("energy", 0.0) > 0.0:
			least = minf(least, a.energy)
	return maxf(least if least < INF else 0.0, s.get("passive", {}).get("revive", {}).get("energy", 0.0))


## The words, as many lines as there is room for.
func _say(r: Rect2, text: String, title: String, size := Ui.PROSE) -> void:
	v.ui.draw_rect(Ui.snapped_rect(Rect2(r.position.x - 12, r.position.y, Ui.P, r.size.y)), Ui.LINE)
	var y := r.position.y + 10
	if title != "":
		Ui.text(v.ui, Vector2(r.position.x, y), title, Ui.BODY, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
		y += 20
	for part: String in text.split("\n", false):
		for l: String in Ui.lines_of(part, r.size.x, size):
			if y > r.end.y:
				return
			Ui.prose(v.ui, Vector2(r.position.x, y + 4), l, Ui.TEXT, size)
			y += size + 3


## A bar with its numbers at the end, on the row under the name.
func _gauge(at: Vector2, wide: float, has: float, most: float, hue: Color) -> void:
	var said := "%d/%d" % [ceili(has - 0.01), ceili(most - 0.01)]
	Ui.text(v.ui, at + Vector2(wide, 40), said, Ui.TINY, Ui.MUTED, HORIZONTAL_ALIGNMENT_RIGHT)
	Ui.bar(v.ui, Rect2(at + Vector2(0, 36), Vector2(wide - Ui.text_w(said, Ui.TINY) - 10, 4 * Ui.P)), clampf(has / most, 0.0, 1.0), hue)


# --- stats and tags ---

## The squares of a unit's card, each with its numbers as they stand now.
func squares_of(u: Dictionary) -> Array:
	var sim: Squad = v.sim
	var s: Dictionary = sim.ustats(u)
	var p: Dictionary = s.get("passive", {})
	var now := numbers(u)
	var full := D.stats(u.kind)
	var out: Array = []
	if D.armed(s) or s.role == "heal" or p.has("drones"):
		var hit: Array = ["%s: %s" % [now.dmg.name, said_of(now.dmg)]]
		for weight: String in s.get("bonus", {}):
			var more: float = D.edge(s, weight) - 1.0
			hit.append("vs %s: +%s" % [Words.WEIGHTS[weight], said_of({"base": now.dmg.base * more, "now": now.dmg.now * more})])
		for key: String in ["rate", "range"]:
			if now.has(key):
				hit.append("%s: %s" % [now[key].name, said_of(now[key])])
		if s.role != "heal":
			hit.append("Hits: " + D.hits(s))
		if full.get("fire", false):
			hit.append("Ignites oil")
		var wide: float = maxf(s.get("splash", 0.0), s.get("cleave", 0.0))
		if wide > 0.0:
			hit.append("Splash: %s tiles" % Words.num(wide))
		if s.has("bounce"):
			hit.append("Bounces to %s more enemies at %s damage each" % [Words.num(s.bounce), _pct(D.BOUNCE.keep)])
		_add_givers(hit, u, ["dmg", "rate"])
		out.append({"icon": "icon_mend" if s.role == "heal" else "icon_attack", "name": "Healing" if s.role == "heal" else "Attack", "tip": "\n".join(hit)})
	var holds: Array = []
	for key: String in ["hp", "bark", "armor", "speed"]:
		if now.has(key):
			holds.append("%s: %s" % [now[key].name, said_of(now[key])])
	if p.get("regen", 0.0) > 0.0:
		holds.append("Regenerates: %s health/s" % Words.num(p.regen))
	_add_givers(holds, u, ["hp", "armor", "speed"])
	out.append({"icon": "icon_shield", "name": "Defense", "tip": "\n".join(holds)})
	out.append_array(v.more_squares(u))
	var tips: Dictionary = Texts.of(sim.get("who") if sim.get("who") is Dictionary else {}, u.kind).get("tips", {})
	if full.has("abilities"):
		if tips.has("Trait"):
			var marks: Array = full.get("passive", {}).keys().filter(func(t: String) -> bool: return TRAIT_ICONS.has(t))
			out.append({"icon": TRAIT_ICONS[marks[0]] if not marks.is_empty() else "icon_nova", "name": "Trait", "tip": Words.tip(tips.Trait, u.kind)})
		for a: Dictionary in D.spells(full):
			out.append({"icon": Words.ability_icon(a), "name": Words.ability_name(a.name, u.kind), "tip": Words.ability(a, u.kind) + ("\nRegenerates %s energy/s" % Words.num(_gain(u)) if a.has("energy") else "")})
		return out
	if tips.has("Ability"):
		var icon: String = "icon_" + full.get("ability", full.get("mode", {})).get("name", "")
		if Sprites.pixel(icon) == null:
			var marks: Array = TRAIT_ICONS.keys().filter(func(t: String) -> bool: return full.get("passive", {}).has(t))
			icon = TRAIT_ICONS[marks[0]] if not marks.is_empty() else "icon_nova"
		out.append({"icon": icon, "name": "Ability", "tip": Words.tip(tips.Ability, u.kind) + ("\nCosts %d energy, regenerates %s/s" % [roundi(_cost(u)), Words.num(_gain(u))] if _cost(u) > 0.0 else "")})
	return out


## The numbers of a unit, each {name, base: as it was bought, at its level, now: with all that has been added or taken, tail}.
func numbers(u: Dictionary) -> Dictionary:
	var sim: Squad = v.sim
	var s: Dictionary = sim.ustats(u)
	var p: Dictionary = s.get("passive", {})
	var power := sim.rank_power(u)
	var out := {}
	var add := func(key: String, name: String, base: float, now: float, tail := "") -> void: out[key] = {"name": name, "base": base, "now": now, "tail": tail}
	var drones: Dictionary = p.get("drones", {})
	if not drones.is_empty():
		add.call("dmg", "Damage", drones.dmg * power * D.ALLY_POWER, drones.dmg * power * (1.0 + sim.buffs.dmg + u.aura_dmg) * D.ALLY_POWER, " ×%d drones" % int(drones.n))
		add.call("rate", "Attack speed", drones.rate, drones.rate * (1.0 + sim.buffs.rate + u.aura_rate), "/s")
		add.call("range", "Range", drones.reach, drones.reach)
	elif D.armed(s) or s.role == "heal":
		var steady: bool = s.role in ["cone", "beam"] # who burns steadily burns hotter instead of faster
		var shots := maxi(int(s.get("multi", 1)), maxi(int(p.get("salvo", 1)), 2 if s.get("double", false) else 1))
		add.call("dmg", "Heals" if s.role == "heal" else "Damage", s.dmg * power * D.ALLY_POWER, sim.unit_stat(u, "dmg") * ((1.0 + u.aura_rate) * (1.0 + u.heat) if steady else 1.0),
			"/s" if steady or s.role == "heal" else " ×%d" % shots if shots > 1 else "")
		if not steady and s.role != "heal":
			add.call("rate", "Attack speed", s.rate, sim.unit_stat(u, "rate"), "/s")
		add.call("range", "Range", s.range, sim.reach(u, s))
	add.call("hp", "Health", sim.evened(s.hp * power), u.max_hp)
	if u.max_bark > 0.0:
		add.call("bark", "Shield", sim.evened(s.get("bark", 0.0) * power), u.max_bark)
	add.call("armor", "Armor", p.get("armor", 0.0), p.get("armor", 0.0) + u.aura_armor + sim.boon(u, "armor") - sim.frail(u))
	var speed: float = 0.0 if sim.rooted_by_mode(u) else s.speed
	add.call("speed", "Move speed", speed, speed * sim.haste(u))
	return out


## What it was and what has come to it or gone, as [what is said, the bracket, whether it is better], the last two empty and 0 if it is the same.
static func parts_of(n: Dictionary) -> Array:
	var near_to := func(x: float) -> float: return roundf(x) if absf(n.base) >= 10.0 else snappedf(x, 0.1)
	var base: float = near_to.call(n.base)
	var more: float = near_to.call(n.now) - base if not is_equal_approx(n.now, n.base) else 0.0 # or a half would be rounded two ways
	return [Words.num(base), "" if absf(more) < 0.05 else "(%s%s)" % ["+" if more > 0.0 else "-", Words.num(absf(more))], int(signf(more)) if absf(more) >= 0.05 else 0]


## The same in a sentence.
static func said_of(n: Dictionary) -> String:
	var got := parts_of(n)
	return got[0] + (" " + Ui.marked(got[1], got[2] > 0) if got[2] != 0 else "") + n.get("tail", "")


## What it fights with, and what it holds out with. Where there is too little room, only whatever has changed and comes first; on a phone
## health goes, which is under the picture.
func _draw_numbers(r: Rect2, all: Dictionary) -> void:
	var here := func(keys: Array) -> Array: return keys.filter(func(k: String) -> bool: return all.has(k))
	var columns: Array = [here.call(["dmg", "rate", "range"]), here.call(["hp", "armor", "speed"])].filter(func(keys: Array) -> bool: return not keys.is_empty())
	var big_as := Ui.BODY if Ui.low else Ui.TINY
	var wide := columns.map(func(keys: Array) -> float: return _wide_of(keys, all, big_as))
	var fits := func() -> bool: return wide.reduce(func(sum: float, w: float) -> float: return sum + w + GAP, -GAP) <= r.size.x
	if Ui.low and not fits.call():
		columns[-1].erase("hp")
		wide[-1] = _wide_of(columns[-1], all, big_as)
	if not fits.call():
		var order: Array = here.call(["dmg", "armor", "speed", "rate", "hp", "range"])
		var other := order.filter(func(k: String) -> bool: return parts_of(all[k])[2] != 0)
		columns = [(other + order.filter(func(k: String) -> bool: return not k in other)).slice(0, 3)]
		wide = [_wide_of(columns[0], all, big_as)]
		if wide[0] > r.size.x:
			return # the squares tell it too
	var x := r.position.x
	for i in columns.size():
		var first := _label_w(columns[i], all, big_as)
		for k in columns[i].size():
			var n: Dictionary = all[columns[i][k]]
			var got := parts_of(n)
			var at := Vector2(x, r.position.y + (10.0 + k * 19.0 if Ui.low else 5.0 + k * 16.0))
			var tail: String = n.tail.trim_suffix(" drones")
			Ui.text(v.ui, at, SHORT.get(columns[i][k], n.name), big_as, Ui.MUTED if Ui.low else Ui.FAINT, HORIZONTAL_ALIGNMENT_LEFT)
			Ui.text(v.ui, at + Vector2(first, 0), got[0] + tail, big_as, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
			if got[2] != 0:
				Ui.text(v.ui, at + Vector2(first + Ui.text_w(got[0] + tail, big_as) + 6.0, 0), got[1], big_as, Ui.UP if got[2] > 0 else Ui.DOWN, HORIZONTAL_ALIGNMENT_LEFT)
		x += wide[i] + GAP


func _label_w(keys: Array, all: Dictionary, big_as: float) -> float:
	return keys.reduce(func(most: float, k: String) -> float: return maxf(most, Ui.text_w(SHORT.get(k, all[k].name), big_as) + 6.0), 0.0)


func _wide_of(keys: Array, all: Dictionary, big_as: float) -> float:
	return _label_w(keys, all, big_as) + keys.reduce(func(most: float, k: String) -> float:
		var got := parts_of(all[k])
		return maxf(most, Ui.text_w(got[0] + all[k].tail.trim_suffix(" drones"), big_as) + (6.0 + Ui.text_w(got[1], big_as) if got[2] != 0 else 0.0)), 0.0)


## Who gives what stands in brackets, unless it is a status that says so itself.
func _add_givers(lines: Array, u: Dictionary, keys: Array) -> void:
	var now := numbers(u)
	keys = keys.filter(func(k: String) -> bool: return now.has(k) and parts_of(now[k])[2] != 0)
	var out: Array = []
	for key: String in keys:
		var has: float = u.get("aura_" + key, 0.0) if key != "rate" else u.aura_rate - v.scented(u)
		if has > 0.0:
			for w: Dictionary in v.sim.units:
				var p: Dictionary = v.sim.ustats(w).get("passive", {})
				if is_equal_approx(maxf(p.get("aura", {}).get(key, 0.0), p.get("den", {}).get(key, 0.0)), has) and not v._name(w.kind) in out:
					out.append(v._name(w.kind))
	for who: String in v.givers(u, keys):
		if not who in out:
			out.append(who)
	if not out.is_empty():
		lines.append("From: " + ", ".join(out))


## [label, value] pairs as they stand now, buffs, ground and mode counted.
func unit_stats(u: Dictionary) -> Array:
	var sim: Squad = v.sim
	var s: Dictionary = sim.ustats(u)
	var out: Array = [["Hits", D.hits(s)]]
	var drones: Dictionary = s.get("passive", {}).get("drones", {})
	if not drones.is_empty():
		out.append(["Rate", Words.num(drones.rate * (1.0 + sim.buffs.rate + u.aura_rate)) + "/s"])
		out.append(["Range", Words.num(drones.reach)])
	elif D.armed(s) or s.role == "heal":
		if not s.role in ["cone", "beam", "heal"]:
			out.append(["Rate", Words.num(sim.unit_stat(u, "rate")) + "/s"])
		out.append(["Range", Words.num(sim.reach(u, s))])
	out.append(["Speed", Words.num(0.0 if sim.rooted_by_mode(u) else s.speed * sim.haste(u))])
	var armor: float = s.get("passive", {}).get("armor", 0.0) + u.aura_armor
	if armor > 0.0:
		out.append(["Armor", Words.num(armor)])
	return out


func bug_stats(b: Dictionary) -> Array:
	var s: Dictionary = D.BUGS[b.kind]
	var far := Words.num(s.reach)
	var held: bool = b.stun > 0.0 or b.get("lift", 0.0) > 0.0 or b.get("pin", 0.0) > 0.0
	var out: Array = [["Hits", Horde.hits(s)], ["Rate", Words.num(s.rate) + "/s"], ["Range", far], ["Speed", Words.num(0.0 if held else v.sim.bug_speed(b))]]
	if s.has("armor"):
		out.append(["Armor", Words.num(s.armor)])
	return out


static func bug_damage(kind: String) -> String:
	var s: Dictionary = D.BUGS[kind]
	if s.has("burst"):
		return "%s damage, once" % Words.num(s.burst.dmg)
	var said := "%s damage" % Words.num(s.dmg)
	for weight: String in s.get("bonus", {}):
		said += ", +%s vs %s" % [Words.num(s.bonus[weight]), Words.WEIGHTS[weight]]
	return said


static func bug_tags(kind: String) -> Array:
	var s: Dictionary = D.BUGS[kind]
	var out: Array = [Words.WEIGHTS[s.weight].capitalize(), "Flying" if s.get("air", false) else "Ground", "Ranged" if s.reach > 1.0 else "Melee"]
	if s.has("trick"):
		out.append(s.trick)
	return out


# --- effects ---

## An effect: its name, how strong it is if that says anything, the seconds left if it ends by itself,
## and what it does. `good` is 1 for a boon, -1 for a bane and 0 for neither.
static func _fx(name: String, tip: String, good: int, left := -1.0, strong := "") -> Dictionary:
	var text := name + (" " + strong if strong != "" else "") + (" %.1fs" % left if left > 0.0 else "")
	return {"name": name, "text": text, "tip": tip, "good": good, "left": left, "strong": strong}


static func _pct(k: float) -> String:
	return "%d%%" % roundi(k * 100.0)


## The longest a zone of `kind` that covers `b` has left; `at_least` leaves out weaker slows.
func _field(sim: Squad, b: Dictionary, kind: String, at_least := 0.0) -> float:
	var most := 0.0
	for z: Dictionary in sim.zones:
		if z.kind == kind and z.get("slow", 0.0) >= at_least and z.pos.distance_to(b.pos) <= z.radius + D.BUGS[b.kind].r:
			most = maxf(most, z.t)
	return most


## Energy a unit gains a second.
func _gain(u: Dictionary) -> float:
	return D.ENERGY.regen / (1.0 - v.sim.perk("cooldown")) * (1.0 + u.aura_charge)


## Everything working on a zombie, or on the stand-in that `sim` has for a unit of the other side.
func on_bug(b: Dictionary, sim: Squad = v.sim) -> Array:
	var s: Dictionary = D.BUGS[b.kind]
	var out: Array = []
	var cold: float = b.get("stasis", 0.0)
	if cold > 0.0:
		out.append(_fx("Frozen", "Cannot move or attack.", -1, cold))
	if b.stun > maxf(cold, 0.0) + 0.05:
		out.append(_fx("Stunned", "Cannot move or attack.", -1, b.stun))
	if b.get("lift", 0.0) > 0.0:
		var left := -1.0
		for u: Dictionary in sim.units:
			if u.get("holding", -1) == b.id:
				var net: float = u.get("drain", 0.0) - _gain(u)
				left = minf(u.hold_t, u.energy / net) if net > 0.0 else float(u.hold_t)
		out.append(_fx("Lifted", "Cannot move or attack. Immune to melee.", -1, left))
	if b.get("doze", 0.0) > 0.0:
		out.append(_fx("Asleep", "Cannot move, attack or cast. Damage wakes it.", -1, b.doze))
	if b.get("jam", 0.0) > 0.0:
		out.append(_fx("Shut down", "Cannot move, attack or cast.", -1, b.jam))
	if b.get("blind", 0.0) > 0.0 and not s.get("air", false):
		out.append(_fx("Blinded", "%s range." % Words.num(b.blind_to), -1))
	if b.get("rend_t", 0.0) > 0.0:
		out.append(_fx("Corroded", "-%s armor." % Words.num(b.rend), -1, b.rend_t, "-" + Words.num(b.rend)))
	if b.get("pin", 0.0) > 0.0:
		out.append(_fx("Rooted", "Cannot move.", -1, maxf(b.pin, _field(sim, b, "fungus"))))
	if b.get("hush", -1) >= sim.tick:
		out.append(_fx("Silenced", "Cannot attack.", -1))
	if b.slow_t > 0.0:
		var left: float = maxf(b.slow_t, maxf(_field(sim, b, "timewarp", b.slow), _field(sim, b, "storm", b.slow)))
		out.append(_fx("Slowed", "-%s move speed." % _pct(b.slow), -1, left, _pct(b.slow)))
	if sim.feature_at(b.pos) == "tar" and not s.get("air", false):
		out.append(_fx("Tar", "-%s move speed." % _pct(D.FEATURES.tar.slow), -1, -1.0, _pct(D.FEATURES.tar.slow)))
	if sim.perk("slow") > 0.0:
		out.append(_fx("Bogged", "-%s move speed (artifact)." % _pct(sim.perk("slow")), -1, -1.0, _pct(sim.perk("slow"))))
	if b.get("expose_t", 0.0) > 0.0:
		# Sight renews its mark all the time, so it has no end to count down to.
		out.append(_fx("Exposed", "+%s damage taken." % _pct(b.expose), -1, b.expose_t if b.expose_t > 0.2 else -1.0, "+" + _pct(b.expose)))
	if b.taunt_t > 0.0:
		var by: Dictionary = sim._unit(b.taunt)
		if not by.is_empty() and (not by.air or Horde.hits_air(s)):
			out.append(_fx("Taunted", "Must attack the %s." % v._name(by.kind), -1, b.taunt_t))
	if b.get("mad", 0) > sim.tick:
		out.append(_fx("Maddened", "Attacks other enemies at %sx damage." % Words.num(b.mad_more), -1, (b.mad - sim.tick) * Squad.DT))
	if b.get("fear", 0.0) > 0.0:
		out.append(_fx("Afraid", "Runs away.", -1, b.fear))
	if b.get("lunge", 0.0) > 0.0:
		out.append(_fx("Charging", "%sx move speed." % Words.num(D.LUNGE.speed), 1, b.lunge))
	if b.get("fused", false):
		out.append(_fx("Bomb", "Explodes soon or on death. Damage taken adds to the explosion.", -1))
	if b.get("risen", false):
		out.append(_fx("Risen", "Cannot be revived again.", 0))
	return out


## Everything working on one of ours, and what it has stored up.
func on_unit(u: Dictionary) -> Array:
	var sim: Squad = v.sim
	var s: Dictionary = sim.ustats(u)
	var p: Dictionary = s.get("passive", {})
	var a: Dictionary = s.get("ability", {})
	var out: Array = []
	if u.has("expires") and not u.has("sham"):
		out.append(_fx("Temporary", "Temporary.", 0, u.expires))
	var cost := _cost(u)
	if cost > 0.0 or p.has("consume"):
		out.append(_fx("Energy", "Ability cost: %d%s. +%s/s." % [roundi(cost), " or more" if D.spells(s).size() > 1 else "", Words.num(_gain(u))], 0, -1.0, "%d/%d" % [floori(u.energy), roundi(D.ENERGY.max)]))
	var md: Dictionary = D.stats(u.kind).get("mode", {})
	if u.shift > 0.0:
		out.append(_fx("Changing", "Cannot move or attack.", 0, u.shift))
	elif u.moded:
		var said: String = v.ABILITY_KEYS.get(md.name, String(md.name).capitalize())
		out.append(_fx(said, "Cannot move." if sim.rooted_by_mode(u) else "Mode active.", 0))
	if u.ward_t > 0.0 and u.ward > 0.0:
		out.append(_fx("Barrier", "Absorbs %d damage." % ceili(u.ward), 1, u.ward_t, str(ceili(u.ward))))
	if u.brace > 0.0:
		out.append(_fx("Braced", "-%s damage taken." % _pct(a.get("cut", 0.0)), 1, u.brace, _pct(a.get("cut", 0.0))))
	if u.veil > 0.0 or p.get("hidden", false):
		var stealth := Words.fill("Stealth units take {game:stealth%} less damage from attacks when undetected.", s)
		if not sim.undetected(u):
			out.append(_fx("Detected", "Stealth has no effect.", -1, u.get("seen", 0.0) if u.get("seen", 0.0) > 1.0 else -1.0))
		elif u.get("cloaked", false):
			var net: float = D.spell(s, "cloak").get("drain", 0.0) + D.ENERGY.regen - _gain(u)
			out.append(_fx("Stealth", stealth + " Lasts while it has energy.", 1, u.energy / net if net > 0.0 else -1.0))
		else:
			out.append(_fx("Stealth", stealth, 1))
	var brew := D.spell(s, "stim")
	if u.stim > 0.0 and not brew.is_empty():
		out.append(_fx("Battle Brew", "+%s attack speed, +%s move speed." % [_pct(brew.rate), _pct(brew.speed)], 1, u.stim, "+" + _pct(brew.rate)))
	if u.dash > 0.0 and p.has("charge"):
		out.append(_fx("Charging", "%sx move speed." % Words.num(p.charge.speed), 1, u.dash))
	if u.get("aligned", 0.0) > 0.0:
		out.append(_fx("Focused", "+%s damage vs armored." % _pct(D.spell(s, "align").get("more", 0.0)), 1, u.aligned, "+" + _pct(D.spell(s, "align").get("more", 0.0))))
	if u.firing and u.heat > 0.0:
		out.append(_fx("Heat", "+%s damage on the same target. Max +%s." % [_pct(u.heat), _pct(p.get("ramp", {}).get("max", 0.0))], 1, -1.0, "+" + _pct(u.heat)))
	if u.lock > 0.0 and p.has("lock") and not sim.find(u.locked).is_empty():
		out.append(_fx("Homed in", "+%s damage to this target." % _pct(u.lock), 1, -1.0, "+" + _pct(u.lock)))
	_boost(out, "Damage", "damage", sim.buffs.dmg, u.aura_dmg)
	_boost(out, "Rate", "attack speed", sim.buffs.rate, u.aura_rate - v.scented(u))
	if sim.buffs.hp > 0.0:
		_boost(out, "Health", "health", sim.buffs.hp, 0.0)
	if u.aura_armor > 0.0:
		out.append(_fx("Armor", "+%s armor from an ally." % Words.num(u.aura_armor), 1, -1.0, "+" + Words.num(u.aura_armor)))
	if u.aura_cut > 0.0:
		out.append(_fx("Guarded", "-%s damage taken." % _pct(u.aura_cut), 1, -1.0, "-" + _pct(u.aura_cut)))
	if u.aura_charge > 0.0:
		out.append(_fx("Recharge", "+%s cooldown and energy recovery." % _pct(u.aura_charge), 1, -1.0, "+" + _pct(u.aura_charge)))
	if s.role in ["ranged", "lob"] and D.armed(s) and sim.feature_at(u.pos) == "high":
		out.append(_fx("High ground", "+%s range." % Words.num(D.FEATURES.high.range), 1, -1.0, "+" + Words.num(D.FEATURES.high.range)))
	if u.aura_speed > 0.0:
		out.append(_fx("Den", "+%s move speed%s." % [_pct(u.aura_speed), ", +%s health/s" % _pct(u.aura_heal) if u.aura_heal > 0.0 else ""], 1, -1.0, "+" + _pct(u.aura_speed)))
	if sim.fed(u) > 0.0:
		out.append(_fx("Fed", "+%s shield/s, even in combat." % _pct(sim.fed(u)), 1, -1.0, "+" + _pct(sim.fed(u))))
	if sim.amplified(u):
		out.append(_fx("Amplified", "+%s range." % Words.num(D.AMPLIFY.range), 1, -1.0, "+" + Words.num(D.AMPLIFY.range)))
	if u.room >= 0 and u.room < sim.rooms.size() and sim.rooms[u.room].shrines.any(func(at: Vector2) -> bool: return u.pos.distance_to(at) <= D.FEATURES.shrine.radius):
		out.append(_fx("Shrine", "+%s health/s." % _pct(D.FEATURES.shrine.heal), 1))
	for x: RefCounted in v.kits.extras:
		out.append_array(x.on_card(u))
	out.append_array(v.marks_of(u, _fx))
	if u.heal_tick >= sim.tick - 1:
		out.append(_fx("Healed", "Being healed.", 1))
	return out


## One chip for a stat raised for the whole squad (bundles, artifacts), by an ally's aura, or both.
static func _boost(out: Array, name: String, what: String, squad: float, aura: float) -> void:
	if squad + aura <= 0.0:
		return
	var parts: Array = []
	if squad > 0.0:
		parts.append("+%s %s (bundles, artifacts)." % [_pct(squad), what])
	if aura > 0.0:
		parts.append("+%s %s (aura)." % [_pct(aura), what])
	out.append(_fx(name, "\n".join(parts), 1, -1.0, "+" + _pct(squad + aura)))
