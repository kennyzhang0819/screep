extends RefCounted
## A mission's screen. Along the bottom one console: the small map, what is selected, and the command card
## (mission_orders.gd), with the slots of the base over it. Everything at the top is text straight over the game: the
## clock and the objective on the left, the powers in the middle, the money on the right. It only reads the mission (`v.m`).

const Ui := preload("res://view/ui.gd")
const Sprites := preload("res://view/sprites.gd")
const Fluent := preload("res://view/fluent.gd")
const Words := preload("res://view/words.gd")
const D := preload("res://sim/squad_defs.gd")
const M := preload("res://sim/mission_defs.gd")
const Works := preload("res://sim/mission_works.gd")
const Slots := preload("res://sim/mission_slots.gd")
const Plot := preload("res://sim/mission_plot.gd")
const Powers := preload("res://sim/mission_powers.gd")
const Mission := preload("res://sim/mission.gd")
const Orders := preload("res://view/mission_orders.gd")

const PAD := 12.0 # from the console's edge to what is in it
const MAP := 208.0
const CELL := 50.0 # a button of the command card, and a power
const GAP := 4.0
const MID_H := 148.0
const TILE := Vector2(50, 58) # one of several selected
const DAY := Color("f2bf45")
const DUSK := Color("6366d6")
const LAST := Color("e8581c")
const TEAL := Color("7fd6d6")
const FIREWORK := Color("ffb347")
const SHOWN := 3.4 # seconds a banner stands
const REFUSED := 1.5 # and why something could not be done
const RISES := 1.3 # and what was paid out
const PLACES := ["first", "second", "third", "fourth"]
const SLOT := 50.0 # one of the formation
const ACROSS := 6 # and how many to a row

var v: Node2D
var orders := Orders.new()
var _banners: Array = [] # {text, icon, tone, t}
var _refused := {"text": "", "t": INF}
var _rises: Array = [] # {pos (tiles), text, t}
var _wave := INF # seconds since the last one came in
var _pulse := 0.0
var _tip := [] # [rect, title, text], drawn last
var _cuts := {} # picture -> the part of it that is not empty


func open() -> void:
	orders.v = v
	_banners.clear()
	_rises.clear()
	_refused.t = INF
	_wave = INF
	orders.slot = -1
	say(v.m.plan.name, "icon_lantern", Ui.TEXT)


func advance(dt: float) -> void:
	_pulse += dt
	if not _banners.is_empty():
		_banners[0].t += dt
		if _banners[0].t > SHOWN:
			_banners.pop_front()


## What answers a press goes on while the game is paused.
func answer(dt: float) -> void:
	_refused.t += dt
	_wave += dt
	for r: Dictionary in _rises:
		r.t += dt
	_rises = _rises.filter(func(r: Dictionary) -> bool: return r.t < RISES)


# --- what is said ---

func say(text: String, icon := "", tone := Ui.TEXT) -> void:
	if _banners.size() < 4 and not _banners.any(func(b: Dictionary) -> bool: return b.text == text):
		_banners.append({"text": text, "icon": icon, "tone": tone, "t": 0.0})


func warn(text: String) -> void:
	say(text, "", Ui.BAD.lightened(0.3))


## Why a press did nothing: a key of Orders.WHY, or the words themselves.
func refuse(why: String) -> void:
	_refused = {"text": Orders.WHY.get(why, why), "t": 0.0}


## Shows what was paid out over a spot of the map.
func pay(at: Vector2, copper: int, oil: int) -> void:
	var parts: Array = []
	if copper > 0:
		parts.append("+%d%s" % [copper, Ui.COPPER])
	if oil > 0:
		parts.append("+%d%s" % [oil, Ui.OIL])
	if not parts.is_empty():
		_rises.append({"pos": at, "text": " ".join(parts), "t": 0.0})


func told(e: Dictionary) -> void:
	var m: Mission = v.m
	match e.type:
		"night": say("Night %d" % e.n, "icon_moon", DUSK.lightened(0.4))
		"dawn": say("Day %d" % e.n, "icon_sun", DAY)
		"last": say("The last stand", "icon_blaze", LAST.lightened(0.2))
		"leaves": say("The Lantern is leaving", "icon_lantern", DAY)
		"lit": say("The %s beacon burns" % PLACES[e.i], "icon_blaze", DAY)
		"raid": warn("A raid on the base")
		"boss": warn("The Gravemaw climbs out")
		"bonus": say(_bonus(e.id).text, "icon_prize", DAY)
		"bonus_won":
			var b := _bonus(e.id)
			say(Words.fill(b.gift, b), "icon_prize", DAY)
			pay(m._spot(b.at), 0, b.get("oil", 0))
		"bonus_lost": say("Too late: " + _bonus(e.id).name, "icon_prize", Ui.FAINT)
		"fallen": warn("%s is down" % v._name(e.kind))
		"back": say("%s is back" % v._name(e.kind))
		"rank": say("%s: %s" % [v._name(e.kind), e.get("gear", "Promoted")], "icon_prize", DAY)
		"wave": _wave = 0.0
		"job":
			pay(e.pos, e.copper, e.oil)
			if e.what == "ready":
				say("All three powers are ready", "icon_stim", DAY)


func _bonus(id: String) -> Dictionary:
	for b: Dictionary in v.m.bonuses:
		if b.id == id:
			return b
	return {}


# --- what is pressed ---

## Runs one of this HUD's buttons; false when the action is not its own.
func tap(action: String) -> bool:
	var m: Mission = v.m
	var what := action.get_slice(":", 0)
	var rest := action.substr(what.length() + 1)
	match what:
		"power":
			v.ready_power(int(rest))
		"army":
			v._select_all()
		"group":
			v._recall(int(rest))
		"find":
			v.look_at_tile(m.lantern.pos if rest == "lantern" else m._spot(_bonus(rest).at))
		"unit":
			if not v.shifted:
				return false
			v._choose(v._chosen().filter(func(id: int) -> bool: return id != int(rest)))
		_:
			return orders.press(action)
	return true


# --- where everything is ---

func map_block() -> Rect2:
	var size := Vector2(PAD + MAP + 4 + PAD, PAD + MAP + 4 + PAD - 4)
	return Rect2(Vector2(v.screen.position.x, v.screen.end.y - size.y), size)


func card_block() -> Rect2:
	var size := Vector2(2 * PAD + Orders.COLS * (CELL + GAP) - GAP, PAD + Orders.PLACES / Orders.COLS * (CELL + GAP) - GAP + PAD - 4)
	return Rect2(v.screen.end - size, size)


func mid_block() -> Rect2:
	var from: float = map_block().end.x
	return Rect2(from, v.screen.end.y - MID_H, card_block().position.x - from, MID_H)


# --- drawing ---

func draw() -> void:
	_tip = []
	_draw_rises()
	_draw_ghost()
	_draw_banner()
	_draw_groups()
	_draw_finders()
	var blocks: Array = [map_block(), mid_block(), card_block()]
	Ui.console(v.ui, blocks, Color(v.m.who.color))
	for b: Rect2 in blocks:
		v._hits.append([b, "panel"])
	var map := Rect2(blocks[0].position + Vector2(PAD, PAD), Vector2.ONE * (MAP + 4))
	v.minimap.draw(v.ui, map)
	v._hits.append([map, "map"])
	_draw_card()
	_draw_slots()
	_draw_picked()
	_draw_objective()
	_draw_powers()
	_draw_money()
	_draw_refused()
	if v.admin:
		v._draw_admin(Vector2(v.screen.end.x - 20 - 232, v.screen.position.y + 56))
	if not _tip.is_empty() and v.mode == "":
		v._draw_tip(_tip[0], _tip[1], _tip[2])


func _note(r: Rect2, title: String, text: String) -> void:
	if v._hot(r):
		_tip = [r, title, text]


func _pic(name: String, at: Vector2, size: float, tint := Color.WHITE) -> void:
	var p := Sprites.pixel(name)
	if p != null:
		v._pixel_icon(v.ui, p, at, size, tint)


## A small picture with nothing behind it, outlined like the text beside it.
func _float_pic(name: String, at: Vector2, size: float) -> void:
	for off: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		_pic(name, at + off * Ui.P, size, Ui.INK)
	_pic(name, at, size)


## A kind's likeness in `r`: what there is of it, as big as nearly fits in whole screen pixels. What is too much goes
## off at its feet and its back, since they all face right; off both sides of a building.
func _face(kind: String, r: Rect2, tint := Color.WHITE) -> void:
	var p := Sprites.pixel(kind)
	if p == null:
		v._icon(v.ui, kind, r.get_center(), minf(r.size.x, r.size.y) * 0.8)
		return
	if not _cuts.has(p):
		var img: Image = (p as CanvasTexture).diffuse_texture.get_image()
		_cuts[p] = Rect2(img.get_used_rect()) if img != null else Rect2(Vector2.ZERO, p.get_size())
	var cut: Rect2 = _cuts[p]
	var s := Sprites.screen_scale(v.ui)
	var room := r.size * s
	var n := maxf(1.0, floorf(minf(room.x / (cut.size.x * 0.75), room.y / (cut.size.y * 0.66))))
	if room.x < cut.size.x * 0.6 and room.y < cut.size.y * 0.6:
		n = 0.5 # so little of a giant would not be known for one
	var take := (room / n).floor().min(cut.size)
	var size := take * n / s
	var at := ((r.get_center() - size / 2.0) * s).round() / s
	var from := cut.end.x - take.x if M.setup(v.m.who, kind).is_empty() else cut.position.x + floorf((cut.size.x - take.x) / 2.0)
	v.ui.draw_texture_rect_region(p, Rect2(at, size), Rect2(from, cut.position.y, take.x, take.y), tint)


# --- the top of the screen ---

## The menu, the day and what is left of it, where the mission has got to, and what to do now.
func _draw_objective() -> void:
	var m: Mission = v.m
	var ui: Node2D = v.ui
	var at: Vector2 = v.screen.position + Vector2(12, 10)
	var menu := Rect2(at, Vector2(34, 30))
	Ui.box(ui, menu, Ui.button_fill(false, v._hot(menu)), 2, Ui.INK, 2)
	for i in 3:
		ui.draw_rect(Ui.snapped_rect(Rect2(menu.position + Vector2(9, 8 + i * 3 * Ui.P), Vector2(16, Ui.P))), Ui.TEXT)
	v._hits.append([menu, "menu"])
	var tone: Color = {"day": DAY, "night": DUSK.lightened(0.45), "last": LAST.lightened(0.2)}[m.phase]
	var y := at.y + 15
	_float_pic({"day": "icon_sun", "night": "icon_moon", "last": "icon_blaze"}[m.phase], Vector2(at.x + 54, y), 22)
	var said := "The last stand" if m.phase == "last" else "%s %d" % ["Day" if m.phase == "day" else "Night", m.day]
	Ui.float_text(ui, Vector2(at.x + 74, y), said, Ui.BODY, tone, HORIZONTAL_ALIGNMENT_LEFT)
	var late: bool = m.phase == "day" and m.left < 30.0 and fmod(_pulse, 0.8) < 0.4
	Ui.float_text(ui, Vector2(at.x + 74 + Ui.text_w(said) + 14, y), Mission.time_text(maxf(0.0, m.left)), Ui.BODY, Ui.BAD.lightened(0.3) if late else Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	_draw_strip(Rect2(at + Vector2(0, 38), Vector2(WIDE, 6)))
	var task := objective()
	y = at.y + 64
	_float_pic("icon_lantern", Vector2(at.x + 9, y), 22)
	Ui.float_text(ui, Vector2(at.x + 26, y), task[0], Ui.BODY, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	v._hits.append([Rect2(at.x, y - 14, 26 + Ui.text_w(task[0]), 34), "find:lantern"])
	Ui.bar(ui, Rect2(at + Vector2(0, 80), Vector2(WIDE, 3 * Ui.P)), task[1], tone if m.phase == "last" else DAY)
	y += 38
	for b: Dictionary in m.bonuses:
		if b.state != "open":
			continue
		_float_pic("icon_prize", Vector2(at.x + 9, y), 22)
		Ui.float_text(ui, Vector2(at.x + 26, y), b.name, Ui.BODY, DAY, HORIZONTAL_ALIGNMENT_LEFT)
		var k: float = b.t / b.time if b.kind == "take" else 1.0
		if b.kind == "break":
			var foe := m.find(b.body)
			k = 1.0 - foe.hp / foe.max_hp if not foe.is_empty() else 1.0
		Ui.bar(ui, Rect2(Vector2(at.x + WIDE - 92, y - Ui.P), Vector2(92, 3 * Ui.P)), k, FIREWORK)
		var r := Rect2(at.x, y - 15, WIDE, 30)
		v._hits.append([r, "find:" + b.id])
		_note(r, b.name, "%s before dark.\n%s" % [b.text, Words.fill(b.gift, b)])
		y += 30


const WIDE := 244.0 # the strip of days and the objective's bar


## The whole mission as a strip of days and nights, and where it has got to.
func _draw_strip(r: Rect2) -> void:
	var m: Mission = v.m
	var ui: Node2D = v.ui
	var parts: Array = [] # [seconds, colour]
	var n: int = maxi(m.plan.nights.size(), m.day - (0 if m.phase == "night" else 1))
	for i in n:
		parts.append([float(m.plan.days[mini(i, m.plan.days.size() - 1)]), DAY])
		parts.append([float(Plot.night_of(m, i + 1).time), DUSK])
	parts.append([90.0, DAY])
	parts.append([float(m.plan.lantern.burn), LAST])
	var here := parts.size() - 1 if m.phase == "last" else mini((m.day - 1) * 2 + int(m.phase == "night"), parts.size() - 2)
	var all := 0.0
	for p: Array in parts:
		all += p[0]
	var x := r.position.x
	for i in parts.size():
		var w: float = parts[i][0] / all * r.size.x
		var b := Rect2(x, r.position.y, w - Ui.P, r.size.y)
		Ui.bar(ui, b, 1.0 if i < here else 0.0, (parts[i][1] as Color).darkened(0.45))
		if i > here:
			ui.draw_rect(Ui.snapped_rect(b.grow(-Ui.P)), Color(parts[i][1], 0.45))
		elif i == here:
			ui.draw_rect(Ui.snapped_rect(b), Color(parts[i][1], 0.45))
			Ui.bar(ui, b, clampf(m.spent / parts[i][0], 0.0, 1.0), parts[i][1])
		x += w


## What the Lantern is to do now, in a few words, and how far along it is.
func objective() -> Array:
	var m: Mission = v.m
	if m.phase == "last":
		return ["Burn the Wound shut", m.burnt / float(m.plan.lantern.burn)]
	if m.phase == "night":
		return ["Defend the Lantern", 1.0 - m.left / float(Plot.night_of(m, m.day).time)]
	var from := 0.0
	var i := Plot.beacons_lit(m)
	if i > 0:
		from = m.beacons[i - 1].dock
	var to := Plot.goal_way(m)
	var k: float = (m.lantern.way - from) / maxf(1.0, to - from)
	if m.lantern.rests:
		return ["Prepare for the night", 1.0]
	if not m.lantern.rolling:
		return ["The Lantern leaves in %s" % Mission.time_text(Plot.leaves_in(m)), m.spent / maxf(1.0, m.spent + Plot.leaves_in(m))]
	return ["Guard it to the %s beacon" % PLACES[i] if i < m.beacons.size() else "Guard it to the Wound", k]


## The commander's three powers, and the souls that pay for them.
func _draw_powers() -> void:
	var m: Mission = v.m
	var ui: Node2D = v.ui
	var n: int = m.who.powers.size()
	var souls: bool = m.who.has("souls")
	var w := n * CELL + (n - 1) * 8
	var at := Vector2(roundf(v.screen.get_center().x - w / 2.0), v.screen.position.y + 10)
	for i in n:
		var p: Dictionary = m.who.powers[i]
		var r := Rect2(at + Vector2(i * (CELL + 8), 0), Vector2.ONE * CELL)
		var why := Powers.bar(m, i)
		var lit: bool = v.mode == "power" and v.picked_power == i
		Ui.box(ui, r, Ui.CARD.lerp(Color(m.who.color), 0.45) if lit else Ui.button_fill(false, v._hot(r), why == ""), 2, Color(m.who.color) if why == "" else Ui.INK, 2 if why == "" else 1)
		var pic := Rect2(r.position + Vector2(4, 4), Vector2(CELL - 8, CELL - (16 if souls else 8)))
		if p.has("kind"):
			_face(p.kind, pic)
		else:
			_pic(p.icon, pic.get_center(), 28 if souls else 32)
		if why != "":
			ui.draw_rect(Ui.snapped_rect(pic), Color(Ui.CARD, 0.5))
		if m.waits[i] > 0.0 and p.get("cd", 0) > 2.0:
			var k := clampf(m.waits[i] / maxf(p.cd, p.get("first", 0.0) if m.clock < p.get("first", 0.0) else p.cd), 0.0, 1.0)
			_shade(r, k)
			Ui.float_text(ui, r.get_center(), str(ceili(m.waits[i])) if m.waits[i] < 100 else Mission.time_text(m.waits[i]), Ui.BODY, Color.WHITE)
		Ui.float_text(ui, r.position + Vector2(9, 11), "ZXC"[i], Ui.TINY, Ui.TEXT)
		if p.id == "relight" and not m.husks.is_empty(): # how many lie there
			Ui.float_text(ui, r.end - Vector2(9, 10), str(m.husks.size()), Ui.BODY, DAY)
		if souls:
			Ui.text(ui, r.position + Vector2(CELL / 2.0, CELL - 9), str(p.souls), Ui.TINY, TEAL if why != "souls" else Ui.BAD.lightened(0.2))
		v._hits.append([r, "power:%d" % i])
		_note(r, "%s  (%s)" % [p.name, "ZXC"[i]], Words.fill(p.text, p) + "\n" + ("%d souls." % p.souls if souls else "Every %d s." % p.cd))
	if souls:
		var bar := Rect2(at + Vector2(0, CELL + 8), Vector2(w, 3 * Ui.P))
		Ui.bar(ui, bar, m.souls / float(m.who.souls.max), TEAL)
		_float_pic("icon_spirit", Vector2(bar.get_center().x - 12, bar.end.y + 13), 14)
		Ui.float_text(ui, Vector2(bar.get_center().x + 2, bar.end.y + 13), str(int(m.souls)), Ui.BODY, TEAL, HORIZONTAL_ALIGNMENT_LEFT)


## A button's shade while it recharges, from the top.
func _shade(r: Rect2, k: float) -> void:
	var dim := Ui.snapped_rect(r).grow(-Ui.P)
	v.ui.draw_rect(Rect2(dim.position, Vector2(dim.size.x, snappedf(dim.size.y * clampf(k, 0.0, 1.0), Ui.P))), Color(0, 0, 0, 0.55))


## Copper and oil, and under each what comes in a second.
func _draw_money() -> void:
	var m: Mission = v.m
	var gain := Works.income(m)
	var at := Vector2(v.screen.end.x - 16, v.screen.position.y + 24)
	var x := at.x
	for part: Array in [["%s%d" % [Ui.OIL, m.oil], TEAL, gain.oil], ["%s%d" % [Ui.COPPER, m.copper], Ui.TEXT, gain.copper]]:
		Ui.float_text(v.ui, Vector2(x, at.y), part[0], Ui.BODY, part[1], HORIZONTAL_ALIGNMENT_RIGHT)
		Ui.float_text(v.ui, Vector2(x, at.y + 19), "+%s/s" % Words.num(part[2]), Ui.TINY, part[1].darkened(0.2), HORIZONTAL_ALIGNMENT_RIGHT)
		x -= maxf(Ui.text_w(part[0]), 66.0) + 18
	_note(Rect2(x + 18, at.y - 14, at.x - x - 18, 42), "Copper and oil", "What there is, and what the Miners and Pumps\nbring in a second.")


# --- over the game ---

## By a building in the hand: what a miner would bring, whether a house counts twice, how many a hall would lift.
func _draw_ghost() -> void:
	if v.mode != "place" or v.ghost.is_empty():
		return
	var e: Dictionary = M.setup(v.m.who, v.picked_kind)
	var said := ""
	var tone: Color = Ui.TEXT
	match e.of:
		"node":
			said = "+%s%s" % [String.num(e.load / e.every * (1.0 + v.ghost.more), 2), Ui.COPPER if e.digs == "copper" else Ui.OIL]
			tone = DAY if v.ghost.more > 0.0 else Ui.TEXT
		"house":
			said = "×2" if v.ghost.more > 0.0 else ""
			tone = DAY
		"gun":
			said = "+%d%%" % roundi(v.ghost.more * 100.0) if v.ghost.more > 0.0 else ""
			tone = DAY
		"hall":
			said = "×%d" % v.ghost.lifts.size() if e.has("ring") and e.ring.on != "dead" else ""
	if said != "" and v.ghost.ok:
		Ui.float_text(v.ui, v.hud_at_tile(v.ghost.at - Vector2(0, e.wide * 0.5 + {"node": 0.7, "gun": 0.7, "house": 1.0, "hall": 1.3}[e.of])), said, Ui.BODY, tone)


func _draw_rises() -> void:
	for r: Dictionary in _rises:
		var k: float = r.t / RISES
		Ui.float_text(v.ui, v.hud_at_tile(r.pos) - Vector2(0, 24 + 34 * k), r.text, Ui.BODY, Color(Ui.TEXT, 1.0 - k * k))


func _draw_banner() -> void:
	if _banners.is_empty() or v.sim.over():
		return
	var b: Dictionary = _banners[0]
	var fade := clampf(minf(b.t * 6.0, (SHOWN - b.t) * 2.0), 0.0, 1.0)
	var size := Ui.HEAD if Ui.text_w(b.text, Ui.HEAD) < v.screen.size.x - 560.0 else Ui.BODY
	var icon := 44.0 if b.icon != "" else 0.0
	var at := Vector2(v.screen.get_center().x - (Ui.text_w(b.text, size) + icon) / 2.0, v.screen.position.y + 136 - 10.0 * (1.0 - fade))
	if b.icon != "" and fade > 0.5:
		_float_pic(b.icon, at + Vector2(14, 0), 28)
	Ui.float_text(v.ui, at + Vector2(icon, 0), b.text, size, Color(b.tone, fade), HORIZONTAL_ALIGNMENT_LEFT)


## Just over the console, where the eye is after a press.
func _draw_refused() -> void:
	if _refused.t < REFUSED:
		var mid := mid_block()
		Ui.float_text(v.ui, Vector2(mid.get_center().x, mid.position.y - 48), _refused.text, Ui.BODY, Color(Ui.BAD.lightened(0.45), minf(1.0, (REFUSED - _refused.t) * 4.0)))


# --- what stands on the console ---

## A tab for each control group in use: its number, its first kind and how many.
func _draw_groups() -> void:
	var mid := mid_block()
	var x := mid.position.x + 22
	var used: Array = v.groups.keys()
	used.sort()
	for n: int in used:
		var ids: Array = v.groups[n].filter(func(id: int) -> bool: return not v.m.find(id).is_empty())
		if ids.is_empty():
			continue
		var r := Rect2(x, mid.position.y - 28, 66, 34)
		var on: bool = ids == v._chosen()
		Ui.box(v.ui, r, Ui.CARD.lerp(Ui.ACCENT, 0.4) if on else Ui.button_fill(false, v._hot(r)), 2, Ui.INK, 1)
		Ui.text(v.ui, r.position + Vector2(9, 14), str(n), Ui.TINY, DAY)
		_face(v.kinds_of(ids)[0].trim_prefix("site:"), Rect2(r.position + Vector2(16, 3), Vector2(26, 24)))
		Ui.text(v.ui, r.position + Vector2(60, 14), str(ids.size()), Ui.TINY, Ui.TEXT, HORIZONTAL_ALIGNMENT_RIGHT)
		v._hits.append([Rect2(r.position, Vector2(r.size.x, 28)), "group:%d" % n])
		x += 70


## Over the small map: the army.
func _draw_finders() -> void:
	var army: int = v.m.units.filter(func(u: Dictionary) -> bool: return not u.has("expires")).size()
	if army > 0:
		_finder(map_block().position + Vector2(8, -46), "army", "F2", "icon_army", army, Ui.INK, "Every troop")


func _finder(at: Vector2, action: String, key: String, icon: String, n: int, edge: Color, title: String) -> void:
	var r := Rect2(at, Vector2(66, 38))
	Ui.box(v.ui, r, Ui.button_fill(false, v._hot(r)), 2, edge, 2)
	_pic(icon, r.position + Vector2(30, 18), 28)
	Ui.float_text(v.ui, r.position + Vector2(5, 9), key, Ui.TINY, Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT)
	Ui.text(v.ui, r.position + Vector2(61, 26), str(n), Ui.TINY, Ui.TEXT if edge == Ui.INK else edge, HORIZONTAL_ALIGNMENT_RIGHT)
	v._hits.append([r, action])
	_note(r, "%s  (%s)" % [title, key], "")


# --- the command card ---

func _draw_card() -> void:
	var box := card_block()
	var from := box.position + Vector2(PAD, PAD)
	for i in Orders.PLACES:
		Ui.slot(v.ui, _place(from, i), Ui.INK, Ui.CARD.darkened(0.14))
	for b: Dictionary in orders.buttons():
		var r := _place(from, b.place)
		_draw_button(r, b)
		v._hits.append([r, b.action])
		if v._hot(r):
			var t := orders.tip(b)
			_tip = [Rect2(r.position.x, box.position.y, r.size.x, 0), t[0], t[1]] # over the card, so it hides no button


func _place(from: Vector2, i: int) -> Rect2:
	return Rect2(from + Vector2(i % Orders.COLS, i / Orders.COLS) * (CELL + GAP), Vector2.ONE * CELL)


func _draw_button(r: Rect2, b: Dictionary) -> void:
	var ui: Node2D = v.ui
	var m: Mission = v.m
	var on: bool = b.why == ""
	var hot: bool = v._hot(r)
	Ui.box(ui, r, Ui.CARD.lerp(Ui.ACCENT, 0.4) if b.lit else Ui.button_fill(false, hot, on), 2, Ui.ACCENT if b.lit or on and hot else Ui.INK, -1 if b.lit else 2 if on else 1)
	if b.fill > 0.0:
		var inner := Ui.snapped_rect(r).grow(-Ui.P)
		var h := snappedf(inner.size.y * clampf(b.fill, 0.0, 1.0), Ui.P)
		ui.draw_rect(Rect2(Vector2(inner.position.x, inner.end.y - h), Vector2(inner.size.x, h)), Color(Ui.ACCENT, 0.5))
	var priced: bool = b.copper > 0 or b.oil > 0
	var pic := Rect2(r.position + Vector2(4, 3), Vector2(CELL - 8, CELL - (17 if priced else 8)))
	if b.has("kind"):
		_face(b.kind, pic)
	elif Sprites.pixel(b.icon) != null:
		_pic(b.icon, pic.get_center(), 28 if priced else 32, Color(1, 1, 1, 0.6) if b.key == KEY_NONE else Color.WHITE)
	elif b.has("glyph"):
		var t := Fluent.texture(b.glyph, 30 * Sprites.screen_scale(ui))
		if t != null:
			ui.draw_texture_rect(t, Rect2(pic.get_center() - Vector2(15, 15), Vector2(30, 30)), false)
	if not on and (b.n == 0 or b.why == "most"):
		ui.draw_rect(Ui.snapped_rect(pic), Color(Ui.CARD, 0.55))
	if b.wait > 0.0:
		_shade(r, b.wait)
	if b.key != KEY_NONE:
		Ui.float_text(ui, r.position + Vector2(6, 11), Orders.key_text(b.key), Ui.TINY, Ui.TEXT if on else Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT)
	if priced:
		var cost: Array = []
		if b.copper > 0:
			cost.append([str(b.copper), Ui.TEXT if m.copper >= b.copper else Ui.BAD.lightened(0.25)])
		if b.oil > 0:
			cost.append([str(b.oil), TEAL if m.oil >= b.oil else Ui.BAD.lightened(0.25)])
		var w := 0.0
		for c: Array in cost:
			w += Ui.text_w(c[0], Ui.TINY)
		var gap := minf(8.0, CELL - 4 - w) if cost.size() > 1 else 0.0
		w += gap
		var x := r.get_center().x - w / 2.0
		for c: Array in cost:
			Ui.text(ui, Vector2(x, r.end.y - 10), c[0], Ui.TINY, c[1], HORIZONTAL_ALIGNMENT_LEFT)
			x += Ui.text_w(c[0], Ui.TINY) + gap
	if b.n > 0:
		_badge(Vector2(r.end.x - 3, r.position.y + 3), b.n)


## A count in a small box, by its upper right corner.
func _badge(at: Vector2, n: int) -> void:
	var w := maxf(16.0, Ui.text_w(str(n), Ui.TINY) + 8)
	var r := Rect2(at.x - w, at.y, w, 16)
	Ui.box(v.ui, r, Ui.ACCENT, 1, Ui.INK, 0)
	Ui.text(v.ui, r.get_center(), str(n), Ui.TINY, Color.WHITE)


# --- the slots ---

## Over the command card, whatever is selected: everybody who comes with the next wave, slot by slot, and how soon.
func _draw_slots() -> void:
	var m: Mission = v.m
	var ui: Node2D = v.ui
	var row := Slots.row(m)
	var cols := mini(ACROSS, row.size())
	var lines := ceili(row.size() / float(ACROSS))
	var size := Vector2(maxi(cols, 4) * (SLOT + GAP) - GAP + 16, lines * (SLOT + GAP) - GAP + 34)
	var card := card_block()
	var box := Rect2(Vector2(card.end.x - 8, card.position.y - 12) - size, size)
	Ui.box(ui, box, Ui.CARD, 2, DAY if _wave < 0.35 else Ui.INK, 2)
	v._hits.append([box, "panel"])
	var every := Slots.every(m)
	var full: bool = not m.who.has("gang") and Slots.room(m) == 0
	Ui.text(ui, box.position + Vector2(8, 13), "Wave", Ui.TINY, Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT)
	Ui.text(ui, Vector2(box.end.x - 8, box.position.y + 13), "Full" if full else "%d s" % ceili(m.core.wave), Ui.TINY, DAY if full else Ui.TEXT, HORIZONTAL_ALIGNMENT_RIGHT)
	Ui.bar(ui, Rect2(box.position + Vector2(48, 10), Vector2(size.x - 48 - 46, 3 * Ui.P)), clampf(1.0 - m.core.wave / every, 0.0, 1.0), DAY)
	_note(Rect2(box.position, Vector2(size.x, 24)), "The next wave", "Every %s s the whole row comes in, for nothing.\n%s" % [Words.num(every), m.who.slots.text] + ("\nThe army is full: %d troops." % M.ARMY if full else ""))
	for i in row.size():
		var r := Rect2(box.position + Vector2(8, 26) + Vector2(i % ACROSS, i / ACROSS) * (SLOT + GAP), Vector2.ONE * SLOT)
		_draw_slot(r, i, row[i])
		v._hits.append([r, "slot:%d" % i])
		if v._hot(r):
			var t := orders.slot_tip(i, row[i])
			_tip = [Rect2(r.position.x, box.position.y, r.size.x, 0), t[0], t[1]]


func _draw_slot(r: Rect2, i: int, o: Dictionary) -> void:
	var m: Mission = v.m
	var ui: Node2D = v.ui
	var strong: bool = o.power > 0.0 or o.more > 0.0 or o.up > 0
	var on: bool = orders.picking() and orders.slot == i
	Ui.slot(ui, r, Ui.ACCENT if on or v._hot(r) else DAY if strong else Ui.INK, Ui.EMPTY.lerp(DAY, 0.16) if strong else Ui.EMPTY)
	var foot := r.end - Vector2(4, 8)
	if o.kind != "":
		var g := Works.outlaw(m, o.kind) if m.who.has("gang") else {}
		var out: bool = o.shut or m.who.has("gang") and o.kind != Slots.JOB and (g.is_empty() or g.id == -1)
		var tint := Color(1, 1, 1, 0.4 if out else 1.0)
		if o.kind == Slots.JOB:
			_pic(m.who.job.icon, r.get_center(), 28)
		else:
			_face(o.kind, r.grow(-4), tint)
		if not g.is_empty():
			var need := Slots.lesson(m, g)
			if need > 0.0:
				Ui.bar(ui, Rect2(r.position + Vector2(4, r.size.y - 7), Vector2(r.size.x - 8, 2 * Ui.P)), g.xp / need, DAY)
			for k in g.rank - 1 + int(g.get("gear", false)):
				Ui.box(ui, Rect2(r.end.x - 11 - k * 9, r.position.y + 4, 8, 8), DAY, 0, Ui.INK, 0)
			if g.id == -1 and g.back > 0.0:
				Ui.float_text(ui, r.get_center(), str(ceili(g.back)), Ui.BODY, Ui.TEXT)
		elif not m.who.has("gang"):
			if absf(o.n - 1.0) > 0.01:
				Ui.float_text(ui, foot, "×" + Words.num(snappedf(o.n, 0.1)), Ui.TINY, Ui.TEXT, HORIZONTAL_ALIGNMENT_RIGHT)
			if o.power > 0.0:
				Ui.float_text(ui, Vector2(foot.x, r.position.y + 9), "+%d%%" % roundi(o.power * 100.0), Ui.TINY, DAY, HORIZONTAL_ALIGNMENT_RIGHT)
			for k in int(o.up):
				Ui.box(ui, Rect2(r.position.x + 4 + k * 9, r.position.y + 4, 8, 8), DAY, 0, Ui.INK, 0)
	elif m.who.slots.has("fuel") and i > 0:
		_pic("icon_blaze", r.get_center(), 22, Color(1, 1, 1, 0.6))
	Ui.float_text(ui, Vector2(r.position.x + 5, r.position.y + 9 if m.who.has("gang") else foot.y), str(i + 1), Ui.TINY, Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT)


# --- what is selected ---

func _draw_picked() -> void:
	var m: Mission = v.m
	var mid := mid_block()
	var wide := minf(mid.size.x - 2 * PAD, 640.0)
	v.card.seat = Rect2(roundf(mid.get_center().x - wide / 2.0), mid.position.y + 4, wide, MID_H - 4)
	var all: Array = v._chosen()
	if all.size() > 1:
		_draw_many()
	elif all.size() == 1:
		var x := m.find(all[0])
		if x.has("of"):
			_house_card(x)
		elif x.has("rank"):
			v.card.unit(x)
		elif not x.is_empty():
			v.card.turret(x) # a piece of a wall
	elif v.watched <= v.CRYSTAL - 10:
		_beacon_card(v.CRYSTAL - 10 - v.watched)
	elif v.watched != v.NOTHING:
		v._draw_selection() # a zombie
	else:
		_house_card(m.core) # whose card the buttons are


## Several: a tile for each, those the command card is about with a bright rim, on pages when there are many.
func _draw_many() -> void:
	var m: Mission = v.m
	var mid := mid_block()
	var kinds: Array = v.kinds_in()
	var lead: String = v._lead_now()
	var all: Array = v._chosen().map(func(id: int) -> Dictionary: return m.find(id)).filter(func(x: Dictionary) -> bool: return not x.is_empty())
	var order := {}
	for i in kinds.size():
		order[kinds[i]] = i
	all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return [order[v.sort_of(a)], a.id] < [order[v.sort_of(b)], b.id])
	var cols := int((mid.size.x - 2 * PAD - 34) / (TILE.x + GAP))
	var pages := ceili(all.size() / float(cols * 2))
	v._page = clampi(v._page, 0, maxi(0, pages - 1))
	if pages > 1:
		var from := clampi(v._page - 2, 0, maxi(0, pages - 5))
		for i in mini(pages, 5):
			var r := Rect2(mid.position + Vector2(PAD, 12 + i * 25), Vector2(24, 22))
			var on: bool = from + i == v._page
			Ui.box(v.ui, r, Ui.button_fill(on, v._hot(r)), 1, Ui.INK, 1)
			Ui.text(v.ui, r.get_center(), str(from + i + 1), Ui.TINY, Color.WHITE if on else Ui.MUTED)
			v._hits.append([r, "page:%d" % (from + i)])
	var shown := all.slice(v._page * cols * 2, (v._page + 1) * cols * 2)
	var rows := 2 if shown.size() > cols or pages > 1 else 1
	var w := (cols if rows > 1 else shown.size()) * (TILE.x + GAP) - GAP
	var at := Vector2(roundf(mid.get_center().x - w / 2.0 + (17 if pages > 1 else 0)), mid.position.y + roundf((MID_H + 6 - rows * (TILE.y + GAP) + GAP) / 2.0))
	for i in shown.size():
		var x: Dictionary = shown[i]
		var r := Rect2(at + Vector2((i % cols) * (TILE.x + GAP), (i / cols) * (TILE.y + GAP)), TILE)
		_draw_tile(r, x, kinds.size() > 1 and v.sort_of(x) == lead)
		v._hits.append([r, "unit:%d" % x.id])
		if v._hot(r):
			_tip = [Rect2(r.position.x, mid.position.y, r.size.x, 0), _name(x), Words.desc(x.kind) if x.has("rank") else orders.says(x.kind) if M.setup(m.who, x.kind).has("of") else ""]


func _name(x: Dictionary) -> String:
	return "The Lantern" if x.get("of", "") == "lantern" else M.setup(v.m.who, x.kind).name if x.has("of") else v._name(x.kind) if x.has("rank") else v.card.turret_name(x)


func _draw_tile(r: Rect2, x: Dictionary, leads: bool) -> void:
	var ui: Node2D = v.ui
	Ui.slot(ui, r, Ui.ACCENT if v._hot(r) else DAY if leads else Ui.INK, Ui.EMPTY.lightened(0.06) if leads else Ui.EMPTY)
	var house: bool = x.has("of") and (x.of == "core" or x.built < 1.0)
	_face(x.kind, Rect2(r.position + Vector2(3, 3), Vector2(r.size.x - 6, r.size.y - (24 if house else 15))), Color(1, 1, 1, 0.6) if x.get("built", 1.0) < 1.0 else Color.WHITE)
	var k: float = x.hp / x.max_hp
	Ui.bar(ui, Rect2(r.position + Vector2(5, r.size.y - 10), Vector2(r.size.x - 10, 2 * Ui.P)), k, _health(k))
	if house:
		var done: float = x.built if x.built < 1.0 else clampf(1.0 - v.m.core.wave / Slots.every(v.m), 0.0, 1.0)
		Ui.bar(ui, Rect2(r.position + Vector2(5, r.size.y - 18), Vector2(r.size.x - 10, 2 * Ui.P)), done, FIREWORK if x.built < 1.0 else Ui.ACCENT.lightened(0.25))


func _health(k: float) -> Color:
	return v.SELECT if k > 0.5 else v.AMBER if k > 0.25 else Ui.BAD


## One building of ours: its card, and beside it what it has on order or how far it has been built.
func _house_card(t: Dictionary) -> void:
	var m: Mission = v.m
	var e := M.setup(v.m.who, t.kind)
	var fx: Array = []
	var stats: Array = []
	var says := ""
	var desc: String = e.get("desc", "")
	match t.of:
		"lantern":
			says = "Stays till morning" if t.rests else "Rolling" if t.rolling else "Leaves in %s" % Mission.time_text(Plot.leaves_in(m)) if m.phase == "day" else "Burning" if m.phase == "last" else "Stays till morning"
			stats = [["Light", Words.num(m.plan.lantern.light) + " tiles"], ["Speed", Words.num(m.plan.lantern.speed)], ["Armor", Words.num(t.armor)]]
			desc = "Lose it and the mission is lost. It mends at a beacon."
			if t.has("fire"):
				fx.append(v.card._fx("Burning oil", "Burns zombies within %s tiles for %s damage a second." % [Words.num(t.fire.radius), Words.num(t.fire.dps)], 1, -1.0, "%s/s" % Words.num(t.fire.dps)))
		"core":
			var gain := Works.income(m)
			says = "%d Miners, %d Pumps" % [Works.count(m, m.who.nodes.copper), Works.count(m, m.who.nodes.oil)]
			stats = [["Damage", Words.num(M.CORE_GUN.dmg)], ["Range", Words.num(M.CORE_GUN.range)], ["Copper", "+%s/s" % Words.num(gain.copper)]]
			stats.append(["Slots", "%d/%d" % [Slots.count(m), t.slots.size()]])
			desc = m.who.slots.text + "\nLose the base and the mission is lost. Right-click to say where new troops gather."
			if m.known.has("weapons"):
				fx.append(v.card._fx("Damage", "Every troop of yours deals this much more damage.", 1, -1.0, "+%d%%" % roundi(m.known.weapons * M.upgrade(m.who, "weapons").all.dmg * 100.0)))
		"node":
			says = "%s %s a second" % [String.num(Works.yields(m, t), 2), e.digs]
			stats = [["Armor", Words.num(t.armor)]]
			desc = "Every one there is makes the next dearer."
		"house":
			var n := Works.opens(m, t.kind, t.lift.more)
			says = "%d slot%s%s" % [n, "" if n == 1 else "s", ": " + ", ".join(e.faces.map(orders.name_of)) if not e.faces.is_empty() else ""] if n > 0 else ", ".join(e.faces.map(orders.name_of))
			if desc == "" and Slots.bonus(m, e.faces[0] if not e.faces.is_empty() else "") > 0.0:
				desc = "%d%% more of them come, for all houses like this past the first." % roundi(Slots.bonus(m, e.faces[0]) * 100.0)
			stats = [["Armor", Words.num(t.armor)]]
		"hall":
			says = "The only one"
			stats = [["Armor", Words.num(t.armor)]]
			if e.has("ring"):
				stats.append(["Range", Words.num(e.ring.reach)])
				if e.ring.on != "dead":
					says = "Lifts %d %s in its range" % [v.lifted(e, t.pos).size(), {"node": "miners and pumps", "house": "houses", "gun": "guns"}[e.ring.on]]
		"gun":
			var s: Dictionary = D.TURRETS.get(t.kind, {})
			if not s.is_empty():
				says = "%s damage%s" % [Words.num((s.dps if s.has("dps") else s.dmg) * m.turret_power(t)), "/s" if s.has("dps") else ""]
				stats = [["Rate", Words.num(s.rate) + "/s"]] if s.has("rate") else []
				stats.append(["Range", Words.num(s.range)])
				if s.has("splash"):
					stats.append(["Splash", Words.num(s.splash)])
				desc = Words.fill(Words.TURRET[t.kind], {"turret": t.kind})
	if t.has("lift") and t.lift.more + t.lift.rank > 0.0:
		var by: Array = Works.standing(m, "hall").filter(func(h: Dictionary) -> bool: return M.setup(v.m.who, h.kind).get("ring", {}).get("on", "") == t.of and Works.in_ring(m, h.kind, h.pos, t.pos))
		for h: Dictionary in by:
			var ring: Dictionary = M.setup(v.m.who, h.kind).ring
			fx.append(v.card._fx(M.setup(v.m.who, h.kind).name, M.setup(v.m.who, h.kind).desc, 1, -1.0, "×2" if t.of == "house" else "+%d%%" % roundi(ring.more * 100.0)))
	var beside: bool = t.built < 1.0
	if t.built < 1.0:
		says = "%d%% built" % int(t.built * 100.0)
	if beside:
		var mid := mid_block()
		var wide := minf(mid.size.x - 2 * PAD, 372.0 + ASIDE_W)
		v.card.seat = Rect2(roundf(mid.get_center().x - wide / 2.0), v.card.seat.position.y, wide - ASIDE_W, v.card.seat.size.y)
	v.card._draw(t, _name(t), says, stats, ["Structure"], fx, desc, Ui.INK)
	if beside:
		var at: Vector2 = Vector2(v.card.seat.end.x, v.card.seat.position.y)
		Ui.text(v.ui, at + Vector2(0, 20), "Being built", Ui.BODY, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
		_progress(at + Vector2(0, 36), t.built, (1.0 - t.built) * t.time, FIREWORK)


const ASIDE_W := 270.0


## A bar with the seconds left at its end.
func _progress(at: Vector2, k: float, left: float, col: Color) -> void:
	Ui.bar(v.ui, Rect2(at, Vector2(ASIDE_W - 40, 4 * Ui.P)), k, col)
	Ui.text(v.ui, at + Vector2(ASIDE_W - 4, 4), "%d s" % ceili(left), Ui.TINY, Ui.MUTED, HORIZONTAL_ALIGNMENT_RIGHT)


func _beacon_card(i: int) -> void:
	var b: Dictionary = v.m.beacons[i]
	v.card._draw({"kind": "beacon"}, "The %s beacon" % PLACES[i], "It lights the ground: build here." if b.lit else "Dark, until the Lantern gets here.",
		[["Light", Words.num(b.light) + " tiles"]], ["Structure"], [], "Troops and buildings nobody hurts mend in its light.", Ui.INK)


# --- the end ---

func draw_end() -> void:
	var m: Mission = v.m
	var ui: Node2D = v.ui
	var won: bool = m.state == "won"
	ui.draw_rect(v.screen, Color(Ui.BG, 0.78))
	v._hits.append([v.screen, "modal"])
	var c: Vector2 = v.screen.get_center()
	var box := Rect2(c - Vector2(260, 160), Vector2(520, 320))
	Ui.panel(ui, box)
	Ui.text(ui, Vector2(c.x, box.position.y + 46), "The Wound is shut" if won else "The Lantern is out" if m.lantern.hp <= 0.0 else "The base has fallen", Ui.HEAD, DAY if won else Ui.TEXT)
	Ui.text(ui, Vector2(c.x, box.position.y + 80), "%s, %s" % [m.who.name, M.LEVELS[m.level].name], Ui.BODY, Ui.MUTED)
	var rows := [["Time", Mission.time_text(m.clock)], ["Zombies", str(m.kills)], ["Beacons", "%d/%d" % [Plot.beacons_lit(m), m.beacons.size()]]]
	for i in rows.size():
		var y := box.position.y + 118 + i * 28
		Ui.text(ui, Vector2(c.x - 14, y), rows[i][0], Ui.BODY, Ui.MUTED, HORIZONTAL_ALIGNMENT_RIGHT)
		Ui.text(ui, Vector2(c.x + 14, y), rows[i][1], Ui.BODY, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	for i in m.bonuses.size():
		var got: bool = m.bonuses[i].state == "won"
		_pic("icon_prize", Vector2(c.x + (i - (m.bonuses.size() - 1) / 2.0) * 40, box.position.y + 212), 30, Color.WHITE if got else Color(0, 0, 0, 0.45))
	v._button(Rect2(Vector2(c.x - 208, box.end.y - 74), Vector2(200, 54)), "Again", "restart", true)
	v._button(Rect2(Vector2(c.x + 8, box.end.y - 74), Vector2(200, 54)), "Leave", "leave")
