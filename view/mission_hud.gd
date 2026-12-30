extends RefCounted
## A match's screen. Along the bottom one console: the land as a strip with both armies under it, what is selected, and the
## command card (mission_orders.gd), with whom the houses send over it. Everything at the top is text straight over the
## game: the clock between the two bases' health, and the money on the right. It only reads the match (`v.m`, `v.m.rival`).

const Ui := preload("res://view/ui.gd")
const Motion := preload("res://view/motion.gd")
const Sound := preload("res://view/sound.gd")
const Sprites := preload("res://view/sprites.gd")
const Fluent := preload("res://view/fluent.gd")
const Words := preload("res://view/words.gd")
const D := preload("res://sim/squad_defs.gd")
const M := preload("res://sim/mission_defs.gd")
const Works := preload("res://sim/mission_works.gd")
const Mission := preload("res://sim/mission.gd")
const Orders := preload("res://view/mission_orders.gd")

const PAD := 12.0 # from the console's edge to what is in it
const MAP_W := 316.0
const CELL := 50.0 # a button of the command card
const GAP := 4.0
const MID_H := 148.0
const TILE := Vector2(50, 58) # one of several selected
const DAY := Color("f2bf45")
const BUILDING := Color("ffb347")
const SHOWN := 3.4 # seconds a banner stands
const REFUSED := 1.5 # and why something could not be done
const RISES := 1.3 # and what was paid out
const ACROSS := 4 # kinds to a row over the command card
const FACE := 32.0 # one kind of an army in the small rows
const EDGE := 0.07 # the padding of a portrait, to its frame

var v: Node2D
var orders := Orders.new()
var _banners: Array = [] # {text, icon, tone, t}
var _refused := {"text": "", "t": INF}
var _rises: Array = [] # {pos (tiles), text, t}
var _paid := INF # seconds since the last payday
var _tip := [] # [rect, title, text], drawn last
var _cuts := {} # picture -> the part of it that is not empty
var _faces := {} # [picture, size] -> that part at so many screen pixels


func open() -> void:
	orders.v = v
	_banners.clear()
	_rises.clear()
	_refused.t = INF
	_paid = INF
	say("%s against %s" % [v.m.who.name, v.m.rival.who.name], "", Ui.TEXT)


func advance(dt: float) -> void:
	if not _banners.is_empty():
		_banners[0].t += dt
		if _banners[0].t > SHOWN:
			_banners.pop_front()


## What answers a press goes on while the game is paused.
func answer(dt: float) -> void:
	_refused.t += dt
	_paid += dt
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
	Sound.play("dull")


## Shows what was paid out over a spot of the map.
func pay(at: Vector2, n: int) -> void:
	if n > 0:
		_rises.append({"pos": at, "text": "+%d%s" % [n, Ui.COPPER], "t": 0.0})


func told(e: Dictionary) -> void:
	match e.type:
		"fallen": warn("%s is down" % v._name(e.kind))
		"back": say("%s is back" % v._name(e.kind))
		"payday":
			_paid = 0.0
		"bounty":
			pay(e.pos, e.n)
		"late": warn("Hold the middle, or your base falls")
		"tier": say("Tier %d" % e.n, "icon_rank", DAY)


# --- what is pressed ---

## Runs one of this HUD's buttons; false when the action is not its own.
func tap(action: String) -> bool:
	var rest := action.substr(action.find(":") + 1)
	match action.get_slice(":", 0):
		"group":
			v._recall(int(rest))
		"makers":
			v._take(makers(rest))
		"unit":
			if not v.shifted:
				return false
			v._choose(v._chosen().filter(func(id: int) -> bool: return id != int(rest)))
		_:
			return orders.press(action)
	return true


## Our houses that send this kind.
func makers(kind: String) -> Array:
	return v.m.turrets.filter(func(t: Dictionary) -> bool: return t.get("makes", "") == kind).map(func(t: Dictionary) -> int: return t.id)


# --- where everything is ---

func map_block() -> Rect2:
	var size := Vector2(PAD + MAP_W + PAD, MID_H)
	return Rect2(Vector2(v.screen.position.x, v.screen.end.y - size.y), size)


func card_block() -> Rect2:
	var size := Vector2(2 * PAD + Orders.COLS * (CELL + GAP) - GAP, MID_H)
	return Rect2(v.screen.end - size, size)


func mid_block() -> Rect2:
	var from: float = map_block().end.x
	return Rect2(from, v.screen.end.y - MID_H, card_block().position.x - from, MID_H)


# --- drawing ---

func draw() -> void:
	_tip = []
	_draw_rises()
	_draw_banner()
	_draw_groups()
	var blocks: Array = [map_block(), mid_block(), card_block()]
	Ui.console(v.ui, blocks, Color(v.m.who.color))
	for b: Rect2 in blocks:
		v._hits.append([b, "panel"])
	var map := Rect2(blocks[0].position + Vector2(PAD, PAD), Vector2(MAP_W, v.minimap.high(MAP_W)))
	v.minimap.draw(v.ui, map)
	v._hits.append([map, "map"])
	_draw_army(v.m, map.end.y + 6)
	v._as_rival(func() -> void: _draw_army(v.m, map.end.y + 6 + FACE + 2))
	_draw_card()
	_draw_lines()
	_draw_picked()
	_draw_match()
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


## A kind's likeness in the frame `r`: all of it, and as big as leaves the same padding round everybody.
func face(ci: CanvasItem, kind: String, r: Rect2, tint := Color.WHITE) -> void:
	var p := Sprites.pixel(kind)
	if p == null:
		v._icon(ci, kind, r.get_center(), minf(r.size.x, r.size.y) * 0.8)
		return
	if not _cuts.has(p):
		var img: Image = (p as CanvasTexture).diffuse_texture.get_image()
		_cuts[p] = img.get_region(img.get_used_rect())
		(_cuts[p] as Image).fix_alpha_edges()
	var s := Sprites.screen_scale(ci)
	var into := face_rect(Rect2((r.position * s).round(), (r.size * s).round()), (_cuts[p] as Image).get_size())
	ci.draw_texture_rect(_scaled(p, Vector2i(into.size)), Rect2(into.position / s, into.size / s), false, tint)


## Where a picture of `size` art pixels goes in a frame of a portrait, in screen pixels.
static func face_rect(frame: Rect2, size: Vector2) -> Rect2:
	var pad := roundf(minf(frame.size.x, frame.size.y) * EDGE)
	var room := frame.size - Vector2.ONE * pad * 2.0
	var into := (size * minf(room.x / size.x, room.y / size.y)).round().max(Vector2.ONE)
	return Rect2((frame.get_center() - into / 2.0).round(), into)


## The picture at so many screen pixels. Seldom a whole number to an art pixel, so each is the mean of what it covers:
## drawn straight, some rows would be thicker than others.
func _scaled(p: Texture2D, size: Vector2i) -> Texture2D:
	var key := [p, size]
	if not _faces.has(key):
		if _faces.size() > 600: # zooming with a house in the hand makes new sizes
			_faces.clear()
		var img: Image = _cuts[p].duplicate()
		img.resize(size.x * 4, size.y * 4, Image.INTERPOLATE_NEAREST)
		img.shrink_x2()
		img.shrink_x2()
		var t := CanvasTexture.new()
		t.diffuse_texture = ImageTexture.create_from_image(img)
		t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_faces[key] = t
	return _faces[key]


func _face(kind: String, r: Rect2, tint := Color.WHITE) -> void:
	face(v.ui, kind, r, tint)


# --- the top of the screen ---

const BAR_W := 240.0


## The menu, and in the middle how long it has gone on, between how both bases stand.
func _draw_match() -> void:
	var ui: Node2D = v.ui
	var menu := Rect2(v.screen.position + Vector2(12, 10), Vector2(34, 30))
	Ui.box(ui, menu, Ui.button_fill(false, v._hot(menu)), 2, Ui.INK, 2)
	for i in 3:
		ui.draw_rect(Ui.snapped_rect(Rect2(menu.position + Vector2(9, 8 + i * 3 * Ui.P), Vector2(16, Ui.P))), Ui.TEXT)
	v._hits.append([menu, "menu"])
	var c := Vector2(roundf(v.screen.get_center().x), v.screen.position.y + 24)
	Ui.float_text(ui, c, Mission.time_text(v.m.clock), Ui.BODY, Ui.TEXT)
	for i in 2:
		var s: Mission = v.m if i == 0 else v.m.rival
		var way := -1.0 if i == 0 else 1.0
		var r := Rect2(c.x + way * 44 - (BAR_W if i == 0 else 0.0), c.y + 6, BAR_W, 4 * Ui.P)
		var k: float = maxf(0.0, s.core.hp / s.core.max_hp)
		# Both empty towards the middle.
		Ui.bar(ui, r, 1.0, Ui.TRACK)
		ui.draw_rect(Ui.snapped_rect(Rect2(r.position + Vector2(r.size.x * (1.0 - k) if i == 1 else 0.0, 0), Vector2(r.size.x * k, r.size.y)).grow_individual(0, -Ui.P, 0, -Ui.P)), v.SELECT if i == 0 else v.THEIRS)
		Ui.float_text(ui, Vector2(r.position.x if i == 0 else r.end.x, c.y - 7), s.who.name, Ui.BODY, Color(s.who.color).lightened(0.25), HORIZONTAL_ALIGNMENT_LEFT if i == 0 else HORIZONTAL_ALIGNMENT_RIGHT)
		Ui.float_text(ui, Vector2(r.end.x if i == 0 else r.position.x, c.y - 7), str(ceili(maxf(0.0, s.core.hp))), Ui.TINY, Ui.TEXT, HORIZONTAL_ALIGNMENT_RIGHT if i == 0 else HORIZONTAL_ALIGNMENT_LEFT)


## The copper there is, what the next payday brings and how soon it is.
func _draw_money() -> void:
	var m: Mission = v.m
	var gain := Works.income(m)
	var at := Vector2(v.screen.end.x - 16, v.screen.position.y + 24)
	var bright: bool = _paid < 0.5
	Ui.float_text(v.ui, at, "%s%d" % [Ui.COPPER, m.copper], Ui.BODY, DAY if bright else Ui.TEXT, HORIZONTAL_ALIGNMENT_RIGHT)
	Ui.float_text(v.ui, at + Vector2(0, 20), "+%d" % gain.all, Ui.BODY, DAY, HORIZONTAL_ALIGNMENT_RIGHT)
	Ui.bar(v.ui, Rect2(at + Vector2(-132, 17), Vector2(84, 3 * Ui.P)), clampf(1.0 - m.payday / M.PAYDAY, 0.0, 1.0), DAY)
	_note(Rect2(at + Vector2(-140, -14), Vector2(140, 46)), "Payday", "Every %d s: %d for nothing, %d from miners and pumps,\n%d from houses, %d for holding the middle.\nWhoever has more fighters past it holds it." % [M.PAYDAY, gain.base, gain.mines, gain.houses, gain.middle])


# --- over the game ---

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
		var shakes: float = 9.0 * sin(_refused.t * 48.0) * exp(-_refused.t * 9.0) * Motion.amount()
		Ui.float_text(v.ui, Vector2(mid.get_center().x + shakes, mid.position.y - 48), _refused.text, Ui.BODY, Color(Ui.BAD.lightened(0.45), minf(1.0, (REFUSED - _refused.t) * 4.0)))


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


## One army in a row: every kind in it and how many, under a line of its commander's colour.
func _draw_army(s: Mission, y: float) -> void:
	var at := Vector2(map_block().position.x + PAD, y)
	var have := {}
	for u: Dictionary in s.units:
		have[u.kind] = have.get(u.kind, 0) + 1
	var kinds := have.keys()
	kinds.sort_custom(func(a: String, b: String) -> bool: return have[a] > have[b] if have[a] != have[b] else a < b)
	v.ui.draw_rect(Ui.snapped_rect(Rect2(at, Vector2(Ui.P, FACE - 2))), Color(s.who.color))
	var fit := int((MAP_W - 6) / (FACE + 2))
	for i in mini(kinds.size(), fit):
		var r := Rect2(at + Vector2(6 + i * (FACE + 2), 0), Vector2(FACE, FACE - 2))
		Ui.slot(v.ui, r, Ui.INK, Ui.EMPTY)
		_face(kinds[i], r.grow(-3))
		Ui.float_text(v.ui, r.end - Vector2(3, 8), str(have[kinds[i]]), Ui.TINY, Ui.TEXT, HORIZONTAL_ALIGNMENT_RIGHT)
		_note(r, "%d %s" % [have[kinds[i]], v._name(kinds[i])], v.says(kinds[i]))


# --- the command card ---

func _draw_card() -> void:
	var box := card_block()
	var from := box.position + Vector2(PAD, PAD + 10)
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
	var priced: bool = b.copper > 0
	var pic := Rect2(r.position + Vector2(4, 3), Vector2(CELL - 8, CELL - (17 if priced else 8)))
	if b.has("kind"):
		_face(b.kind, pic)
	elif Sprites.pixel(b.icon) != null:
		_pic(b.icon, pic.get_center(), 28 if priced else 32, Color(1, 1, 1, 0.6) if b.key == KEY_NONE else Color.WHITE)
	elif b.has("glyph"):
		var t := Fluent.texture(b.glyph, 30 * Sprites.screen_scale(ui))
		if t != null:
			ui.draw_texture_rect(t, Rect2(pic.get_center() - Vector2(15, 15), Vector2(30, 30)), false)
	if not on and b.n == 0:
		ui.draw_rect(Ui.snapped_rect(pic), Color(Ui.CARD, 0.55))
	if b.wait > 0.0:
		_shade(r, b.wait)
	if b.key != KEY_NONE:
		Ui.float_text(ui, r.position + Vector2(6, 11), Orders.key_text(b.key), Ui.TINY, Ui.TEXT if on else Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT)
	if priced:
		var cost: Array = []
		if b.copper > 0:
			cost.append([str(b.copper), Ui.TEXT if m.copper >= b.copper else Ui.BAD.lightened(0.25)])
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


## A button's shade while it recharges, from the top.
func _shade(r: Rect2, k: float) -> void:
	var dim := Ui.snapped_rect(r).grow(-Ui.P)
	v.ui.draw_rect(Rect2(dim.position, Vector2(dim.size.x, snappedf(dim.size.y * clampf(k, 0.0, 1.0), Ui.P))), Color(0, 0, 0, 0.55))


## A count in a small box, by its upper right corner.
func _badge(at: Vector2, n: int) -> void:
	var w := maxf(16.0, Ui.text_w(str(n), Ui.TINY) + 8)
	var r := Rect2(at.x - w, at.y, w, 16)
	Ui.box(v.ui, r, Ui.ACCENT, 1, Ui.INK, 0)
	Ui.text(v.ui, r.get_center(), str(n), Ui.TINY, Color.WHITE)


# --- whom the houses send ---

## Over the command card, whatever is selected: every kind that is being made, by how many houses, and how soon the next one is
## out. A click takes those houses.
func _draw_lines() -> void:
	var m: Mission = v.m
	var ui: Node2D = v.ui
	var lines := {} # kind -> [houses, the most of a clock that has gone by]
	for t: Dictionary in Works.standing(m, "house"):
		var l: Array = lines.get_or_add(t.makes, [0, 0.0])
		l[0] += 1
		l[1] = maxf(l[1], t.done / Works.every(m, t.makes))
	var kinds: Array = m.who.roster.map(func(r: Dictionary) -> String: return r.kind).filter(func(k: String) -> bool: return lines.has(k))
	var size := Vector2(ACROSS * (CELL + GAP) - GAP + 16, maxi(1, ceili(kinds.size() / float(ACROSS))) * (CELL + GAP) - GAP + 34)
	var card := card_block()
	var box := Rect2(Vector2(card.end.x - 8, card.position.y - 12) - size, size)
	Ui.box(ui, box, Ui.CARD, 2, Ui.INK, 2)
	v._hits.append([box, "panel"])
	var army := M.ARMY - Works.room(m)
	Ui.text(ui, box.position + Vector2(8, 13), "Army", Ui.TINY, Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT)
	Ui.text(ui, Vector2(box.end.x - 8, box.position.y + 13), "Wave %d s   %d/%d" % [ceili(Works.wave_in(m)), army, M.ARMY], Ui.TINY, DAY if army >= M.ARMY else Ui.TEXT, HORIZONTAL_ALIGNMENT_RIGHT)
	_note(Rect2(box.position, Vector2(size.x, 24)), "Army", "Houses send troops by themselves, for nothing, until there are %d.
They gather before your line and set out together every %d s." % [M.ARMY, M.PAYDAY * M.WAVE])
	for i in kinds.size():
		var kind: String = kinds[i]
		var r := Rect2(box.position + Vector2(8, 26) + Vector2(i % ACROSS, i / ACROSS) * (CELL + GAP), Vector2.ONE * CELL)
		Ui.slot(ui, r, Ui.ACCENT if v._hot(r) else Ui.INK, Ui.EMPTY)
		_face(kind, Rect2(r.position + Vector2(4, 3), Vector2(CELL - 8, CELL - 14)))
		Ui.bar(ui, Rect2(r.position + Vector2(4, CELL - 9), Vector2(CELL - 8, 2 * Ui.P)), lines[kind][1], DAY)
		if lines[kind][0] > 1:
			Ui.float_text(ui, Vector2(r.end.x - 4, r.position.y + 9), "×%d" % lines[kind][0], Ui.TINY, Ui.TEXT, HORIZONTAL_ALIGNMENT_RIGHT)
		v._hits.append([r, "makers:" + kind])
		if v._hot(r):
			_tip = [Rect2(r.position.x, box.position.y, r.size.x, 0), v._name(kind), orders.says_who(kind)]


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
		_draw_one(m.find(all[0]))
	elif m.find(v.watched).has("body"):
		# One of theirs, on a card its own side would see.
		var body: Dictionary = m.find(v.watched).body
		v._as_rival(func() -> void: _draw_one(body, Ui.BAD))
	else:
		_house_card(m.core) # whose card the buttons are


func _draw_one(x: Dictionary, edge := Ui.INK) -> void:
	if x.has("of"):
		_house_card(x, edge)
	elif x.has("rank"):
		v.card.unit(x, edge)
	elif not x.is_empty():
		v.card.turret(x, edge) # a piece of a wall, or what a unit has set up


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
			_tip = [Rect2(r.position.x, mid.position.y, r.size.x, 0), _name(x), v.says(x.kind) if x.has("rank") else orders.says(x.kind) if M.setup(m.who, x.kind).has("of") else ""]


func _name(x: Dictionary) -> String:
	return M.setup(v.m.who, x.kind).name if x.has("of") else v._name(x.kind) if x.has("rank") else v.card.turret_name(x)


var edge := Ui.INK # of the tiles


func _draw_tile(r: Rect2, x: Dictionary, leads: bool) -> void:
	var ui: Node2D = v.ui
	Ui.slot(ui, r, Ui.ACCENT if v._hot(r) else DAY if leads else edge, Ui.EMPTY.lightened(0.06) if leads else Ui.EMPTY)
	var busy: bool = x.get("built", 1.0) < 1.0 or x.has("makes")
	_face(x.kind, Rect2(r.position + Vector2(3, 3), Vector2(r.size.x - 6, r.size.y - (24 if busy else 15))), Color(1, 1, 1, 0.6) if x.get("built", 1.0) < 1.0 else Color.WHITE)
	if x.has("makes"):
		_face(x.makes, Rect2(r.end.x - 22, r.position.y + 2, 20, 20))
	var k: float = x.hp / x.max_hp
	Ui.bar(ui, Rect2(r.position + Vector2(5, r.size.y - 10), Vector2(r.size.x - 10, 2 * Ui.P)), k, _health(k))
	if busy:
		Ui.bar(ui, Rect2(r.position + Vector2(5, r.size.y - 18), Vector2(r.size.x - 10, 2 * Ui.P)), x.built if x.built < 1.0 else x.done / Works.every(v.m, x.makes), BUILDING if x.built < 1.0 else DAY)


func _health(k: float) -> Color:
	return v.SELECT if k > 0.5 else v.AMBER if k > 0.25 else Ui.BAD


const ASIDE_W := 270.0


## One building: its card, and beside it how far it has been built, or whom it sends next.
func _house_card(t: Dictionary, edge := Ui.INK) -> void:
	var m: Mission = v.m
	var e := M.setup(m.who, t.kind)
	var says := ""
	var stats: Array = [["Armor", Words.num(t.armor)]]
	var desc := ""
	match t.of:
		"core":
			var gain := Works.income(m)
			says = "Miners %d, Pumps %d of %d" % [Works.count(m, m.who.nodes.miner), Works.count(m, m.who.nodes.pump), M.NODES.pump.max]
			stats = [["Damage", Words.num(M.CORE_GUN.dmg)], ["Range", Words.num(M.CORE_GUN.range)], ["Tier", str(m.tier)], ["Payday", "+%d" % gain.all]]
			desc = Words.fill(m.who.rule, m.who) + "\nLose the base and the match is lost."
		"node":
			says = "+%d every payday" % Works.pays(m, t)
			desc = "Every one there is makes the next dearer."
		"bunker":
			says = "%s damage" % Words.num(M.BUNKER.dmg)
			stats += [["Rate", Words.num(M.BUNKER.rate) + "/s"], ["Range", Words.num(M.BUNKER.range)]]
			desc = "The last defence before the base. It cannot be built again, and breaking it pays %d copper." % M.FALLEN
		"house":
			says = orders.pace(t.makes)
			stats.append(["Payday", "+%d" % Works.pays(m, t)])
			desc = orders.says(t.kind)
	var beside: bool = t.built < 1.0 or t.has("makes")
	if t.built < 1.0:
		says = "%d%% built" % int(t.built * 100.0)
	if beside:
		var mid := mid_block()
		var wide := minf(mid.size.x - 2 * PAD, 372.0 + ASIDE_W)
		v.card.seat = Rect2(roundf(mid.get_center().x - wide / 2.0), v.card.seat.position.y, wide - ASIDE_W, v.card.seat.size.y)
	v.card._draw(t, _name(t), says, stats, ["Structure"], [], desc, edge)
	if not beside:
		return
	var at := Vector2(v.card.seat.end.x, v.card.seat.position.y)
	if t.built < 1.0:
		Ui.text(v.ui, at + Vector2(0, 20), "Being built", Ui.BODY, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
		_progress(at + Vector2(0, 36), t.built, (1.0 - t.built) * t.time, BUILDING)
		return
	var full: float = Works.every(m, t.makes)
	var pic := Rect2(at + Vector2(0, 12), Vector2.ONE * CELL)
	Ui.slot(v.ui, pic, Ui.INK, Ui.EMPTY)
	_face(t.makes, pic.grow(-4))
	Ui.text(v.ui, at + Vector2(CELL + 10, 26), v._name(t.makes), Ui.BODY, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	var said := "Army is full" if Works.waits(m, t) else ""
	if t.has("crew"):
		var need := Works.lesson(m, t.crew)
		said = "Rank %d" % t.crew.rank + (", has it all" if need == 0 else ", learns %d/%d" % [t.crew.xp, need])
	Ui.text(v.ui, at + Vector2(CELL + 10, 46), said, Ui.TINY, Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT)
	_progress(at + Vector2(0, CELL + 24), t.done / full, full - t.done, DAY)


## A bar with the seconds left at its end.
func _progress(at: Vector2, k: float, left: float, col: Color) -> void:
	Ui.bar(v.ui, Rect2(at, Vector2(ASIDE_W - 40, 4 * Ui.P)), k, col)
	Ui.text(v.ui, at + Vector2(ASIDE_W - 4, 4), "%d s" % ceili(left), Ui.TINY, Ui.MUTED, HORIZONTAL_ALIGNMENT_RIGHT)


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
	Ui.text(ui, Vector2(c.x, box.position.y + 46), "Victory" if won else "Defeat", Ui.HEAD, DAY if won else Ui.TEXT)
	Ui.text(ui, Vector2(c.x, box.position.y + 78), "%s against %s, %s" % [m.who.name, m.rival.who.name, Mission.time_text(m.clock)], Ui.BODY, Ui.MUTED)
	for i in 3:
		var row: Array = [["Sent", m.sent, m.rival.sent], ["Killed", m.kills, m.rival.kills], ["Earned", m.earned, m.rival.earned]][i]
		var y := box.position.y + 122 + i * 30
		Ui.text(ui, Vector2(c.x, y), row[0], Ui.BODY, Ui.MUTED)
		Ui.text(ui, Vector2(c.x - 80, y), str(row[1]), Ui.BODY, v.SELECT, HORIZONTAL_ALIGNMENT_RIGHT)
		Ui.text(ui, Vector2(c.x + 80, y), str(row[2]), Ui.BODY, v.THEIRS, HORIZONTAL_ALIGNMENT_LEFT)
	v._button(Rect2(Vector2(c.x - 208, box.end.y - 74), Vector2(200, 54)), "Again", "restart", true)
	v._button(Rect2(Vector2(c.x + 8, box.end.y - 74), Vector2(200, 54)), "Leave", "leave")
