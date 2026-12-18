extends RefCounted
## Pixel-art shapes for the squad board. One art pixel is T board units (TILE / 16), and every
## shape here is built from whole art pixels on one grid shared with the sprites, so a ring, a
## spark or a floor tile has the same pixel size as the troops. Shapes are rows of spans: a fill
## draws each row once, an outline draws each row minus the part whose neighbours are inside.

const T := 3.0


static func snap(p: Vector2) -> Vector2:
	return (p / T).round() * T


## An n by n block of art pixels centred on `p`.
static func dot(ci: CanvasItem, p: Vector2, n: int, col: Color) -> void:
	n = maxi(1, n)
	ci.draw_rect(Rect2(snap(p - Vector2.ONE * n * T / 2.0), Vector2.ONE * n * T), col)


## A rectangle in board units, snapped outward to the grid.
static func rect(ci: CanvasItem, r: Rect2, col: Color) -> void:
	var a := (r.position / T).round()
	var b := (r.end / T).round()
	if b.x > a.x and b.y > a.y:
		ci.draw_rect(Rect2(a * T, (b - a) * T), col)


## A line `w` art pixels thick, stepped like Bresenham's.
static func line(ci: CanvasItem, a: Vector2, b: Vector2, col: Color, w := 1) -> void:
	var p0 := Vector2i((a / T).floor())
	var p1 := Vector2i((b / T).floor())
	var dx := absi(p1.x - p0.x)
	var dy := -absi(p1.y - p0.y)
	if dx - dy > 4000:
		return
	var sx := 1 if p0.x < p1.x else -1
	var sy := 1 if p0.y < p1.y else -1
	var horiz := dx >= -dy
	var err := dx + dy
	var x := p0.x
	var y := p0.y
	var start := p0
	var off := (w - 1) / 2
	while true:
		var done := x == p1.x and y == p1.y
		var nx := x
		var ny := y
		if not done:
			var e2 := 2 * err
			if e2 >= dy:
				err += dy
				nx += sx
			if e2 <= dx:
				err += dx
				ny += sy
		# A run ends where the line steps across its minor axis.
		if done or (horiz and ny != y) or (not horiz and nx != x):
			var lo := Vector2(mini(start.x, x), mini(start.y, y))
			var size := Vector2(absi(x - start.x) + 1, absi(y - start.y) + 1)
			if horiz:
				lo.y -= off
				size.y = w
			else:
				lo.x -= off
				size.x = w
			ci.draw_rect(Rect2(lo * T, size * T), col)
			start = Vector2i(nx, ny)
		if done:
			break
		x = nx
		y = ny


static func polyline(ci: CanvasItem, pts: PackedVector2Array, col: Color, w := 1) -> void:
	for i in pts.size() - 1:
		line(ci, pts[i], pts[i + 1], col, w)


## Rows of an ellipse: [y, x0, x1] in art pixels, x1 exclusive.
static func _oval_rows(c: Vector2, rx: float, ry: float) -> Array:
	var cx := c.x / T
	var cy := c.y / T
	var ax := maxf(rx / T, 0.5)
	var ay := maxf(ry / T, 0.5)
	var out: Array = []
	for y in range(floori(cy - ay), ceili(cy + ay) + 1):
		var dy := (y + 0.5 - cy) / ay
		if absf(dy) > 1.0:
			continue
		var half := ax * sqrt(1.0 - dy * dy)
		var x0 := roundi(cx - half)
		var x1 := roundi(cx + half)
		if x1 <= x0:
			x0 = floori(cx)
			x1 = x0 + 1
		out.append([y, x0, x1])
	return out


## Rows of a rectangle with stepped corners `rad` art pixels deep.
static func _box_rows(r: Rect2, rad: int) -> Array:
	var a := Vector2i((r.position / T).round())
	var b := Vector2i((r.end / T).round())
	var steps: Array = [[], [1], [2, 1], [3, 1, 1], [4, 2, 1, 1]][rad] if rad <= 4 else []
	if rad > 4:
		for k in rad:
			steps.append(rad - roundi(sqrt(float(rad * rad) - pow(rad - k - 0.5, 2.0))))
	var out: Array = []
	var h := b.y - a.y
	for y in range(a.y, b.y):
		var k := mini(y - a.y, b.y - 1 - y)
		var inset: int = steps[k] if k < steps.size() and h > 2 * k else 0
		out.append([y, a.x + inset, b.x - inset])
	return out


static func _fill(ci: CanvasItem, rows: Array, col: Color) -> void:
	# Rows with the same span are merged into one rectangle.
	var i := 0
	while i < rows.size():
		var j := i
		while j + 1 < rows.size() and rows[j + 1][1] == rows[i][1] and rows[j + 1][2] == rows[i][2] and rows[j + 1][0] == rows[j][0] + 1:
			j += 1
		ci.draw_rect(Rect2(Vector2(rows[i][1], rows[i][0]) * T, Vector2(rows[i][2] - rows[i][1], j - i + 1) * T), col)
		i = j + 1


## The 1 art pixel edge of a shape given by its rows.
static func _edge(ci: CanvasItem, rows: Array, col: Color) -> void:
	for i in rows.size():
		var y: int = rows[i][0]
		var x0: int = rows[i][1]
		var x1: int = rows[i][2]
		var inner := Vector2i(x1, x0)
		if i > 0 and i < rows.size() - 1 and rows[i - 1][0] == y - 1 and rows[i + 1][0] == y + 1:
			inner = Vector2i(maxi(x0, maxi(rows[i - 1][1], rows[i + 1][1])) + 1, mini(x1, mini(rows[i - 1][2], rows[i + 1][2])) - 1)
		if inner.y <= inner.x:
			ci.draw_rect(Rect2(Vector2(x0, y) * T, Vector2(x1 - x0, 1) * T), col)
		else:
			ci.draw_rect(Rect2(Vector2(x0, y) * T, Vector2(inner.x - x0, 1) * T), col)
			ci.draw_rect(Rect2(Vector2(inner.y, y) * T, Vector2(x1 - inner.y, 1) * T), col)


static func disc(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	_fill(ci, _oval_rows(c, r, r), col)


static func oval(ci: CanvasItem, c: Vector2, rx: float, ry: float, col: Color) -> void:
	_fill(ci, _oval_rows(c, rx, ry), col)


## A circle's (or, with `squash` < 1, a flat ellipse's) outline, `w` art pixels thick.
static func ring(ci: CanvasItem, c: Vector2, r: float, col: Color, w := 1, squash := 1.0) -> void:
	for k in maxi(1, w):
		var rr := r - k * T
		if rr < T * 0.5:
			break
		_edge(ci, _oval_rows(c, rr, rr * squash), col)


static func box(ci: CanvasItem, r: Rect2, rad: int, col: Color) -> void:
	_fill(ci, _box_rows(r, rad), col)


static func box_line(ci: CanvasItem, r: Rect2, rad: int, col: Color, w := 1) -> void:
	for k in maxi(1, w):
		_edge(ci, _box_rows(r.grow(-k * T), maxi(0, rad - k)), col)


## Part of a circle's outline, from angle `a0` through `sweep` radians, one block per step.
static func arc(ci: CanvasItem, c: Vector2, r: float, a0: float, sweep: float, col: Color, n := 1) -> void:
	var seen := {}
	var steps := maxi(4, ceili(absf(sweep) * r / T * 1.5))
	for i in steps + 1:
		var p := snap(c + Vector2.from_angle(a0 + sweep * i / steps) * r)
		if not seen.has(p):
			seen[p] = true
			ci.draw_rect(Rect2(p - Vector2.ONE * floorf(n / 2.0) * T, Vector2.ONE * n * T), col)


## A convex polygon filled row by row.
static func poly(ci: CanvasItem, pts: PackedVector2Array, col: Color) -> void:
	if pts.size() < 3:
		return
	var lo := INF
	var hi := -INF
	for p in pts:
		lo = minf(lo, p.y / T)
		hi = maxf(hi, p.y / T)
	if hi - lo > 2000.0:
		return
	var rows: Array = []
	for y in range(floori(lo), ceili(hi)):
		var yc := y + 0.5
		var x0 := INF
		var x1 := -INF
		for i in pts.size():
			var a := pts[i] / T
			var b := pts[(i + 1) % pts.size()] / T
			if (a.y <= yc and b.y > yc) or (b.y <= yc and a.y > yc):
				var x := a.x + (yc - a.y) / (b.y - a.y) * (b.x - a.x)
				x0 = minf(x0, x)
				x1 = maxf(x1, x)
		if x0 < x1:
			var s0 := roundi(x0)
			var s1 := maxi(roundi(x1), s0 + 1)
			rows.append([y, s0, s1])
	_fill(ci, rows, col)


## A triangle pointing along `angle` from its base at `p`.
static func tri(ci: CanvasItem, p: Vector2, angle: float, width: float, length: float, col: Color) -> void:
	if length < T * 0.5:
		return
	var d := Vector2.from_angle(angle)
	var n := d.orthogonal() * maxf(width, T) * 0.5
	poly(ci, PackedVector2Array([p + n, p + d * length, p - n]), col)
