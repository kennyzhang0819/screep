extends RefCounted
## Sprite lookup. PNGs are read straight from assets/sprites
## so a fresh clone runs without Godot's import step.

const BORDER_PX := 2.85
const DESIGN_SIZE := Vector2(1280, 720)


static func border_for_scale(pixels_per_unit: float) -> float:
	return maxf(1.45, BORDER_PX * pixels_per_unit)
const DIR := "res://assets/sprites/"
const INK := Color("1d1424")

static var _cache := {}
static var _bold: FontVariation


static func tex(name: String) -> Texture2D:
	if _cache.has(name):
		return _cache[name]
	var path := DIR + name + ".png"
	if not FileAccess.file_exists(path) and ResourceLoader.exists(path):
		var imported := load(path) as Texture2D
		if imported:
			_cache[name] = imported
			return imported
	var img := Image.new()
	var err := img.load_png_from_buffer(FileAccess.get_file_as_bytes(path))
	var t: Texture2D = null
	if err == OK:
		img.generate_mipmaps()
		t = ImageTexture.create_from_image(img)
	else:
		push_error("missing sprite " + name)
	_cache[name] = t
	return t


## Text with a thick ink outline, centered on `at`.
static func text(ci: CanvasItem, at: Vector2, s: String, size: int, col: Color, outline := 10, align := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	if _bold == null:
		_bold = FontVariation.new()
		_bold.base_font = ThemeDB.fallback_font
		_bold.variation_embolden = 0.85
	var font := _bold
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

# Atlas cells reserve 48 texels per side. The second UV range marks
# distance-field sprites so text and ordinary UI use standard blending.
static func inked(ci: CanvasItem, name: String, rect: Rect2, tint := Color.WHITE) -> void:
	var source := tex(name)
	var size := rect.size * 1.1
	var a := rect.get_center() - size * 0.5
	var b := a + size
	ci.draw_primitive(PackedVector2Array([a,Vector2(b.x,a.y),b,Vector2(a.x,b.y)]),
		PackedColorArray([tint,tint,tint,tint]),
		PackedVector2Array([Vector2(2,0),Vector2(3,0),Vector2(3,1),Vector2(2,1)]),source)


static func ink_material() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://view/ink.gdshader")
	mat.set_shader_parameter("border_px", BORDER_PX)
	return mat


# The third UV range is a health bar. The red channel carries the fill fraction.
static func health_bar(ci: CanvasItem, center: Vector2, width: float, fraction: float) -> void:
	var a := center - Vector2(width * 0.5, 6)
	var b := center + Vector2(width * 0.5, 6)
	var hp := Color(clampf(fraction, 0.0, 1.0), 1, 1)
	ci.draw_primitive(PackedVector2Array([a,Vector2(b.x,a.y),b,Vector2(a.x,b.y)]),
		PackedColorArray([hp,hp,hp,hp]),
		PackedVector2Array([Vector2(4,0),Vector2(5,0),Vector2(5,1),Vector2(4,1)]))
