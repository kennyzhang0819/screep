extends "res://view/mission_hud.gd"
## The screen of a run of rounds. While building: the shop down the left side with
## the commander, the copper and Ready, and the round and the score over the land. In a fight: how much of either army is left, who fights, the time that is left and the speed at the top, and the unit that was clicked. What is known of a unit stands
## in one box at the bottom, in both, once it is clicked. Then how it went. It only reads the run (`v.run`).

const R := preload("res://sim/rounds_defs.gd")
const Rich := preload("res://view/rich.gd")
const Grows := preload("res://view/extras/grows.gd")

const HEAD_H := 58.0 # the round and the score, over the land
const SHOP_W := 224.0
const FIGHT_H := 122.0 # the top of a fight, with the speed under the clock
const FOOT_H := MID_H + 8.0
const CARD_W := 760.0 # at most
const ASIDE := 256.0 # of it for the words
const SLOT_GAP := 6.0
const BUST_W := 68.0 # a commander's picture
const SLOTS_Y := 86.0 # from the top of the shop
const FROST := Color("7fe0f0")
const ICE := Color("d6f6ff")
const ICICLES := [5, 9, 4, 7, 12, 6, 3, 8, 5, 10, 4, 6, 11, 5, 3, 7] # HUD pixels each hangs down
const UNDER := 152.0 # what is under the slots: the tier, reroll and Ready
const LIFE := Color("dc4a4a")
const SAID := {1: ["Won", "f2bf45"], 0: ["Draw", "b8afa4"], -1: ["Lost", "dc4a4a"]}


func open() -> void:
	orders.v = v
	_banners.clear()
	_rises.clear()
	_refused.t = INF


func told(_e: Dictionary) -> void:
	pass


func tap(action: String) -> bool:
	return v.act(action) or action.begins_with("unit:") and super(action)


func draw() -> void:
	_tip = []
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
		v._draw_admin(Vector2(v.screen.end.x - 252, v.screen.position.y + 96))
	if not _tip.is_empty() and not v.menu and not v.dragging():
		v._draw_tip(_tip[0], _tip[1], _tip[2])


## In the middle of the screen, beside the shop or without it: it does not jump when a fight begins.
func mid_block() -> Rect2:
	var room: Rect2 = v.screen
	var wide := minf(CARD_W, room.size.x - 2.0 * (SHOP_W + 8.0))
	return Rect2(roundf(room.get_center().x - wide / 2.0), room.end.y - FOOT_H, wide, MID_H)


func _menu_button() -> void:
	var r := Rect2(v.screen.end.x - 46, v.screen.position.y + 12, 34, 30)
	Ui.box(v.ui, r, Ui.button_fill(false, v._hot(r)), 2, Ui.INK, 2)
	for i in 3:
		v.ui.draw_rect(Ui.snapped_rect(Rect2(r.position + Vector2(9, 8 + i * 3 * Ui.P), Vector2(16, Ui.P))), Ui.TEXT)
	v._hits.append([r, "menu"])


## A commander's likeness in a frame of his colour.
func _portrait(r: Rect2, who: Dictionary) -> void:
	Ui.box(v.ui, r, Color(who.color).darkened(0.7), 2, Color(who.color).darkened(0.1), 0)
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


# --- building ---

func shop_rect() -> Rect2:
	return Rect2(v.screen.position - Vector2(roundf((SHOP_W + 8.0) * (1.0 - v.leaving())), 0), Vector2(SHOP_W, v.screen.size.y))


func slot_rect(i: int, n: int) -> Rect2:
	var shop := shop_rect()
	var high := minf(84.0, floorf((shop.size.y - SLOTS_Y - UNDER + SLOT_GAP) / n) - SLOT_GAP)
	return Rect2(shop.position.x + 12, shop.position.y + SLOTS_Y + i * (high + SLOT_GAP), SHOP_W - 26, high)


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
	_draw_score(roundf(v.screen.get_center().x))
	_shelf(shop)
	if v.dragging() and v.carry.has("plot"):
		var on: bool = v._hot(shop)
		Ui.text(ui, shop.get_center() - Vector2(0, 16), "Sell", 2.0, DAY if on else Ui.MUTED)
		Ui.text(ui, shop.get_center() + Vector2(0, 20), "+%d%s" % [run.worth(v.carry.plot), Ui.COPPER], 2.0, DAY if on else Ui.MUTED)
	else:
		_draw_shop(shop)
	_draw_looked()


func _shelf(shop: Rect2) -> void:
	Ui.box(v.ui, shop.grow_individual(8, 8, 0, 8), Ui.CARD, 0, Ui.INK, 1)
	v._hits.append([shop, "panel"])


func _draw_shop(shop: Rect2) -> void:
	var run = v.run
	var who := Rect2(shop.position + Vector2(12, 9), Vector2(BUST_W, BUST_W))
	_portrait(who, run.who)
	_note(who, run.who.name, Words.fill(run.who.rule, run.who))
	if v.m.all_points > 0:
		var box := Rect2(who.end.x + 5, who.position.y + 2, 30, 30)
		Ui.slot(v.ui, box, Ui.INK, LIFE.darkened(0.7))
		face(v.ui, "mega_face", box.grow(-Ui.P))
		Ui.text(v.ui, Vector2(box.get_center().x, box.end.y + 12), str(v.m.all_points), Ui.BODY, LIFE.lightened(0.4))
		_note(box.grow_individual(0, 0, 0, 20), "Mega Beast: %d points" % v.m.all_points, v.mega_says(run.who))
	Ui.text(v.ui, Vector2(shop.end.x - 16, who.get_center().y), "%d%s" % [run.copper, Ui.COPPER], 2.0, DAY, HORIZONTAL_ALIGNMENT_RIGHT)
	var n: int = run.shop.size() + run.gifts.size()
	for i in n:
		_draw_slot(slot_rect(i, n), i)
	var low := Vector2(shop.position.x + 12, shop.end.y - UNDER + 8)
	var wide := (SHOP_W - 26 - SLOT_GAP) / 2.0
	_draw_tier(Rect2(low, Vector2(wide, 60)))
	_buy_button(Rect2(low + Vector2(wide + SLOT_GAP, 0), Vector2(wide, 60)), "Reroll", run.reroll_cost(), "r_reroll", "R")
	var go := Rect2(low + Vector2(0, 68), Vector2(SHOP_W - 26, 62))
	Ui.button(v.ui, go, "Ready", true, v._hot(go), true, 2.0)
	v._hits.append([go, "r_ready"])


## The shop's tier in its colour, and how far it is to the next, a box for every round it takes: what has come in, bright, and what comes with the next round.
func _draw_tier(r: Rect2) -> void:
	var run = v.run
	var last: bool = run.tier >= R.TIERS
	var col: Color = v.TIERS[run.tier]
	Ui.slot(v.ui, r, Ui.INK, col.darkened(0.62))
	Ui.text(v.ui, r.position + Vector2(r.size.x / 2.0, 22), "Tier %d" % run.tier, Ui.BODY, col.lightened(0.25))
	if last:
		Ui.text(v.ui, r.position + Vector2(r.size.x / 2.0, 44), "Highest", Ui.BODY, Ui.FAINT)
	else:
		var next: Color = v.TIERS[run.tier + 1]
		var takes: int = run.step() / R.TIER_ROUND
		for i in takes:
			var box := Rect2(r.position + Vector2(8 + i * 80.0 / takes, 37), Vector2(80.0 / takes - 2, 14))
			Ui.box(v.ui, box, Ui.TRACK, 1, Ui.INK, 1)
			for part: Array in [[run.grown + R.TIER_ROUND, next.darkened(0.45)], [run.grown, next]]:
				var full := clampf(float(part[0]) / R.TIER_ROUND - i, 0.0, 1.0)
				if full > 0.0:
					Ui.box(v.ui, Rect2(box.position, Vector2(box.size.x * full, 14)), part[1], 1, Ui.INK, 1)
	var left := 0 if last else ceili(float(run.step() - run.grown) / R.TIER_ROUND)
	_note(r, "Shop tier %d" % run.tier, "Highest tier." if last else "Units of up to this tier are on offer. Tier %d opens %s, sooner for each %s you buy." % [run.tier + 1, "next round" if left < 2 else "in %d rounds" % left, " or ".join(_scouts(run.who))])


func _scouts(who: Dictionary) -> Array:
	return who.pool.keys().filter(func(k: String) -> bool: return R.HOUSES[k].get("scout", false)).map(func(k: String) -> String: return D.UNITS[k].name)


## What the pointer is on in the shop, else what was clicked there or on a plot, else the units selected.
func _draw_looked() -> void:
	var at: Array = v.looked_at()
	if at.is_empty():
		_draw_picked()
		return
	_box()
	v.with_side(at[0], func() -> void: v.card.unit(at[1]))


## The box at the bottom, and the card's place in it.
func _box() -> void:
	var mid := mid_block()
	Ui.panel(v.ui, mid)
	v._hits.append([mid, "panel"])
	v.card.seat = mid.grow_individual(-8, -4, -8, 0)
	v.card.aside = minf(ASIDE, mid.size.x * 0.41)


## The round, the wins there are to get and the lives left.
func _draw_score(x: float) -> void:
	var run = v.run
	var y: float = v.screen.position.y + 22
	Ui.float_text(v.ui, Vector2(x, y), "Round %d" % run.round, Ui.HEAD, Ui.TEXT)
	_note(_pips_row(Vector2(x, y + 22)), "%d wins, %d lives" % [run.wins, R.LIVES - run.losses], "%d losses: defeat." % R.LIVES if run.endless else "%d wins: victory. %d losses: defeat." % [R.WINS, R.LIVES])


func _pip(at: Vector2, col: Color) -> void:
	Ui.box(v.ui, Rect2(at, Vector2(14, 14)), col, 1, Ui.INK, 1)


func _buy_button(r: Rect2, label: String, cost: int, action: String, _key: String) -> void:
	var on: bool = cost >= 0 and v.run.copper >= cost
	Ui.box(v.ui, r, Ui.button_fill(false, v._hot(r) and on, on), 2, Ui.INK, 2 if on else 0, 2 if on else 0)
	Ui.text(v.ui, r.position + Vector2(r.size.x / 2.0, 22), label, Ui.BODY, Ui.TEXT if on else Ui.FAINT)
	Ui.text(v.ui, r.position + Vector2(r.size.x / 2.0, 44), "Free" if cost == 0 else "%d%s" % [cost, Ui.COPPER] if cost > 0 else "Highest", Ui.BODY, DAY if on else Ui.FAINT)
	if cost >= 0:
		v._hits.append([r, action])


## Whether slot `i` looks as if it can be taken. On a full board it does: that nothing takes it there says to merge or sell.
func takes(i: int) -> bool:
	return v.run.bar_buy(i) in ["", "full"]


## A unit on offer in the colour of its tier, what it costs, and how far the one of its kind is that it merges with.
func _draw_slot(r: Rect2, i: int) -> void:
	var run = v.run
	var s: Dictionary = run.slot(i)
	if s.is_empty() or v.dragging() and v.carry.get("slot", -1) == i:
		Ui.slot(v.ui, r, Ui.INK, Ui.CARD.darkened(0.2))
		return
	var can: bool = takes(i)
	var hot: bool = v._hot(r) and can
	var col: Color = v.TIERS[R.tier_of(run.who, s.kind)]
	var gift: bool = i >= run.shop.size()
	var cold: bool = run.frozen(i)
	Ui.box(v.ui, r, Ui.CARD.lerp(FROST, 0.4) if cold else Ui.CARD.lightened(0.1 if hot else 0.03), 2, FROST if cold else DAY if gift else col if hot else Ui.INK, 1, 2)
	var pic := Rect2(r.position + Vector2(5, 5), Vector2(r.size.y - 10, r.size.y - 10))
	Ui.slot(v.ui, pic, Ui.INK, col.darkened(0.62))
	face(v.ui, s.kind, pic.grow(-Ui.P), Color.WHITE if can else Color(1, 1, 1, 0.45))
	if R.grows(run.who, s.kind) or s.get("grown", 0) > 0:
		var bloom: Texture2D = Grows.picture(s.get("grown", 0), false)
		var size := bloom.get_size() * Ui.P
		v.ui.draw_texture_rect(bloom, Ui.snapped_rect(Rect2(pic.end - size + Vector2(Ui.P, Ui.P), size)), false)
	var from := Vector2(pic.end.x + 10, r.position.y)
	var name: String = D.UNITS[s.kind].name
	var lines: Array = [name] if Ui.text_w(name) < r.end.x - from.x - 4 else Array(name.split(" "))
	for k in lines.size():
		Ui.text(v.ui, from + Vector2(0, r.size.y * 0.32 + (k - (lines.size() - 1) / 2.0) * 18), lines[k], Ui.BODY, Ui.TEXT if can else Ui.FAINT, HORIZONTAL_ALIGNMENT_LEFT)
	Ui.text(v.ui, from + Vector2(0, r.size.y * 0.7), "Free" if s.price == 0 else "%d%s" % [s.price, Ui.COPPER], Ui.BODY, DAY if run.copper >= s.price else Ui.FAINT, HORIZONTAL_ALIGNMENT_LEFT)
	var to: Array = run.takers(s.kind)
	if not to.is_empty():
		_draw_merged(run.houses[to[0]], Vector2(r.end.x - (46 if cold else 8), r.position.y + r.size.y * 0.7))
	v._hits.append([r, "slot:%d" % i])
	if cold:
		_draw_ice(r, pic)
	if v.marked(i):
		_frame(r)


## How far the house is that one more goes to, as on its plot: a dot for its level, a box for every copy the next one takes. `end` is
## the middle of the right side.
func _draw_merged(h: Dictionary, end: Vector2) -> void:
	var n := R.merge(v.run.who)
	for k in n:
		Ui.box(v.ui, Rect2(end.x - (n - k) * 14, end.y - 6, 12, 12), DAY if k < v.marks(h) else Ui.TRACK, 1, Ui.INK, 1)
	for k in h.level - 1:
		Ui.box(v.ui, Rect2(end.x - n * 14 - 16 - k * 14, end.y - 6, 12, 12), v.AMBER, 2, Ui.INK, 1)


## Round the slot that is selected.
func _frame(r: Rect2) -> void:
	var p := Ui.P
	for e: Rect2 in [Rect2(r.position.x, r.position.y - p, r.size.x, 2 * p), Rect2(r.position.x, r.end.y - p, r.size.x, 2 * p), Rect2(r.position.x - p, r.position.y, 2 * p, r.size.y), Rect2(r.end.x - p, r.position.y, 2 * p, r.size.y)]:
		v.ui.draw_rect(Ui.snapped_rect(e), Ui.TEXT)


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
	v._pixel_icon(ui, Sprites.pixel("icon_frost"), r.end - Vector2(26, 26), 32.0)


# --- fighting ---

func _draw_fight() -> void:
	var ui: Node2D = v.ui
	var c := Vector2(roundf(v.screen.get_center().x), v.screen.position.y + 30)
	var left: float = v.duel.left()
	Ui.float_text(ui, c, str(ceili(left)), 2.0, Ui.TEXT if left > 10.0 else LIFE.lightened(0.2))
	if v.paused:
		Ui.float_text(ui, c + Vector2(0, 39), "Paused", Ui.BODY, DAY)
	for i in 2:
		var s = v.m if i == 0 else v.m.rival
		var way := -1.0 if i == 0 else 1.0
		var align := HORIZONTAL_ALIGNMENT_LEFT if i == 0 else HORIZONTAL_ALIGNMENT_RIGHT
		var r := Rect2(c.x + way * 50 - (300.0 if i == 0 else 0.0), c.y - 4, 300, 6 * Ui.P)
		var k: float = clampf(s.share(), 0.0, 1.0)
		Ui.bar(ui, r, 1.0, Ui.TRACK)
		ui.draw_rect(Ui.snapped_rect(Rect2(r.position + Vector2(r.size.x * (1.0 - k) if i == 0 else 0.0, 0), Vector2(r.size.x * k, r.size.y)).grow_individual(0, -Ui.P, 0, -Ui.P)), v.SELECT if i == 0 else v.THEIRS)
		var face := Rect2(r.position.x - 76 if i == 0 else r.end.x + 8, v.screen.position.y + 6, 68, 68)
		_portrait(face, s.who)
		var town: Dictionary = s.town
		Ui.float_text(ui, Vector2(r.position.x if i == 0 else r.end.x, c.y + 20), s.who.name, Ui.BODY, Color(s.who.color).lightened(0.35), align)
		Ui.float_text(ui, Vector2(r.end.x if i == 0 else r.position.x, c.y + 20), "%d - %d" % [town.wins, town.losses], Ui.BODY, Ui.MUTED, HORIZONTAL_ALIGNMENT_RIGHT if i == 0 else HORIZONTAL_ALIGNMENT_LEFT)
		_note(face, s.who.name, Words.fill(s.who.rule, s.who))
		_draw_losses(s, Vector2(r.position.x + Ui.P if i == 0 else r.end.x - Ui.P, c.y + 46), -way)
	for i in 3:
		var speed: int = [2, 3, 5][i]
		var b := Rect2(c.x - 93 + i * 63, c.y + 58, 60, 30)
		var on: bool = v.speed == v.SPEEDS[speed]
		Ui.box(ui, b, Ui.CARD.lerp(Ui.ACCENT, 0.5) if on else Ui.button_fill(false, v._hot(b)), 2, Ui.INK, 2)
		Ui.text(ui, b.get_center(), "x%d" % v.SPEEDS[speed], Ui.BODY, Ui.TEXT)
		v._hits.append([b, "speed:%d" % speed])
	_draw_picked()
	if v.leaving() > 0.0: # the shop slides away as the camera leaves
		_shelf(shop_rect())
		_draw_shop(shop_rect())
	_draw_calling(c + Vector2(0, 124))
	_draw_opening(c.x)


const POP := 0.35 # seconds the number jumps when points come in
const SLEEPER := 32.0 # HUD units the faces of those to come are wide
const LURKS := 46.0 # the same for a Mega Beast that has all its points
var _points := {} # seat -> [the points shown, when the last came in]


## Who is still to come for a side: its Mega Beast, whose face grows with the points of the dead, and the sleepers, who wake one after
## another. From `at` on in the direction `way`, `at` in the middle of the row.
func _draw_losses(s, at: Vector2, way: float) -> void:
	var ui: Node2D = v.ui
	if s.all_points > 0:
		at.x += way * _draw_points(s, at, way)
	var sleepers: Array = s.asleep + s.rising.map(func(r: Dictionary) -> Dictionary: return r.unit).filter(func(u: Dictionary) -> bool: return not u.has("mega"))
	for i in sleepers.size():
		var box := Rect2(at.x if way > 0.0 else at.x - SLEEPER, at.y - SLEEPER / 2.0, SLEEPER, SLEEPER)
		var up: bool = i >= s.asleep.size()
		Ui.slot(ui, box, DAY if up and fmod(v._time, 0.3) < 0.15 else Ui.INK, Ui.CARD)
		face(ui, sleepers[i].kind, box.grow(-Ui.P), Color.WHITE if up else Color(0.66, 0.62, 0.72))
		_note(box, D.UNITS[sleepers[i].kind].name, Words.about(sleepers[i].kind))
		at.x += way * (SLEEPER + 4.0)


## Returns how wide it is.
func _draw_points(s, at: Vector2, way: float) -> float:
	var ui: Node2D = v.ui
	var shown: Array = _points.get(s.seat, [0, -INF])
	if shown[0] != s.points:
		shown = [s.points, v._time if s.points > shown[0] else -INF]
		_points[s.seat] = shown
	var pop := clampf(1.0 - (v._time - shown[1]) / POP, 0.0, 1.0)
	var part: float = float(s.points) / s.all_points
	var called: bool = s.beast != -1
	var gone: bool = called and s.rising.is_empty() and s._unit(s.beast).is_empty()
	var wide := lerpf(SLEEPER * 0.8, LURKS, part) + pop * 4.0
	var box := Rect2(at.x if way > 0.0 else at.x - wide, at.y - SLEEPER / 2.0, wide, wide)
	Ui.slot(ui, box, DAY if not s.rising.is_empty() and called and fmod(v._time, 0.3) < 0.15 else Ui.INK, LIFE.darkened(0.8).lerp(LIFE.darkened(0.45), part))
	face(ui, "mega_face", box.grow(-Ui.P), Color(0.3, 0.25, 0.28) if gone else Color.WHITE if called else Color(0.4, 0.34, 0.4).lerp(Color(0.95, 0.9, 0.9), part))
	var said := "%d/%d" % [s.points, s.all_points]
	Ui.float_text(ui, Vector2(at.x + way * (wide + 7.0), at.y + 2.0 - pop * 4.0), said, Ui.BODY, LIFE.lightened(0.35 + 0.5 * pop) if s.points > 0 else Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT if way > 0.0 else HORIZONTAL_ALIGNMENT_RIGHT)
	var long := wide + 14.0 + Ui.text_w(said)
	_note(Rect2(at.x if way > 0.0 else at.x - long, at.y - SLEEPER / 2.0, long, wide), "Mega Beast: %d of %d points" % [s.points, s.all_points], v.mega_says(s.who))
	return long + 4.0


## Says that a Mega Beast is on its way, in the colour of its side, for as long as it takes.
func _draw_calling(at: Vector2) -> void:
	var said := 0
	for s: RefCounted in [v.m, v.m.rival]:
		for r: Dictionary in s.rising:
			if r.unit.has("mega"):
				var k: float = 1.0 - r.t / r.time
				var col: Color = (v.SELECT if s == v.m else v.THEIRS).lightened(0.35)
				Ui.float_text(v.ui, at + Vector2(sin(v._time * 60.0) * 2.0 * k, said * 40.0), "Mega Beast!", 2.0, Color(col, minf(1.0, k * 8.0)))
				said += 1


## Ready... and FIGHT!, which is still fading while they march.
func _draw_opening(x: float) -> void:
	var t: float = v.opening
	var at := Vector2(x, v._open_view().get_center().y - 40.0)
	if t < 0.0 or v.paused: # it would hide units
		return
	if t < v.READY:
		Ui.float_text(v.ui, at, "Ready...", 2.0, Ui.TEXT)
	elif t < v.OPENED:
		var k: float = (t - v.READY) / (v.OPENED - v.READY)
		Ui.float_text(v.ui, at, "FIGHT!", 3.0, Color(DAY, minf(1.0, 2.2 - 2.2 * k)))


## Whoever was clicked, of either side; nothing while there is nobody.
func _draw_picked() -> void:
	if v._chosen().is_empty() and not v.body_of(v.watched).has("body"):
		return
	_box()
	var x: Dictionary = v.body_of(v._chosen()[0] if v._chosen().size() == 1 else v.watched)
	if v._chosen().size() > 1:
		_draw_many()
	elif x.has("body"):
		# One of theirs, on a card its own side would see.
		v._as_rival(func() -> void: _draw_one(x.body, Ui.BAD))
	else:
		_draw_one(x)


func _draw_result() -> void:
	var said: Array = SAID[v.outcome]
	var ui: Node2D = v.ui
	var c: Vector2 = v.screen.get_center()
	var box := Rect2(c - Vector2(210, 130), Vector2(420, 260))
	v._hits.append([v.screen, "modal"])
	Ui.panel(ui, box)
	Ui.text(ui, c - Vector2(0, 84), said[0], 3.0, Color(said[1]))
	Ui.text(ui, c - Vector2(0, 42), "against %s" % v.m.rival.who.name, Ui.BODY, Ui.MUTED)
	_pips_row(c + Vector2(0, -6))
	v._button(Rect2(c + Vector2(-110, 46), Vector2(220, 58)), "Next", "r_next", true)


## The wins and the lives left, their middle at the top at `c`; past the victory the wins are a number. Returns where they are.
func _pips_row(c: Vector2) -> Rect2:
	var run = v.run
	var count := "%d wins" % run.wins
	var wide: float = Ui.text_w(count) + 14.0 if run.endless else R.WINS * 16.0 + 14.0
	var from := Ui.snap(Vector2(c.x - (wide + R.LIVES * 16.0) / 2.0, c.y))
	if run.endless:
		Ui.float_text(v.ui, from + Vector2(0, 7), count, Ui.BODY, DAY, HORIZONTAL_ALIGNMENT_LEFT)
	else:
		for i in R.WINS:
			_pip(from + Vector2(i * 16, 0), DAY if i < run.wins else Ui.TRACK)
	for i in R.LIVES:
		_pip(from + Vector2(wide + i * 16, 0), LIFE if i < R.LIVES - run.losses else Ui.TRACK)
	return Rect2(from + Vector2(0, -34), Vector2(wide + R.LIVES * 16, 52))


## The run is over: how far it came, and the town it ended with.
func _draw_run_end() -> void:
	var run = v.run
	var ui: Node2D = v.ui
	ui.draw_rect(v.screen, Color(Ui.BG, 0.82))
	v._hits.append([v.screen, "modal"])
	var c: Vector2 = v.screen.get_center()
	var box := Rect2(c - Vector2(300, 190), Vector2(600, 380))
	Ui.panel(ui, box)
	var won: bool = run.wins >= R.WINS
	Ui.text(ui, Vector2(c.x, box.position.y + 50), "Ten wins" if won and not run.endless else "%d win%s" % [run.wins, "" if run.wins == 1 else "s"], 3.0, DAY if won else Ui.TEXT)
	_portrait(Rect2(c.x - 34, box.position.y + 94, 68, 68), run.who)
	Ui.text(ui, Vector2(c.x, box.position.y + 190), "%s, %d rounds, best %d wins" % [run.who.name, run.history.size(), maxi(run.wins, v.Best.of(run.who.key))], Ui.BODY, Ui.MUTED)
	var plots: Array = run.houses.keys()
	plots.sort()
	for i in plots.size():
		var h: Dictionary = run.houses[plots[i]]
		var r := Rect2(c.x + (i % 8 - minf(8, plots.size()) / 2.0) * 60, box.position.y + 212 + i / 8 * 46, 56, 42)
		Ui.slot(ui, r, Ui.INK, v.TIERS[R.tier_of(run.who, h.kind)].darkened(0.5))
		_face(h.makes, r.grow(-3))
	var rows := [["Endless", "r_on"]] if v.may_go_on() else []
	rows += [["New run" if v.mode_of_run == "start" else "Play again", "restart"], ["Leave", "r_next"]]
	for i in rows.size():
		v._button(Rect2(c.x + (i - rows.size() / 2.0) * 188 + 4, box.end.y - 70, 180, 54), rows[i][0], rows[i][1], i == 0)
