extends RefCounted
## Sprite lookup. PNGs are read straight from assets/sprites (drawn by art/make_art.py)
## so a fresh clone runs without Godot's import step.

const DIR := "res://assets/sprites/"
const INK := Color("1d1424")

static var _cache := {}


static func tex(name: String) -> Texture2D:
	if _cache.has(name):
		return _cache[name]
	var img := Image.load_from_file(DIR + name + ".png")
	var t: Texture2D = null
	if img:
		img.generate_mipmaps()
		t = ImageTexture.create_from_image(img)
	else:
		push_error("missing sprite " + name)
	_cache[name] = t
	return t


## Text with a thick ink outline, centered on `at`.
static func text(ci: CanvasItem, at: Vector2, s: String, size: int, col: Color, outline := 10, align := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	var font := ThemeDB.fallback_font
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var x := at.x - w / 2.0 if align == HORIZONTAL_ALIGNMENT_CENTER else (at.x - w if align == HORIZONTAL_ALIGNMENT_RIGHT else at.x)
	var p := Vector2(x, at.y + size * 0.35)
	ci.draw_string_outline(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, outline, Color(INK, col.a))
	ci.draw_string(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


## Rounded panel with a bold ink outline.
static func panel(ci: CanvasItem, r: Rect2, fill: Color, radius := 22.0, border := 5.0) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.set_corner_radius_all(int(radius))
	sb.set_border_width_all(int(border))
	sb.border_color = INK
	sb.anti_aliasing = true
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0, 4)
	ci.draw_style_box(sb, r)
