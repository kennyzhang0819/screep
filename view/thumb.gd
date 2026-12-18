extends RefCounted
## A level's layout drawn small: its lane, portal, base and props, fitted into a box.
## The level select cards and the editor's lane share these.

const Ui := preload("res://view/ui.gd")
const Levels := preload("res://view/levels.gd")


## The lane through `pts` (cell centres, in pixels), `w` wide: a rim and a lighter fill with round
## joins, the way the board draws it.
static func lane(ci: CanvasItem, pts: PackedVector2Array, w: float, rim := Ui.DOT, fill := Ui.TRACK) -> void:
	if pts.is_empty():
		return
	for layer: Array in [[w, rim], [w - maxf(1.0, w * 0.05), fill]]:
		ci.draw_circle(pts[0], layer[0] / 2.0, layer[1], true, -1.0, true)
		for i in range(1, pts.size()):
			ci.draw_line(pts[i - 1], pts[i], layer[1], layer[0], true)
			ci.draw_circle(pts[i], layer[0] / 2.0, layer[1], true, -1.0, true)


## The portal end and the base end of a lane, `s` is one tile in pixels.
static func ends(ci: CanvasItem, start: Vector2, end: Vector2, s: float) -> void:
	ci.draw_circle(start, s * 0.42, Color(Ui.ACCENT, 0.18), true, -1.0, true)
	ci.draw_arc(start, s * 0.42, 0.0, TAU, 24, Ui.ACCENT, maxf(1.0, s * 0.08), true)
	ci.draw_circle(start, s * 0.14, Ui.ACCENT, true, -1.0, true)
	Ui.box(ci, Rect2(end - Vector2.ONE * s * 0.4, Vector2.ONE * s * 0.8), s * 0.2, Color("1e293b"), Ui.EDGE, maxf(1.0, s * 0.04))


## A squad map's rows fitted and centred in `box`: floor, rooms, the nest and the hive.
static func rows(ci: CanvasItem, rows: Array, box: Rect2) -> void:
	if rows.is_empty():
		return
	var w := String(rows[0]).length()
	var s := minf(box.size.x / w, box.size.y / rows.size())
	var at := box.get_center() - Vector2(w, rows.size()) * s / 2.0
	for y in rows.size():
		var row: String = rows[y]
		for x in w:
			var ch := row[x]
			if ch == "#":
				continue
			var cell := Rect2(at + Vector2(x, y) * s, Vector2(s, s))
			ci.draw_rect(cell.grow(0.3), Color(Ui.TEXT, 0.16) if ch >= "0" and ch <= "9" else Ui.TRACK)
	for y in rows.size():
		var row: String = rows[y]
		for x in w:
			var c := at + (Vector2(x, y) + Vector2(0.5, 0.5)) * s
			if row[x] == "N":
				ci.draw_circle(c, s * 1.2, Ui.BAD, true, -1.0, true)
			elif row[x] == "H":
				ci.draw_circle(c, s * 1.2, Color("f59e0b"), true, -1.0, true)


## The whole room fitted and centred in `box`.
static func draw(ci: CanvasItem, room: Dictionary, box: Rect2) -> void:
	var cells := Levels.cells(room.get("path", []))
	var area := Rect2i()
	var first := true
	for c in cells:
		area = Rect2i(c, Vector2i.ONE) if first else area.expand(c).expand(c + Vector2i.ONE)
		first = false
	for p: Array in room.get("props", []):
		var c := Vector2i(int(p[1]), int(p[2]))
		area = Rect2i(c, Vector2i.ONE) if first else area.expand(c).expand(c + Vector2i.ONE)
		first = false
	if first:
		return
	area = area.grow(1)
	var s := minf(box.size.x / area.size.x, box.size.y / area.size.y)
	var origin := box.get_center() - Vector2(area.size) * s / 2.0 - Vector2(area.position) * s
	var pts := PackedVector2Array()
	for c in Levels.corners(cells):
		pts.append(origin + (Vector2(c[0], c[1]) + Vector2(0.5, 0.5)) * s)
	# Brighter than on the board so the shape reads at this size.
	lane(ci, pts, s * 0.8, Ui.EDGE, Ui.FAINT.lerp(Ui.CARD, 0.35))
	for p: Array in room.get("props", []):
		Ui.emoji(ci, p[0], origin + (Vector2(p[1], p[2]) + Vector2(0.5, 0.5)) * s, s * 0.9)
	if not pts.is_empty():
		ends(ci, pts[0], pts[-1], s)
