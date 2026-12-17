extends SceneTree
## Drags and taps through the real scene: godot --headless --path . -s tests/input_check.gd

const Defs := preload("res://sim/defs.gd")

var failures := 0
var game: Node2D


func _initialize() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.restart(1)
	await process_frame
	var sim = game.sim
	expect(sim.state == "between", "a run starts straight on the board")
	var side: Rect2 = game.hud.side_rect()
	var inside := Defs.TOWER_ORDER.size()
	for i in Defs.TOWER_ORDER.size():
		if not side.encloses(game.hud.slot_rect(i)):
			inside -= 1
	expect(inside == Defs.TOWER_ORDER.size() and side.end.x <= game.screen.end.x, "every tower sits in the sidebar on screen")
	game.paused = true
	var a := Vector2i(6, 5)
	var b := Vector2i(40, -12)
	var money: int = sim.money
	await drag(slot(0), cell(a))
	expect(not sim.tower_at(a).is_empty() and sim.money == money - sim.price("blaster"), "dragging from the sidebar buys a tower")
	await drag(slot(0), cell(Vector2i(2, 2)))
	expect(sim.tower_at(Vector2i(2, 2)).is_empty(), "a tower dropped on the path is not bought")
	await drag(slot(0), slot(0) + Vector2(0, -4))
	expect(sim.towers.size() == 1, "a tower dropped back on the sidebar is not bought")
	game._slide(-game.px(Vector2(b)) + game.screen.get_center())
	await drag(slot(0), cell(b))
	expect(not sim.tower_at(b).is_empty(), "towers can go far off the starting view")
	game._slide(-game.pan)
	await tap(cell(a))
	var t: Dictionary = sim.tower_at(a)
	expect(game.selected_tower == t.id, "tapping a tower selects it")
	sim.money = 1000
	var pills: Vector2 = game.px(t.pos) + Vector2(0, game.TILE * 0.5 + 22.0)
	var up_w: float = game.Ui.text_w("Upgrade  ¤%d" % sim.upgrade_cost(t), 12, 600) + 24.0
	var sell_w: float = game.Ui.text_w("Sell  ¤%d" % sim.sell_value(t), 12, 600) + 24.0
	var left: float = pills.x - (up_w + sell_w + 8.0) / 2.0
	await tap(Vector2(left + up_w / 2.0, pills.y))
	expect(t.level == 1 and sim.money == 1000 - sim.price("blaster"), "the upgrade pill levels the tower up")
	money = sim.money
	var value: int = sim.sell_value(t)
	up_w = game.Ui.text_w("Upgrade  ¤%d" % sim.upgrade_cost(t), 12, 600) + 24.0
	sell_w = game.Ui.text_w("Sell  ¤%d" % value, 12, 600) + 24.0
	left = pills.x - (up_w + sell_w + 8.0) / 2.0
	await tap(Vector2(left + up_w + 8.0 + sell_w / 2.0, pills.y))
	expect(sim.tower_at(a).is_empty() and sim.money == money + value, "the sell pill sells for 80%")
	var open: Vector2 = game.to_hud(cell(Vector2i(10, 10)))
	var pan0: Vector2 = game.pan
	await screen_drag(open, open + Vector2(80, 30))
	expect(game.pan.distance_to(pan0 + Vector2(80, 30)) < 1.0 and game.selected_tower == -1, "a left drag on open board slides the map")
	game._slide(-game.pan)
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	var target: Vector2 = cell(Vector2i(6, 8))
	var spot: Vector2 = game.to_hud(target)
	wheel.position = root.get_final_transform() * (game.hud.position + spot)
	var zoom0: float = game.zoom
	root.push_input(wheel)
	await process_frame
	expect(game.zoom > zoom0 and game.to_hud(target).distance_to(spot) < 1.0, "scrolling zooms in around the pointer")
	money = sim.money
	await drag(slot(0), cell(Vector2i(6, 8)))
	expect(not sim.tower_at(Vector2i(6, 8)).is_empty(), "buying still lands on the right cell when zoomed")
	game.restart_view()
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	root.push_input(esc)
	await process_frame
	await process_frame
	expect(game.menu, "Escape opens the menu")
	await tap((game.screen.get_center() + Vector2(0, -35) - game.pan) / game.zoom)
	expect(not game.menu, "Resume closes it")
	print("input check %s" % ("ok" if failures == 0 else "FAILED (%d)" % failures))
	quit(1 if failures else 0)


## Board positions; HUD positions are turned back into board ones so they land on screen.
func cell(c: Vector2i) -> Vector2:
	return game.px(Vector2(c) + Vector2(0.5, 0.5))


func slot(i: int) -> Vector2:
	return (game.hud.slot_rect(i).get_center() - game.pan) / game.zoom


## Drags between two HUD (screen) points, for gestures that move the board under the pointer.
func screen_drag(from: Vector2, to: Vector2) -> void:
	for step: Array in [[from, true], [from.lerp(to, 0.5), null], [to, null], [to, false]]:
		var ev: InputEventMouse
		if step[1] == null:
			ev = InputEventMouseMotion.new()
		else:
			ev = InputEventMouseButton.new()
			ev.button_index = MOUSE_BUTTON_LEFT
			ev.pressed = step[1]
		ev.position = root.get_final_transform() * (game.hud.position + step[0])
		root.push_input(ev)
		await process_frame


func send(ev: InputEventMouse, at: Vector2) -> void:
	ev.position = root.get_final_transform() * (game.hud.position + game.to_hud(at))
	root.push_input(ev)
	await process_frame


func button(at: Vector2, down: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = down
	await send(ev, at)


func tap(at: Vector2) -> void:
	await button(at, true)
	await button(at, false)


func drag(from: Vector2, to: Vector2) -> void:
	await button(from, true)
	for k: float in [0.3, 0.7, 1.0]:
		await send(InputEventMouseMotion.new(), from.lerp(to, k))
	await button(to, false)


func expect(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", what)
