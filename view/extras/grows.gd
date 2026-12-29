extends RefCounted
## Plants that grow from round to round (sim/rounds.gd): a flower with five petals, one for every step, on the plot of each and beside the
## bars of its units, who are bigger for every step as well (`_size` in view/squad_view.gd). A new petal opens as a round begins. View
## only; view/kits.gd calls the hooks, view/rounds_view.gd draws the plots.

const Pix := preload("res://view/pix.gd")
const Rich := preload("res://view/rich.gd")
const R := preload("res://sim/rounds_defs.gd")
const TILE := 48.0
const T := Pix.T
const INK := Color("1e1218")
const SLOT := Color("4a3a40") # a petal still to come
const ROSE := [Color("a63a6e"), Color("e0659c"), Color("ffabcb")]
const RIPE := [Color("c9603a"), Color("ff8fb8"), Color("fff0c8")] # all five
const HEART := [Color("b8741c"), Color("ffce4a"), Color("fff6cf")]
const LEAF := [Color("2f6b34"), Color("5fae48")]
const GHOST := Color("c9b2ff") # who has stood up once and will not again
const DROP := Color("76d6ff")
const OPEN := 0.9 # seconds a new petal takes
const SIZE := 1.05 # how much bigger each step makes a unit

var v: Node2D
var _time := 0.0


func clear() -> void:
	pass


func tick(dt: float) -> void:
	_time += dt
	if not Rich.on:
		return
	for u: Dictionary in v.sim.units: # those full grown shed some gold
		if u.get("grown", 0) >= R.ripe() and u.hp > 0.0 and v._on_screen(u) and randf() < 0.7 * dt * minf(1.0, v.atk._room()):
			v.atk.dust(v.px(v._unit_drawn(u)), "gold", 1, 24.0, {"life": 0.9, "lift": -50.0, "wide": v._unit_dims(u).x * 0.4})


## Somebody full grown stands up again: petals fly up round it, on top of what view/flair.gd shows of any raising.
func event(e: Dictionary) -> bool:
	if e.type == "raise" and "town" in v.sim:
		var at: Vector2 = v.px(e.pos)
		v.fx.ring(at, GHOST, 6.0, TILE * 1.5, 0.5, 4.0)
		if Rich.on:
			v.atk.dust(at + Vector2(0, TILE * 0.3), "purple", 14, 130.0, {"life": 0.8, "lift": -120.0, "g": 120.0, "wide": TILE * 0.4})
			v.atk.dust(at + Vector2(0, TILE * 0.3), "pink", 10, 110.0, {"life": 0.9, "lift": -140.0, "g": 120.0, "wide": TILE * 0.4})
	return false


func draw_zone(_ci: CanvasItem, _z: Dictionary) -> bool:
	return false


func draw_floor(_ci: CanvasItem) -> void:
	pass


func draw_over(_ci: CanvasItem) -> void:
	pass


## Beside the bars of whoever grows, in a fight: while one builds, its plot shows it.
func draw_air(ci: CanvasItem) -> void:
	if not "town" in v.sim or "phase" in v and v.phase == "build" or not v.kits.marks():
		return
	for u: Dictionary in v.sim.units:
		if not u.has("grown") or u.hp <= 0.0 or u.grown <= 0 or not v._on_screen(u):
			continue
		var d: Vector2 = v._unit_dims(u)
		var top: Vector2 = v.px(v._unit_drawn(u)) - Vector2(0, d.y * (v._size(u) - 0.5) + 2 * T + Rich.head(u.kind))
		flower(ci, top + Vector2(maxf(10 * T, d.x * 0.7) * 0.5 + 6 * T, -T), u.grown, false, 1.0, Color(Color(0.72, 0.66, 1.0) if u.has("raised") else Color.WHITE, v._bar_seen))


func on_card(u: Dictionary) -> Array:
	if u.get("grown", 0) <= 0 or not "town" in v.sim:
		return []
	var more := "+%d%%" % roundi(R.lush(u.grown) * 100.0)
	return [v.card._fx("Grown", "%s health and damage: kept for %d of %d rounds." % [more, u.grown, R.ripe()], 1, -1.0, more)]


static var _drawn := {} # [petals, big] -> picture


## A flower with `n` of its petals open, its middle at `at`. `s` stretches it for a moment.
static func flower(ci: CanvasItem, at: Vector2, n: int, big := true, s := 1.0, tint := Color.WHITE) -> void:
	var pic := picture(n, big)
	var size: Vector2 = pic.get_size() * T * s
	ci.draw_texture_rect(pic, Rect2(Pix.snap(at - size / 2.0), size), false, tint)


static func picture(n: int, big: bool) -> Texture2D:
	var key := [n, big]
	if not _drawn.has(key):
		_drawn[key] = _draw_flower(n, big)
	return _drawn[key]


static func _draw_flower(n: int, big: bool) -> ImageTexture:
	var wide := 21 if big else 11
	var mid := Vector2(wide - 1, wide - 1) / 2.0
	var far := 5.4 if big else 2.7 # from the middle to the middle of a petal
	var r := 3.4 if big else 1.75
	var img := Image.create_empty(wide, wide, false, Image.FORMAT_RGBA8)
	var ripe := R.ripe()
	var col: Array = RIPE if n >= ripe else ROSE
	for y in wide: # which petal a pixel is in, its shade, and an outline round them all
		for x in wide:
			var p := Vector2(x, y) - mid
			var near_by := 99.0
			var whose := -1
			for i in ripe:
				var gap := p.distance_to(Vector2.from_angle(-PI / 2.0 + i * TAU / ripe) * far)
				if gap < near_by:
					near_by = gap
					whose = i
			var heart := p.length() - (2.7 if big else 1.3)
			if heart <= 0.0:
				img.set_pixel(x, y, HEART[2 if p.x + p.y < (-1.4 if big else -0.6) else 1 if p.y < 1.6 else 0])
			elif near_by <= r:
				var petal := Vector2.from_angle(-PI / 2.0 + whose * TAU / ripe) * far
				var light := (p - petal).dot(Vector2(-0.6, -0.8)) / r
				img.set_pixel(x, y, SLOT.lightened(0.08 if light > 0.2 else 0.0) if whose >= n else col[2 if light > 0.35 else 1 if light > -0.45 else 0])
				if big and heart < 1.2:
					img.set_pixel(x, y, (SLOT if whose >= n else col[0]).darkened(0.25))
			elif near_by <= r + 1.1 or heart <= 1.1:
				img.set_pixel(x, y, INK)
	return ImageTexture.create_from_image(img)


## The drop of whoever tends it: this one grows a step more.
static func drop(ci: CanvasItem, at: Vector2, time: float) -> void:
	var y := roundf(sin(time * 3.0)) * T
	for w: Array in [[1.0, INK], [0.0, DROP]]:
		var c := at + Vector2(0, y)
		Pix.disc(ci, c + Vector2(0, T), (3.0 + w[0]) * T, w[1])
		for i in 4:
			var half: float = (2.6 - i * 0.8 + w[0]) * T
			ci.draw_rect(Rect2(Pix.snap(c + Vector2(-half, (-2.0 - i - w[0]) * T)), Vector2(half * 2.0, T * (1.0 + w[0]))), w[1])
	Pix.dot(ci, at + Vector2(-T, y + T), 1, Color.WHITE)


## The flower of a plot; `since` are the seconds since its last petal came, INF for long ago, and `by` how many came then.
static func plot(ci: CanvasItem, at: Vector2, n: int, since: float, by: int, tended: bool, time: float, seen := 1.0) -> void:
	var tint := Color(1, 1, 1, seen)
	if since >= OPEN:
		flower(ci, at, n, true, 1.0, tint)
	else: # it draws itself together, then throws the petal open
		var k := since / OPEN
		var s := 1.0 - 0.3 * sin(minf(1.0, k / 0.35) * PI / 2.0) if k < 0.35 else 1.0 + 0.75 * pow(1.0 - (k - 0.35) / 0.65, 2.0)
		flower(ci, at, n - by if k < 0.35 else n, true, s, tint)
		if k >= 0.35:
			var out := (k - 0.35) / 0.65
			Pix.ring(ci, at, (9.0 + 15.0 * out) * T, Color(HEART[2], (1.0 - out) * seen), 2)
			for i in 5 + by * 3:
				var way := Vector2.from_angle(i * 2.4)
				Pix.dot(ci, at + way * (9.0 + 14.0 * sqrt(out)) * T + Vector2(0, 10.0 * out * out * T), 2 if out < 0.5 else 1, Color(ROSE[2] if i % 2 else HEART[1], (1.0 - out) * seen))
	if tended:
		drop(ci, at + Vector2(13, -7) * T, time)
