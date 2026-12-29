extends RefCounted
## Pixel-art shapes for the squad board. One art pixel is T board units (TILE / 16), so a ring, a
## spark or a floor tile has the same pixel size as the troops. A shape's art pixels are counted
## from its own place, never from a grid the whole board shares: it keeps its look and glides as it
## moves. Places are rounded only to the screen's own pixels (`step`).

const T := 3.0
const OVAL := -1

static var step := 1.0 # board units per screen pixel; the view sets it
static var _shapes := {} # Vector4i(width, height, corner or OVAL, 1 for an outline) -> its rectangles
static var _drawn := {} # the same key -> how often it was drawn, then its place on the sheet, or -1 when it has none
static var brush: RefCounted # RustBrush, if the library is there: it draws lines, polygons and ellipses as they are drawn here
const WORTH := 6 # a shape drawn this often goes on the sheet as one picture instead of a pile of rectangles


## `p` on a whole screen pixel. The cut is off the half, so two parts of one body that sit half a
## pixel apart always round the same way and never jitter against each other.
static func snap(p: Vector2) -> Vector2:
	return (p / step + Vector2(0.25, 0.25)).floor() * step


## An n by n block of art pixels centred on `p`.
static func dot(ci: CanvasItem, p: Vector2, n: int, col: Color) -> void:
	n = maxi(1, n)
	ci.draw_rect(Rect2(snap(p - Vector2.ONE * n * T / 2.0), Vector2.ONE * n * T), col)


## A line `w` art pixels thick from `a` to `b`, in even steps of at most one art pixel. Both ends
## sit exactly on their points, so it follows whatever moves them.
static func line(ci: CanvasItem, a: Vector2, b: Vector2, col: Color, w := 1) -> void:
	if brush != null:
		brush.line(ci.get_canvas_item(), a, b, col, w, step)
		return
	a = snap(a)
	var d := (b - a) / T
	var flat := absf(d.x) >= absf(d.y)
	var run := absf(d.x if flat else d.y)
	var rise := absf(d.y if flat else d.x)
	if run > 4000.0:
		return
	var dir := Vector2(-1.0 if d.x < 0.0 else 1.0, -1.0 if d.y < 0.0 else 1.0) * T
	var steps := ceili(rise - 0.01)
	for j in steps + 1:
		var from := (j - 0.5) / steps * run if j > 0 else -0.5
		var to := (j + 0.5) / steps * run if j < steps else run + 0.5
		var off := j * rise / steps if steps > 0 else 0.0
		var p := Vector2(from, off - w * 0.5) if flat else Vector2(off - w * 0.5, from)
		var q := Vector2(to, off + w * 0.5) if flat else Vector2(off + w * 0.5, to)
		ci.draw_rect(Rect2(a + p * dir, (q - p) * dir).abs(), col)


static func polyline(ci: CanvasItem, pts: PackedVector2Array, col: Color, w := 1) -> void:
	for i in pts.size() - 1:
		line(ci, pts[i], pts[i + 1], col, w)


## A filled ellipse centred on `c`: a whole, even number of art pixels across, so it lines up with
## the body it is centred on. `exact` stretches it to its true size, for shapes that grow or fly.
static func oval(ci: CanvasItem, c: Vector2, rx: float, ry: float, col: Color, exact := false) -> void:
	_oval(ci, c, rx, ry, col, false, exact)


static func disc(ci: CanvasItem, c: Vector2, r: float, col: Color, exact := false) -> void:
	_oval(ci, c, r, r, col, false, exact)


## A circle's (or, with `squash` < 1, a flat ellipse's) outline, `w` art pixels thick.
static func ring(ci: CanvasItem, c: Vector2, r: float, col: Color, w := 1, squash := 1.0, exact := false) -> void:
	for i in maxi(1, w):
		var rr := r - i * T
		if rr < T * 0.5:
			break
		_oval(ci, c, rr, rr * squash, col, true, exact)


static func _oval(ci: CanvasItem, c: Vector2, rx: float, ry: float, col: Color, hollow: bool, exact: bool) -> void:
	var size := Vector2(maxf(rx, T * 0.5), maxf(ry, T * 0.5)) * 2.0
	if exact:
		var n := Vector2i((size / T).round())
		_stamp_shape(ci, n, OVAL, hollow, c - size / 2.0, size / Vector2(n), col)
	else:
		var n := Vector2i((size / (2.0 * T)).round().max(Vector2.ONE)) * 2
		_stamp_shape(ci, n, OVAL, hollow, snap(c - Vector2(n) * T / 2.0), Vector2(T, T), col)


## A rectangle with stepped corners `rad` art pixels deep.
static func box(ci: CanvasItem, r: Rect2, rad: int, col: Color) -> void:
	_box(ci, r, rad, col, false)


static func box_line(ci: CanvasItem, r: Rect2, rad: int, col: Color, w := 1) -> void:
	for i in maxi(1, w):
		_box(ci, r.grow(-i * T), maxi(0, rad - i), col, true)


static func _box(ci: CanvasItem, r: Rect2, rad: int, col: Color, hollow: bool) -> void:
	var n := Vector2i((r.size / T).round())
	if n.x > 0 and n.y > 0:
		_stamp_shape(ci, n, rad, hollow, snap(r.position), r.size / Vector2(n), col)


## Part of a circle's outline, from angle `a0` through `sweep` radians, one block per step.
static func arc(ci: CanvasItem, c: Vector2, r: float, a0: float, sweep: float, col: Color, n := 1) -> void:
	if brush != null:
		brush.arc(ci.get_canvas_item(), c, r, a0, sweep, col, n, step)
		return
	c = snap(c)
	var seen := {}
	var steps := maxi(4, ceili(absf(sweep) * r / T * 1.5))
	for i in steps + 1:
		var p := (Vector2.from_angle(a0 + sweep * i / steps) * r / T - Vector2.ONE * n / 2.0).round()
		if not seen.has(p):
			seen[p] = true
			ci.draw_rect(Rect2(c + p * T, Vector2.ONE * n * T), col)


## A convex polygon filled row by row, its art pixels counted from the first corner.
static func poly(ci: CanvasItem, pts: PackedVector2Array, col: Color) -> void:
	if pts.size() < 3:
		return
	if brush != null:
		brush.poly(ci.get_canvas_item(), pts, col, step)
		return
	var o := snap(pts[0])
	var lo := INF
	var hi := -INF
	for p in pts:
		lo = minf(lo, (p.y - o.y) / T)
		hi = maxf(hi, (p.y - o.y) / T)
	if hi - lo > 2000.0:
		return
	var rows: Array = []
	for y in range(floori(lo), ceili(hi)):
		var yc := y + 0.5
		var x0 := INF
		var x1 := -INF
		for i in pts.size():
			var a := (pts[i] - o) / T
			var b := (pts[(i + 1) % pts.size()] - o) / T
			if (a.y <= yc and b.y > yc) or (b.y <= yc and a.y > yc):
				var x := a.x + (yc - a.y) / (b.y - a.y) * (b.x - a.x)
				x0 = minf(x0, x)
				x1 = maxf(x1, x)
		if x0 < x1:
			var s0 := roundi(x0)
			var s1 := maxi(roundi(x1), s0 + 1)
			rows.append([y, s0, s1])
	_stamp(ci, _fill(rows), o, Vector2(T, T), col)


## A triangle pointing along `angle` from its base at `p`.
static func tri(ci: CanvasItem, p: Vector2, angle: float, width: float, length: float, col: Color) -> void:
	if length < T * 0.5:
		return
	var d := Vector2.from_angle(angle)
	var n := d.orthogonal() * maxf(width, T) * 0.5
	poly(ci, PackedVector2Array([p + n, p + d * length, p - n]), col)


# --- shapes as rectangles of art pixels, counted from their top left corner ---

static func _stamp(ci: CanvasItem, rects: Array, at: Vector2, unit: Vector2, col: Color) -> void:
	for r: Rect2 in rects:
		ci.draw_rect(Rect2(at + r.position * unit, r.size * unit), col)


static func _stamp_shape(ci: CanvasItem, n: Vector2i, rad: int, hollow: bool, at: Vector2, unit: Vector2, col: Color) -> void:
	var key := Vector4i(n.x, n.y, rad, int(hollow))
	var seen: Variant = _drawn.get(key, 0)
	if seen is Rect2:
		ci.draw_texture_rect_region(_sheet, Rect2(at, Vector2(n) * unit), seen, col)
		return
	var rects := _shape(n, rad, hollow)
	if rects.size() > 2 and seen >= 0:
		_drawn[key] = seen + 1
		if seen + 1 >= WORTH:
			_keep(key, rects, n)
	if rad == OVAL and brush != null:
		brush.oval(ci.get_canvas_item(), n, hollow, at, unit, col)
		return
	_stamp(ci, rects, at, unit, col)


## Where an ellipse is on the sheet, put there if it was not; an empty place if there is no room for it.
static func spot(n: Vector2i, hollow: bool) -> Rect2:
	var key := Vector4i(n.x, n.y, OVAL, int(hollow))
	if not _drawn.get(key, 0) is Rect2:
		_keep(key, _shape(n, OVAL, hollow), n)
	return _drawn[key] if _drawn[key] is Rect2 else Rect2()


static func sheet() -> CanvasTexture:
	return _sheet


const SHEET := 512
static var _sheet: CanvasTexture # every shape worth keeping, white, on one sheet so they are drawn in one go
static var _sheet_img: Image
static var _pen := Vector2i.ONE # where the next one goes, in rows as tall as their tallest
static var _row := 0


## Puts a shape on the sheet; one there is no room for stays rectangles.
static func _keep(key: Vector4i, rects: Array, n: Vector2i) -> void:
	if _sheet == null:
		_sheet_img = Image.create(SHEET, SHEET, false, Image.FORMAT_RGBA8)
		_sheet_img.fill(Color(1, 1, 1, 0))
		_sheet = CanvasTexture.new()
		_sheet.diffuse_texture = ImageTexture.create_from_image(_sheet_img)
		_sheet.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _pen.x + n.x + 1 > SHEET:
		_pen = Vector2i(1, _pen.y + _row + 1)
		_row = 0
	if n.x > SHEET / 4 or n.y > SHEET / 4 or _pen.y + n.y + 1 > SHEET:
		_drawn[key] = -1
		return
	for r: Rect2 in rects:
		_sheet_img.fill_rect(Rect2i(Vector2i(r.position) + _pen, Vector2i(r.size)), Color.WHITE)
	(_sheet.diffuse_texture as ImageTexture).update(_sheet_img)
	_drawn[key] = Rect2(_pen, n)
	_pen.x += n.x + 1
	_row = maxi(_row, n.y)


## An ellipse (`rad` OVAL) or a rectangle with stepped corners, `n` art pixels across and down.
static func _shape(n: Vector2i, rad: int, hollow: bool) -> Array:
	var key := Vector4i(n.x, n.y, rad, int(hollow))
	if not _shapes.has(key):
		var rows := _oval_rows(n) if rad == OVAL else _box_rows(n, rad)
		_shapes[key] = _edge(rows) if hollow else _fill(rows)
	return _shapes[key]


## Rows of an ellipse: [y, x0, x1], x1 exclusive.
static func _oval_rows(n: Vector2i) -> Array:
	var out: Array = []
	for y in n.y:
		var v := (y + 0.5) * 2.0 / n.y - 1.0
		var side := mini(roundi(n.x * 0.5 * (1.0 - sqrt(1.0 - v * v))), (n.x - 1) / 2)
		out.append([y, side, n.x - side])
	return out


static func _box_rows(n: Vector2i, rad: int) -> Array:
	var steps: Array = [[], [1], [2, 1], [3, 1, 1], [4, 2, 1, 1]][rad] if rad <= 4 else []
	if rad > 4:
		for k in rad:
			steps.append(rad - roundi(sqrt(float(rad * rad) - pow(rad - k - 0.5, 2.0))))
	var out: Array = []
	for y in n.y:
		var k := mini(y, n.y - 1 - y)
		var inset: int = steps[k] if k < steps.size() and n.y > 2 * k else 0
		out.append([y, inset, n.x - inset])
	return out


## Every row, with rows of the same span merged into one rectangle.
static func _fill(rows: Array) -> Array:
	var out: Array = []
	var i := 0
	while i < rows.size():
		var j := i
		while j + 1 < rows.size() and rows[j + 1][1] == rows[i][1] and rows[j + 1][2] == rows[i][2] and rows[j + 1][0] == rows[j][0] + 1:
			j += 1
		out.append(Rect2(rows[i][1], rows[i][0], rows[i][2] - rows[i][1], j - i + 1))
		i = j + 1
	return out


## The edge one art pixel thick: each row minus the part whose neighbours are inside.
static func _edge(rows: Array) -> Array:
	var out: Array = []
	for i in rows.size():
		var y: int = rows[i][0]
		var x0: int = rows[i][1]
		var x1: int = rows[i][2]
		var inner := Vector2i(x1, x0)
		if i > 0 and i < rows.size() - 1:
			inner = Vector2i(maxi(x0, maxi(rows[i - 1][1], rows[i + 1][1])) + 1, mini(x1, mini(rows[i - 1][2], rows[i + 1][2])) - 1)
		if inner.y <= inner.x:
			out.append(Rect2(x0, y, x1 - x0, 1))
		else:
			out.append(Rect2(x0, y, inner.x - x0, 1))
			out.append(Rect2(inner.y, y, x1 - inner.y, 1))
	return out
