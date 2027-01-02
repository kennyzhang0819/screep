extends "res://view/mission_view.gd"
## A run of rounds on screen (docs/rounds.md): the build phase, where houses are dragged from the shop to
## the plots on our side of the land and their units stand on them, and the
## fight, which is a match nobody commands. Units can be selected in both, to read about them. `run` holds the run; whatever changes the town puts it up anew.
## What is selected or dragged is in the hand (`taken`), and `target` says what it is held over: a click or a tap there, or letting go of it, sends it
## there, and an arrow points to it. A Shift, Ctrl or Cmd click buys onto the frontmost free plot.
## Keys: 1 to 9 select a slot of the shop, R rerolls, Enter is Ready and Next, Space or P pauses a fight.

signal again # another run of the same mode

const R := preload("res://sim/rounds_defs.gd")
const Texts := preload("res://view/texts.gd")
const Rounds := preload("res://sim/rounds.gd")
const Zombies := preload("res://sim/zombies.gd")
const Bot := preload("res://sim/rounds_bot.gd")
const Clash := preload("res://sim/clash.gd")
const Native := preload("res://native/native.gd")
const Web := preload("res://view/web.gd")
const Towns := preload("res://view/towns.gd")
const Best := preload("res://view/best.gd")
const Arena := preload("res://view/arena.gd")
const Ambience := preload("res://view/ambience.gd")
const RoundsHud := preload("res://view/rounds_hud.gd")
const Swap := preload("res://view/swap.gd")
const Arrow := preload("res://view/arrow.gd")
const Letters := preload("res://view/font.gd")

const SHORT := 8000 # microseconds of work on a frame that leave little room at 60 a second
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
const ASIDE := 70.0 # HUD units the land and what is on it move aside for the pause menu
const COMES := 0.5 # seconds the camera takes for the last bit of its way to the town
const POP := 0.2 # seconds a box that was just filled is bigger
const RISE := 0.45 # seconds the label of a house that reached a level is lit, and hops
const LABEL := Vector2(3, 11) # its padding at both ends and its height, in pixels of its letters
const BOX := Vector2(6, 7) # a box on it, its outline shared with the next one's
const RAISED := 26.0 # points over a finger is what it holds, to be seen
const CELL := 16 # art pixels to one of the letter in the question mark on the enemy's side
const RIM := 3 # of ink round it
const WIDE := 5.4 # tiles, the whole mark
const CLEAR := 3.5 # tiles from the middle of the land what lies there reaches, as the pond
const MARKED := 0.55 # how much of it is seen of the ground under it
const CLOSER := 1.9 # times as big as the whole land is what a double tap shows of a fight

var picked := "marshal" # the commander of the run
var pack := "" # and the pack he plays, nothing for the one of his entry
var mode_of_run := "versus" # or "zombies"
var run_seed := 1
var run: Rounds
var opening := OPENED # seconds since it says Ready; below 0 the camera is on its way
var _way := [] # the camera's: [zoom, pan] from and to
var _told := {} # unit id -> [the frame they were looked up at, the icons of its statuses]
var phase := "build" # build, fight, result or end
var foe := {} # the town that is fought
var _waits := {} # whoever waits for the town: {id, side}. It is the same one for as long as he does, so its units go on with what they are at
var outcome := 0
var arena := "grove" # the look of the land
var act_since := -INF # when the act began that one is in
var _act := "" # its id
var ambience := Ambience.new() # which is drawn there
var looked := {} # what was clicked while building, when it is no unit: {kind, level, of: what the slot held} in the shop or {plot}
var samples := {} # "kind level" -> a side with only that house, for units that are not there yet
var carry := {} # {slot} or {plot}, `from`, `double`, `far` once it has been taken anywhere and `tap` when it was selected before: what is held down on
var arrow := Arrow.new()
var _feeding := [] # [what a slot holds, the plot of whoever would eat it] after a first tap on him: only a second one feeds him
var _rest := 1.0 # the zoom a phase opens with
var _mark_at := Vector2.ZERO # where the question mark lies, in tiles
static var _mark: ImageTexture
var _rose := {} # plot -> [when something was last merged into the house there, whether that made a level]
var _phased := ["", 0.0] # the phase, and when it began
var _from := [] # where the camera is seen to come from: [zoom, pan, when]. What is clicked goes by where it comes to rest
var _hops := {} # plot -> [when the units there were last nudged, how hard]
var _drops := {} # plot -> [how far from it they were when they were let go, when]
var _over_plot := -1
var _hand := Vector2.ZERO # how far the first unit of the house in the hand is from its plot
var _them: Array = [] # all of theirs that are selected; `watched` is the first
var _tile := {"t": -INF, "id": NOTHING, "of": []} # the last tile of theirs that was clicked in the box, and who was selected then
var _keyed := Vector2.INF # where the pointer was when a key selected a slot: until it moves, what it is on is not looked at


func _init() -> void:
	hud = RoundsHud.new()
	commander = "rounds"
	against = "rounds"


func _ready() -> void:
	Arrow.ready() # or the first drag would stutter
	run = _new_run()
	run.start(picked, run_seed, pack)
	super()
	add_child(ambience)
	_give_painter()
	_arrive()
	settings.keys = Settings.keys()


func _new_run() -> Rounds:
	return Zombies.new() if mode_of_run == "zombies" else Rounds.new()


## What stands on our side while building.
func _town() -> Dictionary:
	return run.town()


func _new_sim(game_seed: int) -> Squad:
	var clash: Clash
	if phase == "build":
		clash = Clash.new()
		clash.open(_town(), NOBODY, game_seed)
		_show_ahead(clash)
	else:
		clash = Native.clash(run.town(), foe, game_seed)
	duel = clash
	m = duel.sides[0]
	_other.sim = duel.sides[1]
	_other.m = _other.sim
	Flair.dress(m.who.id)
	arena = run.act().arena if not run.ahead().is_empty() else Arena.of_round(run.stage())
	ambience.open(arena, m.size, int(m.plan.pad))
	Rich.land = Arena.DUST[arena]
	Web.tint(Color(Arena.FOG[arena][0]))
	if phase == "build" and not run.ahead().is_empty() and run.act().id != _act:
		_act = run.act().id
		act_since = Motion.now
	return m


## Stands whoever waits on his side of the land, where he is known. He is set down without ours, so that nobody of ours is behind him yet.
func _show_ahead(clash: Clash) -> void:
	var town := run.ahead()
	if town.is_empty():
		return
	if _waits.get("id", "") != town.id:
		var there := Clash.new()
		there.open(NOBODY, town, 1)
		_waits = {"id": town.id, "side": there.sides[1]}
	clash.sides[1] = _waits.side
	clash.sides[1].shades.clear()
	clash.sides[0].meet(clash.sides[1])
	clash.sides[1].meet(clash.sides[0])
	clash._watch()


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
	if looked.has("of") and _slot_of(looked.of) < 0: # it was bought or rerolled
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


## A window or a phone that turns shows the same as before, not a piece of it.
func _layout() -> void:
	super()
	if run != null and sim != null:
		_way = []
		if not _still() or phase == "build":
			_look()


## The camera on our plots while we build, and on where the armies are for the fight: the strips at the land's rims are only for those who
## walk round, so they may lie under the clock, and nobody is drawn smaller for them.
func _look() -> void:
	var view := _open_view()
	var town := Vector2(R.EDGE + R.COLS * R.PLOT, R.ROWS * R.PLOT)
	var shown := town + Vector2(6.0, 0.8 if Ui.low else 3.6) if phase == "build" else Vector2(m.size.x - 4.0, town.y + 6.0) # tiles, at least
	var both := phase == "build" and not run.ahead().is_empty() # two sides, right of where what is in the hand is sold or frozen
	var aside: float = hud.pad_rect().end.x + 8.0 - view.position.x if both else 0.0
	if both:
		shown.x = m.size.x - 2.0 * R.EDGE + 0.8
	var fit := minf((view.size.x - aside) / (shown.x * TILE), view.size.y / (shown.y * TILE))
	zoom = fit
	for l: float in _levels:
		if l <= fit and l > fit * (0.97 if Ui.low else 0.8): # a phone has no room to give away, and pixels too small to tell
			zoom = l
	_zoom_to = zoom
	_rest = zoom
	look_at_tile(Vector2(shown.x / 2.0 - 1.0 if phase == "build" else m.size.x / 2.0, m.size.y / 2.0))
	if both:
		look_at_tile(Vector2(m.size) / 2.0 - Vector2(aside / 2.0 / (TILE * zoom), 0.0))
	elif phase == "build":
		var middle := m.size.x / 2.0
		var edge := board_at(screen.end).x
		# In a narrow window it lies on what is in the middle rather than past the edge.
		var x := minf((middle + CLEAR + edge) / 2.0, edge - WIDE / 2.0 - 0.4)
		_mark_at = Vector2(minf(m.size.x - R.EDGE - R.COLS * R.PLOT / 2.0, x), R.MIDDLE)


func _open_view() -> Rect2:
	var head: float = hud.head_h() if phase == "build" else hud.fight_h()
	var side: float = hud.shop_w() if phase == "build" else 0.0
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
		if painter != null:
			painter.core.still()
		return
	_on_both(func() -> void: kits.mark())
	duel.step()
	if painter != null:
		painter.show(true)
	_take_events()


## One can point at everybody, those that hide as well: they are drawn half transparent on both sides.
func foes() -> Array:
	return m.shades.values()


func body_of(id: int) -> Dictionary:
	var x := m.find(id)
	return x if not x.is_empty() else m.shades.get(id, {})


## In a fight there is little to see on it: where time is short it is drawn every other frame.
func _ui_may_wait() -> bool:
	return phase == "fight" and opening >= OPENED and not menu and not admin and not Hand.down and maxi(_took[0], _took[1]) > SHORT


func _fades(u: Dictionary) -> bool:
	return sim.undetected(u)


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
	if screen != Ui.safe(get_viewport().get_visible_rect()):
		_layout()
	if phase == "fight" and opening < OPENED and not super._still():
		if opening < READY:
			_animate(delta)
		opening += minf(delta, 0.034) # the frame that makes the armies is a long one
	super(delta)
	if not paused: # while it is, the camera is the player's
		_glide()
	if phase == "fight" and _ending >= LOOK:
		outcome = run.verdict(duel.result)
		run.settle(duel.result, foe, duel.sides[0].honored(outcome))
		phase = "result"
	if phase != _phased[0]:
		_phased = [phase, Motion.now]
	_nudge()
	if not menu and not (_away and Settings.on("pause_away")):
		ambience.advance(minf(delta, 0.1), (screen.get_center() - pan) / zoom, _shake)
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
	var over := plot_under(_mouse) if phase == "build" and not menu and _pointed and Hand.there() else -1
	if over != _over_plot:
		_over_plot = over
		if run.houses.has(over) and not dragging():
			_hops[over] = [Motion.now, 5.0]


## The plot whose drags, drops and hops move a body, -1 for the other side's: its plots have the same numbers.
func _moved_with(b: Dictionary) -> int:
	return -1 if _is_theirs(b.id) else int(b.get("plot", -1))


## How high a unit is in such a hop, in board units: one of a house after another.
func _hopping(u: Dictionary) -> float:
	var hop: Array = _hops.get(_moved_with(u), [])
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
	return says_of(sim.who, kind)


static func says_of(who: Dictionary, kind: String) -> String:
	return Words.filled(Texts.says(who, kind), kind)


## What his pack has of its own on the card of whoever has it, in the shop too.
func more_squares(u: Dictionary) -> Array:
	var kind := R.house_of(u.kind)
	var mine: Dictionary = R.entry(sim.who, kind)
	var out: Array = []
	if _of_ranks(u, mine):
		out.append({"icon": "icon_trains", "name": "Rank", "tip": Words.fill(Texts.shared(u.kind, "Rank"), {"ranks": R.RANKS, "rank": R.RANK})})
	for t: Array in [["grows", "Grows", "icon_grows"], ["feeds", "Eats", "icon_feeds"], ["trains", "Trains", "icon_trains"], ["joins", "Joins", "icon_trains"], ["learns", "Learns", "icon_trains"], ["drills", "Drills", "icon_trains"], ["food", "Food", "icon_feeds"]]:
		if mine.has(t[0]):
			out.append({"icon": t[2], "name": t[1], "tip": Words.fill(Texts.shared(u.kind, t[1]), _gains(mine, kind))})
	if sim.keen(u):
		var pack: Dictionary = R.PACKS[sim.who.pack]
		out.append({"icon": "icon_scent", "name": pack.trait, "tip": Words.fill(Texts.shared(u.kind, "Blood Scent"), pack.scent)})
	return out


## Whether the box of a unit says what a rank is: it has one, or it is about ranks.
func _of_ranks(u: Dictionary, mine: Dictionary) -> bool:
	if mine.is_empty() or not R.PACKS[sim.who.pack].get("ranks", false) or D.spells(D.stats(u.kind)).any(func(a: Dictionary) -> bool: return a.has("rank")):
		return false # a Marksman has no room for one more square: its abilities say what a rank is good for
	var p: Dictionary = D.stats(u.kind).get("passive", {})
	return u.get("grown", 0) > 0 or ["trains", "joins", "learns", "drills"].any(func(k: String) -> bool: return mine.has(k)) \
			or ["drilled", "hails", "honors"].any(func(k: String) -> bool: return p.get(k) != null) or "best" in p.get("crew", {})


## The numbers for the texts of those squares.
static func _gains(mine: Dictionary, kind: String) -> Dictionary:
	var out := mine.merged({"most": R.most_gain(kind)}, true)
	if mine.has("turns"):
		out.turns = mine.turns.merged({"name": D.UNITS[mine.turns.into].name})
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
		out.append("Rank" if R.PACKS.get(sim.who.get("pack", ""), {}).get("ranks", false) else "Growth")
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
			if ok:
				Sound.play("click")
				hud.to_top()
			else:
				hud.refuse("Not enough copper")
		"r_ready":
			_go()
			return true
		"pause":
			if phase == "fight":
				_pause()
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
	Sound.play("click")
	var ours := run.ready()
	foe = run.ahead()
	if foe.is_empty():
		foe = run.pick_foe(Towns.all())
	if foe.is_empty():
		foe = Bot.town_of(run.round, run.run + run.round)
		foe.merge({"wins": run.wins, "losses": run.losses}, true)
	if run.ahead().is_empty():
		Towns.keep(ours.merged({"mode": mode_of_run}))
	phase = "fight"
	opening = -GLIDE
	Sound.play("whoosh")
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
	return run.won() and not run.endless and run.losses < run.lives() and run.ahead().is_empty()


func _next() -> void:
	if phase == "end":
		leave.emit()
	elif phase == "result":
		phase = "end" if run.over() else "build"
		if phase == "end":
			Best.note(best_key(), run.wins)
		if phase == "build":
			_leave_picture()
			restart()
			_arrive()


## Under which name the best of these runs is kept: those against zombies have one of their own.
func best_key() -> String:
	return ("zombies " if mode_of_run == "zombies" else "") + Best.pair(run.who)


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
	pic.position = Ui.whole(screen).position
	pic.size = Ui.whole(screen).size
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
	Sound.play("click")
	if not paused and not _way.is_empty():
		# The camera was on its way: from where the player has taken it, that goes on without a jump.
		var k := 1.0 - leaving()
		_way[0] = [(zoom - _way[1][0] * k) / (1.0 - k), (pan - _way[1][1] * k) / (1.0 - k)]


## Selects the `i`th of the shop from the top as a click does, or puts it away if it is selected.
func _key_slot(i: int) -> void:
	var on_offer: Array = hud.rows()
	if i >= on_offer.size():
		return
	i = on_offer[i]
	_keyed = _mouse
	if marked(i):
		looked = {}
	else:
		_look_at_slot(i)


## Whether slot `i` of the shop is the one selected.
func marked(i: int) -> bool:
	return is_same(looked.get("of"), run.slot(i))


## Buys what is in slot `i`: into a house it merges with, the furthest merged first, else for the free plot nearest the front, the
## top one first.
func _buy_in_front(i: int) -> void:
	if i < 0 or run.slot(i).is_empty():
		return
	var mates := run.takers(run.slot(i).kind)
	var to: int = -1 if mates.is_empty() else mates[0]
	if to < 0:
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


## What a click at `p` (tiles) takes, of either side: whoever is drawn in front there, else the nearest within reach of a finger or a mouse.
func _under(p: Vector2) -> int:
	var best := NOTHING
	var front := -INF
	var near_by := NOTHING
	var bd: float = maxf(0.25, (Hand.reach() if Hand.finger else TOUCH_PX) / zoom / TILE)
	for x: Dictionary in m.units + m.turrets + foes():
		if absf(x.pos.x - p.x) > 5.0 or absf(x.pos.y - p.y) > 6.0 or not _takes(x):
			continue # nothing is drawn that far from where it stands
		var c: Vector2 = x.pos + Vector2(0, -0.2)
		var half := Vector2.ONE * float(x.get("wide", 0.65))
		var up := false
		if x.has("rank"):
			c = _unit_drawn(x)
			half = _unit_dims(x) * 0.5 / TILE
			up = x.air
		elif x.get("body", {}).has("rank"):
			c = _middle(x, _bug_air(x)) / TILE
			half = _bug_dims(x) * 0.5 / TILE
			up = _bug_air(x)
		var off := (p - c) / half
		var far: float = maxf(0.0, off.length() - 1.0) * minf(half.x, half.y)
		if far == 0.0:
			var at: float = x.pos.y + (2000.0 if up else top_of(x.kind))
			if at > front:
				front = at
				best = x.id
		elif far < bd:
			bd = far
			near_by = x.id
	return best if best != NOTHING else near_by


## Of every boss they came with: {name, segs: [health, at most] for each of his parts or forms, t: seconds until he gets up again}.
func bosses() -> Array:
	var out: Array = []
	var s: Mission = m.rival
	for h: Dictionary in s.town.get("houses", []):
		if not R.HOUSES.get(h.kind, {}).get("boss", false):
			continue
		var forms := [h.kind]
		while D.stats(forms[-1]).get("passive", {}).has("next"):
			forms.append(D.stats(forms[-1]).passive.next.kind)
		var parts: Array = D.stats(h.kind).get("passive", {}).get("parts", []).map(func(p: Dictionary) -> String: return p.kind)
		var now := {} # kind -> health
		var each := {} # kind -> of every one, for parts of which he has several
		var t := 0.0
		for u: Dictionary in s.units:
			now[u.kind] = now.get(u.kind, 0.0) + maxf(0.0, u.hp)
			if u.kind in parts:
				each.get_or_add(u.kind, []).append(maxf(0.0, u.hp))
		var at := -1 # the form he has
		for i in forms.size():
			at = i if now.has(forms[i]) else at
		for x: Dictionary in s.husks:
			if x.kind in forms and x.has("hp"):
				t = x.t
				at = forms.find(x.kind) - (0 if x.has("twin") else 1)
		var segs: Array = []
		for i in forms.size() + parts.size():
			var kind: String = (forms + parts)[i]
			var most: float = s.evened(D.stats(kind).hp * s.rank_power({"kind": kind, "rank": h.level, "bulk": 1.0}))
			if i >= forms.size():
				var left: Variant = each.get(kind, []).pop_front()
				segs.append([left if left != null else 0.0, most])
			else:
				segs.append([most if i > at and at >= 0 else now.get(kind, 0.0), most])
		out.append({"name": D.UNITS[forms[maxi(at, 0)]].name, "segs": segs, "t": t})
	return out


## A mine is no body: it is known by its place, as {mine: where, side}, empty for none within reach of `p`.
func _mine_under(p: Vector2) -> Dictionary:
	var out := {}
	var bd: float = maxf(0.4, (Hand.reach() if Hand.finger else TOUCH_PX) / zoom / TILE)
	for i in 2:
		for z: Dictionary in duel.sides[i].zones:
			if z.kind == "mine" and z.pos.distance_to(p) < bd:
				bd = z.pos.distance_to(p)
				out = {"mine": z.pos, "side": i}
	return out


## The mine that is looked at, {} once it is gone.
func mine_looked() -> Dictionary:
	if looked.has("mine"):
		for z: Dictionary in duel.sides[looked.side].zones:
			if z.kind == "mine" and z.pos == looked.mine:
				return z
	return {}


func _draw_rings() -> void:
	super()
	# How far a building that protects its own does so.
	_on_both(func() -> void:
		for u: Dictionary in m.units:
			var p: Dictionary = D.stats(u.kind).get("passive", {})
			if u.hp > 0.0 and p.has("building") and p.get("aura", {}).has("cut"):
				Pix.ring(self, px(u.pos), p.aura.radius * TILE, Color(THEIRS if theirs else SELECT, 0.45), 2))
	var z := mine_looked()
	if not z.is_empty():
		Pix.ring(self, px(z.pos), 7 * T, SELECT if looked.side == seat else Ui.BAD, 1)


func _boxed(units: Array, built: Array, _all: bool) -> Array:
	return built if units.is_empty() else units


func _ours() -> Array:
	return (m.units + m.turrets).filter(_takes).map(func(x: Dictionary) -> int: return x.id)


func _structure_under(p: Vector2) -> int:
	var id := super(p)
	return id if _takes(m.find(id)) else NOTHING


func _left_down(at: Vector2, shift: bool, double: bool, ctrl := false) -> void:
	carry = {}
	var on := _tap_ui(at, true)
	if on.begins_with("square:"):
		Sound.tap(on)
		card.press(on.trim_prefix("square:"))
		return
	card.close()
	if double and not menu and Motion.now - _tile.t < 0.35 and _over_ui(at) and _is_foe(_tile.id):
		_keep_theirs(_tile.id, _tile.of)
		return
	if phase != "build" and not menu:
		if Hand.finger and double and phase == "fight" and _tap_ui(at, true) == "" and _under(board_at(at)) == NOTHING:
			_look_closer(at)
			return
		super(at, shift, double, ctrl)
		return
	var hit := _tap_ui(at, true)
	var had := taken()
	if not _feeding.is_empty() and plot_under(at) != _feeding[1]:
		_feeding = []
	if menu:
		_tap_ui(at, false)
	elif hit.begins_with("slot:") and (shift or ctrl):
		_buy_in_front(int(hit.get_slice(":", 1)))
	elif hit.begins_with("slot:"):
		carry = {"slot": int(hit.get_slice(":", 1)), "from": at, "double": double}
	elif hit == "pad":
		Sound.tap(hit)
		_use_pad(had)
	elif hit.begins_with("scroll:"):
		Sound.tap(hit)
		hud.step(int(hit.get_slice(":", 1)))
	elif hit == "scroll":
		hud.grab(at.y, true)
	elif Hand.finger and hit == "panel" and hud.list_rect().has_point(at) and hud.most() > 0.0:
		_take([])
		hud.grab(at.y)
	elif run.houses.has(plot_under(at)):
		carry = {"plot": plot_under(at), "from": at, "double": double}
	elif not had.is_empty() and not shift and not ctrl and plot_near(at) >= 0:
		# From here on it is as if it had been dragged: it goes where one lets go.
		carry = had.merged({"from": at, "double": false, "far": true, "tap": true})
	else:
		if hit == "panel" and hud.shop_rect().has_point(at):
			_take([])
		super(at, shift, double, ctrl)


func _left_up(at: Vector2, shift: bool, ctrl := false) -> void:
	if hud.let_go():
		return
	var had := carry
	var box := _box
	if dragging():
		var over := target(at)
		carry = {}
		arrow.let_go(_sent(had, over))
		return
	carry = {}
	var before := taken()
	var again: bool = had.has("plot") and _aims(before, had.plot)
	if had.has("plot") and not shift and not ctrl and (not had.double or again):
		# A click on one that takes what was selected before.
		if _fed(before, had.plot) and _joins(before, had.plot) and not again:
			_feeding = [run.slot(before.slot), had.plot]
			return
		var over := target(at)
		if not before.is_empty() and over.plot == had.plot and _joins(before, over.plot):
			arrow.let_go(_sent(before, over))
			return
	if had.has("plot"):
		_box = {"from": at, "to": at, "shift": shift, "double": had.double} # it was a click, on a unit or beside one
	var them := watching()
	box = _box
	super(at, shift, ctrl)
	if not box.is_empty() and _chosen().is_empty():
		_pick_theirs(box, at, shift, ctrl, them)
	if not box.is_empty() and _chosen().is_empty() and watched == NOTHING and box.from.distance_to(at) <= Hand.slack():
		looked = _mine_under(board_at(at))
	if had.is_empty() or phase != "build":
		return
	if had.has("slot") or _chosen().is_empty():
		look_at_house(at)


func _drop_all() -> void:
	super()
	carry = {}
	hud.let_go()
	arrow.let_go(false)


## A finger on bare ground moves the view of a fight, and that of the town once one has zoomed in on it.
func _slides() -> bool:
	return phase != "build" or zoom > _rest * 1.02


func _pins(at: Vector2) -> bool:
	return hud.tells_at(at)


## A double tap on the ground shows the fight from closer there, and another all of it again.
func _look_closer(at: Vector2) -> void:
	if zoom > _rest * 1.05:
		_from = [zoom, pan, Motion.now]
		_look()
	else:
		_pinched(CLOSER, at, Vector2.ZERO)
		_from = [zoom / CLOSER, at - (at - pan) / CLOSER, Motion.now]


# --- what is in the hand ---

## The slot of the shop that `what` is in, -1 for none.
func _slot_of(what: Dictionary) -> int:
	for i: int in run.shop.size() + run.gifts.size():
		if is_same(run.slot(i), what):
			return i
	return -1


## What is dragged, or the one that is selected: {slot} or {plot}, empty for none or several.
func taken() -> Dictionary:
	if phase != "build":
		return {}
	if not carry.is_empty():
		return carry if dragging() else {}
	if looked.has("of"):
		var i := _slot_of(looked.of)
		return {"slot": i} if i >= 0 else {}
	if looked.has("plot"):
		return {"plot": looked.plot}
	var plot := -1
	for id: int in selected:
		var its: int = m.find(id).get("plot", -1)
		if not run.houses.has(its) or plot >= 0 and its != plot:
			return {}
		plot = its
	return {"plot": plot} if plot >= 0 else {}


## The plot whose units are dragged, -1 for none.
func _in_hand() -> int:
	return carry.plot if carry.has("plot") and dragging() else -1


## Whether what is held down on has been taken anywhere.
func dragging() -> bool:
	return not carry.is_empty() and (carry.get("far", false) or carry.from.distance_to(_mouse) > Hand.slack())


## The kind and level of what is in the hand, empty for none.
func in_hand() -> Dictionary:
	var h := taken()
	if h.is_empty():
		return {}
	return run.houses[h.plot] if h.has("plot") else {"kind": run.slot(h.slot).get("kind", ""), "level": 1}


## The plot under a point, or the nearest one within reach of it.
func plot_near(at: Vector2) -> int:
	if _over_ui(at) or not Ui.whole(screen).has_point(at):
		return -1
	var best := plot_under(at)
	var least := Hand.reach()
	if best < 0:
		for i in R.plots(run.who):
			var r := plot_rect(i)
			var far := at.distance_to(at.clamp(r.position, r.end))
			if far < least:
				least = far
				best = i
	return best


## How far whoever the hand is over on plot `i` has gone to change places with it.
func _tried(i: int) -> Vector2:
	var aim := target()
	var off := _plot(carry.plot) - _plot(i) if aim.tone == "swap" and aim.plot == i else Vector2.ZERO
	return Vector2(Motion.to(["swap x", i], off.x, [38.0, 0.7]), Motion.to(["swap y", i], off.y, [38.0, 0.7]))


## A plot in HUD units.
func plot_rect(i: int) -> Rect2:
	var half := Vector2.ONE * R.PLOT / 2.0
	var mid: Vector2 = m.spot(R.plot_at(i))
	return Rect2(hud_at_tile(mid - half), half * 2.0 * TILE * zoom)


## A drag begins: whatever else is selected is put away, and it stays a drag, back at its start too.
func _set_off() -> void:
	var c := carry
	carry = {}
	var was := taken()
	if was.get("slot", -1) != c.get("slot", -1) or was.get("plot", -1) != c.get("plot", -1):
		_take([])
	carry = c
	carry["far"] = true


## Whether `h` would merge with the house on a plot if there is the copper for it.
func _merges(h: Dictionary, plot: int) -> bool:
	return run.merges(run.slot(h.slot).kind, 1, plot) if h.has("slot") else run.merges(run.houses[h.plot].kind, run.houses[h.plot].level, plot, h.plot)


## Whether whoever is on a plot eats `h`, which is on offer.
func _fed(h: Dictionary, plot: int) -> bool:
	return h.has("slot") and run.eats(plot, run.slot(h.slot).kind)


## Whether a first tap has aimed `h` at whoever is on a plot, to feed him.
func _aims(h: Dictionary, plot: int) -> bool:
	return not _feeding.is_empty() and _feeding[1] == plot and h.has("slot") and is_same(run.slot(h.slot), _feeding[0]) and _fed(h, plot) and _joins(h, plot)


## Whether `h` merges with the house on a plot, or is eaten there.
func _joins(h: Dictionary, plot: int) -> bool:
	if not run.houses.has(plot) or plot == h.get("plot", -1):
		return false
	return run.bar_buy(h.slot, plot) == "" if h.has("slot") else run.merges(run.houses[h.plot].kind, run.houses[h.plot].level, plot, h.plot)


## What the hand is held over: {to: "plot", "freeze", "sell" or "" for nothing, plot, tone: what the arrow says}. A selected unit is only held
## over what a click would send it to.
func target(at := _mouse) -> Dictionary:
	var out := {"to": "", "plot": -1, "tone": ""}
	var h := taken()
	if h.is_empty() or menu:
		return out
	var drags := dragging()
	var pad: Rect2 = hud.pad_rect()
	if pad.grow(Hand.reach() if drags else 0.0).has_point(at):
		out.to = "sell" if h.has("plot") else "freeze"
		out.tone = out.to
		return out
	var i := plot_near(at)
	if not drags and not _feeding.is_empty() and _aims(h, _feeding[1]) and (i < 0 or run.houses.has(i)): # the arrow stays on him
		i = _feeding[1]
	if i < 0 or not drags and _fed(h, i) and not _aims(h, i) or not drags and run.houses.has(i) and not _joins(h, i) or not drags and i == h.get("plot", -1):
		return out
	out.to = "plot"
	out.plot = i
	if h.has("slot") and run.bar_buy(h.slot, i) != "":
		out.tone = "bad"
	elif _fed(h, i):
		out.tone = "eat"
	elif _joins(h, i):
		out.tone = "level" if would_be(i, i)[0] > run.houses[i].level else "merge"
	elif i != h.get("plot", -1):
		out.tone = "swap" if run.houses.has(i) else "free"
	return out


## Sends what was in the hand where it was held. False if it went nowhere.
func _sent(h: Dictionary, over: Dictionary) -> bool:
	match over.to:
		"freeze", "sell":
			_use_pad(h)
			return true
		"plot":
			return _put_down(h, over.plot)
	if h.has("plot"):
		_drop(h.plot, _hand)
	return false


## Freezes or unfreezes what is on offer, or sells the house.
func _use_pad(h: Dictionary) -> void:
	if h.has("slot"):
		run.freeze(h.slot)
	elif h.has("plot") and run.sell(h.plot):
		looked = {}
		rebuild()


func _put_down(h: Dictionary, to: int) -> bool:
	if h.has("slot"):
		var why := run.bar_buy(h.slot, to)
		if why == "taken" and run.free_plots().is_empty():
			why = "full"
		if not run.buy(h.slot, to):
			hud.refuse(WHY.get(why, ""))
			return false
		_take([])
		_drop(to, Vector2(0, -0.9 * TILE), 9.0)
		rebuild()
		return true
	var house: Dictionary = run.houses[h.plot]
	var merged := run.merges(house.kind, house.level, to, h.plot)
	var hand := _hand if h.has("from") else Vector2.ZERO
	if not run.move(h.plot, to):
		_drop(h.plot, hand)
		return false
	var moved := {}
	if not run.houses.has(h.plot):
		moved = {h.plot: to}
	elif not merged:
		moved = {h.plot: to, to: h.plot}
		# It has mostly come over already, to try it.
		_drop(h.plot, _plot(to) + _tried(to) - _plot(h.plot))
	_drop(to, _plot(h.plot) + hand - _plot(to) if not merged else Vector2.ZERO, 9.0 if merged else 4.0)
	if h.has("tap") or not h.has("from"): # it was selected for this, not dragged
		_take([])
	rebuild(moved)
	return true


# --- the other side, which is selected as ours is: a click, a box, Shift for more or less, a double or a Ctrl click for all of a kind ---

## Whoever of theirs is selected, the one the box would tell about first.
func watching() -> Array:
	return _them.filter(_is_foe) if watched in _them else super()


func _is_foe(id: int) -> bool:
	return m.shades.has(id)


## When the first of them falls the next one takes its place.
func _watchable() -> bool:
	if not super() and watched in _them:
		_watch(_them.filter(_is_foe))
	return super()


func _watch(ids: Array) -> void:
	_them = ids
	watched = ids[0] if not ids.is_empty() else NOTHING


func _kind_of(id: int) -> String:
	if not _is_foe(id):
		return super(id)
	var x: Dictionary = m.shades[id].body
	return x.kind if x.has("rank") else "site:" + x.kind


func _foes_in_view(kind: String) -> Array:
	var view := Rect2(board_at(screen.position), screen.size / zoom / TILE)
	return foes().filter(func(b: Dictionary) -> bool: return _takes(b) and _kind_of(b.id) == kind and view.has_point(b.pos)).map(func(b: Dictionary) -> int: return b.id)


## Those of theirs that a box in the HUD touches, by the same rule as ours.
func _foes_in(r: Rect2) -> Array:
	var units: Array = []
	var built: Array = []
	for b: Dictionary in foes():
		if not _takes(b):
			continue
		var unit: bool = b.body.has("rank")
		var c: Vector2 = (_middle(b, _bug_air(b)) if unit else px(b.pos)) * zoom + pan
		if c.clamp(r.position, r.end).distance_to(c) <= (float(D.stats(b.body.kind).r) if unit else 0.65) * TILE * zoom:
			(units if unit else built).append(b.id)
	return _boxed(units, built, false)


## What a click or a box does to their selection once it has taken nobody of ours. `was` is who of them was selected.
func _pick_theirs(box: Dictionary, at: Vector2, shift: bool, ctrl: bool, was: Array) -> void:
	var r := Rect2(box.from, Vector2.ZERO).expand(at)
	var took: Array = []
	if r.size.length() >= 6.0:
		took = _foes_in(r)
	else:
		var id := _under(board_at(at))
		if _is_foe(id):
			took = [id]
			if ctrl or box.double or _last_click.id == id and Time.get_ticks_msec() - _last_click.t < 350:
				took += _foes_in_view(_kind_of(id)).filter(func(i: int) -> bool: return i != id)
			elif shift and id in was:
				was.erase(id)
				took = []
			_last_click = {"t": Time.get_ticks_msec(), "id": id}
	if shift:
		took = was + took.filter(func(id: int) -> bool: return not id in was)
	else:
		_page = 0
	_watch(took)


## A tile of theirs in the box: it alone, all but it with Shift, and its kind with Ctrl or a second click. False if it is no foe's.
func tap_theirs(id: int) -> bool:
	if not _is_foe(id):
		return false
	var all := watching()
	_tile = {"t": Motion.now, "id": id, "of": all}
	_watch(all.filter(func(i: int) -> bool: return i != id) if shifted else [id])
	_page = 0
	return true


func _keep_theirs(id: int, from: Array) -> void:
	var kind := _kind_of(id)
	_watch(from.filter(func(i: int) -> bool: return _is_foe(i) and _kind_of(i) == kind))
	_page = 0


func _similar_at(at: Vector2, more := false) -> bool:
	var hit := _tap_ui(at, true)
	var id := int(hit.substr(5)) if hit.begins_with("unit:") else NOTHING if hit != "" else _under(board_at(at))
	if not _is_foe(id):
		return super(at, more)
	if hit != "":
		_keep_theirs(id, watching())
	else:
		_pick_theirs({"from": at, "double": true}, at, more, true, watching())
		_choose([])
	return true


## Does something as their side would, with these selected.
func as_chosen(ids: Array, does: Callable) -> void:
	_as_rival(func() -> void:
		var had := [selected, sites]
		selected = ids.filter(func(id: int) -> bool: return m.find(id).has("rank"))
		sites = ids.filter(func(id: int) -> bool: return not id in selected)
		does.call()
		selected = had[0]
		sites = had[1])


## Whether an event scrolls the shop, by a wheel or two fingers on a pad over it: there none of them zooms the land.
func _scrolls(e: InputEvent) -> bool:
	var wheel: bool = e is InputEventMouseButton and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]
	if phase != "build" or menu or not wheel and not e is InputEventGesture or not hud.on_shop(_hud_at(e.position)):
		return false
	if wheel and e.pressed:
		hud.scroll((e.factor if e.factor > 0.0 else 1.0) * (1.0 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1.0))
	elif e is InputEventPanGesture:
		hud.scroll(e.delta.y * 0.7)
	return true


func _pinched(by: float, at: Vector2, move: Vector2) -> void:
	if phase == "build" and hud.on_shop(at):
		hud.scroll(-move.y / hud.slot_h())
	else:
		super(by, at, move)


func _unhandled_input(event: InputEvent) -> void:
	if _scrolls(event):
		return
	super(event)
	if event is InputEventMouseMotion and hud.gripped():
		hud.drag_to(_mouse.y)
	elif event is InputEventMouseMotion and not carry.has("far") and dragging():
		var way: Vector2 = (_mouse - carry.from).abs()
		if Hand.finger and carry.has("slot") and hud.most() > 0.0 and way.y > way.x * 1.2:
			hud.grab(carry.from.y) # up or down it scrolls, towards the land it lifts
			hud.drag_to(_mouse.y)
			carry = {}
		else:
			_set_off()
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed and phase == "build" and not menu and carry.is_empty():
		if event.ctrl_pressed: # macOS turns a Ctrl+click into a right click
			_buy_in_front(hud.slot_under(_mouse))
		else:
			act("freeze:%d" % hud.slot_under(_mouse))


func _command(_at: Vector2, _shift: bool) -> void:
	pass


## The house on plot `i`, as it is once what is in the hand is let go there, if that merges with it: its level and parts.
func would_be(i: int, over := int(target().plot)) -> Array:
	var h: Dictionary = run.houses[i]
	var held := taken()
	if held.is_empty() or i != over or not _joins(held, i) or _fed(held, i):
		return [h.level, h.parts]
	var hand := in_hand()
	return R.stage(run.who, mini(R.most(run.who), R.copies(run.who, h.level, h.parts) + R.copies(run.who, hand.level, hand.get("parts", 1))))


## The plots of those who gain for good by what is in the hand from the shop: who eats it, and whom it trains if it goes where the arrow points.
func gainers() -> Array:
	var held := taken()
	if not held.has("slot"):
		return []
	var kind: String = run.slot(held.slot).kind
	return run.houses.keys().filter(func(i: int) -> bool: return run.eats(i, kind) or i in gains())


## What they would gain if it went where the arrow points: plot -> percent of [health, damage].
func gains() -> Dictionary:
	var held := taken()
	var over := target()
	if not held.has("slot") or not over.tone in ["free", "merge", "level", "eat"]:
		return {}
	var kind: String = run.slot(held.slot).kind
	var out := {}
	if over.tone == "eat":
		var bite := run.meal(over.plot, kind)
		out[over.plot] = [bite, bite]
	else:
		for i: int in run.trained(kind, over.plot):
			var by: int = run.rises(i) if run.houses.has(i) else R.RANK
			out[i] = [by, by]
	for i: int in out.keys().filter(func(j: int) -> bool: return run.houses.has(j)):
		var h: Dictionary = run.houses[i]
		out[i] = [mini(out[i][0], R.most_gain(h.kind) - h.get("grown", 0)), mini(out[i][1], R.most_gain(h.kind) - h.get("honed", 0))]
		if out[i] == [0, 0]:
			out.erase(i)
	return out


## Whether the house in the hand may be let go over plot `i`.
func fits(i: int) -> bool:
	return i >= 0 and (not carry.has("slot") or run.bar_buy(carry.slot, i) == "")


## The arrow, from what is in the hand to what it is held over: always while it is dragged, else only where a click would send it.
func _draw_arrow() -> void:
	var h := taken()
	var over := target()
	if h.is_empty() or menu or over.to == "" and not dragging():
		arrow.let_go(false)
		arrow.draw(ui)
		return
	var goal := _mouse
	var from: Vector2
	if h.has("slot"):
		var r: Rect2 = hud.slot_rect(h.slot)
		var list: Rect2 = hud.list_rect()
		from = Vector2(r.end.x - 8.0, clampf(r.get_center().y, list.position.y + 8.0, list.end.y - 8.0))
	else:
		from = plot_rect(h.plot).get_center()
	var raised := Vector2(0, -RAISED * Ui.point if Hand.finger else 0.0)
	match over.to:
		"plot":
			goal = _brink(plot_rect(over.plot), from)
		"freeze", "sell":
			goal = _brink(hud.pad_rect(), from)
		_:
			goal = _mouse + raised
	if h.has("plot"):
		from = from.move_toward(goal, plot_rect(h.plot).size.x * 0.3)
	arrow.aim(from, goal, over.tone)
	arrow.draw(ui)


## Where an arrow from `from` ends that points into `r`: a little way in, so that one sees what it points at.
func _brink(r: Rect2, from: Vector2) -> Vector2:
	var c := r.get_center()
	var d := from - c
	var k := minf(r.size.x / 2.0 / maxf(0.01, absf(d.x)), r.size.y / 2.0 / maxf(0.01, absf(d.y)))
	return c + d * minf(1.0, k) * 0.45


## What is small may be missed a little by a finger, though not so far that it is on the next one.
func _hot(r: Rect2) -> bool:
	if Hand.finger:
		var least := 44.0 * Ui.point
		r = r.grow_individual(clampf((least - r.size.x) / 2.0, 0.0, 3.0), clampf((least - r.size.y) / 2.0, 0.0, 8.0), clampf((least - r.size.x) / 2.0, 0.0, 3.0), clampf((least - r.size.y) / 2.0, 0.0, 8.0))
		return r.has_point(_mouse) # it draws no box that would be in the way
	return super(r)


## A tooltip waits for a long press when a finger points.
func _draw_tip(r: Rect2, title: String, body: String) -> void:
	if Hand.tells():
		super(r, title, body)


# --- the board ---

## The ground is drawn by `ambience`.
func _draw_terrain() -> void:
	pass


func _draw_foundation() -> void:
	super()
	if leaving() > 0.0:
		if run.ahead().is_empty():
			_draw_unknown()
		_draw_plots()


## The plots, laid on our side of the land: those with a house in the colour of its tier.
func _draw_plots() -> void:
	var here := leaving()
	var held := taken()
	var aim := target()
	var over: int = aim.plot if aim.to == "plot" else plot_under(_mouse) if phase == "build" and not dragging() else -1
	for i in R.plots(run.who):
		var r := _plot_box(i)
		var h: Dictionary = run.houses.get(i, {})
		var col: Color = Ui.TEXT if h.is_empty() else TIERS[R.tier_of(run.who, h.kind)]
		draw_rect(r, Color(0, 0, 0, 0.2 * here) if h.is_empty() else Color(col, 0.13 * here))
		Pix.box_line(self, r, 0, Color(col, (0.22 if h.is_empty() else 0.6) * here), 1)
	var gains := gainers()
	for i: int in run.houses:
		var merged := not held.is_empty() and _merges(held, i)
		if merged or i in gains:
			for k in 2:
				Pix.box_line(self, _plot_box(i).grow((k + 1) * T), 0, AMBER if merged else Ui.UP, 1)
	if aim.to == "plot":
		var col: Color = Arrow.TONES[aim.tone]
		draw_rect(_plot_box(over), Color(col, 0.2))
		for k in 2:
			Pix.box_line(self, _plot_box(over).grow(k * T), 0, col, 1)
	elif run.houses.has(over):
		Pix.box_line(self, _plot_box(over), 0, Ui.TEXT, 1)
	if held.has("plot") and over != held.plot and run.houses.has(held.plot):
		Pix.box_line(self, _plot_box(held.plot), 0, Ui.TEXT, 1)


func _plot(i: int) -> Vector2:
	return px(m.spot(R.plot_at(i)))


## Whoever is over there is not known yet: a question mark lies where their plots would be, or in the middle of what is seen of their side past what lies in the middle of the land.
func _draw_unknown() -> void:
	if _mark == null:
		_mark = _paint_mark()
	var size := Vector2(_mark.get_size()) * T
	draw_texture_rect(_mark, Rect2(px(_mark_at) - size / 2.0, size), false, Color(1, 1, 1, MARKED * leaving()))


## The one of the game's font in art pixels, with an ink rim, so that all of it fades as one.
static func _paint_mark() -> ImageTexture:
	var font: Dictionary = Letters.glyphs(false)
	var cell := Rect2i(font.at["?"])
	var img := Image.create_empty(cell.size.x * CELL + 2 * RIM, Letters.cap(false) * CELL + 2 * RIM, false, Image.FORMAT_RGBA8)
	for grow: int in [RIM, 0]:
		for y in Letters.cap(false):
			for x in cell.size.x:
				if font.img.get_pixelv(cell.position + Vector2i(x, y)).a > 0.0:
					img.fill_rect(Rect2i(x * CELL + RIM, y * CELL + RIM, CELL, CELL).grow(grow), Ui.INK if grow > 0 else Ui.TEXT)
	return ImageTexture.create_from_image(img)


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
	var aim := target()
	var over: int = aim.plot
	for i: int in run.houses:
		if i != held:
			var at := _plot(held if held >= 0 and aim.tone == "swap" and i == over else i)
			_draw_rank(i, at)
			_draw_label(base, i, at, over)
	if run.houses.has(held) and (over < 0 or not _merges({"plot": held}, over)):
		_draw_rank(held, _plot(held) + _taken_to(held))
		_draw_label(base, held, _plot(held) + _taken_to(held), over)


## Its rank, on the upper corner of its plot: a chevron for each.
func _draw_rank(i: int, at: Vector2) -> void:
	for k in R.ranks(run.who, run.houses[i].get("grown", 0)):
		var tip := (at - Vector2.ONE * (R.PLOT / 2.0 * TILE - 2 * T) + Vector2(6.0, 4.0 + 4.0 * k) * T)
		for pass_ in 2:
			for x in range(-3, 4):
				var r := Rect2(tip + Vector2(x, absi(x)) * T, Vector2(T, 2 * T))
				draw_rect(r.grow(T) if pass_ == 0 else r, Ui.INK if pass_ == 0 else RoundsHud.DAY)


## What each would gain by what is in the hand, at the top of its plot, and higher on the one a finger is on.
func _draw_gains() -> void:
	var more := gains()
	for i: int in more:
		var says := "+%d%%" % maxi(more[i][0], more[i][1])
		var head := plot_rect(i)
		var wide := Ui.text_w(says) + 12.0
		var r := Rect2(Ui.snap(Vector2(head.get_center().x - wide / 2.0, head.position.y + 5.0 - (RAISED * Ui.point if Hand.finger and i == target().plot else 0.0))), Vector2(wide, Ui.CAP + 10.0))
		ui.draw_rect(r, Ui.INK)
		ui.draw_rect(r.grow(-Ui.P), Ui.UP)
		Ui.text(ui, r.get_center(), says, Ui.BODY, Ui.INK)



## The label of the house on plot `i`, on the lower edge of the plot around `at`: its level, and a box for every copy the next one
## takes, full for those that are in it. With another in the hand over it, it is as it would be: a new box blinks, a new level
## lights all of it.
func _draw_label(base: Transform2D, i: int, at: Vector2, over: int) -> void:
	var h: Dictionary = run.houses[i]
	var then := would_be(i, over)
	var says := label_of(then[0], then[1])
	var had: int = says[1] if then[0] > h.level else marks(h)
	var last: Array = _rose.get(i, [-INF, false])
	var since: float = _time - last[0]
	var rises: bool = last[1] and since < RISE
	var lit: bool = _blinks_on() if then[0] > h.level else rises
	# All of it is in whole screen pixels, `n` to one of its letters: as many as leave the labels side by side.
	var word := Ui.text_w("Lv%d" % R.LEVELS if Ui.low else "Lv. %d" % R.LEVELS, 1.0 / Ui.N) * Ui.N / Ui.P
	if Ui.low: # without the dot its letters can be half as big again
		says[0] = String(says[0]).replace(". ", "")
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
	_feeding = []
	_take([])
	looked = {"kind": run.slot(i).kind, "level": 1, "of": run.slot(i)}
	if hud.show(i):
		_keyed = _mouse # another one comes under the pointer


func _choose(ids: Array) -> void:
	looked = {}
	super(ids)


## The side and the unit of it to tell about: what the pointer is on in the shop, else what `looked` means. Empty for none.
func looked_at() -> Array:
	var slot: int = hud.slot_under(_mouse) if phase == "build" and not dragging() and not hud.gripped() and _mouse != _keyed else -1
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
		t.houses = [_one(kind, level)]
		t.hero = false
		var c := Clash.new()
		c.open(t, NOBODY, 1)
		samples[key] = c
	var s: Mission = samples[key].sides[0]
	return [s, s.units[0]]


## A house as it comes out of the shop.
func _one(kind: String, level: int) -> Dictionary:
	return {"plot": 0, "kind": kind, "makes": kind, "level": level}


## Calls `does` with another side as ours.
func with_side(s: Mission, does: Callable) -> void:
	var was := m
	m = s
	sim = s
	does.call()
	m = was
	sim = was


## How far from its plot a house in the hand is, in board units: over the plot it would go to, else at home.
func _taken_to(plot: int) -> Vector2:
	var over := target()
	if over.to == "plot" and over.tone in ["free", "swap"]: # what it merges with stays to be seen
		return _plot(over.plot) - _plot(plot)
	return Vector2.ZERO


## How far it is held up, so that it is not under the finger.
func _raised() -> Vector2:
	return Vector2(0, -RAISED * Ui.point / zoom) if Hand.finger else Vector2.ZERO


## The units of a house in the hand try the plot the arrow points at, each a little after the one before. Let go, they swing home.
## Only as drawn: who is clicked goes by where they stand.
func stands(b: Dictionary) -> Vector2:
	var p := super(b)
	var plot := _moved_with(b)
	if phase != "build" or plot < 0:
		return p
	if plot == _in_hand():
		var to := _taken_to(plot)
		if to != Vector2.ZERO:
			to += _raised()
		if not _drawing or not Motion.full():
			_hand = to
			return Pix.snap(p + to)
		var i: int = b.id % 4
		var feel := [44.0 - 6.0 * i, 0.62]
		var at := Vector2(Motion.to(["hand x", i], to.x, feel), Motion.to(["hand y", i], to.y, feel))
		if i == 0:
			_hand = at
		return Pix.snap(p + at)
	if _drawing and carry.has("plot") and dragging():
		# Whoever it would change places with tries that too.
		return Pix.snap(p + _tried(plot))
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


func _give_painter() -> void:
	painter = Painter.of(self)


## In the town units are carried, dropped and nudged by the pointer.
func place_some(core: RefCounted) -> void:
	if phase != "build" or _hops.is_empty() and _drops.is_empty() and _in_hand() < 0:
		return
	var ids := PackedInt64Array()
	var stand := PackedVector2Array()
	var top := PackedVector2Array()
	for u: Dictionary in m.units:
		if _in_hand() >= 0 or _hops.has(u.plot) or _drops.has(u.plot):
			ids.append(u.id)
			stand.append(stands(u))
			top.append(px(_unit_drawn(u)))
	core.put(ids, stand, top)


## The labels of the houses, above their units, and the house from the shop in the hand, over the plot it would go to.
func _draw_signs(base: Transform2D) -> void:
	super(base)
	if carry.has("slot") and dragging():
		_draw_hand(in_hand())
	if phase == "build":
		_draw_labels(base)


func _draw_hand(hand: Dictionary) -> void:
	var over := target()
	if over.tone != "free": # what it merges with stays to be seen
		return
	var at := _plot(over.plot) + _raised()
	_draw_portrait(hand.kind, int(hand.level), Rect2(at - Vector2.ONE * TILE * 1.4, Vector2.ONE * TILE * 2.8))


func _draw_ui() -> void:
	_hits.clear()
	Ui.shift(ui, Vector2(-_aside(), 0))
	hud.draw()
	_draw_box()
	_draw_arrow()
	_draw_gains() # over it, as it goes across them
	Ui.pop(ui)
	_draw_menu()
