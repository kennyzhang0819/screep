extends RefCounted
## The HUD's own bitmap fonts, drawn in code: BODY has capitals 7 pixels tall, lower case and
## numbers; TINY is 5 pixels tall, capitals and numbers only, for prices, labels and key hints.
## Each block names its characters, then draws them side by side, one text row per pixel row.

const BODY := [
	["ABCDEFGHIJ", [
		".###. ####. .###. ####. #### #### .###. #...# ### ..##",
		"#...# #...# #...# #...# #... #... #...# #...# .#. ...#",
		"#...# #...# #.... #...# #... #... #.... #...# .#. ...#",
		"##### ####. #.... #...# ###. ###. #.### ##### .#. ...#",
		"#...# #...# #.... #...# #... #... #...# #...# .#. ...#",
		"#...# #...# #...# #...# #... #... #...# #...# .#. #..#",
		"#...# ####. .###. ####. #### #... .###. #...# ### .##."]],
	["KLMNOPQRST", [
		"#...# #... #...# #...# .###. ####. .###. ####. .#### #####",
		"#..#. #... ##.## ##..# #...# #...# #...# #...# #.... ..#..",
		"#.#.. #... #.#.# #.#.# #...# #...# #...# #...# #.... ..#..",
		"##... #... #.#.# #..## #...# ####. #...# ####. .###. ..#..",
		"#.#.. #... #...# #...# #...# #.... #.#.# #.#.. ....# ..#..",
		"#..#. #... #...# #...# #...# #.... #..#. #..#. ....# ..#..",
		"#...# #### #...# #...# .###. #.... .##.# #...# ####. ..#.."]],
	["UVWXYZ", [
		"#...# #...# #...# #...# #...# #####",
		"#...# #...# #...# #...# #...# ....#",
		"#...# #...# #...# .#.#. .#.#. ...#.",
		"#...# #...# #.#.# ..#.. ..#.. ..#..",
		"#...# #...# #.#.# .#.#. ..#.. .#...",
		"#...# .#.#. ##.## #...# ..#.. #....",
		".###. ..#.. #...# #...# ..#.. #####"]],
	["abcdefghijklm", [
		".... #... ... ...# .... ..## .... #... # ..# #... #. .....",
		".... #... ... ...# .... .#.. .... #... . ... #... #. .....",
		".##. ###. .## .### .##. #### .### ###. # ..# #..# #. ##.#.",
		"...# #..# #.. #..# #..# .#.. #..# #..# # ..# #.#. #. #.#.#",
		".### #..# #.. #..# #### .#.. #..# #..# # ..# ##.. #. #.#.#",
		"#..# #..# #.. #..# #... .#.. #..# #..# # ..# #.#. #. #.#.#",
		".### ###. .## .### .### .#.. .### #..# # ..# #..# .# #.#.#",
		".... .... ... .... .... .... ...# .... . #.# .... .. .....",
		".... .... ... .... .... .... .##. .... . .#. .... .. ....."]],
	["nopqrstuvwxyz", [
		".... .... .... .... ... .... .#. .... ..... ..... ..... .... ....",
		".... .... .... .... ... .... .#. .... ..... ..... ..... .... ....",
		"###. .##. ###. .### #.# .### ### #..# #...# #...# #...# #..# ####",
		"#..# #..# #..# #..# ##. #... .#. #..# #...# #.#.# .#.#. #..# ...#",
		"#..# #..# #..# #..# #.. .##. .#. #..# .#.#. #.#.# ..#.. #..# .##.",
		"#..# #..# #..# #..# #.. ...# .#. #..# .#.#. #.#.# .#.#. #..# #...",
		"#..# .##. ###. .### #.. ###. .## .### ..#.. .#.#. #...# .### ####",
		".... .... #... ...# ... .... ... .... ..... ..... ..... ...# ....",
		".... .... #... ...# ... .... ... .... ..... ..... ..... .##. ...."]],
	["0123456789", [
		".###. ..#.. .###. .###. ...#. ##### .###. ##### .###. .###.",
		"#...# .##.. #...# #...# ..##. #.... #.... ....# #...# #...#",
		"#..## ..#.. ....# ....# .#.#. ####. #.... ...#. #...# #...#",
		"#.#.# ..#.. ...#. ..##. #..#. ....# ####. ...#. .###. .####",
		"##..# ..#.. ..#.. ....# ##### ....# #...# ..#.. #...# ....#",
		"#...# ..#.. .#... #...# ...#. #...# #...# ..#.. #...# ....#",
		".###. .###. ##### .###. ...#. .###. .###. ..#.. .###. .###."]],
	["/+-×.,:;!?'()%☘", [
		"....# ..... .... ..... . .. . .. # .###. # .# #. ##..# .......",
		"....# ..#.. .... ..... . .. . .. # #...# # #. .# ##.#. ....##.",
		"...#. ..#.. .... #...# . .. # .# # ....# . #. .# ...#. .#####.",
		"..#.. ##### #### .#.#. . .. . .. # ...#. . #. .# ..#.. .##.##.",
		".#... ..#.. .... ..#.. . .. . .. # ..#.. . #. .# .#... .#.##..",
		"#.... ..#.. .... .#.#. . .. # .# . ..... . #. .# .#.## .###...",
		"#.... ..... .... #...# # .# . .# # ..#.. . .# #. #..## #......",
		"..... ..... .... ..... . #. . #. . ..... . .. .. ..... ......."]],
]
const TINY := [
	["ABCDEFGHIJKLM", [
		".#. ##. .## ##. ### ### .## #.# ### ..# #.# #.. #...#",
		"#.# #.# #.. #.# #.. #.. #.. #.# .#. ..# #.# #.. ##.##",
		"### ##. #.. #.# ##. ##. #.# ### .#. ..# ##. #.. #.#.#",
		"#.# #.# #.. #.# #.. #.. #.# #.# .#. #.# #.# #.. #...#",
		"#.# ##. .## ##. ### #.. .## #.# ### .#. #.# ### #...#"]],
	["NOPQRSTUVWXYZ", [
		"#..# .#. ##. .#.. ##. .## ### #.# #.# #...# #.# #.# ###",
		"##.# #.# #.# #.#. #.# #.. .#. #.# #.# #...# #.# #.# ..#",
		"#.## #.# ##. #.#. ##. .#. .#. #.# #.# #.#.# .#. .#. .#.",
		"#..# #.# #.. #.#. #.# ..# .#. #.# #.# ##.## #.# .#. #..",
		"#..# .#. #.. .#.# #.# ##. .#. .## .#. #...# #.# .#. ###"]],
	["0123456789", [
		"### .#. ##. ##. #.# ### .## ### ### ###",
		"#.# ##. ..# ..# #.# #.. #.. ..# #.# #.#",
		"#.# .#. .#. .#. ### ##. ### .#. ### ###",
		"#.# .#. #.. ..# ..# ..# #.# .#. #.# ..#",
		"### ### ### ##. ..# ##. ### .#. ### ##."]],
	["/+-×.,:'()%", [
		"..# ... ... ... . .. . # .# #. #.#",
		"..# .#. ... #.# . .. # # #. .# ..#",
		".#. ### ### .#. . .. . . #. .# .#.",
		"#.. .#. ... #.# . .# # . #. .# #..",
		"#.. ... ... ... # #. . . .# #. #.#"]],
]
const HIGH := 9 # atlas row height: tall enough for the letters that hang below the line

static var _sets := {} # tiny or not -> {tex, at: {character: Rect2 in the atlas}, img}
static var _rims := {} # tiny or not -> {tex, at}, for outlines


## The atlas for one of the two fonts: white glyphs, and where each character is in it.
static func glyphs(tiny: bool) -> Dictionary:
	if _sets.has(tiny):
		return _sets[tiny]
	var img := Image.create_empty(256, HIGH * 4, false, Image.FORMAT_RGBA8)
	var at := {}
	var pen := Vector2i.ZERO
	for block: Array in (TINY if tiny else BODY):
		for i in String(block[0]).length():
			var wide := String(block[1][0]).split(" ")[i].length()
			if pen.x + wide > img.get_width():
				pen = Vector2i(0, pen.y + HIGH)
			for y in block[1].size():
				var row := String(block[1][y]).split(" ")[i]
				for x in wide:
					if row[x] == "#":
						img.set_pixel(pen.x + x, pen.y + y, Color.WHITE)
			at[String(block[0])[i]] = Rect2(pen, Vector2(wide, HIGH))
			pen.x += wide + 1
	var tex := CanvasTexture.new()
	tex.diffuse_texture = ImageTexture.create_from_image(img)
	tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sets[tiny] = {"tex": tex, "at": at, "img": img}
	return _sets[tiny]


## The same letters a pixel fatter all round, to lie under them as an outline: every cell is 2 wider and higher.
static func rims(tiny: bool) -> Dictionary:
	if _rims.has(tiny):
		return _rims[tiny]
	var from: Dictionary = glyphs(tiny)
	var img := Image.create_empty(256, (HIGH + 2) * 6, false, Image.FORMAT_RGBA8)
	var at := {}
	var pen := Vector2i.ZERO
	for ch: String in from.at:
		var cell := Rect2i(from.at[ch])
		if pen.x + cell.size.x + 2 > img.get_width():
			pen = Vector2i(0, pen.y + HIGH + 2)
		for y in cell.size.y:
			for x in cell.size.x:
				if from.img.get_pixelv(cell.position + Vector2i(x, y)).a > 0.0:
					img.fill_rect(Rect2i(pen + Vector2i(x, y), Vector2i(3, 3)), Color.WHITE)
		at[ch] = Rect2(pen, cell.size + Vector2i(2, 2))
		pen.x += cell.size.x + 2
	var tex := CanvasTexture.new()
	tex.diffuse_texture = ImageTexture.create_from_image(img)
	tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_rims[tiny] = {"tex": tex, "at": at}
	return _rims[tiny]


## Capitals' height in font pixels.
static func cap(tiny: bool) -> int:
	return 5 if tiny else 7


## How far a character moves the pen, in font pixels, the gap after it included.
static func step(tiny: bool, ch: String) -> int:
	var at: Dictionary = glyphs(tiny).at
	return int(at[ch].size.x) + 1 if at.has(ch) else (3 if tiny else 4)
