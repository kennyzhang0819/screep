extends RefCounted
## The command card of a mission: four by four places bottom right, filled by whatever leads the selection, by the base
## when nothing is selected, and what a press on one does. A key does what a click on its button would, so `key` in a
## button is the only place it is named.
## It only reads the mission (`v.m`); a press becomes a command of it.

const Words := preload("res://view/words.gd")
const D := preload("res://sim/squad_defs.gd")
const M := preload("res://sim/mission_defs.gd")
const Works := preload("res://sim/mission_works.gd")
const Rolls := preload("res://sim/mission_rolls.gd")
const Powers := preload("res://sim/mission_powers.gd")
const Mission := preload("res://sim/mission.gd")
const Settings := preload("res://view/settings.gd")

const COLS := 4
const PLACES := 16
## The base's card: what it rolls, the houses that decide who comes, the great halls, and what there can be most of. Each row
## of it is a row of the keyboard.
const KEYS := [KEY_Q, KEY_E, KEY_R, KEY_T, KEY_Y, KEY_U, KEY_I, KEY_O, KEY_H, KEY_J, KEY_K, KEY_L, KEY_V, KEY_B, KEY_N, KEY_M]
const HOUSES := 4 # the first place of each of those rows
const HALLS := 8
const NODES := 12
const GUNS := 14
const FOOT := 12 # where a troop's abilities begin
const LOT := 5 # what Shift orders at once
const SHORT := {KEY_ESCAPE: "Esc", KEY_DELETE: "Del"}
const WHY := {"copper": "Not enough copper", "oil": "Not enough oil", "room": "The queue is full", "beds": "No free bed: build a Safehouse",
	"done": "Nobody left", "most": "There can be only one", "site": "Nothing can stand here", "time": "Not ready yet", "souls": "Not enough souls",
	"energy": "Not enough energy", "none": "Not now"}
const ASIDE := {"hold": 2, "ability": FOOT, "mode": FOOT + 1, "cross": FOOT + 2, "load": FOOT + 3} # where the squad's own buttons go

var v: Node2D


# --- what is on the card ---

## Everything on the card now: {place, action, key, title, text, icon or kind or glyph, copper, oil, time, why (it cannot
## be had now), said (more about that), n (on order, or standing), fill and wait (0 to 1), lit}.
func buttons() -> Array:
	var led: Array = v.led()
	if led.is_empty() or v.m.over():
		return []
	var first: Dictionary = led[0]
	if first.has("rank"):
		return _troop()
	if not first.has("of"):
		return [] # a piece of a wall
	if first.built < 1.0:
		return [_button(PLACES - 1, "undo", KEY_ESCAPE, "Cancel", "Gives back all it cost.", {"icon": "icon_cancel", "glyph": "❌"})]
	match first.of:
		"core":
			return _base()
		"lantern":
			if v.m.phase != "day" or first.rests:
				return []
			var waits: bool = first.held
			return [_button(0, "go", KEY_G, "Send it on" if waits else "Hold it here", "It rolls while a troop of yours is near and no zombie is.", {"icon": "icon_move" if waits else "icon_hold"})]
	return [_button(PLACES - 1, "scrap", KEY_DELETE, "Take down", "Gives back %s." % _sum(int(first.paid.copper * M.SCRAP), int(first.paid.oil * M.SCRAP)), {"icon": "icon_scrap", "glyph": "🏚️"})]


func _base() -> Array:
	var m: Mission = v.m
	var out: Array = []
	for r: Dictionary in m.who.rolls:
		out.append(_roll(out.size(), r))
	out.append(_button(3, "rally", KEYS[3], "Set the rally point", "Then click where troops should go.\nA right-click does the same.", {"icon": "icon_rally", "glyph": "🚩", "lit": v.mode == "rally"}))
	for row: Array in [["house", HOUSES], ["hall", HALLS], ["node", NODES], ["gun", GUNS]]:
		var kinds := M.setups(m.who, row[0])
		for i in kinds.size():
			out.append(_setup(row[1] + i, kinds[i]))
	return out


## A roll: what it costs, and in its tooltip how likely everything on its reels is.
func _roll(i: int, r: Dictionary) -> Dictionary:
	var m: Mission = v.m
	var b := _button(i, "roll:" + r.id, KEYS[i], r.name, r.desc, {"icon": r.icon, "glyph": "🎲", "copper": r.copper, "oil": r.get("oil", 0), "time": r.time, "why": Rolls.bar(m, r.id)})
	var n := Rolls.reels(m, r.id)
	if n > 1 and n != r.reels:
		b.title += " ×%d" % n
	var all := Rolls.chances(m, r.id)
	if not all.is_empty():
		b.text += "\n" + ", ".join(all.map(func(c: Array) -> String: return "%s %d%%" % [face_name(c[0]), roundi(c[1] * 100.0)])) + "."
	for q: Dictionary in m.core.queue:
		if q.roll == r.id:
			b.n += 1
			b.fill = maxf(b.fill, q.t / q.time)
	return b


## What a reel can show, in a word.
func face_name(what: String) -> String:
	return v._name(what) if D.UNITS.has(what) else what.capitalize()


func _setup(place: int, kind: String) -> Dictionary:
	var m: Mission = v.m
	var e: Dictionary = M.setup(v.m.who, kind)
	var c := Works.cost(m, kind)
	return _button(place, "build:" + kind, KEYS[place], e.name, says(kind), {"kind": kind, "copper": c.copper, "oil": c.oil, "time": e.time, "why": Works.bar_place(m, kind), "n": Works.count(m, kind), "lit": v.mode == "place" and v.picked_kind == kind})


## What a building does, with what it would change about the odds as they are.
func says(kind: String) -> String:
	var m: Mission = v.m
	var e: Dictionary = M.setup(v.m.who, kind)
	match e.of:
		"node":
			return "Brings in %s %s a second. Drag to set up a row of them." % [Words.num(e.load / e.every), e.digs]
		"gun":
			return Words.desc(kind) if e.has("unit") else Words.fill(Words.TURRET[kind], {"turret": kind})
		"house":
			var out: Array = [e.desc] if e.has("desc") else []
			if e.has("beds"):
				out.append("A bed for one more outlaw. %d of %d are taken." % [m.gang.size(), Works.beds(m)])
			for id: String in feeds(e):
				out.append(change(id, e.faces))
			return "\n".join(out)
	return e.get("desc", "")


## The rolls whose reels a house has faces for, those that come to the same thing told once.
func feeds(e: Dictionary) -> Array:
	var out: Array = v.m.who.rolls.filter(func(r: Dictionary) -> bool: return e.has("faces") and Rolls.feeds(e, r) and (e.has("on") or r.get("main", false)))
	return out.map(func(r: Dictionary) -> String: return r.id)


## How likely these faces are on a roll now, and with one more house that has them: "Archers 50%, then 60%".
func change(id: String, faces: Dictionary) -> String:
	var m: Mission = v.m
	var share := func(all: Array) -> int:
		return roundi(all.reduce(func(sum: float, c: Array) -> float: return sum + (c[1] if faces.has(c[0]) else 0.0), 0.0) * 100.0)
	var draws: bool = Rolls.entry(m, id).has("draws")
	var there: Array = Rolls.chances(m, id).map(func(c: Array) -> String: return c[0])
	var more := {}
	for k: String in faces:
		if not draws or k in there:
			more[k] = faces[k]
	if more.is_empty():
		return "Nothing on a %s now." % Rolls.entry(m, id).name
	return "%s on a %s: %d%%, then %d%%." % [" or ".join(more.keys().map(face_name)), Rolls.entry(m, id).name, share.call(Rolls.chances(m, id)), share.call(Rolls.chances(m, id, more))]


func _button(place: int, action: String, key: int, title: String, text: String, more := {}) -> Dictionary:
	return {"place": place, "action": action, "key": key, "title": title, "text": text, "copper": 0, "oil": 0, "time": 0.0, "why": "", "said": "", "n": 0, "fill": 0.0, "wait": 0.0, "lit": false}.merged(more, true)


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


## A price in words.
func _sum(copper: int, oil: int) -> String:
	return "%d copper%s" % [copper, " and %d oil" % oil if oil > 0 else ""] if copper > 0 or oil == 0 else "%d oil" % oil


## The tooltip of a button: what it does, what it costs, and why it cannot be had.
func tip(b: Dictionary) -> Array:
	var out: String = b.text
	if b.copper > 0 or b.oil > 0:
		out += "\n%s, %d s." % [_sum(b.copper, b.oil), b.time]
	var why: String = b.said if b.said != "" else WHY.get(b.why, "")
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
		"move", "attack", "patrol", "rally":
			v.mode = what
		"stop":
			m.order(v.selected, "stop")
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
		"roll":
			_order(func() -> bool: return m.roll_for(rest), Rolls.bar(m, rest))
		"scrap", "undo":
			_take_down()
		"go":
			v._go()
		_:
			return false
	return true


## Gives an order, or as many as go with Shift; says why when not even the first does.
func _order(give: Callable, why: String) -> void:
	if why != "":
		v.hud.refuse(why)
		return
	for i in LOT if v.shifted else 1:
		if not give.call():
			break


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
		_paid_back(t.pos, func() -> bool: return v.m.scrap(t.id))


## Takes back order `i` of the base.
func drop(i: int) -> void:
	_paid_back(v.m.core.pos, func() -> bool: return v.m.cancel(i))


## A right-click on a button takes back the last such order.
func take_back(action: String) -> void:
	var queue: Array = v.m.core.queue
	for i in range(queue.size() - 1, -1, -1):
		var q: Dictionary = queue[i]
		if not q.has("got") and action == "roll:" + q.roll:
			drop(i)
			return


## Runs `give`, and shows over `at` what it gave back.
func _paid_back(at: Vector2, give: Callable) -> void:
	var m: Mission = v.m
	var had := [m.copper, m.oil]
	if give.call():
		v.hud.pay(at, m.copper - had[0], m.oil - had[1])
