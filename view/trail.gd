extends Sprite2D
## Cache distances in board units. The shader resolves the rim at display resolution.
const Art := preload("res://view/art.gd")

const STEP := 3.0
const REACH := 52.0

func _init() -> void:
	centered = false
	scale = Vector2.ONE * STEP
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	material = ShaderMaterial.new()
	material.shader = preload("res://view/trail.gdshader")
	material.set_shader_parameter("surface_tex", Art.tex("path_moss"))
	material.set_shader_parameter("step_size", STEP)
	material.set_shader_parameter("reach", REACH)


func rebuild(board: RefCounted, origin: Vector2, tile: float) -> void:
	var extent := Vector2i(((Art.DESIGN_SIZE + Vector2.ONE * REACH * 2.0) / STEP).ceil())
	position = -Vector2.ONE * REACH
	var mask := Image.create(extent.x, extent.y, false, Image.FORMAT_R8)
	var start: Vector2 = origin + board.path[0] * tile - position
	for point in board.path:
		var finish: Vector2 = origin + point * tile - position
		var lo := start.min(finish)
		var hi := start.max(finish)
		var first := Vector2i(((lo - Vector2.ONE * REACH) / STEP).floor()).max(Vector2i.ZERO)
		var end := Vector2i(((hi + Vector2.ONE * REACH) / STEP).ceil()).min(extent)
		for y in range(first.y, end.y):
			for x in range(first.x, end.x):
				var p := (Vector2(x,y) + Vector2.ONE * 0.5) * STEP
				var nearest := p.clamp(lo,hi) if lo.x == hi.x or lo.y == hi.y else Geometry2D.get_closest_point_to_segment(p,start,finish)
				var h := 1.0 - p.distance_to(nearest) / REACH
				if h > mask.get_pixel(x,y).r:
					mask.set_pixel(x,y,Color(h,0,0))
		start = finish
	texture = ImageTexture.create_from_image(mask)
