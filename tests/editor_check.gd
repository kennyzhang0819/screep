extends SceneTree
## The title page, level select and editor through real input:
## godot --headless --path . -s tests/editor_check.gd
## Levels are written to a scratch folder under user://, never to data/rooms.

const Levels := preload("res://view/levels.gd")
const D := preload("res://sim/squad_defs.gd")

var failures := 0
var app: Node


func _initialize() -> void:
	var dir := "user://editor_check/"
	DirAccess.make_dir_recursive_absolute(dir)
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir + f)
	DirAccess.copy_absolute("res://data/rooms/switchback.json", dir + "switchback.json")
	var c := FileAccess.open(dir + "campaign.json", FileAccess.WRITE)
	c.store_string("{\"levels\": [\"switchback\"]}")
	c.close()
	Levels.dir = dir
	Levels.campaign = dir + "campaign.json"
	Levels.progress = dir + "progress.cfg"

	app = load("res://scenes/app.tscn").instantiate()
	root.add_child(app)
	for i in 4:
		await process_frame
	expect(app.current == "title", "the game opens on the title page")
	await click(ui_title(2))
	expect(app.current == "create", "Create opens the level list for editing")
	var list = app.screen
	expect(list.cards().size() == 2, "the edit list has every level and a new-level card")
	await click(list.card_rect(1).get_center())
	expect(app.current == "editor", "the new-level card opens the editor")
	var ed = app.screen
	expect(ed.cells.is_empty() and ed.props.is_empty(), "a new level starts empty")

	await drag_cells(ed, [Vector2i(2, 2), Vector2i(3, 2), Vector2i(4, 2), Vector2i(5, 2), Vector2i(6, 2), Vector2i(6, 3), Vector2i(6, 4), Vector2i(6, 5)])
	expect(ed.cells.size() == 8 and ed.cells[-1] == Vector2i(6, 5), "dragging draws the lane cell by cell")
	await click(board(ed, Vector2i(10, 7)))
	expect(ed.cells[-1] == Vector2i(10, 7) and ed.cells.size() == 14, "clicking a cell runs the lane on to it")
	await drag_cells(ed, [Vector2i(10, 7), Vector2i(9, 7)])
	expect(ed.cells[-1] == Vector2i(9, 7), "dragging back over the lane steps it back")
	await click(ui_rect_of(ed, "tool:rock"))
	await click(board(ed, Vector2i(4, 4)))
	await click(board(ed, Vector2i(5, 2)))
	expect(ed.props.get(Vector2i(4, 4)) == "rock" and not ed.props.has(Vector2i(5, 2)), "props go off the lane only")
	await click(ui_rect_of(ed, "undo"))
	expect(not ed.props.has(Vector2i(4, 4)), "undo takes the prop back")
	await click(ui_rect_of(ed, "redo"))
	expect(ed.props.has(Vector2i(4, 4)), "redo puts it back")
	await key(KEY_Z, true)
	expect(not ed.props.has(Vector2i(4, 4)), "Ctrl+Z undoes")
	await key(KEY_Y, true)
	expect(ed.props.has(Vector2i(4, 4)), "Ctrl+Y redoes")
	await right_click(board(ed, Vector2i(4, 4)))
	expect(not ed.props.has(Vector2i(4, 4)), "a right-click erases")
	await click(ui_rect_of(ed, "tool:path"))
	await click(board(ed, Vector2i(6, 2)))
	expect(ed.cells[-1] == Vector2i(6, 2) and ed.cells.size() == 5, "clicking the lane cuts it back to that cell")
	await click(ui_rect_of(ed, "clear"))
	expect(ed.cells.is_empty() and ed.props.is_empty(), "Clear empties the map in one click")
	await click(ui_rect_of(ed, "undo"))
	expect(ed.cells.size() == 5, "Clear can be undone")
	await click(ui_rect_of(ed, "money+"))
	await key(KEY_S, true)
	var id: String = ed.level_id
	var saved := Levels.load_level(id)
	expect(id in Levels.ids() and Levels.cells(saved.path).size() == 5 and Levels.corners(Levels.cells(saved.path)) == [[2, 2], [6, 2]] and int(saved.money) == 340, "saving writes the level and adds it to the campaign")

	await click(ui_rect_of(ed, "play"))
	expect(app.current == "game" and app.screen.sim.path.size() == 2, "Play test-runs the level being edited")
	var game = app.screen
	game.menu = true
	await process_frame
	expect(game.exit_label == "Editor", "the test run's menu leads back to the editor")
	game.hud.quit_pressed.emit()
	await process_frame
	expect(app.current == "editor" and app.screen.level_id == id, "leaving the test run goes back to editing the same level")
	await key(KEY_ESCAPE, false)
	expect(app.current == "create", "Escape leaves the editor for the list")

	expect(Levels.unlocked(0) and not Levels.unlocked(1), "only the first level is open at the start")
	expect(Levels.record("switchback", true, 20, 20) == 3 and Levels.stars("switchback") == 3, "a win with no lives lost earns three stars")
	Levels.record("switchback", true, 5, 20)
	expect(Levels.stars("switchback") == 3 and Levels.unlocked(1), "the best result is kept, and beating a level opens the next")
	app.show_levels("play")
	await process_frame
	await click(app.screen.card_rect(1).get_center())
	expect(app.current == "game" and app.screen.room.name == saved.name, "picking an open level plays it")
	app.show_title()
	for i in 3:
		await process_frame
	await click(ui_title(0))
	expect(app.current == "squad" and app.screen.sim.state == "draft" and app.screen.sim.draft.size() == D.DRAFT, "Play starts a squad run on the room draft")
	var run = app.screen
	await process_frame
	await click(run.draft_rect(0).get_center())
	expect(run.sim.rooms.size() == 1 and run.sim.state == "build", "a draft card starts the run with that room")
	expect(run.sim.unlocked.size() == D.base_kinds().size() or run.sim.unlocked == Levels.unlocks(), "the run gets every unit while UNLOCK_ALL is on, else the player's unlocks")
	run.unlock.emit("rover")
	expect("rover" in Levels.unlocks(), "a unit picked at the end of a run is kept in the progress file")
	app.show_title()
	for i in 3:
		await process_frame
	await click(ui_title(1))
	expect(app.current == "levels", "Classic opens the tower defense level list")
	print("editor check %s" % ("ok" if failures == 0 else "FAILED (%d)" % failures))
	quit(1 if failures else 0)


func ui_title(i: int) -> Vector2:
	return app.screen.get_child(1).get_child(0).button_rect(i).get_center()


## A UI button's centre, looked up by its action.
func ui_rect_of(ed, action: String) -> Vector2:
	for h: Array in ed._hits:
		if h[1] == action:
			return h[0].get_center()
	expect(false, "no button " + action)
	return Vector2.ZERO


## A cell's centre in canvas coordinates.
func board(ed, c: Vector2i) -> Vector2:
	return ed.pan + ed.centre(c) * ed.zoom


func push(ev: InputEvent, at: Vector2) -> void:
	if ev is InputEventMouse:
		ev.position = root.get_final_transform() * at
	root.push_input(ev)
	await process_frame


func mouse(button: MouseButton, at: Vector2, down: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	ev.pressed = down
	await push(ev, at)


func click(at: Vector2) -> void:
	await mouse(MOUSE_BUTTON_LEFT, at, true)
	await mouse(MOUSE_BUTTON_LEFT, at, false)


func right_click(at: Vector2) -> void:
	await mouse(MOUSE_BUTTON_RIGHT, at, true)
	await mouse(MOUSE_BUTTON_RIGHT, at, false)


func drag_cells(ed, path: Array) -> void:
	await mouse(MOUSE_BUTTON_LEFT, board(ed, path[0]), true)
	for c: Vector2i in path.slice(1):
		await push(InputEventMouseMotion.new(), board(ed, c))
	await mouse(MOUSE_BUTTON_LEFT, board(ed, path[-1]), false)


func key(code: Key, ctrl: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.ctrl_pressed = ctrl
	ev.pressed = true
	await push(ev, Vector2.ZERO)
	await process_frame


func expect(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", what)
