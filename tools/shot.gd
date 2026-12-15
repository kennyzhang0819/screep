extends SceneTree
## Renders the main scene and saves a PNG: godot --path . -s tools/shot.gd -- out.png [frames]

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0] if args.size() > 0 else "user://shot.png"
	var frames := int(args[1]) if args.size() > 1 else 30
	root.add_child(load("res://scenes/main.tscn").instantiate())
	for i in frames:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out)
	print("saved ", out)
	quit()
