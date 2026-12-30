extends "res://view/squad_view.gd"
## A match on screen: the squad's board and controls, with a town to build, laid out as in StarCraft II. `m` is our side
## of it; the other side is a sim of its own, so its troops, shots and effects are drawn by the very code that draws ours, with
## the view's `sim` and all that hangs on it exchanged for the time (`_as_rival`). Our buildings are the squad's `sites`. What
## can be ordered is on the command card (mission_orders.gd), its hotkeys too. Besides those: Space looks at where the armies
## meet, twice at the base, Tab goes through the kinds in the selection, F3 takes the base.
## A building picked on the card stays in the hand until a right-click; with the button held it is laid in rows.
## Troops can be looked at but not ordered, unless M.MICRO is on.

const Duel := preload("res://sim/duel.gd")
const Mission := preload("res://sim/mission.gd")
const M := preload("res://sim/mission_defs.gd")
const Works := preload("res://sim/mission_works.gd")
const Knacks := preload("res://sim/mission_knacks.gd")
const Hud := preload("res://view/mission_hud.gd")
const Minimap := preload("res://view/minimap.gd")
const Land := preload("res://view/land.gd")
const KnackView := preload("res://view/mission_knacks.gd")

const Painter := preload("res://view/painter.gd")

const START_ZOOM := 0.667
const ZOOM_LEAST := 0.26 # farther out nobody could be told from anybody
const STROKE := 0.5 # tiles a press has to be drawn before it lays a row
const ENDS := 2.6 # seconds the end is watched before its page comes up
const FIRE := Color("ffb347")
const COPPER := Color("ec8a4a")
const THEIRS := Color("ef4444") # bars and rings of the other side
const HOUSE_GLYPH := {"core": "🏰", "bunker": "🏰", "node": "⛏️", "house": "🏠"}
const OWN_MODES := ["place", "move", "patrol"] # modes whose click this view takes itself
const ON_MAP := ["attack", "move", "patrol"] # and those a click on the small map works for
const CARD_ONLY := [KEY_Q, KEY_E, KEY_R, KEY_A, KEY_F, KEY_H, KEY_L, KEY_P] # the squad's hotkeys, which here only the card answers to
const KEYS := [["The front", "Space"], ["Base", "F3"], ["Next kind", "Tab"]] # for the settings page; the rest are on the card
const PART: Array[StringName] = [&"sim", &"m", &"atk", &"kits", &"anim", &"knacks", &"_sizes", &"_spans", &"_rises", &"_stood", &"_mids", &"_tops", &"_shown", &"selected", &"sites", &"_some"] # what _as_rival exchanges

var commander := "marshal"
var against := "shepherd"
var mission := M.FIRST_MISSION
var seat := 0 # the side that is ours

var duel: Duel
var m: Mission # our side, the same as `sim`, by its own type
var hud := Hud.new()
var minimap := Minimap.new()
var land := Land.new()
var knacks := KnackView.new()
var theirs := false # the view stands on the other side for the moment
var _other := {} # what it has there, by the names in PART
var alarms: Array = [] # {pos (tiles), t}: what the small map points at
var picked_kind := "" # the building in the hand
var ghost := {} # where that would go: {at, ok}
var _laying := false # the button is held with a building in the hand
var _stroke := false # and the pointer has gone far enough for it to be no click
var _laid := Vector2.ZERO # the tile it was last held over
var _plots: Array = [] # the cells something could be put on, while a building is in the hand
var _plots_of := -1 # and `claims` when they were worked out
var _lead_kind := "" # the kind in the selection whose abilities the card shows
var _wisps: Array = [] # copper on its way up, {p (board px), t, col}
var _hurt_at := -9.0 # when an alarm was last raised
var _core_hp := 0.0
var _mapping := false # the pointer is dragging over the small map
var shifted := false # Shift was down at the last click or key
var _last_space := -9.0
var _ending := 0.0 # seconds since the match was decided
var painter: Painter # draws the units, if the library is there for it
var _some: Array = [] # special(), for now
var drawer: Painter # the same, unless the scripts have to draw this frame


func _ready() -> void:
	hud.v = self
	minimap.v = self
	settings.keys = KEYS + ([["Attack", "F"], ["All troops", "F2"]] if M.MICRO else [])
	_furnish()
	super()


## The effects, poses and looks of the other side: a second set of all that keeps something about bodies.
func _furnish() -> void:
	knacks.v = self
	_other = {"atk": Flair.new() if Rich.on else Attacks.new(), "kits": Kits.new(), "anim": Anim.new(), "knacks": KnackView.new(), "_sizes": {}, "_spans": {}, "_rises": {}, "_stood": {}, "_mids": {}, "_tops": {}, "_shown": {}, "selected": [], "sites": [], "_some": []}
	for part: String in ["atk", "kits", "knacks"]:
		_other[part].v = self


func set_rich(yes: bool) -> void:
	super(yes)
	_other.atk = Flair.new() if Rich.on else Attacks.new()
	_other.atk.v = self
	_other._sizes = {}
	_other._spans = {}
	_other._rises = {}
	if painter != null or yes:
		_give_painter()


## Has the library draw the units, where a mode wants that.
func _give_painter() -> void:
	pass


func _new_sim(game_seed: int) -> Squad:
	duel = Duel.new()
	duel.begin(commander if seat == 0 else against, against if seat == 0 else commander, game_seed, mission)
	m = duel.sides[seat]
	_other.sim = duel.sides[1 - seat]
	_other.m = _other.sim
	Flair.dress(commander)
	land.open(m.plan)
	return m


func _exit_tree() -> void:
	super()
	Flair.dress("")


# --- both sides ---

## Stands on the other side, or comes back.
func _cross_over() -> void:
	for part: StringName in PART:
		var mine: Variant = get(part)
		set(part, _other[part])
		_other[part] = mine
	theirs = not theirs
	Flair.dress(m.who.id)


## Runs `does` as if theirs were our side.
func _as_rival(does: Callable) -> void:
	_cross_over()
	does.call()
	_cross_over()


func _on_both(does: Callable) -> void:
	does.call()
	_as_rival(does)


## Every command of ours goes this way, as it would to another machine.
func give(what: String, args: Array) -> Variant:
	return duel.give(seat, what, args)


## Whether a body, a stand-in or an id is the other side's.
func _is_theirs(id: int) -> bool:
	return id / Mission.IDS != seat


## A commander's people are of no pack.
func unit_tags(u: Dictionary) -> Array:
	return super(u).slice(0, -1)


func marks_of(u: Dictionary, chip: Callable) -> Array:
	return knacks.on_card(u, chip)


## What this commander calls a kind.
func _name(kind: String) -> String:
	return M.name_of(m.who, kind) if D.UNITS.has(kind) else super(kind)


func restart(game_seed := 0) -> void:
	super(game_seed)
	for part: String in ["atk", "kits", "anim"]:
		_other[part].clear()
	minimap.paint(m, land.mini)
	hud.open()
	alarms.clear()
	_wisps.clear()
	_hurt_at = -9.0
	_core_hp = m.core.hp
	_ending = 0.0
	picked_kind = ""
	ghost = {}
	_plots_of = -1
	set_zoom(START_ZOOM)
	look_at_tile(m.core.pos + m.ahead * 7.0)


func see_all() -> void:
	zoom = _zoom_out()
	_zoom_to = zoom
	look_at_tile(Vector2(sim.size) / 2.0)


## What is over the lowest part of the console; the taller blocks beside it hide a little more.
func _open_view() -> Rect2:
	return Rect2(screen.position, screen.size - Vector2(0, Hud.MID_H))


func hud_at_tile(p: Vector2) -> Vector2:
	return position + p * TILE * zoom


## As far out as bodies can still be told apart. The land is a strip, so there is dark over and under it.
func _zoom_out() -> float:
	return maxf(ZOOM_LEAST, _open_view().size.x / _land_seen().size.x)


## The part of the land the camera may show, in board units.
func _land_seen() -> Rect2:
	return Rect2(Vector2.ZERO, Vector2(sim.size) * TILE).grow(3.0 * TILE)


## From side to side it stops at the ends of the land. Up and down it stays with the middle once all of the land is in view.
func _pan_limits() -> Rect2:
	var view := _open_view()
	var seen := _land_seen()
	var lo := view.end - seen.end * zoom
	var room := view.position - seen.position * zoom - lo
	if room.y < 0.0:
		lo.y += room.y / 2.0
	return Rect2(lo, room.max(Vector2.ZERO))


# --- the loop ---

func _advance() -> void:
	_was.clear()
	for s: Mission in duel.sides:
		for u: Dictionary in s.units:
			_was[u.id] = u.pos
	_on_both(func() -> void: kits.mark())
	duel.step()
	_take_events()


func _process(delta: float) -> void:
	super(delta)
	if not _still():
		var dt := delta * _rate()
		if m.over():
			_end(delta)
		for list: Array in [alarms, _wisps]:
			for x: Dictionary in list:
				x.t += dt
		alarms = alarms.filter(func(a: Dictionary) -> bool: return a.t < 4.0)
		_wisps = _wisps.filter(func(w: Dictionary) -> bool: return w.t < 0.9)
		hud.advance(dt)
	if not menu:
		hud.answer(delta)
	if not _mode_stands():
		mode = ""
	if mode != "place":
		picked_kind = ""
		_laying = false
	_find_ghost()


func _animate(dt: float) -> void:
	_on_both(_pick_special)
	super(dt)
	_as_rival(func() -> void:
		anim.advance(dt)
		_hold_still(true)
		atk.tick(dt)
		_hold_still(false)
		kits.tick(dt))


## Bodies of the other side leave their own steps.
func walkers() -> Array:
	return []


## Whether whoever would do what a click is waited for is still there and still selected.
func _mode_stands() -> bool:
	match mode:
		"place":
			return picked_kind != ""
		"move", "attack", "patrol":
			return not selected.is_empty()
	return true


## The end, shown before its page: the base that fell goes up in blasts.
func _end(delta: float) -> void:
	var before := _ending
	_ending += delta
	var loser: Mission = m if m.state == "lost" else m.rival
	var at := px(loser.core.pos)
	for i in 5:
		var when := 0.05 + i * 0.3
		if before < when and _ending >= when and RichFloor.on():
			atk.blast(at + Vector2.from_angle(i * 2.1) * TILE * (0.0 if i == 0 else 1.2), TILE * (3.2 - i * 0.4), "fire")
			_shake = maxf(_shake, 12.0 - i * 2.0)


func _take_events() -> void:
	# Whoever one side throws is drawn by the other's kits.
	var thrown := [_flings(m), _flings(m.rival)]
	_hear()
	super()
	for e: Dictionary in thrown[1]:
		kits.event(e)
	_as_rival(func() -> void:
		_hear()
		_super_events()
		for e: Dictionary in thrown[0]:
			kits.event(e))
	if m.core.hp < _core_hp and not m.near(m.core.pos, 15.0).is_empty():
		_alarm(m.core.pos)
	_core_hp = m.core.hp


func _super_events() -> void:
	super._take_events()


func _flings(s: Mission) -> Array:
	return s.events.filter(func(e: Dictionary) -> bool: return e.type == "fling")


## What only a match has to show of what happened on one side; the HUD hears of ours.
func _hear() -> void:
	var gone: Array = []
	for e: Dictionary in sim.events:
		var at := px(e.pos) if e.has("pos") else Vector2.ZERO
		if e.type == "fling":
			gone.append(e)
			continue
		if knacks.event(e):
			continue
		match e.type:
			"gone_home":
				_puff(at, 9, "smoke")
				fx.ring(at, Color("b6b3b1"), 4.0, TILE, 0.35, 3.0)
			"payday":
				for t: Dictionary in Works.standing(m, "node") + Works.standing(m, "house"):
					if atk.view.has_point(px(t.pos)) and _wisps.size() < 60:
						_wisps.append({"p": px(t.pos) - Vector2(0, TILE * 0.4), "t": 0.0, "col": COPPER})
			"bounty":
				if atk.view.has_point(at) and _wisps.size() < 60:
					_wisps.append({"p": at, "t": 0.0, "col": COPPER})
			"wave":
				if not theirs:
					fx.ring(at, _livery(), 10.0, TILE * 3.5, 0.6, 4.0)
			"tier":
				fx.ring(at, AMBER, 10.0, TILE * 4.0, 0.7, 5.0)
			"trained":
				fx.ring(at, _livery(), 4.0, TILE * 0.9, 0.35, 2.0)
			"built", "rank", "back":
				fx.ring(at, AMBER, 4.0, TILE * 1.5, 0.45, 3.0)
				if e.type == "rank":
					fx.add("dots", at, 0.6, {"col": Color("fbbf24"), "n": 16, "reach": TILE, "r": 2.5})
			"boom":
				if e.kind == "shell":
					atk.event(e.merged({"kind": "mine"}, true))
					_shake = maxf(_shake, 3.0)
		if not theirs:
			hud.told(e)
	for e: Dictionary in gone:
		sim.events.erase(e)


## Our base bitten out of sight is pointed at on the small map, not more than once in a while.
func _alarm(at: Vector2) -> void:
	if _time - _hurt_at < 6.0:
		return
	_hurt_at = _time
	alarms.append({"pos": at, "t": 0.0})
	hud.warn("The base is under attack")


func _puff(at: Vector2, n: int, col: String) -> void:
	if RichFloor.on():
		atk.puffs(at, n, 110.0, {"col": col, "wide": 14.0})


func _livery() -> Color:
	return Color(m.who.color)


## Where the armies meet: the middle between the first of ours and the first of theirs, else the first there is.
func front() -> Vector2:
	var firsts: Array = []
	for s: Mission in [m, m.rival]:
		var best := {}
		for u: Dictionary in s.units:
			if best.is_empty() or u.pos.distance_squared_to(s.theirs()) < best.pos.distance_squared_to(s.theirs()):
				best = u
		if not best.is_empty():
			firsts.append(best.pos)
	return m.core.pos if firsts.is_empty() else firsts[0] if firsts.size() == 1 else (firsts[0] + firsts[1]) / 2.0


# --- input ---

func _key(k: InputEventKey) -> void:
	if menu or sim.over() or k.ctrl_pressed or k.meta_pressed or k.alt_pressed:
		super(k)
		return
	if k.keycode == KEY_ESCAPE and mode != "":
		super(k)
		return
	var b := hud.orders.on_key(k.keycode)
	if not b.is_empty():
		hud.orders.press(b.action)
		return
	match k.keycode:
		KEY_SPACE:
			# Once for the front, twice for the base.
			look_at_tile(m.core.pos if _time - _last_space < 0.4 else front())
			_last_space = _time
		KEY_TAB:
			_next_kind(-1 if k.shift_pressed else 1)
		KEY_F3:
			# Once to select it, again to go there.
			if sites == [m.core.id] and selected.is_empty():
				look_at_tile(m.core.pos)
			_take([m.core.id])
		KEY_F2:
			if M.MICRO:
				_select_all()
		_:
			if not k.keycode in CARD_ONLY:
				super(k)


## Selects these and nothing else.
func _take(ids: Array) -> void:
	_choose(ids)
	_page = 0
	watched = NOTHING


# --- the selection ---

func _ours() -> Array:
	var out: Array = []
	for u: Dictionary in m.units:
		if not u.has("expires"):
			out.append(u.id)
	for t: Dictionary in m.turrets:
		out.append(t.id)
	return out


func _kind_of(id: int) -> String:
	return super(id) + ("+" if m.find(id).get("built", 1.0) < 1.0 else "")


func _site_reach(id: int) -> float:
	return m.find(id).get("wide", 0.4)


## What a body counts as in a selection: its kind, or another one while it is being put up.
func sort_of(x: Dictionary) -> String:
	return "site:" + x.kind if x.get("built", 1.0) < 1.0 else x.kind


## The kinds among these bodies, those with something to press first, buildings last.
func kinds_of(ids: Array) -> Array:
	const HOUSES := {"core": -3, "house": -2, "node": -4, "bunker": -5}
	var seen := {}
	for id: int in ids:
		var x := m.find(id)
		if x.is_empty() or seen.has(sort_of(x)):
			continue
		if not x.has("rank"):
			seen[sort_of(x)] = -8 if not x.has("of") else HOUSES[x.of] if x.built >= 1.0 else -7
			continue
		var s := D.stats(x.kind)
		seen[x.kind] = (2 if s.has("ability") and not s.ability.get("auto", false) else 1 if s.has("mode") else 0) + (4 if x.champion else 0)
	var out := seen.keys()
	out.sort_custom(func(a: String, b: String) -> bool: return seen[a] > seen[b] if seen[a] != seen[b] else a < b)
	return out


func kinds_in() -> Array:
	return kinds_of(_chosen())


## The bodies of the selection the command card is about: the base when there is none.
func led() -> Array:
	if _chosen().is_empty():
		return [m.core] if watched == NOTHING else []
	var lead := _lead_now()
	return _chosen().map(func(id: int) -> Dictionary: return m.find(id)).filter(func(x: Dictionary) -> bool: return not x.is_empty() and sort_of(x) == lead)


func _next_kind(by: int) -> void:
	var all := kinds_in()
	if not all.is_empty():
		_lead_kind = all[posmod(all.find(_lead_now()) + by, all.size())]


func _lead_now() -> String:
	var all := kinds_in()
	return "" if all.is_empty() else _lead_kind if _lead_kind in all else all[0]


func _lead() -> Dictionary:
	var kind := _lead_now()
	var first := {}
	for id: int in selected:
		var u := sim.find(id)
		if u.is_empty() or u.kind != kind:
			continue
		if u.ab <= 0.0:
			return u
		if first.is_empty():
			first = u
	return first


## Paths are bought for chips in a run.
func path_kind() -> String:
	return ""


## A box takes troops when they can be ordered, else buildings: houses before the rest, since they have something to choose.
func _boxed(units: Array, built: Array, _all: bool) -> Array:
	if M.MICRO and not units.is_empty():
		return units
	var houses := built.filter(func(id: int) -> bool: return m.find(id).get("of", "") == "house")
	return built if houses.is_empty() else houses


# --- the mouse ---

func _left_down(at: Vector2, shift: bool, double: bool, ctrl := false) -> void:
	if menu or sim.over():
		super(at, shift, double, ctrl) # only its buttons
		return
	var on_map := minimap.rect.has_point(at)
	if on_map and not mode in ON_MAP:
		_mapping = true
		look_at_tile(minimap.tile_at(at))
		return
	if on_map and mode == "attack":
		give("order", [selected, "attack_move", minimap.tile_at(at), -1, shift])
		mode = "attack" if shift else ""
		return
	if mode in OWN_MODES and (on_map or _tap_ui(at, true) == ""):
		_own_click(minimap.tile_at(at) if on_map else board_at(at), shift)
		return
	super(at, shift, double, ctrl)


## The click a mode of this view waits for. One it cannot use is marked, says why, and leaves it waiting.
func _own_click(p: Vector2, shift: bool) -> void:
	var why := ""
	match mode:
		"place":
			why = Works.bar_place(m, picked_kind)
			if why == "" and not give("place", [picked_kind, p, false]):
				why = "site"
			if why == "":
				# It stays in the hand.
				_laying = true
				_stroke = false
				_laid = p
				return
		"move", "patrol":
			give("order", [selected, mode, p, -1, shift])
	_marks.append({"pos": px(p), "col": SELECT if why == "" else Ui.BAD, "t": 0.0})
	if why != "":
		hud.refuse(why)
	elif not shift:
		mode = ""


## With the button held, one after another where the pointer goes, as far as the copper lasts.
func _lay_to(p: Vector2) -> void:
	_stroke = _stroke or _laid.distance_to(p) > STROKE
	if not _stroke:
		return
	var n := maxi(1, ceili(_laid.distance_to(p) * 2.0))
	for i in range(1, n + 1):
		give("place", [picked_kind, _laid.lerp(p, float(i) / n), true])
	_laid = p


## Where the building in the hand would go.
func _find_ghost() -> void:
	ghost = {}
	if mode != "place" or _over_ui(_mouse):
		return
	var p := board_at(_mouse)
	var at := Works.site(m, picked_kind, p, 0.0 if _laying else M.PLACE_SNAP)
	var ok := at.x >= 0.0
	if not ok:
		var cells := m.footprint(p, M.setup(m.who, picked_kind).wide)
		at = Vector2(cells.position) + Vector2(cells.size) / 2.0
	ghost = {"at": at, "ok": ok}


func _left_up(at: Vector2, shift: bool, ctrl := false) -> void:
	_mapping = false
	_laying = false
	super(at, shift, ctrl)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton or event is InputEventKey:
		shifted = event.shift_pressed
	var was := mode
	super(event)
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed and not event.ctrl_pressed and was == "" and not menu and not m.over():
		# What the squad's view leaves alone: a right-click on the small map.
		if minimap.rect.has_point(_mouse):
			_command(_mouse, event.shift_pressed)
	if event is InputEventMouseMotion and _mapping:
		look_at_tile(minimap.tile_at(_mouse).clamp(Vector2.ZERO, Vector2(sim.size)))
	if event is InputEventMouseMotion and _laying and mode == "place" and not _over_ui(_mouse):
		_lay_to(board_at(_mouse))


## A right-click: troops go or attack as ever, when they take orders at all.
func _command(at: Vector2, shift: bool) -> void:
	if not M.MICRO or selected.is_empty():
		return
	for id: int in selected:
		m.find(id).led = true
	if minimap.rect.has_point(at):
		give("order", [selected, "move", minimap.tile_at(at), -1, shift])
		return
	super(at, shift)


func _structure_under(p: Vector2) -> int:
	var best := NOTHING
	var bd := INF
	for t: Dictionary in m.turrets:
		var r: float = t.get("wide", 0.5)
		var d: float = (t.pos + Vector2(0, -r * 0.4)).distance_to(p) - r
		if d < 0.45 and d < bd:
			bd = d
			best = t.id
	return best


func _watchable() -> bool:
	return body_of(watched).has("slow")


func _tap_ui(at: Vector2, only_check: bool) -> String:
	for i in range(_hits.size() - 1, -1, -1):
		var h: Array = _hits[i]
		if h[0].has_point(at):
			if not only_check:
				var took: bool = hud.tap(h[1])
				Sound.tap(h[1])
				if took:
					return h[1]
			break
	return super(at, only_check)


# --- the board ---

func _draw_terrain() -> void:
	land.draw(_terrain, Rect2(Vector2.ZERO, Vector2(sim.size) * TILE).grow(land.pad * TILE))


## Both armies, one on top of the other in the order of the ground: what is on the floor of both sides, then bodies from the back
## to the front, then all that flies over them.
func _draw_board() -> void:
	drawer = painter if painter != null and painter.able() else null
	_on_both(_pick_special)
	var was := mode
	if mode in OWN_MODES:
		mode = ""
	var base := Transform2D(0.0, Pix.snap(Vector2(randf() - 0.5, randf() - 0.5) * _shake * Settings.get_value("shake") / 10.0))
	draw_set_transform_matrix(base)
	fx.base = base
	_other._stood.clear()
	_other._mids.clear()
	_other._tops.clear()
	_other._shown.clear()
	_draw_foundation()
	_draw_middle()
	_on_both(func() -> void:
		atk.view = Rect2(-pan / zoom, Ui.whole(screen).size / zoom).grow(TILE * 4.0)
		knacks.under(base)
		for z: Dictionary in sim.zones:
			_draw_zone(z))
	if drawer != null:
		drawer.begin(base.origin)
	fx.draw_ground(self)
	_on_both(func() -> void:
		atk.draw_ground(self)
		kits.draw_floor(self)
		_draw_crossing_ground()
		if drawer != null:
			_go_on(drawer.core.dug(drawer._seat()), func(u: Dictionary) -> void:
				_draw_unit_floor(u)
				_draw_unit(u, base))
			_go_on(drawer.core.floors(drawer._seat()), _draw_unit_floor)
			return
		for u: Dictionary in sim.units:
			if sim.under(u) and _on_screen(u):
				_draw_unit_floor(u)
				_draw_unit(u, base)
		for u: Dictionary in sim.units:
			if not sim.under(u) and _on_screen(u):
				_draw_unit_floor(u))
	_draw_rings()
	if drawer != null:
		drawer.charge()
	_draw_bodies([], base)
	_on_both(func() -> void:
		anim.draw_claws(self, TILE)
		_all_bars(false)
		atk.draw_shots(self)
		atk.draw(self)
		kits.draw_over(self))
	_on_both(func() -> void:
		if drawer != null:
			_go_on(drawer.core.flyers(drawer._seat()), _draw_unit.bind(base))
		else:
			for u: Dictionary in _by_feet(sim.units.filter(func(u: Dictionary) -> bool: return kits.high(u) > 0.0)):
				_draw_unit(u, base)
		_all_bars(true)
		kits.draw_air(self)
		knacks.over())
	mode = was if was in ["cast", "circle"] else ""
	_draw_signs(base)
	mode = was
	for w: Dictionary in _wisps:
		var k: float = w.t / 0.9
		var p: Vector2 = w.p - Vector2(sin(w.t * 9.0 + w.p.x) * 4.0, k * TILE * 1.3)
		Pix.dot(self, p, 2, Color(w.col, 0.9 * (1.0 - k)))
		Pix.dot(self, p - Vector2(0, T), 1, Color("ffffff", 1.0 - k))
	if mode == "place":
		_draw_site()
	if drawer != null:
		drawer.end()
	draw_set_transform_matrix(Transform2D.IDENTITY)


## Stand-ins are never drawn, their bodies are.
func _on_screen(x: Dictionary) -> bool:
	if x.has("slow"):
		return false
	var known: Variant = _shown.get(x.id) if _drawing else null
	if known != null:
		return known
	var yes: bool = super(x)
	if _drawing:
		_shown[x.id] = yes
	return yes


func _bugs_shown() -> Array:
	return []


## The plate in the middle of the land, in the colour of whoever holds it.
func _draw_middle() -> void:
	var at := px(Vector2(m.size) / 2.0)
	if atk.view.has_point(at) and (m.holds or m.rival.holds):
		Pix.disc(self, at, TILE * 1.3, Color(SELECT if m.holds else THEIRS, 0.16 + 0.06 * sin(_time * 3.0)))
		Pix.ring(self, at, TILE * 1.5, SELECT if m.holds else THEIRS, 2)


## The ground everything built stands on: plates that run into one another where buildings stand side by side.
func _draw_foundation() -> void:
	var parts: Array = []
	for s: Mission in duel.sides:
		for t: Dictionary in s.turrets:
			if t.has("cells") and t.hp > 0.0:
				var r := Rect2(Vector2(t.cells.position) * TILE, Vector2(t.cells.size) * TILE)
				if atk.view.intersects(r.grow(TILE)):
					parts.append(r)
	for step: Array in [[2, Ui.INK], [1, Color("6b6259")], [0, Color("4b453e")]]:
		for r: Rect2 in parts:
			draw_rect(r.grow(step[0] * T), step[1])


## The painter has come to `stop`: somebody `does` has to draw, somebody with something on him, or a structure. Then it goes on behind that.
func _go_on(stop: int, does: Callable, houses := [[], []], base := Transform2D.IDENTITY) -> void:
	var side := theirs
	while stop != Painter.DONE:
		if stop < 0:
			var n := -2 - stop
			if theirs != (n >= Painter.THEIRS):
				_cross_over()
			_draw_house(houses[int(n >= Painter.THEIRS)][n % Painter.THEIRS], base)
		else:
			if _is_theirs(stop / 2) != theirs:
				_cross_over()
			var u := m.find(stop / 2)
			if stop % 2 == 1:
				_draw_grip(u)
			else:
				does.call(u)
		stop = drawer.core.next()
	if theirs != side:
		_cross_over()


## Picked once for a frame's motion and once for its picture.
func special() -> Array:
	return _some


func _pick_special() -> void:
	var ids := {}
	if painter != null and duel.get("core") != null:
		for id in painter.notable():
			ids[id] = true
	else:
		for u: Dictionary in sim.units:
			if Kits.special(u):
				ids[u.id] = true
	for more: Variant in [selected, kits._flung, kits.rolling()]:
		for id: int in more:
			ids[id] = true
	_some = sim.units.filter(func(u: Dictionary) -> bool: return ids.has(u.id)) if not ids.is_empty() else []


func by_library() -> bool:
	return drawer != null


func stirs(dt: float) -> bool:
	if painter == null or not painter.able():
		return false
	painter.stir(dt)
	return true


func _all_bars(air: bool) -> void:
	if drawer == null or not drawer.bars_too():
		_draw_bars(air)
		return
	if not air:
		_draw_fixed_bars()
	_go_on(drawer.core.bars(drawer._seat(), air), _draw_bars_of)


## Whoever stands or is drawn elsewhere than the sim has him.
func place_some(_core: RefCounted) -> void:
	pass


## Everything that stands on the ground, from the back to the front.
## How far above others on the ground a kind is drawn: a boss over all, and what hangs on him over himself.
func top_of(kind: String) -> float:
	var p: Dictionary = D.stats(kind).get("passive", {}) if D.UNITS.has(kind) else {}
	return 1000.0 if p.get("leads", false) else 1001.0 if p.get("part", false) else 0.0


func _draw_bodies(_doomed: Array, base: Transform2D) -> void:
	if drawer != null:
		var houses := [[], []]
		var down := [PackedFloat32Array(), PackedFloat32Array()]
		_on_both(func() -> void:
			for t: Dictionary in m.turrets:
				if atk.view.grow(TILE * 2.0).has_point(px(t.pos)) and t.hp > 0.0:
					houses[int(theirs)].append(t)
					down[int(theirs)].append(t.pos.y))
		_go_on(drawer.core.bodies(down[0], down[1]), _draw_unit.bind(base), houses, base)
		return
	var rows: Array = [] # [whether it is a building, whether it is theirs, body]
	var order := PackedVector2Array() # how far down each is, and its number
	_on_both(func() -> void:
		for u: Dictionary in sim.units:
			if kits.high(u) <= 0.0 and not sim.under(u) and _on_screen(u):
				order.append(Vector2(u.pos.y + top_of(u.kind), rows.size()))
				rows.append([false, theirs, u])
		for t: Dictionary in m.turrets:
			if atk.view.grow(TILE * 2.0).has_point(px(t.pos)) and t.hp > 0.0:
				order.append(Vector2(t.pos.y, rows.size()))
				rows.append([true, theirs, t]))
	order.sort()
	for at in order:
		var r: Array = rows[int(at.y)]
		if r[1] != theirs:
			_cross_over()
		if r[0]:
			_draw_house(r[2], base)
		else:
			_draw_unit(r[2], base)
	if theirs:
		_cross_over()


## A frame of the rich art, or an emoji while that style is off.
func _rich(kind: String, clip: String, frame: float, at: Vector2, base: Transform2D, emoji: String, tint := Color.WHITE, flip := false) -> void:
	if Rich.has(kind):
		Rich.draw(self, kind, clip, int(frame), at, flip, base, tint)
	elif emoji != "":
		var t := Fluent.texture(emoji, 96.0)
		if t != null:
			draw_texture_rect(t, Rect2(at - Vector2.ONE * TILE * 0.7, Vector2.ONE * TILE * 1.4), false, tint)


## A building without a picture (the old style has none of them) shows the emoji it stands as.
func _icon(ci: CanvasItem, kind: String, at: Vector2, size: float) -> void:
	if Sprites.pixel(kind) != null or Sprites.glyph(kind) != "":
		super(ci, kind, at, size)
		return
	var t := Fluent.texture(HOUSE_GLYPH.get(M.setup(m.who, kind).get("of", kind), "🗼"), size * Sprites.screen_scale(ci))
	if t != null:
		ci.draw_texture_rect(t, Rect2(at - Vector2.ONE * size / 2.0, Vector2.ONE * size), false)


func _draw_house(t: Dictionary, base: Transform2D) -> void:
	if not t.has("of"):
		if t.kind == "stone" and Rich.art("stone") != "stone": # a wall as his own people raise it, up in a moment and gone in one
			var up := minf(1.0, t.life * 3.0) if t.life < INF else 1.0
			Rich.draw(self, "stone", "idle", t.id, px(t.pos) + Vector2(0, (1.0 - up) * 10 * T), false, base, Color(1, 1, 1, clampf(up * 2.0, 0.0, 1.0)))
		else:
			_draw_turret(t, base)
		return
	var at := px(t.pos)
	if not Rich.has(t.kind):
		_rich("", "", 0.0, at, base, HOUSE_GLYPH.get(t.of, "🗼"))
	elif t.built < 1.0:
		_draw_growing(t, at, base)
	else:
		Rich.draw(self, t.kind, "idle", int(_time * 7.0 + t.id * 3), at, theirs != (seat == 1), base) # no two beside each other in step


## A building on its way up, in its place: shown from the ground to where it has got to, with a bright edge there.
func _draw_growing(t: Dictionary, at: Vector2, base: Transform2D) -> void:
	if not Rich.on:
		_rich("", "", 0.0, at, base, "🥚")
		return
	var i: Dictionary = Rich._info[Rich.art(t.kind)]
	var tex := Rich._load(Rich.art(t.kind) + "_sheet.png")
	var cell := float(i.cell)
	var foot := (cell + float(i.n)) / 2.0 # the row its feet are on
	var up: float = roundf(foot * clampf(t.built, 0.06, 1.0))
	var from := Rich.cell_at(tex, int(i.anims.idle[0]), int(i.cell)) + Vector2(0, foot - up)
	var p := Pix.snap(at - Vector2.ONE * cell * T / 2.0) + Vector2(0, (foot - up) * T)
	draw_texture_rect_region(tex, Rect2(p, Vector2(cell, up) * T), Rect2(from, Vector2(cell, up)), Color(0.9, 0.85, 0.8))
	var wide := float(i.n) * T * 0.5
	Pix.line(self, Vector2(at.x - wide, p.y), Vector2(at.x + wide, p.y), Color(FIRE, 0.55 + 0.35 * sin(_time * 9.0)))
	for q in 2:
		Pix.dot(self, Vector2(at.x + randf_range(-wide, wide), p.y + randf_range(-4, 8)), 1, Color("fff0bd"))


func _draw_unit(u: Dictionary, base: Transform2D) -> void:
	super(u, base)
	if kits.marks() and Knacks.dug_in(m, u) and not u.air:
		# Dug in: a low bank in front of it.
		var feet: Vector2 = px(_unit_drawn(u)) + Vector2(anim.side(u.face) * 7 * T, _unit_dims(u).y * 0.5 - 3 * T)
		Pix.box(self, Rect2(feet - Vector2(4, 2) * T, Vector2(8, 4) * T), 1, Color("5f4b39"))
		Pix.box(self, Rect2(feet - Vector2(4, 2) * T, Vector2(8, 1) * T), 0, Color("a88f70"))
	_draw_grip(u)


## What the enemy has laid on a body: held, rooted, frozen, stunned.
func _draw_grip(u: Dictionary) -> void:
	var b: Dictionary = m.rival.shades.get(u.id, {})
	if b.is_empty() or not _on_screen(u):
		return
	var c := px(_unit_drawn(u))
	_other.kits.on_bug(self, b, c) # what they have laid on him is in their book
	if b.stun > 0.0 and b.get("stasis", 0.0) <= 0.0:
		var top := c - Vector2(0, _unit_dims(u).y * 0.5)
		for i in 3:
			var a := _time * 6.0 + i * TAU / 3.0
			Pix.dot(self, top + Vector2(cos(a) * sim.ustats(u).r * TILE, sin(a) * 2 * T), 1, Color("fde68a"))


## With a building in the hand: the free ground there is light on, cell by cell, and the building itself.
func _draw_site() -> void:
	if m.claims != _plots_of:
		_plots = Works.plots(m)
		_plots_of = m.claims
	for c: Vector2i in _plots:
		var r := Rect2(Vector2(c) * TILE, Vector2(TILE, TILE)).grow(-T)
		if atk.view.intersects(r):
			draw_rect(r, Color(_livery(), 0.13))
	if ghost.is_empty():
		return
	var e: Dictionary = M.setup(m.who, picked_kind)
	var col: Color = Ui.BAD if not ghost.ok or Works.bar_place(m, picked_kind) != "" else SELECT
	var side: Vector2 = Vector2.ONE * e.wide * TILE
	var box := Rect2(px(ghost.at) - side / 2.0, side)
	Pix.box(self, box, 0, Color(col, 0.25))
	Pix.box_line(self, box, 0, col, maxi(1, roundi(0.7 / zoom)))
	if ghost.ok:
		_rich(picked_kind, "idle", 0.0, px(ghost.at), fx.base, "", Color(1, 1, 1, 0.65), seat == 1)


## Bars of ours go from green to red with what is left; theirs are red.
func _health(k: float) -> Color:
	return THEIRS if theirs else super(k)


func _draw_fixed_bars() -> void:
	for t: Dictionary in m.turrets:
		if not t.has("of"):
			if t.hp < t.max_hp and _barred(t):
				_hp_bar(px(t.pos) - Vector2(0, TILE * 0.5 + 2 * T), TILE * 0.75, t.hp / t.max_hp, _health(1.0))
			continue
		var wide: float = maxf(0.75, t.wide * 1.7) * TILE
		var high: float = float(Rich._info[Rich.art(t.kind)].get("n", 16)) * 0.5 if Rich.has(t.kind) else 10.0
		var top := px(t.pos) - Vector2(0, (high + {"core": 15.0, "bunker": 11.0, "house": 9.0, "node": 6.0}[t.of]) * T)
		if t.built < 1.0:
			_hp_bar(top, wide, t.built, FIRE)
		elif t.hp < t.max_hp or t.id in sites:
			_hp_bar(top, wide, t.hp / t.max_hp, _health(t.hp / t.max_hp))
		if t.has("makes") and t.built >= 1.0:
			_draw_work(t, top - Vector2(0, 11 * T))


## Over a house: whom it is about to send, and how soon.
func _draw_work(t: Dictionary, at: Vector2) -> void:
	if not atk.view.has_point(at):
		return
	var box := Rect2(at - Vector2(8, 7) * T, Vector2(16, 14) * T)
	Pix.box(self, box.grow(T), 1, Ui.INK)
	Pix.box(self, box, 1, Color(_livery().darkened(0.6)))
	hud.face(self, t.makes, box.grow(-T))
	var k: float = clampf(t.done / Works.every(m, t.makes), 0.0, 1.0)
	draw_rect(Rect2(Vector2(box.position.x, box.end.y), Vector2(box.size.x, 2 * T)), Ui.INK)
	draw_rect(Rect2(Vector2(box.position.x, box.end.y), Vector2(roundf(box.size.x * k / T) * T, 2 * T)), AMBER)


## Buildings are ringed as wide as they stand.
func _draw_ring(id: int, col: Color) -> void:
	var t := m.find(id)
	var body: Dictionary = t.get("body", t)
	if body.has("cells"):
		Pix.box_line(self, Rect2(Vector2(body.cells.position) * TILE, Vector2(body.cells.size) * TILE).grow(T), 0, col, 1)
	else:
		super(id, col)


# --- the HUD ---

func _draw_ui() -> void:
	_hits.clear()
	hud.draw()
	_draw_box()
	if sim.over() and _ending >= ENDS:
		hud.draw_end()
	else:
		_draw_menu()


## What the pointer is drawing round bodies.
func _draw_box() -> void:
	if not _box.is_empty() and _box.from.distance_to(_box.to) > 8.0:
		var r := Rect2(_box.from, Vector2.ZERO).expand(_box.to)
		ui.draw_rect(r, Color(SELECT, 0.1))
		Ui.frame(ui, r, SELECT)
