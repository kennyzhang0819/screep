extends SceneTree
## GPU regression test. Render twice, then measure the silhouette expansion.
## Run with a graphics device (not --headless).
const Art := preload("res://view/art.gd")
const SIZES := [44, 64, 84, 120, 162]
const NAMES := ["enemy_crawler", "tower_slingshot_3_base", "prop_laundry"]
const CELL := 200
var board := SubViewport.new()
var stage := Node2D.new()


func _initialize() -> void:
	board.size = Vector2i(SIZES.size(), NAMES.size()) * CELL
	board.transparent_bg = true
	board.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(board)
	board.add_child(stage)
	stage.material = Art.ink_material()
	stage.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	stage.draw.connect(draw_board)
	run.call_deferred()


func draw_board() -> void:
	for row in NAMES.size():
		for col in SIZES.size():
			var center := (Vector2(col,row)+Vector2(0.5,0.5))*CELL
			var size := Vector2.ONE * float(SIZES[col])
			Art.inked(stage,NAMES[row],Rect2(center-size/2,size))


func extent(img: Image, col: int, row: int) -> Vector4:
	var edges := Vector4.ZERO
	for y in CELL:
		for x in CELL:
			var a := img.get_pixel(col*CELL+x,row*CELL+y).a
			if a > 0.0:
				edges = edges.max(Vector4(CELL-x-1,x,CELL-y-1,y)+Vector4.ONE*a)
	return edges


func run() -> void:
	var expected: float = stage.material.get_shader_parameter("border_px")
	stage.material.set_shader_parameter("border_px",0.0)
	await RenderingServer.frame_post_draw
	var bare := board.get_texture().get_image()
	stage.material.set_shader_parameter("border_px",expected)
	await RenderingServer.frame_post_draw
	var ink := board.get_texture().get_image()
	var failed := false
	for row in NAMES.size():
		for col in SIZES.size():
			var delta := extent(ink,col,row)-extent(bare,col,row)
			var mean := delta.dot(Vector4.ONE)/4.0
			print("%s %dpx: %.2f px" % [NAMES[row],SIZES[col],mean])
			if absf(mean-expected)>0.35 or delta[delta.min_axis_index()] < 1.3:
				failed = true
	if OS.get_cmdline_user_args().size():
		var preview := Image.create(ink.get_width(),ink.get_height(),false,Image.FORMAT_RGBA8)
		preview.fill(Color("aec397"))
		ink.convert(Image.FORMAT_RGBA8)
		preview.blend_rect(ink,Rect2i(Vector2i.ZERO,ink.get_size()),Vector2i.ZERO)
		preview.save_png(OS.get_cmdline_user_args()[0])
	quit(1 if failed else 0)
