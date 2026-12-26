extends RefCounted
## The command card of a match: two rows of four places bottom right, filled by whatever leads the selection, by the base when
## nothing is selected, and what a press on one does. A key does what a click on its button would, so `key` in a button is
## the only place it is named.
## It only reads the match (`v.m`); a press becomes a command of it (`v.give`).

const Words := preload("res://view/words.gd")
const D := preload("res://sim/squad_defs.gd")
const M := preload("res://sim/mission_defs.gd")
const Works := preload("res://sim/mission_works.gd")
const Mission := preload("res://sim/mission.gd")
const Settings := preload("res://view/settings.gd")

const COLS := 4
const PLACES := 8
const FIRST := [KEY_Q, KEY_E, KEY_R, KEY_T] # the top row: houses on the base's card, whom it can send on a house's
const NODES := 4 # the first place of the next row, miners and pumps
const NODE_KEYS := [KEY_V, KEY_B]
const TIER := 6 # and of the next tier
const FOOT := 5 # where a troop's abilities begin
const SHORT := {KEY_ESCAPE: "Esc", KEY_DELETE: "Del"}
const WHY := {"copper": "Not enough copper", "most": "There can be no more", "tier": "Not at this tier yet", "site": "Build behind your line", "time": "Not ready yet",
	"energy": "Not enough energy", "none": "Not now"}
const ASIDE := {"hold": 2, "ability": FOOT, "mode": FOOT + 1, "cross": FOOT + 2, "load": FOOT + 2} # where the squad's own buttons go

var v: Node2D


# --- what is on the card ---

## Everything on the card now: {place, action, key, title, text, icon or kind or glyph, copper, time, why (it cannot
## be had now), n (standing), fill and wait (0 to 1), lit}.
func buttons() -> Array:
	var led: Array = v.led()
	if led.is_empty() or v.m.over():
		return []
	var first: Dictionary = led[0]
	if first.has("rank"):
		return _troop() if M.MICRO else []
	if not first.has("of"):
		return [] # a piece of a wall
	var out: Array = []
	if first.of == "core":
		return _base()
	if first.of == "bunker":
		return []
	if first.of == "house":
		out = _choices(led)
	if first.built < 1.0:
		out.append(_button(PLACES - 1, "undo", KEY_ESCAPE, "Cancel", "Gives back all it cost.", {"icon": "icon_cancel", "glyph": "❌"}))
	else:
		out.append(_button(PLACES - 1, "scrap", KEY_DELETE, "Take down", "Gives back %s." % "%d copper" % int(first.paid * M.SCRAP), {"icon": "icon_scrap", "glyph": "🏚️"}))
	return out


func _base() -> Array:
	var out: Array = []
	var houses := M.setups(v.m.who, "house")
	for i in houses.size():
		out.append(_setup(i, FIRST[i], houses[i]))
	var nodes := M.setups(v.m.who, "node")
	for i in nodes.size():
		out.append(_setup(NODES + i, NODE_KEYS[i], nodes[i]))
	var next: int = v.m.tier + 1
	if M.TIERS.has(next):
		var opens: Array = v.m.who.roster.filter(func(r: Dictionary) -> bool: return r.tier == next).map(func(r: Dictionary) -> String: return v._name(r.kind))
		out.append(_button(TIER, "advance", KEY_G, "Tier %d" % next, "Lets your houses send %s." % ", ".join(opens), {"icon": "icon_rank", "glyph": "⭐", "copper": M.TIERS[next], "why": Works.bar_advance(v.m)}))
	return out


## Whom these houses, all of one kind, can send. The one that is lit is whom they send now.
func _choices(led: Array) -> Array:
	var out: Array = []
	var makes: Array = M.setup(v.m.who, led[0].kind).makes
	for i in makes.size():
		out.append(_button(i, "make:" + makes[i], FIRST[i], v._name(makes[i]), says_who(makes[i]), {"kind": makes[i], "why": "" if Works.open_to(v.m, makes[i]) else "tier", "lit": led.all(func(t: Dictionary) -> bool: return t.makes == makes[i])}))
	return out


func says_who(kind: String) -> String:
	return Words.desc(kind) + "\n%s." % pace(kind)


## How often one comes, in words: "One every 14 s", "3 every 12 s".
func pace(kind: String) -> String:
	var n := M.litter(v.m.who, kind)
	return "%s every %s s" % ["One" if n == 1 else str(n), Words.num(Works.every(v.m, kind))] if not v.m.who.has("gang") else "Back, or wiser, every %s s" % Words.num(Works.every(v.m, kind))


func _setup(place: int, key: int, kind: String) -> Dictionary:
	var m: Mission = v.m
	var e: Dictionary = M.setup(m.who, kind)
	var c := Works.cost(m, kind)
	return _button(place, "build:" + kind, key, e.name, says(kind), {"kind": kind, "copper": c, "time": e.time, "why": Works.bar_place(m, kind), "n": Works.count(m, kind), "lit": v.mode == "place" and v.picked_kind == kind})


## What a building does.
func says(kind: String) -> String:
	var e: Dictionary = M.setup(v.m.who, kind)
	match e.of:
		"node":
			return "Brings in %d every payday.%s" % [e.pays, " %d at most." % e.max if e.has("max") else " Drag to set up a row of them."]
		"house":
			var who: String = " or ".join(e.makes.map(func(k: String) -> String: return v._name(k)))
			return ("Keeps one outlaw: %s." if v.m.who.has("gang") else "Sends one kind over and over: %s.") % who + "\nAnd brings in %d every payday." % (Works.cost(v.m, kind) / M.PER)
	return ""


func _button(place: int, action: String, key: int, title: String, text: String, more := {}) -> Dictionary:
	return {"place": place, "action": action, "key": key, "title": title, "text": text, "copper": 0, "time": 0.0, "why": "", "n": 0, "fill": 0.0, "wait": 0.0, "lit": false}.merged(more, true)


func _troop() -> Array:
	var out: Array = [
		_button(0, "move", KEY_M, "Move", "Goes there, whatever it meets on the way.", {"icon": "icon_move", "lit": v.mode == "move"}),
		_button(1, "stop", KEY_Y, "Stop", "Drops what it was told to do.", {"icon": "icon_stop"}),
		_button(3, "patrol", KEY_P, "Patrol", "Goes there and back, again and again,\nand fights whatever it meets.", {"icon": "icon_patrol", "glyph": "🔁", "lit": v.mode == "patrol"}),
		_button(4, "attack", Settings.attack_key(), "Attack", "Goes there and fights whatever it meets,\nor goes for the one zombie clicked.", {"icon": "icon_attack", "lit": v.mode == "attack"})]
	for c: Dictionary in v._commands(v._lead()):
		if ASIDE.has(c.action):
			out.append(_button(ASIDE[c.action], c.action, OS.find_keycode_from_string(c.key) if c.key != "" else KEY_NONE, c.title, c.text, {"icon": c.px, "glyph": c.glyph, "wait": c.wait, "lit": c.hot}))
	return out


## The tooltip of a button: what it does, what it costs, and why it cannot be had.
func tip(b: Dictionary) -> Array:
	var out: String = b.text
	if b.copper > 0:
		out += "\n%d copper%s." % [b.copper, ", %d s" % b.time if b.time > 0.0 else ""]
	var why: String = WHY.get(b.why, "")
	if why != "":
		out += "\n" + why + "."
	return [b.title + ("  (%s)" % key_text(b.key) if b.key != KEY_NONE else ""), out]


static func key_text(key: int) -> String:
	return "" if key == KEY_NONE else SHORT.get(key, OS.get_keycode_string(key))


# --- what a press does ---

## The button a key stands for on the card as it is now, or {}.
func on_key(key: int) -> Dictionary:
	if key == KEY_BACKSPACE:
		key = KEY_DELETE # the only one a laptop has
	for b: Dictionary in buttons():
		if b.key == key:
			return b
	return {}


## Runs a button of the card; false when the action is not one of them.
func press(action: String) -> bool:
	var m: Mission = v.m
	var what := action.get_slice(":", 0)
	var rest := action.substr(what.length() + 1)
	match what:
		"move", "attack", "patrol":
			v.mode = what
		"stop":
			v.give("order", [v.selected, "stop"])
			v.mode = ""
		"hold":
			v._hold()
		"ability":
			_ability()
		"mode":
			v._mode(v.shifted)
		"load":
			v._load()
		"cross":
			v._cross()
		"build":
			var why := Works.bar_place(m, rest)
			if why == "":
				v.mode = "place"
				v.picked_kind = rest
			else:
				v.hud.refuse(why)
		"make":
			if not Works.open_to(m, rest):
				v.hud.refuse("tier")
				return true
			for t: Dictionary in v.led():
				v.give("set_makes", [t.id, rest])
		"advance":
			if not v.give("advance", []):
				v.hud.refuse(Works.bar_advance(m))
		"scrap", "undo":
			_take_down()
		_:
			return false
	return true


func _ability() -> void:
	var lead: Dictionary = v._lead()
	if lead.is_empty():
		return
	var a: Dictionary = v.m.ustats(lead).get("ability", {})
	if a.is_empty() or a.get("auto", false):
		return
	if v._caster(lead.pos).is_empty():
		v.hud.refuse("energy" if lead.energy < a.get("energy", 0.0) else "time")
		return
	v._ability()


func _take_down() -> void:
	for t: Dictionary in v.led():
		_paid_back(t.pos, func() -> bool: return v.give("scrap", [t.id]))


## Runs `give`, and shows over `at` what it gave back.
func _paid_back(at: Vector2, give: Callable) -> void:
	var m: Mission = v.m
	var had := m.copper
	if give.call():
		v.hud.pay(at, m.copper - had)
