extends "res://view/mission_hud.gd"
## The screen of a run of rounds. While building: the shop down the left side with
## the commander, the copper and Ready, and the round and the score over the land. In a fight: how much of either army is left, who fights, the time that is left and the speed at the top, and the unit that was clicked. What is known of a unit stands
## in one box at the bottom, in both, once it is clicked. Then how it went. It only reads the run (`v.run`).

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
const UNDER := 152.0 # what is under the slots: the tier, reroll and Ready
const PLACE := Vector2(132, 104) # the place that freezes, thaws or sells what is in the hand
const LIFE := Color("dc4a4a")
const HELD := 0.09 # seconds the box at the bottom stays once the pointer has left
const SINKS := 0.18 # and takes to sink
const FLIGHT := 0.55 # seconds a unit offered for a new level takes to the shop
const CHOICE := Vector2(120, 124) # one of a pair, at most
const CHOICE_LOW := 102.0 # how wide it is on a phone
const OR := 18.0 # between the two
const GIVEN_UP := 0.45 # seconds the one that was not bought is seen to go
const SAID := {1: ["Won", "f2bf45"], 0: ["Draw", "b8afa4"], -1: ["Lost", "dc4a4a"]}


var _offered: Array = [] # by slot: [what is on offer there, when that came in]
var _flights: Array = [] # units on their way from the plot that earned them to the shop: [what the slot holds, plot, when it leaves]
var _paired := {} # pair -> [[what a slot holds, where it was drawn last] for both]
var _given_up: Array = [] # [what was not bought of a pair, where, when]
var _looked: Array = [] # what looked_at() told last
var _boxed_at := -INF # when the box at the bottom was last up
var _tellers: Array = [] # the rectangles that only tell about themselves


func open() -> void:
	orders.v = v
	_flights.clear()
	_paired.clear()
	_given_up.clear()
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
	return 66.0 if Ui.low else SLOTS_Y


func under() -> float:
	return Ui.thick() + 10.0 if Ui.low else UNDER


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
	return v.act(action) or action.begins_with("unit:") and super(action)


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


func _menu_button() -> void:
	var r := Rect2(v.screen.end.x - 50, v.screen.position.y + 12, 38, 32)
	if Ui.low:
		r = Rect2(v.screen.end.x - 62, v.screen.position.y + 6, 54, 48)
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


## What he does, and what the pack he plays brings.
func _says_who(who: Dictionary) -> String:
	return "%s\n%s" % [Words.fill(who.rule, who), PackArt.says(who)]


# --- building ---

func shop_rect() -> Rect2:
	return Rect2(v.screen.position - Vector2(roundf((shop_w() + 8.0 + Ui.bleed[0]) * (1.0 - v.leaving())), 0), Vector2(shop_w(), v.screen.size.y))


## Slot `i` of `n`. Those of a pair are beside the shop.
func slot_rect(i: int, n: int) -> Rect2:
	var pairs := _pairs()
	for k in pairs.size():
		if i in pairs[k]:
			var frame := pair_rect(k, pairs.size())
			var rim := 8.0 if _roomy(frame) else 3.0
			var wide := (frame.size.x - 2.0 * rim - OR) / 2.0
			return Rect2(frame.position + Vector2(rim + pairs[k].find(i) * (wide + OR), rim), Vector2(wide, frame.size.y - 2.0 * rim))
	n -= pairs.reduce(func(sum: int, p: Array) -> int: return sum + p.size(), 0)
	var shop := shop_rect()
	var gap := 4.0 if Ui.low else SLOT_GAP
	var high := minf(84.0, floorf((shop.size.y - slots_y() - under() + gap) / n) - gap)
	var side := 8.0 if Ui.low else 12.0
	return Rect2(shop.position.x + side, shop.position.y + slots_y() + i * (high + gap), shop.size.x - 2.0 * side - (0.0 if Ui.low else 2.0), high)


## The slots of each pair on offer.
func _pairs() -> Array:
	var out := {}
	for i in v.run.gifts.size():
		if v.run.gifts[i].has("pair"):
			out.get_or_add(v.run.gifts[i].pair, []).append(v.run.shop.size() + i)
	return out.values()


## The frame round pair `k` of `n`, on the land beside the shop, over the place that freezes.
func pair_rect(k: int, n: int) -> Rect2:
	var wide := 2.0 * (CHOICE_LOW if Ui.low else CHOICE.x) + OR + 16.0
	var top: float = v.screen.position.y + (6.0 if Ui.low else SLOTS_Y)
	var gap := 4.0 if Ui.low else SLOT_GAP
	var high := minf(CHOICE.y + 16.0, floorf((pad_rect().position.y - top) / n) - gap)
	return Rect2(shop_rect().end.x + (8.0 if Ui.low else 12.0) - roundf((wide + 24.0) * (1.0 - v.leaving())), top + k * (high + gap), wide, high)


## Whether a pair has the height for names.
func _roomy(frame: Rect2) -> bool:
	return frame.size.y >= 104.0


## The slot under a point, -1 for none.
func slot_under(at: Vector2) -> int:
	var n: int = v.run.shop.size() + v.run.gifts.size()
	for i in n:
		if slot_rect(i, n).has_point(at):
			return i
	return -1


func _draw_build() -> void:
	var run = v.run
	var ui: Node2D = v.ui
	var shop := shop_rect()
	var came := Motion.out(v.since_phase())
	_draw_score(roundf(v.screen.get_center().x + (shop_w() / 2.0 if Ui.low else 0.0)), 1.0 - came)
	Ui.shift(ui, Vector2(-(shop_w() + 16.0 + Ui.bleed[0]) * (1.0 - came) * Motion.amount(), 0))
	_shelf(shop)
	# With a house in the hand the shop makes room for what it sells for.
	var sells: bool = v.dragging() and v.carry.has("plot") and not v.carry.has("tap")
	var aside := Motion.to("sells", float(sells), Motion.GLIDE)
	if not sells or aside < 0.99 and Motion.full():
		var had: int = v._hits.size()
		Ui.shift(ui, Vector2(-(shop_w() + 10.0 + Ui.bleed[0]) * aside * Motion.amount(), 0))
		_draw_shop(shop)
		Ui.pop(ui)
		if sells:
			v._hits.resize(had)
	Ui.shift(ui, Vector2(-(2.0 * CHOICE.x + 60.0) * (1.0 - came) * Motion.amount(), 0))
	_draw_pairs()
	Ui.pop(ui)
	if sells:
		var on: bool = v.target().to == "sell"
		var over := Motion.to("sell on", float(on))
		if on:
			Ui.slab(ui, shop.grow_individual(8.0 + Ui.bleed[0], 8.0 + Ui.bleed[1], 0, 8.0 + Ui.bleed[3]), Color(v.Arrow.TONES.sell, 0.18))
		Ui.swell(ui, shop.get_center(), Vector2.ONE * (Motion.grow(0.7, Motion.lasting("sell"), 0.35) + 0.12 * over * Motion.amount()))
		Ui.text(ui, shop.get_center() - Vector2(0, 16), "Sell", 2.0, Ui.TEXT if on else Ui.MUTED)
		Ui.text(ui, shop.get_center() + Vector2(0, 20), "+%d%s" % [run.worth(v.carry.plot), Ui.COPPER], 2.0, DAY if on else Ui.MUTED)
		Ui.pop(ui)
	Ui.pop(ui)
	_draw_flights()
	_draw_looked()
	if not sells and came >= 1.0:
		_draw_pad()


## Freeze or Thaw for a unit of the shop in the hand, Sell for one of the grid: a tap on it does that to the one selected, and so does letting go of
## one over it. While one of the grid is dragged, all of the shop is that place instead.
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
		Ui.text(ui, mid + Vector2(0, r.size.y / 2.0 - 18.0), "Thaw" if v.run.frozen(h.slot) else "Freeze", Ui.BODY, ink)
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
	var run = v.run
	var side := 8.0 if Ui.low else 12.0
	var bust := 54.0 if Ui.low else BUST_W
	var who := Rect2(shop.position + Vector2(side, 6.0 if Ui.low else 9.0), Vector2(bust, bust))
	_jiggled(who, "who", func() -> void: _portrait(who, run.who))
	_note(who, run.who.name, _says_who(run.who))
	var purse := Vector2(shop.end.x - side - 4.0, who.get_center().y)
	var size := 2.0
	if Ui.low:
		size = Ui.HEAD
		purse.y = who.position.y + 13.0
	if Motion.since("copper", run.copper) == 0.0:
		Motion.kick("purse", 7.0)
	var more := Motion.to("purse", 0.0)
	Ui.swell(v.ui, purse - Vector2(34, 0), Vector2(1.0 + more, 1.0 + more * 1.3))
	Ui.text(v.ui, purse, "%d%s" % [run.copper, Ui.COPPER], size, DAY.lightened(clampf(absf(more) * 2.0, 0.0, 0.5)), HORIZONTAL_ALIGNMENT_RIGHT)
	Ui.pop(v.ui)
	var n: int = run.shop.size() + run.gifts.size()
	var had := _offered
	_offered = range(n).map(func(i: int) -> Variant:
		for o: Variant in had:
			if o != null and is_same(o[0], run.slot(i)):
				return o
		return null)
	for i in n:
		if not run.slot(i).has("pair"):
			_draw_slot(slot_rect(i, n), i)
	if Ui.low:
		# All that is pressed in one row for the thumb, and the tier beside the commander.
		_draw_tier(Rect2(who.end.x + 10.0, who.position.y + 28.0, shop.end.x - side - who.end.x - 12.0, 26.0))
		var row := Rect2(shop.position.x + side, shop.end.y - Ui.thick() - 4.0, shop.size.x - 2.0 * side, Ui.thick())
		_buy_button(Rect2(row.position, Vector2(76, Ui.thick())), "Reroll", run.reroll_cost(), "r_reroll", "R")
		_ready_button(Rect2(row.position + Vector2(79, 0), Vector2(row.size.x - 79.0, Ui.thick())), Ui.HEAD)
		return
	var low := Vector2(shop.position.x + 12, shop.end.y - UNDER + 8)
	var wide := (SHOP_W - 26 - SLOT_GAP) / 2.0
	_draw_tier(Rect2(low, Vector2(wide, 60)))
	_buy_button(Rect2(low + Vector2(wide + SLOT_GAP, 0), Vector2(wide, 60)), "Reroll", run.reroll_cost(), "r_reroll", "R")
	_ready_button(Rect2(low + Vector2(0, 68), Vector2(SHOP_W - 26, 62)), 2.0)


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
	var flat := r.size.y < 40.0 # all in one line
	var word := "Tier %d" % run.tier
	Ui.text(v.ui, r.position + (Vector2(r.size.x / 2.0 if last else 9.0 + Ui.text_w(word) / 2.0, 13) if flat else Vector2(r.size.x / 2.0, 20)), word, Ui.BODY, col.lightened(0.25))
	if last:
		if not flat:
			Ui.text(v.ui, r.position + Vector2(r.size.x / 2.0, 42), "Highest", Ui.BODY, Ui.FAINT)
	else:
		var next: Color = v.TIERS[run.tier + 1]
		var takes: int = run.step() / R.TIER_ROUND
		var from := Vector2(Ui.text_w(word) + 18.0, 7) if flat else Vector2(12, 35)
		var each := (r.size.x - from.x - 8.0 if flat else 74.0) / takes
		for i in takes:
			var box := Rect2(r.position + from + Vector2(i * each, 0), Vector2(each - 2.0 * Ui.P, 12 if flat else 14))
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


## The round, the wins there are to get and the lives left.
func _draw_score(x: float, off := 0.0) -> void:
	var run = v.run
	Ui.shift(v.ui, Vector2(0, -80.0 * off * Motion.amount()))
	var y: float = v.screen.position.y + (14.0 if Ui.low else 22.0)
	Ui.float_text(v.ui, Vector2(x, y), "Round %d" % run.round, Ui.HEAD, Ui.TEXT)
	_note(_pips_row(Vector2(x, y + (14.0 if Ui.low else 22.0))), "%d wins, %d lives" % [run.wins, R.LIVES - run.losses], "%d losses: defeat." % R.LIVES if run.endless else "%d wins: victory. %d losses: defeat." % [R.WINS, R.LIVES])
	Ui.pop(v.ui)


func _pip(at: Vector2, col: Color, more := 0.0) -> void:
	Ui.box(v.ui, Rect2(at, Vector2(14, 14)).grow(more), col, 1, Ui.INK, 1)


func _buy_button(r: Rect2, label: String, cost: int, action: String, _key: String) -> void:
	var on: bool = cost >= 0 and v.run.copper >= cost
	Ui.press(v.ui, r, Ui.button_fill(false, false, on), v._hot(r) and on, on)
	Ui.text(v.ui, r.position + Vector2(r.size.x / 2.0, 20), label, Ui.BODY, Ui.TEXT if on else Ui.FAINT)
	Ui.text(v.ui, r.position + Vector2(r.size.x / 2.0, 42), "Free" if cost == 0 else "%d%s" % [cost, Ui.COPPER] if cost > 0 else "Highest", Ui.BODY, DAY if on else Ui.FAINT)
	Ui.pop(v.ui)
	if cost >= 0:
		v._hits.append([r, action])


## Whether slot `i` looks as if it can be taken. On a full board it does: that nothing takes it there says to merge or sell.
func takes(i: int) -> bool:
	return v.run.bar_buy(i) in ["", "full"]


## Sends a unit, `what` its slot holds, from the plot that earned it to the shop.
func fly(what: Dictionary, plot: int, later := 0.0) -> void:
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
		var end := slot_rect(to, n)
		end = _picture(end, f[0])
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


## Every two of which one can be bought, side by side in one frame. Once one is bought the other falls out of it and is gone.
func _draw_pairs() -> void:
	var ui: Node2D = v.ui
	var run = v.run
	var pairs := _pairs()
	var n: int = run.shop.size() + run.gifts.size()
	var now := {}
	for k in pairs.size():
		var frame := pair_rect(k, pairs.size())
		var id: int = run.slot(pairs[k][0]).pair
		now[id] = pairs[k].map(func(i: int) -> Array: return [run.slot(i), slot_rect(i, n)])
		Ui.shift(ui, Vector2(0, Motion.to(["pair", id], frame.position.y, Motion.GLIDE) - frame.position.y))
		Ui.swell(ui, frame.get_center(), Vector2.ONE * Motion.grow(0.7, Motion.lasting(["a pair", id]), 0.34))
		Ui.box(ui, frame, Ui.CARD, 2, FROST if run.frozen(pairs[k][0]) else DAY, 1, 2)
		v._hits.append([frame, "panel"])
		for i: int in pairs[k]:
			_draw_slot(slot_rect(i, n), i)
		if pairs[k].size() > 1:
			var sign := Rect2(frame.get_center() - Vector2(16, 12), Vector2(32, 24))
			Ui.slab(ui, sign, Ui.INK, 2)
			Ui.text(ui, sign.get_center(), "or", Ui.BODY, DAY)
		Ui.pop(ui)
		Ui.pop(ui)
	for id: int in _paired:
		if not now.has(id):
			for one: Array in _paired[id]:
				if one[0].kind != run.last:
					_given_up.append(one + [Motion.now])
	_paired = now
	_given_up = _given_up.filter(func(g: Array) -> bool: return Motion.now - g[2] < GIVEN_UP)
	for g: Array in _given_up:
		var t: float = (Motion.now - g[2]) / GIVEN_UP
		Ui.shift(ui, Vector2(0, 90.0 * t * t * Motion.amount()))
		Ui.fade(ui, 1.0 - t)
		_draw_offer(g[1], g[0], Ui.CARD, Ui.INK, false, 1.0 - t)
		Ui.pop(ui)
		Ui.pop(ui)


## Where the picture of what is on offer goes in its slot: on the left, or over the name in a pair that has the height.
func _picture(r: Rect2, s: Dictionary) -> Rect2:
	var side := r.size.y - 10.0
	if s.has("pair") and _roomy(r.grow(8.0)):
		side -= 18.0 * _name_lines(r) + 22.0
		return Rect2(r.position + Vector2(roundf((r.size.x - side) / 2.0), 5.0), Vector2(side, side))
	if s.has("pair"): # the price and the boxes need the rest
		side = minf(side, r.size.x - 54.0)
		return Rect2(r.position + Vector2(5.0, roundf((r.size.y - side) / 2.0)), Vector2(side, side))
	return Rect2(r.position + Vector2(5, 5), Vector2(side, side))


## How many lines the names in slots as wide as `r` take, the same for all pairs, or their pictures would differ.
func _name_lines(r: Rect2) -> int:
	return v.run.gifts.reduce(func(most: int, g: Dictionary) -> int: return maxi(most, _named(g.kind, r.size.x - 6.0).size()) if g.has("pair") else most, 1)


## The name of a kind in lines, a word on each if it is too long for one.
func _named(kind: String, wide: float) -> Array:
	var name: String = D.UNITS[kind].name
	return [name] if Ui.text_w(name) < wide else Array(name.split(" "))


## A unit on offer in the colour of its tier, what it costs, and how far the one of its kind is that it merges with.
func _draw_slot(r: Rect2, i: int) -> void:
	var run = v.run
	var s: Dictionary = run.slot(i)
	var lands := _lands(s)
	if _offered[i] == null or not is_same(_offered[i][0], s):
		_offered[i] = [s, Motion.now + 0.035 * i if lands < 0.0 else lands]
	Ui.slot(v.ui, r, DAY if lands > Motion.now else Ui.INK, Ui.CARD.darkened(0.2))
	if lands > Motion.now: # it can be bought already, as nothing waits for motion
		v._hits.append([r, "slot:%d" % i])
		return
	if s.is_empty():
		return
	var held: bool = v.dragging() and v.carry.get("slot", -1) == i
	var can: bool = takes(i)
	var hot: bool = (v._hot(r) and not v.dragging() or held) and can and v.phase == "build"
	var col: Color = v.TIERS[R.tier_of(run.who, s.kind)]
	var gift: bool = i >= run.shop.size()
	var cold: bool = run.frozen(i)
	if Motion.since(["cold", i], cold) == 0.0:
		Motion.kick(["slot", i].hash() * 4, 14.0)
	# What is new on offer comes in from the left, one after the other; under the pointer it leans out to the land.
	var felt := Ui.touch(["slot", i].hash() * 4, hot)
	var fresh := Motion.pop(Motion.now - _offered[i][1], 0.4)
	if s.has("pair"): # it has come by air, and rises in its frame
		Ui.shift(v.ui, Vector2(0, -4.0 * felt.x + 3.0 * felt.y) * Motion.amount())
	else:
		Ui.shift(v.ui, Vector2(7.0 * felt.x - 5.0 * felt.y - 70.0 * (1.0 - fresh), 0) * Motion.amount())
	var fill := Ui.CARD.lerp(FROST, 0.4) if cold else Ui.CARD.lightened(0.07 + 0.07 * clampf(felt.x, 0.0, 1.0))
	var edge: Color = FROST if cold else DAY if gift and not s.has("pair") else col if hot else Ui.INK
	_draw_offer(r, s, fill.lightened(0.35 * felt.z), edge, can, 1.0, Motion.speed(["slot", i].hash() * 4) * 0.008 * Motion.amount())
	v._hits.append([r, "slot:%d" % i])
	if cold:
		_draw_ice(r, _picture(r, s))
	if v.marked(i) or held:
		Ui.rim(v.ui, r, Ui.TEXT, 2, 2)
	Ui.pop(v.ui)


## The box of a unit on offer: its picture, `q` how much that is squashed, what it is called where there is room, and its price.
func _draw_offer(r: Rect2, s: Dictionary, fill: Color, edge: Color, can: bool, seen := 1.0, q := 0.0) -> void:
	Ui.box(v.ui, r, fill, 2, edge, 1, 2)
	var pic := _picture(r, s)
	Ui.slot(v.ui, pic, Ui.INK, v.TIERS[R.tier_of(v.run.who, s.kind)].darkened(0.6))
	Ui.swell(v.ui, Vector2(pic.get_center().x, pic.end.y - 6.0), Vector2(1.0 - q, 1.0 + q))
	face(v.ui, s.kind, pic.grow(-Ui.P), Color(1, 1, 1, (1.0 if can else 0.45) * seen))
	Ui.pop(v.ui)
	var ink := Ui.TEXT if can else Ui.FAINT
	var price := Vector2(pic.end.x + 10, r.position.y + r.size.y * 0.7)
	var row := price.y # of the boxes for how far it is merged
	if not s.has("pair"):
		var lines := _named(s.kind, r.end.x - pic.end.x - 14.0)
		for k in lines.size():
			Ui.text(v.ui, Vector2(price.x, r.position.y + r.size.y * 0.32 + (k - (lines.size() - 1) / 2.0) * 18), lines[k], Ui.BODY, ink, HORIZONTAL_ALIGNMENT_LEFT)
	elif _roomy(r.grow(8.0)):
		var lines := _named(s.kind, r.size.x - 6.0)
		price = Vector2(r.position.x + 8.0, r.end.y - 15.0)
		row = price.y
		for k in lines.size():
			Ui.text(v.ui, Vector2(r.get_center().x, (pic.end.y + price.y - 9.0) / 2.0 + 1.0 + (k - (lines.size() - 1) / 2.0) * 18), lines[k], Ui.BODY, ink)
	else:
		price = Vector2(pic.end.x + 5.0, r.position.y + r.size.y * 0.3)
	Ui.text(v.ui, price, "Free" if s.price == 0 else "%d%s" % [s.price, Ui.COPPER], Ui.BODY, DAY if v.run.copper >= s.price else Ui.FAINT, HORIZONTAL_ALIGNMENT_LEFT)
	var to: Array = v.run.takers(s.kind)
	if not to.is_empty():
		_draw_merged(v.run.houses[to[0]], Vector2(r.end.x - (8.0 if not s.has("pair") or _roomy(r.grow(8.0)) else 4.0), row))


## How far the house is that one more goes to, as on its plot: a dot for its level, a box for every copy the next one takes. `end` is
## the middle of the right side.
func _draw_merged(h: Dictionary, end: Vector2) -> void:
	var n := R.merge(v.run.who)
	for k in n:
		Ui.box(v.ui, Rect2(end.x - (n - k) * 14, end.y - 6, 12, 12), DAY if k < v.marks(h) else Ui.TRACK, 1, Ui.INK, 1)
	for k in h.level - 1:
		Ui.box(v.ui, Rect2(end.x - n * 14 - 16 - k * 14, end.y - 6, 12, 12), v.AMBER, 2, Ui.INK, 1)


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
		Ui.float_text(ui, Vector2(r.end.x if i == 0 else r.position.x, c.y + 20), "%d - %d" % [town.wins, town.losses], Ui.BODY, Ui.MUTED, HORIZONTAL_ALIGNMENT_RIGHT if i == 0 else HORIZONTAL_ALIGNMENT_LEFT)
		_note(face, s.who.name, _says_who(s.who))
		_draw_losses(s, Vector2(r.position.x + Ui.P if i == 0 else r.end.x - Ui.P, c.y + 46), -way)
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
		_draw_pairs()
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


const DROP := ["..r..", "..r..", ".rrr.", ".rrr.", "rrrrr", "rwrrr", "rrrrr", ".rrr."] # one of the steps, in HUD pixels
const POP := 0.5 # seconds a new step jumps
const SLEEPER := 32.0 # HUD units their faces are wide
var _steps := {} # seat -> [the step shown, when it came]


## How far Blood Scent is, for a side that has anybody it is for: a drop for every step, that fills as its units die, how much it gives,
## and the sleepers, who wake one after another. From `at` on in the direction `way`, `at` in the middle of the row.
func _draw_losses(s, at: Vector2, way: float) -> void:
	var ui: Node2D = v.ui
	var scented: bool = s.town.houses.any(func(h: Dictionary) -> bool: return R.entry(s.who, h.kind).get("scent", false))
	if scented:
		at.x += way * _draw_scent(s, at, way)
	var sleepers: Array = s.asleep + s.rising.map(func(r: Dictionary) -> Dictionary: return r.unit)
	for i in sleepers.size():
		var box := Rect2(at.x if way > 0.0 else at.x - SLEEPER, at.y - SLEEPER / 2.0, SLEEPER, SLEEPER)
		var up: bool = i >= s.asleep.size()
		Ui.slot(ui, box, DAY if up and fmod(v._time, 0.3) < 0.15 else Ui.INK, Ui.CARD)
		face(ui, sleepers[i].kind, box.grow(-Ui.P), Color.WHITE if up else Color(0.66, 0.62, 0.72))
		_note(box, D.UNITS[sleepers[i].kind].name, Words.about(sleepers[i].kind))
		at.x += way * (SLEEPER + 4.0)


## Returns how wide it is.
func _draw_scent(s, at: Vector2, way: float) -> float:
	var ui: Node2D = v.ui
	var shown: Array = _steps.get(s.seat, [0, -INF])
	if shown[0] != s.scent:
		shown = [s.scent, v._time if s.scent > shown[0] else -INF]
		_steps[s.seat] = shown
	var pop := clampf(1.0 - (v._time - shown[1]) / POP, 0.0, 1.0)
	var rule: Dictionary = R.PACKS[s.who.pack].scent
	var p := Ui.P
	var drop := Vector2(DROP[0].length(), DROP.size()) * p
	var n := roundi(rule.most / rule.rate)
	for i in n:
		var full := clampf(s.lost * 10.0 / maxi(1, s.began) - i, 0.0, 1.0)
		var from := Vector2(at.x + i * (drop.x + 6.0) if way > 0.0 else at.x - drop.x - i * (drop.x + 6.0), at.y - drop.y / 2.0 - (pop * 3 * p if i == s.scent - 1 else 0.0))
		for rim: bool in [true, false]:
			for y in DROP.size():
				for k in DROP[y].length():
					if DROP[y][k] == ".":
						continue
					var r := Rect2(from + Vector2(k, y) * p, Vector2(p, p))
					var col := Ui.TRACK
					if rim:
						col = Ui.INK
					elif full > 0.0 and y >= roundi((1.0 - full) * (DROP.size() - 1)):
						col = LIFE.darkened(0.45) if i >= s.scent else LIFE.lightened(0.6 if DROP[y][k] == "w" else 0.6 * pop)
					ui.draw_rect(Ui.snapped_rect(r.grow(p) if rim else r), col)
	var x := n * (drop.x + 6.0) + 2.0
	if s.scent > 0:
		Ui.float_text(ui, Vector2(at.x + way * x, at.y + 1.0), "+%d%%" % roundi(s.scented() * 100.0), Ui.BODY, LIFE.lightened(0.35 + 0.5 * pop), HORIZONTAL_ALIGNMENT_LEFT if way > 0.0 else HORIZONTAL_ALIGNMENT_RIGHT)
	_note(Rect2(at.x if way > 0.0 else at.x - x - 44.0, at.y - drop.y / 2.0, x + 44.0, drop.y), R.PACKS[s.who.pack].trait, "%d of %d units are gone. %s" % [s.lost, s.began, Words.fill(v.SCENT, rule)])
	return x + 50.0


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
	if v._chosen().is_empty() and not v.body_of(v.watched).has("body"):
		_sink()
		return
	_box([v._chosen().size(), v._chosen()[0] if not v._chosen().is_empty() else v.watched])
	var x: Dictionary = v.body_of(v._chosen()[0] if v._chosen().size() == 1 else v.watched)
	if v._chosen().size() > 1:
		_draw_many()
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
	Ui.text(ui, c - Vector2(0, 42), "against %s" % v.m.rival.who.name, Ui.BODY, Ui.MUTED)
	_pips_row(c + Vector2(0, -6), v.outcome, t - 0.38)
	var next := Rect2(c + Vector2(-110, 46), Vector2(220, Ui.thick() if Ui.low else 58.0))
	Ui.button(ui, next, "Next", true, v._hot(next), true, Ui.HEAD)
	v._hits.append([next, "r_next"])


## The wins and the lives left, their middle at the top at `c`; past the victory the wins are a number. The one that came or went last,
## by `outcome`, does so at `t` 0. Returns where they are.
func _pips_row(c: Vector2, outcome := 0, t := INF) -> Rect2:
	var run = v.run
	var count := "%d wins" % run.wins
	var wide: float = Ui.text_w(count) + 14.0 if run.endless else R.WINS * 16.0 + 14.0
	var from := Ui.snap(Vector2(c.x - (wide + R.LIVES * 16.0) / 2.0, c.y))
	var more := 6.0 * (1.0 - Motion.pop(t, 0.4)) * Motion.amount() if t > 0.0 else 0.0
	var done: bool = t > 0.0
	if run.endless:
		Ui.float_text(v.ui, from + Vector2(0, 7), count, Ui.BODY, DAY, HORIZONTAL_ALIGNMENT_LEFT)
	else:
		for i in R.WINS:
			var last: bool = outcome == 1 and i == run.wins - 1
			_pip(from + Vector2(i * 16, 0), DAY if i < run.wins and (done or not last) else Ui.LINE, more if last else 0.0)
	for i in R.LIVES:
		var last: bool = outcome == -1 and i == R.LIVES - run.losses
		_pip(from + Vector2(wide + i * 16, 0), LIFE if i < R.LIVES - run.losses or last and not done else Ui.LINE, more if last else 0.0)
	return Rect2(from + Vector2(0, -34), Vector2(wide + R.LIVES * 16, 52))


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
	var won: bool = run.wins >= R.WINS
	Ui.swell(ui, Vector2(c.x, box.position.y + 50), Vector2.ONE * Motion.grow(1.6, t - 0.1, 0.45))
	Ui.text(ui, Vector2(c.x, box.position.y + 50), "Ten wins" if won and not run.endless else "%d win%s" % [run.wins, "" if run.wins == 1 else "s"], 3.0, DAY if won else Ui.TEXT)
	Ui.pop(ui)
	_portrait(Rect2(c.x - 34, box.position.y + 94, 68, 68), run.who)
	Ui.text(ui, Vector2(c.x, box.position.y + 190), "%s with %s, %d rounds, best %d wins" % [run.who.name, R.PACKS[run.who.pack].name, run.history.size(), maxi(run.wins, v.Best.of(v.Best.pair(run.who)))], Ui.BODY, Ui.MUTED)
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
	rows += [["New run" if v.mode_of_run == "start" else "Play again", "restart"], ["Leave", "r_next"]]
	for i in rows.size():
		v._button(Rect2(c.x + (i - rows.size() / 2.0) * 188 + 4, box.end.y - 74, 180, Ui.thick() if Ui.low else 54.0), rows[i][0], rows[i][1], i == 0)
	Ui.pop(ui)
