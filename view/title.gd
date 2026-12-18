extends Node2D
## The title page: the game's name and three buttons over a live round of the first level that
## the bot plays behind a soft veil.

const Ui := preload("res://view/ui.gd")

signal chose(action: String) # "free" (squad free play), "squad" (campaign), "play" (classic levels), "create" or "quit"

const BUTTON := Vector2(280, 64)

var screen := Rect2()
var _hits: Array = []
var _hover := Vector2.INF
var _time := 0.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _process(delta: float) -> void:
	_time += delta
	screen = get_viewport().get_visible_rect()
	queue_redraw()


func button_rect(i: int) -> Rect2:
	var c := screen.get_center()
	return Rect2(Vector2(c.x - BUTTON.x / 2.0, c.y - 50 + i * (BUTTON.y + 12)), BUTTON)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouse:
		var at: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
		_hover = at
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			for h: Array in _hits:
				if h[0].has_point(at):
					chose.emit(h[1])
					return


func _draw() -> void:
	_hits.clear()
	# A veil that is clear at the edges and stronger behind the title.
	draw_rect(screen, Color(Ui.BG, 0.2))
	var c := screen.get_center()
	var glow := PackedVector2Array()
	var cols := PackedColorArray()
	for k in 48:
		var a := k * TAU / 48.0
		glow.append(c + Vector2(cos(a) * 470.0, sin(a) * 300.0))
		cols.append(Color(Ui.BG, 0.0))
	glow.append(c)
	cols.append(Color(Ui.BG, 0.85))
	var tris := PackedInt32Array()
	for k in 48:
		tris.append_array([48, k, (k + 1) % 48])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), tris, glow, cols)
	var bob := sin(_time * 1.6) * 4.0
	Ui.emoji(self, "basic", c + Vector2(-212, -118 + bob), 54)
	Ui.emoji(self, "fast", c + Vector2(214, -128 - bob), 48)
	Ui.text(self, c + Vector2(0, -130), "Screep", 96, Ui.TEXT, 800)
	var rows := [["Play", "free"], ["Campaign", "squad"], ["Classic", "play"], ["Create", "create"], ["Quit", "quit"]]
	for i in rows.size():
		var r := button_rect(i)
		var hot := r.has_point(_hover)
		var main := i == 0
		if hot:
			r = r.grow(3.0)
		Ui.box(self, r, 18, Ui.ACCENT if main else Ui.CARD, Ui.CLEAR if main else (Ui.ACCENT if hot else Ui.LINE), 2.0 if hot else 1.0,
			Color(0.06, 0.09, 0.16, 0.18), 18, Vector2(0, 6))
		Ui.text(self, r.get_center(), rows[i][0], 24, Color.WHITE if main else Ui.TEXT, 700)
		_hits.append([r, rows[i][1]])
