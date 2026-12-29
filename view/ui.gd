extends RefCounted
## Drawing kit for everything around the board: the colours, the pixel-art panels, buttons, slots
## and bars, and text. One UI pixel is P units, always a whole number of screen pixels, and every
## shape starts on one, so the HUD is as crisp as the troops. The bitmap letters are in font.gd.

const Letters := preload("res://view/font.gd")
const Sprites := preload("res://view/sprites.gd")

## Surface colours: one warm, dark brown scheme.
const BG := Color("2b2825")
const CARD := Color("3a3632")
const LINE := Color("4d4843")
const TRACK := Color("3b3733")
const EMPTY := Color("45403b")
const TEXT := Color("f2ede6")
const MUTED := Color("b8afa4")
const FAINT := Color("8a8177")
const PLATE := Color("4a4540")
const INK := Color("12100e") # outlines
const ACCENT := Color("4f46e5")
const GOOD := Color("059669")
const BAD := Color("dc2626")

## Effect colours of the kinds no pack file names, and of two abilities.
const COL := {
	"brute": Color("475569"), "basic": Color("64748b"), "fast": Color("f59e0b"), "tank": Color("334155"), "spitter": Color("65a30d"), "boss": Color("e11d48"),
	"glue": Color("f59e0b"), "flame": Color("ea580c"), "mortar": Color("d97706"), "lightning": Color("2563eb"), "laser": Color("dc2626"), "autogun": Color("64748b"), "briar": Color("ca8a04"), "stew": Color("d6a566"), "rocket": Color("ea5a47"), "repair": Color("2aa2c0"), "barricade": Color("c98426"),
	"stone": Color("78716c"), "hive": Color("e11d48"), "archer": Color("0d9488"), "sapper": Color("dc2626"),
}


# --- the pixel grid ---

static var P := 2.0 # HUD units per UI pixel
static var N := 2 # screen pixels per UI pixel
static var _sc := 1.0 # screen pixels per HUD unit


## Sizes a UI pixel for a window stretched by `stretch`: two screen pixels at 1280 by 720, more in
## a bigger window. Windows too small to read (headless runs) keep the plain layout.
static func fit(stretch: float) -> void:
	_sc = stretch if stretch > 0.4 else 1.0
	N = maxi(1, floori(2.0 * _sc + 0.34))
	P = N / _sc


static func snap(p: Vector2) -> Vector2:
	return (p * _sc).round() / _sc


## `r` with every edge on a whole screen pixel.
static func snapped_rect(r: Rect2) -> Rect2:
	var a := snap(r.position)
	return Rect2(a, snap(r.end) - a)


# --- boxes ---

const STEPS := [[], [1], [2, 1], [3, 1, 1], [4, 2, 1, 1]] # how far each row is cut in, by corner size


## A flat rectangle whose corners are cut in steps `c` UI pixels deep; `r` is already snapped.
static func _cut(ci: CanvasItem, r: Rect2, c: int, col: Color) -> void:
	var steps: Array = STEPS[clampi(c, 0, STEPS.size() - 1)]
	var k := steps.size()
	ci.draw_rect(Rect2(r.position + Vector2(0, k * P), r.size - Vector2(0, 2 * k * P)), col)
	for i in k:
		var wide: float = r.size.x - 2 * steps[i] * P
		ci.draw_rect(Rect2(r.position + Vector2(steps[i] * P, i * P), Vector2(wide, P)), col)
		ci.draw_rect(Rect2(r.position.x + steps[i] * P, r.end.y - (i + 1) * P, wide, P), col)


## The one box everything is made of: a hard shadow `drop` UI pixels down and right, a one-pixel
## `edge`, a flat `fill`, a light line along its top and a dark one `lip` pixels thick along its
## bottom. A negative `lip` turns the light round, for slots cut into a panel. Fills are opaque.
static func box(ci: CanvasItem, r: Rect2, fill: Color, c := 2, edge := INK, lip := 1, drop := 0) -> void:
	r = snapped_rect(r)
	if drop > 0:
		_cut(ci, Rect2(r.position + Vector2.ONE * drop * P, r.size), c, Color(0, 0, 0, 0.5))
	_cut(ci, r, c, edge)
	var inner := r.grow(-P)
	_cut(ci, inner, c - 1, fill)
	if lip == 0:
		return
	var hi := fill.lightened(0.14)
	var lo := fill.darkened(0.3)
	var steps: Array = STEPS[clampi(c - 1, 0, STEPS.size() - 1)]
	var top: float = (steps[0] if not steps.is_empty() else 0) * P
	ci.draw_rect(Rect2(inner.position + Vector2(top, 0), Vector2(inner.size.x - 2 * top, P)), hi if lip > 0 else lo)
	if lip < 0:
		return
	for i in lip:
		var cut: float = (steps[i] if i < steps.size() else 0) * P
		ci.draw_rect(Rect2(inner.position.x + cut, inner.end.y - (i + 1) * P, inner.size.x - 2 * cut, P), lo)


## A floating card.
static func panel(ci: CanvasItem, r: Rect2) -> void:
	box(ci, r, CARD, 3, INK, 1, 2)


## A button that stands out of the page: the accent one is the main action. `on` false greys it.
static func button(ci: CanvasItem, r: Rect2, label: String, main := false, hot := false, on := true, k := BODY) -> void:
	box(ci, r, button_fill(main, hot, on), 2, INK, 2 if on else 0, 2 if on else 0)
	text(ci, r.get_center() - Vector2(0, P if on else 0.0), label, k, Color.WHITE if main and on else TEXT if on else FAINT)


static func button_fill(main: bool, hot: bool, on := true) -> Color:
	var fill := ACCENT if main and on else CARD if on else CARD.lerp(EMPTY, 0.5)
	return fill.lightened(0.12) if hot and on else fill


## A place cut into a panel, for a picture or a unit; `edge` colours its rim when it is picked.
static func slot(ci: CanvasItem, r: Rect2, edge := INK, fill := EMPTY) -> void:
	box(ci, r, fill, 1, edge, -1)


## A small fitting on the console's steps: ink, the trim's colour, and that lighter.
const FINIAL := ["...#...", "..#o#..", "..#+#..", ".#oo+#.", ".#oo+#.", "..#+#..", ".#ooo#.", "#ooooo#", "#######"]


## One panel out of blocks that stand side by side on the bottom of the screen, left to right. A single outline goes
## over them all, stepped where a taller one ends, with a thin line of `trim` inside it and a finial on every step.
static func console(ci: CanvasItem, blocks: Array, trim: Color) -> void:
	var rects: Array = blocks.map(func(b: Rect2) -> Rect2: return snapped_rect(b))
	var last := rects.size() - 1
	# Whether each block stands higher than its neighbour on the left and on the right.
	var steps: Array = []
	for i in rects.size():
		steps.append([i > 0 and rects[i - 1].position.y > rects[i].position.y, i < last and rects[i + 1].position.y > rects[i].position.y])
	for i in rects.size():
		_shoulders(ci, rects[i], steps[i][0], steps[i][1], 3, INK)
	for i in rects.size():
		var r: Rect2 = rects[i]
		# The fill of a lower block runs on into the taller one, through its outline.
		var a: float = r.position.x + (P if steps[i][0] else -P if i > 0 else 0.0)
		var b: float = r.end.x - (P if steps[i][1] else -P if i < last else 0.0)
		var inner := Rect2(a, r.position.y + P, b - a, r.size.y - P)
		_shoulders(ci, inner, steps[i][0], steps[i][1], 2, CARD)
		var cut: float = STEPS[2][0] * P
		a += cut if steps[i][0] else 0.0
		b -= cut if steps[i][1] else 0.0
		ci.draw_rect(Rect2(a, inner.position.y, b - a, P), CARD.lightened(0.14))
		ci.draw_rect(Rect2(inner.position.x, r.end.y - P, inner.size.x, P), CARD.darkened(0.3))
	var line := trim.darkened(0.35)
	for i in rects.size():
		var r: Rect2 = rects[i]
		var y: float = r.position.y + 3 * P
		var a: float = r.position.x + (3 * P if steps[i][0] else -4 * P if i > 0 else 0.0)
		var b: float = r.end.x - (3 * P if steps[i][1] else -4 * P if i < last else 0.0)
		ci.draw_rect(Rect2(a, y, b - a, P), line)
	for i in rects.size():
		var r: Rect2 = rects[i]
		for side in 2:
			if not steps[i][side]:
				continue
			var x: float = r.position.x + 3 * P if side == 0 else r.end.x - 4 * P
			var foot: float = rects[i - 1 if side == 0 else i + 1].position.y + 3 * P
			ci.draw_rect(Rect2(x, r.position.y + 3 * P, P, foot - r.position.y - 3 * P), line)
			for y: float in [r.position.y + 3 * P, foot]:
				ci.draw_rect(Rect2(x - P, y - P, 3 * P, 3 * P), INK)
				ci.draw_rect(Rect2(x, y, P, P), trim.lightened(0.3))
			_finial(ci, Vector2(x - 3 * P + (P if side == 0 else -P), r.position.y - (FINIAL.size() - 1) * P), trim)


## A block with its upper corners cut in steps, each only where asked for.
static func _shoulders(ci: CanvasItem, r: Rect2, left: bool, right: bool, c: int, col: Color) -> void:
	var steps: Array = STEPS[c]
	for i in steps.size():
		var a: float = steps[i] * P if left else 0.0
		var b: float = steps[i] * P if right else 0.0
		ci.draw_rect(Rect2(r.position.x + a, r.position.y + i * P, r.size.x - a - b, P), col)
	ci.draw_rect(Rect2(r.position + Vector2(0, steps.size() * P), r.size - Vector2(0, steps.size() * P)), col)


static func _finial(ci: CanvasItem, at: Vector2, trim: Color) -> void:
	for y in FINIAL.size():
		for x in String(FINIAL[y]).length():
			var ch: String = FINIAL[y][x]
			if ch != ".":
				ci.draw_rect(Rect2(at + Vector2(x, y) * P, Vector2(P, P)), {"#": INK, "o": trim.darkened(0.25), "+": trim.lightened(0.3)}[ch])


## A flat bar filled to `k`, with a light top edge.
static func bar(ci: CanvasItem, r: Rect2, k: float, col: Color) -> void:
	r = snapped_rect(r)
	ci.draw_rect(r, INK)
	var full := Rect2(r.position, Vector2(clampf(snappedf(r.size.x * k, P), 0.0, r.size.x), r.size.y))
	if full.has_area():
		ci.draw_rect(full, col)
		ci.draw_rect(Rect2(full.position, Vector2(full.size.x, P)), col.lightened(0.35))


## An outline `P` thick with square corners.
static func frame(ci: CanvasItem, r: Rect2, col: Color) -> void:
	r = snapped_rect(r)
	for side: Rect2 in [Rect2(r.position, Vector2(r.size.x, P)), Rect2(r.position.x, r.end.y - P, r.size.x, P),
			Rect2(r.position.x, r.position.y + P, P, r.size.y - 2 * P), Rect2(r.end.x - P, r.position.y + P, P, r.size.y - 2 * P)]:
		ci.draw_rect(side, col)


# --- text ---

## Text sizes, in UI pixels per font pixel. TINY is its own smaller font, capitals and numbers only.
const TINY := 0.0
const BODY := 1.0
const HEAD := 1.5
## Write CHIP (in a mission COPPER or OIL) in a string where its icon should stand instead of a currency sign.
const CHIP := "◆"
const COPPER := "◇"
const OIL := "◈"
const INLINE := {CHIP: "icon_chip", COPPER: "icon_copper", OIL: "icon_fuel"}


## Screen pixels per font pixel for a text size.
static func _font_px(k: float) -> int:
	return N if k <= 0.0 else maxi(1, roundi(N * k))


## Screen pixels per art pixel for the icons inside a text.
static func _icon_px(k: float) -> int:
	return maxi(1, N / 2) if k <= 0.0 else _font_px(k)


static func text_w(s: String, k := BODY) -> float:
	var tiny := k <= 0.0
	var w := 0
	for ch in (s.to_upper() if tiny else s):
		if INLINE.has(ch):
			var t := Sprites.pixel(INLINE[ch])
			w += ((t.get_width() if t != null else 0) + 2) * _icon_px(k)
		else:
			w += Letters.step(tiny, ch) * _font_px(k)
	return maxf(0.0, w - _font_px(k)) / _sc


## Text in the bitmap font, its capitals centred vertically on `at`.
static func text(ci: CanvasItem, at: Vector2, s: String, k: float, col: Color, align := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	var tiny := k <= 0.0
	if align != HORIZONTAL_ALIGNMENT_LEFT:
		at.x -= text_w(s, k) / (2.0 if align == HORIZONTAL_ALIGNMENT_CENTER else 1.0)
	var n := _font_px(k) / _sc
	var font := Letters.glyphs(tiny)
	var pen := snap(at - Vector2(0, Letters.cap(tiny) * n / 2.0))
	for ch in (s.to_upper() if tiny else s):
		if INLINE.has(ch):
			var t := Sprites.pixel(INLINE[ch])
			var m := _icon_px(k) / _sc
			if t != null:
				var size := Vector2(t.get_size()) * m
				ci.draw_texture_rect(t, Rect2(snap(Vector2(pen.x, at.y - size.y / 2.0)), size), false, Color(1, 1, 1, col.a))
				pen.x += size.x
			pen.x += 2 * m
			continue
		if font.at.has(ch):
			var cell: Rect2 = font.at[ch]
			ci.draw_texture_rect_region(font.tex, Rect2(pen, cell.size * n), cell, col)
		pen.x += Letters.step(tiny, ch) * n


## Text straight over the game, with no box behind it: an ink outline all round keeps it readable on anything.
static func float_text(ci: CanvasItem, at: Vector2, s: String, k: float, col: Color, align := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	var tiny := k <= 0.0
	if align != HORIZONTAL_ALIGNMENT_LEFT:
		at.x -= text_w(s, k) / (2.0 if align == HORIZONTAL_ALIGNMENT_CENTER else 1.0)
	var n := _font_px(k) / _sc
	var rims := Letters.rims(tiny)
	var ink := Color(INK, col.a)
	var pen := snap(at - Vector2(0, Letters.cap(tiny) * n / 2.0)) - Vector2(n, n)
	for ch in (s.to_upper() if tiny else s):
		if INLINE.has(ch):
			var t := Sprites.pixel(INLINE[ch])
			var m := _icon_px(k) / _sc
			if t != null:
				var size := Vector2(t.get_size()) * m
				for off: Vector2 in [Vector2(-P, 0), Vector2(P, 0), Vector2(0, -P), Vector2(0, P)]:
					ci.draw_texture_rect(t, Rect2(snap(Vector2(pen.x + n, at.y - size.y / 2.0)) + off, size), false, ink)
				pen.x += size.x
			pen.x += 2 * m
			continue
		if rims.at.has(ch):
			var cell: Rect2 = rims.at[ch]
			ci.draw_texture_rect_region(rims.tex, Rect2(pen, cell.size * n), cell, ink)
		pen.x += Letters.step(tiny, ch) * n
	text(ci, at, s, k, col, HORIZONTAL_ALIGNMENT_LEFT)


## Screen pixels to a font pixel for text of size `k` on a board at zoom `scale`: that of the art there, so that words over
## a unit shrink and grow with it, but always a whole number, so that they stay sharp.
static func board_px(k: float, scale: float) -> int:
	return maxi(1, roundi(k * 3.0 * scale * _sc)) # 3 board units are an art pixel (Pix.T)


## Text on the board, as big as the art there.
static func text_sharp(ci: CanvasItem, at: Vector2, s: String, k: float, col: Color, scale: float, base: Transform2D) -> void:
	ci.draw_set_transform_matrix(base * Transform2D(0.0, Vector2.ONE / scale, 0.0, at))
	text(ci, Vector2.ZERO, s, board_px(k, scale) / float(N), col)
	ci.draw_set_transform_matrix(base)


const PROSE := 13 # the system font's size for whole sentences

static var _prose: SystemFont


## Whole sentences (tooltips) stay in the system font, which reads better that small.
static func prose_font() -> Font:
	if _prose == null:
		_prose = SystemFont.new()
		_prose.font_names = PackedStringArray(["Bahnschrift", "DIN Alternate", "Avenir Next", "Trebuchet MS", "Arial"])
		_prose.font_weight = 600
	return _prose


static func prose_w(s: String, size := PROSE) -> float:
	return prose_font().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


## A line of prose from its left end, centred vertically on `at`.
static func prose(ci: CanvasItem, at: Vector2, s: String, col: Color, size := PROSE) -> void:
	ci.draw_string(prose_font(), snap(at + Vector2(0, size * 0.36)), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


## `s` in lines of prose at most `w` wide.
static func lines_of(s: String, w: float, size := PROSE) -> Array:
	var out: Array = [""]
	for word in s.split(" "):
		var line: String = (out[-1] + " " + word).strip_edges()
		if prose_w(line, size) > w and out[-1] != "":
			out.append(word)
		else:
			out[-1] = line
	return out


## A tooltip about what is at `r`: a title and a few lines of prose, over it, or under it when there is no room.
static func tip(ci: CanvasItem, screen: Rect2, r: Rect2, title: String, body: String, wide := 380.0) -> void:
	var lines: Array = []
	for part: String in body.split("\n", false):
		lines.append_array(lines_of(part, wide))
	var w := text_w(title) + 28.0
	for l: String in lines:
		w = maxf(w, prose_w(l) + 28.0)
	var h := 36.0 + lines.size() * 19.0
	var y := r.position.y - h - 10
	if y < screen.position.y + 4:
		y = r.end.y + 10
	var at := Vector2(clampf(r.get_center().x - w / 2.0, screen.position.x + 8, screen.end.x - w - 8), y)
	box(ci, Rect2(at, Vector2(w, h)), CARD, 2, INK, 1, 2)
	text(ci, at + Vector2(14, 19), title, BODY, TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	for i in lines.size():
		prose(ci, at + Vector2(14, 41 + i * 19), lines[i], MUTED)
