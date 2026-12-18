extends RefCounted
## Drawing kit for the light, flat look: palette, text, rounded boxes and line icons.
## The board and the HUD both draw through this so a tower looks the same everywhere.
## Icons are SVG paths on a 24x24 grid, rasterised once at runtime (no image files).

## Surface colours come from the current theme; set_theme() swaps them all at once.
const THEMES := [
	{"name": "Light", "BG": "f6f7f9", "CARD": "ffffff", "LINE": "e5e7eb", "DOT": "e2e5ea", "TRACK": "f3f4f6", "EMPTY": "eceef2",
		"TEXT": "0f172a", "MUTED": "64748b", "FAINT": "94a3b8", "PLATE": "f8fafc", "EDGE": "94a3b8", "LO": "ebe9e5", "HI": "f3f2ef"},
	{"name": "Mist", "BG": "d5d9df", "CARD": "e6e9ed", "LINE": "c3c8d0", "DOT": "c2c7cf", "TRACK": "dfe2e7", "EMPTY": "cdd2d9",
		"TEXT": "1e2633", "MUTED": "566174", "FAINT": "7d8798", "PLATE": "e9ecf0", "EDGE": "8a94a4", "LO": "cdd1d7", "HI": "d6d9de"},
	{"name": "Dusk", "BG": "2b2825", "CARD": "3a3632", "LINE": "4d4843", "DOT": "4a4540", "TRACK": "3b3733", "EMPTY": "45403b",
		"TEXT": "f2ede6", "MUTED": "b8afa4", "FAINT": "8a8177", "PLATE": "4a4540", "EDGE": "6f675e", "LO": "2a2724", "HI": "312e2a"},
	{"name": "Night", "BG": "141922", "CARD": "1f2633", "LINE": "2e3747", "DOT": "2c3545", "TRACK": "232b39", "EMPTY": "2a3240",
		"TEXT": "e6eaf1", "MUTED": "9ca7b9", "FAINT": "6c778a", "PLATE": "2a3242", "EDGE": "4f5a6d", "LO": "141922", "HI": "1a202a"},
]
const DEFAULT_THEME := 3
static var theme := 0
static var BG := Color("f6f7f9")
static var CARD := Color("ffffff")
static var LINE := Color("e5e7eb")
static var DOT := Color("e2e5ea")
static var TRACK := Color("f3f4f6")
static var EMPTY := Color("eceef2")
static var TEXT := Color("0f172a")
static var MUTED := Color("64748b")
static var FAINT := Color("94a3b8")
static var PLATE := Color("f8fafc")
static var EDGE := Color("94a3b8")
static var GROUND_LO := Color("ebe9e5")
static var GROUND_HI := Color("f3f2ef")
const ACCENT := Color("4f46e5")
const GOOD := Color("059669")
const BAD := Color("dc2626")
const COLD := Color("0891b2")
const CLEAR := Color(0, 0, 0, 0)
const HOLO := [Color("f59e0b"), Color("f472b6"), Color("38bdf8"), Color("a3e635")]

const COL := {
	"blaster": Color("4f46e5"), "freezer": Color("0891b2"), "cannon": Color("d97706"),
	"laser": Color("dc2626"), "pulse": Color("7c3aed"),
	"volley": Color("0d9488"), "needle": Color("c026d3"), "arc": Color("2563eb"), "mint": Color("65a30d"),
	"snare": Color("b45309"), "seer": Color("a855f7"), "beacon": Color("f59e0b"), "bank": Color("eab308"),
	"bush": Color("16a34a"), "rock": Color("64748b"), "tree": Color("15803d"),
	"crate": Color("b45309"), "crystal": Color("db2777"), "vault": Color("ca8a04"),
	"basic": Color("64748b"), "fast": Color("f59e0b"), "tank": Color("334155"), "boss": Color("e11d48"),
	"swarm": Color("94a3b8"), "shellback": Color("a16207"), "jelly": Color("c084fc"), "brood": Color("44403c"),
	"spiderling": Color("57534e"), "phantom": Color("a5b4fc"),
	"guard": Color("64748b"), "archer": Color("0d9488"), "flamer": Color("ea580c"), "medic": Color("10b981"), "sapper": Color("dc2626"),
	"warden": Color("78716c"), "sage": Color("8b5cf6"), "dragon": Color("16a34a"), "titan": Color("57534e"),
	"glue": Color("f59e0b"), "flame": Color("ea580c"), "mortar": Color("d97706"), "lightning": Color("2563eb"), "stone": Color("78716c"), "hive": Color("e11d48"),
	"chemist": Color("f59e0b"), "welder": Color("ea580c"), "mechanic": Color("2563eb"), "astronaut": Color("dc2626"), "bombardier": Color("d97706"),
	"might": Color("dc2626"), "vigor": Color("e11d48"), "haste": Color("0ea5e9"), "renew": Color("eab308"), "spitter": Color("65a30d"),
}
const NAME := {
	"blaster": "Blaster", "freezer": "Freezer", "cannon": "Cannon", "laser": "Laser", "pulse": "Pulse",
	"volley": "Volley", "needle": "Needle", "arc": "Arc", "mint": "Mint",
	"snare": "Snare", "seer": "Seer", "beacon": "Beacon", "bank": "Bank",
	"bush": "Bush", "rock": "Rock", "tree": "Tree", "crate": "Crate", "crystal": "Crystal", "vault": "Vault",
	"guard": "Guard", "archer": "Archer", "flamer": "Flamer", "medic": "Medic", "sapper": "Sapper",
	"warden": "Warden", "sage": "Sage", "dragon": "Dragon", "titan": "Titan",
	"glue": "Glue", "flame": "Flame", "mortar": "Mortar", "lightning": "Lightning",
	"chemist": "Chemist", "welder": "Welder", "mechanic": "Mechanic", "astronaut": "Astronaut", "bombardier": "Bombardier",
	"might": "Might", "vigor": "Vigor", "haste": "Haste", "renew": "Renew",
}
const EMOJI := {
	"blaster": "🔫", "freezer": "❄️", "cannon": "💣", "laser": "🔦", "pulse": "📡",
	"volley": "🏹", "needle": "🪡", "arc": "⚡", "mint": "💰",
	"snare": "🪤", "seer": "🔮", "beacon": "🗼", "bank": "🪙",
	"bush": "🌿", "rock": "🪨", "tree": "🌳", "crate": "📦", "crystal": "💎", "vault": "🏦",
	"basic": "🐞", "fast": "🪳", "tank": "🪲", "boss": "🦂",
	"swarm": "🦟", "shellback": "🐌", "jelly": "🪼", "brood": "🕷️", "spiderling": "🕷️", "phantom": "🪰",
	"guard": "🛡️", "archer": "🏹", "flamer": "🔥", "medic": "🩹", "sapper": "🧨",
	"warden": "🗿", "sage": "🧙", "dragon": "🐉", "titan": "🦍",
	"glue": "🍯", "flame": "🌋", "mortar": "🎯", "lightning": "⚡", "stone": "🪨",
	"might": "💪", "vigor": "❤️", "haste": "💨", "renew": "✨", "spitter": "🦗", "hive": "🏰",
}
## Which way each emoji points as drawn, for the ones that turn to aim or walk.
const FACING := {
	"blaster": PI, "cannon": PI * 0.75, "laser": PI * 0.75, "volley": -PI * 0.25, "needle": PI * 0.75,
	"basic": -PI * 0.5, "fast": -PI * 0.5, "tank": -PI * 0.5, "boss": PI * 0.5,
	"swarm": PI, "shellback": PI, "brood": -PI * 0.5, "spiderling": -PI * 0.5, "phantom": PI, "spitter": PI,
}
## Square ones are the heavy kinds.
const SQUARE := ["tank", "boss"]
const ICON_SCALE := 4.0
const BOLT := "M13 3L5 13.5h6L10.5 21L19 10h-6Z"

static var _fonts := {}
static var _paths := {}
static var _icons := {}


static func font(weight := 600) -> Font:
	if not _fonts.has(weight):
		var f := SystemFont.new()
		f.font_names = PackedStringArray(["Bahnschrift", "DIN Alternate", "Avenir Next", "Trebuchet MS", "Arial"])
		f.font_weight = weight
		_fonts[weight] = f
	return _fonts[weight]


static func set_theme(i: int) -> void:
	theme = posmod(i, THEMES.size())
	var t: Dictionary = THEMES[theme]
	BG = Color(t.BG)
	CARD = Color(t.CARD)
	LINE = Color(t.LINE)
	DOT = Color(t.DOT)
	TRACK = Color(t.TRACK)
	EMPTY = Color(t.EMPTY)
	TEXT = Color(t.TEXT)
	MUTED = Color(t.MUTED)
	FAINT = Color(t.FAINT)
	PLATE = Color(t.PLATE)
	EDGE = Color(t.EDGE)
	GROUND_LO = Color(t.LO)
	GROUND_HI = Color(t.HI)
	RenderingServer.set_default_clear_color(BG)


static func dark() -> bool:
	return BG.get_luminance() < 0.5


static func emoji_font() -> Font:
	if not _fonts.has("emoji"):
		var f := SystemFont.new()
		f.font_names = PackedStringArray(["Segoe UI Emoji", "Apple Color Emoji", "Noto Color Emoji"])
		f.oversampling = 2.0
		_fonts["emoji"] = f
	return _fonts["emoji"]


const EMOJI_EM := 180 # font size emoji are baked at
const EMOJI_CELL := 256
const EMOJI_PAD := 24

## kind -> {tex, size}: each emoji rendered once at EMOJI_EM and trimmed to its visible pixels.
static var _baked := {}


## Renders every emoji into one off-screen viewport and keeps each one trimmed to its own pixels,
## so it centres on what you see and stays sharp when the board is zoomed in.
static func bake_emoji(host: Node) -> void:
	var kinds: Array = EMOJI.keys()
	var cols := 6
	var vp := SubViewport.new()
	vp.transparent_bg = true
	vp.size = Vector2i(cols, ceili(kinds.size() / float(cols))) * EMOJI_CELL
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var sheet := Node2D.new()
	sheet.draw.connect(func() -> void:
		var f := emoji_font()
		for i in kinds.size():
			var mid := (Vector2(i % cols, i / cols) + Vector2(0.5, 0.5)) * EMOJI_CELL
			var str: String = EMOJI[kinds[i]]
			var w := f.get_string_size(str, HORIZONTAL_ALIGNMENT_LEFT, -1, EMOJI_EM).x
			sheet.draw_string(f, mid + Vector2(-w / 2.0, (f.get_ascent(EMOJI_EM) - f.get_descent(EMOJI_EM)) / 2.0), str, HORIZONTAL_ALIGNMENT_LEFT, -1, EMOJI_EM))
	vp.add_child(sheet)
	host.add_child(vp)
	for i in 3:
		await host.get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	vp.queue_free()
	if img == null or img.is_empty():
		return
	img.convert(Image.FORMAT_RGBA8)
	for i in kinds.size():
		var cell := img.get_region(Rect2i(Vector2i(i % cols, i / cols) * EMOJI_CELL, Vector2i.ONE * EMOJI_CELL))
		var used := cell.get_used_rect()
		if used.size.x < 2:
			continue
		# A wide clear margin keeps the smaller mip levels from smearing the edge into a frame.
		var cut := Image.create_empty(used.size.x + EMOJI_PAD * 2, used.size.y + EMOJI_PAD * 2, false, Image.FORMAT_RGBA8)
		cut.blit_rect(cell, used, Vector2i.ONE * EMOJI_PAD)
		cut.generate_mipmaps()
		_baked[kinds[i]] = {"tex": ImageTexture.create_from_image(cut), "size": Vector2(cut.get_size())}


## A tower's, prop's or enemy's emoji centred on `at`; `size` is the height of its em box.
static func emoji(ci: CanvasItem, kind: String, at: Vector2, size: float, tint := Color.WHITE) -> void:
	var px := size * 0.82
	if _baked.has(kind):
		var b: Dictionary = _baked[kind]
		var dim: Vector2 = b.size * px / EMOJI_EM
		ci.draw_texture_rect(b.tex, Rect2(at - dim / 2.0, dim), false, tint)
		return
	var f := emoji_font()
	var s: String = EMOJI[kind]
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(px)).x
	ci.draw_string(f, at + Vector2(-w / 2.0, (f.get_ascent(roundi(px)) - f.get_descent(roundi(px))) / 2.0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(px), tint)


## The emoji turned to point along `angle`. Side-on ones flip instead of going upside down.
static func emoji_turned(ci: CanvasItem, kind: String, at: Vector2, size: float, angle: float, base: Transform2D, tint := Color.WHITE) -> void:
	var face: float = FACING.get(kind, angle)
	var flip := Vector2.ONE
	var rot := angle - face
	if is_equal_approx(face, PI) and cos(angle) > 0.0:
		# A side-on emoji facing left is mirrored to face right, then turned only by how far it leans.
		flip = Vector2(-1, 1)
		rot = angle
	ci.draw_set_transform_matrix(base * Transform2D(rot, flip, 0.0, at))
	emoji(ci, kind, Vector2.ZERO, size, tint)
	ci.draw_set_transform_matrix(base)


## Write COIN in a string where a coin icon should stand instead of a currency sign.
const COIN := "¤"
## Squad defense sets a pixel-art coin here; text then draws it in whole screen pixels per art pixel.
static var coin_px: Texture2D = null


static func text_w(s: String, size: float, weight := 600) -> float:
	var parts := s.split(COIN)
	var w := 0.0
	for part in parts:
		w += font(weight).get_string_size(part, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(size)).x
	return w + (parts.size() - 1) * _coin_w(size)


static func _coin_w(size: float) -> float:
	if coin_px != null:
		return _coin_n(size) * coin_px.get_width() + 3.0
	return size * 0.95


static func _coin_n(size: float) -> int:
	return maxi(1, floori(size / 10.0 + 0.25))


## A flat gold coin: darker rim, bright face, a lighter inner ring.
static func coin(ci: CanvasItem, at: Vector2, r: float, alpha := 1.0) -> void:
	ci.draw_circle(at, r, Color(Color("c2780a"), alpha), true, -1.0, true)
	ci.draw_circle(at, r * 0.8, Color(Color("fbbf24"), alpha), true, -1.0, true)
	ci.draw_arc(at, r * 0.5, 0.0, TAU, 24, Color(Color("fde68a"), alpha), maxf(1.0, r * 0.16), true)


## Text centred vertically on `at`; each COIN in it is drawn as a coin icon.
static func text(ci: CanvasItem, at: Vector2, s: String, size: float, col: Color, weight := 600, align := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	var px := roundi(size)
	var x := at.x
	if align == HORIZONTAL_ALIGNMENT_CENTER:
		x -= text_w(s, px, weight) / 2.0
	elif align == HORIZONTAL_ALIGNMENT_RIGHT:
		x -= text_w(s, px, weight)
	var parts := s.split(COIN)
	for i in parts.size():
		if i > 0:
			if coin_px != null:
				var sc := (ci.get_viewport().get_final_transform() * ci.get_global_transform_with_canvas()).get_scale().x
				var n := maxf(1.0, roundf(_coin_n(px) * sc))
				var d := Vector2(coin_px.get_size()) * n / sc
				ci.draw_texture_rect(coin_px, Rect2((Vector2(x, at.y - d.y / 2.0) * sc).round() / sc, d), false, Color(1, 1, 1, col.a))
			else:
				coin(ci, Vector2(x + _coin_w(px) * 0.42, at.y), px * 0.38, col.a)
			x += _coin_w(px)
		ci.draw_string(font(weight), Vector2(x, at.y + px * 0.36), parts[i], HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)
		x += font(weight).get_string_size(parts[i], HORIZONTAL_ALIGNMENT_LEFT, -1, px).x


## Text drawn at the size it will appear on screen under a board `scale`, so zooming in keeps it sharp.
static func text_sharp(ci: CanvasItem, at: Vector2, s: String, size: float, col: Color, scale: float, base: Transform2D, weight := 600) -> void:
	ci.draw_set_transform_matrix(base * Transform2D(0.0, Vector2.ONE / scale, 0.0, at))
	text(ci, Vector2.ZERO, s, size * scale, col, weight)
	ci.draw_set_transform_matrix(base)


## Outline of a rounded rectangle, clockwise from the right end of the top edge.
static func round_pts(r: Rect2, rad: float, seg := 6) -> PackedVector2Array:
	rad = minf(rad, minf(r.size.x, r.size.y) / 2.0)
	var pts := PackedVector2Array()
	var corners := [
		[Vector2(r.end.x - rad, r.position.y + rad), -PI / 2.0], [Vector2(r.end.x - rad, r.end.y - rad), 0.0],
		[Vector2(r.position.x + rad, r.end.y - rad), PI / 2.0], [Vector2(r.position.x + rad, r.position.y + rad), PI],
	]
	for c: Array in corners:
		for i in seg + 1:
			pts.append(c[0] + Vector2.from_angle(c[1] + i * PI / 2.0 / seg) * rad)
	return pts


## Closed antialiased outline. Starts mid-edge so the seam never sits on a corner.
static func loop(ci: CanvasItem, pts: PackedVector2Array, col: Color, w: float) -> void:
	var mid := (pts[-1] + pts[0]) / 2.0
	var closed := PackedVector2Array([mid])
	closed.append_array(pts)
	closed.append(mid)
	ci.draw_polyline(closed, col, w, true)


static func box(ci: CanvasItem, r: Rect2, rad: float, fill: Color, border := CLEAR, bw := 0.0, shadow := CLEAR, blur := 0.0, off := Vector2.ZERO) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.draw_center = fill.a > 0.0
	sb.set_corner_radius_all(roundi(minf(rad, minf(r.size.x, r.size.y) / 2.0)))
	sb.corner_detail = 8
	if shadow.a > 0.0:
		sb.shadow_color = shadow
		sb.shadow_size = roundi(blur)
		sb.shadow_offset = off
	if sb.draw_center or shadow.a > 0.0:
		ci.draw_style_box(sb, r)
	if bw > 0.0 and border.a > 0.0:
		loop(ci, round_pts(r, rad), border, bw)


static func disc(ci: CanvasItem, at: Vector2, r: float, fill: Color, border := CLEAR, bw := 0.0) -> void:
	if fill.a > 0.0:
		ci.draw_circle(at, r, fill, true, -1.0, true)
	if bw > 0.0 and border.a > 0.0:
		ci.draw_circle(at, r, border, false, bw, true)


## Rainbow foil outline that slides round the shape; `phase` 0..1.
static func holo(ci: CanvasItem, pts: PackedVector2Array, phase: float, w: float, alpha := 1.0) -> void:
	var closed := PackedVector2Array(pts)
	closed.append(pts[0])
	var cols := PackedColorArray()
	for i in closed.size():
		var k := fposmod(float(i) / pts.size() * 2.0 + phase, 1.0) * HOLO.size()
		var c: Color = HOLO[int(k) % HOLO.size()].lerp(HOLO[(int(k) + 1) % HOLO.size()], k - floorf(k))
		cols.append(Color(c, alpha))
	ci.draw_polyline_colors(closed, cols, w, true)


# --- icons ---

static func _c(r: float, x := 12.0, y := 12.0) -> String:
	return "M%s %sa%s %s 0 1 1-%s 0a%s %s 0 0 1 %s 0Z" % [x + r, y, r, r, 2.0 * r, r, r, 2.0 * r]


static func _spokes(n: int, r0: float, r1: float, rot := 0.0) -> String:
	var d := ""
	for i in n:
		var v := Vector2.from_angle(rot + i * TAU / n)
		d += "M%.1f %.1fL%.1f %.1f" % [12.0 + v.x * r0, 12.0 + v.y * r0, 12.0 + v.x * r1, 12.0 + v.y * r1]
	return d


## Snowflake arms, with barbs added as the freezer levels up.
static func _flake(barbs: Array) -> String:
	var d := ""
	var p := func(a: float, r: float) -> String:
		return "%.1f %.1f" % [12.0 + cos(a) * r, 12.0 + sin(a) * r]
	for i in 6:
		var a := i * PI / 3.0 - PI / 2.0
		d += "M12 12L" + p.call(a, 9.5)
		for r: float in barbs:
			d += "M%sL%sL%s" % [p.call(a + 0.42, r + 2.6), p.call(a, r), p.call(a - 0.42, r + 2.6)]
	return d


static func _build_paths() -> void:
	var fan3 := "M12 20L12 5M12 20L6.5 6.5M12 20L17.5 6.5M10 7l2-2l2 2"
	var fan5 := fan3 + "M12 20L3.5 10M12 20L20.5 10"
	var needle := "M5 19L19 5M13.5 5H19v5.5"
	var coil := "M3 12l3-5l3 10l3-10l3 10l3-10l3 5"
	var coin := _c(7, 10.5) + "M12.5 9.3h-2.8a1.4 1.4 0 0 0 0 2.8h1.6a1.4 1.4 0 0 1 0 2.8H8.5M10.5 7.8v1.5M10.5 14.9v1.5"
	var side := "M7.8 7.8a6 6 0 0 0 0 8.4M16.2 7.8a6 6 0 0 1 0 8.4"
	_paths = {
		"blaster": [_spokes(4, 6, 9) + _c(4), _spokes(4, 7, 10) + _c(5) + _c(1.2), _spokes(4, 7, 10.5) + _spokes(4, 7, 9, PI / 4.0) + _c(5.5) + _c(2)],
		"freezer": [_flake([]), _flake([5.0]), _flake([3.0, 6.0]) + _c(2)],
		"cannon": [_c(7) + "M12 9v6M9 12h6", _c(7.5) + _c(3) + _spokes(4, 7.5, 10.5), _c(7) + _c(3.5) + _c(0.8) + _spokes(8, 7, 10.5)],
		"laser": [BOLT, BOLT + "M4 5l2 2M20 19l-2-2", BOLT + "M4 5l2 2M20 19l-2-2M3 11h2.5M18.5 13H21M19 4l-1.5 2M5 20l1.5-2"],
		"pulse": [_c(3) + side, _c(3) + side + "M5 5a10 10 0 0 0 0 14M19 5a10 10 0 0 1 0 14", _c(3.5) + _c(1) + _c(7) + "M4.2 4.2a11 11 0 0 0 0 15.6M19.8 4.2a11 11 0 0 1 0 15.6"],
		"volley": [fan3, fan3 + "M8 20h8", fan5 + "M8 20h8"],
		"needle": [needle, needle + "M5 19l3.5-1M5 19l1-3.5", needle + "M5 19l3.5-1M5 19l1-3.5" + _c(2, 14.5, 9.5)],
		"arc": [coil, coil + _c(1.2, 3, 12) + _c(1.2, 21, 12), coil + _c(1.2, 3, 12) + _c(1.2, 21, 12) + "M7 5.5a7 7 0 0 1 10 0M7 18.5a7 7 0 0 0 10 0"],
		"mint": [coin, coin + "M17.5 6.5a8 8 0 0 1 0 11", coin + "M17.5 6.5a8 8 0 0 1 0 11M20.5 4.5l1-1M21.5 9h1.3M2.8 9H1.5M3.5 4.5l-1-1"],
		"up": ["M12 19V6M6.5 11.5L12 6l5.5 5.5"],
		"tree": ["M12 21v-7M12 14a5.5 5.5 0 1 1 0-11a5.5 5.5 0 0 1 0 11ZM12 11l2.5-2.5"],
		"bush": ["M6 18a3.5 3.5 0 0 1 .6-6.9A4.6 4.6 0 0 1 15.4 9.6A4.2 4.2 0 0 1 18 18Z"],
		"rock": ["M4 18l2.5-7.5l5-3.5l5.5 3.5l3 7.5ZM11.5 7l1.5 5l4 -1.5"],
		"crate": ["M4 8l8-4l8 4v8l-8 4l-8-4ZM4 8l8 4l8-4M12 12v8"],
		"crystal": ["M12 3l6 7l-6 11l-6-11ZM6 10h12M12 3l-2.5 7l2.5 11l2.5-11Z"],
		"vault": ["M5 5h14v14H5Z" + _c(3.5) + "M12 8.5v2M12 13.5v2M8.5 12h2M13.5 12h2"],
		"pack": ["M6 3h12v18H6ZM6 7h12M6 18h12M12 10.5l1 1.5l-1 1.5l-1-1.5Z"],
		"cmd_move": ["M4 20L20 4M11 4h9v9"],
		"cmd_stop": ["M6 6h12v12H6Z"],
		"cmd_hold": ["M12 3l7 3v6c0 4.5-3 7.5-7 9c-4-1.5-7-4.5-7-9V6Z"],
		"cmd_attack": ["M5 19L17 7M17 7V3.5M17 7h3.5M13.5 3.5L20.5 10.5M5 19l-1.5 1.5M8 16l-3-3"],
	}


static func icon_tex(kind: String, level := 0) -> Texture2D:
	if _paths.is_empty():
		_build_paths()
	var levels: Array = _paths[kind]
	level = mini(level, levels.size() - 1)
	var key := "%s%d" % [kind, level]
	if not _icons.has(key):
		var img := Image.new()
		img.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="#fff" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="%s"/></svg>' % levels[level], ICON_SCALE)
		img.generate_mipmaps()
		_icons[key] = ImageTexture.create_from_image(img)
	return _icons[key]


## Icon centred on `at`. Pass the caller's current draw transform as `base` when rotating.
static func icon(ci: CanvasItem, kind: String, at: Vector2, size: float, col: Color, level := 0, rot := 0.0, base := Transform2D.IDENTITY) -> void:
	var tex := icon_tex(kind, level)
	if rot == 0.0:
		ci.draw_texture_rect(tex, Rect2(at - Vector2.ONE * size / 2.0, Vector2.ONE * size), false, col)
		return
	ci.draw_set_transform_matrix(base * Transform2D(rot, at))
	ci.draw_texture_rect(tex, Rect2(-size / 2.0, -size / 2.0, size, size), false, col)
	ci.draw_set_transform_matrix(base)
