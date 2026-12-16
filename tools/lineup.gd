extends SceneTree

const Art := preload("res://view/art.gd")
var stage := Node2D.new()


func _initialize() -> void:
	var board := SubViewport.new()
	board.size = Vector2i(960, 578)
	board.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(board)
	board.add_child(stage)
	RenderingServer.set_default_clear_color(Color("e4edc6"))
	stage.material = Art.ink_material()
	stage.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	stage.draw.connect(draw_board)
	await process_frame
	await RenderingServer.frame_post_draw
	quit(board.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0]))


func draw_board() -> void:
	var kinds := ["slingshot", "bubble", "mortar", "robot", "nightlight", "piggy"]
	for y in kinds.size():
		for tier in 3:
			var center := Vector2(160 + tier * 140 + (y % 2) * 460, 90 + (y / 2) * 170)
			var rect := Rect2(center - Vector2(65, 65), Vector2(130, 130))
			for part in ["base", "head"]:
				Art.inked(stage, "tower_%s_%d_%s" % [kinds[y], tier + 1, part], rect)
