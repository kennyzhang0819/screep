extends "res://view/mission_hud.gd"
## The screen of a run of rounds. While building: the shop down the left side with
## the commander, the copper and Ready, and the round and the score over the land. In a fight: how much of either army is left, who fights, the time that is left and the speed at the top, and the unit that was clicked. What is known of a unit stands
## in one box at the bottom, in both, once it is clicked. Then how it went. It only reads the run (`v.run`).

const Texts := preload("res://view/texts.gd")
const R := preload("res://sim/rounds_defs.gd")
const Hand := preload("res://view/hand.gd")
const Rich := preload("res://view/rich.gd")
const PackArt := preload("res://view/pack_art.gd")

const HEAD_H := 58.0 # the round and the score, over the land
const SHOP_W := 224.0
const FIGHT_H := 122.0 # the top of a fight, with the speed under the clock
const FOOT_H := MID_H + 8.0
const CARD_W := 816.0 # at most
const ASIDE := 256.0 # of it for the words
const SLOT_GAP := 6.0
const BUST_W := 68.0 # a commander's picture
const SLOTS_Y := 86.0 # from the top of the shop
const FROST := Color("7fe0f0")
const ICE := Color("d6f6ff")
const ICICLES := [5, 9, 4, 7, 12, 6, 3, 8, 5, 10, 4, 6, 11, 5, 3, 7] # HUD pixels each hangs down
const UNDER := 140.0 # what is under the slots: Reroll and Ready, a row each
const CARRIES := 0.16 # seconds the list goes on for as fast as the finger let it go
const CALM := 0.2 # and until it comes to rest at a whole slot after a wheel
const PLACE := Vector2(132, 104) # the place that freezes, unfreezes or sells what is in the hand
const LIFE := Color("dc4a4a")
const HELD := 0.09 # seconds the box at the bottom stays once the pointer has left
const SINKS := 0.18 # and takes to sink
const FLIGHT := 0.55 # seconds a free unit takes to the shop
const SAID := {1: ["Won", "f2bf45"], 0: ["Draw", "b8afa4"], -1: ["Lost", "dc4a4a"]}


var _offered: Array = [] # from the top: [what is on offer there, when that came in, a number of its own]
var _count := 0 # of all that ever was on offer
var _want := 0.0
var _shown := 0.0
var _turned := -INF # when somebody last scrolled
var _grip := {} # while the list is held: {y, was, bar, last, at, speed}
var _steps := {} # while one of its buttons is held: {way, next}
var _round := -1
var _flights: Array = [] # units on their way from the plot that earned them to the shop: [what the slot holds, plot, when it leaves]
var _looked: Array = [] # what looked_at() told last
var _boxed_at := -INF # when the box at the bottom was last up
var _tellers: Array = [] # the rectangles that only tell about themselves


func open() -> void:
	orders.v = v
	_flights.clear()
	_banners.clear()
	_rises.clear()
	_refused.t = INF


func told(_e: Dictionary) -> void:
	pass


# --- where things are: as ever on a computer, and closer together where there is little height (Ui.low) ---

func head_h() -> float:
	return 46.0 if Ui.low else HEAD_H


func fight_h() -> float:
	return 84.0 if Ui.low else FIGHT_H


func shop_w() -> float:
	return 212.0 if Ui.low else SHOP_W


func slots_y() -> float:
	return 56.0 if Ui.low else SLOTS_Y


func under() -> float:
	return 2.0 * Ui.thick() + 6.0 if Ui.low else UNDER


## On the land beside the shop, over the box: near the thumb and the slots, and clear of the plots.
func pad_rect() -> Rect2:
	var size := Vector2(112, 88) if Ui.low else PLACE
	return Rect2(Vector2(v.screen.position.x + shop_w() + 14.0, mid_block().position.y - 10.0 - size.y), size)


func _note(r: Rect2, title: String, text: String) -> void:
	_tellers.append(r)
	super(r, title, text)


## Whether a tap here only asks to be told something.
func tells_at(at: Vector2) -> bool:
	return _tellers.any(func(r: Rect2) -> bool: return r.has_point(at)) or v.card.seat.has_point(at) and v._tap_ui(at, true) == "panel"


## The copper shakes its head when it is what is missing.
func refuse(why: String) -> void:
	super(why)
	if "copper" in why:
		Motion.kick("purse", -9.0)


func tap(action: String) -> bool:
	return v.act(action) or action.begins_with("unit:") and (v.tap_theirs(int(action.get_slice(":", 1))) or super(action))


func draw() -> void:
	_tip = []
	_tellers.clear()
	Words.who = v.run.who
	match v.phase:
		"build":
			_draw_build()
		"end":
			_draw_run_end()
		_:
			_draw_fight()
			if v.phase == "result":
				_draw_result()
	_menu_button()
	_draw_refused()
	if v.admin:
		Ui.shift(v.ui, Vector2(280.0 * (1.0 - Motion.out(Motion.lasting("admin"))) * Motion.amount(), 0))
		v._draw_admin(Vector2(v.screen.end.x - 252, v.screen.position.y + 96))
		Ui.pop(v.ui)
	if not _tip.is_empty() and not v.menu and not v.dragging():
		v._draw_tip(_tip[0], _tip[1], _tip[2])


## In the middle of the screen, beside the shop or without it: it does not jump when a fight begins.
func mid_block() -> Rect2:
	var room: Rect2 = v.screen
	var least := room.position.x + shop_w() + 8.0
	var wide := minf(CARD_W, room.end.x - 8.0 - least)
	return Rect2(roundf(maxf(least, room.get_center().x - wide / 2.0)), room.end.y - FOOT_H, wide, MID_H)


func menu_rect() -> Rect2:
	return Rect2(v.screen.end.x - 62, v.screen.position.y + 6, 54, 48) if Ui.low else Rect2(v.screen.end.x - 50, v.screen.position.y + 12, 38, 32)


func _menu_button() -> void:
	var r := menu_rect()
	var felt := Ui.press(v.ui, r, Ui.PLATE, v._hot(r) and not v.menu)
	for i in 3:
		var wide := 16.0 + 4.0 * felt.x * (1 - i) * Motion.amount() # the lines fan out
		Ui.slab(v.ui, Rect2(r.get_center() + Vector2(-wide / 2.0, (3 * i - 3.5) * Ui.P), Vector2(wide, Ui.P)), Ui.TEXT)
	Ui.pop(v.ui)
	v._hits.append([Ui.whole(v.screen).intersection(r.grow(7.0)), "menu"])


## A commander's likeness in a frame of his colour, with the sign of the pack he plays in its corner.
func _portrait(r: Rect2, who: Dictionary) -> void:
	Ui.box(v.ui, r, Color(who.color).darkened(0.62), 2, Color(who.color).darkened(0.1), 0)
	if not Rich.has(who.face):
		_face(who.face, r.grow(-3))
		return
	# The bust alone, without the room round it that its sheet has: twice its size, like everything of the HUD.
	var info: Dictionary = Rich._info[Rich.art(who.face)]
	var n := float(info.n)
	var s := Sprites.screen_scale(v.ui)
	var size := maxf(1.0, floorf(r.size.x * s / n)) * n / s
	var at := Vector2(r.get_center().x - size / 2.0, r.end.y - Ui.P - size)
	var into := Rect2((at * s).round() / s, Vector2.ONE * size)
	v.ui.draw_texture_rect_region(Rich._load(Rich.art(who.face) + "_sheet.png"), into, Rect2(Vector2.ONE * (float(info.cell) - n) / 2.0, Vector2.ONE * n))
	if who.has("pack"):
		var corner := Rect2(r.end - Vector2(20, 20), Vector2(24, 24))
		Ui.slab(v.ui, corner, Ui.INK, 2)
		PackArt.sign(v.ui, who, corner.position + Vector2(4, 12), 16.0)


## What he does, and the name of the pack he plays.
func _says_who(who: Dictionary) -> String:
	return "%s\n%s" % [Words.fill(who.rule, who), R.PACKS[who.pack].name] if who.has("pack") else Words.fill(who.rule, who)


# --- building ---

func shop_rect() -> Rect2:
	return Rect2(v.screen.position - Vector2(roundf((shop_w() + 8.0 + Ui.bleed[0]) * (1.0 - v.leaving())), 0), Vector2(shop_w(), v.screen.size.y))


## Where the slots are seen, between the head of the shop and Reroll. What does not fit there is scrolled to.
func list_rect() -> Rect2:
	var shop := shop_rect()
	var side := 8.0 if Ui.low else 12.0
	return Rect2(shop.position.x + side, shop.position.y + slots_y(), shop.size.x - 2.0 * side - (0.0 if Ui.low else 2.0), shop.size.y - slots_y() - under())


func _gap() -> float:
	return 3.0 if Ui.low else SLOT_GAP


## A slot is as high as five fill the list with, however many there are, and on a phone never less than a thumb.
func slot_h() -> float:
	return clampf(floorf((list_rect().size.y + _gap()) / R.SHOP) - _gap(), Ui.thick() if Ui.low else 40.0, 84.0)


## The slots there is something in, from the top: what is bought away leaves no hole.
func rows() -> Array:
	return range(v.run.shop.size() + v.run.gifts.size()).filter(func(i: int) -> bool: return not v.run.slot(i).is_empty())


## How far the list can be scrolled, 0 if all of it fits.
func most() -> float:
	var n := rows().size()
	var over := n * (slot_h() + _gap()) - _gap() - list_rect().size.y
	return over if over > 2.0 else 0.0 # less is only a rounded edge


## Slot `i` where it is seen, or would be if the list were longer.
func slot_rect(i: int, _n := 0) -> Rect2:
	var row := rows().find(i)
	var list := list_rect()
	return Rect2(list.position.x, list.position.y + row * (slot_h() + _gap()) - _shown, list.size.x, slot_h()) if row >= 0 else Rect2()


## The slot under a point, -1 for none.
func slot_under(at: Vector2) -> int:
	if list_rect().has_point(at):
		for i: int in rows():
			if slot_rect(i).has_point(at):
				return i
	return -1


# --- scrolling the shop: `_want` is where the list is going, `_shown` where it is, and clicks go by that too ---

func on_shop(at: Vector2) -> bool:
	return at.x < shop_rect().end.x


## By so many slots, down the list if more than 0.
func scroll(by: float) -> void:
	_go_to(_want + by * (slot_h() + _gap()))


func _go_to(y: float) -> void:
	_want = clampf(y, 0.0, most())
	_turned = Motion.now


func to_top() -> void:
	_go_to(0.0)


## Brings all of slot `i` into sight. True if it was not.
func show(i: int) -> bool:
	var row := rows().find(i)
	var step := slot_h() + _gap()
	var least := (row + 1) * step - _gap() - list_rect().size.y
	if row < 0 or row * step >= _want and least <= _want:
		return false
	_go_to(row * step if row * step < _want else ceilf(least / step) * step)
	return true


## A finger on the list, or the mouse on its bar, takes hold of it.
func grab(y: float, bar := false) -> void:
	var thumb := _thumb()
	if bar and (y < thumb.position.y or y > thumb.end.y):
		_go_to((y - list_rect().position.y - thumb.size.y / 2.0) * _bar_step())
	_grip = {"y": y, "was": _want if bar else _shown, "bar": bar, "last": y, "at": Motion.now, "speed": 0.0}


func gripped() -> bool:
	return not _grip.is_empty()


func drag_to(y: float) -> void:
	_go_to(_grip.was + (y - _grip.y) * _bar_step() if _grip.bar else _grip.was + _grip.y - y)
	if Motion.now > _grip.at:
		_grip.speed = lerpf(_grip.speed, (_grip.last - y) / (Motion.now - _grip.at), 0.5)
		_grip.last = y
		_grip.at = Motion.now


## True if it was held. A finger that was still moving sends it on a little.
func let_go() -> bool:
	var pressed := not _steps.is_empty()
	_steps = {}
	if _grip.is_empty():
		return pressed
	var on: float = 0.0 if _grip.bar or Motion.now - _grip.at > 0.08 else _grip.speed * CARRIES
	_grip = {}
	_want = _whole(clampf(_want + on, 0.0, most()))
	return true


## The nearest place where the list begins or ends with a whole slot.
func _whole(y: float) -> float:
	var step := slot_h() + _gap()
	var at := minf(roundf(y / step) * step, most())
	return most() if most() - y < absf(at - y) else at


## Moves the list on its way, once a frame.
func _roll() -> void:
	if _round != v.run.round:
		_round = v.run.round
		to_top()
	if not _steps.is_empty() and Motion.now >= _steps.next:
		scroll(_steps.way)
		_steps.next = Motion.now + 0.14
	_want = clampf(_want, 0.0, most())
	if gripped() or not Motion.full():
		Motion.put("shop scroll", _want, _want)
	if not gripped() and Motion.now - _turned > CALM:
		_want = _whole(_want)
	_shown = clampf(roundf(Motion.to("shop scroll", _want, Motion.GLIDE)), 0.0, ceilf(most()))


func _thumb() -> Rect2:
	var list := list_rect()
	var high := maxf(28.0, roundf(list.size.y * list.size.y / (list.size.y + most())))
	var wide := 4.0 if Ui.low else 6.0
	return Rect2(shop_rect().end.x - wide - (2.0 if Ui.low else 4.0), list.position.y + roundf((list.size.y - high) * _shown / maxf(1.0, most())), wide, high)


## How far the list goes for a unit of its bar.
func _bar_step() -> float:
	return most() / maxf(1.0, list_rect().size.y - _thumb().size.y)


## The slots, then the panel over what of them is beyond the list, and what says that there is more.
func _draw_list(shop: Rect2) -> void:
	_roll()
	var list := list_rect()
	var known := _offered
	_offered = []
	for i: int in rows():
		var s: Dictionary = v.run.slot(i)
		var had := known.filter(func(o: Array) -> bool: return is_same(o[0], s))
		var lands := _lands(s)
		_offered.append(had[0] if not had.is_empty() else [s, Motion.now + 0.035 * _offered.size() if lands < 0.0 else lands, _count])
		_count += int(had.is_empty())
		# Those under one that was bought glide up to where they can be pressed already.
		var r := slot_rect(i)
		var y := (_offered.size() - 1) * (slot_h() + _gap())
		var late := (Motion.to(["row", _offered[-1][2]], y, Motion.GLIDE) - y) * Motion.amount()
		var drawn := Rect2(r.position + Vector2(0, roundf(late)), r.size)
		if drawn.intersects(list):
			_draw_slot(drawn, i, _offered[-1][1], r.intersection(list))
	if most() <= 0.0:
		return
	var left: float = shop.position.x - Ui.bleed[0]
	var wide: float = shop.end.x - Ui.P - left
	v.ui.draw_rect(Ui.snapped_rect(Rect2(left, shop.position.y - Ui.bleed[1], wide, slots_y() + Ui.bleed[1])), Ui.CARD)
	v.ui.draw_rect(Ui.snapped_rect(Rect2(left, list.end.y, wide, under() + Ui.bleed[3])), Ui.CARD)
	for down: bool in [false, true]:
		if more(down):
			v.ui.draw_rect(Ui.snapped_rect(Rect2(list.position.x, (list.end.y if down else list.position.y) - Ui.P / 2.0, list.size.x, Ui.P)), Ui.INK)
	_draw_more()
	var bar := Rect2(_thumb().position.x, list.position.y, _thumb().size.x, list.size.y)
	Ui.slab(v.ui, bar, Ui.TRACK, 0)
	var grip := Rect2(shop.end.x - 14.0, list.position.y, 14.0, list.size.y)
	Ui.slab(v.ui, _thumb(), Ui.TEXT if gripped() or not Ui.low and v._hot(grip) else Ui.MUTED, 0)
	if not Ui.low:
		v._hits.append([grip, "scroll"])


## The button that goes up or down the list: both beside its top, clear of Freeze and the plots.
func more_rect(down: bool) -> Rect2:
	var size := Vector2.ONE * Ui.thick() if Ui.low else Vector2(48, 44)
	return Rect2(Vector2(shop_rect().end.x + 8.0, list_rect().position.y + (size.y + 6.0) * float(down)), size)


## Whether there is more that way.
func more(down: bool) -> bool:
	return _shown < most() - 1.0 if down else _shown > 1.0


func _draw_more() -> void:
	for down: bool in [false, true]:
		if not more(down):
			continue
		var r := more_rect(down)
		Ui.press(v.ui, r, Ui.CARD, v._hot(r))
		for k in 4:
			var wide := (4 - k if down else k + 1) * 4.0 * Ui.P
			v.ui.draw_rect(Ui.snapped_rect(Rect2(r.get_center() + Vector2(-wide / 2.0, (k - 2) * 2.0 * Ui.P), Vector2(wide, 2.0 * Ui.P))), Ui.TEXT)
		Ui.pop(v.ui)
		v._hits.append([r, "scroll:%d" % (1 if down else -1)])


## A press on one of them goes on by a slot, and by more for as long as it is held.
func step(way: int) -> void:
	scroll(way)
	_steps = {"way": way, "next": Motion.now + 0.35}


func _draw_build() -> void:
	var run = v.run
	var ui: Node2D = v.ui
	var shop := shop_rect()
	var came := Motion.out(v.since_phase())
	_draw_score(roundf(v.screen.get_center().x + (shop_w() / 2.0 if Ui.low else 0.0)), 1.0 - came)
	Ui.shift(ui, Vector2(-(shop_w() + 16.0 + Ui.bleed[0]) * (1.0 - came) * Motion.amount(), 0))
	_shelf(shop)
	_draw_shop(shop)
	Ui.pop(ui)
	_draw_flights()
	_draw_act()
	if came >= 1.0:
		_draw_pad()
	_draw_looked() # after the pad, or that would lie over its tooltips


## Freeze or Unfreeze for a unit of the shop in the hand, Sell for one of the grid: a tap on it does that to the one selected, and so does letting go of
## one over it.
func _draw_pad() -> void:
	var h: Dictionary = v.taken()
	if h.is_empty() or v.menu or h.has("tap") and not Motion.full():
		return
	var ui: Node2D = v.ui
	var r := pad_rect()
	var on: bool = v.target().to in ["freeze", "sell"] or v._hot(r)
	var cold: bool = h.has("slot")
	var col: Color = v.Arrow.TONES.freeze if cold else v.Arrow.TONES.sell
	var up := Motion.grow(0.6, Motion.lasting(["pad", cold]), 0.34)
	Ui.swell(ui, Vector2(r.position.x, r.get_center().y), Vector2.ONE * up)
	Ui.press(ui, r, col.darkened(0.25 if on else 0.62), on)
	var mid := r.get_center()
	var ink := Color.WHITE if on else col.lightened(0.35)
	if cold:
		v._pixel_icon(ui, Sprites.pixel("icon_frost"), mid - Vector2(0, 14), 48.0, Color.WHITE if not v.run.frozen(h.slot) else Color(1, 1, 1, 0.6))
		Ui.text(ui, mid + Vector2(0, r.size.y / 2.0 - 18.0), "Unfreeze" if v.run.frozen(h.slot) else "Freeze", Ui.BODY, ink)
	else:
		Ui.text(ui, mid - Vector2(0, 15), "+%d%s" % [v.run.worth(h.plot), Ui.COPPER], Ui.HEAD, ink)
		Ui.text(ui, mid + Vector2(0, r.size.y / 2.0 - 24.0), "Sell", Ui.HEAD, ink)
	Ui.pop(ui)
	Ui.pop(ui)
	v._hits.append([r, "pad"])


func _shelf(shop: Rect2) -> void:
	var whole := shop.grow_individual(8.0 + Ui.bleed[0], 8.0 + Ui.bleed[1], 0, 8.0 + Ui.bleed[3])
	Ui.box(v.ui, whole, Ui.CARD, 0, Ui.INK, 1)
	v._hits.append([whole, "panel"])


func _draw_shop(shop: Rect2) -> void:
	_draw_list(shop)
	var run = v.run
	var side := 8.0 if Ui.low else 12.0
	var bust := 48.0 if Ui.low else BUST_W
	var who := Rect2(shop.position + Vector2(side, 4.0 if Ui.low else 9.0), Vector2(bust, bust))
	_jiggled(who, "who", func() -> void: _portrait(who, run.who))
	_note(who, run.who.name, _says_who(run.who))
	var purse := Vector2(shop.end.x - side - 4.0, who.position.y + (11.0 if Ui.low else 18.0))
	var size := Ui.HEAD if Ui.low else 2.0
	if Motion.since("copper", run.copper) == 0.0:
		Motion.kick("purse", 7.0)
	var more := Motion.to("purse", 0.0)
	Ui.swell(v.ui, purse - Vector2(34, 0), Vector2(1.0 + more, 1.0 + more * 1.3))
	Ui.text(v.ui, purse, "%d%s" % [run.copper, Ui.COPPER], size, DAY.lightened(clampf(absf(more) * 2.0, 0.0, 0.5)), HORIZONTAL_ALIGNMENT_RIGHT)
	Ui.pop(v.ui)
	# The tier beside him, under the copper, and what is pressed in rows for the thumb.
	var line := 24.0 if Ui.low else 26.0
	_draw_tier(Rect2(who.end.x + 10.0, who.end.y - line, shop.end.x - side - who.end.x - 12.0, line))
	var wide := shop.size.x - 2.0 * side - (0.0 if Ui.low else 2.0)
	var high := Ui.thick() if Ui.low else 62.0
	var go := Rect2(shop.position.x + side, shop.end.y - high - (2.0 if Ui.low else 14.0), wide, high)
	var least := Ui.thick() if Ui.low else 48.0
	_buy_button(Rect2(go.position - Vector2(0, least + (2.0 if Ui.low else 8.0)), Vector2(wide, least)), "Reroll", run.reroll_cost(), "r_reroll")
	_ready_button(go, Ui.HEAD if Ui.low else 2.0)


func _ready_button(go: Rect2, size: float) -> void:
	Ui.button(v.ui, go, "Ready", true, v._hot(go) and v.phase == "build", true, size)
	v._hits.append([go, "r_ready"])


## A picture that is nudged as the pointer comes over it: it squashes and stretches from its foot.
func _jiggled(r: Rect2, key: String, draws: Callable) -> void:
	Motion.to(key, float(v._hot(r)))
	var q := Motion.speed(key) * 0.006 * Motion.amount()
	Ui.swell(v.ui, Vector2(r.get_center().x, r.end.y), Vector2(1.0 - q, 1.0 + q))
	draws.call()
	Ui.pop(v.ui)


## The shop's tier in its colour, and how far it is to the next, a box for every round it takes: what has come in, bright, and what comes with the next round.
func _draw_tier(r: Rect2) -> void:
	var run = v.run
	var last: bool = run.tier >= R.TIERS
	var col: Color = v.TIERS[run.tier]
	var key := Ui.key_of(v.ui, r)
	if Motion.since("tier", run.tier) == 0.0:
		Motion.kick(key, 14.0)
	var felt := Ui.touch(key, v._hot(r))
	Ui.slot(v.ui, r, Ui.INK, col.darkened(0.62 - 0.1 * clampf(felt.x, 0.0, 1.5)))
	var word := "Tier %d" % run.tier
	Ui.text(v.ui, r.position + Vector2(r.size.x / 2.0 if last else 9.0 + Ui.text_w(word) / 2.0, r.size.y / 2.0), word, Ui.BODY, col.lightened(0.25))
	if not last:
		var next: Color = v.TIERS[run.tier + 1]
		var takes: int = run.step() / R.TIER_ROUND
		var from := Vector2(Ui.text_w(word) + 18.0, r.size.y / 2.0 - 6.0)
		var each := (r.size.x - from.x - 8.0) / takes
		for i in takes:
			var box := Rect2(r.position + from + Vector2(i * each, 0), Vector2(each - 2.0 * Ui.P, 12))
			var has := clampi(run.grown - i * R.TIER_ROUND, 0, R.TIER_ROUND)
			var soon := clampi(run.grown - (i - 1) * R.TIER_ROUND, 0, R.TIER_ROUND)
			var pop := 3.0 * (1.0 - Motion.out(Motion.since(["grown", i], has), 0.3)) * Motion.amount()
			Ui.slab(v.ui, box.grow(pop + Ui.P), Ui.INK)
			for part: Array in [[R.TIER_ROUND, Ui.BG], [soon, next.darkened(0.45)], [has, next]]:
				if part[0] > 0:
					Ui.slab(v.ui, Rect2(box.position, Vector2(box.size.x * part[0] / R.TIER_ROUND, box.size.y)).grow(pop), part[1])
	var left := 0 if last else ceili(float(run.step() - run.grown) / R.TIER_ROUND)
	_note(r, "Shop tier %d" % run.tier, "Highest tier." if last else "Units of up to this tier are on offer. Tier %d opens %s, sooner for each %s you buy." % [run.tier + 1, "next round" if left < 2 else "in %d rounds" % left, " or ".join(_scouts(run.who))])


func _scouts(who: Dictionary) -> Array:
	return who.pool.keys().filter(func(k: String) -> bool: return R.HOUSES[k].get("scout", false)).map(func(k: String) -> String: return D.UNITS[k].name)


## What the pointer is on in the shop, else what was clicked there or on a plot, else the units selected.
func _draw_looked() -> void:
	var at: Array = v.looked_at()
	var t := Motion.now - _boxed_at
	if at.is_empty():
		if v._chosen().is_empty() and not _looked.is_empty() and not v.dragging() and t < HELD + SINKS and Motion.full():
			# It stays while the pointer crosses the gap to the next slot, and then sinks.
			var was := _boxed_at
			Ui.shift(v.ui, Vector2(0, 150.0 * Motion.through(t - HELD, SINKS)))
			_tell(_looked)
			Ui.pop(v.ui)
			_boxed_at = was
			return
		_looked = []
		_draw_picked()
		return
	_looked = at + [v.duel] # which goes with the town, and the sides with it
	_tell(at)


func _tell(at: Array) -> void:
	_box([at[1].kind, at[1].get("plot", -1)])
	v.with_side(at[0], func() -> void: v.card.unit(at[1]))
	Ui.pop(v.ui)


## The box at the bottom, and the card's place in it. It rises as it comes and gives a nudge for each new one it is about;
## what is drawn on it moves with it until Ui.pop().
func _box(about: Variant) -> void:
	var mid := mid_block()
	var up := 1.0 - Motion.pop(Motion.lasting("box"), 0.36)
	var turn := 1.0 - Motion.pop(Motion.since("boxed", about), 0.3)
	Ui.shift(v.ui, Vector2(0, (150.0 * up + 9.0 * turn) * Motion.amount()))
	Ui.panel(v.ui, mid)
	v._hits.append([mid, "panel"])
	v.card.seat = mid.grow_individual(-8, -4, -8, 0)
	v.card.aside = aside()
	_boxed_at = Motion.now


## How much of the box is for the words about a unit.
func aside() -> float:
	return minf(ASIDE, mid_block().size.x * 0.41)


## Once there is nobody to tell about it sinks again, empty.
func _sink() -> void:
	var t := Motion.now - _boxed_at
	if t < SINKS and Motion.full() and _looked.is_empty() and not v.dragging():
		Ui.shift(v.ui, Vector2(0, 150.0 * Motion.through(t, SINKS)))
		Ui.panel(v.ui, mid_block())
		Ui.pop(v.ui)


## The round or the land, the five fights it is among, and at the top right the lives left.
func _draw_score(x: float, off := 0.0) -> void:
	var run = v.run
	Ui.shift(v.ui, Vector2(0, -80.0 * off * Motion.amount()))
	var y: float = v.screen.position.y + (14.0 if Ui.low else 22.0)
	Ui.float_text(v.ui, Vector2(x, y), "Round %d" % run.stage() if run.ahead().is_empty() else run.act().name, Ui.HEAD, Ui.TEXT)
	if not run.ahead().is_empty():
		_camp_sign(run.ahead().foes, Vector2(x + Ui.text_w(run.act().name, Ui.HEAD) / 2.0 + 25.0, y))
	if v.phase == "build":
		_army_tags(Vector2(x, y + (40.0 if Ui.low else 52.0)))
	_note(_pips_row(Vector2(x, y + (14.0 if Ui.low else 22.0))), "%d win%s" % [run.wins, "" if run.wins == 1 else "s"], "" if run.endless else "%d wins: victory." % run.goal())
	var menu := menu_rect()
	var wide: float = run.lives() * HEART_W
	var at := Ui.snap(Vector2(menu.position.x - 12.0 - wide, menu.get_center().y - HEART.size() * HEART_P / 2.0))
	for i in run.lives():
		_heart(at + Vector2(i * HEART_W, 0), i < run.lives() - run.losses)
	var left: int = run.lives() - run.losses
	_note(Rect2(at, Vector2(wide, HEART.size() * HEART_P)).grow(4), "%d %s left" % [left, "life" if left == 1 else "lives"], "A lost fight costs one.")
	Ui.pop(v.ui)


## What at least half of an army are, in the words of a unit's box.
static func tags_of(town: Dictionary) -> Array:
	var n := {"Light": 0, "Armored": 0, "Flyer": 0, "Stealth": 0, "Shielded": 0}
	var all := 0
	for h: Dictionary in town.get("houses", []):
		var s: Dictionary = D.stats(h.kind)
		all += h.n
		n[Words.WEIGHTS[s.weight].capitalize()] += h.n
		n.Flyer += h.n if s.get("air", false) else 0
		n.Stealth += h.n if s.get("passive", {}).get("hidden", false) else 0
		n.Shielded += h.n if s.get("bark", 0) > 0 else 0
	return n.keys().filter(func(t: String) -> bool: return all > 0 and n[t] * 2 >= all)


func _army_tags(c: Vector2) -> void:
	var tags := tags_of(v.run.ahead())
	var size := Ui.BODY if Ui.low else Ui.TINY
	var wide: float = tags.reduce(func(sum: float, t: String) -> float: return sum + Ui.text_w(t, size) + 16.0, -4.0)
	var at := Ui.snap(Vector2(c.x - wide / 2.0, c.y - 9.0))
	for t: String in tags:
		var r := Rect2(at, Vector2(Ui.text_w(t, size) + 12.0, 20.0 if Ui.low else 18.0))
		Ui.slot(v.ui, r)
		Ui.text(v.ui, r.get_center(), t, size, Ui.MUTED)
		at.x += r.size.x + 4.0


## The sign of the rule all of a faction have, which tells it.
func _camp_sign(foes: Dictionary, at: Vector2) -> void:
	for c: Dictionary in Texts.camp(foes):
		Ui.slot(v.ui, Rect2(at, Vector2.ZERO).grow(15), Color(foes.color).darkened(0.1), Ui.CARD)
		v._pixel_icon(v.ui, Sprites.pixel(c.icon), at, 24.0)
		_note(Rect2(at, Vector2.ZERO).grow(22.0 if Ui.low else 16.0), c.name, Words.fill(c.says, c.of))


## The bosses of the other side under the bar of its army, side by side: a name and a bar for each, in pieces where he has parts or forms still to
## come, and a clock while one lies there who gets up again.
func _draw_bosses(r: Rect2, y: float) -> void:
	var all: Array = v.bosses()
	var each: float = (r.size.x + 10.0) / maxi(all.size(), 1) - 10.0
	for i in all.size():
		var b: Dictionary = all[i]
		var x := r.position.x + i * (each + 10.0)
		var most: float = b.segs.reduce(func(sum: float, s: Array) -> float: return sum + s[1], 0.0)
		for s: Array in b.segs:
			var w := maxf(6.0, roundf((each - 4.0 * (b.segs.size() - 1)) * s[1] / most))
			Ui.bar(v.ui, Rect2(x, y, w, 9.0), clampf(s[0] / s[1], 0.0, 1.0), LIFE)
			x += w + 4.0
		Ui.float_text(v.ui, Vector2(r.position.x + i * (each + 10.0) + each, y + 19.0), b.name + (" %d" % ceili(b.t) if b.t > 0.0 else ""), Ui.BODY, DAY if b.t > 0.0 else Ui.TEXT, HORIZONTAL_ALIGNMENT_RIGHT)


const ACT_LONG := 2.3 # seconds the name of an act stands over the land


## An act begins: its name comes in over the land behind a blade, stands a moment and goes on out. Nothing waits for it.
func _draw_act() -> void:
	if v.run.ahead().is_empty():
		return
	var t: float = Motion.now - v.act_since
	if t >= ACT_LONG or v.menu:
		return
	var ui: Node2D = v.ui
	var all := Ui.whole(v.screen)
	var left: float = shop_rect().end.x + 10.0
	var y := roundf(v.screen.get_center().y)
	var gone := clampf((t - ACT_LONG + 0.4) / 0.4, 0.0, 1.0)
	var here := Motion.out(minf(1.0, t / 0.35)) * (1.0 - gone * gone)
	var was := Ui.veil
	Ui.veil *= here
	Ui.shift(ui, Vector2((1.0 - Motion.out(minf(1.0, t / 0.35))) * 220.0 - gone * gone * 220.0, 0) * Motion.amount())
	for band: Array in [[-60.0, 120.0, Color(Ui.INK, 0.82)], [-64.0, 4.0, Ui.ACCENT], [60.0, 4.0, Ui.ACCENT]]:
		ui.draw_rect(Ui.snapped_rect(Rect2(left, y + band[0], all.end.x - left + 260.0, band[1])), Color(band[2], band[2].a * Ui.veil))
	var x: float = (left + v.screen.end.x) / 2.0
	Ui.text(ui, Vector2(x, y), v.run.act().name, 4.0, Ui.TEXT)
	Ui.pop(ui)
	Ui.veil = was


const SKULL := [".###.", "#.#.#", "#####", ".#.#."]


## The sign of a strong enemy, on a pip.
func _skull(at: Vector2, col: Color) -> void:
	for y in SKULL.size():
		for x in SKULL[y].length():
			if SKULL[y][x] == "#":
				v.ui.draw_rect(Ui.snapped_rect(Rect2(at + Vector2(x - 2.5, y - 2.0) * Ui.P, Vector2(Ui.P, Ui.P))), col)


const HEART := [".##.##.", "#######", "#######", ".#####.", "..###..", "...#..."]
const HEART_P := 3.0 # a square of it
const HEART_W := 26.0 # from one to the next


## A life, or the place of a lost one, swollen by `more`.
func _heart(at: Vector2, full: bool, more := 0.0) -> void:
	var p := HEART_P * (1.0 + more / 18.0)
	at -= Vector2(3.5, 3.0) * (p - HEART_P)
	for layer in 3: # the ink round it, the fill, its light
		for y in HEART.size():
			for x in HEART[y].length():
				if HEART[y][x] == "#" and (layer < 2 or full and [x, y] in [[1, 1], [2, 1], [1, 2]]):
					var r := Rect2(at + Vector2(x, y) * p, Vector2(p, p))
					v.ui.draw_rect(Ui.snapped_rect(r.grow(2.0) if layer == 0 else r), Color([Ui.INK, LIFE if full else Ui.LINE, LIFE.lightened(0.45)][layer], Ui.veil))


func _pip(at: Vector2, col: Color, more := 0.0) -> void:
	Ui.box(v.ui, Rect2(at, Vector2(14, 14)).grow(more), col, 1, Ui.INK, 1)


func _buy_button(r: Rect2, label: String, cost: int, action: String) -> void:
	var on: bool = cost >= 0 and v.run.copper >= cost
	Ui.press(v.ui, r, Ui.button_fill(false, false, on), v._hot(r) and on, on)
	var price := "Free" if cost == 0 else "%d%s" % [cost, Ui.COPPER]
	var wide := Ui.text_w(label) + 12.0 + Ui.text_w(price)
	var at := Vector2(r.get_center().x - wide / 2.0, r.get_center().y)
	Ui.text(v.ui, at, label, Ui.BODY, Ui.TEXT if on else Ui.FAINT, HORIZONTAL_ALIGNMENT_LEFT)
	Ui.text(v.ui, at + Vector2(wide, 0), price, Ui.BODY, DAY if on else Ui.FAINT, HORIZONTAL_ALIGNMENT_RIGHT)
	Ui.pop(v.ui)
	if cost >= 0:
		v._hits.append([r, action])


## Whether slot `i` looks as if it can be taken. On a full board it does: that nothing takes it there says to merge or sell.
func takes(i: int) -> bool:
	return v.run.bar_buy(i) in ["", "full"]


## Sends a unit, `what` its slot holds, from the plot that earned it to the shop.
func fly(what: Dictionary, plot: int, later := 0.0) -> void:
	for i: int in rows():
		if is_same(v.run.slot(i), what):
			show(i)
	if Motion.full():
		_flights.append([what, plot, Motion.now + 0.1 + later])


## When what a slot holds comes in from its flight, below 0 if it is on none.
func _lands(s: Dictionary) -> float:
	for f: Array in _flights:
		if is_same(f[0], s):
			return f[2] + FLIGHT
	return -1.0


func _draw_flights() -> void:
	var n: int = v.run.shop.size() + v.run.gifts.size()
	for f: Array in _flights.duplicate():
		var to := -1
		for i in n:
			if is_same(v.run.slot(i), f[0]):
				to = i
		var t: float = (Motion.now - f[2]) / FLIGHT
		if to < 0 or t >= 1.0:
			_flights.erase(f)
			if to >= 0:
				Motion.kick(["slot", to].hash() * 4, 16.0)
			continue
		if t <= 0.0:
			continue
		var from: Vector2 = v.hud_at_tile(v.m.spot(R.plot_at(f[1])))
		var end := slot_rect(to)
		end.position.y = clampf(end.position.y, list_rect().position.y, list_rect().end.y - end.size.y)
		end = Rect2(end.position + Vector2(5, 5), Vector2(end.size.y - 10, end.size.y - 10))
		var way := func(k: float) -> Vector2:
			k = smoothstep(0.0, 1.0, k)
			return from.lerp(end.get_center(), k) - Vector2(0, 150.0 * sin(PI * k))
		for i in 9:
			var k := t - 0.028 * (i + 1)
			if k > 0.0:
				var s := Ui.P * roundf(5.0 - i * 0.45)
				v.ui.draw_rect(Ui.snapped_rect(Rect2(way.call(k) - Vector2.ONE * s / 2.0, Vector2.ONE * s)), Color(DAY if i % 2 else Ui.TEXT, 1.0 - i / 9.0))
		var size := end.size * lerpf(0.55, 1.0, t)
		var r := Rect2(way.call(t) - size / 2.0, size)
		Ui.box(v.ui, r, v.TIERS[R.tier_of(v.run.who, f[0].kind)].darkened(0.55), 2, DAY, 0)
		face(v.ui, f[0].kind, r.grow(-Ui.P))


## A unit on offer in the colour of its tier and what it costs. `seen` is what of it can be pressed.
func _draw_slot(r: Rect2, i: int, since: float, seen: Rect2) -> void:
	var run = v.run
	var s: Dictionary = run.slot(i)
	var lands := _lands(s)
	Ui.slot(v.ui, r, DAY if lands > Motion.now else Ui.INK, Ui.CARD.darkened(0.2))
	if seen.has_area():
		v._hits.append([seen, "slot:%d" % i])
	if lands > Motion.now: # it can be bought already, as nothing waits for motion
		return
	var held: bool = v.dragging() and v.carry.get("slot", -1) == i
	var can: bool = takes(i)
	var hot: bool = (seen.has_area() and v._hot(seen) and not v.dragging() and not gripped() or held) and can and v.phase == "build"
	var col: Color = v.TIERS[R.tier_of(run.who, s.kind)]
	var gift: bool = i >= run.shop.size()
	var cold: bool = run.frozen(i)
	if Motion.since(["cold", i], cold) == 0.0:
		Motion.kick(["slot", i].hash() * 4, 14.0)
	# What is new on offer comes in from the left, one after the other; under the pointer it leans out to the land.
	var felt := Ui.touch(["slot", i].hash() * 4, hot)
	var fresh := Motion.pop(Motion.now - since, 0.4)
	Ui.shift(v.ui, Vector2(7.0 * felt.x - 5.0 * felt.y - 70.0 * (1.0 - fresh), 0) * Motion.amount())
	var fill := Ui.CARD.lerp(FROST, 0.4) if cold else Ui.CARD.lightened(0.07 + 0.07 * clampf(felt.x, 0.0, 1.0))
	Ui.box(v.ui, r, fill.lightened(0.35 * felt.z), 2, FROST if cold else DAY if gift else col if hot else Ui.INK, 1, 2)
	var pic := Rect2(r.position + Vector2(5, 5), Vector2(r.size.y - 10, r.size.y - 10))
	Ui.slot(v.ui, pic, Ui.INK, col.darkened(0.6))
	var q := Motion.speed(["slot", i].hash() * 4) * 0.008 * Motion.amount()
	Ui.swell(v.ui, Vector2(pic.get_center().x, pic.end.y - 6.0), Vector2(1.0 - q, 1.0 + q))
	face(v.ui, s.kind, pic.grow(-Ui.P), Color.WHITE if can else Color(1, 1, 1, 0.45))
	Ui.pop(v.ui)
	var from := Vector2(pic.end.x + 10, r.position.y)
	var name: String = D.UNITS[s.kind].name
	var lines: Array = [name] if Ui.text_w(name) < r.end.x - from.x - 4 else Array(name.split(" "))
	for k in lines.size():
		Ui.text(v.ui, from + Vector2(0, r.size.y * 0.32 + (k - (lines.size() - 1) / 2.0) * 18), lines[k], Ui.BODY, Ui.TEXT if can else Ui.FAINT, HORIZONTAL_ALIGNMENT_LEFT)
	Ui.text(v.ui, from + Vector2(0, r.size.y * 0.7), "Free" if s.price == 0 else "%d%s" % [s.price, Ui.COPPER], Ui.BODY, DAY if run.copper >= s.price else Ui.FAINT, HORIZONTAL_ALIGNMENT_LEFT)
	if cold:
		_draw_ice(r, pic)
	if v.marked(i) or held:
		Ui.rim(v.ui, r, Ui.TEXT, 2, 2)
	Ui.pop(v.ui)


## A slot that is frozen: a rim of ice with icicles, ice over the picture, and a big snowflake.
func _draw_ice(r: Rect2, pic: Rect2) -> void:
	var ui: Node2D = v.ui
	var p := Ui.P
	ui.draw_rect(Ui.snapped_rect(pic), Color(FROST, 0.3))
	for i in 3: # light on the ice
		for k in 7:
			ui.draw_rect(Ui.snapped_rect(Rect2(pic.position + Vector2(12 + i * 5 + k * 2, 26 - k * 2 + i * 14) * p / 2.0, Vector2(p, p))), Color(ICE, 0.55))
	for e: Rect2 in [Rect2(r.position, Vector2(r.size.x, 2 * p)), Rect2(r.position.x, r.end.y - 2 * p, r.size.x, 2 * p), Rect2(r.position, Vector2(2 * p, r.size.y)), Rect2(r.end.x - 2 * p, r.position.y, 2 * p, r.size.y)]:
		ui.draw_rect(Ui.snapped_rect(e), FROST)
	ui.draw_rect(Ui.snapped_rect(Rect2(r.position, Vector2(r.size.x, p))), ICE)
	var n := int(r.size.x / (3 * p))
	for i in n:
		var long: float = ICICLES[i % ICICLES.size()] * p / 2.0
		var at := r.position + Vector2(i * 3 * p, 2 * p)
		if at.x > pic.end.x:
			long = minf(long, 2 * p) # clear of the name
		ui.draw_rect(Ui.snapped_rect(Rect2(at, Vector2(3 * p, long * 0.4))), FROST)
		ui.draw_rect(Ui.snapped_rect(Rect2(at + Vector2(p, 0), Vector2(p, long))), ICE)
	v._pixel_icon(ui, Sprites.pixel("icon_frost"), pic.end - Vector2(12, 12), 32.0)


# --- fighting ---

func _draw_fight() -> void:
	var ui: Node2D = v.ui
	var c := Vector2(roundf(v.screen.get_center().x), v.screen.position.y + 30)
	var left: float = v.duel.left()
	var gone: float = v.leaving()
	if gone > 0.0: # the round goes up and the armies come down in its place
		_draw_score(c.x + (shop_w() / 2.0 if Ui.low else 0.0), 1.0 - gone)
	Ui.shift(ui, Vector2(0, -(fight_h() + Ui.bleed[1]) * gone * Motion.amount()))
	var bar := minf(300.0, v.screen.size.x / 2.0 - 50.0 - 76.0 - 68.0) # clear of the menu button
	# The last seconds beat.
	var beat := 0.16 * exp(-6.0 * (1.0 - fposmod(left, 1.0))) * Motion.amount() if left <= 10.0 and left > 0.0 and v.phase == "fight" else 0.0
	Ui.swell(ui, c, Vector2.ONE * (1.0 + beat))
	Ui.float_text(ui, c, str(ceili(left)), 2.0, Ui.TEXT if left > 10.0 else LIFE.lightened(0.2))
	Ui.pop(ui)
	if v.paused:
		Ui.swell(ui, c + Vector2(0, 39), Vector2.ONE * Motion.grow(0.5, Motion.lasting("paused"), 0.3))
		Ui.float_text(ui, c + Vector2(0, 39), "Paused", Ui.BODY, DAY)
		Ui.pop(ui)
	for i in 2:
		var s = v.m if i == 0 else v.m.rival
		var way := -1.0 if i == 0 else 1.0
		var align := HORIZONTAL_ALIGNMENT_LEFT if i == 0 else HORIZONTAL_ALIGNMENT_RIGHT
		var r := Rect2(c.x + way * 50 - (bar if i == 0 else 0.0), c.y - 6, bar, 14)
		var k: float = clampf(s.share(), 0.0, 1.0)
		_army_bar(r, i, k, v.SELECT if i == 0 else v.THEIRS)
		var face := Rect2(r.position.x - 76 if i == 0 else r.end.x + 8, v.screen.position.y + 6, 68, 68)
		_jiggled(face, "side %d" % i, func() -> void: _portrait(face, s.who))
		var town: Dictionary = s.town
		Ui.float_text(ui, Vector2(r.position.x if i == 0 else r.end.x, c.y + 20), s.who.name, Ui.BODY, Color(s.who.color).lightened(0.35), align)
		if v.run.ahead().is_empty():
			Ui.float_text(ui, Vector2(r.end.x if i == 0 else r.position.x, c.y + 20), "%d - %d" % [town.wins, town.losses], Ui.BODY, Ui.MUTED, HORIZONTAL_ALIGNMENT_RIGHT if i == 0 else HORIZONTAL_ALIGNMENT_LEFT)
		_note(face, s.who.name, _says_who(s.who))
		if i == 1:
			_camp_sign(s.town.get("foes", {}), Vector2(r.end.x - Ui.text_w(s.who.name, Ui.BODY) - 22.0, c.y + 24))
			_draw_bosses(r, c.y + 43)
		_draw_sleepers(s, Vector2(r.position.x + Ui.P if i == 0 else r.end.x - Ui.P, c.y + 46), -way)
	for i in 4:
		var b := speed_rect(i)
		var speed: int = [0, 2, 3, 5][i]
		var on: bool = v.speed == v.SPEEDS[speed] if i > 0 else v.paused
		Ui.press(ui, b, (Ui.ACCENT if i > 0 else DAY.darkened(0.25)) if on else Ui.CARD, v._hot(b) and v.phase == "fight")
		if i == 0:
			_pause_sign(b.get_center(), v.paused)
		else:
			Ui.text(ui, b.get_center(), "x%d" % v.SPEEDS[speed], Ui.BODY, Color.WHITE if on else Ui.TEXT)
		Ui.pop(ui)
		v._hits.append([b.grow(1.5) if Ui.low else b.grow_individual(1.5, 8, 1.5, 2), "speed:%d" % speed if i > 0 else "pause"])
	Ui.pop(ui)
	_draw_picked()
	if gone > 0.0: # the shop slides away as the camera leaves
		_shelf(shop_rect())
		_draw_shop(shop_rect())
	_draw_opening(c.x)


## The pause and the three speeds: under the clock, or on a phone down the right side, where a thumb is.
func speed_rect(i: int) -> Rect2:
	if Ui.low:
		return Rect2(v.screen.end.x - Ui.thick() - 4.0, v.screen.position.y + 68.0 + i * (Ui.thick() + 2.0), Ui.thick() - 2.0, Ui.thick() - 2.0)
	return Rect2(roundf(v.screen.get_center().x) - 124.0 + i * 63, v.screen.position.y + 88, 60, 30)


## Two bars, or the arrow that goes on.
func _pause_sign(c: Vector2, paused: bool) -> void:
	if paused:
		for i in 6:
			v.ui.draw_rect(Ui.snapped_rect(Rect2(c + Vector2(i - 2.5, -6 + i) * Ui.P * Vector2(1.0, 0.0) + Vector2(0, -(6 - i) * Ui.P), Vector2(Ui.P, (6 - i) * 2.0 * Ui.P))), Color.WHITE)
		return
	for x in [-3, 1]:
		v.ui.draw_rect(Ui.snapped_rect(Rect2(c + Vector2(x, -4) * Ui.P, Vector2(2, 8) * Ui.P)), Ui.TEXT)


## How much of an army is left. It goes down smoothly, and what was just lost is still seen, pale, for a moment.
func _army_bar(r: Rect2, i: int, k: float, col: Color) -> void:
	var part := func(share: float) -> Rect2:
		var wide := snappedf(r.size.x * clampf(share, 0.0, 1.0), Ui.P)
		return Rect2(r.end.x - wide if i == 0 else r.position.x, r.position.y, wide, r.size.y)
	Ui.slot(v.ui, r.grow(Ui.P), Ui.INK, Ui.BG)
	var lost := Motion.to(["lost", i], k, [3.5, 1.0])
	var now := Motion.to(["army", i], k, Motion.GLIDE)
	if lost > now + 0.004:
		Ui.slab(v.ui, part.call(lost), Color("ffe9c4"))
	if k > 0.0:
		var full: Rect2 = part.call(now)
		Ui.slab(v.ui, full, col)
		Ui.slab(v.ui, Rect2(full.position, Vector2(full.size.x, Ui.P)), col.lightened(0.35))
		Ui.slab(v.ui, Rect2(full.position.x, full.end.y - Ui.P, full.size.x, Ui.P), col.darkened(0.3))


const SLEEPER := 32.0 # HUD units their faces are wide


## The sleepers of a side, who wake one after another, from `at` on in the direction `way`, `at` in the middle of the row.
func _draw_sleepers(s, at: Vector2, way: float) -> void:
	var ui: Node2D = v.ui
	var sleepers: Array = s.asleep + s.rising.map(func(r: Dictionary) -> Dictionary: return r.unit)
	for i in sleepers.size():
		var box := Rect2(at.x if way > 0.0 else at.x - SLEEPER, at.y - SLEEPER / 2.0, SLEEPER, SLEEPER)
		var up: bool = i >= s.asleep.size()
		Ui.slot(ui, box, DAY if up and fmod(v._time, 0.3) < 0.15 else Ui.INK, Ui.CARD)
		face(ui, sleepers[i].kind, box.grow(-Ui.P), Color.WHITE if up else Color(0.66, 0.62, 0.72))
		_note(box, D.UNITS[sleepers[i].kind].name, Words.about(sleepers[i].kind))
		at.x += way * (SLEEPER + 4.0)


## Ready... and FIGHT!, which is still fading while they march.
func _draw_opening(x: float) -> void:
	var t: float = v.opening
	var at := Vector2(x, v._open_view().get_center().y - 40.0)
	if t < 0.0 or v.paused: # it would hide units
		return
	if t < v.READY:
		Ui.swell(v.ui, at, Vector2.ONE * Motion.grow(0.5, t, 0.4))
		Ui.float_text(v.ui, at, "Ready...", 2.0, Ui.TEXT)
		Ui.pop(v.ui)
	elif t < v.OPENED:
		var k: float = (t - v.READY) / (v.OPENED - v.READY)
		# It slams down on the land.
		Ui.swell(v.ui, at, Vector2.ONE * (1.0 + 1.1 * pow(1.0 - minf(1.0, k * 4.0), 2.0) * Motion.amount() + 0.15 * k * Motion.amount()), -0.05 * Motion.amount())
		Ui.float_text(v.ui, at, "FIGHT!", 3.0, Color(DAY, minf(1.0, 2.2 - 2.2 * k)))
		Ui.pop(v.ui)


## Whoever was clicked, of either side; nothing while there is nobody.
func _draw_picked() -> void:
	var z: Dictionary = v.mine_looked()
	if not z.is_empty():
		_box([z.pos])
		v.card.mine(z)
		Ui.pop(v.ui)
		return
	if v._chosen().is_empty() and not v.body_of(v.watched).has("body"):
		_sink()
		return
	var them: Array = v.watching()
	_box([maxi(v._chosen().size(), them.size()), v._chosen()[0] if not v._chosen().is_empty() else v.watched])
	var x: Dictionary = v.body_of(v._chosen()[0] if v._chosen().size() == 1 else v.watched)
	if v._chosen().size() > 1:
		_draw_many()
	elif them.size() > 1:
		edge = Ui.BAD
		v.as_chosen(them, _draw_many)
		edge = Ui.INK
	elif x.has("body"):
		# One of theirs, on a card its own side would see.
		v._as_rival(func() -> void: _draw_one(x.body, Ui.BAD))
	else:
		_draw_one(x)
	Ui.pop(v.ui)


func _draw_result() -> void:
	var t := Motion.lasting("result")
	Ui.dim(v.ui, v.screen, 0.4 * Motion.out(t))
	v._hits.append([Ui.whole(v.screen), "modal"])
	Ui.swell(v.ui, v.screen.get_center(), Vector2.ONE * Motion.grow(0.6, t, 0.5))
	Ui.veil *= Motion.fade(t)
	_result_card(t)
	Ui.pop(v.ui)


## How the fight went, `t` seconds after it came up: the word drops in, then the pip it won or lost.
func _result_card(t: float) -> void:
	var said: Array = SAID[v.outcome]
	var ui: Node2D = v.ui
	var c: Vector2 = v.screen.get_center()
	Ui.panel(ui, Rect2(c - Vector2(210, 130), Vector2(420, 260)))
	var k := Motion.pop(t - 0.08, 0.45)
	Ui.swell(ui, c - Vector2(0, 84), Vector2.ONE * Motion.grow(1.7, t - 0.08, 0.45), 0.12 * (1.0 - k) * Motion.amount())
	Ui.text(ui, c - Vector2(0, 84), said[0], 3.0, Color(Color(said[1]), clampf(t * 12.0, 0.0, 1.0)))
	Ui.pop(ui)
	Ui.text(ui, c - Vector2(0, 42), "against %s" % v.m.rival.who.name if v.run.ahead().is_empty() else "%s, round %d" % [v.Zombies.act_at(v.foe.round, v.run.acts).name, (int(v.foe.round) - 1) % v.run.LONG + 1], Ui.BODY, Ui.MUTED)
	_pips_row(c + Vector2(0, -6), v.outcome, t - 0.38, true)
	var next := Rect2(c + Vector2(-110, 46), Vector2(220, Ui.thick() if Ui.low else 58.0))
	Ui.button(ui, next, "Next", true, v._hot(next), true, Ui.HEAD)
	v._hits.append([next, "r_next"])


const FIGHTS := 5 # shown at a time


## The wins of the five fights one is among, and the lives left if `lives`, their middle at the top at `c`; past the victory the wins
## are a number. The one that came or went last, by `outcome`, does so at `t` 0. Returns where they are.
func _pips_row(c: Vector2, outcome := 0, t := INF, lives := false) -> Rect2:
	var run = v.run
	var count := "%d wins" % run.wins
	# Those of the fight just won stay until one goes on.
	var acts: bool = not run.ahead().is_empty()
	var many := FIGHTS
	var from_at: int = mini((run.stage() - 1 if acts else run.wins) if outcome != 1 else run.wins - 1, run.goal() - 1) / many * many
	var wide: float = Ui.text_w(count) if run.endless else many * 16.0 - 2.0
	var hearts: float = 18.0 + run.lives() * HEART_W if lives else 0.0
	var from := Ui.snap(Vector2(c.x - (wide + hearts) / 2.0, c.y))
	var strong := many - 1 if acts else -1
	var more := 6.0 * (1.0 - Motion.pop(t, 0.4)) * Motion.amount() if t > 0.0 else 0.0
	var done: bool = t > 0.0
	if run.endless:
		Ui.float_text(v.ui, from + Vector2(0, 7), count, Ui.BODY, DAY, HORIZONTAL_ALIGNMENT_LEFT)
	else:
		for i in many:
			var won: int = run.wins - from_at
			var last: bool = outcome == 1 and i == won - 1
			_pip(from + Vector2(i * 16, 0), DAY if i < won and (done or not last) else Ui.LINE, (more if last else 0.0) + (2.0 if i == strong else 0.0))
			if i == strong:
				_skull(from + Vector2(i * 16 + 7, 7), Ui.INK if i < won else LIFE)
	for i in run.lives() if lives else 0:
		var last: bool = outcome == -1 and i == run.lives() - run.losses
		_heart(from + Vector2(wide + 18.0 + i * HEART_W, -2), i < run.lives() - run.losses or last and not done, more if last else 0.0)
	return Rect2(from + Vector2(0, -34), Vector2(wide + hearts, 52))


## The run is over: how far it came, and the town it ended with.
func _draw_run_end() -> void:
	var run = v.run
	var ui: Node2D = v.ui
	var t := Motion.lasting("end")
	Ui.dim(ui, v.screen, lerpf(0.4, 0.78, Motion.out(t)))
	v._hits.append([Ui.whole(v.screen), "modal"])
	var c: Vector2 = v.screen.get_center()
	var box := Rect2(c - Vector2(300, 190), Vector2(600, 380))
	Ui.swell(ui, c, Vector2.ONE * Motion.grow(0.75, t, 0.5))
	Ui.veil *= Motion.fade(t)
	Ui.panel(ui, box)
	var won: bool = run.won()
	var horde: bool = not run.ahead().is_empty()
	Ui.swell(ui, Vector2(c.x, box.position.y + 50), Vector2.ONE * Motion.grow(1.6, t - 0.1, 0.45))
	Ui.text(ui, Vector2(c.x, box.position.y + 50), ("Victory" if won else "Defeat") if horde else "Ten wins" if won and not run.endless else "%d win%s" % [run.wins, "" if run.wins == 1 else "s"], 3.0, DAY if won else Ui.TEXT)
	Ui.pop(ui)
	_portrait(Rect2(c.x - 34, box.position.y + 94, 68, 68), run.who)
	Ui.text(ui, Vector2(c.x, box.position.y + 190), ("%s with %s, %d of 15 rounds, best %d" if horde else "%s with %s, %d rounds, best %d wins") % [run.who.name, R.PACKS[run.who.pack].name, run.wins if horde else run.history.size(), maxi(run.wins, v.Best.of(v.best_key()))], Ui.BODY, Ui.MUTED)
	var plots: Array = run.houses.keys()
	plots.sort()
	for i in plots.size():
		var h: Dictionary = run.houses[plots[i]]
		var r := Rect2(c.x + (i % 8 - minf(8, plots.size()) / 2.0) * 60, box.position.y + 212 + i / 8 * 46, 56, 42)
		# The town it ended with, house by house.
		Ui.swell(ui, r.get_center(), Vector2.ONE * maxf(0.01, Motion.pop(t - 0.2 - 0.03 * i, 0.4)))
		Ui.slot(ui, r, Ui.INK, v.TIERS[R.tier_of(run.who, h.kind)].darkened(0.5))
		_face(h.makes, r.grow(-3))
		Ui.pop(ui)
	var rows := [["Endless", "r_on"]] if v.may_go_on() else []
	rows += [["Play again", "restart"], ["Leave", "r_next"]]
	for i in rows.size():
		v._button(Rect2(c.x + (i - rows.size() / 2.0) * 188 + 4, box.end.y - 74, 180, Ui.thick() if Ui.low else 54.0), rows[i][0], rows[i][1], i == 0)
	Ui.pop(ui)
