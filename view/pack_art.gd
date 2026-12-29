extends RefCounted
## What the pack of a hero looks like: some of its units together on a floor in its colour, out of the game's own sheets and alive, on his card on the
## page of Start; its sign beside whoever plays it, and a line about it. View only.

const Ui := preload("res://view/ui.gd")
const Rich := preload("res://view/rich.gd")
const Sprites := preload("res://view/sprites.gd")
const Motion := preload("res://view/motion.gd")
const Words := preload("res://view/words.gd")
const D := preload("res://sim/squad_defs.gd")
const R := preload("res://sim/rounds_defs.gd")

const LEAST := 44.0 # art pixels a picture shows of its scene from top to bottom; more where whole screen pixels to an art pixel ask for it
const GROUND := 15.0 # of them are floor
const PACE := 7.0 # frames a second
const COLORS := {"beasts": "d2553f", "plants": "6fae5a", "humans": "7f9bd1"}

## Whom one sees of the pack of each hero, from the left to the right: what is his alone, and what his rule is for.
const SHOWN := {
	"night_agent": ["marksman", "chopper", "nightshade", "snapmine", "nightthorn"],
	"copyvine": ["thornblade", "kite_bloom", "blight_lord", "pollen_mother", "snapper"],
	"grease_monk": ["chemist", "buggy", "war_engine", "chopper", "flamer"],
	"architect": ["glass_bud", "sun_reed", "ironbark", "gourd_roller", "longthorn"],
	"mole": ["croc", "bear", "rhino", "whip_worm", "devourer"],
	"duplicator": ["twinbud", "heartwood", "elder_bloom", "everoak", "thornblade"],
	"iron_sergeant": ["guard", "battle_bus", "archer", "herald", "conscript"],
	"brood_matron": ["wolf", "bat", "nest", "gobbler", "puffer"],
	"marshal": ["arbalest", "bomber", "thunderer", "howitzer", "sapper"],
	"stoker": ["ironthorn", "blightwing", "mammoth", "rhino", "bear"],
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
	return Color(COLORS[pack])


## Some units of the pack of `who` side by side in `r`, under its sign and name. `lit` when he is picked or pointed at, `aside` how far the pointer is
## from its middle (-1 to 1), and `since` how many seconds ago he was picked.
static func draw(ci: CanvasItem, who: Dictionary, r: Rect2, lit: bool, time: float, aside := 0.0, since := INF) -> void:
	var col := color(who.pack)
	Ui.stage(ci, r, col, lit)
	r = Ui.snapped_rect(r)
	var s := Sprites.screen_scale(ci)
	var k := maxf(1.0, floorf(r.size.y / LEAST * s)) / s
	_floor(ci, r, r.end.y - GROUND * k, col, lit, k)
	var some: Array = SHOWN.get(who.key, [])
	for i: int in range(1, some.size(), 2) + range(0, some.size(), 2): # those further back first
		var kind: String = some[i]
		var info: Dictionary = Rich._info[Rich.art(kind)]
		var foot := Vector2(r.get_center().x + ((i + 0.5) / some.size() - 0.5) * r.size.x * 0.94 + aside * 3.0, r.end.y - (9.0 if i % 2 else 3.0) * k)
		_shadow(ci, foot, float(info.n) * 0.34, k, r)
		var up: float = (6.0 if D.stats(kind).get("air", false) else 0.0) + 3.0 * Motion.hop(since - 0.04 * i)
		_stand(ci, kind, foot - Vector2(0, up * k), k, r, int(time * PACE) + i * 3, i > some.size() / 2, Color.WHITE.darkened(0.0 if lit else 0.2))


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
static func _stand(ci: CanvasItem, kind: String, foot: Vector2, k: float, frame: Rect2, n: int, left: bool, tint: Color) -> void:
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
	var sheet: Texture2D = Rich._load(Rich.art(kind) + "_sheet.png")
	part.position += Rich.cell_at(sheet, int(info.anims.idle[0]) + n % int(info.anims.idle[1]), int(info.cell))
	ci.draw_texture_rect_region(sheet, Rect2(shown.position, Vector2(-shown.size.x if left else shown.size.x, shown.size.y)), part, tint)


const HEART := [".##.##.", "#######", "#######", ".#####.", "..###..", "...#..."]


## The mark of the favorite with its middle at `at`, `k` UI pixels to one of its own: full, or only its shape.
static func heart(ci: CanvasItem, at: Vector2, full: bool, k := 1, lit := false) -> void:
	var p := Ui.P * k
	var from := Ui.snap(at - Vector2(HEART[0].length(), HEART.size()) * p / 2.0)
	var spots: Array = []
	for y in HEART.size():
		for x: int in HEART[y].length():
			if HEART[y][x] == "#":
				spots.append(from + Vector2(x, y) * p)
	for q: Vector2 in spots:
		ci.draw_rect(Ui.snapped_rect(Rect2(q, Vector2.ONE * p).grow(Ui.P)), Ui.INK)
	var fill := Ui.BAD.lightened(0.18) if full else Ui.PLATE.lightened(0.1)
	for q: Vector2 in spots:
		ci.draw_rect(Ui.snapped_rect(Rect2(q, Vector2.ONE * p)), fill.lightened(0.2) if lit else fill)
	ci.draw_rect(Ui.snapped_rect(Rect2(from + Vector2(1, 1) * p, Vector2.ONE * p)), fill.lightened(0.55 if full else 0.15))
