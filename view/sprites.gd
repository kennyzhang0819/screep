extends RefCounted
## Squad defense art. A kind with art/pixel/<kind>.png (and optionally a walk frame
## <kind>_1.png, and attack poses <kind>_atk.png / _atk1.png) is drawn as pixel art: every art pixel is TEXEL board units, so a 16 px troop
## covers one tile and a 48 px ship three, and the sprite only mirrors, never turns. Any kind
## without one falls back to its Fluent emoji. art/pixel has a .gdignore: PNGs are read as bytes.

const Fluent := preload("res://view/fluent.gd")
const Rich := preload("res://view/rich.gd")
const D := preload("res://sim/squad_defs.gd")
const Pix := preload("res://view/pix.gd")

const CELL := 128 # pixels per baked frame
const S := 1.0 # drawing units: a figure spans about -50..50

const INK := Color("111827")
const TEAM := Color("3b82f6")
const TEAM_DARK := Color("1d4ed8")
const STEEL := Color("94a3b8")
const STEEL_DARK := Color("475569")
const SKIN := Color("e5e7eb")

## kind -> frames
const KINDS := {
	"guard": 2, "archer": 2, "flamer": 2, "medic": 2, "sapper": 2,
	"warden": 2, "sage": 2, "dragon": 2, "titan": 2,
	"basic": 2, "fast": 2, "tank": 2, "spitter": 2, "boss": 2,
	"glue": 1, "flame": 1, "mortar": 1, "lightning": 1, "laser": 1, "base": 1, "stone": 1,
}

static var _tex := {} # "kind:frame" -> Texture2D

static var pixel_dir := "res://art/pixel/" # tests and tools may point it elsewhere
const TEXEL := 3.0 # board units per art pixel: TILE / 16
static var _px := {} # "kind", "kind_1", "kind_atk" or "kind_atk1" -> Texture2D, null when there is no file
const ATK := 3 # frame: the attack pose, <kind>_atk.png (the blow, shot or heal)
const WIND := 4 # frame: the wind-up before it, <kind>_atk1.png


## The pixel art for a kind (frame 1: its walk frame, ATK / WIND its attack poses), or null.
## Nearest filtering rides on the texture itself, so it stays crisp on any canvas item.
static func pixel(kind: String, frame := 0) -> Texture2D:
	if Rich.has(kind):
		return Rich.still(kind) if frame == 0 else null
	var key := kind if frame == 0 else kind + "_atk" if frame == ATK else kind + "_atk1" if frame == WIND else "%s_%d" % [kind, frame]
	if not _px.has(key):
		var t: Texture2D = null
		var path := pixel_dir + key + ".png"
		if kind != "" and FileAccess.file_exists(path):
			var img := Image.new()
			if img.load_png_from_buffer(FileAccess.get_file_as_bytes(path)) == OK:
				var ct := CanvasTexture.new()
				ct.diffuse_texture = ImageTexture.create_from_image(img)
				ct.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				t = ct
		_px[key] = t
	return _px[key]


## The art drawn for a frame: a missing wind-up falls back to the attack pose, and any missing
## frame to the standing sprite.
static func frame_tex(kind: String, frame: int) -> Texture2D:
	if frame == WIND and pixel(kind, WIND) == null:
		frame = ATK
	if frame != 0 and pixel(kind, frame) != null:
		return pixel(kind, frame)
	return pixel(kind)


## Forgets loaded pixel art, so new files are picked up.
static func forget() -> void:
	_px.clear()


## How big a kind draws, in board units: its pixel canvas times TEXEL, else `fallback` square.
static func dims(kind: String, fallback: float) -> Vector2:
	if Rich.has(kind):
		return Rich.dims(kind)
	var t := pixel(kind)
	return Vector2(t.get_size()) * TEXEL if t != null else Vector2.ONE * fallback


## Where pixel art centred on `at` lands: its canvas times TEXEL, its corner on a whole screen
## pixel, so it glides. Tilt becomes a lean of up to two art pixels.
## A small picture at `size` screen pixels. At a whole multiple of its own size it is the picture itself; in between, where whole
## pixels cannot do it, one that is scaled smoothly once.
static func sized(name: String, size: int) -> Texture2D:
	var t := pixel(name)
	if t == null or size % t.get_width() == 0:
		return t
	var key := "%s@%d" % [name, size]
	if not _px.has(key):
		var img: Image = (t as CanvasTexture).diffuse_texture.get_image()
		img.convert(Image.FORMAT_RGBA8)
		img.resize(size * 8, size * 8, Image.INTERPOLATE_NEAREST)
		img.resize(size, size, Image.INTERPOLATE_TRILINEAR)
		_px[key] = ImageTexture.create_from_image(img)
	return _px[key]


static func pixel_rect(kind: String, at: Vector2, frame := 0, tilt := 0.0) -> Rect2:
	var t := frame_tex(kind, frame)
	if t == null:
		return Rect2(at, Vector2.ZERO)
	var size := Vector2(t.get_size()) * TEXEL
	return Rect2(Pix.snap(at - size / 2.0 + Vector2(clampf(tilt * 5.0, -2.0, 2.0) * TEXEL, 0.0)), size)


## Pixel art upright, mirrored to face left or right; it never turns.
static func _draw_pixel(ci: CanvasItem, kind: String, t: Texture2D, frame: int, at: Vector2, angle: float, base: Transform2D, tint: Color, tilt: float) -> void:
	t = frame_tex(kind, frame)
	var r := pixel_rect(kind, at, frame, tilt)
	var xf := Transform2D(0.0, Vector2(-1.0, 1.0), 0.0, r.position + Vector2(r.size.x, 0.0)) if cos(angle) < -0.2 else Transform2D(0.0, r.position)
	ci.draw_set_transform_matrix(base * xf)
	ci.draw_texture_rect(t, Rect2(Vector2.ZERO, r.size), false, tint)
	ci.draw_set_transform_matrix(base)


static func ready() -> bool:
	return not _tex.is_empty()


static func bake(host: Node) -> void:
	var names: Array = []
	for k: String in KINDS:
		for f in KINDS[k]:
			names.append([k, f])
	var cols := 8
	var vp := SubViewport.new()
	vp.transparent_bg = true
	vp.size = Vector2i(cols, ceili(names.size() / float(cols))) * CELL
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var sheet := Node2D.new()
	sheet.draw.connect(func() -> void:
		for i in names.size():
			var mid := (Vector2(i % cols, i / cols) + Vector2(0.5, 0.5)) * CELL
			sheet.draw_set_transform(mid, 0.0, Vector2.ONE * CELL / 110.0)
			figure(sheet, names[i][0], names[i][1]))
	vp.add_child(sheet)
	host.add_child(vp)
	for i in 3:
		await host.get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	vp.queue_free()
	if img == null or img.is_empty():
		return
	for i in names.size():
		var cell := img.get_region(Rect2i(Vector2i(i % cols, i / cols) * CELL, Vector2i.ONE * CELL))
		cell.generate_mipmaps()
		_tex["%s:%d" % names[i]] = ImageTexture.create_from_image(cell)


## The figure centred on `at`: pixel art at its own size, else the emoji `size` pixels across,
## turned to `angle`; a plain disc until the bake is done.
static func draw(ci: CanvasItem, kind: String, frame: int, at: Vector2, size: float, angle: float, base: Transform2D, tint := Color.WHITE, tilt := 0.0) -> void:
	var p := pixel(kind)
	if p != null:
		_draw_pixel(ci, kind, p, frame, at, angle, base, tint, tilt)
		return
	if frame >= ATK:
		frame = 0
	var glyph := glyph(kind)
	if glyph != "":
		var e: Texture2D = Fluent.texture(glyph, size * screen_scale(ci, base))
		if e != null:
			_draw_emoji(ci, kind, e, frame, at, size, angle, base, tint, tilt)
			return
	if kind == "base":
		# Drawn as shapes every frame, so its edges stay sharp at any zoom.
		ci.draw_set_transform_matrix(base * Transform2D(angle, Vector2.ONE * size / 110.0, 0.0, at))
		figure(ci, kind, 0)
		ci.draw_set_transform_matrix(base)
		return
	var t: Texture2D = _tex.get("%s:%d" % [kind, frame % KINDS.get(kind, 1)])
	if t == null:
		ci.draw_circle(at, size * 0.3, tint * Color(0.6, 0.6, 0.6), true, -1.0, true)
		return
	ci.draw_set_transform_matrix(base * Transform2D(angle, at))
	ci.draw_texture_rect(t, Rect2(-Vector2.ONE * size / 2.0, Vector2.ONE * size), false, tint)
	ci.draw_set_transform_matrix(base)


## How many screen pixels one drawing unit of `ci` under `base` covers.
static func screen_scale(ci: CanvasItem, base := Transform2D.IDENTITY) -> float:
	return (ci.get_viewport().get_final_transform() * ci.get_global_transform_with_canvas() * base).get_scale().x


## Fluent Emoji flat for bugs, turrets and the hive. Squad units name theirs in their pack file
## ("emoji" in data/squad/packs/*.json). Creatures listed in TURN are seen from above and turn
## to walk; everyone else stands upright and only mirrors to face left or right.
const GLYPH := {
	"brute": "🧟‍♂️", "basic": "🧟", "fast": "🪳", "tank": "🪲", "spitter": "🦂", "boss": "🕷️",
	"glue": "🍯", "flame": "🔥", "mortar": "💣", "lightning": "⚡", "laser": "🔦", "autogun": "🔫", "briar": "🌵", "stew": "🍲", "rocket": "🚀", "repair": "💧", "barricade": "🚧", "stone": "🪨",
	"hive": "🏰",
}
## Which way each top-down creature's head points as drawn in the set.
const TURN := {"fast": -PI / 2.0, "tank": -PI / 2.0, "spitter": PI / 2.0, "boss": -PI / 2.0}


## The emoji a kind is drawn with, or "" for none.
static func glyph(kind: String) -> String:
	if GLYPH.has(kind):
		return GLYPH[kind]
	return D.UNITS[kind].get("emoji", "") if D.UNITS.has(kind) else ""


static func _draw_emoji(ci: CanvasItem, kind: String, t: Texture2D, frame: int, at: Vector2, size: float, angle: float, base: Transform2D, tint: Color, tilt := 0.0) -> void:
	var xf: Transform2D
	if TURN.has(kind):
		# A small sway while walking.
		var sway := 0.12 if frame == 1 else -0.12 if frame == 2 else 0.0
		xf = Transform2D(angle - TURN[kind] + sway + tilt, at)
	else:
		# Upright figures hop a little while walking and face the way they look.
		var hop := -size * 0.06 if frame == 1 else 0.0
		var flip := -1.0 if cos(angle) < -0.2 else 1.0
		# Vehicles in the set are drawn facing left.
		if D.UNITS.has(kind) and D.UNITS[kind].get("faces", "") == "left":
			flip = -flip
		xf = Transform2D(tilt, Vector2(flip, 1.0), 0.0, at + Vector2(0, hop))
	ci.draw_set_transform_matrix(base * xf)
	ci.draw_texture_rect(t, Rect2(-Vector2.ONE * size / 2.0, Vector2.ONE * size), false, tint)
	ci.draw_set_transform_matrix(base)


# --- shapes ---

static func _oval(ci: CanvasItem, c: Vector2, r: Vector2, fill: Color, line := INK, w := 3.0, rot := 0.0) -> void:
	var pts := PackedVector2Array()
	for i in 28:
		var a := i * TAU / 28.0
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y).rotated(rot))
	ci.draw_colored_polygon(pts, fill)
	pts.append(pts[0])
	if w > 0.0:
		ci.draw_polyline(pts, line, w, true)


static func _poly(ci: CanvasItem, pts: Array, fill: Color, line := INK, w := 3.0) -> void:
	var p := PackedVector2Array(pts)
	ci.draw_colored_polygon(p, fill)
	p.append(p[0])
	if w > 0.0:
		ci.draw_polyline(p, line, w, true)


static func _bar(ci: CanvasItem, a: Vector2, b: Vector2, w: float, fill: Color) -> void:
	ci.draw_line(a, b, INK, w + 5.0, true)
	ci.draw_line(a, b, fill, w, true)
	ci.draw_circle(a, (w + 5.0) / 2.0, INK, true, -1.0, true)
	ci.draw_circle(b, (w + 5.0) / 2.0, INK, true, -1.0, true)
	ci.draw_circle(a, w / 2.0, fill, true, -1.0, true)
	ci.draw_circle(b, w / 2.0, fill, true, -1.0, true)


## Two boots that swap forward and back between frames.
static func _feet(ci: CanvasItem, f: int, spread: float, size: float, col: Color) -> void:
	var step := 9.0 if f == 0 else -9.0
	_oval(ci, Vector2(step, -spread), Vector2(size, size * 0.6), col)
	_oval(ci, Vector2(-step, spread), Vector2(size, size * 0.6), col)


## Six legs that scissor between frames.
static func _legs(ci: CanvasItem, f: int, body: Vector2, reach: float, col: Color, w := 4.0) -> void:
	for side in [-1, 1]:
		for i in 3:
			var x := (i - 1) * body.x * 0.55
			var swing := (6.0 if (i + f) % 2 == 0 else -6.0)
			var root := Vector2(x, side * body.y * 0.6)
			var knee := Vector2(x + swing * 0.5, side * (body.y + reach * 0.55))
			var tip := Vector2(x + swing + (i - 1) * 6.0, side * (body.y + reach))
			ci.draw_polyline(PackedVector2Array([root, knee, tip]), INK, w + 3.0, true)
			ci.draw_polyline(PackedVector2Array([root, knee, tip]), col, w, true)


static func figure(ci: CanvasItem, kind: String, f: int) -> void:
	match kind:
		# --- squad ---
		"guard":
			_feet(ci, f, 14, 9, STEEL_DARK)
			_oval(ci, Vector2(-2, 0), Vector2(20, 27), TEAM)
			_oval(ci, Vector2(-4, -22), Vector2(11, 9), TEAM_DARK)
			_oval(ci, Vector2(-4, 22), Vector2(11, 9), TEAM_DARK)
			_poly(ci, [Vector2(16, -26), Vector2(30, -18), Vector2(32, 18), Vector2(16, 26), Vector2(20, 0)], STEEL)
			ci.draw_line(Vector2(24, -14), Vector2(26, 14), STEEL_DARK, 3.0, true)
			_oval(ci, Vector2(-4, 0), Vector2(12, 12), SKIN)
			ci.draw_line(Vector2(2, -5), Vector2(2, 5), INK, 3.0, true)
		"archer":
			_feet(ci, f, 11, 8, STEEL_DARK)
			_bar(ci, Vector2(-6, 8), Vector2(42, 8), 5.0, STEEL_DARK)
			_oval(ci, Vector2(-4, 0), Vector2(15, 20), TEAM)
			_oval(ci, Vector2(-14, 0), Vector2(7, 12), TEAM_DARK)
			_oval(ci, Vector2(6, 9), Vector2(6, 5), SKIN)
			_oval(ci, Vector2(-2, -2), Vector2(10, 10), Color("0f766e"))
			ci.draw_line(Vector2(3, -8), Vector2(3, 4), Color("5eead4"), 3.0, true)
		"flamer":
			_feet(ci, f, 13, 9, STEEL_DARK)
			_oval(ci, Vector2(-20, -9), Vector2(10, 9), Color("dc2626"))
			_oval(ci, Vector2(-20, 9), Vector2(10, 9), Color("dc2626"))
			_bar(ci, Vector2(0, 6), Vector2(36, 6), 8.0, STEEL_DARK)
			_poly(ci, [Vector2(34, -1), Vector2(44, -6), Vector2(44, 18), Vector2(34, 13)], STEEL)
			_oval(ci, Vector2(-2, 0), Vector2(17, 22), Color("ea580c"))
			_oval(ci, Vector2(0, -2), Vector2(10, 10), SKIN)
			_oval(ci, Vector2(4, -2), Vector2(5, 7), Color("fbbf24"), INK, 2.0)
		"medic":
			_feet(ci, f, 11, 8, STEEL_DARK)
			_oval(ci, Vector2(-3, 0), Vector2(15, 20), Color("f8fafc"))
			_poly(ci, [Vector2(-10, -4), Vector2(-4, -4), Vector2(-4, -10), Vector2(2, -10), Vector2(2, -4), Vector2(8, -4), Vector2(8, 2), Vector2(2, 2), Vector2(2, 8), Vector2(-4, 8), Vector2(-4, 2), Vector2(-10, 2)], Color("10b981"), INK, 2.0)
			_bar(ci, Vector2(8, 12), Vector2(24, 14), 4.0, Color("6ee7b7"))
			_oval(ci, Vector2(10, -2), Vector2(7, 7), SKIN)
		"sapper":
			_feet(ci, f, 12, 8, STEEL_DARK)
			for i in 3:
				_oval(ci, Vector2(-22, -10 + i * 10), Vector2(6, 5), Color("b91c1c"), INK, 2.0)
			_oval(ci, Vector2(-3, 0), Vector2(15, 21), Color("78350f"))
			_bar(ci, Vector2(-2, -8), Vector2(28, -12), 9.0, STEEL_DARK)
			_oval(ci, Vector2(30, -12), Vector2(5, 7), INK, INK, 0.0)
			_oval(ci, Vector2(2, 4), Vector2(9, 9), Color("fbbf24"))
		# --- champions ---
		"warden":
			_feet(ci, f, 20, 12, Color("57534e"))
			_poly(ci, [Vector2(-26, -30), Vector2(10, -36), Vector2(30, -14), Vector2(30, 14), Vector2(10, 36), Vector2(-26, 30), Vector2(-34, 0)], Color("a8a29e"))
			ci.draw_polyline(PackedVector2Array([Vector2(-20, -10), Vector2(-4, -2), Vector2(4, -18)]), Color("57534e"), 3.0, true)
			ci.draw_polyline(PackedVector2Array([Vector2(-14, 16), Vector2(6, 10), Vector2(16, 22)]), Color("57534e"), 3.0, true)
			_oval(ci, Vector2(8, 0), Vector2(11, 11), Color("78716c"))
			_oval(ci, Vector2(12, 0), Vector2(4, 4), Color("fbbf24"), INK, 0.0)
		"sage":
			_oval(ci, Vector2(-4, 0), Vector2(24, 26), Color("6d28d9"))
			_oval(ci, Vector2(-8, 0), Vector2(14, 16), Color("8b5cf6"), INK, 2.0)
			_bar(ci, Vector2(-10, 22), Vector2(36, 22), 4.0, Color("a16207"))
			_oval(ci, Vector2(38, 22), Vector2(8, 8), Color("c4b5fd"))
			_oval(ci, Vector2(38, 22), Vector2(4, 4), Color.WHITE, INK, 0.0)
			_oval(ci, Vector2(4, 0), Vector2(10, 10), SKIN)
			_oval(ci, Vector2(-2, 0), Vector2(8, 12), Color("ede9fe"), INK, 0.0)
		"dragon":
			var flap := 0.0 if f == 0 else 8.0
			_poly(ci, [Vector2(-6, -8), Vector2(-30, -46 + flap), Vector2(-4, -30), Vector2(14, -10)], Color("15803d"))
			_poly(ci, [Vector2(-6, 8), Vector2(-30, 46 - flap), Vector2(-4, 30), Vector2(14, 10)], Color("15803d"))
			_poly(ci, [Vector2(-44, 0), Vector2(-22, -8), Vector2(-22, 8)], Color("16a34a"))
			_oval(ci, Vector2(-6, 0), Vector2(24, 13), Color("22c55e"))
			_oval(ci, Vector2(24, 0), Vector2(12, 9), Color("4ade80"))
			_oval(ci, Vector2(28, -4), Vector2(2.5, 2.5), Color("fde047"), INK, 0.0)
			_oval(ci, Vector2(28, 4), Vector2(2.5, 2.5), Color("fde047"), INK, 0.0)
		"titan":
			_feet(ci, f, 22, 13, STEEL_DARK)
			_oval(ci, Vector2(-4, -30), Vector2(14, 12), STEEL)
			_oval(ci, Vector2(-4, 30), Vector2(14, 12), STEEL)
			_oval(ci, Vector2(-6, 0), Vector2(26, 32), Color("334155"))
			_oval(ci, Vector2(20, -24), Vector2(11, 11), STEEL_DARK)
			_oval(ci, Vector2(20, 24), Vector2(11, 11), STEEL_DARK)
			_oval(ci, Vector2(6, 0), Vector2(13, 13), Color("64748b"))
			ci.draw_line(Vector2(12, -6), Vector2(12, 6), Color("f87171"), 4.0, true)
		# --- bugs ---
		"basic":
			_legs(ci, f, Vector2(18, 13), 14, Color("7f1d1d"))
			_oval(ci, Vector2(-4, 0), Vector2(20, 16), Color("dc2626"))
			ci.draw_line(Vector2(-22, 0), Vector2(10, 0), INK, 2.5, true)
			_oval(ci, Vector2(-8, -7), Vector2(3.5, 3.5), INK, INK, 0.0)
			_oval(ci, Vector2(-8, 7), Vector2(3.5, 3.5), INK, INK, 0.0)
			_oval(ci, Vector2(18, 0), Vector2(8, 9), Color("450a0a"))
			ci.draw_polyline(PackedVector2Array([Vector2(22, -6), Vector2(30, -9), Vector2(32, -3)]), INK, 3.0, true)
			ci.draw_polyline(PackedVector2Array([Vector2(22, 6), Vector2(30, 9), Vector2(32, 3)]), INK, 3.0, true)
		"fast":
			_legs(ci, f, Vector2(22, 8), 18, Color("713f12"), 3.0)
			_oval(ci, Vector2(-8, 0), Vector2(22, 9), Color("ca8a04"))
			_oval(ci, Vector2(18, 0), Vector2(8, 7), Color("854d0e"))
			ci.draw_line(Vector2(24, -3), Vector2(44, -14), INK, 2.0, true)
			ci.draw_line(Vector2(24, 3), Vector2(44, 14), INK, 2.0, true)
		"tank":
			_legs(ci, f, Vector2(24, 22), 14, Color("1e293b"), 6.0)
			_oval(ci, Vector2(-4, 0), Vector2(30, 26), Color("475569"))
			for i in 3:
				ci.draw_arc(Vector2(-14 + i * 10, 0), 22.0 - i * 4.0, -1.1, 1.1, 12, INK, 3.0, true)
			_oval(ci, Vector2(26, 0), Vector2(11, 14), Color("1e293b"))
			_poly(ci, [Vector2(32, -10), Vector2(46, -16), Vector2(36, -2)], Color("cbd5e1"))
			_poly(ci, [Vector2(32, 10), Vector2(46, 16), Vector2(36, 2)], Color("cbd5e1"))
		"spitter":
			_legs(ci, f, Vector2(16, 11), 12, Color("3f6212"))
			_oval(ci, Vector2(-12, 0), Vector2(20, 17), Color("65a30d"))
			_oval(ci, Vector2(-14, 0), Vector2(10, 8), Color("bef264"), INK, 0.0)
			_oval(ci, Vector2(12, 0), Vector2(11, 10), Color("365314"))
			_bar(ci, Vector2(18, 0), Vector2(32, 0), 6.0, Color("a3e635"))
		"boss":
			_legs(ci, f, Vector2(30, 24), 18, Color("4c0519"), 7.0)
			_oval(ci, Vector2(-8, 0), Vector2(34, 28), Color("9f1239"))
			for i in 4:
				_poly(ci, [Vector2(-30 + i * 14, -24), Vector2(-24 + i * 14, -38), Vector2(-18 + i * 14, -22)], Color("fda4af"))
				_poly(ci, [Vector2(-30 + i * 14, 24), Vector2(-24 + i * 14, 38), Vector2(-18 + i * 14, 22)], Color("fda4af"))
			_oval(ci, Vector2(28, 0), Vector2(14, 16), Color("4c0519"))
			_oval(ci, Vector2(32, -7), Vector2(3, 3), Color("fde047"), INK, 0.0)
			_oval(ci, Vector2(32, 7), Vector2(3, 3), Color("fde047"), INK, 0.0)
		# --- turrets: a head that turns, on a separate base ---
		"base":
			_poly(ci, [Vector2(-34, -24), Vector2(-24, -34), Vector2(24, -34), Vector2(34, -24), Vector2(34, 24), Vector2(24, 34), Vector2(-24, 34), Vector2(-34, 24)], STEEL_DARK)
			_oval(ci, Vector2.ZERO, Vector2(20, 20), STEEL, INK, 2.0)
			for p in [Vector2(-25, -25), Vector2(25, -25), Vector2(25, 25), Vector2(-25, 25)]:
				_oval(ci, p, Vector2(3, 3), SKIN, INK, 1.5)
		"glue":
			_bar(ci, Vector2(0, 0), Vector2(32, 0), 9.0, STEEL_DARK)
			_oval(ci, Vector2(-4, 0), Vector2(18, 18), Color("f59e0b"))
			_oval(ci, Vector2(-8, -5), Vector2(6, 5), Color("fde68a"), INK, 0.0)
		"flame":
			_poly(ci, [Vector2(4, -8), Vector2(38, -16), Vector2(38, 16), Vector2(4, 8)], STEEL_DARK)
			_oval(ci, Vector2(-6, 0), Vector2(18, 18), Color("ea580c"))
			_oval(ci, Vector2(-6, 0), Vector2(7, 7), Color("fbbf24"), INK, 0.0)
		"mortar":
			_oval(ci, Vector2(0, 0), Vector2(22, 22), Color("92400e"))
			_oval(ci, Vector2(10, 0), Vector2(14, 14), STEEL_DARK)
			_oval(ci, Vector2(12, 0), Vector2(8, 8), INK, INK, 0.0)
		"lightning":
			_oval(ci, Vector2.ZERO, Vector2(20, 20), Color("1e3a8a"))
			for r in [15.0, 10.0]:
				ci.draw_arc(Vector2.ZERO, r, 0.0, TAU, 24, Color("60a5fa"), 3.0, true)
			_oval(ci, Vector2.ZERO, Vector2(6, 6), Color.WHITE, INK, 0.0)
		"laser":
			_bar(ci, Vector2(-4, 0), Vector2(44, 0), 7.0, STEEL)
			_oval(ci, Vector2(-6, 0), Vector2(16, 16), Color("b91c1c"))
			_oval(ci, Vector2(44, 0), Vector2(5, 5), Color("fca5a5"), INK, 0.0)
		"stone":
			_poly(ci, [Vector2(-22, -14), Vector2(-4, -24), Vector2(20, -16), Vector2(24, 8), Vector2(6, 24), Vector2(-18, 18)], Color("a8a29e"))
			ci.draw_polyline(PackedVector2Array([Vector2(-8, -12), Vector2(2, 0), Vector2(-4, 12)]), Color("57534e"), 3.0, true)
