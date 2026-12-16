extends SceneTree
## Taps through the real scene: godot --headless --path . -s tests/input_check.gd

var failures := 0


func _initialize() -> void:
	var game: Node2D = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var start: int = game.sim.money
	await tap(game, Vector2i(8, 2))
	expect(game.selected_cell == Vector2i(8, 2), "tapping free floor selects it")
	game.hud.build_pressed.emit("slingshot")
	var t: Dictionary = game.sim.tower_at(Vector2i(8, 2))
	expect(not t.is_empty() and game.sim.money == start - 100, "build menu builds a slingshot")
	expect(game.selected_cell == Vector2i(-1, -1), "building closes the tray")
	await tap(game, Vector2i(8, 2))
	expect(game.selected_tower == t.id, "tapping a tower selects it")
	game.hud.upgrade_pressed.emit()
	expect(game.sim.tower_at(Vector2i(8, 2)).level == 1, "upgrade button upgrades")
	await tap(game, Vector2i(9, 2))
	expect(game.sim.focus_id == game.sim.prop_at(Vector2i(9, 2)).id, "tapping clutter focuses it")
	await tap(game, Vector2i(9, 2))
	expect(game.sim.focus_id == -1, "tapping it again clears focus")
	await tap(game, Vector2i(8, 2))
	game.hud.sell_pressed.emit()
	expect(game.sim.tower_at(Vector2i(8, 2)).is_empty() and game.sim.money == start - 60, "sell refunds 80%")
	await tap_at(Vector2(game.position.x + 1235, 37))
	expect(game.sim.state == "wave", "tapping the floating start button starts the wave")
	print("input check %s" % ("ok" if failures == 0 else "FAILED (%d)" % failures))
	quit(1 if failures else 0)


func tap(game: Node2D, cell: Vector2i) -> void:
	await tap_at(game.position + game.ORIGIN + (Vector2(cell) + Vector2(0.5, 0.5)) * game.TILE)


func tap_at(at: Vector2) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.position = root.get_final_transform() * at
	root.push_input(ev)
	await process_frame
	await process_frame


func expect(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", what)
