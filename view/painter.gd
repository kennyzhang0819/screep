extends RefCounted
## Has the library draw the units of a fight and of a town (rust/gd/src/paint.rs): it is told what each kind is, what it wears, who is there and
## what the scripts know of them besides. It draws what the scripts would, so without it nothing looks different (docs/performance.md).

const D := preload("res://sim/squad_defs.gd")
const Late := preload("res://sim/kit_late.gd")
const LateLook := preload("res://view/extras/late.gd")
const Scent := preload("res://view/extras/scent.gd")
const Rich := preload("res://view/rich.gd")
const Pix := preload("res://view/pix.gd")
const Flair := preload("res://view/flair.gd")
const Native := preload("res://native/native.gd")
const Atlas := preload("res://view/atlas.gd")
const CLOUDS := ["dust", "puff", "puff_s", "curl"] # particles with a sheet
const DONE := -1
const THEIRS := 100000 # structures of the other side are numbered from here on

static var one_sheet := true # for all that a fight wears; without it every pixel is as the scripts have it, with it some that lie on the border of two
static var off := "draw=scripts" in OS.get_cmdline_user_args() # for comparing

var core: RefCounted # RustPaint
var v: Node2D # the view
var _duel := 0 # the instance id of the fight whose units it was shown last: it is not to be kept alive
var _tick := -1 # and at which tick
var _hidden := PackedInt64Array() # who is undetected, where the library does not know
var _wear: Array = [] # [side, kind, look, name of the art] of all that is dressed
var _atlas: Atlas # what the last fight was drawn from
var _pics := {} # name of an art -> its sheet as an Image, for the next fight
var _packed := 0 # the fight it was made for
var _armies: Array = [] # as whom both sides were dressed
var _land := {} # whose dust it stirs up


## One for `view`, or nothing if the scripts have to draw.
static func of(view: Node2D) -> RefCounted:
	Native.why_not()
	Pix.brush = ClassDB.instantiate("RustBrush") if not off and ClassDB.class_exists("RustBrush") else null
	if not Rich.on or not ClassDB.class_exists("RustPaint"):
		return null
	Rich.keeps = true
	var out := new()
	out.v = view
	out.core = ClassDB.instantiate("RustPaint")
	view.anim.painter = out.core
	view._other.anim.painter = out.core
	view.anim.seat = view.seat
	view._other.anim.seat = 1 - view.seat
	if not off:
		view.atk.swarm = _swarm()
		view._other.atk.swarm = _swarm()
	return out


## The particles of a side.
static func _swarm() -> RefCounted:
	var out: RefCounted = ClassDB.instantiate("RustSwarm")
	for name: String in CLOUDS:
		out.sheet(name, Rich.fx_tex(name).get_rid(), int(Rich.fx_cell(name)), 0, 0)
	return out


## Whether it knows enough: of a fight that the scripts play it would not see who hides, sleeps or loads.
func able() -> bool:
	return not off and (v.duel.get("core") != null or v.duel.tick == 0)


## Who is there now. `stepped`: a tick has gone by.
func show(stepped: bool) -> void:
	if v.duel.get_instance_id() != _duel:
		_duel = v.duel.get_instance_id()
		stepped = false
		core.forget()
		var armies: Array = v.duel.sides.map(func(s: RefCounted) -> String: return s.who.id)
		if armies != _armies or _land != Rich.land:
			var dust := func(name: String) -> int: return Rich.fx_row("dust", name)
			core.rows(dust.call("red"), dust.call("purple"), dust.call("earth"), dust.call("grit"), Rich.fx_row("puff", "earth"), Rich.fx_row("puff", "smoke"))
			_land = Rich.land
			core.undress()
			_wear.clear()
			_armies = armies
	_tick = v.duel.tick
	_tell(stepped)
	var new: PackedStringArray = core.strangers()
	if not new.is_empty():
		for kind in new:
			_meet(kind)
		core.once_more(true)
		_tell(stepped)
		core.once_more(false)


func _tell(stepped: bool) -> void:
	_hidden.clear()
	if v.duel.get("core") is RefCounted:
		v.duel.core.show(core, stepped)
	else:
		for i in 2:
			var s: RefCounted = v.duel.sides[i]
			core.take(i, s.units, stepped)
			for u: Dictionary in s.units:
				if s.undetected(u):
					_hidden.append(u.id)


## What of a kind the picture needs to know.
func _meet(kind: String) -> void:
	var s := D.stats(kind)
	var moded := D.stats(kind, true)
	var p: Dictionary = s.get("passive", {})
	var more := {"under": p.get("under", false), "s_under": moded.get("passive", {}).get("under", false), "noted": v.kits.notes(kind), "top": v.top_of(kind)}
	if s.has("mode"):
		more.mode_time = s.mode.time
		more.plated = not s.mode.name in v.NO_PLATE
	if p.has("rise"):
		more.merge({"steps": Late.steps(p.rise), "looks": int(p.rise.get("looks", 1)), "hot": p.rise.get("rate", false)})
	if LateLook.hut(p):
		more.lays = p.lays.n
	if p.has("egg") and p.egg.has("of"):
		more.eggs = PackedColorArray(p.egg.of.keys().map(func(k: String) -> Color: return Color(LateLook.HOLDS.get(k, "ffffff"))))
	core.kind(kind, s, moded, more)


## Everything for one frame, before anything is drawn or stirred.
func begin(base: Vector2) -> void:
	if v.duel.get_instance_id() != _duel or v.duel.tick != _tick:
		show(true)
	var ids := PackedInt64Array()
	var moods := PackedFloat64Array()
	var whole := PackedInt64Array()
	var grip := PackedInt64Array()
	v._on_both(func() -> void:
		var k: RefCounted = v.kits
		var some := {}
		for of_them: Dictionary in [k._high, k._flung, k._aloft, k._charging]:
			some.merge(of_them)
		for id: int in some:
			if v._is_theirs(id) != v.theirs:
				continue
			ids.append(id)
			var thrown: Dictionary = k._flung.get(id, {})
			var from: Vector2 = thrown.get("from", Vector2.ZERO)
			moods.append_array([smoothstep(0.0, 1.0, k._high[id]) if k._high.has(id) else NAN, k.over(id), from.x, from.y, k._way(thrown) if not thrown.is_empty() else NAN, k.charge(id)])
		whole.append_array(v.selected)
		whole.append_array(v.anim._held.keys())
		grip.append_array(k.gripped())
		if "asleep" in v.sim:
			core.scent(_seat(), v.sim.scent, k.howl()))
	whole.append_array(_hidden)
	core.moods(ids, moods)
	core.mark(whole, grip)
	v._measure_bars()
	_begin(base)
	var bare: Array = core.undressed()
	for x: Array in bare:
		_dress(x[0], x[1], x[2])
	if one_sheet and v.duel.get("core") != null and _packed != _duel:
		_packed = _duel
		_pack()
	if not bare.is_empty(): # how they stand goes by what they wear
		_begin(base)
	v.place_some(core)


func _begin(base: Vector2) -> void:
	core.begin(v.get_canvas_item(), base, v._time, v.lag / D.DT, Pix.step, v.atk.view, v._bar, v._bar_seen, ["off", "hurt", "all"].find(v.Settings.get_value("hp_bars")), v._dotted())


## The floor says who is charged how far, so it is asked again behind it.
func charge() -> void:
	var ids := PackedInt64Array()
	var far := PackedFloat64Array()
	v._on_both(func() -> void:
		for id: int in v.kits._charging:
			if v._is_theirs(id) == v.theirs:
				ids.append(id)
				far.append(v.kits._charging[id]))
	core.charges(ids, far)


## Those of a side whom Kits.special() means, after the last tick.
func notable() -> PackedInt64Array:
	if v.duel.get_instance_id() != _duel or v.duel.tick != _tick:
		show(true)
	return core.notable(_seat())


## Flair._moving for all of a side.
func stir(dt: float) -> void:
	if v.duel.get_instance_id() != _duel or v.duel.tick != _tick:
		show(true)
	var left: PackedInt64Array = core.stir(_seat(), v.atk.swarm, dt, v.atk._time, v.lag / D.DT, Pix.step, v.atk.view)
	if left[0] == 1:
		v._shake = maxf(v._shake, 1.0)
	for id in left.slice(1):
		v.atk._moving(v.m.find(id), dt, minf(1.0, v.atk._room()))


func _seat() -> int:
	return 1 - v.seat if v.theirs else v.seat


func _dress(seat: int, kind: String, look: int) -> void:
	var name := kind if look == 0 else "%s_%d" % [kind, look + 1]
	var was := Rich.army
	Flair.dress(v.duel.sides[seat].who.id)
	if Rich.has(name):
		var cut := Rich._cut(name)
		if cut[0] != null:
			_wear.append([seat, kind, look, Rich.art(name)])
			core.dress(seat, kind, look, Rich._info[Rich.art(name)], cut[0].get_rid(), cut[3], Rich.grown(name), Rich.still(name) != null)
			if look == 0:
				core.stirs(seat, kind, _stirs(kind))
	Flair.dress(was)


## Puts all that both armies wear, and the particles, on one sheet. Whoever joins them later comes with his own.
func _pack() -> void:
	var atlas := Atlas.new()
	var pics := {}
	var by := {}
	for w: Array in _wear:
		by.get_or_add(w[3], []).append(w)
	for name: String in by:
		var img: Image = _pics[name] if _pics.has(name) else Rich.image(name + "_sheet.png")
		pics[name] = img
		if img == null:
			continue
		atlas.add(img, Vector2i.ONE * int(Rich._info[name].get("cell", 1)), func(x: int, y: int, across: int) -> void:
			var own: Texture2D = Rich._load(name + "_sheet.png")
			for w: Array in by[name]:
				if x < 0:
					core.pack(w[0], w[1], w[2], own.get_rid(), 0, 0, own.get_width() / int(Rich._info[name].get("cell", 1)))
				else:
					core.pack(w[0], w[1], w[2], atlas.texture.get_rid(), x, y, across))
	var swarms: Array = [v.atk.swarm, v._other.atk.swarm].filter(func(s: RefCounted) -> bool: return s != null)
	for name: String in CLOUDS if not swarms.is_empty() else []:
		var cell := int(Rich.fx_cell(name))
		atlas.add(Rich.image("fx/" + name + ".png"), Vector2i.ONE * cell, func(x: int, y: int, _across: int) -> void:
			for s: RefCounted in swarms:
				s.sheet(name, atlas.texture.get_rid() if x >= 0 else Rich.fx_tex(name).get_rid(), cell, maxi(0, x), maxi(0, y)))
	_pics = pics
	Rich.fresh.clear()
	atlas.make()
	for s: RefCounted in swarms + [core]:
		s.white(atlas.texture.get_rid(), atlas.white)
	_atlas = atlas


static func _stirs(kind: String) -> Dictionary:
	var way := Flair._way(kind)
	var out := {"charges": way[0], "way": way[2], "wheels": kind in Flair.WHEELS, "walker": kind in ["walker", "thunderer", "aegis"], "jets": kind == "cruiser", "fire": Rich.fx_row("dust", Flair._jet(kind, "fire"))}
	if Rich.has_point(kind, "jet_tip"):
		out.jet = Rich.point(kind, "jet_tip", 0.0) / Pix.T
	if way[1]:
		out.stack = Rich.point(kind, "stack_tip", 0.0) / Pix.T
	if Flair._jet(kind) != "":
		out.fuel = Rich.fx_row("dust", Flair._jet(kind))
	if way[2] == 1:
		out.under = Rich.fx_row("dust", "earth")
	return out


## After a frame: ellipses it had to make up of rectangles go on the sheet of all shapes.
func end() -> void:
	for x: Array in core.shapes():
		var spot := Pix.spot(Vector2i(x[0], x[1]), x[2])
		if spot.has_area():
			core.shape(x[0], x[1], x[2], Pix.sheet().get_rid(), spot)


## Whether bars are simple enough for it: none of energy, no icons.
func bars_too() -> bool:
	return not v.Settings.on("energy_bars") and not v.Settings.on("statuses")


func glow() -> void:
	core.glow(_seat(), Scent.BLOOD[v.sim.scent - 1])
