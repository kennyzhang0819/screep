extends RefCounted
## The rich style (art/rich/, drawn by tools/pixel/rich/): sheets of named animations per kind and
## sheets of effect sprites. Off unless `on`; a kind it lacks keeps its art/pixel sprite. Like that
## art it is drawn at TEXEL board units per art pixel, gliding by screen pixels, facing right, only mirrored.

const Pix := preload("res://view/pix.gd")
const D := preload("res://sim/squad_defs.gd")
const Arena := preload("res://view/arena.gd")
const DIR := "res://art/rich/"
const T := 3.0 # board units per art pixel, as Pix.T
const AIMS := [-60.0, -30.0, 0.0, 30.0, 60.0] # degrees a gun can point, facing right
const INKS := {"leaf": "1f5132", "cyan": "165f86", "gold": "864617", "leather": "54301f", "stone": "3d3f50", "red": "77172f", "ice": "3a6fae", "pink": "8b2766"} # a material's deep tone, for stains
const DIRS := 9 # directions of a turned effect, from straight up to straight down

const PACKS := ["humans", "machines", "structures", "beasts", "plants", "icons",
	"humans_new", "humans_air", "beasts_new", "beasts_air", "plants_new", "plants_air", "icons_new", "zombies_new", "zombies_run", "zombie_hulk", "zombie_crawler", "zombie_brute", "zombie_small", "orcs", "ice", "humans_more", "humans_heroes", "beasts_more", "beasts_heroes", "beast_titan", "beast_dragon", "beast_rhino", "unit_ambulance", "unit_bomber", "unit_rover", "unit_battle_bus", "unit_thunderer", "unit_seed_gate", "unit_bear", "humans_late", "humans_fort", "beasts_late", "beasts_brood", "beasts_wild", "plants_late", "plants_bond", "plants_grown", "icons_more", "plants_more", "plants_heroes", "specials", "specials_more", "commands", "missions", "missions_more", "annexes", "town_marshal", "town_shepherd", "town_fence", "town_stoker", "town_architect", "town_gardener",
	"army_marshal", "army_shepherd", "army_fence", "army_stoker", "army_architect", "army_gardener", "army_homes", "portraits"] # manifests of kinds
const FX := ["common", "beasts", "plants", "humans_new", "humans_air", "beasts_new", "beasts_air", "plants_new", "plants_air", "icons_new", "zombies_big", "zombies_new", "humans_more", "humans_heroes", "beasts_more", "beasts_heroes", "beasts_brood", "beasts_wild", "humans_fort", "plants_bond", "plants_grown", "plants_more", "plants_heroes", "specials", "specials_more", "structures", "humans_late", "orcs", "ice"] # manifests of effect sheets

const SAME := {"slinger": "basic_b", "zombie": "basic", "zombie_c": "basic_c", "zombie_slinger": "basic_b", "zombie_runner": "runner", "zombie_brute": "brute",
	"zombie_seer": "seer", "zombie_bloater": "bloater", "zombie_ghoul": "ghoul", "zombie_caller": "caller", "zombie_hulk": "hulk", "zombie_alpha": "hulk", 
	# waiting for their own sheets: a land is played once `drawn` is true for it in data/rounds/zombies.json
	"tomb_guard": "brute", "tomb_archer": "basic_b", "tomb_scarab": "runner", "tomb_cobra": "bloater", "tomb_worm": "brute", "tomb_scorpion": "crawler", "tomb_claw": "brute", "tomb_tail": "brute", "sea_crab": "brute", "sea_trident": "basic_b", "sea_jelly": "ghoul", "sea_siren": "seer", "sea_king": "hulk", "sea_hermit": "hulk", "sea_hermit_bare": "brute", "dragon_whelp": "ghoul", "dragon_drake": "dragon", "dragon_wyvern": "brute", "dragon_nest": "brute", "dragon_horn": "brute", "dragon_near": "hulk", "dragon_far": "brute",
	"zombie_gravemaw": "crawler", "gravemaw": "crawler"} # a kind drawn with another's sheets

## The commander whose army is on screen, or "". A kind he has drawings of his own for, `<army>_<kind>`, wears them
## wherever it is shown (docs/missions/commanders.md).
static var army := "":
	set(who):
		if who != army:
			army = who
			if not _worns.has(who):
				_worns[who] = {}
				_all_cuts[who] = {}
			_worn = _worns[who]
			_cuts = _all_cuts[who]
static var _worns := {"": {}} # army -> its _worn: a match shows two armies at once
static var _worn: Dictionary = _worns[""] # kind -> the name its art goes by
const WIDEST := 8192 # a texture may be
static var on := false
static var _info := {} # kind -> its entry in a pack's manifest
static var _fx := {} # effect sheet -> its entry in an effects manifest
static var _tex := {} # file -> Texture2D
static var keeps := false # whether somebody wants the pictures of the sheets for one of his own
static var _like := {} # a kind with the rules of another and no sheets of its own -> whose it wears
static var fresh := {} # file -> Image of those loaded since he took them
static var _sheets := {} # name of a kind's art -> [its entry, its sheet, its still], looked up for every body in every frame
static var _fx_sheets := {} # effect sheet -> [its cell, its picture]


static func enable(yes: bool) -> void:
	on = yes
	if on and _info.is_empty():
		for p: String in PACKS:
			_info.merge(_json(p + ".json"))
		for p: String in FX:
			_fx.merge(_json("fx/" + p + ".json"))
		on = not _info.is_empty()
		for k: String in SAME if on else {}:
			_info[k] = _info[SAME[k]]
		for k: String in D.UNITS if on else {}:
			if D.UNITS[k].has("like") and not _info.has(k):
				_like[k] = SAME.get(D.UNITS[k].like, D.UNITS[k].like)
				_info[k] = _info[_like[k]]


static func _json(file: String) -> Dictionary:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(DIR + file)) if FileAccess.file_exists(DIR + file) else null
	return d if d is Dictionary else {}


static func _load(file: String) -> Texture2D:
	if not _tex.has(file):
		var img := Image.new()
		var t: CanvasTexture = null
		if FileAccess.file_exists(DIR + file) and img.load_png_from_buffer(FileAccess.get_file_as_bytes(DIR + file)) == OK:
			t = CanvasTexture.new()
			img = _folded(img)
			t.diffuse_texture = ImageTexture.create_from_image(img)
			if keeps and file.ends_with("_sheet.png"):
				fresh[file] = img
			t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_tex[file] = t
	return _tex[file]


## The picture of a file, to be put on another sheet.
static func image(file: String) -> Image:
	if fresh.has(file):
		return fresh[file]
	var img := Image.new()
	return _folded(img) if FileAccess.file_exists(DIR + file) and img.load_png_from_buffer(FileAccess.get_file_as_bytes(DIR + file)) == OK else null


## A strip of cells that is longer than some graphics chips and browsers take, in rows below each other: cells go by `cell_at`.
static func _folded(img: Image) -> Image:
	if img.get_width() <= WIDEST:
		return img
	var cell := img.get_height()
	var many := WIDEST / cell
	var out := Image.create_empty(many * cell, ceili(img.get_width() / float(cell) / many) * cell, false, img.get_format())
	for y in out.get_height() / cell:
		out.blit_rect(img, Rect2i(y * many * cell, 0, many * cell, cell), Vector2i(0, y * cell))
	return out


## Where cell `n` of a kind's sheet is.
static func cell_at(sheet: Texture2D, n: int, cell: int) -> Vector2:
	var many := maxi(1, sheet.get_width() / cell)
	return Vector2(n % many, n / many) * cell


static func art(kind: String) -> String:
	var name: Variant = _worn.get(kind)
	if name == null:
		name = army + "_" + kind if army != "" and _info.has(army + "_" + kind) else SAME.get(kind, _like.get(kind, kind))
		_worn[kind] = name
	return name


static func has(kind: String) -> bool:
	return on and _info.has(art(kind))


static func _sheet(name: String) -> Array:
	var got: Variant = _sheets.get(name)
	if got == null:
		got = [_info.get(name, {}), _load(name + "_sheet.png"), _load(name + ".png")]
		_sheets[name] = got
	return got


## The kind cut to a square, for icons.
static func still(kind: String) -> Texture2D:
	return _sheet(art(kind))[2]


## How big a kind stands on the board, in board units (its frames are larger, to leave room for swings).
static func dims(kind: String) -> Vector2:
	return Vector2.ONE * float(_info[art(kind)].n) * T


## How far a kind stands out over its canvas, in board units, `sieged` in its other form: its bars and marks go above that.
static func head(kind: String, sieged := false) -> float:
	if not has(kind):
		return 0.0
	var i: Dictionary = _info[art(kind)]
	return float(i.s_up if sieged and i.has("s_up") else i.get("up", 0.0)) * T


## How many times its first drawing a kind is made (tools/pixel/rich/sizes.py): big ones move slower.
static func grown(kind: String) -> float:
	return float(_info[kind if _info.has(kind) else art(kind)].get("k", 1.0)) if has(kind) else 1.0


static func count(kind: String, anim: String) -> int:
	var anims: Dictionary = _info[art(kind)].anims
	return int(anims[anim][1]) if anims.has(anim) else 0


## A look for one of a crowd: "basic" has a sibling, "basic_c" ("basic_b" is the slinger).
static func look(kind: String, id: int) -> String:
	var k: String = [kind, kind + "_c"][id % 2]
	return k if _info.has(k) else kind


static func left(angle: float) -> bool:
	return cos(angle) < -0.05


## The angle folded onto the right half, in degrees: -90 up, 0 ahead, 90 down.
static func folded(angle: float) -> float:
	return rad_to_deg(atan2(sin(angle), absf(cos(angle))))


static func aim(angle: float) -> int:
	return clampi(roundi((folded(angle) + 60.0) / 30.0), 0, 4)


## Where shots leave a kind, from its centre in board units.
static func tip(kind: String, angle: float, sieged := false) -> Vector2:
	var i: Dictionary = _info[art(kind)]
	var p: Array = i.s_tip if sieged and i.has("s_tip") else i.aims[aim(angle)] if i.has("aims") else i.tip
	return Vector2(-p[0] if left(angle) else p[0], p[1]) * T


## Another named point (a smokestack), if the kind has it.
static func point(kind: String, what: String, angle: float) -> Vector2:
	var p: Array = _info[art(kind)].get(what, [0.0, 0.0])
	return Vector2(-p[0] if left(angle) else p[0], p[1]) * T


## Where the eye of a body is in this frame of its clip, from its centre, or INF if nobody has marked it.
static func eye(kind: String, anim: String, frame: int, angle: float) -> Vector2:
	var i: Dictionary = _info[art(kind)]
	if not i.has("eyes") or not i.anims.has(anim):
		return Vector2.INF
	var p: Array = i.eyes[int(i.anims[anim][0]) + posmod(frame, int(i.anims[anim][1]))]
	return Vector2(-p[0] if left(angle) else p[0], p[1]) * T


## What glows on a body that is hard to see: those pixels once more, at full strength. For nobody without "lights".
static func draw_lights(ci: CanvasItem, kind: String, anim: String, frame: int, at: Vector2, flip: bool) -> void:
	var i: Dictionary = _info[art(kind)]
	if not i.has("lights") or not i.anims.has(anim):
		return
	var its := _cut(kind)
	var n: int = int(i.anims[anim][0]) + posmod(frame, int(i.anims[anim][1]))
	var cell: int = its[2]
	var corner := Pix.snap(at - its[4] / 2.0)
	for q: Array in i.lights[n]:
		var from := Rect2(q[0], q[1], q[2], q[3])
		var to := Vector2(cell - q[0] - q[2] if flip else q[0], q[1])
		ci.draw_texture_rect_region(its[0], Rect2(corner + to * T, Vector2(-q[2] if flip else q[2], q[3]) * T), Rect2(from.position + Vector2(n % its[3], n / its[3]) * cell, from.size))


static func has_point(kind: String, what: String) -> bool:
	return _info[art(kind)].has(what)


static var _all_cuts := {"": {}} # army -> its _cuts
static var _cuts: Dictionary = _all_cuts[""] # kind -> [its sheet, its clips as [first cell, how many], how big a cell is, how many are in a row, that in board units]


static func _cut(kind: String) -> Array:
	var its := _sheet(art(kind))
	var clips := {}
	for a: String in its[0].get("anims", {}):
		clips[a] = PackedInt32Array([int(its[0].anims[a][0]), int(its[0].anims[a][1])])
	var cell := int(its[0].get("cell", 1))
	_cuts[kind] = [its[1], clips, cell, maxi(1, its[1].get_width() / cell) if its[1] != null else 1, Vector2.ONE * cell * T]
	return _cuts[kind]


## Every body in every frame comes through here.
static func draw(ci: CanvasItem, kind: String, anim: String, frame: int, at: Vector2, flip: bool, _base := Transform2D.IDENTITY, tint := Color.WHITE) -> void:
	var its: Variant = _cuts.get(kind)
	if its == null:
		its = _cut(kind)
	var t: Texture2D = its[0]
	var clip: Variant = its[1].get(anim)
	if t == null or clip == null:
		return
	var n: int = clip[0] + posmod(frame, clip[1])
	var cell: int = its[2]
	var many: int = its[3]
	var size: Vector2 = its[4]
	# A negative width mirrors the picture where it stands.
	ci.draw_texture_rect_region(t, Rect2(Pix.snap(at - size / 2.0), Vector2(-size.x, size.y) if flip else size), Rect2(n % many * cell, n / many * cell, cell, cell), tint)


static func _blit(ci: CanvasItem, t: Texture2D, src: Rect2, at: Vector2, flip: bool, _base: Transform2D, tint: Color) -> void:
	var size := src.size * T
	var p := Pix.snap(at - size / 2.0)
	# A negative width mirrors the picture where it stands.
	ci.draw_texture_rect_region(t, Rect2(p, Vector2(-size.x, size.y) if flip else size), src, tint)


# --- effect sheets ---

static var land: Dictionary = Arena.DUST.grove # what "earth" and "grit" are where one fights


static func has_fx(sheet: String) -> bool:
	return _fx.has(sheet)


static func fx_tex(sheet: String) -> Texture2D:
	return _load("fx/" + sheet + ".png")


static func fx_cell(sheet: String) -> float:
	return float(_fx[sheet].cell)


static func fx_row(sheet: String, name: String) -> int:
	return maxi(0, (_fx[sheet].names as Array).find(land.get(name, name)))


static func fx_frames(sheet: String) -> int:
	return int(_fx[sheet].frames)


## A cell of an effect sheet centred on `at`.
static func fx(ci: CanvasItem, sheet: String, row: int, frame: int, at: Vector2, base := Transform2D.IDENTITY, flip := false, tint := Color.WHITE) -> void:
	var its: Variant = _fx_sheets.get(sheet)
	if its == null:
		its = [fx_cell(sheet), fx_tex(sheet)]
		_fx_sheets[sheet] = its
	var c: float = its[0]
	_blit(ci, its[1], Rect2(frame * c, row * c, c, c), at, flip, base, tint)


## The same for a sheet with nine directions per name, turned to `angle`.
static func fx_dir(ci: CanvasItem, sheet: String, name: String, frame: int, at: Vector2, angle: float, base := Transform2D.IDENTITY, tint := Color.WHITE) -> void:
	var d := clampi(roundi((folded(angle) + 90.0) / 22.5), 0, DIRS - 1)
	fx(ci, sheet, fx_row(sheet, name) * DIRS + d, frame, at, base, cos(angle) < 0.0, tint)
