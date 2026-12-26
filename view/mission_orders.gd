extends RefCounted
## The command card of a mission: four by four places bottom right, filled by whatever leads the selection, by the base
## when nothing is selected, and what a press on one does. A key does what a click on its button would, so `key` in a
## button is the only place it is named.
## It only reads the mission (`v.m`); a press becomes a command of it.

const Words := preload("res://view/words.gd")
const D := preload("res://sim/squad_defs.gd")
const M := preload("res://sim/mission_defs.gd")
const Works := preload("res://sim/mission_works.gd")
const Slots := preload("res://sim/mission_slots.gd")
const Powers := preload("res://sim/mission_powers.gd")
const Mission := preload("res://sim/mission.gd")
const Settings := preload("res://view/settings.gd")

const COLS := 4
const PLACES := 16
## The base's card: its slots, the houses that open more of them, the great halls, and what there can be most of. Each row
## of it is a row of the keyboard.
const KEYS := [KEY_Q, KEY_E, KEY_R, KEY_T, KEY_Y, KEY_U, KEY_I, KEY_O, KEY_H, KEY_J, KEY_K, KEY_L, KEY_V, KEY_B, KEY_N, KEY_M]
const HOUSES := 4 # the first place of each of those rows
const HALLS := 8
const NODES := 12
const GUNS := 14
const FOOT := 12 # where a troop's abilities begin
const EMPTY := 12 # on the card of one slot: leave it empty
const NEXT := 13
const SHORT := {KEY_ESCAPE: "Esc", KEY_DELETE: "Del"}
const WHY := {"copper": "Not enough copper", "oil": "Not enough oil", "locked": "Build its house first",
	"most": "There can be only one", "site": "Nothing can stand here", "time": "Not ready yet", "souls": "Not enough souls",
	"energy": "Not enough energy", "none": "Not now"}
const ASIDE := {"hold": 2, "ability": FOOT, "mode": FOOT + 1, "cross": FOOT + 2, "load": FOOT + 3} # where the squad's own buttons go

var v: Node2D
var slot := -1 # the slot of the formation the card is about
var _of: Array = [] # what was selected when it was picked


# --- what is on the card ---

## Everything on the card now: {place, action, key, title, text, icon or kind or glyph, copper, oil, time, why (it cannot
## be had now), said (more about that), n (on order, or standing), fill and wait (0 to 1), lit}.
func buttons() -> Array:
	if picking() and not v.m.over():
		return _choices()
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
			return []
	return [_button(PLACES - 1, "scrap", KEY_DELETE, "Take down", "Gives back %s." % _sum(int(first.paid.copper * M.SCRAP), int(first.paid.oil * M.SCRAP)), {"icon": "icon_scrap", "glyph": "🏚️"})]


func _base() -> Array:
	var m: Mission = v.m
	var out: Array = []
	out.append(_button(0, "slot:%d" % _open_first(), KEYS[0], "Change a slot", "Choose who comes in with every wave.", {"icon": "icon_army", "glyph": "🪖"}))
	for row: Array in [["house", HOUSES], ["hall", HALLS], ["node", NODES], ["gun", GUNS]]:
		var kinds := M.setups(m.who, row[0])
		for i in kinds.size():
			out.append(_setup(row[1] + i, kinds[i]))
	return out


# --- the slots ---

## Whether the card is about one slot now. It lets go of it when something else is selected.
func picking() -> bool:
	if slot >= 0 and (slot >= Slots.count(v.m) or _of != v._chosen() or v.mode != ""):
		slot = -1
	return slot >= 0


func pick(i: int) -> void:
	slot = i if i != slot and i < Slots.count(v.m) else -1
	v.mode = ""
	_of = v._chosen().duplicate()


## The slot to begin with: the first without anybody, but for a commander whom empty ones serve.
func _open_first() -> int:
	for i in Slots.count(v.m):
		if v.m.core.slots[i].kind == "" and not v.m.who.slots.has("fuel"):
			return i
	return 0


## Everybody who could be in the slot.
func _choices() -> Array:
	var m: Mission = v.m
	var out: Array = []
	var here: String = m.core.slots[slot].kind
	for k: String in Slots.kinds(m):
		var b := _button(out.size(), "fill:" + k, KEYS[out.size()], name_of(k), says_who(k), {"why": Slots.bar(m, slot, k), "lit": k == here})
		if k == Slots.JOB:
			b.icon = m.who.job.icon
		else:
			b.kind = k
		if b.why == "locked":
			b.said = "Build the %s first" % M.setup(m.who, Slots.house_of(m, k)).name
		out.append(b)
	out.append(_button(EMPTY, "fill:", KEY_DELETE, "Leave it empty", "Nobody comes from it.", {"icon": "icon_scrap", "glyph": "🗑️", "lit": here == ""}))
	out.append(_button(NEXT, "slot:%d" % ((slot + 1) % Slots.count(m)), KEY_B, "Next slot", "", {"icon": "icon_move", "glyph": "➡️"}))
	out.append(_button(PLACES - 1, "slot:%d" % slot, KEY_ESCAPE, "Back", "", {"icon": "icon_cancel", "glyph": "❌"}))
	return out


func name_of(kind: String) -> String:
	return v.m.who.job.name if kind == Slots.JOB else v._name(kind)


func says_who(kind: String) -> String:
	var m: Mission = v.m
	if kind == Slots.JOB:
		return Words.fill(m.who.job.text, m.who.job)
	return Words.desc(kind) + ("" if m.who.has("gang") else "\n%s." % pace(M.roster(m.who, kind).get("rate", 1.0)))


## How many come in, in words: "2 a wave", "1 every 3 waves".
static func pace(n: float) -> String:
	if n > 0.0 and n < 0.95:
		var every := 1.0 / n
		return "1 every %s waves" % Words.num(snappedf(every, 0.1))
	return "%s a wave" % Words.num(snappedf(n, 0.1))


const REASON := {"slot": "its place in the row", "breed": "neighbours of its kind", "fuel": "the empty slot after it", "chain": "the line before it",
	"grow": "the waves it has kept its plant", "house": "more houses of its kind"}


## The tooltip of slot `i`: [title, text].
func slot_tip(i: int, o: Dictionary) -> Array:
	var m: Mission = v.m
	if o.kind == "":
		return ["Slot %d" % (i + 1), "Empty. Click to choose who comes from it." ]
	var out: Array = []
	if o.shut:
		out.append("Nobody comes: its %s is gone." % M.setup(m.who, Slots.house_of(m, o.kind)).name)
	elif o.kind == Slots.JOB:
		out.append(Words.fill(m.who.job.text, m.who.job))
	elif m.who.has("gang"):
		var g := Works.outlaw(m, o.kind)
		var need := Slots.lesson(m, g) if not g.is_empty() else 0.0
		if g.is_empty():
			out.append("Comes with the next wave.")
		elif need > 0.0:
			out.append("%s in %d waves." % ["Gets the %s" % M.roster(m.who, o.kind).gear.name if g.rank > m.who.ranks else "Goes up a rank", maxi(1, ceili((need - g.xp) / (1.0 + o.more)))])
		else:
			out.append("Has learned everything.")
	else:
		out.append("Sends %s." % pace(o.n))
	for w: Array in o.why:
		if o.kind != Slots.JOB:
			out.append({"more": "%d%% more" if not m.who.has("gang") else "Learns %d%% faster", "power": "%d%% stronger", "up": "%d rank higher"}[w[1]] % (w[2] if w[1] == "up" else roundi(w[2] * 100.0)) + ", for " + REASON[w[0]] + ".")
	return ["Slot %d: %s" % [i + 1, name_of(o.kind)], "\n".join(out)]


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
			var out: Array = []
			var n := Works.opens(m, kind)
			if n > 0:
				out.append("Opens a slot. %d of %d are open." % [Slots.count(m), m.core.slots.size()] if Slots.count(m) < m.core.slots.size() else "All %d slots are open." % m.core.slots.size())
			if not e.faces.is_empty():
				var who := " and ".join(e.faces.map(name_of))
				out.append("Lets you put %s in a slot." % who)
				if n > 0 and not m.who.has("gang"):
					out.append("Each one after the first: %d%% more of them." % roundi(M.CROWD * 100.0))
			if e.has("desc"):
				out.append(e.desc)
			return "\n".join(out)
	return e.get("desc", "")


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
		"move", "attack", "patrol":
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
		"slot":
			pick(int(rest))
		"fill":
			var why := Slots.bar(m, slot, rest)
			if why == "":
				m.fill(slot, rest)
				slot = -1
			else:
				v.hud.refuse(why)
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
		_paid_back(t.pos, func() -> bool: return v.m.scrap(t.id))


## A right-click on a slot empties it.
func take_back(action: String) -> void:
	if action.begins_with("slot:") and not v.m.over():
		v.m.fill(int(action.get_slice(":", 1)), "")


## Runs `give`, and shows over `at` what it gave back.
func _paid_back(at: Vector2, give: Callable) -> void:
	var m: Mission = v.m
	var had := [m.copper, m.oil]
	if give.call():
		v.hud.pay(at, m.copper - had[0], m.oil - had[1])
