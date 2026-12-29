extends RefCounted
## One sheet for all that a fight draws again and again, so that the graphics chip need not change sheets between two bodies: every change is a
## draw call of its own (docs/performance.md).

const WIDE := 2048
const HIGH := 8192 # what does not fit stays on its own sheet
const GAP := 1

var texture: ImageTexture
var white: Rect2 # a spot of it that is all white
var _parts: Array = [] # [picture, how big its cells are, who is told where they are: x, y (-1 if there is no room) and how many are in a row]
var _shelves: Array = [] # [y, height, where the next one goes]
var _end := 0


func add(img: Image, cell: Vector2i, told: Callable) -> void:
	_parts.append([img, cell, told])


func make() -> void:
	var spot := Image.create_empty(3, 3, false, Image.FORMAT_RGBA8)
	spot.fill(Color.WHITE)
	add(spot, Vector2i(3, 3), func(x: int, y: int, _across: int) -> void: white = Rect2(x + 1, y + 1, 1, 1))
	_parts.sort_custom(func(a: Array, b: Array) -> bool: return a[1].y > b[1].y)
	var placed: Array = []
	for p: Array in _parts:
		var cells: Vector2i = p[0].get_size() / (p[1] as Vector2i)
		var across := mini(cells.x, WIDE / p[1].x)
		var down := cells.y if across == cells.x else ceili(cells.x * cells.y / float(across))
		var at := _room(Vector2i(across, down) * (p[1] as Vector2i))
		if at.x >= 0:
			placed.append([p, at, across, cells])
		else:
			p[2].call(-1, -1, 0)
	var all := Image.create_empty(WIDE, maxi(1, _end), false, Image.FORMAT_RGBA8)
	for q: Array in placed:
		var img: Image = q[0][0]
		var cell: Vector2i = q[0][1]
		var cells: Vector2i = q[3]
		if img.get_format() != Image.FORMAT_RGBA8:
			img = img.duplicate()
			img.convert(Image.FORMAT_RGBA8)
		if q[2] == cells.x:
			all.blit_rect(img, Rect2i(Vector2i.ZERO, cells * cell), q[1])
		else:
			for n in cells.x * cells.y:
				all.blit_rect(img, Rect2i(Vector2i(n % cells.x, n / cells.x) * cell, cell), q[1] + Vector2i(n % q[2], n / q[2]) * cell)
	texture = ImageTexture.create_from_image(all)
	for q: Array in placed:
		q[0][2].call(q[1].x, q[1].y, q[2])
	_parts.clear()


## A place for a block, on a shelf that is not much higher than it.
func _room(size: Vector2i) -> Vector2i:
	for s: Array in _shelves:
		if size.y <= s[1] and size.y * 4 >= s[1] * 3 and s[2] + size.x <= WIDE:
			s[2] += size.x + GAP
			return Vector2i(s[2] - size.x - GAP, s[0])
	if _end + size.y > HIGH:
		return Vector2i(-1, -1)
	_shelves.append([_end, size.y, size.x + GAP])
	_end += size.y + GAP
	return Vector2i(0, _shelves[-1][0])
