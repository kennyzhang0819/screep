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
const DONE := -1
const THEIRS := 100000 # structures of the other side are numbered from here on

static var off := "draw=scripts" in OS.get_cmdline_user_args() # for comparing

var core: RefCounted # RustPaint
var v: Node2D # the view
var _duel := 0 # the instance id of the fight whose units it was shown last: it is not to be kept alive
var _tick := -1 # and at which tick
var _hidden := PackedInt64Array() # who hides, where the library does not know
var _armies: Array = [] # as whom both sides were dressed


## One for `view`, or nothing if the scripts have to draw.
static func of(view: Node2D) -> RefCounted:
	Native.why_not()
	if not Rich.on or not ClassDB.class_exists("RustPaint"):
		return null
	var out := new()
	out.v = view
	out.core = ClassDB.instantiate("RustPaint")
	view.anim.painter = out.core
	view._other.anim.painter = out.core
	view.anim.seat = view.seat
	view._other.anim.seat = 1 - view.seat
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
		if armies != _armies:
			core.undress()
			_armies = armies
	_tick = v.duel.tick
	_tell(stepped)
	var new: PackedStringArray = core.strangers()
	if not new.is_empty():
		for kind in new:
			_meet(kind)
		_tell(stepped)


func _tell(stepped: bool) -> void:
	_hidden.clear()
	if v.duel.get("core") is RefCounted:
		v.duel.core.show(core, stepped)
	else:
		for i in 2:
			var s: RefCounted = v.duel.sides[i]
			core.take(i, s.units, stepped)
			for u: Dictionary in s.units:
				if s.hidden(u):
					_hidden.append(u.id)


## What of a kind the picture needs to know.
func _meet(kind: String) -> void:
	var s := D.stats(kind)
	var moded := D.stats(kind, true)
	var p: Dictionary = s.get("passive", {})
	var more := {"under": p.get("under", false), "s_under": moded.get("passive", {}).get("under", false), "noted": v.kits.notes(kind)}
	if s.has("mode"):
		more.mode_time = s.mode.time
		more.plated = not s.mode.name in v.NO_PLATE
	if p.has("rise"):
		more.merge({"steps": Late.steps(p.rise), "looks": int(p.rise.get("looks", 1)), "hot": p.rise.get("rate", false)})
	if p.has("lays"):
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


func _seat() -> int:
	return 1 - v.seat if v.theirs else v.seat


func _dress(seat: int, kind: String, look: int) -> void:
	var name := kind if look == 0 else "%s_%d" % [kind, look + 1]
	var was := Rich.army
	Flair.dress(v.duel.sides[seat].who.id)
	if Rich.has(name):
		var cut := Rich._cut(name)
		if cut[0] != null:
			core.dress(seat, kind, look, Rich._info[Rich.art(name)], cut[0].get_rid(), cut[3], Rich.grown(name), Rich.still(name) != null)
	Flair.dress(was)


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
