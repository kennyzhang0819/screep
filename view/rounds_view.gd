extends "res://view/mission_view.gd"
## A run of rounds on screen (docs/rounds.md): the build phase, where houses are dragged from the shop to
## the plots on our side of the land and their units stand on them, and the
## fight, which is a match nobody commands. Units can be selected in both, to read about them. `run` holds the run; whatever changes the town puts it up anew.
## A house is bought by letting go of it over a plot, or with a Shift, Ctrl or Cmd click, which puts it on the frontmost free one.
## Keys: 1 to 9 select a slot of the shop, R rerolls, Enter is Ready and Next, Space or P pauses a fight.

signal again # another run of the same mode

const R := preload("res://sim/rounds_defs.gd")
const Rounds := preload("res://sim/rounds.gd")
const Bot := preload("res://sim/rounds_bot.gd")
const Offer := preload("res://view/offer.gd")
const Clash := preload("res://sim/clash.gd")
const Native := preload("res://native/native.gd")
const Towns := preload("res://view/towns.gd")
const Best := preload("res://view/best.gd")
const Arena := preload("res://view/arena.gd")
const RoundsHud := preload("res://view/rounds_hud.gd")
const Swap := preload("res://view/swap.gd")

const NOBODY := {"who": "marshal", "houses": [], "hero": false}
const TIERS := {1: Color("a39b90"), 2: Color("6fb85a"), 3: Color("5b9bf0"), 4: Color("b678f0"), 5: Color("f08a3c")} # the colour of a house, by its tier
const GLIDE := 0.45 # seconds the camera takes from the town to the whole land, before that
const READY := 0.45 # seconds it says Ready before a fight; nobody moves until then
const OPENED := 0.95 # and until FIGHT! is gone
const LOOKED := 10 # frames between two looks at a unit's statuses
const MOST := 5 # icons over one head
const STATUS := 18.0 # board units an icon over a unit is wide
const LOOK := 1.6 # seconds whoever is left is seen before the result
const WHY := {"copper": "Not enough copper", "taken": "Plot taken", "full": "Board full"}
const SCENTED := "Attacks faster as your units die."
const SCENT := "+{rate%} attack speed for every 10% of your units that are gone. Max +{most%}."
const GROWING := "Grows for good each round you keep it."
const GROWS := "+%d%% health and damage for each round you keep it."
const EATING := "Eats units you drop on it: grows for good."
const EATS := "Drop a unit from the shop on it: it eats that unit and gains +%d%% health and damage for good."
const TRAINING := "When placed, units beside it gain %s for good."
const TRAINS := "When placed, units next to it gain %s for good."
const LEARNING := "Gains twice as much when trained."
const LEARNS := "Gains %d times as much when trained."
const FURTHER := "Can gain more than others." # who has a limit of his own, past everybody else's
const ASIDE := 70.0 # HUD units the land and what is on it move aside for the pause menu
const COMES := 0.5 # seconds the camera takes for the last bit of its way to the town
const POP := 0.2 # seconds a box that was just filled is bigger
const RISE := 0.45 # seconds the label of a house that reached a level is lit, and hops
const LABEL := Vector2(3, 11) # its padding at both ends and its height, in pixels of its letters
const BOX := Vector2(6, 7) # a box on it, its outline shared with the next one's
const DRAGGED := 8.0 # HUD units a press has to go to be no click

var picked := "marshal" # the commander of the run
var pack := "" # and the pack he plays, nothing for the one of his entry
var mode_of_run := "freeplay" # or "start"
var run_seed := 1
var run: Rounds
var opening := OPENED # seconds since it says Ready; below 0 the camera is on its way
var _way := [] # the camera's: [zoom, pan] from and to
var _told := {} # unit id -> [the frame they were looked up at, the icons of its statuses]
var phase := "build" # build, fight, result or end
var foe := {} # the town that is fought
var outcome := 0
var arena := "grove" # the look of the land
var looked := {} # what was clicked while building, when it is no unit: {kind, level, of: what the slot held} in the shop or {plot}
var samples := {} # "kind level" -> a side with only that house, for units that are not there yet
var carry := {} # {slot} or {plot}, `from` and `double`: a house in the hand
var _rose := {} # plot -> [when something was last merged into the house there, whether that made a level]
var _phased := ["", 0.0] # the phase, and when it began
var _from := [] # where the camera is seen to come from: [zoom, pan, when]. What is clicked goes by where it comes to rest
var _hops := {} # plot -> [when the units there were last nudged, how hard]
var _drops := {} # plot -> [how far from it they were when they were let go, when]
var _over_plot := -1
var _hand := Vector2.ZERO # how far the first unit of the house in the hand is from its plot
var _keyed := Vector2.INF # where the pointer was when a key selected a slot: until it moves, what it is on is not looked at


func _init() -> void:
	hud = RoundsHud.new()
	commander = "rounds"
	against = "rounds"


func _ready() -> void:
	run = Rounds.new()
	run.start(picked, run_seed, pack)
	again_says = "New run" if mode_of_run == "start" else "Restart"
	super()
	_arrive()
	settings.keys = [["Select", "1-9"], ["Buy and place", "Shift+click"], ["Freeze", "Right click"], ["Reroll", "R"], ["Ready", "Enter"], ["Pause", "Space"]]


func _new_sim(game_seed: int) -> Squad:
	var clash: Clash
	if phase == "build":
		clash = Clash.new()
		clash.open(run.town(), NOBODY, game_seed)
	else:
		clash = Native.clash(run.town(), foe, game_seed)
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
	_told.clear()
	# What these keep of a body goes by its id, which is somebody else's now.
	kits.clear()
	anim.clear()
	_core_hp = m.core.hp
	_tell_of_run()


func _tell_of_run() -> void:
	var carried: bool = run.events.any(func(e: Dictionary) -> bool: return e.type in ["place", "part", "merge"]) # what follows comes of a unit just placed
	for e: Dictionary in run.events:
		if e.type == "grow":
			_hops[e.plot] = [Motion.now + (0.05 if carried else 0.25 + 0.05 * _hops.size()), 6.0]
			continue
		if e.type == "eat":
			_hops[e.plot] = [Motion.now, 11.0]
			fx.ring(_plot(e.plot), Ui.UP, 6.0, TILE * 1.8, 0.4, 4.0)
			continue
		var at := _plot(e.plot)
		if e.type != "place":
			_rose[e.plot] = [_time, e.type == "merge"]
		for g: Dictionary in e.get("gifts", []):
			hud.fly(g, e.plot, 0.12 * e.gifts.find(g))
		for i in maxi(1, e.level - 1) if e.type == "merge" else 1:
			fx.ring(at, _livery() if e.type == "place" else AMBER, 6.0, TILE * (2.4 + i if e.type == "merge" else 1.6), 0.45 + 0.15 * i, 4.0)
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
	_told.clear()
	super(game_seed if game_seed != 0 else 1)
	_rose.clear()
	if phase == "build":
		_tell_of_run()
	_look()


## The camera on our plots while we build, and on where the armies are for the fight: the strips at the land's rims are only for those who
## walk round, so they may lie under the clock, and nobody is drawn smaller for them.
func _look() -> void:
	var view := _open_view()
	var town := Vector2(R.COLS, R.ROWS) * R.PLOT
	var shown := town + Vector2(6.0, 3.6) if phase == "build" else Vector2(m.size.x - 4.0, town.y + 6.0) # tiles, at least
	var fit := minf(view.size.x / (shown.x * TILE), view.size.y / (shown.y * TILE))
	zoom = fit
	for l: float in _levels:
		if l <= fit and l > fit * 0.8:
			zoom = l
	_zoom_to = zoom
	look_at_tile(Vector2(R.EDGE + town.x / 2.0 if phase == "build" else m.size.x / 2.0, m.size.y / 2.0))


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


## One can point at everybody, those that hide as well: they are drawn half transparent on both sides.
func foes() -> Array:
	return m.shades.values()


func body_of(id: int) -> Dictionary:
	var x := m.find(id)
	return x if not x.is_empty() else m.shades.get(id, {})


func _fades(u: Dictionary) -> bool:
	return sim.hidden(u)


func _all_told() -> bool:
	return true


func _tells() -> bool:
	return true


## Small icons in a row over a unit's head, with its middle at the bottom at `foot`. They are looked up now and then,
## not in every frame, and are STATUS wide, in whole screen pixels.
func _draw_statuses(u: Dictionary, foot: Vector2) -> void:
	if not Settings.on("statuses") or u.hp <= 0.0:
		return
	var now := Engine.get_process_frames()
	var got: Array = _told.get(u.id, [])
	if got.is_empty() or now - got[0] >= LOOKED:
		got = [now - (u.id % LOOKED if got.is_empty() else 0), card.statuses(u).filter(func(c: Dictionary) -> bool: return c.name != "Blood Scent" and not (c.name == "Guarded" and kits.lifted(u))).map(func(c: Dictionary) -> String: return "status_" + card.icon_of(c))]
		_told[u.id] = got
	var names: Array = got[1]
	if names.is_empty():
		return
	var s := zoom * _stretch()
	var size := maxi(5, roundi(s * STATUS))
	var wide := size / s
	var step := (size + maxi(1, size / 12)) / s
	var many := mini(names.size(), MOST)
	var at := Pix.snap(foot - Vector2((many * step - (step - wide)) / 2.0, wide))
	var tint := Color(1, 1, 1, _bar_seen)
	for i in many:
		draw_texture_rect(Sprites.sized(names[i], size), Rect2(at + Vector2(i * step, 0), Vector2(wide, wide)), false, tint)


func _carries() -> bool:
	return false


## The speed of the fight is not that of the town.
func _rate() -> float:
	return speed if phase == "fight" else 1.0


func _still() -> bool:
	return super() or phase == "result" or phase == "end" or phase == "fight" and opening < READY


func _process(delta: float) -> void:
	if phase == "fight" and opening < OPENED and not super._still():
		if opening < READY:
			_animate(delta)
		opening += minf(delta, 0.034) # the frame that makes the armies is a long one
	super(delta)
	if not paused: # while it is, the camera is the player's
		_glide()
	if phase == "fight" and _ending >= LOOK:
		outcome = duel.result
		run.settle(outcome, foe)
		phase = "result"
	if phase != _phased[0]:
		_phased = [phase, Motion.now]
	_nudge()
	get_viewport().canvas_transform = _seen()


func _exit_tree() -> void:
	super()
	get_viewport().canvas_transform = Transform2D.IDENTITY


## Seconds since the phase began.
func since_phase() -> float:
	return Motion.now - _phased[1] if _phased[0] == phase else 0.0


## How the land is seen besides where the camera is: aside while the pause menu is in, coming up as a round does, with a jolt as the fight begins. Only to look at: no click goes by it.
func _seen() -> Transform2D:
	var out := Transform2D(0.0, Vector2(-roundf(_aside()), 0))
	if not Motion.full():
		return out
	var t := opening - READY
	if phase == "fight" and t >= 0.0 and t < 0.3:
		out = out * _zoomed(1.0 + 0.035 * pow(1.0 - t / 0.3, 2.0), screen.get_center())
	if not _from.is_empty():
		var k := Motion.out(Motion.now - _from[2], COMES)
		if k >= 1.0:
			_from = []
		else:
			var size: float = lerpf(_from[0], zoom, k) / zoom
			out = out * Transform2D(0.0, Vector2.ONE * size, 0.0, (_from[1] as Vector2).lerp(pan, k) - position * size)
	return out


static func _zoomed(size: float, at: Vector2) -> Transform2D:
	return Transform2D(0.0, Vector2.ONE * size, 0.0, at - at * size)


func _aside() -> float:
	return ASIDE * maxf(_menu_in(), 1.6 * settings.shown()) * Motion.amount()


## Units hop as the pointer comes over their plot.
func _nudge() -> void:
	var over := plot_under(_mouse) if phase == "build" and not menu and _pointed else -1
	if over != _over_plot:
		_over_plot = over
		if run.houses.has(over) and not dragging():
			_hops[over] = [Motion.now, 5.0]


## How high a unit is in such a hop, in board units: one of a house after another.
func _hopping(u: Dictionary) -> float:
	var hop: Array = _hops.get(u.get("plot", -1), [])
	return hop[1] * T * Motion.hop(Motion.now - hop[0] - 0.025 * (u.id % 5)) if not hop.is_empty() else 0.0


## Units let go over plot `i`, `off` board units from it, swing home from there.
func _drop(i: int, off: Vector2, hop := 0.0) -> void:
	_drops[i] = [off * Motion.amount(), Motion.now]
	if hop > 0.0:
		_hops[i] = [Motion.now + 0.06, hop]


func _end(delta: float) -> void:
	_ending += delta


## What a house adds to what is known of a unit: its level and how far it is merged.
func unit_tags(u: Dictionary) -> Array:
	var out := super(u).filter(func(t: String) -> bool: return not t in ["Splash", "Hero"]) # under its squares, and nobody is one here
	var kind := D.stats(u.kind)
	for i in out.size():
		if out[i] in ["Unarmed", "Transport", "Builder"]: # nobody carries or builds here
			out[i] = "Healer" if kind.role == "heal" else "Ranged" if ["drones", "crew"].any(func(t: String) -> bool: return kind.get("passive", {}).has(t)) else "Support"
	if u.has("plot"):
		var h: Dictionary = run.houses.get(u.plot, {}) if phase == "build" and sim == duel.sides[0] else {}
		if u.rank > 1 or not h.is_empty():
			out.append("Lv. %d" % u.rank)
		if not h.is_empty() and h.level < R.LEVELS:
			out.append("%d/%d to Lv. %d" % [marks(h), R.merge(run.who), h.level + 1])
	return out


## What the label of a house says: its level, how many boxes are full, and how many there are, none on the last level.
func label_of(level: int, parts: int) -> Array:
	return ["Lv. %d" % level, marks({"level": level, "parts": parts}), R.merge(run.who)] if level < R.LEVELS else ["Lv. %d" % level, 0, 0]


## How many of the boxes for the next level of a house are full.
func marks(h: Dictionary) -> int:
	return h.parts - int(h.level > 1)


## The colour a unit's name has on its card: its tier's, lightened to be read.
func name_color(kind: String) -> Color:
	return TIERS[R.tier_of(sim.who, kind)].lightened(0.25) if R.HOUSES.has(kind) else Ui.TEXT


## What a kind is for, in a few words and no numbers: those are under the squares of the card.
func says(kind: String) -> String:
	if not R.HOUSES.has(kind):
		return Words.brief(kind)
	var mine: Dictionary = R.entry(sim.who, R.house_of(kind)).duplicate()
	if R.house_of(kind) != kind:
		mine.erase("says")
	var more: Array = [mine.get("says", R.HOUSES[kind].says)]
	if mine.has("feeds"):
		more.append(EATING)
	elif mine.has("grows"):
		more.append(GROWING)
	elif mine.has("trains"):
		more.append(TRAINING % " and ".join(["health"] if mine.trains.size() == 1 and mine.trains.has("hp") else ["damage"] if mine.trains.size() == 1 else ["health", "damage"]))
	elif mine.has("learns"):
		more.append(LEARNING)
	if R.most_gain(R.house_of(kind)) > R.FULL and not mine.is_empty():
		more.append(FURTHER)
	if mine.get("scent", false) and not mine.has("feeds"): # else its square tells
		more.append(SCENTED)
	return Words.says(kind, " ".join(more))


## What his pack has of its own on the card of whoever has it, in the shop too.
func more_squares(u: Dictionary) -> Array:
	var kind := R.house_of(u.kind)
	var mine: Dictionary = R.entry(sim.who, kind)
	var most := " Max +%d%%." % R.most_gain(kind)
	var out: Array = []
	if mine.has("grows"):
		var turns: Dictionary = mine.get("turns", {})
		out.append({"icon": "icon_grows", "name": "Grows", "tip": GROWS % int(mine.grows) + most + (" Becomes a %s at +%d%%." % [D.UNITS[turns.into].name, turns.at] if not turns.is_empty() else "")})
	if mine.has("feeds"):
		out.append({"icon": "icon_feeds", "name": "Eats", "tip": EATS % int(mine.feeds) + most})
	if mine.has("trains"):
		var gives: Array = []
		for key: String in ["hp", "dmg"]:
			if mine.trains.has(key):
				gives.append("+%d%% %s" % [int(mine.trains[key]), "health" if key == "hp" else "damage"])
		out.append({"icon": "icon_trains", "name": "Trains", "tip": TRAINS % " and ".join(gives) + " A unit gains +%d%% at most." % R.FULL})
	if mine.has("learns"):
		out.append({"icon": "icon_trains", "name": "Learns", "tip": LEARNS % int(mine.learns) + most})
	if sim.keen(u):
		out.append({"icon": "icon_scent", "name": R.PACKS[sim.who.pack].trait, "tip": Words.fill(SCENT, R.PACKS[sim.who.pack].scent)})
	return out


func scented(u: Dictionary) -> float:
	return sim.scented() if sim.keen(u) else 0.0


## How many of them the house sends, those of another level not among them.
func many(u: Dictionary) -> int:
	return 0 if phase != "build" or not u.has("plot") else m.units.filter(func(x: Dictionary) -> bool: return x.get("plot", -1) == u.plot and x.rank == u.rank).size()


## The commander's rule, the pack's, and the rounds a house was kept.
func givers(u: Dictionary, keys: Array) -> Array:
	var out: Array = []
	if "dmg" in keys and u.get("honed", 0) > 0 or "hp" in keys and u.get("grown", 0) > 0:
		out.append("Growth")
	if "rate" in keys and scented(u) > 0.0:
		out.append(R.PACKS[sim.who.pack].trait)
	var at := int(u.get("plot", -1))
	if at >= 0 and (sim.who.has("line") and "dmg" in keys and sim.lines_at(at) > 0 or sim.who.has("digs") and ("dmg" in keys or "hp" in keys) and at < R.ROWS):
		out.append(sim.who.trait)
	return out


func _alarm(_at: Vector2) -> void:
	pass


## In the admin panel: who plays the fights, the library or the scripts, and why the scripts. A click has them play the next one.
func _draw_admin(at: Vector2) -> void:
	super(at)
	var why := Native.why_so(duel) if phase != "build" else Native.why_not()
	if phase == "build" and why == "" and Native.by_scripts:
		why = Native.ASKED
	var said := why
	if phase != "build" and Native.why_not() == "" and Native.by_scripts != (why == Native.ASKED):
		said = "The next one by %s." % ("the scripts" if Native.by_scripts else "the library")
	var lines := Ui.lines_of(said, 200) if said != "" else []
	var r := Rect2(at + Vector2(0, 86), Vector2(232, 40 + lines.size() * 18 + (6 if lines else 0)))
	Ui.panel(ui, r)
	_hits.append([r, "fights"])
	Ui.text(ui, r.position + Vector2(16, 20), "Fights", Ui.BODY, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	Ui.text(ui, r.position + Vector2(216, 20), "Rust" if why == "" else "Scripts", Ui.BODY, Ui.GOOD if why == "" else Ui.TEXT, HORIZONTAL_ALIGNMENT_RIGHT)
	for i in lines.size():
		Ui.prose(ui, r.position + Vector2(16, 44 + i * 18), lines[i], Ui.MUTED)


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
			if phase != "build":
				return true
			ok = run.reroll()
			if not ok:
				hud.refuse("Not enough copper")
		"r_ready":
			_go()
			return true
		"r_on":
			if phase == "end" and run.go_on():
				phase = "build"
				restart()
			return true
		"r_next":
			_next()
			return true
		"fights":
			Native.by_scripts = not Native.by_scripts
			return true
		"restart":
			again.emit()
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
		hud.refuse("Place a unit first")
		return
	var ours := run.ready()
	foe = run.pick_foe(Towns.all())
	if foe.is_empty():
		foe = Bot.town_of(run.round, run.run + run.round)
		foe.merge({"wins": run.wins, "losses": run.losses}, true)
	Towns.keep(ours.merged({"mode": mode_of_run}))
	if mode_of_run == "start" and run.round == 1:
		Offer.renew()
	phase = "fight"
	opening = -GLIDE
	var from := [zoom, pan]
	restart(hash([ours.id, foe.id]) % 1000000 + 1)
	_way = [from, [zoom, pan]]
	_glide()


## How much of the town's own look is left while the camera leaves it, 1 to 0.
func leaving() -> float:
	return 1.0 if phase == "build" else 1.0 - smoothstep(0.0, 1.0, 1.0 + opening / GLIDE) if phase == "fight" and opening < 0.0 else 0.0


## Puts the camera where it is on its way. Zoom and pan go together, so all there is moves on a straight line.
func _glide() -> void:
	if _way.is_empty():
		return
	var k := 1.0 - leaving()
	zoom = lerpf(_way[0][0], _way[1][0], k)
	pan = (_way[0][1] as Vector2).lerp(_way[1][1], k)
	_zoom_to = zoom
	_clamp() # which moves the board there
	if k >= 1.0:
		_way = []


## Whether the run is won and can go on for as long as it lasts.
func may_go_on() -> bool:
	return run.won() and not run.endless and run.losses < R.LIVES


func _next() -> void:
	if phase == "end":
		leave.emit()
	elif phase == "result":
		phase = "end" if run.over() else "build"
		if phase == "end":
			Best.note(Best.pair(run.who), run.wins)
		if phase == "build":
			_leave_picture()
			restart()
			_arrive()


## The camera comes the last bit of the way as the town comes up.
func _arrive() -> void:
	var c := _open_view().get_center()
	_from = [zoom * 1.12, c + (pan - c) * 1.12, Motion.now]


## What was on the screen slides off as a screen does, for the land is another one in the next round.
func _leave_picture(seen := get_viewport().get_texture().get_image()) -> void:
	if seen == null or seen.is_empty(): # nothing is drawn in a headless run
		return
	var pic := TextureRect.new()
	pic.texture = ImageTexture.create_from_image(seen)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.position = screen.position
	pic.size = screen.size
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.get_parent().add_child(pic) # beside the HUD: this node is moved and scaled by the camera
	var swap := Swap.new(pic, 1.0)
	add_child(swap)
	swap.take()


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
	elif k.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		act("r_ready" if phase == "build" else "r_next" if phase != "end" else "r_on" if may_go_on() else "restart")
	elif k.keycode in [KEY_SPACE, KEY_P]:
		if phase == "fight":
			_pause()
	elif phase == "build":
		if k.keycode == KEY_R:
			act("r_reroll")
		for first: int in [KEY_1, KEY_KP_1]:
			if k.keycode >= first and k.keycode < first + 9:
				_key_slot(k.keycode - first)


func _pause() -> void:
	paused = not paused
	if not paused and not _way.is_empty():
		# The camera was on its way: from where the player has taken it, that goes on without a jump.
		var k := 1.0 - leaving()
		_way[0] = [(zoom - _way[1][0] * k) / (1.0 - k), (pan - _way[1][1] * k) / (1.0 - k)]


## Selects slot `i` of the shop as a click does, or puts it away if it is selected.
func _key_slot(i: int) -> void:
	if run.slot(i).is_empty():
		return
	_keyed = _mouse
	if marked(i):
		looked = {}
	else:
		_look_at_slot(i)


## Whether slot `i` of the shop is the one selected.
func marked(i: int) -> bool:
	return is_same(looked.get("of"), run.slot(i))


## Buys what is in slot `i` for the free plot nearest the front, the top one first. It never merges.
func _buy_in_front(i: int) -> void:
	if i < 0 or run.slot(i).is_empty():
		return
	var to := -1
	for p: int in run.free_plots():
		if to < 0 or R.plot_at(p)[0] > R.plot_at(to)[0]:
			to = p
	if run.buy(i, to):
		_drop(to, Vector2(0, -1.6 * TILE), 6.0)
		rebuild()
	else:
		hud.refuse(WHY["copper" if run.bar_buy(i, to) == "copper" else "full"])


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
	elif hit.begins_with("slot:") and (shift or ctrl):
		_buy_in_front(int(hit.get_slice(":", 1)))
	elif hit.begins_with("slot:"):
		carry = {"slot": int(hit.get_slice(":", 1)), "from": at, "double": double}
	elif run.houses.has(plot_under(at)):
		carry = {"plot": plot_under(at), "from": at, "double": double}
	else:
		super(at, shift, double, ctrl)


func _left_up(at: Vector2, shift: bool, ctrl := false) -> void:
	var had := carry
	var box := _box
	carry = {}
	var far: bool = not had.is_empty() and had.from.distance_to(at) > DRAGGED
	if had.has("plot") and not far:
		_box = {"from": at, "to": at, "shift": shift, "double": had.double} # it was a click, on a unit or beside one
	super(at, shift, ctrl)
	if phase == "fight" and not box.is_empty() and _chosen().is_empty() and watched == NOTHING:
		watched = _boxed_foe(Rect2(board_at(box.from), Vector2.ZERO).expand(board_at(at)))
	if had.is_empty() or phase != "build":
		return
	var to := plot_under(at)
	if not far and (had.has("slot") or _chosen().is_empty()):
		look_at_house(at)
	if had.has("slot"):
		if to >= 0:
			var why := run.bar_buy(had.slot, to)
			if why == "taken" and run.free_plots().is_empty():
				why = "full"
			if run.buy(had.slot, to):
				_drop(to, Vector2(0, -0.9 * TILE), 9.0)
				rebuild()
			else:
				hud.refuse(WHY.get(why, ""))
	elif far:
		if hud.shop_rect().has_point(at):
			if run.sell(had.plot):
				rebuild()
		else:
			var h: Dictionary = run.houses[had.plot]
			var merged := run.merges(h.kind, h.level, to, had.plot)
			var hand := _hand
			if not run.move(had.plot, to):
				_drop(had.plot, hand)
			else:
				var moved := {}
				if not run.houses.has(had.plot):
					moved = {had.plot: to}
				elif not merged:
					moved = {had.plot: to, to: had.plot}
					_drop(had.plot, _plot(to) - _plot(had.plot))
				if to >= 0:
					_drop(to, _plot(had.plot) + hand - _plot(to) if not merged else Vector2.ZERO, 9.0 if merged else 4.0)
				rebuild(moved)


## A box with nobody of ours takes one of theirs, the nearest to its middle.
func _boxed_foe(r: Rect2) -> int:
	var best := NOTHING
	var bd := INF
	for b: Dictionary in foes():
		var p := _middle(b, _bug_air(b)) / TILE
		var d := p.distance_to(r.get_center())
		if d < bd and _takes(b) and r.has_point(p):
			bd = d
			best = b.id
	return best


func _unhandled_input(event: InputEvent) -> void:
	super(event)
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed and phase == "build" and not menu and carry.is_empty():
		if event.ctrl_pressed: # macOS turns a Ctrl+click into a right click
			_buy_in_front(hud.slot_under(_mouse))
		else:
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


## The house on plot `i`, as it is once what is in the hand is let go there, if that merges with it: its level and parts.
func would_be(i: int) -> Array:
	var h: Dictionary = run.houses[i]
	var hand := in_hand()
	if hand.is_empty() or i != plot_under(_mouse) or not fits(i) or not run.merges(hand.kind, hand.level, i, carry.get("plot", -1)):
		return [h.level, h.parts]
	return R.stage(run.who, mini(R.most(run.who), R.copies(run.who, h.level, h.parts) + R.copies(run.who, hand.level, hand.get("parts", 1))))


## The plots of those who gain for good by what is in the hand from the shop: who eats it, and whom it trains if it is let go where the pointer is.
func gainers() -> Array:
	if not carry.has("slot") or not dragging():
		return []
	var kind: String = run.slot(carry.slot).get("kind", "")
	var over := plot_under(_mouse)
	return run.houses.keys().filter(func(i: int) -> bool: return run.eats(i, kind)) + (run.trained(kind, over) if over >= 0 and fits(over) and not run.eats(over, kind) else [])


## Whether the house in the hand may be let go over plot `i`.
func fits(i: int) -> bool:
	if i < 0:
		return false
	return not carry.has("slot") or run.bar_buy(carry.slot, i) == ""


# --- the board ---

func _draw_foundation() -> void:
	super()
	if leaving() > 0.0:
		_draw_plots()


## The plots, laid on our side of the land: those with a house in the colour of its tier.
func _draw_plots() -> void:
	var here := leaving()
	var over := plot_under(_mouse) if phase == "build" else -1
	for i in R.plots(run.who):
		var r := _plot_box(i)
		var h: Dictionary = run.houses.get(i, {})
		var col: Color = Ui.TEXT if h.is_empty() else TIERS[R.tier_of(run.who, h.kind)]
		draw_rect(r, Color(0, 0, 0, 0.2 * here) if h.is_empty() else Color(col, 0.13 * here))
		Pix.box_line(self, r, 0, Color(col, (0.22 if h.is_empty() else 0.6) * here), 1)
	var hand := in_hand()
	var gains := gainers()
	for i: int in run.houses:
		var merged: bool = not hand.is_empty() and run.merges(hand.kind, hand.level, i, carry.get("plot", -1))
		if merged or i in gains:
			var out := roundf(1.0 + sin(Motion.now * 9.0)) * Motion.amount()
			for k in 2:
				Pix.box_line(self, _plot_box(i).grow((k + out) * T), 0, AMBER if merged else Ui.UP, 1)
	if run.houses.has(over) or over >= 0 and dragging():
		Pix.box_line(self, _plot_box(over), 0, Ui.TEXT if not dragging() else SELECT if fits(over) else Ui.BAD, 1)


func _plot(i: int) -> Vector2:
	return px(m.spot(R.plot_at(i)))


func _draw_board() -> void:
	super()
	if leaving() > 0.0:
		# Whoever is over there is not known yet; the land goes on, though, so it is never quite dark.
		for i in 5:
			draw_rect(Rect2((m.size.x / 2.0 + i) * TILE, -land.REACH, land.REACH, land.REACH * 2.0), Color(land.void_col, 0.35 * leaving()))


func _plot_box(i: int) -> Rect2:
	return Rect2(_plot(i) - Vector2.ONE * (R.PLOT / 2.0 * TILE - 2 * T), Vector2.ONE * (R.PLOT * TILE - 4 * T))


## A house from the shop in the hand: whom it sends, in the colour of its tier, and how good it is.
func _draw_portrait(kind: String, level: int, r: Rect2) -> void:
	# It grows out of the shop and trails the pointer.
	var at := r.get_center()
	at = Vector2(Motion.to("carried x", at.x, [40.0, 0.6]), Motion.to("carried y", at.y, [40.0, 0.6]))
	r = Rect2(at - r.size / 2.0, r.size).grow(r.size.x * 0.5 * (Motion.grow(0.55, Motion.lasting("carried"), 0.36) - 1.0))
	var col: Color = TIERS[R.tier_of(run.who, kind)]
	Pix.box(self, r, 1, Ui.INK)
	Pix.box(self, r.grow(-T), 1, col.darkened(0.25) if level == 1 else AMBER.darkened(0.1))
	Pix.box(self, r.grow(-2 * T), 1, col.darkened(0.62))
	hud.face(self, kind, r.grow(-3 * T))


## The dots over units are for the fight: here the labels tell.
func _dotted() -> bool:
	return phase != "build"


## The labels of all houses, over the units. That of the one in the hand goes with it, unless what comes of the two is on the other's.
func _draw_labels(base: Transform2D) -> void:
	var held: int = carry.get("plot", -1) if dragging() else -1
	for i: int in run.houses:
		if i != held:
			_draw_label(base, i, _plot(i))
	if run.houses.has(held):
		var over := plot_under(_mouse)
		var h: Dictionary = run.houses[held]
		if not run.merges(h.kind, h.level, over, held):
			_draw_label(base, held, _plot(over) if fits(over) else _plot(held) + (board_at(_mouse) - board_at(carry.from)) * TILE)


## The label of the house on plot `i`, on the lower edge of the plot around `at`: its level, and a box for every copy the next one
## takes, full for those that are in it. With another in the hand over it, it is as it would be: a new box blinks, a new level
## lights all of it.
func _draw_label(base: Transform2D, i: int, at: Vector2) -> void:
	var h: Dictionary = run.houses[i]
	var then := would_be(i)
	var says := label_of(then[0], then[1])
	var had: int = says[1] if then[0] > h.level else marks(h)
	var last: Array = _rose.get(i, [-INF, false])
	var since: float = _time - last[0]
	var rises: bool = last[1] and since < RISE
	var lit: bool = _blinks_on() if then[0] > h.level else rises
	# All of it is in whole screen pixels, `n` to one of its letters: as many as leave the labels side by side.
	var word := Ui.text_w("Lv. %d" % R.LEVELS, 1.0 / Ui.N) * Ui.N / Ui.P
	var wide := roundf(word) + LABEL.x * 3.0 + R.merge(run.who) * (BOX.x - 1.0) + 1.0
	var n := maxi(1, floori(R.PLOT * TILE * zoom * Ui.N / Ui.P / wide))
	var p := n * Ui.P / Ui.N
	var foot := at + Vector2(0, (R.PLOT / 2.0 * TILE - 2 * T))
	draw_set_transform_matrix(base * Transform2D(0.0, Vector2.ONE / zoom, 0.0, Pix.snap(foot)))
	var r := Rect2(-Vector2(floorf(wide / 2.0), floorf(LABEL.y / 2.0)) * p, Vector2(wide, LABEL.y) * p)
	if rises:
		r.position.y -= roundf(4.0 * sin(PI * since / RISE)) * p
	var top: bool = then[0] >= R.LEVELS
	_label_part(r.grow(p if rises else 0.0), p, AMBER if lit else Ui.BG, Ui.INK if lit or not top else AMBER.darkened(0.25))
	var mid := r.position + Vector2(LABEL.x, LABEL.y / 2.0) * p
	var col: Color = Ui.INK if lit else RoundsHud.DAY if top else Ui.TEXT
	if top:
		Ui.text(self, r.get_center(), says[0], n / float(Ui.N), col)
	else:
		Ui.text(self, mid, says[0], n / float(Ui.N), col, HORIZONTAL_ALIGNMENT_LEFT)
	for k: int in says[2]:
		var b := Rect2(r.end - Vector2(LABEL.x + 1.0 + (says[2] - k) * (BOX.x - 1.0), (LABEL.y + BOX.y) / 2.0) * p, BOX * p)
		var pops: bool = since < POP and k == says[1] - 1
		_label_part(b.grow(p if pops else 0.0), p, Ui.PLATE if k >= says[1] else RoundsHud.DAY if k < had else _fresh(), Ui.INK)
	draw_set_transform_matrix(base)


## A box of the label: an outline as thick as its letters' strokes, and a fill.
func _label_part(r: Rect2, p: float, fill: Color, edge: Color) -> void:
	draw_rect(r, edge)
	draw_rect(r.grow(-p), fill)


func _blinks_on() -> bool:
	return fmod(_time, 0.5) < 0.3


func _fresh() -> Color:
	return Ui.TEXT if _blinks_on() else Ui.PLATE


# --- what the box is about ---

## The box is about the house at this point of the HUD, in the shop or on a plot, in place of the selection.
func look_at_house(at: Vector2) -> void:
	var slot: int = hud.slot_under(at)
	var plot := plot_under(at)
	if slot >= 0 and not run.slot(slot).is_empty():
		_look_at_slot(slot)
	elif run.houses.has(plot):
		_take([])
		looked = {"plot": plot}


func _look_at_slot(i: int) -> void:
	_take([])
	looked = {"kind": run.slot(i).kind, "level": 1, "of": run.slot(i)}


func _choose(ids: Array) -> void:
	looked = {}
	super(ids)


## The side and the unit of it to tell about: what the pointer is on in the shop, else what `looked` means. Empty for none.
func looked_at() -> Array:
	var slot: int = hud.slot_under(_mouse) if phase == "build" and not dragging() and _mouse != _keyed else -1
	if slot >= 0 and not run.slot(slot).is_empty():
		return _sample(run.slot(slot).kind, 1)
	if looked.has("kind"):
		return _sample(looked.kind, looked.level)
	for u: Dictionary in m.units:
		if u.has("plot") and u.plot == looked.get("plot", -1):
			return [m, u]
	return []


## A unit of a kind and level that is not on the land, and the side it is on.
func _sample(kind: String, level: int) -> Array:
	var key := "%s %d" % [kind, level]
	if not samples.has(key):
		var t := run.town()
		t.houses = [{"plot": 0, "kind": kind, "makes": kind, "level": level}]
		t.hero = false
		var c := Clash.new()
		c.open(t, NOBODY, 1)
		samples[key] = c
	var s: Mission = samples[key].sides[0]
	return [s, s.units[0]]


## Calls `does` with another side as ours.
func with_side(s: Mission, does: Callable) -> void:
	var was := m
	m = s
	sim = s
	does.call()
	m = was
	sim = was


## The units of a house in the hand go where the pointer takes them, and stand on the plot they would go to; each trails a little.
## Let go, they swing home. Only as drawn: who is clicked goes by where they stand.
func stands(b: Dictionary) -> Vector2:
	var p := super(b)
	if phase != "build":
		return p
	var plot: int = b.get("plot", -1)
	if carry.has("plot") and plot == carry.plot and dragging():
		var over := plot_under(_mouse)
		var to: Vector2 = _plot(over) - _plot(plot) if fits(over) else (board_at(_mouse) - board_at(carry.from)) * TILE
		if not _drawing or not Motion.full():
			_hand = to
			return Pix.snap(p + to)
		var i: int = b.id % 4
		var feel := [44.0 - 6.0 * i, 0.62]
		var at := Vector2(Motion.to(["hand x", i], to.x, feel), Motion.to(["hand y", i], to.y, feel))
		if i == 0:
			_hand = at
		return Pix.snap(p + at)
	var home: Array = _drops.get(plot, [])
	if _drawing and not home.is_empty():
		var t: float = Motion.now - home[1] - 0.016 * (b.id % 5)
		if t < 0.5:
			return Pix.snap(p + home[0] * (1.0 - Motion.pop(t, 0.5)))
	return p


## With the hop it is in, which leaves its shadow on the ground.
func _unit_drawn(u: Dictionary) -> Vector2:
	var p := super(u)
	return p - Vector2(0, _hopping(u) / TILE) if _drawing and phase == "build" else p


## The labels of the houses, above their units, and the house from the shop in the hand, over the plot it would go to.
func _draw_signs(base: Transform2D) -> void:
	super(base)
	Arena.draw(self, arena, Vector2(m.size), TILE, _time, Rect2(-pan / zoom, screen.size / zoom))
	var hand := in_hand()
	if hand.get("kind", "") != "" and not carry.has("plot"):
		_draw_hand(hand)
	if phase == "build":
		_draw_labels(base)


func _draw_hand(hand: Dictionary) -> void:
	var over := plot_under(_mouse)
	var at := _plot(over) if fits(over) else board_at(_mouse) * TILE
	_draw_portrait(hand.kind, int(hand.level), Rect2(at - Vector2.ONE * TILE * 1.4, Vector2.ONE * TILE * 2.8))


func _draw_ui() -> void:
	_hits.clear()
	Ui.shift(ui, Vector2(-_aside(), 0))
	hud.draw()
	_draw_box()
	Ui.pop(ui)
	_draw_menu()
