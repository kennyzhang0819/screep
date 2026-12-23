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
	"glue": Color("f59e0b"), "flame": Color("ea580c"), "mortar": Color("d97706"), "lightning": Color("2563eb"), "laser": Color("dc2626"), "autogun": Color("64748b"), "briar": Color("ca8a04"), "stew": Color("d6a566"),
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
## Write CHIP in a string where its icon should stand instead of a currency sign.
const CHIP := "◆"
const INLINE := {CHIP: "icon_chip"}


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


## Text drawn at the size it will appear on screen under a board `scale`, so zooming in keeps it sharp.
static func text_sharp(ci: CanvasItem, at: Vector2, s: String, k: float, col: Color, scale: float, base: Transform2D) -> void:
	ci.draw_set_transform_matrix(base * Transform2D(0.0, Vector2.ONE / scale, 0.0, at))
	text(ci, Vector2.ZERO, s, k, col)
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


static func prose_w(s: String) -> float:
	return prose_font().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, PROSE).x


## A line of prose from its left end, centred vertically on `at`.
static func prose(ci: CanvasItem, at: Vector2, s: String, col: Color) -> void:
	ci.draw_string(prose_font(), snap(at + Vector2(0, PROSE * 0.36)), s, HORIZONTAL_ALIGNMENT_LEFT, -1, PROSE, col)
