extends SceneTree

var failures := 0

func expect(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr(label)


func _initialize() -> void:
	var game: Node2D = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var before: RefCounted = game.sim
	game.open_editor()
	var ed: RefCounted = game.editor
	var scratch := OS.get_environment("TEMP").path_join("grove-test-%d.json" % Time.get_ticks_usec()) if OS.has_environment("TEMP") else "user://test-%d.json" % Time.get_ticks_usec()
	ed.save_path = scratch
	ed.action("New")
	ed.pointer(game.px(Vector2(1.5,2.5)),true,false)
	ed.pointer(game.px(Vector2(6.5,2.5)),true,true)
	ed.pointer(game.px(Vector2(6.5,6.5)),true,true)
	ed.pointer(Vector2.ZERO,false,false)
	expect(ed.cells.size()==10,"drag through bend")
	ed.tool = "tree"
	ed.pointer(game.px(Vector2(3.5,1.5)),true,false)
	ed.tool = "rock"
	ed.pointer(game.px(Vector2(4.5,1.5)),true,false)
	ed.action("Undo")
	expect(ed.props.size()==1,"undo placement")
	ed.pointer(game.px(Vector2(4.5,1.5)),true,false)
	ed.action("Save & play")
	if game.editor != null:
		printerr(ed.message)
		quit(1)
		return
	expect(game.sim!=before,"save starts custom run")
	expect(game.sim.path_len==9 and not game.sim.cell_free(Vector2i(6,3)),"path blocks building")
	game.open_editor()
	game.editor.save_path = scratch
	game.editor.action("New")
	game.editor.action("Load")
	expect(game.editor.cells.size()==10 and game.editor.props.size()==2,"load saved layout")
	game.editor.action("Cancel")
	var sim: RefCounted = game.sim
	expect(sim.build("slingshot",Vector2i(3,0)),"build near objects")
	# Towers only fire once play has begun; hold the next wave off.
	sim.state = "between"
	sim.gap_timer = 999.0
	for c in [Vector2i(3,1),Vector2i(4,1)]:
		var obj: Dictionary = sim.prop_at(c)
		var coins: int = sim.money
		sim.set_focus(obj.id)
		for i in 1200:
			sim.step()
			if sim.prop_at(c).is_empty():
				break
		expect(sim.money>coins and sim.cell_free(c) and sim.build("slingshot",c),"destroy, collect and build")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(scratch))
	print("editor check ", "ok" if failures==0 else "FAILED")
	quit(1 if failures else 0)
