extends RefCounted
## The command card of a mission: 15 places bottom right, filled by whatever leads the selection, and what a press
## on one does. A key does what a click on its button would, so `key` in a button is the only place it is named.
## It only reads the mission (`v.m`); a press becomes a command of it.

const Words := preload("res://view/words.gd")
const D := preload("res://sim/squad_defs.gd")
const M := preload("res://sim/mission_defs.gd")
const Works := preload("res://sim/mission_works.gd")
const Powers := preload("res://sim/mission_powers.gd")
const Mission := preload("res://sim/mission.gd")
const Settings := preload("res://view/settings.gd")

const COLS := 5
const PLACES := 15
const ITEM_KEYS := [KEY_Q, KEY_E, KEY_R, KEY_T, KEY_V, KEY_B, KEY_N] # what a building trains or studies, in reading order
const FOOT := 10 # the first place of the bottom row
const LOT := 5 # what Shift orders at once
const SHORT := {KEY_ESCAPE: "Esc", KEY_DELETE: "Del"}
const WHY := {"chips": "Not enough chips", "oil": "Not enough oil", "room": "The queue is full", "one": "Already hired", "slots": "No room for another outlaw yet",
	"done": "Nothing left to learn", "busy": "Already on order", "hands": "No worker left to build it", "most": "No more of those", "site": "Nothing can stand here",
	"time": "Not ready yet", "souls": "Not enough souls", "energy": "Not enough energy", "none": "Not now"}
const ASIDE := {"hold": 2, "ability": FOOT, "mode": FOOT + 1, "cross": FOOT + 2, "load": FOOT + 3} # where the squad's own buttons go

var v: Node2D


# --- what is on the card ---

## Everything on the card now: {place, action, key, title, text, icon or kind or glyph, chips, oil, time, why (it cannot
## be had now), said (more about that), n (on order), fill and wait (0 to 1), lit, level, most}.
func buttons() -> Array:
	var led: Array = v.led()
	if led.is_empty() or v.m.over():
		return []
	var first: Dictionary = led[0]
	if not first.has("rank") and not first.has("of"):
		return [] # a piece of a wall
	if not first.has("of"):
		return _worker() if first.kind == v.m.who.worker.kind else _troop()
	if first.built < 1.0:
		return [_button(PLACES - 1, "undo", KEY_ESCAPE, "Cancel", "Gives back all it cost.", {"icon": "icon_cancel", "glyph": "❌"})]
	var out: Array = []
	match first.of:
		"core", "works":
			for kind: String in Works.trains(v.m, first):
				out.append(_train(out.size(), kind, led))
		"lab":
			for id: String in Works.studies(v.m):
				out.append(_study(out.size(), id, led))
		"lantern":
			if v.m.phase == "day" and not first.rests:
				var waits: bool = first.held
				out.append(_button(0, "go", KEY_G, "Send it on" if waits else "Hold it here", "It rolls while a troop of yours is near and no zombie is.", {"icon": "icon_move" if waits else "icon_hold"}))
	if first.has("rally"):
		out.append(_button(FOOT, "rally", KEY_Y, "Set the rally point", "Then click where whoever is trained should go.\nA right-click does the same.", {"icon": "icon_flag", "lit": v.mode == "rally"}))
	if first.of in ["gun", "lab"] or first.of == "works" and Works.makers(v.m, "works").size() > 1:
		var e: Dictionary = M.BUILDINGS[first.kind]
		out.append(_button(PLACES - 2, "scrap", KEY_DELETE, "Take down", "Gives back %s." % _sum(int(e.chips * M.SCRAP), int(e.get("oil", 0) * M.SCRAP)), {"icon": "icon_scrap", "glyph": "🏚️"}))
	if not _last(led).is_empty():
		out.append(_button(PLACES - 1, "undo", KEY_ESCAPE, "Cancel", "Takes back the last order, for all it cost.", {"icon": "icon_cancel", "glyph": "❌"}))
	return out


func _button(place: int, action: String, key: int, title: String, text: String, more := {}) -> Dictionary:
	return {"place": place, "action": action, "key": key, "title": title, "text": text, "chips": 0, "oil": 0, "time": 0.0, "why": "", "said": "", "n": 0, "fill": 0.0, "wait": 0.0, "lit": false}.merged(more, true)


func _moves() -> Array:
	return [
		_button(0, "move", KEY_M, "Move", "Goes there, whatever it meets on the way.", {"icon": "icon_move", "lit": v.mode == "move"}),
		_button(1, "stop", KEY_Y, "Stop", "Drops what it was told to do.", {"icon": "icon_stop"}),
		_button(3, "attack", Settings.attack_key(), "Attack", "Goes there and fights whatever it meets,\nor goes for the one zombie clicked.", {"icon": "icon_attack", "lit": v.mode == "attack"})]


func _troop() -> Array:
	var out := _moves()
	for c: Dictionary in v._commands(v._lead()):
		if ASIDE.has(c.action):
			out.append(_button(ASIDE[c.action], c.action, OS.find_keycode_from_string(c.key) if c.key != "" else KEY_NONE, c.title, c.text, {"icon": c.px, "glyph": c.glyph, "wait": c.wait, "lit": c.hot}))
	return out


func _worker() -> Array:
	var m: Mission = v.m
	var out := _troop().filter(func(b: Dictionary) -> bool: return b.place < COLS)
	out.append(_button(5, "gather", KEY_V, "Gather", "Then click a seam or a well.\nA right-click on one does the same.", {"icon": "icon_gather", "glyph": "⛏️", "lit": v.mode == "gather"}))
	out.append(_button(6, "mend", KEY_B, "Mend", "Then click a building or the Lantern.\nA right-click on what is broken does the same.", {"icon": "icon_build", "lit": v.mode == "mend"}))
	for kind: String in M.setups(m.who):
		var e: Dictionary = M.BUILDINGS[kind]
		var text: String = e.get("desc", "")
		if e.has("unit"):
			text = Words.desc(kind)
		elif D.TURRETS.has(kind):
			text = Words.fill(Words.TURRET[kind], {"turret": kind})
		var i: int = out.size() - 6
		var why := Works.bar_place(m, kind)
		out.append(_button(FOOT + i, "build:" + kind, ITEM_KEYS[i], e.name, text, {"kind": kind, "chips": e.chips, "oil": e.get("oil", 0), "time": e.time, "why": "most" if why == "room" else why, "lit": v.mode == "place" and v.picked_kind == kind}))
	return out


func _item_key(i: int) -> int:
	return ITEM_KEYS[i] if i < ITEM_KEYS.size() else KEY_NONE


func _train(i: int, kind: String, led: Array) -> Dictionary:
	var m: Mission = v.m
	var e := Works.price(m, kind)
	var t := Works.quickest(m, _ids(led), led[0].of)
	var b := _button(i, "train:" + kind, _item_key(i), v._name(kind), Words.desc(kind), {"kind": kind, "chips": e.chips, "oil": e.get("oil", 0), "time": e.time, "why": "room" if t.is_empty() else Works.bar_train(m, t, kind)})
	if e.get("n", 1) > 1:
		b.title += " ×%d" % e.n
	for w: Dictionary in led:
		for q: Dictionary in w.queue:
			if q.get("kind", "") == kind:
				b.n += 1
				b.fill = maxf(b.fill, q.t / q.time)
	if m.who.has("gang") and led[0].of == "works":
		var g := Works.outlaw(m, kind)
		if not g.is_empty():
			b.done = "Hired" if g.id != -1 else "%d s" % ceili(g.back)
			b.said = "Hired" if g.id != -1 else "Back in %d s" % ceili(g.back)
		elif b.why == "slots":
			var next := Works.next_slot(m)
			b.said = "The next place at the tavern opens in %s" % Mission.time_text(next) if next < INF else "The gang is full"
		elif b.why == "one":
			b.said = "On his way"
	return b


func _study(i: int, id: String, led: Array) -> Dictionary:
	var m: Mission = v.m
	var next := Works.next_level(m, id)
	var t := Works.quickest(m, _ids(led), "lab")
	var b := _button(i, "study:" + id, _item_key(i), "", "", {"chips": next.get("chips", 0), "oil": next.get("oil", 0), "time": next.get("time", 0.0), "why": Works.bar_study(m, led[0] if t.is_empty() else t, id)})
	if id.begins_with("rank:"):
		var kind := id.substr(5)
		var g := Works.outlaw(m, kind)
		var gear: Dictionary = M.roster(m.who, kind).gear
		var ranks: int = m.who.ranks.size()
		var last: bool = g.rank > ranks
		b.merge({"kind": kind, "title": "%s: %s" % [v._name(kind), gear.name if last else "Promotion"], "level": g.rank - 1 + int(g.get("gear", false)), "most": ranks + 1,
			"text": Words.fill(gear.text, gear) if last else "%s times the health and damage, for good." % Words.num(D.RANK_MULT)}, true)
	else:
		var u := M.upgrade(m.who, id)
		b.merge({"icon": u.icon, "title": u.name, "level": m.known.get(id, 0), "most": u.levels.size(), "text": Words.fill(u.text, u)}, true)
	if b.why == "done":
		b.done = "Done"
	for w: Dictionary in Works.makers(m, "lab"):
		for q: Dictionary in w.queue:
			if q.get("study", "") == id:
				b.n = 1
				b.fill = q.t / q.time
	return b


## A price in words.
func _sum(chips: int, oil: int) -> String:
	return "%d chips%s" % [chips, " and %d oil" % oil if oil > 0 else ""] if chips > 0 or oil == 0 else "%d oil" % oil


## The tooltip of a button: what it does, what it costs, and why it cannot be had.
func tip(b: Dictionary) -> Array:
	var says: String = b.text
	if b.chips > 0 or b.oil > 0:
		says += "\n%s, %d s." % [_sum(b.chips, b.oil), b.time]
	var why: String = b.said if b.said != "" else WHY.get(b.why, "")
	if why != "":
		says += "\n" + why + "."
	return [b.title + ("  (%s)" % key_text(b.key) if b.key != KEY_NONE else ""), says]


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
		"move", "attack", "gather", "mend", "rally":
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
				v.hud.refuse("most" if why == "room" else why)
		"train":
			for i in LOT if v.shifted else 1:
				if not _order(rest, "train", i == 0):
					break
		"study":
			_order(rest, "study", true)
		"scrap":
			_take_down()
		"undo":
			_undo()
		"go":
			v._go()
		_:
			return false
	return true


func _ids(bodies: Array) -> Array:
	return bodies.map(func(t: Dictionary) -> int: return t.id)


## Orders a troop or an upgrade in the one of the leading buildings that gets to it first.
func _order(what: String, how: String, aloud: bool) -> bool:
	var m: Mission = v.m
	var led: Array = v.led()
	if led.is_empty() or not led[0].get("of", "") in ["core", "works", "lab"]:
		return false
	var t := Works.quickest(m, _ids(led), led[0].of)
	var why := "room"
	if not t.is_empty():
		why = Works.bar_train(m, t, what) if how == "train" else Works.bar_study(m, t, what)
	if why != "":
		if aloud:
			v.hud.refuse(why)
		return false
	return m.train(t.id, what) if how == "train" else m.research(t.id, what)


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


## Of these buildings, the one whose last order would be done last, or {} with nothing on order.
func _last(led: Array) -> Dictionary:
	var best := {}
	for t: Dictionary in led:
		if not t.get("queue", []).is_empty() and (best.is_empty() or Works.wait(t) > Works.wait(best)):
			best = t
	return best


func _undo() -> void:
	var led: Array = v.led()
	var t := _last(led)
	if not t.is_empty():
		drop(t.id, t.queue.size() - 1)
		return
	if not led.is_empty() and led[0].get("built", 1.0) < 1.0:
		_take_down()


func _take_down() -> void:
	for t: Dictionary in v.led():
		_paid_back(t.pos, func() -> bool: return v.m.scrap(t.id))


## Takes back order `i` of a building.
func drop(body: int, i: int) -> void:
	var t: Dictionary = v.m.find(body)
	if t.has("of"):
		_paid_back(t.pos, func() -> bool: return v.m.cancel(body, i))


## A right-click on a button takes back the last such order.
func take_back(action: String) -> void:
	var how := {"train": "kind", "study": "study"}.get(action.get_slice(":", 0), "") as String
	if how == "":
		return
	var what := action.substr(action.find(":") + 1)
	var led: Array = v.led().filter(func(t: Dictionary) -> bool: return t.has("of") and t.has("queue"))
	led.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return Works.wait(a) > Works.wait(b))
	for t: Dictionary in led:
		for i in range(t.queue.size() - 1, -1, -1):
			if t.queue[i].get(how, "") == what:
				drop(t.id, i)
				return


## Runs `give`, and shows over `at` what it gave back.
func _paid_back(at: Vector2, give: Callable) -> void:
	var m: Mission = v.m
	var had := [m.chips, m.oil]
	if give.call():
		v.hud.pay(at, m.chips - had[0], m.oil - had[1])
