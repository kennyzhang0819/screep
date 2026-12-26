extends "res://view/squad_view.gd"
## A mission on screen: the squad's board and controls, with a town to build, laid out as in StarCraft II. Our buildings
## and the Lantern are the squad's `sites`, `selected` the troops, which take orders. What can be ordered is on the command
## card (mission_orders.gd), its hotkeys too. Besides those: Z, X and C are the commander's powers, Space looks at the
## Lantern, Tab goes through the kinds in the selection, F2 takes every troop and F3 the base.
## A building picked on the card stays in the hand until a right-click; with the button held it is laid in rows.

const Mission := preload("res://sim/mission.gd")
const M := preload("res://sim/mission_defs.gd")
const Works := preload("res://sim/mission_works.gd")
const Plot := preload("res://sim/mission_plot.gd")
const Powers := preload("res://sim/mission_powers.gd")
const Knacks := preload("res://sim/mission_knacks.gd")
const Hud := preload("res://view/mission_hud.gd")
const Minimap := preload("res://view/minimap.gd")
const Night := preload("res://view/night.gd")
const Fog := preload("res://view/fog.gd")
const Land := preload("res://view/land.gd")
const KnackView := preload("res://view/mission_knacks.gd")

signal won(time: float, stars: int)

const NIGHTFALL := 5.0 # seconds the light takes to go or come back
const POD_HIGH := 15.0 # tiles above the ground a pod is first seen
const POD_LIES := 1.6 # seconds an opened pod lies about
const START_ZOOM := 0.667
const STROKE := 0.5 # tiles a press has to be drawn before it lays a row
const ENDS := 2.6 # seconds the end is watched before its page comes up
const FIRE := Color("ffb347")
const COPPER := Color("ec8a4a")
const OIL := Color("7fd6d6")
const HOUSE_GLYPH := {"core": "🏰", "node": "⛏️", "house": "🏠", "hall": "🏛️", "lantern": "🏮", "beacon": "⛲"}
const CAST_KEYS := {KEY_Z: 0, KEY_X: 1, KEY_C: 2}
const OWN_MODES := ["power", "place", "move", "patrol"] # modes whose click this view takes itself
const ON_MAP := ["power", "attack", "move", "patrol"] # and those a click on the small map works for
const CARD_ONLY := [KEY_Q, KEY_E, KEY_R, KEY_A, KEY_F, KEY_H, KEY_L, KEY_P] # the squad's hotkeys, which here only the card answers to
const KEYS := [["Move", "M"], ["Stop", "Y"], ["Hold", "H"], ["Patrol", "P"], ["Powers", "Z X C"], ["Find Lantern", "Space"],
	["All troops", "F2"], ["Base", "F3"], ["Next kind", "Tab"]] # for the settings page; the rest are on the card

var commander := "marshal"
var mission := M.FIRST_MISSION
var difficulty := 1

var m: Mission # the same sim, by its own type
var hud := Hud.new()
var minimap := Minimap.new()
var night := Night.new()
var fog := Fog.new()
var land := Land.new()
var knacks := KnackView.new()
var alarms: Array = [] # {pos (tiles), t}: what the small map points at
var picked_power := -1 # the power a click is waited for
var picked_kind := "" # and the building
var ghost := {} # where that would go: {at, ok, more and rank (what the rings there would give it), lifts (what its own would)}
var _laying := false # the button is held with a building in the hand
var _stroke := false # and the pointer has gone far enough for it to be no click
var _laid := Vector2.ZERO # the tile it was last held over
var _plots: Array = [] # the cells something could be put on, while a building is in the hand
var _plots_of := 0 # and what they were worked out from
var _dark := 0.0
var _lead_kind := "" # the kind in the selection whose abilities the card shows
var _open_pods: Array = [] # {pos (tiles), t}
var _wisps: Array = [] # souls, copper and oil on their way up, {p (board px), t, col}
var _tolls := 9.0 # seconds since the Bell last tolled
var _hurt_at := {} # body id -> when it last raised an alarm
var _rallied := -9.0 # when the rally point was last set
var _mapping := false # the pointer is dragging over the small map
var shifted := false # Shift was down at the last click or key
var _last_space := -9.0
var _ending := 0.0 # seconds since the mission was won or lost


func _ready() -> void:
	hud.v = self
	knacks.v = self
	minimap.v = self
	settings.keys = KEYS
	super()
	add_child(fog)
	add_child(night)


func _new_sim(game_seed: int) -> Squad:
	Flair.dress(commander)
	m = Mission.new()
	m.begin(commander, mission, difficulty, game_seed)
	land.open(m.plan)
	return m


func _exit_tree() -> void:
	super()
	Flair.dress("")


## A commander's people are of no pack.
func unit_tags(u: Dictionary) -> Array:
	return super(u).slice(0, -1)


func marks_of(u: Dictionary, chip: Callable) -> Array:
	var out := knacks.on_card(u, chip)
	if u.get("strong", 0.0) > 0.0:
		out.append(card._fx("Strong slot", "Its slot sent it with this much more health and damage.", 1, -1.0, "+%d%%" % roundi(u.strong * 100.0)))
	return out


## What this commander calls a kind.
func _name(kind: String) -> String:
	return M.name_of(m.who, kind) if D.UNITS.has(kind) else super(kind)


func restart(game_seed := 0) -> void:
	super(game_seed)
	minimap.paint(m, land.mini)
	fog.open(m, TILE)
	hud.open()
	alarms.clear()
	_open_pods.clear()
	_wisps.clear()
	_hurt_at.clear()
	_dark = 0.0
	_ending = 0.0
	picked_power = -1
	picked_kind = ""
	ghost = {}
	_number_gang()
	set_zoom(START_ZOOM)
	look_at_tile(m.core.pos)


## Outlaws and heroes answer to the number they were hired as.
func _number_gang() -> void:
	for i in m.gang.size():
		if m.gang[i].id != -1:
			groups[i + 1] = [m.gang[i].id]


func see_all() -> void:
	zoom = _zoom_out()
	_zoom_to = zoom
	look_at_tile(Vector2(sim.size) / 2.0)


## What is over the lowest part of the console; the taller blocks beside it hide a little more.
func _open_view() -> Rect2:
	return Rect2(screen.position, screen.size - Vector2(0, Hud.MID_H))


func hud_at_tile(p: Vector2) -> Vector2:
	return position + p * TILE * zoom


## As far out as the land still fills the screen.
func _zoom_out() -> float:
	var room := _open_view().size / _land_seen().size
	return maxf(room.x, room.y)


## The part of the land the camera may show, in board units.
func _land_seen() -> Rect2:
	return Rect2(Vector2.ZERO, Vector2(sim.size) * TILE).grow(6.0 * TILE)


func _pan_limits() -> Rect2:
	var view := _open_view()
	var seen := _land_seen()
	var lo := view.end - seen.end * zoom
	return Rect2(lo, (view.position - seen.position * zoom - lo).max(Vector2.ZERO))


# --- the loop ---

func _process(delta: float) -> void:
	var before := _reported
	super(delta)
	if _reported and not before and m.state == "won":
		won.emit(m.clock, m.bonuses.filter(func(b: Dictionary) -> bool: return b.state == "won").size())
	if not _still():
		var dt := delta * speed
		if m.over():
			_end(delta)
		var to := 1.0 if m.phase != "day" and m.state != "won" or m.state == "lost" else 0.0
		_dark = move_toward(_dark, to, dt / NIGHTFALL)
		_tolls += dt
		for list: Array in [alarms, _open_pods, _wisps]:
			for x: Dictionary in list:
				x.t += dt
		alarms = alarms.filter(func(a: Dictionary) -> bool: return a.t < 4.0)
		_open_pods = _open_pods.filter(func(p: Dictionary) -> bool: return p.t < POD_LIES)
		_wisps = _wisps.filter(func(w: Dictionary) -> bool: return w.t < 0.9)
		hud.advance(dt)
	if not menu:
		hud.answer(delta)
	if not _mode_stands():
		mode = ""
	if mode != "power":
		picked_power = -1
	if mode != "place":
		picked_kind = ""
		_laying = false
	_find_ghost()
	fog.show_fog(m, Rect2(-position / zoom, screen.size / zoom).grow(TILE), delta)
	night.show_dark(_dark, _lamps() if _dark > 0.0 else [], Rect2(-position / zoom, screen.size / zoom).grow(TILE), TILE, _time)


## Whether whoever would do what a click is waited for is still there and still selected.
func _mode_stands() -> bool:
	match mode:
		"power":
			return picked_power >= 0
		"place":
			return picked_kind != ""
		"move", "attack", "patrol":
			return not selected.is_empty()
	return true


## The end, shown before its page: won, the Wound closes and the horde falls to pieces; lost, the light goes.
func _end(delta: float) -> void:
	var before := _ending
	_ending += delta
	if m.state != "won":
		return
	var at := px(m.nest)
	for i in 4:
		var when := 0.1 + i * 0.35
		if before < when and _ending >= when and RichFloor.on():
			atk.blast(at + Vector2.from_angle(i * 2.1) * TILE * (0.0 if i == 0 else 1.2), TILE * (3.2 - i * 0.5), "fire")
			_shake = maxf(_shake, 12.0 - i * 2.0)
	if before < 0.4 and _ending >= 0.4:
		for b: Dictionary in m.bugs:
			if _on_screen(b):
				atk.event({"type": "kill", "id": b.id, "kind": b.kind, "pos": b.pos})


func _lamps() -> Array:
	if m.state == "lost":
		return []
	var out := m.lights()
	for i in out.size():
		if out[i][0] == m.lantern.pos:
			out[i] = [_lantern_at() / TILE, out[i][1]]
	# A little light goes with whoever carries one, and with what was built where the Lantern has gone from.
	for t: Dictionary in m.turrets:
		if t.has("paid") and not m.lit(t.pos):
			out.append([t.pos, 3.5])
	for g: Dictionary in m.gang:
		var u := m.find(g.id)
		if not u.is_empty():
			out.append([stands(u) / TILE, 4.0])
	for id: int in m.leaving:
		var u := m.find(id)
		if not u.is_empty():
			out.append([u.pos, 3.5])
	out.append([m.nest, 6.0])
	for l: Dictionary in m.lances:
		out.append([l.pos, 5.0])
	return out + land.lamps


func _take_events() -> void:
	for e: Dictionary in sim.events:
		var at := px(e.pos) if e.has("pos") else Vector2.ZERO
		if knacks.event(e):
			continue
		match e.type:
			"landed":
				_open_pods.append({"pos": e.pos, "t": 0.0})
				_shake = maxf(_shake, 3.0)
				fx.ring(at, Color("d9d2c8"), 6.0, TILE * 1.3, 0.3, 3.0)
				_puff(at, 7, "smoke")
			"power":
				fx.ring(at, _livery(), 8.0, e.radius * TILE, 0.4, 4.0)
				if e.id == "bribe":
					fx.add("dots", at, 0.8, {"col": Color("f2bf45"), "n": 22, "reach": e.radius * TILE, "r": 3.0})
			"smoke", "gone_home", "called":
				_puff(at, 9, "smoke")
				fx.ring(at, Color("b6b3b1"), 4.0, TILE, 0.35, 3.0)
			"soul":
				if atk.view.has_point(at) and _wisps.size() < 60:
					_wisps.append({"p": at, "t": 0.0, "col": Color("7fd6d8")})
			"dug":
				if atk.view.has_point(at) and _wisps.size() < 60:
					_wisps.append({"p": at - Vector2(0, TILE * 0.4), "t": 0.0, "col": COPPER if e.what == "copper" else OIL})
			"wave", "job":
				hud.told(e)
			"built", "rank", "back", "trained":
				fx.ring(at, AMBER, 4.0, TILE * 1.5, 0.45, 3.0)
				if e.type == "rank":
					fx.add("dots", at, 0.6, {"col": Color("fbbf24"), "n": 16, "reach": TILE, "r": 2.5})
				if e.type == "back":
					_number_gang()
				hud.told(e)
			"lit":
				_shake = maxf(_shake, 5.0)
				for i in 3:
					fx.ring(at, FIRE, 10.0, TILE * (3.0 + i * 3.0), 0.7 + i * 0.25, 5.0)
				hud.told(e)
			"toll":
				_tolls = 0.0
				fx.ring(at, Color("9563dc"), 10.0, TILE * 5.0, 0.8, 4.0)
				_shake = maxf(_shake, 2.0)
			"climb":
				fx.ring(at, Color("9563dc"), 3.0, TILE * 0.6, 0.25, 2.0)
			"boss":
				_shake = maxf(_shake, 14.0)
				fx.ring(at, Ui.BAD, 10.0, TILE * 5.0, 0.8, 6.0)
				alarms.append({"pos": e.pos, "t": 0.0})
				hud.told(e)
			"raid":
				alarms.append({"pos": e.pos, "t": 0.0})
				hud.told(e)
			"boom":
				if e.kind in ["shell", "pod"]:
					atk.event(e.merged({"kind": "mine"}, true))
					_shake = maxf(_shake, 3.0)
			"leaves", "night", "dawn", "last", "bonus", "bonus_won", "bonus_lost", "fallen", "over":
				hud.told(e)
			"bite":
				_alarm(e)
	super()


## What of ours is bitten out of sight is pointed at on the small map, not more than once in a while.
func _alarm(e: Dictionary) -> void:
	var x := m.find(e.get("target", -1))
	if x.is_empty() or _time - _hurt_at.get("t", -9.0) < 4.0 or atk.view.has_point(px(e.pos)):
		return
	if x.has("of"):
		_hurt_at.t = _time
		alarms.append({"pos": x.pos, "t": 0.0})
		if x.get("of", "") in ["core", "lantern"]:
			hud.warn("The Lantern is under attack" if x.of == "lantern" else "The base is under attack")


func _puff(at: Vector2, n: int, col: String) -> void:
	if RichFloor.on():
		atk.puffs(at, n, 110.0, {"col": col, "wide": 14.0})


func _livery() -> Color:
	return Color(m.who.color)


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
	if CAST_KEYS.has(k.keycode):
		ready_power(CAST_KEYS[k.keycode])
		return
	match k.keycode:
		KEY_SPACE:
			# Once for the Lantern, twice for the base.
			look_at_tile(m.core.pos if _time - _last_space < 0.4 else m.lantern.pos)
			_last_space = _time
		KEY_TAB:
			_next_kind(-1 if k.shift_pressed else 1)
		KEY_F3:
			# Once to select it, again to go there.
			if sites == [m.core.id] and selected.is_empty():
				look_at_tile(m.core.pos)
			_take([m.core.id])
		_:
			if not k.keycode in CARD_ONLY:
				super(k)


func ready_power(i: int) -> void:
	var why := Powers.bar(m, i)
	if why != "":
		hud.refuse(why)
		return
	mode = "power"
	picked_power = i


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
	const HOUSES := {"core": -2, "hall": -3, "house": -3, "node": -4, "gun": -5, "lantern": -6}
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
		if u.get("kind", "") != kind:
			continue
		if u.ab <= 0.0:
			return u
		if first.is_empty():
			first = u
	return first


## Paths are bought for chips in a run; a mission has its own upgrades.
func path_kind() -> String:
	return ""


## A box takes troops, else buildings, the Lantern only by itself.
func _boxed(units: Array, built: Array, _all: bool) -> Array:
	if not units.is_empty():
		return units
	var houses := built.filter(func(id: int) -> bool: return m.find(id).get("of", "") not in ["", "lantern"])
	return built if houses.is_empty() else houses


## An attack never goes for what the mission is lost with: a click on the Lantern or the base sends troops there.
func _victim_at(p: Vector2) -> Dictionary:
	var x := super(p)
	return {} if x.get("of", "") in ["lantern", "core"] else x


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
		m.order(selected, "attack_move", minimap.tile_at(at), -1, shift)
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
		"power":
			if not m.power(picked_power, p):
				why = {"raise": "Nobody to raise there", "spring": "Nobody to heal there", "relight": "copper" if not Knacks.husks_at(m, p, m.who.powers[picked_power].radius).is_empty() else "No shell there"}.get(m.who.powers[picked_power].id, "Not there")
			shift = false
		"place":
			why = Works.bar_place(m, picked_kind)
			if why == "" and not m.place(picked_kind, p):
				why = "site"
			if why == "":
				# It stays in the hand, but for one there can be no more of.
				_laying = Works.bar_place(m, picked_kind) != "most"
				_stroke = false
				_laid = p
				mode = "place" if _laying else ""
				return
		"move", "patrol":
			m.order(selected, mode, p, -1, shift)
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
		m.place(picked_kind, _laid.lerp(p, float(i) / n), true)
	_laid = p


## Where the building in the hand would go, and what rings would do for it or it for others.
func _find_ghost() -> void:
	ghost = {}
	if mode != "place" or _over_ui(_mouse):
		return
	var e: Dictionary = M.setup(m.who, picked_kind)
	var p := board_at(_mouse)
	var at := Works.site(m, picked_kind, p, 0.0 if _laying else M.PLACE_SNAP)
	var ok := at.x >= 0.0
	if not ok:
		var cells := m.footprint(p, e.wide)
		at = Vector2(cells.position) + Vector2(cells.size) / 2.0
	ghost = {"at": at, "ok": ok, "more": 0.0, "rank": 0.0, "lifts": lifted(e, at)}
	for h: Dictionary in _lifters(e.of):
		if Works.in_ring(m, h.kind, h.pos, at):
			ghost.more += M.setup(m.who, h.kind).ring.get("more", 0.0)
			ghost.rank += M.setup(m.who, h.kind).ring.get("rank", 0.0)


## The halls whose rings lift buildings of this sort.
func _lifters(of: String) -> Array:
	return Works.standing(m, "hall").filter(func(h: Dictionary) -> bool: return M.setup(m.who, h.kind).get("ring", {}).get("on", "") == of)


## What the ring of a hall lifts when it stands at `at`.
func lifted(e: Dictionary, at: Vector2) -> Array:
	return m.turrets.filter(func(t: Dictionary) -> bool: return t.get("of", "") == e.ring.on and Works.in_ring(m, e.kind, at, t.pos)) if e.has("ring") else []


## Whoever of ours at `p` troops could be sent after: a unit, a building or the Lantern, else {}.
func _rally_on(p: Vector2) -> Dictionary:
	var u := _unit_under(p)
	if not u.is_empty():
		return u
	var t := m.find(_structure_under(p))
	return t if t.has("of") else {}


## Where the base sends every wave: a point, or after somebody.
func _set_rally(p: Vector2, coarse: bool) -> void:
	var on := _rally_on(p) if not coarse else m.lantern if p.distance_to(m.lantern.pos) < 2.0 else {}
	if on.is_empty():
		m.set_rally(p)
		_marks.append({"pos": px(p), "col": AMBER, "t": 0.0})
	else:
		if on.id == m.lantern.id:
			m.set_rally()
		else:
			m.set_rally(p, on.id)
		_blink(on.id, AMBER)
	_rallied = _time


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
		# What the squad's view leaves alone: a right-click on the small map, and one on something on order.
		var hit := _tap_ui(_mouse, true)
		if minimap.rect.has_point(_mouse):
			_command(_mouse, event.shift_pressed)
		else:
			hud.orders.take_back(hit)
	if event is InputEventMouseMotion and _mapping:
		look_at_tile(minimap.tile_at(_mouse).clamp(Vector2.ZERO, Vector2(sim.size)))
	if event is InputEventMouseMotion and _laying and mode == "place" and not _over_ui(_mouse):
		_lay_to(board_at(_mouse))


## A right-click: with nothing but buildings selected their rally point; else as ever.
func _command(at: Vector2, shift: bool) -> void:
	var on_map := minimap.rect.has_point(at)
	var p := minimap.tile_at(at) if on_map else board_at(at)
	if selected.is_empty():
		if m.core.id in sites:
			_set_rally(p, on_map)
		return
	if on_map:
		m.order(selected, "move", p, -1, shift)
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
	if best != NOTHING:
		return best
	for i in m.beacons.size():
		if (m.beacons[i].pos + Vector2(0, -0.8)).distance_to(p) < 1.2:
			return CRYSTAL - 10 - i
	return NOTHING


## Zombies and beacons; what is ours to command is selected instead.
func _watchable() -> bool:
	return watched <= CRYSTAL - 10 and CRYSTAL - 10 - watched < m.beacons.size() or m.find(watched).has("slow") and fog.sees(m.find(watched).pos)


func _tap_ui(at: Vector2, only_check: bool) -> String:
	for i in range(_hits.size() - 1, -1, -1):
		var h: Array = _hits[i]
		if h[0].has_point(at):
			if not only_check and hud.tap(h[1]):
				return h[1]
			break
	return super(at, only_check)


# --- the board ---

func _draw_terrain() -> void:
	var map := Rect2(Vector2.ZERO, Vector2(sim.size) * TILE)
	_terrain.draw_rect(map.grow(4000.0), Land.VOID)
	if land.deck != null:
		_terrain.draw_texture_rect(land.deck, map.grow(land.pad * TILE), false)


## The Wound, the cracks the zombies climb out of, and the ring of a bonus to stand in.
func _draw_fixed(base: Transform2D) -> void:
	_draw_foundation()
	for g: String in m.gates:
		var at := px(m.gates[g])
		if g == "wound" or not atk.view.has_point(at):
			continue
		var busy: bool = m.raids.any(func(r: Dictionary) -> bool: return r.gate == g) or m.columns.any(func(c: Dictionary) -> bool: return c.gate == g)
		if busy:
			Pix.ring(self, at, TILE * (0.5 + fmod(_time, 0.8) * 2.2), Color(Ui.BAD, 1.0 - fmod(_time, 0.8) / 0.8), 2, 0.7)
		Rich.draw(self, "scar", "idle", int(_time * (12.0 if busy else 4.0)), at, false, base)
	if atk.view.has_point(px(m.nest)) and not (m.state == "won" and _ending > 0.5):
		Rich.draw(self, "wound", "idle", int(_time * (11.0 if m.phase != "day" else 6.0)), px(m.nest), false, base)
	for b: Dictionary in m.bonuses:
		if b.state == "open" and b.kind == "take":
			var at := px(m._spot(b.at))
			var tone := Color(FIRE, 0.85)
			Pix.ring(self, at, b.radius * TILE, Color(tone, 0.4), 1)
			if b.t > 0.0:
				Pix.arc(self, at, b.radius * TILE, -PI / 2.0, TAU * b.t / b.time, tone, 2)
	knacks.under(base)


## The ground everything we have built stands on: plates that run into one another where buildings stand side by side.
func _draw_foundation() -> void:
	var parts: Array = []
	for t: Dictionary in m.turrets:
		if t.has("cells") and t.hp > 0.0:
			var r := Rect2(Vector2(t.cells.position) * TILE, Vector2(t.cells.size) * TILE)
			if atk.view.intersects(r.grow(TILE)):
				parts.append(r)
	for step: Array in [[2, Ui.INK], [1, Color("6b6259")], [0, Color("4b453e")]]:
		for r: Rect2 in parts:
			draw_rect(r.grow(step[0] * T), step[1])


func _draw_hive(_base: Transform2D) -> void:
	pass


func _draw_turrets(_base: Transform2D) -> void:
	pass # they stand among the troops here


## A zombie in the fog is neither drawn nor to be pointed at.
func _on_screen(x: Dictionary) -> bool:
	return super(x) and (not x.has("slow") or fog.sees(x.pos))


func _bug_under(p: Vector2) -> Dictionary:
	var b := super(p)
	return b if not b.is_empty() and fog.sees(b.pos) else {}


func _bug_drawn(p: Vector2) -> Dictionary:
	var b := super(p)
	return b if not b.is_empty() and fog.sees(b.pos) else {}


## Everything that stands on the ground, from the back to the front.
func _draw_bodies(doomed: Array, base: Transform2D) -> void:
	var rows: Array = [] # [how far down, number, what, body]
	for u: Dictionary in sim.units + doomed:
		if kits.high(u) <= 0.0 and not sim.under(u) and _on_screen(u):
			rows.append([u.pos.y, rows.size(), "unit", u])
	for b: Dictionary in sim.bugs:
		if not _bug_up(b) and _on_screen(b):
			rows.append([b.pos.y, rows.size(), "bug", b])
	for t: Dictionary in m.turrets:
		if atk.view.grow(TILE * 2.0).has_point(px(t.pos)):
			rows.append([t.pos.y, rows.size(), "house", t])
	for b: Dictionary in m.beacons:
		if atk.view.grow(TILE * 2.0).has_point(px(b.pos)):
			rows.append([b.pos.y, rows.size(), "beacon", b])
	for p: Dictionary in _open_pods:
		rows.append([p.pos.y - 0.3, rows.size(), "pod", p])
	for d: Dictionary in land.things:
		if atk.view.intersects(d.box):
			rows.append([d.low, rows.size(), "thing", d])
	for b: Dictionary in m.bonuses:
		if b.id == "cellar" and b.state != "lost":
			rows.append([b.at[1] - 1.6, rows.size(), "cellar", b])
	rows.sort()
	for r: Array in rows:
		match r[2]:
			"unit":
				_draw_unit(r[3], base)
			"bug":
				_draw_bug(r[3], base)
			"house":
				_draw_house(r[3], base)
			"thing":
				land.draw(self, r[3], _time, base)
			"beacon":
				_rich("beacon", "lit" if r[3].lit else "idle", _time * 10.0, px(r[3].pos), base, "⛲")
			"pod":
				_rich("pod", "open", r[3].t * 14.0 if r[3].t < 0.2 else 2.0, px(r[3].pos), base, "", Color(1, 1, 1, clampf((POD_LIES - r[3].t) * 2.5, 0.0, 1.0)))
			"cellar":
				_rich("cellar", "idle", _time * 5.0, px(m._spot(r[3].at)) - Vector2(0, TILE * 1.4), base, "🛢️")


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


func _lantern_at() -> Vector2:
	var l: Dictionary = m.lantern
	return Pix.snap(px((l.pos as Vector2).lerp(l.was, lag / Squad.DT)))


func _draw_house(t: Dictionary, base: Transform2D) -> void:
	if not t.has("of"):
		if Rich.art("stone") != "stone": # a wall as his own people raise it, up in a moment and gone in one
			var up := minf(1.0, minf((t.get("whole", t.life) - t.life) * 5.0, t.life * 3.0)) if t.life < INF else 1.0
			Rich.draw(self, "stone", "idle", t.id, px(t.pos) + Vector2(0, (1.0 - up) * 10 * T), false, base, Color(1, 1, 1, clampf(up * 2.0, 0.0, 1.0)))
		else:
			_draw_turret(t, base) # a piece of a Warden's wall
		return
	var at := px(t.pos)
	match t.get("of", ""):
		"lantern":
			_draw_lantern(t, base)
			return
		"gun":
			if t.built >= 1.0:
				_draw_turret(t, base)
				return
			_plate(at, 16)
	if not Rich.has(t.kind) and not t.has("unit"):
		_rich("", "", 0.0, at, base, HOUSE_GLYPH.get(t.of, "🗼"))
		return
	if t.built < 1.0:
		_draw_growing(t, at - Vector2(0, 2 * T if t.of == "gun" else 0.0), base)
		return
	# No two beside each other in step, and what a ring lifts works faster.
	Rich.draw(self, t.kind, "idle", int(_time * 7.0 * (1.0 + t.lift.more) + t.id * 3), at, false, base)


## A building on its way up: shown from the ground to where it has got to, with a bright edge there. What a
## grub turns into waits in an egg; what the Fence buys comes down in one piece.
func _draw_growing(t: Dictionary, at: Vector2, base: Transform2D) -> void:
	if not Rich.on:
		_rich("", "", 0.0, at, base, "🥚")
		return
	if t.has("unit") and m.who.id == "shepherd":
		# It stirs faster the nearer it is to hatching.
		var beat := roundf(sin(_time * (4.0 + 10.0 * t.built)) * (0.6 + t.built))
		Rich.draw(self, "brood_egg", "idle", int(_time * (4.0 + 8.0 * t.built)), at + Vector2(beat, 0.0) * T, false, base)
		return
	if m.who.id not in ["shepherd", "gardener"] and t.built < 0.5:
		var k: float = t.built / 0.5
		Pix.oval(self, at + Vector2(0, 6 * T), TILE * 0.5 * k, TILE * 0.2 * k, Color(0, 0, 0, 0.35))
		at.y -= (1.0 - k * k) * TILE * 9.0
		Rich.draw(self, t.kind, "idle", 0, at, false, base)
		return
	var i: Dictionary = Rich._info[Rich.art(t.kind)]
	var tex := Rich._load(Rich.art(t.kind) + "_sheet.png")
	var cell := float(i.cell)
	var foot := (cell + float(i.n)) / 2.0 # the row its feet are on
	var up: float = roundf(foot * clampf(t.built, 0.06, 1.0))
	var from := Vector2(float(i.anims.idle[0]) * cell, foot - up)
	var p := Pix.snap(at - Vector2.ONE * cell * T / 2.0) + Vector2(0, (foot - up) * T)
	draw_texture_rect_region(tex, Rect2(p, Vector2(cell, up) * T), Rect2(from, Vector2(cell, up)), Color(0.9, 0.85, 0.8))
	var wide := float(i.n) * T * 0.5
	Pix.line(self, Vector2(at.x - wide, p.y), Vector2(at.x + wide, p.y), Color(FIRE, 0.55 + 0.35 * sin(_time * 9.0)))
	for q in 2:
		Pix.dot(self, Vector2(at.x + randf_range(-wide, wide), p.y + randf_range(-4, 8)), 1, Color("fff0bd"))


func _draw_lantern(l: Dictionary, base: Transform2D) -> void:
	var at := _lantern_at()
	Pix.oval(self, at + Vector2(0, 16 * T), 17 * T, 5 * T, Color(0, 0, 0, 0.35))
	if l.has("fire"):
		var r: float = l.fire.radius * TILE
		Pix.ring(self, at, r, Color(FIRE, 0.35 + 0.1 * sin(_time * 5.0)), 1)
		if RichFloor.on() and randf() < 0.7:
			var p := at + Vector2.from_angle(randf() * TAU) * r * sqrt(randf_range(0.1, 1.0))
			atk.dust(p, "fire", 2, 50.0, {"life": 0.6, "lift": -60.0, "s": 1})
	_rich("lantern", "out" if l.hp <= 0.0 else "walk" if l.rolling else "idle", _time * 9.0, at, base, "🏮", Color.WHITE, absf(angle_difference(l.aim, PI)) < 0.5)
	if m.phase == "last" and l.hp > 0.0 and _ending < 0.5:
		_draw_burning(at)


## The fire that goes from the Lantern into the Wound, wider as it nears its end.
func _draw_burning(from: Vector2) -> void:
	var to := px(m.nest)
	var a := from - Vector2(0, 14 * T)
	var k := clampf(m.burnt / float(m.plan.lantern.burn), 0.0, 1.0)
	var w := 3 + int(5.0 * k) + int(sin(_time * 30.0) > 0.0)
	Pix.line(self, a, to, Color("a82a14", 0.55), w + 4)
	Pix.line(self, a, to, Color("ff9d2e"), w)
	Pix.line(self, a, to, Color("fffbd2"), maxi(1, w - 4))
	Pix.disc(self, to, (8.0 + 16.0 * k + 2.0 * sin(_time * 11.0)) * T, Color("ff9d2e", 0.5))
	Pix.disc(self, to, (4.0 + 10.0 * k) * T, Color("fffbd2", 0.8))
	if RichFloor.on() and randf() < 0.8:
		atk.dust(to + Vector2.from_angle(randf() * TAU) * TILE * randf_range(0.3, 1.2), "fire", 3, 140.0, {"life": 0.7, "lift": -90.0})


func _draw_unit(u: Dictionary, base: Transform2D) -> void:
	super(u, base)
	if u.get("firm", 0.0) > 0.0:
		# Dug in: a low bank in front of it.
		var feet: Vector2 = px(_unit_drawn(u)) + Vector2(anim.side(u.face) * 7 * T, _unit_dims(u).y * 0.5 - 3 * T)
		Pix.box(self, Rect2(feet - Vector2(4, 2) * T, Vector2(8, 4) * T), 1, Color("5f4b39"))
		Pix.box(self, Rect2(feet - Vector2(4, 2) * T, Vector2(8, 1) * T), 0, Color("a88f70"))


## Sleepers stand and sway; so does one that is back at its place. The Bell swings.
func _draw_bug(b: Dictionary, base: Transform2D) -> void:
	if m.state == "won" and _ending > 0.4:
		return
	var still: bool = b.pos.distance_squared_to(b.get("was", b.pos)) < 1e-6 and not b.biting
	if b.kind == "bell" and Rich.has("bell"):
		var hit := _tolls < 0.45
		Rich.draw(self, "bell", "hit" if hit else "idle", int(_tolls / 0.15) if hit else int(_time * 5.0), px(b.pos), false, base, Color(1.0, 0.6, 0.6) if not anim.calm(b.id) else Color.WHITE)
		return
	if (b.has("asleep") or still and b.has("camp")) and Rich.has(b.kind) and _on_screen(b):
		var asleep: bool = b.has("asleep")
		var at := _middle(b, _bug_air(b))
		Rich.draw(self, Rich.look(b.kind, b.look), "idle", int(_time * 1.3 + b.id * 0.7), at, Rich.left(b.aim), base, Color(0.5, 0.48, 0.62) if asleep else Color.WHITE)
		if asleep and b.id % 3 == 0:
			_draw_snore(at - Vector2(0, _bug_dims(b).y * 0.5), b.id)
		return
	super(b, base)


func _quiet(b: Dictionary) -> bool:
	return m.state == "won" or b.has("asleep") or b.hp >= b.max_hp and b.has("post") and b.target == -1


## Two small letters z going up from a sleeper.
func _draw_snore(at: Vector2, id: int) -> void:
	for i in 2:
		var k := fmod(_time * 0.45 + id * 0.37 + i * 0.5, 1.0)
		var p := at + Vector2(4 + 5.0 * k + sin(k * 6.0), -2.0 - 12.0 * k) * T
		var col := Color("cba2f8", minf(1.0, (1.0 - k) * 1.6) * 0.8)
		var n := 2 + i
		for q in n + 1:
			for c: Vector2 in [Vector2(q, 0), Vector2(n - q, q), Vector2(q, n)]:
				Pix.dot(self, p + c * T, 1, col)


func _draw_board() -> void:
	var was := mode
	if mode in OWN_MODES:
		mode = ""
	super()
	mode = was
	draw_set_transform_matrix(fx.base)
	_draw_falling()
	knacks.over()
	for w: Dictionary in _wisps:
		var k: float = w.t / 0.9
		var p: Vector2 = w.p - Vector2(sin(w.t * 9.0 + w.p.x) * 4.0, k * TILE * 1.3)
		Pix.dot(self, p, 2, Color(w.col, 0.9 * (1.0 - k)))
		Pix.dot(self, p - Vector2(0, T), 1, Color("ffffff", 1.0 - k))
	_draw_orders()
	draw_set_transform_matrix(Transform2D.IDENTITY)


## Pods and shells on their way down.
func _draw_falling() -> void:
	for p: Dictionary in m.pods:
		var k := clampf((p.t + lag) / p.time, 0.0, 1.0)
		var at := px(p.pos)
		if p.t > p.time or not atk.view.grow(TILE * 12.0).has_point(at):
			continue
		Pix.oval(self, at, TILE * 0.6 * (1.0 - k * 0.7), TILE * 0.26 * (1.0 - k * 0.7), Color(0, 0, 0, 0.4 * (1.0 - k * 0.5)))
		Pix.ring(self, at, TILE * (0.6 + k * 0.6), Color(AMBER, 0.6), 1, 0.5)
		var up := at - Vector2(0, k * POD_HIGH * TILE)
		for i in 5:
			Pix.dot(self, up - Vector2(randf_range(-3, 3), (12 + i * 7) * T), 4 - i / 2, [Color("fffbd2"), Color("ffdd5c"), Color("ff9d2e"), Color("e8581c"), Color("8d8a8e", 0.7)][i])
		_rich("pod", "idle", 0.0, up, fx.base, "🚀")
	for s: Dictionary in m.shells:
		if s.t > 0.45 or not atk.view.grow(TILE * 9.0).has_point(px(s.pos)):
			continue
		var k: float = (s.t + lag) / 0.45
		var at := px(s.pos)
		Pix.ring(self, at, s.splash * TILE * (0.4 + 0.6 * k), Color(Ui.BAD, 0.5), 1, 0.7)
		var p := at + Vector2(-0.35, -1.0) * k * TILE * 9.0
		Pix.line(self, p + Vector2(-0.35, -1.0) * TILE * 0.9, p, Color("ff9d2e", 0.8), 2)
		Pix.dot(self, p, 4, Color("fffbd2"))


## What a click would do now: where a power lands, what a building would stand on, where troops gather.
func _draw_orders() -> void:
	var p := board_at(_mouse)
	var at := px(p)
	match mode:
		"power":
			var e: Dictionary = m.who.powers[picked_power]
			Pix.disc(self, at, e.radius * TILE, Color(_livery(), 0.14))
			Pix.ring(self, at, e.radius * TILE, Color(_livery(), 0.95), maxi(1, roundi(0.7 / zoom)))
			if e.id == "raise":
				for g: Dictionary in m.graves:
					Pix.dot(self, px(g.pos), 3, Color("7fd6d8", 0.95 if g.pos.distance_to(p) <= e.radius else 0.35))
		"place":
			_draw_site()
	_draw_rally()
	for id: int in sites:
		var w := m.find(id)
		var ring: Dictionary = M.setup(m.who, w.get("kind", "")).get("ring", {})
		if not ring.is_empty() and sites.size() == 1:
			Pix.ring(self, px(w.pos), ring.reach * TILE, AMBER, maxi(1, roundi(0.7 / zoom)))
			_draw_lifted(lifted(M.setup(m.who, w.kind), w.pos))


## The flag where new troops gather, whenever the card is the base's and for a while after it was set.
func _draw_rally() -> void:
	if m.over() or not (m.core.id in sites or led() == [m.core] or _time - _rallied < 3.0):
		return
	var on := m.find(m.core.rally_on)
	var to: Vector2 = stands(on) if on.has("rank") else px(Works.rally_point(m))
	Pix.line(self, px(m.core.pos), to, Color(AMBER, 0.35))
	if Rich.has("icon_flag"):
		Rich.draw(self, "icon_flag", "idle", 0, to - Vector2(-4 * T, 6 * T), false, fx.base)


## With a building in the hand: the free ground there is light on, cell by cell, the rings that would lift it or its own
## with what stands in it, and the building itself.
func _draw_site() -> void:
	var now := hash([m.claims, m.lights().map(func(l: Array) -> Vector2: return l[0].snapped(Vector2(0.5, 0.5)))])
	if now != _plots_of:
		_plots = Works.plots(m)
		_plots_of = now
	for c: Vector2i in _plots:
		var r := Rect2(Vector2(c) * TILE, Vector2(TILE, TILE)).grow(-T)
		if atk.view.intersects(r):
			draw_rect(r, Color(_livery(), 0.13))
	if ghost.is_empty():
		return
	var e: Dictionary = M.setup(m.who, picked_kind)
	var thin := maxi(1, roundi(0.7 / zoom))
	for h: Dictionary in _lifters(e.of):
		Pix.ring(self, px(h.pos), M.setup(m.who, h.kind).ring.reach * TILE, AMBER, thin)
	if e.has("ring"):
		Pix.ring(self, px(ghost.at), e.ring.reach * TILE, AMBER, thin)
		_draw_lifted(ghost.lifts)
	var col: Color = Ui.BAD if not ghost.ok or Works.bar_place(m, picked_kind) != "" else AMBER if ghost.more + ghost.rank > 0.0 else SELECT
	var side: Vector2 = Vector2.ONE * e.wide * TILE
	var box := Rect2(px(ghost.at) - side / 2.0, side)
	Pix.box(self, box, 0, Color(col, 0.25))
	Pix.box_line(self, box, 0, col, thin)
	if ghost.ok:
		_rich(picked_kind, "idle", 0.0, px(ghost.at) - Vector2(0, 2 * T if e.of == "gun" else 0.0), fx.base, "", Color(1, 1, 1, 0.65))
	if D.TURRETS.has(picked_kind):
		Pix.ring(self, px(ghost.at), D.TURRETS[picked_kind].range * TILE, Color(col, 0.5))


## A line round everything a hall lifts.
func _draw_lifted(list: Array) -> void:
	for t: Dictionary in list:
		Pix.box_line(self, Rect2(Vector2(t.cells.position) * TILE, Vector2(t.cells.size) * TILE), 0, AMBER, maxi(1, roundi(0.7 / zoom)))


func _draw_fixed_bars() -> void:
	for t: Dictionary in m.turrets:
		if not t.has("of"):
			if t.hp < t.max_hp:
				_hp_bar(px(t.pos) - Vector2(0, TILE * 0.5 + 2 * T), TILE * 0.75, t.hp / t.max_hp, SELECT)
			continue
		var top := px(t.pos) if t.of != "lantern" else _lantern_at()
		var wide: float = maxf(0.75, t.get("wide", 0.4) * 1.7) * TILE
		var high: float = float(Rich._info[Rich.art(t.kind)].get("n", 16)) * 0.5 if Rich.has(t.kind) else 10.0
		top -= Vector2(0, (high + {"core": 15.0, "hall": 11.0, "house": 9.0, "node": 6.0, "lantern": 21.0}.get(t.of, 2.0)) * T)
		if t.built < 1.0:
			_hp_bar(top, wide, t.built, FIRE)
		elif t.hp < t.max_hp or t.id in sites or t.of == "lantern":
			var k: float = t.hp / t.max_hp
			_hp_bar(top, wide, k, SELECT if k > 0.5 else AMBER if k > 0.25 else Ui.BAD)


## The rings of what only a mission has: buildings as wide as they stand, the Lantern where it has rolled to, and
## beacons, which are nobody's and so never red.
func _draw_ring(id: int, col: Color) -> void:
	if id == watched and not m.find(id).has("slow"):
		col = SELECT
	if id <= CRYSTAL - 10:
		Pix.ring(self, px(m.beacons[CRYSTAL - 10 - id].pos) + Vector2(0, 6 * T), 14 * T, col, 1, 0.5)
		return
	var t := m.find(id)
	if not t.has("of"):
		super(id, col)
		return
	if t.has("cells"):
		Pix.box_line(self, Rect2(Vector2(t.cells.position) * TILE, Vector2(t.cells.size) * TILE).grow(T), 0, col, 1)
		return
	var wide: float = t.get("wide", 0.5)
	Pix.ring(self, _lantern_at() + Vector2(0, wide * TILE * 0.35), (wide + 0.35) * TILE, col, 1, 0.55)


# --- the HUD ---

func _draw_ui() -> void:
	_hits.clear()
	hud.draw()
	if not _box.is_empty() and _box.from.distance_to(_box.to) > 8.0:
		var r := Rect2(_box.from, Vector2.ZERO).expand(_box.to)
		ui.draw_rect(r, Color(SELECT, 0.1))
		Ui.frame(ui, r, SELECT)
	if sim.over() and _ending >= ENDS:
		hud.draw_end()
	elif menu:
		_draw_menu()
