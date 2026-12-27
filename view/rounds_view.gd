extends "res://view/mission_view.gd"
## A run of rounds on screen (docs/rounds.md): the build phase, where houses are dragged from the shop to
## the plots on our side of the land and their units stand on them, and the
## fight, which is a match nobody commands. Units can be selected in both, to read about them. `run` holds the run; whatever changes the town puts it up anew.
## A house is bought by letting go of it over a plot, and by nothing else. Keys: R rerolls, T raises the tier, Enter or Space is Ready and Next, P pauses.

const R := preload("res://sim/rounds_defs.gd")
const Rounds := preload("res://sim/rounds.gd")
const Bot := preload("res://sim/rounds_bot.gd")
const Clash := preload("res://sim/clash.gd")
const Towns := preload("res://view/towns.gd")
const Arena := preload("res://view/arena.gd")
const RoundsHud := preload("res://view/rounds_hud.gd")

const NOBODY := {"who": "marshal", "houses": [], "hero": false}
const FACTION := {"humans": Color("8fa3bd"), "beasts": Color("d98a4f"), "plants": Color("77b566")}
const LOOK := 1.6 # seconds whoever is left is seen before the result
const WHY := {"copper": "Not enough copper", "taken": "Plot taken", "few": "{n} needed to merge"}
const DRAGGED := 8.0 # HUD units a press has to go to be no click

var picked := "marshal" # the commander of the run
var run_seed := 1
var run: Rounds
var phase := "build" # build, fight, result or end
var foe := {} # the town that is fought
var outcome := 0
var arena := "nave" # the look of the land
var looked := {} # what was clicked while building, when it is no unit: {kind, level} in the shop or {plot}
var samples := {} # "kind level" -> a side with only that house, for units that are not there yet
var carry := {} # {slot} or {plot}, `from` and `double`: a house in the hand


func _init() -> void:
	hud = RoundsHud.new()
	commander = "rounds"
	against = "rounds"


func _ready() -> void:
	run = Rounds.new()
	run.start(picked, run_seed)
	super()
	settings.keys = [["Freeze", "Right click"], ["Reroll", "R"], ["Raise tier", "T"], ["Ready", "Enter"]]


func _new_sim(game_seed: int) -> Squad:
	var clash := Clash.new()
	var ours := run.town()
	clash.open(ours, NOBODY if phase == "build" else foe, game_seed)
	duel = clash
	m = duel.sides[0]
	_other.sim = duel.sides[1]
	_other.m = _other.sim
	Flair.dress(m.who.id)
	arena = Arena.of_round(run.round)
	land.open(m.plan, "arena_" + arena, Arena.VOID[arena])
	return m


## The town as it is now, with the camera left where it is. `moved` says where houses went, old plot to new.
func rebuild(moved := {}) -> void:
	# Bodies get new ids, so the selection is kept by plot and place in its house.
	var kept := {}
	var at_plot := _by_plot()
	for plot: int in at_plot:
		for i in at_plot[plot].size():
			if at_plot[plot][i] in selected:
				kept[[moved.get(plot, plot), i]] = true
	if looked.has("plot"):
		looked.plot = moved.get(looked.plot, looked.plot)
		if not run.houses.has(looked.plot):
			looked = {}
	sim = _new_sim(1)
	selected = []
	at_plot = _by_plot()
	for plot: int in at_plot:
		for i in at_plot[plot].size():
			if kept.has([plot, i]):
				selected.append(at_plot[plot][i])
	_was.clear()
	_core_hp = m.core.hp
	for e: Dictionary in run.events:
		var at := _plot(e.plot)
		fx.ring(at, AMBER if e.type == "merge" else _livery(), 6.0, TILE * (2.4 if e.type == "merge" else 1.6), 0.45, 4.0)
	run.events.clear()


## The ids of our units by the plot of their house, -1 for those without one.
func _by_plot() -> Dictionary:
	var out := {}
	for u: Dictionary in m.units:
		out.get_or_add(int(u.get("plot", -1)), []).append(u.id)
	return out


func restart(game_seed := 0) -> void:
	carry = {}
	looked = {}
	super(game_seed if game_seed != 0 else 1)
	_look()


## The camera on our half while we build, on all of the land for the fight.
func _look() -> void:
	var view := _open_view()
	var wide := m.size.x / 2.0 + 3.0 if phase == "build" else m.size.x + 1.0
	var fit := minf(view.size.x / (wide * TILE), view.size.y / ((m.size.y + 0.6) * TILE))
	zoom = fit
	for l: float in _levels:
		if l <= fit and l > fit * 0.8:
			zoom = l
	_zoom_to = zoom
	look_at_tile(Vector2(wide / 2.0 - 1.0 if phase == "build" else m.size.x / 2.0, m.size.y / 2.0))


func _open_view() -> Rect2:
	var head: float = RoundsHud.HEAD_H if phase == "build" else RoundsHud.FIGHT_H
	var side: float = RoundsHud.SHOP_W if phase == "build" else 0.0
	var foot: float = RoundsHud.FOOT_H if phase == "build" else 0.0 # in a fight the box is only there when asked for
	return Rect2(screen.position + Vector2(side, head), screen.size - Vector2(side, head + foot))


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
	if phase == "fight" and _ending >= LOOK:
		outcome = duel.result
		run.settle(outcome, foe)
		phase = "result"


func _end(delta: float) -> void:
	_ending += delta


## What a house adds to what is known of a unit: its tier and its level.
func unit_tags(u: Dictionary) -> Array:
	var out := super(u)
	if u.has("plot"):
		if phase == "build":
			out.append("Tier %d" % R.HOUSES[u.kind].tier)
		if u.rank > 1:
			out.append("Level %d" % u.rank)
	return out


## How many of them the house sends, before the other numbers.
func unit_facts(u: Dictionary) -> Array:
	if phase != "build" or not u.has("plot"):
		return []
	return [["Count", str(m.units.filter(func(x: Dictionary) -> bool: return x.get("plot", -1) == u.plot).size())]]


func marks_of(u: Dictionary, chip: Callable) -> Array:
	var out := super(u, chip)
	if u.get("kin", 0.0) > 0.0:
		var by := "+%d%% health and damage" % roundi(u.kin * 100.0)
		out.append(chip.call("Neighbors", "%s from %d adjacent %s houses." % [by, roundi(u.kin / R.KIN), D.PACKS[R.pack(u.kind)].name], 1, -1.0, "+%d%%" % roundi(u.kin * 100.0)))
	return out


func _alarm(_at: Vector2) -> void:
	pass


# --- what is pressed ---

func act(action: String) -> bool:
	var rest := action.get_slice(":", 1)
	var ok := false
	match action.get_slice(":", 0):
		"freeze":
			if phase == "build":
				run.freeze(int(rest))
			return true
		"r_reroll":
			ok = phase == "build" and run.reroll()
			if not ok:
				hud.refuse("Not enough copper")
		"r_tier":
			ok = phase == "build" and run.advance()
			if not ok:
				hud.refuse("Not enough copper")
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
	if phase != "build":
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
		elif not menu and (watched != NOTHING or not _chosen().is_empty() or not looked.is_empty()):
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
		if k.keycode == KEY_R:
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
		if Rect2(c[0] - R.PLOT / 2.0, c[1] - R.PLOT / 2.0, R.PLOT, R.PLOT).has_point(p):
			return i
	return -1


## Every unit can be looked at, the young too, but nothing that was built.
func _takes(x: Dictionary) -> bool:
	return not x.get("body", x).has("of")


func _boxed(units: Array, _built: Array, _all: bool) -> Array:
	return units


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
	if menu:
		_tap_ui(at, false)
	elif hit.begins_with("slot:"):
		carry = {"slot": int(hit.get_slice(":", 1)), "from": at, "double": double}
	elif run.houses.has(plot_under(at)):
		carry = {"plot": plot_under(at), "from": at, "double": double}
	else:
		super(at, shift, double, ctrl)


func _left_up(at: Vector2, shift: bool, ctrl := false) -> void:
	var had := carry
	carry = {}
	var far: bool = not had.is_empty() and had.from.distance_to(at) > DRAGGED
	if had.has("plot") and not far:
		_box = {"from": at, "to": at, "shift": shift, "double": had.double} # it was a click, on a unit or beside one
	super(at, shift, ctrl)
	if had.is_empty() or phase != "build":
		return
	var to := plot_under(at)
	if not far and (had.has("slot") or _chosen().is_empty()):
		look_at_house(at)
	if had.has("slot"):
		if to >= 0:
			var why := run.bar_buy(had.slot, to)
			if run.buy(had.slot, to):
				rebuild()
			else:
				hud.refuse(WHY.get(why, "").replace("{n}", str(R.merge(run.who))))
	elif far:
		if hud.shop_rect().has_point(at):
			if run.sell(had.plot):
				rebuild()
		elif run.move(had.plot, to):
			var moved := {had.plot: to}
			if run.houses.has(had.plot): # they changed places, and did not merge
				moved[to] = had.plot
			rebuild(moved)
		elif to >= 0 and to != had.plot:
			hud.refuse(WHY.few.replace("{n}", str(R.merge(run.who))))


func _unhandled_input(event: InputEvent) -> void:
	super(event)
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed and phase == "build" and not menu and carry.is_empty():
		act("freeze:%d" % hud.slot_under(_mouse))


func _command(_at: Vector2, _shift: bool) -> void:
	pass


## Whether what is in the hand has been taken anywhere.
func dragging() -> bool:
	return not carry.is_empty() and carry.from.distance_to(_mouse) > DRAGGED


## The kind and level of the house in the hand, empty for none.
func in_hand() -> Dictionary:
	if not dragging():
		return {}
	return run.houses[carry.plot] if carry.has("plot") else {"kind": run.slot(carry.slot).get("kind", ""), "level": 1}


## Whether the house in the hand may be let go over plot `i`.
func fits(i: int) -> bool:
	if i < 0:
		return false
	if carry.has("slot"):
		return run.bar_buy(carry.slot, i) == ""
	var h := in_hand()
	return i == carry.plot or not run._mates(h.kind, h.level, i) or run.merges(h.kind, h.level, i, carry.plot)


# --- the board ---

func _draw_foundation() -> void:
	super()
	if phase == "build":
		_draw_plots()


## The plots, laid on our side of the land: those with a house in the colour of its faction, with a dot for every level it gained.
func _draw_plots() -> void:
	var over := plot_under(_mouse)
	for i in R.plots(run.who):
		var r := _plot_box(i)
		var h: Dictionary = run.houses.get(i, {})
		var col: Color = Ui.TEXT if h.is_empty() else FACTION[R.pack(h.kind)]
		draw_rect(r, Color(0, 0, 0, 0.2) if h.is_empty() else Color(col, 0.13))
		Pix.box_line(self, r, 0, Color(col, 0.22 if h.is_empty() else 0.6), 1)
		_draw_level(int(h.get("level", 1)), r)
	for i: int in run.houses:
		for j: int in R.kin(run.houses, i):
			if j > i:
				_draw_kin(_plot(i), _plot(j), FACTION[R.pack(run.houses[i].kind)])
	var hand := in_hand()
	for i: int in run.houses:
		if not hand.is_empty() and run.merges(hand.kind, hand.level, i, carry.get("plot", -1)):
			for k in 2:
				Pix.box_line(self, _plot_box(i).grow(k * T), 0, AMBER, 1)
	if run.houses.has(over) or over >= 0 and dragging():
		Pix.box_line(self, _plot_box(over), 0, Ui.TEXT if not dragging() else SELECT if fits(over) else Ui.BAD, 1)


func _plot(i: int) -> Vector2:
	return px(m.spot(R.plot_at(i)))


## A strip between two neighbours of one faction, who strengthen each other.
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
		var from := Vector2(m.size.x / 2.0, -40) * TILE
		for i in 5:
			draw_rect(Rect2(from + Vector2(i * TILE, 0), Vector2(200 * TILE, 200 * TILE)), Color(land.void_col, 0.45))


func _plot_box(i: int) -> Rect2:
	return Rect2(_plot(i) - Vector2.ONE * (R.PLOT / 2.0 * TILE - 2 * T), Vector2.ONE * (R.PLOT * TILE - 4 * T))


## A house from the shop in the hand: whom it sends, in the colour of the faction, and how good it is.
func _draw_portrait(kind: String, level: int, r: Rect2) -> void:
	var col: Color = FACTION.get(R.pack(kind), Ui.MUTED)
	Pix.box(self, r, 1, Ui.INK)
	Pix.box(self, r.grow(-T), 1, col.darkened(0.25) if level == 1 else AMBER.darkened(0.1))
	Pix.box(self, r.grow(-2 * T), 1, col.darkened(0.62))
	hud.face(self, kind, r.grow(-3 * T))
	_draw_level(level, r)


func _draw_level(level: int, r: Rect2) -> void:
	for i in level - 1:
		var c := r.position + Vector2(6 + i * 7, 6) * T
		Pix.disc(self, c, 3.0 * T, Ui.INK)
		Pix.disc(self, c, 2.0 * T, AMBER)


# --- what the box is about ---

## The box is about the house at this point of the HUD, in the shop or on a plot, in place of the selection.
func look_at_house(at: Vector2) -> void:
	var slot: int = hud.slot_under(at)
	var plot := plot_under(at)
	if slot >= 0 and not run.slot(slot).is_empty():
		_take([])
		looked = {"kind": run.slot(slot).kind, "level": 1}
	elif run.houses.has(plot):
		_take([])
		looked = {"plot": plot}


func _choose(ids: Array) -> void:
	looked = {}
	super(ids)


## The side and the unit of it that `looked` means, empty for none.
func looked_at() -> Array:
	if looked.has("kind"):
		var key := "%s %d" % [looked.kind, looked.level]
		if not samples.has(key):
			var t := run.town()
			t.houses = [{"plot": 0, "kind": looked.kind, "makes": looked.kind, "level": looked.level}]
			t.hero = false
			var c := Clash.new()
			c.open(t, NOBODY, 1)
			samples[key] = c
		var s: Mission = samples[key].sides[0]
		return [s, s.units[0]]
	for u: Dictionary in m.units:
		if u.has("plot") and u.plot == looked.get("plot", -1):
			return [m, u]
	return []


## Calls `does` with another side as ours.
func with_side(s: Mission, does: Callable) -> void:
	var was := m
	m = s
	sim = s
	does.call()
	m = was
	sim = was


## The units of a house in the hand go where the pointer takes them, and stand on the plot they would go to.
func stands(b: Dictionary) -> Vector2:
	var p := super(b)
	if not carry.has("plot") or b.get("plot", -1) != carry.plot or not dragging():
		return p
	var over := plot_under(_mouse)
	return Pix.snap(p + (_plot(over) - _plot(carry.plot) if fits(over) else (board_at(_mouse) - board_at(carry.from)) * TILE))


## The house from the shop in the hand, over the plot it would go to.
func _draw_signs(base: Transform2D) -> void:
	super(base)
	Arena.draw(self, arena, Vector2(m.size), TILE, _time)
	var hand := in_hand()
	if hand.get("kind", "") == "" or carry.has("plot"):
		return
	var over := plot_under(_mouse)
	var at := _plot(over) if fits(over) else board_at(_mouse) * TILE
	_draw_portrait(hand.kind, int(hand.level), Rect2(at - Vector2.ONE * TILE * 1.4, Vector2.ONE * TILE * 2.8))


func _draw_ui() -> void:
	_hits.clear()
	hud.draw()
	_draw_box()
	if menu:
		_draw_menu()
