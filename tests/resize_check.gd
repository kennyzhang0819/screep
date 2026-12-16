extends SceneTree
## Run with a graphics device. Optionally pass an output folder after --.
const Art := preload("res://view/art.gd")
var failures := 0


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var game: Node2D = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	for size in [Vector2i(1200,500), Vector2i(800,600), Vector2i(450,800), Vector2i(1600,900)]:
		root.size = size
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		check(img.get_size() == size, "requested resolution")
		var density := minf(img.get_width()/1280.0,img.get_height()/720.0)
		var width: float = game.material.get_shader_parameter("border_px")
		print(img.get_size(), " board ", game.position, " ink ", width)
		check(absf(width - Art.border_for_scale(density)) < 0.02,"ink scale")
		check(game.trail.material.get_shader_parameter("border_px") == width,"road width")
		var path_point: Vector2 = game.position + game.px(Vector2(6.5,1.5))
		var path_pixel := Vector2i(root.get_final_transform() * path_point)
		var road := img.get_pixelv(path_pixel)
		check(road.r > road.g and road.g > road.b, "road aligned with board")
		for x in [0, img.get_width()-1]:
			for y in [img.get_height()/2, img.get_height()-1]:
				var color := img.get_pixel(x,y)
				check(color.g > 0.24 and color.g > color.b,"grass edge")
		if OS.get_cmdline_user_args().size():
			img.save_png(OS.get_cmdline_user_args()[0].path_join("board%d.png" % size.x))
		var cell := Vector2i(8,2)
		var at: Vector2 = game.position + game.ORIGIN + (Vector2(cell)+Vector2(.5,.5))*game.TILE
		await click(at)
		check(game.selected_cell == cell,"cell after resize")
		game._deselect()
		await click(Vector2(game.position.x+365,36))
		check(game.editor != null,"editor button")
		if game.editor:
			await click(game.position + game.editor.slot(2).get_center())
			check(game.editor.tool == "rock","editor palette")
			game.editor.action("Cancel")
	quit(1 if failures else 0)


func click(at: Vector2) -> void:
	for down in [true,false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = down
		ev.position = root.get_final_transform() * at
		root.push_input(ev)
		await process_frame


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", what)
