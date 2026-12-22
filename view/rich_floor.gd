extends RefCounted
## The deck under the rich style's rooms: plates, seals, walls, the hull outside, high ground, tar,
## creep and gun pads, put together from the pieces tools/pixel/rich/icons.py draws (art/rich/fx/deck_*).
## The pieces are drawn in named tones and take their colours from the theme here. Everything is built
## into one image per ground, theme or creep change, never per frame.

const Rich := preload("res://view/rich.gd")
const Ui := preload("res://view/ui.gd")
const D := preload("res://sim/squad_defs.gd")

const N := 16 # art pixels to a cell
const PAD := 8 # cells of hull painted around the map
const REACH := 5 # how many cells out the hull keeps its detail
const CORNERS := [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]
const SIDES := [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
## How often a room lays each big plate, by the kind of room it is: a nave, a hold or a crypt.
const LAID := [
	[0, 0, 0, 10, 10, 10, 11, 11, 11, 1, 3, 3, 4, 7],
	[0, 0, 0, 10, 10, 10, 11, 11, 11, 2, 5, 5, 6, 9],
	[0, 0, 0, 10, 10, 10, 11, 11, 11, 1, 1, 2, 2, 8],
]
const PLAIN := [0, 10, 11] # big plates with nothing cut in them, under seals
const FEW := {"wide": [0, 0, 7, 7, 0, 7, 1, 6, 2, 3, 4, 5], "tall": [0, 0, 7, 7, 0, 7, 1, 6, 2, 3, 4, 5], "small": [0, 0, 6, 7, 6, 7, 1, 5, 2, 3, 4]}

static var _theme := -1
static var _info := {} # sheet -> its entry in fx/icons.json: cell, names of its rows, counts, tones
static var _sheets := {} # sheet -> its Image in this theme's colours
static var _pads := {} # width in art pixels -> gun pad, and "stand" for an artifact's
static var _cards := {} # layout id -> the room drawn whole, for the draft


## Whether the board is drawn this way: the style is on and its pieces are there.
const EDGES := ["94a3b8", "8a94a4", "6f675e", "4f5a6d"] # metal of the walls, per theme


static func _edge() -> Color:
	return Color(EDGES[Ui.theme])


static func on() -> bool:
	if Rich.on and _info.is_empty():
		_info = Rich._json("fx/icons.json")
	return Rich.on and _info.has("deck_slab")


static func _sync() -> void:
	if _theme != Ui.theme:
		_theme = Ui.theme
		_sheets.clear()
		_pads.clear()
		_cards.clear()


# --- colours ---

static func hall_col() -> Color:
	return Ui.TRACK if Ui.dark() else Ui.EMPTY.lerp(Ui.TEXT, 0.09)


static func room_col() -> Color:
	return Ui.TRACK.lightened(0.05) if Ui.dark() else Ui.CARD.lerp(Ui.TEXT, 0.08)


static func rock_col() -> Color:
	return Ui.BG.darkened(0.35) if Ui.dark() else Ui.BG.darkened(0.16)


## Tone name -> colour. Floor tones lie over the theme's floor as light and dark; built things step
## from the theme's edge colour toward its text or its card.
static func _tones() -> Dictionary:
	var dark := Ui.dark()
	var room := room_col()
	var t := {}
	var steps := func(pre: String, col: Color, alphas: Array) -> void:
		for i in alphas.size():
			t["%s%d" % [pre, i + 1]] = Color(col, alphas[i])
	steps.call("d", Color.BLACK if dark else Ui.TEXT, [0.1, 0.2, 0.36, 0.55] if dark else [0.045, 0.1, 0.19, 0.34])
	steps.call("l", Ui.TEXT if dark else Color.WHITE, [0.035, 0.07, 0.13] if dark else [0.35, 0.65, 0.95])
	steps.call("s", Color.BLACK if dark else Ui.TEXT, [0.12, 0.24, 0.38] if dark else [0.07, 0.14, 0.24])
	steps.call("b", Color("d99a3c") if dark else Color("94601c"), [0.1, 0.2, 0.34] if dark else [0.12, 0.26, 0.42])
	steps.call("o", Color.BLACK if dark else Ui.TEXT, [0.16, 0.32] if dark else [0.05, 0.1])
	t.o3 = Color(Ui.TEXT if dark else Color.WHITE, 0.03 if dark else 0.14)
	t.o4 = Color(Ui.TEXT if dark else Color.WHITE, 0.07 if dark else 0.26)
	steps.call("a", Color("e8581c"), [0.16, 0.34])
	steps.call("n", Color("35a860"), [0.22, 0.42] if dark else [0.28, 0.55])
	var w: Array
	if dark:
		w = [Ui.BG.darkened(0.45), Ui.BG.lerp(Ui.LINE, 0.4), Ui.LINE.lerp(_edge(), 0.12), Ui.LINE.lerp(_edge(), 0.62), _edge().lerp(Ui.TEXT, 0.16), _edge().lerp(Ui.TEXT, 0.45)]
	else:
		w = [_edge().darkened(0.5), _edge().darkened(0.16), _edge().lerp(Ui.LINE, 0.3), _edge().lerp(Ui.LINE, 0.7), Ui.LINE.lerp(Color.WHITE, 0.35), Color.WHITE]
	for i in 6:
		t["w%d" % i] = w[i]
	var gold := [Color("5c3315"), Color("9a5f20"), Color("d49a35"), Color("f5d678")]
	for i in 4:
		t["g%d" % (i + 1)] = gold[i].lerp(w[i + 1], 0.35)
	var h := [Ui.LINE.lerp(_edge(), 0.4), room.lerp(_edge(), 0.2), room.lerp(_edge(), 0.36), room.lerp(_edge(), 0.62)] if dark else [w[3], room.lerp(_edge(), 0.3), room.lerp(Color.WHITE, 0.55), Color.WHITE]
	for i in 4:
		t["h%d" % (i + 1)] = h[i]
	var rot := [Color("3a2170"), Color("3a2170"), Color("653aae"), Color("7ea253")]
	for i in 4:
		t["r%d" % (i + 1)] = Color(rot[i], [0.32, 0.5, 0.62, 0.8][i] if dark else [0.22, 0.38, 0.55, 0.9][i])
	var flesh := [Color("24101f"), Color("3d2232"), Color("543345"), Color("6b4653"), Color("8d6468"), Color("b89a8a")]
	for i in 6:
		t["k%d" % i] = Color(flesh[i].lerp(room, 0.08 if dark else 0.3), 0.94)
	t.r5 = Color("8a3a48").lerp(room, 0.1 if dark else 0.25)
	return t


static func _png(file: String) -> Image:
	var img := Image.new()
	img.load_png_from_buffer(FileAccess.get_file_as_bytes(Rich.DIR + file))
	img.convert(Image.FORMAT_RGBA8)
	return img


## A sheet with every tone swapped for its colour.
static func _sheet(name: String) -> Image:
	if _sheets.has(name):
		return _sheets[name]
	var img := _png("fx/" + name + ".png")
	var by_hex := {}
	var tones := _tones()
	var key: Dictionary = _info.deck_slab.tones
	for hex: String in key:
		by_hex[hex.hex_to_int()] = (tones[key[hex]] as Color).to_abgr32()
	var px := img.get_data().to_int32_array()
	for i in px.size():
		var v := px[i]
		if v != 0:
			var rgb := (v & 0xff) << 16 | (v & 0xff00) | (v >> 16 & 0xff)
			if by_hex.has(rgb):
				px[i] = by_hex[rgb]
	img = Image.create_from_data(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8, px.to_byte_array())
	_sheets[name] = img
	return img


## Lays piece `i` of a set with its corner at `at`; `part` cuts a rectangle out of it.
static func _lay(img: Image, sheet: String, piece: String, i: int, at: Vector2i, part := Rect2i(0, 0, N, N)) -> void:
	var info: Dictionary = _info[sheet]
	var row: int = (info.names as Array).find(piece)
	img.blend_rect(_sheet(sheet), Rect2i(Vector2i(i, row) * int(info.cell) + part.position, part.size), at)


static func _count(sheet: String, piece: String) -> int:
	return int(_info[sheet].counts[(_info[sheet].names as Array).find(piece)])


static func texture(img: Image) -> Texture2D:
	var t := CanvasTexture.new()
	t.diffuse_texture = ImageTexture.create_from_image(img)
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return t


# --- the ground ---

## What the painter needs to know of a ground, from the sim. Cells are kept with `pad` more all round.
static func plan(sim: Object, pad := PAD) -> Dictionary:
	var size: Vector2i = sim.size
	var p := _empty(size + Vector2i.ONE * pad * 2, Vector2i.ONE * pad)
	for y in size.y:
		for x in size.x:
			var k: int = x + y * size.x
			var q: int = x + pad + (y + pad) * p.size.x
			p.walk[q] = sim.ground[k]
			p.feature[q] = sim.feature[k]
			p.region[q] = sim.region[k]
	for r: Dictionary in sim.rooms:
		p.rooms.append({"id": r.id, "lo": Vector2i(r.lo) + p.off, "hi": Vector2i(r.hi) + p.off})
	p.row = D.LANE_ROW + pad
	p.hive = Vector2i((sim.hive * N).round()) + p.off * N
	p.nest = Vector2i((sim.nest * N).round()) + p.off * N
	# The artifact room has a floor and walls like the others, though nothing walks there.
	p.vault = Rect2i(sim.vault.position + p.off, sim.vault.size)
	for y in range(p.vault.position.y, p.vault.end.y):
		for x in range(p.vault.position.x, p.vault.end.x):
			p.walk[x + y * p.size.x] = 1
	return p


## A ground made up for a show: one room and a hall, both in cells from `off`, and a keep's dais at `hive`.
static func stage(size: Vector2i, off: Vector2i, room: Rect2i, hall: Rect2i, hive: Vector2) -> Dictionary:
	var p := _empty(size, off)
	for part: Array in [[hall, -1], [room, 0]]:
		var cells := Rect2i(part[0].position + off, part[0].size).intersection(Rect2i(Vector2i.ZERO, size))
		for y in range(cells.position.y, cells.end.y):
			for x in range(cells.position.x, cells.end.x):
				p.walk[x + y * size.x] = 1
				p.region[x + y * size.x] = part[1]
	p.rooms.append({"id": "title", "lo": room.position + off, "hi": room.end + off})
	p.row = hall.position.y + 1 + off.y
	p.hive = Vector2i((hive * N).round()) + off * N
	return p


static func _empty(size: Vector2i, off: Vector2i) -> Dictionary:
	var walk := PackedByteArray()
	walk.resize(size.x * size.y)
	var feature := walk.duplicate()
	var region := PackedInt32Array()
	region.resize(size.x * size.y)
	region.fill(-1)
	return {"size": size, "off": off, "walk": walk, "feature": feature, "region": region, "rooms": [], "row": -1, "vault": Rect2i()}


## A layout from data/squad/rooms drawn whole in the middle of `cells` cells of hull, with a stub of hall
## on each side.
static func card(id: String, cells: Vector2i) -> Texture2D:
	_sync()
	var key := "%s %s" % [id, cells]
	if not _cards.has(key):
		var lay: Dictionary = D.ROOMS[id]
		var size: Vector2i = cells.max(lay.size + Vector2i(4, 2))
		var p := _empty(size, (size - lay.size) / 2)
		for y in lay.size.y:
			for x in lay.size.x:
				var ch: String = lay.rows[y][x]
				if ch == "#":
					continue
				var q: int = x + p.off.x + (y + p.off.y) * size.x
				p.walk[q] = 1
				p.region[q] = 0
				for i in range(1, D.FEATURE_IDS.size()):
					if D.FEATURES[D.FEATURE_IDS[i]].char == ch:
						p.feature[q] = i
		p.row = lay.size.y / 2 + p.off.y
		for y in range(p.row - 1, p.row + 2):
			for x in size.x:
				if x < p.off.x or x >= p.off.x + lay.size.x:
					p.walk[x + y * size.x] = 1
		p.rooms.append({"id": id, "lo": p.off, "hi": p.off + lay.size})
		var img := paint(p)
		for i in p.feature.size():
			if D.FEATURE_IDS[p.feature[i]] == "shrine":
				img.blend_rect(_png("altar_sheet.png"), Rect2i(0, 0, 48, 48), Vector2i(i % size.x, i / size.x) * N + Vector2i(-16, -20))
		img.generate_mipmaps()
		_cards[key] = ImageTexture.create_from_image(img)
	return _cards[key]




## The whole ground as art pixels: hull, floors, seals, walls and what is built into the floor.
static func paint(p: Dictionary) -> Image:
	_sync()
	var size: Vector2i = p.size
	var walk: PackedByteArray = p.walk
	var feature: PackedByteArray = p.feature
	var region: PackedInt32Array = p.region
	var img := Image.create(size.x * N, size.y * N, false, Image.FORMAT_RGBA8)
	img.fill(rock_col())
	_hull(img, p)
	var room := room_col()
	var hall := hall_col()
	for i in p.rooms.size():
		var r: Dictionary = p.rooms[i]
		_plates(img, p, r.lo, r.hi, room, absi(hash(r.id)) % LAID.size(), i)
	for y in size.y:
		for x in size.x:
			var k := x + y * size.x
			if walk[k] == 0 or region[k] >= 0:
				continue
			var at := Vector2i(x, y) * N
			var h := absi(hash(Vector2i(x, y)))
			if p.vault.has_point(Vector2i(x, y)):
				_lay(img, "deck_set", "socket", 0, at)
				continue
			img.fill_rect(Rect2i(at, Vector2i(N, N)), hall)
			if y == p.row:
				_lay(img, "deck_slab", "wide", [0, 6, 7][x / 2 % 3], at, Rect2i(x % 2 * N, 0, N, N))
			elif absi(y - p.row) == 1:
				_lay(img, "deck_wall", "sill", 2 + (h % 3 if h % 4 == 0 else 0), at)
			else:
				_lay(img, "deck_slab", "small", [0, 0, 6, 7, 1, 3][h % 6], at)
	if p.has("nest"):
		for yard: Array in [[p.off.x + 2 + D.VAULT + D.VAULT_GAP, Vector2i.ONE * D.YARD], [size.x - p.off.x - 2 - D.NEST_YARD.x, D.NEST_YARD]]:
			var lo := Vector2i(yard[0], p.row - yard[1].y / 2)
			_plates(img, p, lo, lo + yard[1], hall, 1, 90 + yard[0])
	_lane(img, p)
	for r: Dictionary in p.rooms:
		_seal(img, p, r)
	if p.has("nest"):
		_decal(img, p, "deck_big", "rot", p.nest, 128)
	if p.has("hive"):
		_decal(img, p, "deck_big", "hive", p.hive, 80)
	_walls(img, p)
	_built(img, p)
	if p.vault.has_area():
		_lay(img, "deck_big", "duct", 0, Vector2i(p.vault.end.x, p.row) * N, Rect2i(0, 0, D.VAULT_GAP * N, N))
	return img


static func _on(p: Dictionary, c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < p.size.x and c.y < p.size.y and p.walk[c.x + c.y * p.size.x] == 1


static func _feature(p: Dictionary, c: Vector2i) -> String:
	return D.FEATURE_IDS[p.feature[c.x + c.y * p.size.x]] if _on(p, c) else ""


## The hull round the rooms: plates that get darker and barer with distance, and solid tops for rock
## that floor closes in on all sides.
static func _hull(img: Image, p: Dictionary) -> void:
	var size: Vector2i = p.size
	var far := PackedByteArray()
	far.resize(size.x * size.y)
	far.fill(99)
	var edge: Array[Vector2i] = []
	for y in size.y:
		for x in size.x:
			if p.walk[x + y * size.x] == 1:
				far[x + y * size.x] = 0
				edge.append(Vector2i(x, y))
	for step in range(1, REACH + 1):
		var next: Array[Vector2i] = []
		for c in edge:
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					var q := c + Vector2i(dx, dy)
					if q.x >= 0 and q.y >= 0 and q.x < size.x and q.y < size.y and far[q.x + q.y * size.x] == 99:
						far[q.x + q.y * size.x] = step
						next.append(q)
		edge = next
	p.solid = _solid(p)
	var rock := rock_col()
	var near := rock.lerp(_edge(), 0.16)
	for y in size.y:
		for x in size.x:
			var k := x + y * size.x
			var at := Vector2i(x, y) * N
			var h := absi(hash(Vector2i(x, y)))
			if p.walk[k] == 1:
				continue
			if p.solid[k] == 1:
				_lay(img, "deck_wall", "top", [0, 0, 1, 2, 3][h % 5], at)
				continue
			var f := far[k]
			if f > REACH:
				if h % 17 == 0:
					_lay(img, "deck_wall", "sky", 6, at)
				continue
			var fade := 1.0 - float(f - 1) / REACH
			img.fill_rect(Rect2i(at, Vector2i(N, N)), rock.lerp(near, fade * fade * (0.8 + 0.2 * (h / 7 % 3))))
			_lay(img, "deck_wall", "sky", ([0, 0, 0, 1, 2, 3][h % 6] if f <= 3 else 4 + h % 2), at)


## 1 for rock that stands inside a room: floor of that room on both sides of it, across or up and down.
static func _solid(p: Dictionary) -> PackedByteArray:
	var size: Vector2i = p.size
	var out := PackedByteArray()
	out.resize(size.x * size.y)
	for r: Dictionary in p.rooms:
		for y in range(r.lo.y, r.hi.y):
			for x in range(r.lo.x, r.hi.x):
				var c := Vector2i(x, y)
				if _on(p, c):
					continue
				var seen := {}
				for d: Vector2i in SIDES:
					var q := c + d
					while q.x >= r.lo.x and q.y >= r.lo.y and q.x < r.hi.x and q.y < r.hi.y and not _on(p, q):
						q += d
					seen[d] = q.x >= r.lo.x and q.y >= r.lo.y and q.x < r.hi.x and q.y < r.hi.y
				if (seen[Vector2i.LEFT] and seen[Vector2i.RIGHT]) or (seen[Vector2i.UP] and seen[Vector2i.DOWN]):
					out[x + y * size.x] = 1
	return out


## Floor plates of two cells or one, laid in blocks of two by two from the room's corner.
static func _plates(img: Image, p: Dictionary, lo: Vector2i, hi: Vector2i, base: Color, style: int, seed: int) -> void:
	var calm := Rect2i((lo + hi) / 2 - Vector2i(3, 3), Vector2i(6, 6))
	for my in range(lo.y, hi.y, 2):
		for mx in range(lo.x, hi.x, 2):
			var h := absi(hash(Vector3i(mx - lo.x, my - lo.y, seed * 31 + style)))
			var how := h % 20
			var parts: Array = [[Vector2i.ZERO, Vector2i(2, 2)]]
			if how >= 17:
				parts = [[Vector2i.ZERO, Vector2i.ONE], [Vector2i(1, 0), Vector2i.ONE], [Vector2i(0, 1), Vector2i.ONE], [Vector2i.ONE, Vector2i.ONE]]
			elif how >= 14:
				parts = [[Vector2i.ZERO, Vector2i(1, 2)], [Vector2i(1, 0), Vector2i(1, 2)]]
			elif how >= 10:
				parts = [[Vector2i.ZERO, Vector2i(2, 1)], [Vector2i(0, 1), Vector2i(2, 1)]]
			for i in parts.size():
				var n: Vector2i = parts[i][1]
				var g := absi(hash(h + i * 7919))
				var kind := "deck_slab"
				var set := "big" if n == Vector2i(2, 2) else "wide" if n.x == 2 else "tall" if n.y == 2 else "small"
				var pick: Array = FEW[set] if set != "big" else LAID[style]
				var v: int = pick[g / 5 % pick.size()]
				if calm.intersects(Rect2i(mx, my, 2, 2)):
					v = PLAIN[g / 5 % PLAIN.size()] if set == "big" else [0, 7][g / 5 % 2]
				elif set == "big" and g / 97 % 16 == 0:
					kind = "deck_seal"
					set = "mark"
					v = g / 1400 % _count(kind, set)
				var tone := (g / 11 % 5 - 2) * 0.011
				var col := base.lightened(tone) if tone > 0.0 else base.darkened(-tone * 1.6)
				for y in n.y:
					for x in n.x:
						var c: Vector2i = Vector2i(mx, my) + parts[i][0] + Vector2i(x, y)
						if c.x < hi.x and c.y < hi.y and _on(p, c):
							img.fill_rect(Rect2i(c * N, Vector2i(N, N)), col)
							_lay(img, kind, set, v, c * N, Rect2i(x * N, y * N, N, N))


## Two brass lines along the middle row of every room, and the sills where halls meet rooms.
static func _lane(img: Image, p: Dictionary) -> void:
	for y in range(p.row - 1, p.row + 2):
		for x in p.size.x:
			var c := Vector2i(x, y)
			if not _on(p, c) or p.vault.has_point(c):
				continue
			var k: int = x + y * p.size.x
			if y == p.row and p.feature[k] == 0:
				_lay(img, "deck_wall", "lane", 0 if x % 4 == 0 else 2 if x % 4 == 2 else 1, c * N)
			if p.region[k] < 0 and x > 0 and x < p.size.x - 1:
				if p.region[k - 1] >= 0:
					_lay(img, "deck_wall", "sill", 0, c * N)
				if p.region[k + 1] >= 0:
					_lay(img, "deck_wall", "sill", 1, c * N)


## A seal cut into the middle of a room with the space for one; round a shrine, the ground it heals.
static func _seal(img: Image, p: Dictionary, r: Dictionary) -> void:
	var holy := false
	for y in range(r.lo.y, r.hi.y):
		for x in range(r.lo.x, r.hi.x):
			if _feature(p, Vector2i(x, y)) == "shrine":
				_decal(img, p, "deck_seal", "halo", Vector2i(x, y) * N + Vector2i(8, 8), 96)
				holy = true
	var mid: Vector2i = (r.lo + r.hi) * N / 2
	if holy:
		return
	var clear := 0
	for y in 6:
		for x in 6:
			var c := (mid - Vector2i(40, 40) + Vector2i(x, y) * N) / N
			clear += 1 if _on(p, c) and _feature(p, c) == "" else 0
	if clear >= 30:
		_decal(img, p, "deck_seal", "seal", mid, 96, absi(hash(r.id)) / 5 % 3)


## A big decal centred on `mid` (art pixels), on floor only.
static func _decal(img: Image, p: Dictionary, kind: String, piece: String, mid: Vector2i, n: int, v := 0) -> void:
	var lo := mid - Vector2i(n, n) / 2
	var box := Rect2i(lo, Vector2i(n, n))
	for y in range(lo.y / N, (lo.y + n - 1) / N + 1):
		for x in range(lo.x / N, (lo.x + n - 1) / N + 1):
			if _on(p, Vector2i(x, y)):
				var cut := box.intersection(Rect2i(x * N, y * N, N, N))
				if cut.has_area():
					_lay(img, kind, piece, v, cut.position, Rect2i(cut.position - lo, cut.size))


## Walls stand on the rock beside a floor: a face to the north of it, the top of the wall on the other
## sides, a post at each outer corner, and the hull's own side dropping away under a south wall.
static func _walls(img: Image, p: Dictionary) -> void:
	var size: Vector2i = p.size
	for y in size.y:
		for x in size.x:
			var c := Vector2i(x, y)
			var at := c * N
			if _on(p, c):
				if not _on(p, c + Vector2i.UP):
					_lay(img, "deck_wall", "shade", 0, at)
				if not _on(p, c + Vector2i.LEFT):
					_lay(img, "deck_wall", "shade", 1, at)
				continue
			var n := _on(p, c + Vector2i.UP)
			var s := _on(p, c + Vector2i.DOWN)
			var w := _on(p, c + Vector2i.LEFT)
			var e := _on(p, c + Vector2i.RIGHT)
			var k := x + y * size.x
			var open: bool = p.solid[k] == 0
			var h := absi(hash(c))
			if open and y > 0 and y < size.y - 1:
				# The outer wall runs on past the end of rock that stands in the room.
				if p.solid[k + size.x] == 1:
					_lay(img, "deck_wall", "top", 0, at)
					_lay(img, "deck_wall", "face", 0, at, Rect2i(0, 0, N, 5))
				n = n or p.solid[k - size.x] == 1
			if open and not s:
				var v: int = [0, 1, 2, 2, 3, 2][h % 6]
				if n:
					_lay(img, "deck_wall", "hull", v, at)
				elif _on(p, c + Vector2i(1, -1)) and not e:
					_lay(img, "deck_wall", "hull", v, at + Vector2i(10, 0), Rect2i(10, 0, 6, N))
				elif _on(p, c + Vector2i(-1, -1)) and not w:
					_lay(img, "deck_wall", "hull", v, at, Rect2i(0, 0, 6, N))
			if e:
				_lay(img, "deck_wall", "w", 0, at)
			if w:
				_lay(img, "deck_wall", "e", 0, at)
			if n:
				_lay(img, "deck_wall", "s", 0, at)
			if s:
				if x % 4 == 1:
					_lay(img, "deck_wall", "rib", 0, at)
				else:
					_lay(img, "deck_wall", "face", [0, 0, 0, 1, 1, 0, 2, 0, 3, 0, 4, 1, 5, 0][h / 3 % 14], at)
			if not n and not s and not e and not w:
				for q: Array in [["nw", Vector2i(1, 1)], ["ne", Vector2i(-1, 1)], ["sw", Vector2i(1, -1)], ["se", Vector2i(-1, -1)]]:
					if _on(p, c + q[1]):
						_lay(img, "deck_wall", q[0], 0, at)


## High ground, tar, barricades and plinths.
static func _built(img: Image, p: Dictionary) -> void:
	var size: Vector2i = p.size
	for y in size.y:
		for x in size.x:
			var c := Vector2i(x, y)
			var f := _feature(p, c)
			if f == "":
				continue
			var at := c * N
			var h := absi(hash(c))
			match f:
				"high":
					_lay(img, "deck_high", "fill", [0, 0, 0, 1, 2][h % 5], at)
					if _feature(p, c + Vector2i.UP) != "high":
						_lay(img, "deck_high", "n", 0, at)
					if _feature(p, c + Vector2i.LEFT) != "high":
						_lay(img, "deck_high", "w", 0, at)
					if _feature(p, c + Vector2i.RIGHT) != "high":
						_lay(img, "deck_high", "e", 0, at)
					if _feature(p, c + Vector2i.DOWN) != "high" and _on(p, c + Vector2i.DOWN):
						_lay(img, "deck_high", "s", 1 if x % 5 == 2 else 0, at)
						_lay(img, "deck_high", "drop", 0, at + Vector2i(0, N))
				"tar":
					_quarters(img, "deck_tar", at, h, func(q: Vector2i) -> bool: return _feature(p, c + q) == "tar")
				"plinth":
					_lay(img, "deck_set", "plinth", 0, at - Vector2i(2, 2), Rect2i(0, 0, 20, 20))
	for y in size.y:
		for x in size.x:
			if _feature(p, Vector2i(x, y)) == "tar":
				var c := Vector2i(x, y)
				var wet := func(q: Vector2i) -> bool: return _feature(p, c + q) == "tar"
				_skin(img, "deck_vein", "slick", absi(hash(c / 2)) % 4, c, c * N, 2, 5, wet)
				for i in 4:
					var d: Vector2i = CORNERS[i]
					if wet.call(Vector2i(d.x, 0)) and wet.call(Vector2i(0, d.y)) and not wet.call(d):
						_lay(img, "deck_tar", "q3", i, c * N + Vector2i(4 + d.x * 4, 4 + d.y * 4), Rect2i(0, 0, 8, 8))
			if _feature(p, Vector2i(x, y)) == "sandbag":
				_lay(img, "deck_set", "bags", y % 2, Vector2i(x, y) * N - Vector2i(4, 7), Rect2i(0, 0, 24, 24))


## A cell of a pool in four corners, each shaped by its neighbours there; `on` says which are filled.
static func _quarters(img: Image, kind: String, at: Vector2i, h: int, on: Callable) -> void:
	for i in 4:
		var d: Vector2i = CORNERS[i]
		var side: bool = on.call(Vector2i(d.x, 0))
		var above: bool = on.call(Vector2i(0, d.y))
		var q := 4
		if side and above:
			q = 4 if on.call(d) else 3
		elif side:
			q = 1
		elif above:
			q = 2
		else:
			q = 0
		_lay(img, kind, "q%d" % q, (h >> i * 2) % 3 * 4 + i, at + Vector2i(4 + d.x * 4, 4 + d.y * 4), Rect2i(0, 0, 8, 8))


## The part of a pattern `span` cells wide that falls on cell `c`, kept `rim` px back from its open sides.
static func _skin(img: Image, kind: String, piece: String, v: int, c: Vector2i, at: Vector2i, span: int, rim: int, on: Callable) -> void:
	var lo := Vector2i(0 if on.call(Vector2i.LEFT) else rim, 0 if on.call(Vector2i.UP) else rim)
	var hi := Vector2i(N if on.call(Vector2i.RIGHT) else N - rim, N if on.call(Vector2i.DOWN) else N - rim)
	_lay(img, kind, piece, v, at + lo, Rect2i(Vector2i(c.x % span, c.y % span) * N + lo, hi - lo))


# --- creep ---

## Creep as one texture and the cells it covers: {tex, rect}; empty where there is none.
static func creep(sim: Object) -> Dictionary:
	_sync()
	var size: Vector2i = sim.size
	var cells: PackedByteArray = sim.creep
	var lo := size
	var hi := Vector2i(-1, -1)
	for i in cells.size():
		if cells[i] == 1:
			lo = Vector2i(mini(lo.x, i % size.x), mini(lo.y, i / size.x))
			hi = Vector2i(maxi(hi.x, i % size.x), maxi(hi.y, i / size.x))
	if hi.x < 0:
		return {}
	var n := hi - lo + Vector2i.ONE
	var img := Image.create(n.x * N, n.y * N, false, Image.FORMAT_RGBA8)
	var has := func(c: Vector2i) -> bool: return sim.inside(c) and cells[c.x + c.y * size.x] == 1
	# It creeps up to a wall and stops square against it.
	var full := func(c: Vector2i) -> bool: return not sim.walkable(c) or cells[c.x + c.y * size.x] == 1
	for y in range(lo.y, hi.y + 1):
		for x in range(lo.x, hi.x + 1):
			var c := Vector2i(x, y)
			if has.call(c):
				_quarters(img, "deck_creep", (c - lo) * N, absi(hash(c)), func(q: Vector2i) -> bool: return full.call(c + q))
				_skin(img, "deck_flesh", "folds", 0, c, (c - lo) * N, 4, 4, func(q: Vector2i) -> bool: return full.call(c + q))
	for y in range(lo.y - lo.y % 2, hi.y + 1, 2):
		for x in range(lo.x - lo.x % 2, hi.x + 1, 2):
			var h := absi(hash(Vector2i(x, y)))
			if h % 5 > 1:
				continue
			for q: Vector2i in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.ONE]:
				var c := Vector2i(x, y) + q
				if has.call(c):
					_skin(img, "deck_vein", "vein", [0, 1, 3, 5, 0, 1, 3, 5, 2, 4][h / 5 % 10], c, (c - lo) * N, 2, 2, func(o: Vector2i) -> bool: return full.call(c + o))
	return {"tex": texture(img), "rect": Rect2(lo, n)}


# --- pads ---

## The stand an artifact is set on.
static func stand() -> Texture2D:
	_sync()
	if not _pads.has("stand"):
		var img := Image.create(N, N, false, Image.FORMAT_RGBA8)
		_lay(img, "deck_set", "stand", 0, Vector2i.ZERO)
		_pads.stand = texture(img)
	return _pads.stand


## The plate under a gun, `n` art pixels wide.
static func pad(n: int) -> Texture2D:
	_sync()
	n = maxi(16, n)
	if not _pads.has(n):
		var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
		var xs := [[0, 0, 8]]
		var at := 8
		while at < n - 8:
			var w := mini(4, n - 8 - at)
			xs.append([at, 8, w])
			at += w
		xs.append([n - 8, 12, 8])
		for v: Array in xs:
			for u: Array in xs:
				_lay(img, "deck_set", "pad", 0, Vector2i(u[0], v[0]), Rect2i(u[1], v[1], u[2], v[2]))
		_pads[n] = texture(img)
	return _pads[n]
