extends RefCounted
## What a pack looks like: its picture on the page of Start, some of its units together on a floor in its colour, out of the game's own sheets and
## alive; its sign beside whoever plays it, and a line about it. View only.

const Ui := preload("res://view/ui.gd")
const Rich := preload("res://view/rich.gd")
const Sprites := preload("res://view/sprites.gd")
const Motion := preload("res://view/motion.gd")
const Words := preload("res://view/words.gd")
const R := preload("res://sim/rounds_defs.gd")

const LEAST := Vector2(140, 72) # art pixels a picture shows of its scene; more where whole screen pixels to an art pixel ask for it
const GROUND := 17.0 # of them are floor
const PACE := 7.0 # frames a second
enum {SHAPE, BEHIND, FRONT}

## Who is where, from the back to the front: [kind, how far from the middle to the side (-1 to 1), art pixels its feet are over the picture's lower edge,
## whether it looks to the left, where it stands]. SHAPE is only a shape against the sky, BEHIND is cut off by the floor.
const SCENES := {
	"beasts": {"color": "d2553f", "who": [
		["bat", 0.62, 48, true, SHAPE], ["bat", 0.9, 38, true, SHAPE],
		["dragon", -0.66, -40, false, BEHIND], ["pack_alpha", -0.64, 7, false, FRONT], ["rhino", 0.76, 6, true, FRONT], ["wolf", 0.06, 3, false, FRONT]]},
	"plants": {"color": "6fae5a", "who": [
		["sun_reed", 0.72, 14, true, SHAPE], ["heartwood", -0.86, 15, false, SHAPE],
		["canopy_ark", 0.12, 16, false, BEHIND], ["elder_bloom", -0.56, 7, false, FRONT], ["ironbark", 0.68, 7, false, FRONT], ["sporecaller", 0.1, 3, false, FRONT]]},
	"humans": {"color": "7f9bd1", "who": [
		["cruiser", 0.5, 20, false, BEHIND],
		["war_engine", -0.2, 9, false, FRONT], ["walker", -0.74, 7, false, FRONT], ["lightning", 0.82, 8, false, FRONT], ["flame", 0.52, 5, false, FRONT], ["guard", 0.22, 3, false, FRONT]]},
}


## Which pack `who` plays, and what is special about it.
static func says(who: Dictionary) -> String:
	if not who.has("pack"):
		return ""
	var pack: Dictionary = R.PACKS[who.pack]
	return "%s: %s" % [pack.name, Words.fill(pack.rule, pack)]


## The sign of the pack `who` plays, as big as fits in `room`, its left end and its middle at `at`.
static func sign(ci: CanvasItem, who: Dictionary, at: Vector2, room := 22.0) -> void:
	if not who.has("pack"):
		return
	var pic := Sprites.pixel(R.PACKS[who.pack].icon)
	var s := Sprites.screen_scale(ci)
	var size := Vector2(pic.get_size()) * maxf(1.0, floorf(room * s / pic.get_width())) / s
	ci.draw_texture_rect(pic, Rect2((Vector2(at.x, at.y - size.y / 2.0) * s).round() / s, size), false)


static func color(pack: String) -> Color:
	return Color(SCENES[pack].color)


## The picture of `pack` in `r`. `lit` when it is picked or pointed at, `aside` how far the pointer is from its middle (-1 to 1), and `since` how many
## seconds ago it was picked.
static func draw(ci: CanvasItem, pack: String, r: Rect2, lit: bool, time: float, aside := 0.0, since := INF) -> void:
	var col := color(pack)
	Ui.stage(ci, r, col, lit)
	r = Ui.snapped_rect(r)
	var s := Sprites.screen_scale(ci)
	var k := maxf(1.0, floorf(minf(r.size.x / LEAST.x, r.size.y / LEAST.y) * s)) / s
	var sky := Vector2(r.position.x + r.size.x * 0.5, r.end.y - GROUND * k)
	var sun := minf(sky.y - r.position.y, r.size.x) * 0.44
	ci.draw_circle(Vector2(sky.x - aside * 3.0, r.position.y + (sky.y - r.position.y) * 0.5), sun, Color(col.lightened(0.25), 0.3 if lit else 0.16), true, -1.0, true)
	var who: Array = SCENES[pack].who
	var paved := false
	for i in who.size():
		var at: int = who[i][4]
		if at == FRONT and not paved:
			paved = true
			_floor(ci, r, sky.y, col, lit, k)
		var foot := Vector2(sky.x + who[i][1] * r.size.x / 2.0 + aside * [-3.0, 0.0, 4.0][at], r.end.y - who[i][2] * k)
		var tint: Color = [col.darkened(0.45), Color.WHITE.lerp(col, 0.3).darkened(0.1), Color.WHITE][at].darkened(0.0 if lit else 0.2)
		if at == FRONT:
			_shadow(ci, foot, float(Rich._info[Rich.art(who[i][0])].n) * 0.42, k, r)
		_stand(ci, who[i][0], foot - Vector2(0, Motion.hop(since - 0.04 * i) * 3.0 * at * k), k, r, int(time * PACE) + i * 3, who[i][3], tint, at == SHAPE)


static func _floor(ci: CanvasItem, r: Rect2, y: float, col: Color, lit: bool, k: float) -> void:
	var top := col.darkened(0.36 if lit else 0.52)
	ci.draw_rect(Ui.snapped_rect(Rect2(r.position.x, y, r.size.x, r.end.y - y)), top)
	ci.draw_rect(Ui.snapped_rect(Rect2(r.position.x, y, r.size.x, k)), top.lightened(0.18))
	ci.draw_rect(Ui.snapped_rect(Rect2(r.position.x, r.end.y - 5.0 * k, r.size.x, 5.0 * k)), top.darkened(0.22))


static func _shadow(ci: CanvasItem, foot: Vector2, half: float, k: float, frame: Rect2) -> void:
	for y in range(-2, 3):
		var wide := roundf(half * sqrt(1.0 - y * y / 7.0)) * k
		ci.draw_rect(Ui.snapped_rect(Rect2(foot.x - wide, foot.y + y * k, 2.0 * wide, k)).intersection(frame), Color(Ui.INK, 0.35))


## One of them with its feet at `foot`, `k` HUD units to an art pixel, cut off where `frame` ends.
static func _stand(ci: CanvasItem, kind: String, foot: Vector2, k: float, frame: Rect2, n: int, left: bool, tint: Color, flat: bool) -> void:
	if not Rich.has(kind):
		return
	var info: Dictionary = Rich._info[Rich.art(kind)]
	var cell := float(info.cell)
	var from := Ui.snap(foot - Vector2(cell / 2.0, (cell + float(info.n)) / 2.0) * k)
	var shown := Rect2(from, Vector2.ONE * cell * k).intersection(frame)
	if not shown.has_area():
		return
	var part := Rect2((shown.position - from) / k, shown.size / k)
	if left:
		part.position.x = cell - part.end.x
	var sheet: Texture2D = _shape(kind) if flat else Rich._load(Rich.art(kind) + "_sheet.png")
	part.position += Rich.cell_at(sheet, int(info.anims.idle[0]) + n % int(info.anims.idle[1]), int(info.cell))
	ci.draw_texture_rect_region(sheet, Rect2(shown.position, Vector2(-shown.size.x if left else shown.size.x, shown.size.y)), part, tint)


static var _shapes := {} # kind -> its sheet, all white


static func _shape(kind: String) -> Texture2D:
	if not _shapes.has(kind):
		var img: Image = Rich._load(Rich.art(kind) + "_sheet.png").diffuse_texture.get_image()
		img.convert(Image.FORMAT_RGBA8)
		var info: Dictionary = Rich._info[Rich.art(kind)]
		img = img.get_region(Rect2i(0, 0, (int(info.anims.idle[0]) + int(info.anims.idle[1])) * int(info.cell), int(info.cell)))
		var data := img.get_data()
		for i in range(0, data.size(), 4):
			data[i] = 255
			data[i + 1] = 255
			data[i + 2] = 255
		_shapes[kind] = ImageTexture.create_from_image(Image.create_from_data(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8, data))
	return _shapes[kind]
