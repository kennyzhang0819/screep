extends "res://view/mission_hud.gd"
## The screen of a run of rounds. While building: the commander and his rule, the score, the copper, and along the bottom
## the shop. In a fight: both bases, who fights, the time that is left and the speed at the top, and at the bottom the unit that was clicked. Then how it went. It only reads the run (`v.run`).

const R := preload("res://sim/rounds_defs.gd")
const Rich := preload("res://view/rich.gd")

const HEAD_H := 78.0
const SHOP_H := 206.0
const FIGHT_H := 116.0 # the top of a fight, with the speed under the clock
const FOOT_H := MID_H + 8.0
const CARD_W := 664.0
const SIDE_W := 176.0 # the blocks to either side of the shop
const CARD_GAP := 8.0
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


func mid_block() -> Rect2:
	if v.phase == "build":
		return shop_rect()
	var wide := minf(CARD_W, v.screen.size.x)
	return Rect2(roundf(v.screen.get_center().x - wide / 2.0), v.screen.end.y - FOOT_H, wide, MID_H)


func _menu_button() -> void:
	var r := Rect2(v.screen.position + Vector2(12, 12), Vector2(34, 30))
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
	return Rect2(v.screen.position.x, v.screen.end.y - SHOP_H, v.screen.size.x, SHOP_H)


func slot_rect(i: int, n: int) -> Rect2:
	var room := shop_rect().grow_individual(-SIDE_W - 20, -16, -SIDE_W - 20, -14)
	var wide := minf(150.0, (room.size.x + CARD_GAP) / n - CARD_GAP)
	var from := room.get_center().x - (n * (wide + CARD_GAP) - CARD_GAP) / 2.0
	return Rect2(from + i * (wide + CARD_GAP), room.position.y, wide, room.size.y)


func _draw_build() -> void:
	var run = v.run
	var ui: Node2D = v.ui
	_draw_who(run.who, v.screen.position + Vector2(58, 10))
	_draw_score(v.screen.get_center().x)
	Ui.float_text(ui, Vector2(v.screen.end.x - 18, v.screen.position.y + 32), "%s%d" % [Ui.COPPER, run.copper], 2.0, DAY, HORIZONTAL_ALIGNMENT_RIGHT)
	var shop := shop_rect()
	Ui.box(ui, shop.grow_individual(6, 0, 6, 8), Ui.CARD, 0, Ui.INK, 1)
	v._hits.append([shop, "panel"])
	if v.dragging() and v.carry.has("plot"):
		var on: bool = v._hot(shop)
		Ui.text(ui, shop.get_center(), "Sell  +%d%s" % [run.worth(v.carry.plot), Ui.COPPER], 2.0, DAY if on else Ui.MUTED)
		return
	var left := shop.position + Vector2(16, 16)
	var up: int = run.tier_cost()
	_buy_button(Rect2(left, Vector2(SIDE_W, 80)), "Tier %d" % (run.tier + 1) if up >= 0 else "Tier %d" % run.tier, up, "r_tier", "T")
	_buy_button(Rect2(left + Vector2(0, 90), Vector2(SIDE_W, 80)), "Reroll", run.reroll_cost(), "r_reroll", "R")
	var n: int = run.shop.size() + run.gifts.size()
	for i in n:
		_draw_slot(slot_rect(i, n), i)
	var go := Rect2(shop.end.x - 16 - SIDE_W, shop.position.y + 16, SIDE_W, 170)
	Ui.button(ui, go, "Ready", true, v._hot(go), run.choice.is_empty(), 2.0)
	v._hits.append([go, "r_ready"])
	var over: int = v.plot_under(v._mouse)
	if run.houses.has(over) and run.choice.is_empty():
		_house_tip(over)
	if not run.choice.is_empty():
		_draw_choice()


func _draw_who(who: Dictionary, at: Vector2) -> void:
	_portrait(Rect2(at - Vector2(0, 4), Vector2(68, 68)), who)
	Ui.float_text(v.ui, at + Vector2(80, 12), who.name, Ui.BODY, Color(who.color).lightened(0.35), HORIZONTAL_ALIGNMENT_LEFT)
	var lines := Ui.lines_of(Words.fill(who.rule, who), 300.0)
	for i in lines.size():
		for off: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			Ui.prose(v.ui, at + Vector2(80, 34 + i * 16) + off, lines[i], Ui.INK)
		Ui.prose(v.ui, at + Vector2(80, 34 + i * 16), lines[i], Ui.TEXT)


## The round, the wins there are to get and the lives left.
func _draw_score(x: float) -> void:
	var run = v.run
	var y: float = v.screen.position.y + 22
	Ui.float_text(v.ui, Vector2(x, y), "Round %d" % run.round, Ui.HEAD, Ui.TEXT)
	var from := Ui.snap(Vector2(x - (R.WINS * 16.0 + 14.0 + R.LIVES * 16.0) / 2.0, y + 22))
	for i in R.WINS:
		_pip(from + Vector2(i * 16, 0), DAY if i < run.wins else Ui.TRACK)
	for i in R.LIVES:
		_pip(from + Vector2(R.WINS * 16 + 14 + i * 16, 0), LIFE if i < R.LIVES - run.losses else Ui.TRACK)
	_note(Rect2(from + Vector2(0, -34), Vector2(R.WINS * 16 + 14 + R.LIVES * 16, 52)), "%d wins, %d lives" % [run.wins, R.LIVES - run.losses], "%d wins: victory. %d losses: defeat." % [R.WINS, R.LIVES])


func _pip(at: Vector2, col: Color) -> void:
	Ui.box(v.ui, Rect2(at, Vector2(14, 14)), col, 1, Ui.INK, 1)


func _buy_button(r: Rect2, label: String, cost: int, action: String, key: String) -> void:
	var on: bool = cost >= 0 and v.run.copper >= cost and v.run.choice.is_empty()
	Ui.box(v.ui, r, Ui.button_fill(false, v._hot(r) and on, on), 2, Ui.INK, 2 if on else 0, 2 if on else 0)
	Ui.text(v.ui, r.position + Vector2(r.size.x / 2.0, 28), label, Ui.HEAD, Ui.TEXT if on else Ui.FAINT)
	Ui.text(v.ui, r.position + Vector2(r.size.x / 2.0, 56), "Free" if cost == 0 else "%d%s" % [cost, Ui.COPPER] if cost > 0 else "Highest", Ui.BODY, DAY if on else Ui.FAINT)
	if cost >= 0:
		Ui.text(v.ui, r.position + Vector2(12, 12), key, Ui.TINY, Ui.FAINT)
		v._hits.append([r, action])


## A house on offer: whom it sends in the colour of the faction, what it costs, and how many there are to merge with.
func _draw_slot(r: Rect2, i: int) -> void:
	var run = v.run
	var s: Dictionary = run.slot(i)
	if s.is_empty() or v.dragging() and v.carry.get("slot", -1) == i:
		Ui.slot(v.ui, r, Ui.INK, Ui.CARD.darkened(0.2))
		return
	var can: bool = run.bar_buy(i) == ""
	var hot: bool = v._hot(r) and can
	var col: Color = v.FACTION[R.pack(s.kind)]
	var gift: bool = i >= run.shop.size()
	Ui.box(v.ui, r, Ui.CARD.lightened(0.1 if hot else 0.03), 2, DAY if gift else col if hot else Ui.INK, 1, 2)
	var pic := Rect2(r.position + Vector2(8, 8), Vector2(r.size.x - 16, 104))
	Ui.slot(v.ui, pic, Ui.INK, col.darkened(0.62))
	var dim := Color.WHITE if can else Color(1, 1, 1, 0.45)
	_whole(R.HOUSES[s.kind].house, Rect2(pic.position + Vector2(2, 34), Vector2(pic.size.x * 0.42, pic.size.y - 38)), dim, 1)
	_whole(s.kind, Rect2(pic.position + Vector2(pic.size.x * 0.4, 6), Vector2(pic.size.x * 0.58, pic.size.y - 12)), dim, 3)
	var same: int = run._same(s.kind, 1).size()
	for k in mini(same, R.merge(run.who) - 1):
		Ui.box(v.ui, Rect2(pic.position + Vector2(6 + k * 14, 6), Vector2(12, 12)), DAY, 1, Ui.INK, 1)
	var name: String = D.UNITS[s.kind].name
	Ui.text(v.ui, Vector2(r.get_center().x, r.position.y + 128), name, Ui.BODY if Ui.text_w(name) < r.size.x - 8 else Ui.TINY, Ui.TEXT if can else Ui.FAINT)
	Ui.text(v.ui, Vector2(r.get_center().x, r.position.y + 152), "Free" if s.price == 0 else "%d%s" % [s.price, Ui.COPPER], Ui.BODY, DAY if run.copper >= s.price else Ui.FAINT)
	v._hits.append([r, "slot:%d" % i])
	_note(r, name, _about(s.kind, s.kind, 1))


func _about(kind: String, makes: String, level: int) -> String:
	var n: float = R.HOUSES[kind].wave
	return "%s\n\nTier %d%s\n%s" % [Words.desc(makes), R.HOUSES[kind].tier, "" if level == 1 else ", level %d" % level, "Spawns %d each wave" % n if n >= 1.0 else "Spawns 1 every %d waves" % roundi(1.0 / n)]


## A whole sprite standing on the floor of `r`, at a whole number of screen pixels.
func _whole(kind: String, r: Rect2, tint := Color.WHITE, most := 4) -> void:
	var p := Sprites.pixel(kind)
	if p == null:
		v._icon(v.ui, kind, r.get_center(), minf(r.size.x, r.size.y) * 0.8)
		return
	if not _cuts.has(p):
		_cuts[p] = Rect2((p as CanvasTexture).diffuse_texture.get_image().get_used_rect())
	var cut: Rect2 = _cuts[p]
	var s := Sprites.screen_scale(v.ui)
	var fit := minf(r.size.x * s / cut.size.x, r.size.y * s / cut.size.y)
	var n := minf(floorf(fit), most * s) if fit >= 1.0 else fit
	var size := cut.size * maxf(n, 0.5) / s
	v.ui.draw_texture_rect_region(p, Rect2((Vector2(r.get_center().x - size.x / 2.0, r.end.y - size.y) * s).round() / s, size), cut, tint)


func _house_tip(plot: int) -> void:
	var run = v.run
	var h: Dictionary = run.houses[plot]
	var text := _about(h.kind, h.makes, h.level)
	var kin := R.kin(run.houses, plot).size()
	if kin > 0:
		text += "\n+%d%% units (%d adjacent %s)" % [roundi(kin * R.KIN * 100), kin, D.PACKS[R.pack(h.kind)].name]
	var at: Vector2 = v.hud_at_tile(v.m.spot(R.plot_at(plot)))
	_tip = [Rect2(at - Vector2.ONE * 40, Vector2.ONE * 80), D.UNITS[h.makes].name, text]


## The two ways a merged house can go.
func _draw_choice() -> void:
	var ui: Node2D = v.ui
	var run = v.run
	ui.draw_rect(v.screen, Color(Ui.BG, 0.7))
	v._hits.append([v.screen, "modal"])
	_tip = [] # nothing under it is of use now
	var c: Vector2 = v.screen.get_center()
	Ui.text(ui, c - Vector2(0, 214), "Merged", 2.0, DAY)
	for i in run.choice.of.size():
		var kind: String = run.choice.of[i]
		var r := Rect2(c + Vector2(-310 + i * 320, -176), Vector2(300, 350))
		var hot: bool = v._hot(r)
		var col: Color = v.FACTION[R.pack(kind)]
		Ui.box(ui, r, Ui.CARD.lightened(0.08 if hot else 0.0), 3, col if hot else Ui.INK, 1, 4)
		var pic := Rect2(r.position + Vector2(14, 14), Vector2(r.size.x - 28, 150))
		Ui.slot(ui, pic, Ui.INK, col.darkened(0.62))
		_whole(kind, pic.grow(-10), Color.WHITE, 5)
		Ui.text(ui, Vector2(r.get_center().x, pic.end.y + 24), D.UNITS[kind].name, Ui.HEAD, Ui.TEXT)
		var lines := Ui.lines_of(Words.about(kind), r.size.x - 32)
		for k in mini(lines.size(), 7):
			Ui.prose(ui, Vector2(r.position.x + 16, pic.end.y + 54 + k * 18), lines[k], Ui.MUTED)
		v._hits.append([r, "choose:%d" % i])


# --- fighting ---

func _draw_fight() -> void:
	var ui: Node2D = v.ui
	var c := Vector2(roundf(v.screen.get_center().x), v.screen.position.y + 30)
	var left: float = v.duel.left()
	Ui.float_text(ui, c, str(ceili(left)), 2.0, Ui.TEXT if left > 10.0 else LIFE.lightened(0.2))
	# Whose the middle is: they win if it stays so.
	var ours: bool = v.m.holds
	if ours or v.m.rival.holds:
		var col: Color = v.SELECT if ours else v.THEIRS
		Ui.float_text(ui, c + Vector2(0, 32), "Ahead" if ours else "Behind", Ui.BODY, col.lightened(0.2))
	for i in 2:
		var s = v.m if i == 0 else v.m.rival
		var way := -1.0 if i == 0 else 1.0
		var align := HORIZONTAL_ALIGNMENT_LEFT if i == 0 else HORIZONTAL_ALIGNMENT_RIGHT
		var r := Rect2(c.x + way * 50 - (300.0 if i == 0 else 0.0), c.y - 4, 300, 6 * Ui.P)
		var k: float = clampf(s.core.hp / s.core.max_hp, 0.0, 1.0)
		Ui.bar(ui, r, 1.0, Ui.TRACK)
		ui.draw_rect(Ui.snapped_rect(Rect2(r.position + Vector2(r.size.x * (1.0 - k) if i == 0 else 0.0, 0), Vector2(r.size.x * k, r.size.y)).grow_individual(0, -Ui.P, 0, -Ui.P)), v.SELECT if i == 0 else v.THEIRS)
		var face := Rect2(r.position.x - 76 if i == 0 else r.end.x + 8, v.screen.position.y + 6, 68, 68)
		_portrait(face, s.who)
		var town: Dictionary = s.town
		Ui.float_text(ui, Vector2(r.position.x if i == 0 else r.end.x, c.y + 20), s.who.name, Ui.BODY, Color(s.who.color).lightened(0.35), align)
		Ui.float_text(ui, Vector2(r.end.x if i == 0 else r.position.x, c.y + 20), "%d - %d" % [town.wins, town.losses], Ui.BODY, Ui.MUTED, HORIZONTAL_ALIGNMENT_RIGHT if i == 0 else HORIZONTAL_ALIGNMENT_LEFT)
		_note(face, s.who.name, Words.fill(s.who.rule, s.who))
	for i in 3:
		var speed: int = [2, 3, 5][i]
		var b := Rect2(c.x - 93 + i * 63, c.y + 50, 60, 30)
		var on: bool = v.speed == v.SPEEDS[speed]
		Ui.box(ui, b, Ui.CARD.lerp(Ui.ACCENT, 0.5) if on else Ui.button_fill(false, v._hot(b)), 2, Ui.INK, 2)
		Ui.text(ui, b.get_center(), "x%d" % v.SPEEDS[speed], Ui.BODY, Ui.TEXT)
		v._hits.append([b, "speed:%d" % speed])
	var next: float = v.duel.wave_in()
	Ui.float_text(ui, Vector2(c.x - 108, c.y + 65), "Wave %d/%d" % [v.m.waves, R.WAVES], Ui.BODY, Ui.TEXT, HORIZONTAL_ALIGNMENT_RIGHT)
	if next >= 0.0:
		Ui.bar(ui, Rect2(c.x + 108, c.y + 59, 110, 6 * Ui.P), 1.0 - next / R.WAVE, DAY)
	_draw_picked()


## Whoever was clicked, of either side; nothing while there is nobody.
func _draw_picked() -> void:
	if v._chosen().is_empty() and not v.m.find(v.watched).has("body"):
		return
	Ui.panel(v.ui, mid_block())
	v._hits.append([mid_block(), "panel"])
	super()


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


func _pips_row(c: Vector2) -> void:
	var run = v.run
	var from := Ui.snap(Vector2(c.x - (R.WINS * 16.0 + 14.0 + R.LIVES * 16.0) / 2.0, c.y))
	for i in R.WINS:
		_pip(from + Vector2(i * 16, 0), DAY if i < run.wins else Ui.TRACK)
	for i in R.LIVES:
		_pip(from + Vector2(R.WINS * 16 + 14 + i * 16, 0), LIFE if i < R.LIVES - run.losses else Ui.TRACK)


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
	Ui.text(ui, Vector2(c.x, box.position.y + 50), "Ten wins" if won else "%d win%s" % [run.wins, "" if run.wins == 1 else "s"], 3.0, DAY if won else Ui.TEXT)
	_portrait(Rect2(c.x - 34, box.position.y + 94, 68, 68), run.who)
	Ui.text(ui, Vector2(c.x, box.position.y + 190), "%s, %d rounds" % [run.who.name, run.history.size()], Ui.BODY, Ui.MUTED)
	var plots: Array = run.houses.keys()
	plots.sort()
	for i in plots.size():
		var h: Dictionary = run.houses[plots[i]]
		var r := Rect2(c.x + (i % 8 - minf(8, plots.size()) / 2.0) * 60, box.position.y + 212 + i / 8 * 46, 56, 42)
		Ui.slot(ui, r, Ui.INK, v.FACTION[R.pack(h.kind)].darkened(0.5))
		_face(h.makes, r.grow(-3))
	v._button(Rect2(c.x - 110, box.end.y - 70, 220, 54), "Leave", "r_next", true)
