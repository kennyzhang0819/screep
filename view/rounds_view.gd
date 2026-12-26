extends "res://view/mission_view.gd"
## A run of rounds on screen (docs/rounds.md): the build phase, where houses are dragged from the shop to the plots, and the
## fight, which is a match nobody commands, but whose units can be clicked to read about them. `run` holds the run; whatever changes the town puts it up anew.
## Keys: 1 to 9 buy, R rerolls, T raises the tier, Enter or Space is Ready and Next, P pauses.

const R := preload("res://sim/rounds_defs.gd")
const Rounds := preload("res://sim/rounds.gd")
const Bot := preload("res://sim/rounds_bot.gd")
const Clash := preload("res://sim/clash.gd")
const Towns := preload("res://view/towns.gd")
const RoundsHud := preload("res://view/rounds_hud.gd")

const NOBODY := {"who": "marshal", "houses": [], "hero": false}
const FACTION := {"humans": Color("8fa3bd"), "beasts": Color("d98a4f"), "plants": Color("77b566")}
const DRAGGED := 8.0 # HUD units a press has to go to be no click

var picked := "marshal" # the commander of the run
var run_seed := 1
var run: Rounds
var phase := "build" # build, fight, result or end
var foe := {} # the town that is fought
var outcome := 0
var carry := {} # {slot} or {plot}, and `from`: a house in the hand


func _init() -> void:
	hud = RoundsHud.new()
	# One name for both, so that everybody has the ring of his side.
	commander = "rounds"
	against = "rounds"


func _ready() -> void:
	run = Rounds.new()
	run.start(picked, run_seed)
	super()
	settings.keys = [["Buy", "1-9"], ["Reroll", "R"], ["Raise tier", "T"], ["Ready", "Enter"]]


func _new_sim(game_seed: int) -> Squad:
	var clash := Clash.new()
	var ours := run.town()
	clash.open(ours, NOBODY if phase == "build" else foe, game_seed)
	duel = clash
	m = duel.sides[0]
	_other.sim = duel.sides[1]
	_other.m = _other.sim
	if phase == "build":
		_parade()
	Flair.dress(m.who.id)
	land.open(m.plan)
	return m


## One of everybody the town sends stands before the line while it is built.
func _parade() -> void:
	var n := 0
	for t: Dictionary in m.turrets:
		if t.has("makes"):
			var u := m._add_unit(t.makes, m.spot([21.0 + n / 5 * 2.4, 2.5 + n % 5 * 2.5]), t.level)
			u.pos = m.spot([21.0 + n / 5 * 2.4 + n % 2 * 0.6, 2.5 + n % 5 * 2.5])
			u.was = u.pos
			u.last = u.pos
			n += 1
	m.events.clear()


## The town as it is now, with the camera left where it is.
func rebuild() -> void:
	sim = _new_sim(1)
	_was.clear()
	_core_hp = m.core.hp
	for e: Dictionary in run.events:
		var at := px(m.spot(R.plot_at(e.plot)))
		fx.ring(at, AMBER if e.type == "merge" else _livery(), 6.0, TILE * (2.4 if e.type == "merge" else 1.6), 0.45, 4.0)
	run.events.clear()


func restart(game_seed := 0) -> void:
	carry = {}
	super(game_seed if game_seed != 0 else 1)
	_look()


## The camera on our half while we build, on all of the land for the fight.
func _look() -> void:
	var view := _open_view()
	var wide := 29.0 if phase == "build" else m.size.x + 1.0
	var fit := minf(view.size.x / (wide * TILE), view.size.y / ((m.size.y + 0.6) * TILE))
	zoom = fit
	for l: float in _levels:
		if l <= fit and l > fit * 0.8:
			zoom = l
	_zoom_to = zoom
	look_at_tile(Vector2(wide / 2.0 - 0.5 if phase == "build" else m.size.x / 2.0, m.size.y / 2.0))


func _open_view() -> Rect2:
	var head: float = RoundsHud.HEAD_H if phase == "build" else RoundsHud.FIGHT_H
	var foot: float = RoundsHud.SHOP_H if phase == "build" else RoundsHud.FOOT_H
	return Rect2(screen.position + Vector2(0, head), screen.size - Vector2(0, head + foot))


func _zoom_out() -> float:
	return minf(super(), 0.3)


func _pan_limits() -> Rect2:
	var view := _open_view()
	var half := Vector2(sim.size) * TILE * zoom
	return Rect2(view.get_center() - half, half)


# --- the loop ---

func _advance() -> void:
	if phase != "fight" and phase != "result":
		return
	_was.clear()
	for s: Mission in duel.sides:
		for u: Dictionary in s.units:
			_was[u.id] = u.pos
	if duel.over():
		return
	_on_both(func() -> void: kits.mark())
	duel.step()
	_take_events()


func _still() -> bool:
	return super() or phase == "result" or phase == "end"


func _process(delta: float) -> void:
	super(delta)
	if phase == "fight" and _ending >= (ENDS if m.core.hp <= 0.0 or m.rival.core.hp <= 0.0 else 1.2):
		outcome = duel.result
		run.settle(outcome, foe)
		phase = "result"


## A base that fell goes up in blasts; one that stands when the time is up does not.
func _end(delta: float) -> void:
	if m.core.hp <= 0.0 or m.rival.core.hp <= 0.0:
		super(delta)
	else:
		_ending += delta


func _alarm(_at: Vector2) -> void:
	pass


# --- what is pressed ---

func act(action: String) -> bool:
	var rest := action.get_slice(":", 1)
	var ok := false
	match action.get_slice(":", 0):
		"slot":
			var why := run.bar_buy(int(rest))
			if phase == "build" and why == "":
				ok = run.buy(int(rest))
			elif why in ["copper", "full"]:
				hud.refuse("Not enough copper" if why == "copper" else "No free plot")
		"r_reroll":
			ok = phase == "build" and run.reroll()
			if not ok:
				hud.refuse("Not enough copper")
		"r_tier":
			ok = phase == "build" and run.advance()
			if not ok:
				hud.refuse("Not enough copper")
		"choose":
			ok = run.choose(int(rest))
		"r_ready":
			_go()
			return true
		"r_next":
			_next()
			return true
		"restart":
			leave.emit()
			return true
		_:
			return false
	if ok:
		rebuild()
	return true


## Locks the town in, and only then learns whom it meets.
func _go() -> void:
	if phase != "build" or not run.choice.is_empty():
		return
	if run.houses.is_empty():
		hud.refuse("Build a house first")
		return
	var ours := run.ready()
	foe = run.pick_foe(Towns.all())
	if foe.is_empty():
		foe = Bot.town_of(run.round, run.run + run.round)
	Towns.keep(ours)
	phase = "fight"
	restart(hash([ours.id, foe.id]) % 1000000 + 1)


func _next() -> void:
	if phase == "end":
		leave.emit()
	elif phase == "result":
		phase = "end" if run.over() else "build"
		if phase == "build":
			restart()


func _key(k: InputEventKey) -> void:
	if k.keycode == KEY_ESCAPE:
		if not carry.is_empty():
			carry = {}
		elif settings.open:
			settings.open = false
		elif not menu and (watched != NOTHING or not _chosen().is_empty()):
			_take([])
		else:
			menu = not menu
	elif k.keycode == KEY_F10 or k.keycode == KEY_S and k.shift_pressed and (k.ctrl_pressed or k.meta_pressed):
		super(k)
	elif menu:
		return
	elif k.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		act("r_ready" if phase == "build" else "r_next")
	elif k.keycode == KEY_P:
		paused = not paused
	elif phase == "build":
		if k.keycode >= KEY_1 and k.keycode <= KEY_9:
			act(("slot:%d" if run.choice.is_empty() else "choose:%d") % (k.keycode - KEY_1))
		elif k.keycode == KEY_R:
			act("r_reroll")
		elif k.keycode == KEY_T:
			act("r_tier")


## The plot under a point of the HUD, -1 for none.
func plot_under(at: Vector2) -> int:
	if _over_ui(at):
		return -1
	var p := board_at(at)
	for i in R.plots(run.who):
		var c: Array = R.plot_at(i)
		if Rect2(c[0] - 1.5, c[1] - 1.5, 3, 3).has_point(p):
			return i
	return -1


## In a fight every unit can be looked at, the young too, but no house and no base.
func _takes(x: Dictionary) -> bool:
	return not x.get("body", x).has("of")


func _ours() -> Array:
	return (m.units + m.turrets).filter(_takes).map(func(x: Dictionary) -> int: return x.id)


func _structure_under(p: Vector2) -> int:
	var id := super(p)
	return id if _takes(m.find(id)) else NOTHING


func _left_down(at: Vector2, shift: bool, double: bool, ctrl := false) -> void:
	carry = {}
	if phase != "build" and not menu:
		super(at, shift, double, ctrl)
		return
	var hit := _tap_ui(at, true)
	if menu or not run.choice.is_empty():
		_tap_ui(at, false)
	elif hit.begins_with("slot:"):
		carry = {"slot": int(hit.get_slice(":", 1)), "from": at}
	elif hit != "":
		_tap_ui(at, false)
	elif run.houses.has(plot_under(at)):
		carry = {"plot": plot_under(at), "from": at}


func _left_up(at: Vector2, shift: bool, ctrl := false) -> void:
	var had := carry
	carry = {}
	if phase != "build":
		super(at, shift, ctrl)
	if had.is_empty() or phase != "build":
		return
	var to := plot_under(at)
	var far: bool = had.from.distance_to(at) > DRAGGED
	if had.has("slot"):
		if not far or to >= 0 and run.houses.has(to):
			act("slot:%d" % had.slot)
		elif to >= 0:
			var why := run.bar_buy(had.slot)
			if why == "" and run.buy(had.slot, to):
				rebuild()
			else:
				hud.refuse("Not enough copper")
	elif far:
		if hud.shop_rect().has_point(at):
			if run.sell(had.plot):
				rebuild()
		elif run.move(had.plot, to):
			rebuild()


func _command(_at: Vector2, _shift: bool) -> void:
	pass


## Whether what is in the hand has been taken anywhere.
func dragging() -> bool:
	return not carry.is_empty() and carry.from.distance_to(_mouse) > DRAGGED


# --- the board ---

func _draw_foundation() -> void:
	if phase == "build":
		var over := plot_under(_mouse)
		for i in R.plots(run.who):
			var c := px(m.spot(R.plot_at(i)))
			var r := Rect2(c - Vector2.ONE * TILE * 1.18, Vector2.ONE * TILE * 2.36)
			draw_rect(r, Color(0, 0, 0, 0.2))
			var lit: bool = i == over and (dragging() or run.houses.has(i))
			Pix.box_line(self, r, 0, SELECT if lit and dragging() else Ui.TEXT if lit else Color(Ui.FAINT, 0.7), 1)
	super()
	for s: Mission in duel.sides:
		var plots := {}
		for t: Dictionary in s.turrets:
			if t.has("plot"):
				plots[t.plot] = s._plots[t.plot]
		for i: int in plots:
			for j: int in R.kin(plots, i):
				if j > i:
					_draw_kin(px(s.spot(R.plot_at(i))), px(s.spot(R.plot_at(j))), FACTION[R.pack(plots[i].kind)])


## A strip between two neighbours of one faction, who hurry each other.
func _draw_kin(a: Vector2, b: Vector2, col: Color) -> void:
	var way := (b - a).normalized()
	var mid := (a + b) / 2.0
	var side := Vector2(absf(way.y), absf(way.x))
	for k in [-1, 0, 1]:
		var c: Vector2 = mid + side * k * 5 * T
		draw_rect(Rect2(c - (way.abs() * 11 + side) * T, (way.abs() * 22 + side * 2) * T), Color(col, 0.85 if k == 0 else 0.45))


func _draw_board() -> void:
	super()
	if phase == "build":
		# Whoever is over there is not known yet.
		var from := Vector2(m.size.x / 2.0 + 3.0, -40) * TILE
		for i in 5:
			draw_rect(Rect2(from + Vector2(i * TILE, 0), Vector2(200 * TILE, 200 * TILE)), Color(Land.VOID, 0.45))


func _draw_house(t: Dictionary, base: Transform2D) -> void:
	if theirs and phase == "build":
		return
	if phase == "build" and dragging() and t.get("plot", -1) == carry.get("plot", -2):
		return
	super(t, base)


func _draw_fixed_bars() -> void:
	if not (theirs and phase == "build"):
		super()


## Over a house: whom it sends, how good it is, and in a fight how soon the next one comes.
func _draw_work(t: Dictionary, at: Vector2) -> void:
	if phase == "build" and dragging() and t.get("plot", -1) == carry.get("plot", -2):
		return
	# On a board at its foot, so that it hides nothing of the house behind.
	at = px(t.pos) + Vector2(9, 8) * T
	var box := Rect2(at - Vector2(8, 7) * T, Vector2(16, 14) * T)
	var col: Color = FACTION.get(R.pack(t.makes), Ui.MUTED)
	Pix.box(self, box.grow(T), 1, Ui.INK)
	Pix.box(self, box, 1, col.darkened(0.55))
	hud.face(self, t.makes, box.grow(-T))
	for i in int(t.level) - 1:
		var c := Vector2(box.position.x + (4 + i * 6) * T, box.position.y - 1 * T)
		Pix.disc(self, c, 3.0 * T, Ui.INK)
		Pix.disc(self, c, 2.0 * T, AMBER)
	if phase != "build":
		var k: float = clampf(t.done / Works.every(m, t.makes), 0.0, 1.0)
		draw_rect(Rect2(Vector2(box.position.x, box.end.y), Vector2(box.size.x, 2 * T)), Ui.INK)
		draw_rect(Rect2(Vector2(box.position.x, box.end.y), Vector2(roundf(box.size.x * k / T) * T, 2 * T)), AMBER)


## The house in the hand, over the plot it would go to.
func _draw_signs(base: Transform2D) -> void:
	super(base)
	if not dragging():
		return
	var kind: String = run.slot(carry.slot).get("kind", "") if carry.has("slot") else run.houses[carry.plot].kind
	if kind == "":
		return
	var over := plot_under(_mouse)
	var at := px(m.spot(R.plot_at(over))) if over >= 0 else board_at(_mouse) * TILE
	_rich(R.HOUSES[kind].house, "idle", _time * 7.0, at, base, "", Color(1, 1, 1, 0.75))
	hud.face(self, kind, Rect2(at + Vector2(-9, -34) * T, Vector2(18, 16) * T))


func _draw_ui() -> void:
	_hits.clear()
	hud.draw()
	_draw_box()
	if menu:
		_draw_menu()
