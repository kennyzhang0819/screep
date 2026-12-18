extends RefCounted
## Fluent Emoji (flat), Microsoft, MIT: 1,594 SVGs in art/fluent/ named by code point, with
## index.json mapping each emoji to its file. SVGs are rasterized on first use at about the size
## they are drawn on screen (in steps of a square root of two) and cached, so edges stay crisp at
## any zoom and a kind costs one texture per size however many are on screen. art/fluent has a
## .gdignore: the editor must not import 1,600 files; they are read as plain bytes.

const DIR := "res://art/fluent/"
const PX := 160 # raster size when the caller does not say how big it draws

static var _index := {}
static var _tex := {} # "emoji@px" -> Texture2D (null when missing)


static func has(emoji: String) -> bool:
	_load_index()
	return _index.has(emoji)


static func count() -> int:
	_load_index()
	return _index.size()


## The emoji rasterized for drawing about `px` screen pixels across.
static func texture(emoji: String, px := float(PX)) -> Texture2D:
	var size := bucket(px)
	var key := "%s@%d" % [emoji, size]
	if _tex.has(key):
		return _tex[key]
	_load_index()
	var t: Texture2D = null
	if _index.has(emoji):
		var bytes := FileAccess.get_file_as_bytes(DIR + _index[emoji].file + ".svg")
		var img := Image.new()
		# Fluent SVGs are drawn on a 32 px grid. No mipmaps: the raster is never shrunk much.
		if not bytes.is_empty() and img.load_svg_from_buffer(bytes, size / 32.0) == OK:
			t = ImageTexture.create_from_image(img)
	_tex[key] = t
	return t


## The raster size used for `px`: the next step up in a square-root-of-two ladder.
static func bucket(px: float) -> int:
	var step := ceilf(log(maxf(px, 16.0)) / log(2.0) * 2.0) / 2.0
	return clampi(roundi(pow(2.0, step)), 16, 512)


static func _load_index() -> void:
	if not _index.is_empty():
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(DIR + "index.json"))
	if data is Dictionary:
		_index = data
