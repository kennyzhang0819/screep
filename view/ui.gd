extends RefCounted
## Drawing kit for everything around the board: the colours, the flat panels, buttons, slots
## and bars, and text. One UI pixel is P units, always a whole number of screen pixels.
## The faces text can be in are in fonts.gd, the bitmap letters in font.gd; what makes it all move is motion.gd.

const Letters := preload("res://view/font.gd")
const Fonts := preload("res://view/fonts.gd")
const Sprites := preload("res://view/sprites.gd")
const Motion := preload("res://view/motion.gd")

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
const UP := Color("6fdc7c") # a number that is better than it was, in the middle of a sentence, and
const DOWN := Color("ff6f61") # one that is worse
const MARKS := {"\uE011": UP, "\uE012": DOWN, "\uE013": Color.TRANSPARENT} # what stands before such a number, and after it, in a string for `prose`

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
static var low := false # a phone: little height, and everything is for a thumb (fit.gd)
static var point := 1.0 # HUD units to a point of the screen, 44 of which a thumb hits
static var thumb := false # a finger points, and hides what is under and below it
static var bleed: Array = [0.0, 0.0, 0.0, 0.0] # HUD units of the screen under a notch or a home bar: left, top, right, bottom


## Sizes a UI pixel for a window stretched by `stretch`: two screen pixels at 1280 by 720, more in
## a bigger window. Windows too small to read (headless runs) keep the plain layout.
static func fit(stretch: float) -> void:
	_sc = stretch if stretch > 0.4 else 1.0
	N = maxi(1, floori(2.0 * _sc + 0.34))
	P = N / _sc


## The height of what is pressed on a phone: 44 points.
static func thick() -> float:
	return maxf(58.0, ceilf(44.0 * point))


## What of the screen is clear of a notch and a home bar: everything that is read or pressed stands in it.
static func safe(all: Rect2) -> Rect2:
	return all.grow_individual(-bleed[0], -bleed[1], -bleed[2], -bleed[3])


## The whole screen again, from its safe part, for what fills it.
static func whole(part: Rect2) -> Rect2:
	return part.grow_individual(bleed[0], bleed[1], bleed[2], bleed[3])


static func snap(p: Vector2) -> Vector2:
	return (p * _sc).round() / _sc


## `r` with every edge on a whole screen pixel.
static func snapped_rect(r: Rect2) -> Rect2:
	var a := snap(r.position)
	return Rect2(a, snap(r.end) - a)


# --- moving what is drawn ---

static var _moved: Array = [] # [transform, veil] before each push()
static var _place := Transform2D.IDENTITY
static var veil := 1.0 # how opaque boxes and text are drawn


## All that is drawn from here to pop() goes through `by` too. Hit areas do not: they stay where things come to rest.
static func push(ci: CanvasItem, by: Transform2D) -> void:
	_moved.append([_place, veil])
	_place = _place * by
	ci.draw_set_transform_matrix(_place)


static func shift(ci: CanvasItem, by: Vector2) -> void:
	push(ci, Transform2D(0.0, snap(by)))


## What is drawn from here to pop() is `k` as opaque.
static func fade(ci: CanvasItem, k: float) -> void:
	push(ci, Transform2D.IDENTITY)
	veil *= k


## `size` times as big round `at`, and turned.
static func swell(ci: CanvasItem, at: Vector2, size: Vector2, turned := 0.0) -> void:
	push(ci, Transform2D(0.0, at) * Transform2D(turned, size, 0.0, Vector2.ZERO) * Transform2D(0.0, -at))


static func pop(ci: CanvasItem) -> void:
	var was: Array = _moved.pop_back()
	_place = was[0]
	veil = was[1]
	ci.draw_set_transform_matrix(_place)


## A place on the screen as a key for its springs; three more go with it.
static func key_of(ci: CanvasItem, r: Rect2) -> int:
	return hash([ci.get_instance_id(), int(r.position.x), int(r.position.y), int(r.size.x)]) * 4


static var _held := 0 # the key of what was pressed and is still held


## What the pointer does to `key`: how far it is taken for pointed at, how far for pressed, and what is left of the flash of a click.
static func touch(key: int, hot: bool) -> Vector3:
	if Motion.clicked and hot:
		_held = key
		Motion.put(key + 2, 1.0)
	elif not Motion.holding:
		_held = 0
	return Vector3(Motion.to(key, float(hot)), Motion.to(key + 1, float(_held == key and hot), Motion.PRESS), Motion.to(key + 2, 0.0, FLASH))


const FLASH := [9.0, 1.0]


# --- boxes ---

const ROUND := [0, 3, 6, 9, 12] # how round corners are, by corner size
const LEAN := 0.17 # how far what can be pressed leans to the right, for its height

static var _flat := StyleBoxFlat.new()


## The flat shape all is made of: one colour, round corners, a rim if there is one, and a lean. `r` holds all of it.
static func slab(ci: CanvasItem, r: Rect2, fill: Color, corner := 6.0, lean := 0.0, rim := Color.TRANSPARENT, thick := 2.0) -> void:
	r = r.grow_individual(-lean * r.size.y / 2.0, 0, -lean * r.size.y / 2.0, 0)
	_flat.bg_color = Color(fill, fill.a * veil)
	_flat.set_corner_radius_all(int(minf(corner, minf(r.size.x, r.size.y) / 2.0)))
	_flat.skew = Vector2(lean, 0)
	_flat.border_color = Color(rim, rim.a * veil)
	_flat.set_border_width_all(int(thick) if rim.a > 0.0 else 0)
	_flat.anti_aliasing_size = 1.0 / _sc
	ci.draw_style_box(_flat, r)


## A box: a flat `fill`, with an `edge` round it when that is a colour of its own and not INK. `drop` sets it off from the
## land behind it with a little shade; the smallest keep a dark rim, or an empty one would be lost there. `_lip` is of the time when boxes had a light and a dark side.
static func box(ci: CanvasItem, r: Rect2, fill: Color, c := 2, edge := INK, _lip := 1, drop := 0) -> void:
	r = snapped_rect(r)
	if drop > 0:
		slab(ci, r.grow(P), Color(INK, 0.35), ROUND[c] + P)
	var small := r.size.y < 17.0
	slab(ci, r, fill, ROUND[clampi(c, 0, 4)], 0.0, Color(INK, 0.8) if edge == INK and small else Color.TRANSPARENT if edge == INK else edge, P)


## A floating card.
static func panel(ci: CanvasItem, r: Rect2) -> void:
	box(ci, r, CARD, 4, INK, 1, 2)


## Bands that drift through a leaning slab `r`, a little lighter than what they are on.
static func bands(ci: CanvasItem, r: Rect2, col: Color, wide := 26.0, pace := 14.0, lean := LEAN) -> void:
	var half := lean * r.size.y / 2.0
	var from := r.position.x + half + 4.0
	var to := r.end.x - half - 4.0
	var every := wide * 2.6
	var x := r.position.x - every + fposmod(Motion.now * pace * Motion.amount(), every)
	col.a *= veil
	var cols := PackedColorArray([col, col, col, col])
	while x < to:
		for band: Vector2 in [Vector2(0.0, wide), Vector2(wide * 1.35, wide * 1.6)]:
			var a := maxf(from, x + band.x)
			var b := minf(to, x + band.y)
			if b > a:
				ci.draw_primitive(PackedVector2Array([Vector2(a + half, r.position.y), Vector2(b + half, r.position.y), Vector2(b - half, r.end.y), Vector2(a - half, r.end.y)]), cols, PackedVector2Array())
		x += every


## A button: the accent one is the main action, `tint` gives another a colour of its own. `on` false greys it. It widens
## under the pointer, gives way under a click, and `r` is where it is pressed all the while.
static func button(ci: CanvasItem, r: Rect2, label: String, main := false, hot := false, on := true, k := BODY, tint := Color.TRANSPARENT) -> void:
	var fill := tint if tint.a > 0.0 and on else button_fill(main, false, on)
	press(ci, r, fill, hot and on, main or tint.a > 0.0)
	_wordy = true
	text(ci, r.get_center(), label, k, Color.WHITE if (main or tint.a > 0.0) and on else TEXT if on else FAINT)
	_wordy = false
	pop(ci)


## The slab of a button; what is written on it follows, and then pop(). `loud` ones have bands drifting through.
static func press(ci: CanvasItem, r: Rect2, fill: Color, hot: bool, loud := false, lean := LEAN) -> Vector3:
	var key := key_of(ci, r)
	var felt := touch(key, hot)
	var more := Motion.amount()
	r = snapped_rect(r)
	var out := clampf(r.size.x * 0.045, 2.0, 13.0) * felt.x * more
	var b := r.grow_individual(out, felt.x * more, out, felt.x * more)
	b = b.grow_individual(-felt.y * b.size.x * 0.04 * more, -felt.y * b.size.y * 0.05 * more, -felt.y * b.size.x * 0.04 * more, -felt.y * b.size.y * 0.05 * more)
	fill = fill.lightened(clampf(0.13 * felt.x, 0.0, 0.2)).darkened(0.1 * clampf(felt.y, 0.0, 1.0))
	slab(ci, b, fill, 6.0, lean)
	if loud:
		bands(ci, b, Color(1, 1, 1, 0.055 + 0.03 * clampf(felt.x, 0.0, 1.0)), minf(26.0, r.size.y * 0.45), 14.0, lean)
	if felt.z > 0.01:
		slab(ci, b, Color(1, 1, 1, 0.55 * felt.z), 6.0, lean)
	# What is written on it swings with the slab and comes to rest at its own size, or its letters would blur.
	var swing := Motion.speed(key) * 0.0035 * more
	swell(ci, r.get_center(), Vector2(1.0 + swing - 0.07 * felt.y * more, 1.0 - swing * 0.6 - 0.07 * felt.y * more))
	return felt


## A card that can be picked, in the colour `col`: it rises under the pointer, gives way under a click, flashes, and has a rim
## while it is `on`. All that is drawn on it goes with it until pop(). `r` is where it is clicked, and stays that.
static func card(ci: CanvasItem, r: Rect2, col: Color, on: bool, hot: bool, lift := 10.0, corner := 12.0) -> Vector3:
	var key := key_of(ci, r)
	var felt := touch(key, hot)
	var up := lift * (felt.x - 0.8 * felt.y + 0.4 * Motion.to(key + 3, float(on))) * Motion.amount()
	r = snapped_rect(r)
	shift(ci, Vector2(0, -up))
	if on:
		slab(ci, r.grow(2.0 * P), col.lightened(0.35), corner + 4.0)
	slab(ci, r, (CARD if on else BG).lightened(0.05 * clampf(felt.x, 0.0, 1.0) + 0.3 * felt.z), corner)
	return felt


## A picture's place on a card or a page, in slanted bands of its colour that drift, livelier when it is `lit`.
static func stage(ci: CanvasItem, r: Rect2, col: Color, lit: bool) -> void:
	r = snapped_rect(r)
	ci.draw_rect(r, col.darkened(0.58 if lit else 0.7))
	bands(ci, r.grow_individual(4, 0, 4, 0), Color(col, 0.16 if lit else 0.08), 54.0, 16.0 if lit else 6.0)
	ci.draw_rect(snapped_rect(Rect2(r.position.x, r.end.y - 2.0 * P, r.size.x, 2.0 * P)), col.darkened(0.1 if lit else 0.5))


static func button_fill(main: bool, hot: bool, on := true) -> Color:
	var fill := ACCENT if main and on else PLATE if on else CARD.lerp(EMPTY, 0.5)
	return fill.lightened(0.12) if hot and on else fill


## A place cut into a panel, for a picture or a unit; `edge` colours its rim when it is picked.
static func slot(ci: CanvasItem, r: Rect2, edge := INK, fill := EMPTY) -> void:
	box(ci, r, fill, 1, edge, -1)


const STEPS := [[], [1], [2, 1], [3, 1, 1], [4, 2, 1, 1]] # how far each row of a console's shoulder is cut in, by corner size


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


## A flat bar filled to `k`.
static func bar(ci: CanvasItem, r: Rect2, k: float, col: Color) -> void:
	r = snapped_rect(r)
	var round_off := minf(r.size.y / 2.0, 4.0)
	slab(ci, r, Color(INK, 0.75), round_off)
	var wide := r.size.x * clampf(k, 0.0, 1.0)
	if wide >= 1.0:
		slab(ci, Rect2(r.position, Vector2(maxf(wide, minf(r.size.x, round_off)), r.size.y)), col, round_off)


## An outline `P` thick with square corners.
static func frame(ci: CanvasItem, r: Rect2, col: Color) -> void:
	r = snapped_rect(r)
	for side: Rect2 in [Rect2(r.position, Vector2(r.size.x, P)), Rect2(r.position.x, r.end.y - P, r.size.x, P),
			Rect2(r.position.x, r.position.y + P, P, r.size.y - 2 * P), Rect2(r.end.x - P, r.position.y + P, P, r.size.y - 2 * P)]:
		ci.draw_rect(side, col)


# --- text ---

## Text sizes. Capitals of BODY are CAP high; TINY is for tags and small numbers, and in the bitmap font a smaller one of its own,
## capitals and numbers only.
const TINY := 0.0
const BODY := 1.0
const HEAD := 1.5
const CAP := 12.0
const TINY_CAP := 8.8
## Write CHIP (in a mission COPPER or OIL) in a string where its icon should stand instead of a currency sign.
const CHIP := "◆"
const COPPER := "◇"
const OIL := "◈"
const INLINE := {CHIP: "icon_chip", COPPER: "icon_copper", OIL: "icon_fuel"}
const ONLY_PIXEL := "☘" # a sign no other font has


## Screen pixels per font pixel for a text size.
static func _font_px(k: float) -> int:
	return N if k <= 0.0 else maxi(1, roundi(N * k))


## Screen pixels per art pixel for the icons inside a text.
static func _icon_px(k: float) -> int:
	return maxi(1, N / 2) if k <= 0.0 else _font_px(k)


static var _wordy := false # a button is being written on: all of them are in one font, whatever they say and however big


## The face text of this string is written in, empty for the bitmap font: titles and numbers are in that one always.
static func _face(s: String, k: float) -> Dictionary:
	return {} if s == ONLY_PIXEL or not _wordy and (k >= HEAD or is_number(s, 0 if k <= 0.0 else 2)) else Fonts.face()


## Whether a text is a number, maybe with so many letters to it: "225/225", "+70%", "Lv. 2".
static func is_number(s: String, most := 2) -> bool:
	var letters := 0
	var digits := 0
	for i in s.length():
		var c := s.unicode_at(i)
		if c >= 48 and c <= 57:
			digits += 1
		elif c >= 65 and c <= 90 or c >= 97 and c <= 122:
			letters += 1
			if letters > most:
				return false
	return digits > 0


static func _cap(k: float) -> float:
	return TINY_CAP if k <= 0.0 else CAP * k


## The size of a face at which its capitals are as high as `k` asks for.
static func _size(face: Dictionary, k: float) -> int:
	return maxi(1, roundi(_cap(k) * face.fit / face.cap))


## `s` in runs of letters and single icons.
static func _runs(s: String) -> Array:
	var out: Array = [""]
	for ch in s:
		if INLINE.has(ch):
			out.append_array([ch, ""])
		else:
			out[-1] += ch
	return out.filter(func(r: String) -> bool: return r != "")


static func _icon_size(ch: String, k: float) -> Vector2:
	var t := Sprites.pixel(INLINE[ch])
	return Vector2(t.get_size()) * _icon_px(k) / _sc if t != null else Vector2.ZERO


static func text_w(s: String, k := BODY) -> float:
	var face := _face(s, k)
	if not face.is_empty():
		var size := _size(face, k)
		var long := 0.0
		for run: String in _runs(s):
			long += _icon_size(run, k).x + 4.0 if INLINE.has(run) else Fonts.label().get_string_size(run, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		return long
	var tiny := k <= 0.0
	var w := 0
	for ch in (s.to_upper() if tiny else s):
		if INLINE.has(ch):
			var t := Sprites.pixel(INLINE[ch])
			w += ((t.get_width() if t != null else 0) + 2) * _icon_px(k)
		else:
			w += Letters.step(tiny, ch) * _font_px(k)
	return maxf(0.0, w - _font_px(k)) / _sc


static var seen_text: Variant = null # an Array takes down [string, where, on what] of all that is written since the last dim(), for tests


## Text, its capitals centred vertically on `at`.
static func text(ci: CanvasItem, at: Vector2, s: String, k: float, col: Color, align := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	_write(ci, at, s, k, col, align, 0.0)


## Text straight over the game, with no box behind it: an ink outline all round keeps it readable on anything.
static func float_text(ci: CanvasItem, at: Vector2, s: String, k: float, col: Color, align := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	_write(ci, at, s, k, col, align, 4.0 if k <= 0.0 else 4.0 + 2.0 * k)


## `rim` is how thick the ink round the letters is, 0 for none.
static func _write(ci: CanvasItem, at: Vector2, s: String, k: float, col: Color, align: HorizontalAlignment, rim: float) -> void:
	col.a *= veil
	if align != HORIZONTAL_ALIGNMENT_LEFT:
		at.x -= text_w(s, k) / (2.0 if align == HORIZONTAL_ALIGNMENT_CENTER else 1.0)
	if seen_text != null:
		seen_text.append([s, _place * Rect2(at - Vector2(0, _cap(k) / 2.0), Vector2(text_w(s, k), _cap(k))), ci])
	var face := _face(s, k)
	if face.is_empty():
		if rim > 0.0:
			_bitmap_rim(ci, at, s, k, Color(INK, col.a))
		_bitmap(ci, at, s, k, col)
		return
	var font := Fonts.label()
	var size := _size(face, k)
	var pen := snap(at + Vector2(0, _cap(k) * face.fit / 2.0))
	for run: String in _runs(s):
		if INLINE.has(run):
			var wide := _icon_size(run, k)
			var r := Rect2(snap(Vector2(pen.x + 2.0, at.y - wide.y / 2.0)), wide)
			if rim > 0.0:
				_icon_rim(ci, run, r, Color(INK, col.a))
			ci.draw_texture_rect(Sprites.pixel(INLINE[run]), r, false, Color(1, 1, 1, col.a))
			pen.x += wide.x + 4.0
			continue
		if rim > 0.0:
			ci.draw_string_outline(font, pen, run, HORIZONTAL_ALIGNMENT_LEFT, -1, size, roundi(rim), Color(INK, col.a))
		ci.draw_string(font, pen, run, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
		pen.x += font.get_string_size(run, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


static func _icon_rim(ci: CanvasItem, ch: String, r: Rect2, ink: Color) -> void:
	for off: Vector2 in [Vector2(-P, 0), Vector2(P, 0), Vector2(0, -P), Vector2(0, P)]:
		ci.draw_texture_rect(Sprites.pixel(INLINE[ch]), Rect2(r.position + off, r.size), false, ink)


## In the bitmap font, from the left end.
static func _bitmap(ci: CanvasItem, at: Vector2, s: String, k: float, col: Color) -> void:
	var tiny := k <= 0.0
	var n := _font_px(k) / _sc
	var font := Letters.glyphs(tiny)
	var pen := snap(at - Vector2(0, Letters.cap(tiny) * n / 2.0))
	for ch in (s.to_upper() if tiny else s):
		if INLINE.has(ch):
			var size := _icon_size(ch, k)
			ci.draw_texture_rect(Sprites.pixel(INLINE[ch]), Rect2(snap(Vector2(pen.x, at.y - size.y / 2.0)), size), false, Color(1, 1, 1, col.a))
			pen.x += size.x + 2 * _icon_px(k) / _sc
			continue
		if font.at.has(ch):
			var cell: Rect2 = font.at[ch]
			ci.draw_texture_rect_region(font.tex, Rect2(pen, cell.size * n), cell, col)
		pen.x += Letters.step(tiny, ch) * n


static func _bitmap_rim(ci: CanvasItem, at: Vector2, s: String, k: float, ink: Color) -> void:
	var tiny := k <= 0.0
	var n := _font_px(k) / _sc
	var rims := Letters.rims(tiny)
	var pen := snap(at - Vector2(0, Letters.cap(tiny) * n / 2.0)) - Vector2(n, n)
	for ch in (s.to_upper() if tiny else s):
		if INLINE.has(ch):
			var size := _icon_size(ch, k)
			_icon_rim(ci, ch, Rect2(snap(Vector2(pen.x + n, at.y - size.y / 2.0)), size), ink)
			pen.x += size.x + 2 * _icon_px(k) / _sc
			continue
		if rims.at.has(ch):
			var cell: Rect2 = rims.at[ch]
			ci.draw_texture_rect_region(rims.tex, Rect2(pen, cell.size * n), cell, ink)
		pen.x += Letters.step(tiny, ch) * n


## The space between two letters.
static func gap(k: float) -> float:
	return _font_px(k) / _sc if _face("", k).is_empty() else 0.0


## Big letters with a thick rim, from their left end, for the name of the game.
static func sign_text(ci: CanvasItem, at: Vector2, s: String, k: float) -> void:
	if not _face(s, k).is_empty():
		_write(ci, at, s, k, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 20.0)
		return
	for y in [-2, 0, 2, 3]:
		for x in [-2, 0, 2]:
			text(ci, at + Vector2(x, y) * P, s, k, INK, HORIZONTAL_ALIGNMENT_LEFT)
	text(ci, at, s, k, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)


## Screen pixels to a font pixel for text of size `k` on a board at zoom `scale`: that of the art there, so that words over
## a unit shrink and grow with it, but always a whole number, so that they stay sharp.
static func board_px(k: float, scale: float) -> int:
	return maxi(1, roundi(k * 3.0 * scale * _sc)) # 3 board units are an art pixel (Pix.T)


## Text on the board, as big as the art there.
static func text_sharp(ci: CanvasItem, at: Vector2, s: String, k: float, col: Color, scale: float, base: Transform2D) -> void:
	ci.draw_set_transform_matrix(base * Transform2D(0.0, Vector2.ONE / scale, 0.0, at))
	text(ci, Vector2.ZERO, s, board_px(k, scale) / float(N), col)
	ci.draw_set_transform_matrix(base)


const PROSE := 13 # the size of whole sentences
const PROSE_CAP := 0.68 # how high the capitals of a sentence are for a size of 1

static var _prose: SystemFont


## Whole sentences (tooltips) are in a lighter weight of the face; the bitmap font leaves them to the system's, which reads better.
static func prose_font() -> Font:
	if not Fonts.face().is_empty():
		return Fonts.prose()
	if _prose == null:
		_prose = SystemFont.new()
		_prose.font_names = PackedStringArray(["Bahnschrift", "DIN Alternate", "Avenir Next", "Trebuchet MS", "Arial"])
		_prose.font_weight = 600
	return _prose


static func _prose_size(size: int) -> int:
	var face := Fonts.face()
	return size if face.is_empty() else roundi(size * PROSE_CAP * face.fit / face.cap)


static func prose_w(s: String, size := PROSE) -> float:
	return prose_font().get_string_size(bare(s), HORIZONTAL_ALIGNMENT_LEFT, -1, _prose_size(size)).x


## A string in the colour of what is better, or of what is worse, for `prose`.
static func marked(s: String, good: bool) -> String:
	return MARKS.keys()[0 if good else 1] + s + MARKS.keys()[2]


## The same without its marks.
static func bare(s: String) -> String:
	for mark: String in MARKS:
		s = s.replace(mark, "")
	return s


## A line of prose from its left end, centred vertically on `at`.
static func prose(ci: CanvasItem, at: Vector2, s: String, col: Color, size := PROSE) -> void:
	var from := s.find(MARKS.keys()[0]) if MARKS.keys()[0] in s else s.find(MARKS.keys()[1])
	if from >= 0:
		var to := s.find(MARKS.keys()[2], from)
		to = s.length() if to < 0 else to
		var x := at.x
		for part: Array in [[s.left(from), col], [s.substr(from + 1, to - from - 1), MARKS[s[from]]], [s.substr(to + 1), col]]:
			prose(ci, Vector2(x, at.y), part[0], part[1], size)
			x += prose_w(part[0], size)
		return
	if seen_text != null:
		seen_text.append([s, _place * Rect2(at - Vector2(0, size * 0.36), Vector2(prose_w(s, size), size * 0.72)), ci])
	ci.draw_string(prose_font(), snap(at + Vector2(0, size * 0.36)), s, HORIZONTAL_ALIGNMENT_LEFT, -1, _prose_size(size), Color(col, col.a * veil))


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


## A tooltip about what is at `r`: a title and a few lines of prose, over it, or under it when there is no room. It hops up as
## it comes.
static func tip(ci: CanvasItem, screen: Rect2, r: Rect2, title: String, body: String, wide := 380.0) -> void:
	var lines: Array = []
	var size := PROSE + 2 if low else PROSE
	for part: String in body.split("\n", false):
		lines.append_array(lines_of(part, wide, size))
	var w := text_w(title) + 28.0
	for l: String in lines:
		w = maxf(w, prose_w(l, size) + 28.0)
	var h := 36.0 + lines.size() * 19.0
	var y := r.position.y - h - 10
	var under := y < screen.position.y + 4
	if under:
		y = r.end.y + 10
	var x := r.get_center().x - w / 2.0
	if under and thumb: # beside it then, where one still sees it
		y = maxf(screen.position.y + 8.0, r.position.y)
		x = r.end.x + 14.0 if r.end.x + 22.0 + w < screen.end.x else r.position.x - w - 14.0
	var at := Vector2(clampf(x, screen.position.x + 8, screen.end.x - w - 8), y)
	var k := minf(Motion.grow(0.82, Motion.lasting("tip"), 0.34), Motion.grow(0.94, Motion.lasting("tip " + title), 0.34))
	var foot := Vector2(at.x + w / 2.0, at.y if under else at.y + h)
	swell(ci, foot, Vector2.ONE if absf(k - 1.0) < 0.002 else Vector2.ONE * k)
	veil *= Motion.fade(Motion.lasting("tip"))
	box(ci, Rect2(at, Vector2(w, h)), PLATE.darkened(0.12), 3, INK, 1, 2)
	text(ci, at + Vector2(14, 19), title, BODY, TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	for i in lines.size():
		prose(ci, at + Vector2(14, 41 + i * 19), lines[i], MUTED.lightened(0.15), size)
	pop(ci)


# --- pages and drawers ---

## The ground of a page: wide bands that drift slowly over a flat colour.
static func ground(ci: CanvasItem, screen: Rect2, col: Color) -> void:
	screen = whole(screen)
	ci.draw_rect(screen, col)
	bands(ci, screen.grow_individual(80, 0, 80, 0), Color(1, 1, 1, 0.014), 120.0, 9.0)


## How far the `i`th part of a page still has to go to its place, `came` seconds after the page did, from the side it comes from.
static func arriving(came: float, i: float, way := 1.0, far := 260.0) -> Vector2:
	return Vector2(way * far * (1.0 - Motion.turn(came, i, 0.42, 0.035)) * Motion.amount(), 0)


## Darkens all there is so far, `k` of the way, for what comes up over it.
static func dim(ci: CanvasItem, screen: Rect2, k: float) -> void:
	ci.draw_rect(whole(screen), Color(BG.darkened(0.3), k))
	if seen_text != null:
		seen_text.clear()


## A drawer that stands out of the right side of the screen, `k` (0 to 1) of the way in, over what is behind it. All of it is
## drawn moved until pop(). Returns where its contents go once it is there.
static func drawer(ci: CanvasItem, screen: Rect2, wide: float, k: float, dark := 0.62) -> Rect2:
	dim(ci, screen, dark * clampf(k, 0.0, 1.0))
	var slant := screen.size.y * LEAN
	shift(ci, Vector2((1.0 - k) * (wide + slant + 40.0 + bleed[2]) * Motion.amount(), 0))
	veil *= 1.0 if Motion.full() else k
	var r := Rect2(screen.end.x - wide, screen.position.y, wide, screen.size.y)
	var all := r.grow_individual(slant, bleed[1], slant + 60.0 + bleed[2], bleed[3])
	slab(ci, all.grow_individual(16, 0, 0, 0), ACCENT, 0.0, LEAN)
	slab(ci, all, CARD, 0.0, LEAN)
	bands(ci, all, Color(1, 1, 1, 0.012), 90.0, 9.0)
	return r
