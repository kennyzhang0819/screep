extends RefCounted
## The card about one body, bottom middle: a selected unit of ours or the zombie being looked at.
## Picture, name, health, damage, stats, tags, and a chip for every effect on it, all read live.

const Ui := preload("res://view/ui.gd")
const D := preload("res://sim/squad_defs.gd")
const Words := preload("res://view/words.gd")
const Horde := preload("res://sim/horde.gd")
const Squad := preload("res://sim/squad.gd")

const HIGH := 138.0 # with one row of chips, which is always kept free so the card stays put
const ROW := 22.0 # one more row of chips
const WIDE := 300.0 # the least room for text
const TEXT_X := 98.0

var v: Node2D # the squad view
var top := 0.0 # the upper edge of the card as last drawn
var chips: Array = [] # what is shown: {rect, name, tip}, for tooltips


## One of ours.
func unit(u: Dictionary) -> void:
	_draw(u, v._name(u.kind), v.damage_text(u), unit_stats(u), v.unit_tags(u), on_unit(u), Words.desc(u.kind), Ui.INK)


## One of theirs.
func bug(b: Dictionary) -> void:
	var s: Dictionary = D.BUGS[b.kind]
	_draw(b, s.name, bug_damage(b.kind), bug_stats(b), bug_tags(b.kind), on_bug(b), Words.fill(s.desc, s), Ui.BAD)


func _draw(b: Dictionary, name: String, hurts: String, stats: Array, tags: Array, fx: Array, desc: String, edge: Color) -> void:
	var ui: Node2D = v.ui
	var screen: Rect2 = v.screen
	var tags_w := -4.0
	for t: String in tags:
		tags_w += Ui.text_w(t, Ui.TINY) + 16
	var stats_w := -14.0
	for st: Array in stats:
		stats_w += Ui.text_w(st[0], Ui.TINY) + 6 + Ui.text_w(st[1], Ui.TINY) + 14
	var inner := maxf(maxf(WIDE, stats_w), maxf(tags_w, maxf(Ui.text_w(name), Ui.text_w(hurts))))
	var rows := 1
	var x := 0.0
	var places: Array = []
	for c: Dictionary in fx:
		var w := Ui.text_w(c.text, Ui.TINY) + 12
		if x > 0.0 and x + w > inner:
			rows += 1
			x = 0.0
		places.append(Rect2(x, (rows - 1) * ROW, w, 18))
		x += w + 4
	var size := Vector2(TEXT_X + inner + 14, HIGH + (rows - 1) * ROW)
	var box := Rect2(Vector2(v.centred(size.x), screen.end.y - 20 - size.y), size)
	top = box.position.y
	Ui.panel(ui, box)
	v._hits.append([box, "panel"])
	var pic := Rect2(box.position + Vector2(10, 12), Vector2(76, 76))
	Ui.slot(ui, pic, edge)
	v._icon(ui, b.kind, pic.get_center(), 56)
	var at := box.position + Vector2(TEXT_X, 0)
	Ui.text(ui, at + Vector2(0, 20), name, Ui.BODY, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	var k: float = clampf(b.hp / b.max_hp, 0.0, 1.0)
	var life := "%d/%d" % [ceili(b.hp), roundi(b.max_hp)]
	Ui.text(ui, at + Vector2(inner, 40), life, Ui.TINY, Ui.MUTED, HORIZONTAL_ALIGNMENT_RIGHT)
	var hue: Color = Ui.BAD if edge == Ui.BAD or k <= 0.25 else v.AMBER if k <= 0.5 else v.SELECT
	Ui.bar(ui, Rect2(at + Vector2(0, 36), Vector2(inner - Ui.text_w(life, Ui.TINY) - 10, 4 * Ui.P)), k, hue)
	Ui.text(ui, at + Vector2(0, 59), hurts, Ui.BODY, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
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
	for i in fx.size():
		var c: Dictionary = fx[i]
		var r := Rect2(at + places[i].position + Vector2(0, 111), places[i].size)
		var col: Color = [Ui.BAD, Ui.FAINT, Ui.GOOD][int(c.good) + 1]
		Ui.slot(ui, r, col, Ui.EMPTY.lerp(col, 0.25))
		Ui.text(ui, r.get_center(), c.text, Ui.TINY, Ui.TEXT)
		chips.append({"rect": r, "name": c.name, "tip": c.tip})
		if v._hot(r):
			over = chips[-1]
	if not over.is_empty():
		v._draw_tip(Rect2(over.rect.position.x, top, over.rect.size.x, 0), over.name, over.tip)
	elif v._hot(box):
		v._draw_tip(box, name, desc)


# --- stats and tags ---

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
	if s.has("hooks"):
		far += ", %s air" % Words.num(s.hooks.reach)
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
	if s.has("hooks"):
		said += ", %s vs flyers" % Words.num(s.hooks.dmg)
	for weight: String in s.get("bonus", {}):
		said += ", +%s vs %s" % [Words.num(s.bonus[weight]), weight]
	return said


static func bug_tags(kind: String) -> Array:
	var s: Dictionary = D.BUGS[kind]
	var out: Array = [String(s.weight).capitalize(), "Flying" if s.get("air", false) else "Ground", "Ranged" if s.reach > 1.0 else "Melee"]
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
func _field(b: Dictionary, kind: String, at_least := 0.0) -> float:
	var most := 0.0
	for z: Dictionary in v.sim.zones:
		if z.kind == kind and z.get("slow", 0.0) >= at_least and z.pos.distance_to(b.pos) <= z.radius + D.BUGS[b.kind].r:
			most = maxf(most, z.t)
	return most


## Energy a unit gains a second.
func _gain(u: Dictionary) -> float:
	return D.ENERGY.regen / (1.0 - v.sim.perk("cooldown")) * (1.0 + u.aura_charge)


## Everything working on a zombie.
func on_bug(b: Dictionary) -> Array:
	var sim: Squad = v.sim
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
				var net: float = sim.ustats(u).get("ability", {}).get("drain", 0.0) - _gain(u)
				left = minf(u.hold_t, u.energy / net) if net > 0.0 else float(u.hold_t)
		out.append(_fx("Lifted", "Held in the air: helpless, and out of reach of melee.", -1, left))
	if b.get("pin", 0.0) > 0.0:
		out.append(_fx("Rooted", "Cannot move, but still attacks.", -1, maxf(b.pin, _field(b, "fungus"))))
	if b.slow_t > 0.0:
		var left: float = maxf(b.slow_t, maxf(_field(b, "timewarp", b.slow), _field(b, "storm", b.slow)))
		out.append(_fx("Slowed", "Walks %s slower." % _pct(b.slow), -1, left, _pct(b.slow)))
	if sim.feature_at(b.pos) == "tar" and not s.get("air", false):
		out.append(_fx("Tar", "Walks %s slower while in tar." % _pct(D.FEATURES.tar.slow), -1, -1.0, _pct(D.FEATURES.tar.slow)))
	if sim.perk("slow") > 0.0:
		out.append(_fx("Bogged", "An artifact slows every zombie by %s." % _pct(sim.perk("slow")), -1, -1.0, _pct(sim.perk("slow"))))
	if b.get("expose_t", 0.0) > 0.0:
		# Sight renews its mark all the time, so it has no end to count down to.
		out.append(_fx("Exposed", "Takes %s more damage." % _pct(b.expose), -1, b.expose_t if b.expose_t > 0.2 else -1.0, "+" + _pct(b.expose)))
	if b.taunt_t > 0.0:
		var by: Dictionary = sim._unit(b.taunt)
		if not by.is_empty() and (not by.air or Horde.hits_air(s)):
			out.append(_fx("Taunted", "Attacks the %s that taunted it." % v._name(by.kind), -1, b.taunt_t))
	if b.get("fear", 0.0) > 0.0:
		out.append(_fx("Afraid", "Runs back the way it came.", -1, b.fear))
	if b.get("lunge", 0.0) > 0.0:
		out.append(_fx("Charging", "Runs %s times as fast." % Words.num(D.LUNGE.speed), 1, b.lunge))
	if b.get("risen", false):
		out.append(_fx("Risen", "Raised by a Gravecaller; it cannot be raised again.", 0))
	return out


## Everything working on one of ours, and what it has stored up.
func on_unit(u: Dictionary) -> Array:
	var sim: Squad = v.sim
	var s: Dictionary = sim.ustats(u)
	var p: Dictionary = s.get("passive", {})
	var a: Dictionary = s.get("ability", {})
	var out: Array = []
	if u.has("expires"):
		out.append(_fx("Temporary", "Gone when its time is up.", 0, u.expires))
	if u.max_bark > 0.0:
		out.append(_fx("Bark", "Takes damage before its health does, and regrows out of a fight.", 1, -1.0, "%d/%d" % [ceili(u.bark), roundi(u.max_bark)]))
	var cost: float = maxf(a.get("energy", 0.0), p.get("revive", {}).get("energy", 0.0))
	if cost > 0.0 or p.has("consume"):
		out.append(_fx("Energy", "Its ability costs %d. It gains %s a second." % [roundi(cost), Words.num(_gain(u))], 0, -1.0, "%d/%d" % [floori(u.energy), roundi(D.ENERGY.max)]))
	var md: Dictionary = D.stats(u.kind).get("mode", {})
	if u.shift > 0.0:
		out.append(_fx("Changing", "Cannot move or attack until it is done.", 0, u.shift))
	elif u.moded:
		var said: String = v.ABILITY_KEYS.get(md.name, String(md.name).capitalize())
		out.append(_fx(said, "In its other mode.", 0))
	if u.ward_t > 0.0 and u.ward > 0.0:
		out.append(_fx("Shield", "Soaks the next %d damage." % ceili(u.ward), 1, u.ward_t, str(ceili(u.ward))))
	if u.brace > 0.0:
		out.append(_fx("Braced", "Takes %s less damage." % _pct(a.get("cut", 0.0)), 1, u.brace, _pct(a.get("cut", 0.0))))
	if u.veil > 0.0 or p.get("hidden", false):
		if u.get("seen", 0.0) > 0.0:
			out.append(_fx("Seen", "A Seer is near: zombies see it though it hides.", -1))
		elif u.get("cloaked", false):
			var net: float = a.get("drain", 0.0) + D.ENERGY.regen - _gain(u)
			out.append(_fx("Veiled", "Zombies do not see it while its energy lasts.", 1, u.energy / net if net > 0.0 else -1.0))
		else:
			out.append(_fx("Hidden", "Zombies do not see it.", 1))
	if u.stim > 0.0 and a.get("name", "") == "stim":
		out.append(_fx("Battle Brew", "Attacks %s faster and walks %s faster." % [_pct(a.rate), _pct(a.speed)], 1, u.stim, "+" + _pct(a.rate)))
	if u.dash > 0.0 and p.has("charge"):
		out.append(_fx("Charging", "Runs %s times as fast." % Words.num(p.charge.speed), 1, u.dash))
	if u.get("aligned", 0.0) > 0.0:
		out.append(_fx("Focused", "Burns heavy zombies %s harder." % _pct(a.get("more", 0.0)), 1, u.aligned, "+" + _pct(a.get("more", 0.0))))
	if u.firing and u.heat > 0.0:
		out.append(_fx("Heat", "Its ray does %s more the longer it stays on one zombie, up to %s." % [_pct(u.heat), _pct(p.get("ramp", {}).get("max", 0.0))], 1, -1.0, "+" + _pct(u.heat)))
	if u.lock > 0.0 and p.has("lock") and not sim.find(u.locked).is_empty():
		out.append(_fx("Homed in", "Hits its target %s harder; lost when it changes target." % _pct(u.lock), 1, -1.0, "+" + _pct(u.lock)))
	_boost(out, "Damage", "damage", sim.buffs.dmg, u.aura_dmg)
	_boost(out, "Rate", "attack speed", sim.buffs.rate, u.aura_rate)
	if sim.buffs.hp > 0.0:
		_boost(out, "Health", "health", sim.buffs.hp, 0.0)
	if u.aura_armor > 0.0:
		out.append(_fx("Armor", "An ally near it takes %s off every hit." % Words.num(u.aura_armor), 1, -1.0, "+" + Words.num(u.aura_armor)))
	if u.aura_charge > 0.0:
		out.append(_fx("Recharge", "An ally near it recharges its abilities and energy %s faster." % _pct(u.aura_charge), 1, -1.0, "+" + _pct(u.aura_charge)))
	if s.role in ["ranged", "lob"] and D.armed(s) and sim.feature_at(u.pos) == "high":
		out.append(_fx("High ground", "Reaches %s tiles farther." % Words.num(D.FEATURES.high.range), 1, -1.0, "+" + Words.num(D.FEATURES.high.range)))
	if sim.haste(u) > 1.0 and u.stim <= 0.0:
		out.append(_fx("Mire", "Walks %s faster and heals on the mire." % _pct(D.CREEP_SPEED), 1, -1.0, "+" + _pct(D.CREEP_SPEED)))
	if sim.amplified(u):
		out.append(_fx("Amplified", "The crystal lengthens its reach by %s tiles." % Words.num(D.AMPLIFY.range), 1, -1.0, "+" + Words.num(D.AMPLIFY.range)))
	if u.room >= 0 and u.room < sim.rooms.size() and sim.rooms[u.room].shrines.any(func(at: Vector2) -> bool: return u.pos.distance_to(at) <= D.FEATURES.shrine.radius):
		out.append(_fx("Shrine", "Heals %s of its health a second." % _pct(D.FEATURES.shrine.heal), 1))
	if u.heal_tick >= sim.tick - 1:
		out.append(_fx("Healed", "A healer is at work on it.", 1))
	return out


## One chip for a stat raised for the whole squad (bundles, artifacts), by an ally's aura, or both.
static func _boost(out: Array, name: String, what: String, squad: float, aura: float) -> void:
	if squad + aura <= 0.0:
		return
	var parts: Array = []
	if squad > 0.0:
		parts.append("+%s %s from bundles and artifacts." % [_pct(squad), what])
	if aura > 0.0:
		parts.append("+%s %s from an aura." % [_pct(aura), what])
	out.append(_fx(name, "\n".join(parts), 1, -1.0, "+" + _pct(squad + aura)))
