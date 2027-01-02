extends SceneTree
## The game with a finger: everything here is done by touch events alone, as the system sends them; Godot makes the mouse events of them.
## godot --headless --path . -s tests/touch_check.gd [-- part=shop|scroll|sizes|arrow]

const App := preload("res://view/app.gd")
const Ui := preload("res://view/ui.gd")
const Fit := preload("res://view/fit.gd")
const Hand := preload("res://view/hand.gd")
const Arrow := preload("res://view/arrow.gd")
const Motion := preload("res://view/motion.gd")
const Settings := preload("res://view/settings.gd")
const Rich := preload("res://view/rich.gd")
const Towns := preload("res://view/towns.gd")
const Brief := preload("res://view/rounds_brief.gd")
const R := preload("res://sim/rounds_defs.gd")
const D := preload("res://sim/squad_defs.gd")

const PHONES := [[Vector2(844, 390), [47.0, 0.0, 47.0, 21.0]], [Vector2(667, 375), [0.0, 0.0, 0.0, 0.0]], [Vector2(932, 430), [59.0, 0.0, 59.0, 21.0]]]

var failed := 0
var where_is := {} # finger -> where


func expect(ok: bool, what: String) -> void:
	if not ok:
		failed += 1
		print("FAIL: ", what)


class Ears extends Logger:
	var heard := 0

	func _log_error(_function: String, _file: String, _line: int, _code: String, _rationale: String, _notify: bool, type: int, _traces: Array[ScriptBacktrace]) -> void:
		heard += int(type == ERROR_TYPE_SCRIPT)


func _initialize() -> void:
	var ears := Ears.new()
	OS.add_logger(ears)
	var part := ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("part="):
			part = a.get_slice("=", 1)
	Settings.path = "user://touch_check.cfg"
	DirAccess.remove_absolute(Settings.path)
	Towns.path = "user://touch_check_towns.json"
	Brief.path = "user://touch_check_last.cfg"
	Rich.enable(true)
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP # a headless window is square
	if part in ["", "arrow"]:
		check_arrow()
	if part in ["", "shop"]:
		for phone: Variant in [null, PHONES[0]]: # as on a computer with a touch screen, and on a phone
			on(phone)
			await check_shop()
			await check_offered()
			await check_strays()
			await check_long()
			await check_fight()
		on(null)
		await check_mouse()
	if part in ["", "scroll"]:
		for phone: Array in PHONES.slice(0, 2):
			on(phone)
			await check_scroll("%dx%d" % [phone[0].x, phone[0].y])
		on(null)
		await check_mouse_scroll()
	if part in ["", "sizes"]:
		for phone: Array in PHONES:
			on(phone)
			await check_sizes()
		on(null)
	expect(ears.heard == 0, "%d script errors" % ears.heard)
	print("touch check %s" % ("ok" if failed == 0 else "FAILED (%d)" % failed))
	quit(1 if failed > 0 else 0)


func on(phone: Variant) -> void:
	Fit.reset(root)
	Hand.reset()
	if phone != null:
		Fit.points = phone[0]
		Fit.given = phone[1]
		Fit.apply(root)


# --- fingers ---

func frames(n := 2) -> void:
	for i in n:
		await process_frame


func settle() -> void:
	await process_frame
	for n: Node in root.find_children("*", "CanvasLayer", true, false).filter(func(x: Node) -> bool: return x is App.Swap):
		n.free()
	for i in 12:
		Motion.advance(0.05)
		root.propagate_call("queue_redraw")
		await process_frame


func finger(at: Vector2, down: bool, index := 0, canceled := false) -> void:
	var e := InputEventScreenTouch.new()
	e.index = index
	e.pressed = down
	e.canceled = canceled
	e.position = root.get_final_transform() * at
	where_is[index] = at
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func slide(to: Vector2, index := 0, steps := 4) -> void:
	var from: Vector2 = where_is[index]
	for i in steps:
		var twin := InputEventMouseMotion.new() # a browser sends this too, for the first finger, and first
		twin.device = 32
		twin.button_mask = MOUSE_BUTTON_MASK_LEFT
		twin.position = root.get_final_transform() * from.lerp(to, (i + 1.0) / steps)
		if index == 0:
			Input.parse_input_event(twin)
		var e := InputEventScreenDrag.new()
		e.index = index
		e.position = root.get_final_transform() * from.lerp(to, (i + 1.0) / steps)
		Input.parse_input_event(e)
	Input.flush_buffered_events()
	where_is[index] = to


func tap(at: Vector2) -> void:
	Hand.advance(1.0) # it is not the second of a double one
	finger(at, true)
	await frames(1)
	finger(at, false)
	await frames(2)


func drag(from: Vector2, to: Vector2) -> void:
	finger(from, true)
	await frames(1)
	slide(to)
	await frames(1)
	finger(to, false)
	await frames(2)


func spot(v: Node, action: String) -> Vector2:
	for i in range(v._hits.size() - 1, -1, -1):
		if v._hits[i][1] == action:
			return v._hits[i][0].get_center()
	expect(false, "there is a button for " + action)
	return Vector2.ZERO


# --- a run ---

func new_run() -> Node:
	var app: App = load("res://scenes/app.tscn").instantiate()
	root.add_child(app)
	await frames(3)
	app.play_rounds("versus", "marshal")
	await frames(3)
	await deal(app.screen)
	return app.screen


func deal(v: Node) -> void:
	v.run.houses = {4: house("guard", 1, 1), 5: house("archer", 1, 2), 6: house("wolf", 1, 1)}
	v.run.gifts.clear()
	for i in 5:
		v.run.shop[i] = {"kind": ["bomber", "archer", "guard", "medic", "buggy"][i], "price": R.PRICE}
	v.run.copper = 50
	v._take([])
	v.rebuild()
	await settle()


func house(kind: String, level: int, parts: int) -> Dictionary:
	return {"kind": kind, "makes": kind, "level": level, "parts": parts, "paid": 3 * parts, "grown": 0}


func slot(v: Node, i: int) -> Vector2:
	return v.hud.slot_rect(i, v.run.shop.size() + v.run.gifts.size()).get_center()


func plot(v: Node, i: int) -> Vector2:
	return v.plot_rect(i).get_center()


## A free plot, the last ones first, which every size of the grid has.
func spare(v: Node, n := 0) -> int:
	return v.run.free_plots()[-1 - n]


func check_shop() -> void:
	var v: Node = await new_run()
	var size := "low" if Ui.low else "high"
	var purse: int = v.run.copper

	# By taps.
	await tap(slot(v, 0))
	expect(v.marked(0) and v.taken() == {"slot": 0} and v.run.copper == purse and v.looked_at()[1].kind == "bomber", "%s: a tap selects what is on offer, opens its box and buys nothing" % size)
	expect(v._hits.any(func(h: Array) -> bool: return h[1] == "pad"), "%s: and there is Freeze" % size)
	var to := spare(v)
	await tap(plot(v, to))
	expect(v.run.houses.has(to) and v.run.houses[to].kind == "bomber" and v.run.copper == purse - R.PRICE, "%s: a tap on a free plot buys it there, once" % size)
	expect(v.taken().is_empty() and v.looked_at().is_empty() and v.run.shop[0].is_empty(), "%s: and nothing is selected then" % size)
	await tap(slot(v, 1))
	await tap(plot(v, 5))
	expect(v.run.houses[5].level == 2 and v.run.copper == purse - 2 * R.PRICE, "%s: on one of its kind it merges" % size)
	await tap(slot(v, 2))
	await tap(plot(v, 6))
	expect(v.run.houses[6].kind == "wolf" and v.run.copper == purse - 2 * R.PRICE and v.taken() == {"plot": 6}, "%s: on another it buys nothing and selects that" % size)
	await tap(plot(v, spare(v)))
	expect(not v.run.houses.has(6) and v.run.houses.size() == 4, "%s: a selected one goes where one taps" % size)
	await tap(slot(v, 3))
	var bare: Vector2 = v.hud_at_tile(Vector2(1.0, 26.0))
	if v._over_ui(bare):
		bare = Vector2(v.screen.end.x - 30.0, v.screen.get_center().y)
	await tap(bare)
	expect(v.taken().is_empty(), "%s: a tap on the ground puts it away" % size)

	# Freeze and Sell, tapped.
	await tap(slot(v, 3))
	await tap(v.hud.pad_rect().get_center())
	expect(v.run.frozen(3) and v.marked(3), "%s: Freeze freezes it, and it stays selected" % size)
	await tap(v.hud.pad_rect().get_center())
	expect(not v.run.frozen(3), "%s: and then it says Unfreeze" % size)
	var had: int = v.run.copper
	var worth: int = v.run.worth(4)
	await tap(plot(v, 4))
	await tap(v.hud.pad_rect().get_center())
	expect(not v.run.houses.has(4) and v.run.copper == had + worth and v.taken().is_empty(), "%s: Sell sells the selected one, once" % size)

	# By drags.
	await deal(v)
	purse = v.run.copper
	to = spare(v)
	await drag(slot(v, 0), plot(v, to))
	expect(v.run.houses.has(to) and v.run.copper == purse - R.PRICE and v.carry.is_empty(), "%s: dropped on a free plot it is bought, once" % size)
	await drag(slot(v, 1), plot(v, 5))
	expect(v.run.houses[5].level == 2, "%s: dropped on its kind it merges" % size)
	await drag(slot(v, 2), plot(v, 6))
	expect(v.run.houses[6].kind == "wolf" and v.run.copper == purse - 2 * R.PRICE and v.hud._refused.text == "Plot taken", "%s: dropped on another it stays where it is" % size)
	finger(plot(v, 4), true)
	slide(plot(v, 6))
	await settle()
	var way: Vector2 = v._plot(4) - v._plot(6)
	expect(v.target().tone == "swap" and v._tried(6).distance_to(way) < 1.0, "%s: over one it changes places with, that one tries the other plot" % size)
	finger(where_is[0], false)
	expect(v._drops[4][0].length() < 1.0, "%s: and does not come from anywhere once it is dropped" % size)
	await frames(2)
	expect(v.run.houses[4].kind == "wolf" and v.run.houses[6].kind == "guard", "%s: two on the land change places" % size)
	await drag(slot(v, 3), v.hud.pad_rect().get_center())
	expect(v.run.frozen(3) and v.run.copper == purse - 2 * R.PRICE, "%s: dropped on Freeze it is frozen" % size)
	await drag(slot(v, 3), v.hud.pad_rect().get_center())
	expect(not v.run.frozen(3), "%s: and unfrozen the next time" % size)
	had = v.run.copper
	worth = v.run.worth(4)
	await drag(plot(v, 4), v.hud.shop_rect().get_center())
	expect(v.run.houses.has(4) and v.run.copper == had, "%s: dropped on the shop it stays where it was" % size)
	await drag(plot(v, 4), v.hud.pad_rect().get_center())
	expect(not v.run.houses.has(4) and v.run.copper == had + worth, "%s: dropped on Sell beside it it is sold" % size)
	await drag(plot(v, 6), v.hud.pad_rect().get_center() + Vector2(0, v.hud.pad_rect().size.y / 2.0 + Hand.reach() - 2.0))
	expect(not v.run.houses.has(6), "%s: also when the finger just misses it" % size)

	# Somebody who eats, fed by taps and by a drag.
	var was: Dictionary = v.run.who
	await deal(v)
	v.run.who = R.who("marshal", "beasts")
	v.run.houses[4] = house("snapper", 1, 1)
	v.rebuild()
	await settle()
	purse = v.run.copper
	var bite := int(R.entry(v.run.who, "snapper").feeds)
	await tap(slot(v, 3))
	expect(v.gainers() == [4], "%s: with a unit from the shop selected one sees who eats it" % size)
	await tap(plot(v, 4))
	expect(v.run.houses[4].grown == 0 and v.run.copper == purse and v.taken() == {"slot": 3} and v.target().tone == "eat" and v.gains() == {4: [bite, bite]}, "%s: a first tap on him only points at him and says what he would gain" % size)
	await tap(plot(v, 5))
	expect(v.taken() == {"plot": 5} and v.run.copper == purse, "%s: a tap on another then selects that" % size)
	await tap(slot(v, 3))
	expect(v.target().tone == "", "%s: and the first tap is forgotten" % size)
	await tap(plot(v, 4))
	finger(plot(v, 4), true)
	finger(plot(v, 4), false)
	await frames(2)
	expect(v.run.houses[4].kind == "snapper" and v.run.houses[4].parts == 1 and v.run.houses[4].grown == bite and v.run.copper == purse - R.PRICE and v.taken().is_empty(), "%s: a second tap feeds him, a quick one too, once" % size)
	finger(slot(v, 0), true)
	slide(plot(v, 4))
	await frames(1)
	expect(v.target().tone == "eat" and v.would_be(4) == [1, 1] and v.gains() == {4: [bite, bite]}, "%s: the arrow says so, and the label promises no level" % size)
	finger(where_is[0], false)
	await frames(2)
	expect(v.run.houses[4].grown == 2 * bite and v.run.copper == purse - 2 * R.PRICE, "%s: so does a drag" % size)
	v.run.houses[4].merge({"grown": R.most_gain("snapper") - 10, "honed": R.most_gain("snapper")}, true)
	finger(slot(v, 1), true)
	slide(plot(v, 4))
	await frames(1)
	expect(v.gains() == {4: [10, 0]}, "%s: near his most he is told no more than what is left" % size)
	slide(plot(v, spare(v)))
	await frames(1)
	expect(v.gains().is_empty() and v.gainers() == [4], "%s: over a free plot he only has his frame" % size)
	finger(where_is[0], false, 0, true)
	v.run.who = was
	await deal(v)
	# And somebody who promotes whoever is beside him.
	v.run.shop[3] = {"kind": "tinkerer", "price": R.PRICE}
	finger(slot(v, 3), true)
	slide(plot(v, 1))
	await frames(1)
	expect(v.target().tone == "free" and v.gains() == {4: [2 * R.RANK, 2 * R.RANK]} and v.gainers() == [4], "%s: a Tinkerer shows whom he would promote, and what for (%s)" % [size, v.gains()])
	finger(where_is[0], false, 0, true)
	await deal(v)

	# With some mercy, but not too much.
	to = spare(v)
	var r: Rect2 = v.plot_rect(to)
	var beside := Vector2(r.end.x + Hand.reach() * 0.7, r.get_center().y)
	await drag(slot(v, 4), beside)
	expect(v.run.houses.has(to), "%s: a drop just beside a plot counts" % size)
	had = v.run.copper
	await drag(slot(v, 3), Vector2(r.end.x + Hand.reach() * 1.5, r.get_center().y))
	expect(v.run.copper == had and not v.run.shop[3].is_empty(), "%s: one far from it does not" % size)
	v.get_parent().queue_free()
	await frames(2)


## Units offered for a new level: in the column of the shop, after its slots.
func check_offered() -> void:
	var v: Node = await new_run()
	var size := "low" if Ui.low else "high"
	var purse: int = v.run.copper
	for i in 3: # or the list would have to be scrolled on a phone
		v.run.shop[i] = {}
	for kind: String in ["cruiser", "rover"]:
		v.run.gifts.append({"kind": kind, "price": R.PRICE})
	await settle()
	expect([5, 6].all(func(i: int) -> bool: return v.hud.slot_under(slot(v, i)) == i and v.hud.shop_rect().encloses(v.hud.slot_rect(i, 7))), "%s: each has a slot in the shop" % size)
	await tap(slot(v, 5))
	expect(v.marked(5) and v.run.copper == purse and v.looked_at()[1].kind == "cruiser", "%s: a tap selects one and buys nothing" % size)
	await tap(v.hud.pad_rect().get_center())
	expect(v.run.frozen(5) and not v.run.frozen(6), "%s: Freeze freezes that one" % size)
	var to := spare(v)
	await tap(plot(v, to))
	expect(v.run.houses[to].kind == "cruiser" and v.run.copper == purse - R.PRICE and v.run.gifts.size() == 1, "%s: a tap on a plot buys it, and the other stays" % size)
	v.run.copper = R.PRICE - 1
	await drag(slot(v, 5), plot(v, spare(v)))
	expect(v.run.gifts.size() == 1 and v.hud._refused.text == "Not enough copper", "%s: without the copper it stays" % size)
	v.run.copper = R.PRICE
	to = spare(v)
	await drag(slot(v, 5), plot(v, to))
	expect(v.run.houses[to].kind == "rover" and v.run.gifts.is_empty() and v.run.copper == 0, "%s: with it a drag buys it" % size)
	v.get_parent().queue_free()
	await frames(2)


## What must not do anything.
func check_strays() -> void:
	var v: Node = await new_run()
	var size := "low" if Ui.low else "high"
	var was: Dictionary = v.run.houses.duplicate(true)
	var same := func() -> bool: return v.run.houses == was and v.run.copper == 50 and v.carry.is_empty() and v.run.shop.all(func(s: Dictionary) -> bool: return not s.is_empty() and not s.get("frozen", false))
	await drag(slot(v, 0), Vector2(v.screen.end.x + 300.0, plot(v, 5).y))
	expect(same.call(), "%s: dragged off the screen nothing happens" % size)
	await drag(plot(v, 5), Vector2(plot(v, 5).x, -200.0))
	expect(same.call(), "%s: nor with one of the land" % size)
	finger(slot(v, 0), true)
	slide(plot(v, spare(v)))
	finger(plot(v, spare(v)), false, 0, true)
	await frames(2)
	expect(same.call(), "%s: a finger the system takes away drops nothing" % size)
	finger(slot(v, 0), true)
	slide(slot(v, 0) + Vector2(Hand.SLACK * Ui.point * 0.7, 0))
	expect(not v.dragging(), "%s: a finger that slips a little does not drag" % size)
	finger(where_is[0], false)
	await frames(2)
	expect(same.call() and v.marked(0), "%s: it taps" % size)
	v._take([])
	# A second finger ends what the first was doing.
	finger(slot(v, 0), true)
	slide(plot(v, spare(v)))
	expect(v.dragging(), "%s: one finger drags" % size)
	finger(v.screen.get_center() + Vector2(60, 40), true, 1)
	expect(not v.dragging(), "%s: with a second it no longer does" % size)
	finger(where_is[0], false)
	finger(where_is[1], false, 1)
	await frames(2)
	expect(same.call(), "%s: and nothing is bought when both are lifted" % size)
	# Two apart zoom, and what was between them stays there.
	var mid: Vector2 = v._open_view().get_center()
	var tile: Vector2 = v.board_at(mid)
	var zoom: float = v.zoom
	finger(mid - Vector2(40, 0), true)
	finger(mid + Vector2(40, 0), true, 1)
	for i in 4:
		slide(mid - Vector2(40 + 10 * (i + 1), 0), 0, 1)
		slide(mid + Vector2(40 + 10 * (i + 1), 0), 1, 1)
	expect(v.zoom > zoom * 1.8 and v.board_at(mid).distance_to(tile) < 0.3, "%s: two fingers zoom around what is between them (%.2f to %.2f)" % [size, zoom, v.zoom])
	finger(where_is[1], false, 1)
	finger(where_is[0], false)
	await frames(2)
	expect(same.call() and v.taken().is_empty() and Hand._touches.is_empty() and not Hand.many, "%s: and do nothing else" % size)
	v._look()
	await tap(slot(v, 0))
	expect(v.marked(0), "%s: after which a tap is a tap" % size)
	v._take([])
	# One finger on the ground moves nothing while all plots are in view.
	var pan: Vector2 = v.pan
	await drag(plot(v, spare(v)), plot(v, 5))
	expect(v.pan == pan and v._chosen().is_empty() and v._box.is_empty() and same.call(), "%s: a finger over the ground neither draws a box nor moves the plots" % size)
	# What looks like a mouse still is one.
	finger(slot(v, 0), true)
	finger(slot(v, 0), false)
	await frames(2)
	expect(v._mouse == Hand.AWAY and Hand.finger, "%s: a finger that is up is nowhere" % size)
	v.get_parent().queue_free()
	await frames(2)


func check_long() -> void:
	var v: Node = await new_run()
	var size := "low" if Ui.low else "high"
	var tip := func() -> bool: return not v.hud._tip.is_empty() and Hand.tells()
	for i in 2: # the score over the land, and the commander
		finger(v.hud._tellers[i].get_center(), true)
		Hand.advance(Hand.LONG + 0.05)
		await frames(2)
		expect(tip.call(), "%s: a long press tells about %s" % [size, ["the score", "the commander"][i]])
		finger(where_is[0], false)
		await frames(2)
	var who: Vector2 = v.hud._tellers[1].get_center()
	expect(not tip.call(), "%s: there is no tooltip at first" % size)
	finger(who, true)
	await frames(2)
	expect(not tip.call(), "%s: nor as soon as a finger is down" % size)
	Hand.advance(Hand.LONG + 0.05)
	await frames(2)
	expect(tip.call(), "%s: a long press shows it" % size)
	finger(who, false)
	await frames(2)
	expect(not tip.call(), "%s: until it is lifted" % size)
	await tap(who)
	expect(tip.call(), "%s: a tap on what does nothing else shows it too" % size)
	await tap(slot(v, 0))
	expect(not tip.call() and v.marked(0), "%s: until the next tap" % size)
	v._take([])
	# On a unit it opens the box, and drags nothing by itself.
	finger(slot(v, 1), true)
	Hand.advance(Hand.LONG + 0.05)
	await frames(2)
	expect(Hand.long and not v.dragging() and v.looked_at()[1].kind == "archer", "%s: a long press on a unit shows its box and starts no drag" % size)
	finger(slot(v, 1), false)
	await frames(2)
	expect(v.run.copper == 50 and v.marked(1), "%s: which stays, for it is a tap after all" % size)
	# The numbers under the squares of the box.
	var told := func() -> String:
		Ui.seen_text = []
		await settle()
		var out := "\n".join(Ui.seen_text.map(func(t: Array) -> String: return t[0]))
		Ui.seen_text = null
		return out
	expect(not "Damage: " in await told.call() and not "Armor: " in await told.call(), "%s: the box has no numbers by itself" % size)
	await tap(spot(v, "square:Attack"))
	var it: String = await told.call()
	expect(v.card.opened() == "Attack" and "Damage: " in it and "Range: " in it and not "Armor: " in it and v.marked(1), "%s: a tap on its attack shows them and they stay, with the unit still selected" % size)
	await tap(spot(v, "square:Defense"))
	it = await told.call()
	expect(v.card.opened() == "Defense" and "Health: " in it and "Armor: " in it and "Move speed: " in it and not "Damage: " in it, "%s: another square takes its place" % size)
	await tap(spot(v, "square:Defense"))
	expect(v.card.opened() == "" and not "Armor: " in await told.call() and v.marked(1), "%s: a second tap puts them away" % size)
	await tap(spot(v, "square:Attack"))
	await tap(slot(v, 2))
	expect(v.card.opened() == "" and not "Damage: " in await told.call() and v.marked(2), "%s: and so does one anywhere else" % size)
	v.get_parent().queue_free()
	await frames(2)


## A fight can be paused, sped up, looked at from closer and moved along with one finger.
func check_fight() -> void:
	var v: Node = await new_run()
	var size := "low" if Ui.low else "high"
	await tap(spot(v, "r_ready"))
	expect(v.phase == "fight", "%s: Ready is tapped" % size)
	v.opening = 9.0
	v._glide()
	await settle()
	await tap(spot(v, "pause"))
	expect(v.paused, "%s: there is a pause to tap" % size)
	await tap(spot(v, "speed:5"))
	expect(v.speed == 4.0 and v.paused, "%s: and the speeds" % size)
	var pan: Vector2 = v.pan
	var from: Vector2 = v.hud_at_tile(Vector2(14, 4))
	finger(from, true)
	slide(from + Vector2(60, 30))
	expect(v.pan.distance_to(pan) > 40.0 and v._box.is_empty() and v.speed == 4.0, "%s: a finger moves the view (%s)" % [size, v.pan - pan])
	finger(where_is[0], false)
	await frames(2)
	expect(v._chosen().is_empty(), "%s: and draws no box" % size)
	v._look()
	var zoom: float = v.zoom
	for i in 2:
		finger(from, true)
		finger(from, false)
	await frames(2)
	expect(v.zoom > zoom * 1.5, "%s: a double tap shows it from closer" % size)
	Hand.advance(1.0)
	for i in 2:
		finger(from, true)
		finger(from, false)
	await frames(2)
	expect(is_equal_approx(v.zoom, zoom), "%s: and another all of it" % size)
	var one: Dictionary = v.m.units[0]
	await tap(v.hud_at_tile(v._unit_drawn(one)))
	expect(v.selected.size() == 1, "%s: a tap on a unit shows it" % size)
	await tap(spot(v, "pause"))
	expect(not v.paused, "%s: and the pause goes on again" % size)
	await tap(spot(v, "menu"))
	expect(v.menu, "%s: the menu opens" % size)
	await settle()
	await tap(spot(v, "settings"))
	await settle()
	expect(v.settings.open, "%s: and the settings" % size)
	await tap(spot(v, "tab:Audio"))
	await settle()
	var a := spot(v, "dial:master:8")
	finger(a, true)
	await frames(2)
	slide(spot(v, "dial:master:3"))
	finger(where_is[0], false)
	await frames(2)
	expect(Settings.get_value("master") == 3, "%s: whose sliders follow a finger (%d)" % [size, Settings.get_value("master")])
	Settings._values.clear()
	v.get_parent().queue_free()
	await frames(2)


## A mouse does the same by clicks, and what it can do besides is as it was.
func check_mouse() -> void:
	var v: Node = await new_run()
	var move := func(at: Vector2) -> void:
		var e := InputEventMouseMotion.new()
		e.position = root.get_final_transform() * at
		root.push_input(e)
		await frames(2)
	var click := func(at: Vector2) -> void:
		await move.call(at)
		for down in [true, false]:
			var e := InputEventMouseButton.new()
			e.button_index = MOUSE_BUTTON_LEFT
			e.pressed = down
			e.position = root.get_final_transform() * at
			root.push_input(e)
		await frames(2)
	await click.call(slot(v, 0))
	expect(v.marked(0) and not v.arrow.up(), "a click selects, and no arrow shows over the shop")
	await move.call(plot(v, spare(v)))
	expect(v.target().tone == "free" and v.arrow.up() and v.arrow.tone == "free", "it does over a plot that takes it")
	await move.call(plot(v, 4))
	expect(v.target().to == "", "not over one that does not")
	await move.call(v.hud.pad_rect().get_center())
	expect(v.target().tone == "freeze" and v.arrow.tone == "freeze", "and over Freeze")
	await click.call(v.hud.pad_rect().get_center())
	expect(v.run.frozen(0), "which a click works too")
	await click.call(plot(v, spare(v)))
	expect(v.run.copper == 50 - R.PRICE and v.run.shop[0].is_empty(), "and one on the plot buys it, frozen or not")
	expect(v._pointed and Hand.there() and Hand.tells(), "a mouse is always somewhere, and told at once")
	v.get_parent().queue_free()
	await frames(2)


# --- a shop with more in it than it has room for ---

func offer(v: Node, n: int) -> void:
	await deal(v)
	for i in n - 5:
		v.run.gifts.append({"kind": ["guard", "archer", "medic"][i % 3], "price": 0})
	v.hud.to_top()
	await settle()


## The slots that can be pressed, and where.
func pressed(v: Node) -> Dictionary:
	var out := {}
	for h: Array in v._hits:
		if h[1].begins_with("slot:"):
			out[int(h[1].get_slice(":", 1))] = h[0]
	return out


func wheel(at: Vector2, down: bool, times := 1) -> void:
	for i in times:
		for press in [true, false]:
			var e := InputEventMouseButton.new()
			e.button_index = MOUSE_BUTTON_WHEEL_DOWN if down else MOUSE_BUTTON_WHEEL_UP
			e.pressed = press
			e.position = root.get_final_transform() * at
			Input.parse_input_event(e)
	Input.flush_buffered_events()
	await settle()


## With `n` on offer: as high as ever, every one can be reached, and none can be pressed where it is not seen.
func check_list(v: Node, name: String) -> void:
	await offer(v, 5)
	var hud: Object = v.hud
	var high: float = hud.slot_h()
	var list: Rect2 = hud.list_rect()
	expect(hud.most() == 0.0 and pressed(v).size() == 5, "%s: five fit" % name)
	for n: int in [7, 12]:
		await offer(v, n)
		var zoom: float = v.zoom
		expect(hud.slot_h() == high and hud.most() > 0.0, "%s: with %d they are as high" % [name, n])
		var met := {}
		for step in n:
			var seen := pressed(v)
			for i: int in seen:
				met[i] = maxf(met.get(i, 0.0), seen[i].size.y)
				expect(list.encloses(seen[i]) and hud.slot_under(seen[i].get_center()) == i, "%s: slot %d is only pressed where it is seen" % [name, i])
			await wheel(list.get_center(), true)
		expect(met.size() == n and met.values().all(func(y: float) -> bool: return is_equal_approx(y, high)), "%s: the wheel brings all %d whole into sight" % [name, n])
		expect(is_equal_approx(hud._shown, ceilf(hud.most())) and is_equal_approx(hud.slot_rect(n - 1).end.y, list.end.y) and v.zoom == zoom, "%s: and stops at the last one, without a zoom" % name)
		await wheel(list.get_center(), false, 30)
		expect(hud._shown == 0.0 and hud.slot_rect(0).position == list.position, "%s: and back at the first" % name)
		# A key and a pick bring theirs into sight; out of the list none is under the pointer.
		expect(hud.slot_under(Vector2(list.get_center().x, list.end.y + high / 2.0)) == -1, "%s: none is under the pointer below the list" % name)
		v._key_slot(6)
		await settle()
		expect(v.marked(6) and pressed(v).has(6) and is_equal_approx(pressed(v)[6].size.y, high), "%s: the key 7 shows the seventh" % name)
		v.act("r_reroll")
		await settle()
		expect(hud._shown == 0.0, "%s: a reroll goes back to the top" % name)
		# What is bought leaves no hole, and what comes is seen.
		await deal(v)
		for i in n - 5:
			v.run.gifts.append({"kind": "guard", "price": 0})
		await settle()
		var second: Rect2 = hud.slot_rect(1)
		expect(v.run.buy(1, spare(v)) and hud.slot_rect(2) == second and hud.rows().size() == n - 1, "%s: the next one moves up for one that is bought" % name)
		hud.fly(v.run.gifts[-1], 4)
		await settle()
		expect(pressed(v).has(n - 1) and is_equal_approx(pressed(v)[n - 1].size.y, high), "%s: the list goes to a unit that flies in" % name)
		v.rebuild()


func check_scroll(size: String) -> void:
	var v := await new_run()
	await check_list(v, size)
	await offer(v, 12)
	var hud: Object = v.hud
	var step: float = hud.slot_h() + hud._gap()
	var copper: int = v.run.copper
	# Up: it goes with the finger, and comes to rest at a whole slot.
	var from := slot(v, 3)
	Hand.advance(1.0)
	finger(from, true)
	await frames(1)
	slide(from - Vector2(6, step * 1.7))
	await frames(2)
	expect(hud.gripped() and v.carry.is_empty() and not v.dragging() and absf(hud._shown - step * 1.7) < 2.0, "%s: a finger that goes up takes the list along (%.0f of %.0f)" % [size, hud._shown, step * 1.7])
	finger(where_is[0], false)
	await settle()
	expect(not hud.gripped() and hud._shown > 0.0 and absf(hud._shown - hud._whole(hud._shown)) <= 1.0, "%s: which comes to rest at a whole slot" % size)
	expect(v.run.copper == copper and v.taken().is_empty() and v.looked_at().is_empty(), "%s: nothing is bought or selected by it" % size)
	# The buttons beside it: one slot a press, more while it is held, and each only while there is more that way.
	hud.to_top()
	await settle()
	var held: Dictionary = v.taken()
	expect(not hud.more(false) and hud.more(true) and v._hits.filter(func(h: Array) -> bool: return h[1].begins_with("scroll:")).size() == 1, "%s: at the top only the one down is there" % size)
	for down: bool in [false, true]:
		var r: Rect2 = hud.more_rect(down)
		expect(minf(r.size.x, r.size.y) / Ui.point >= 44.0 and not r.intersects(hud.pad_rect()) and not r.intersects(hud.shop_rect()) and range(R.plots(v.run.who)).all(func(i: int) -> bool: return not r.intersects(v.plot_rect(i))), "%s: a button for a thumb, clear of all else" % size)
	await tap(hud.more_rect(true).get_center())
	await settle()
	expect(absf(hud._shown - step) <= 1.0 and v.taken() == held, "%s: a press goes down by a slot (%.0f of %.0f)" % [size, hud._shown, step])
	await tap(hud.more_rect(false).get_center())
	await settle()
	expect(hud._shown == 0.0, "%s: the other back up" % size)
	finger(hud.more_rect(true).get_center(), true)
	for i in 60:
		Motion.advance(0.05)
		await frames(1)
	finger(where_is[0], false)
	await settle()
	expect(is_equal_approx(hud._shown, ceilf(hud.most())) and not hud.more(true) and hud.more(false), "%s: held it goes to the end" % size)
	# Two fingers scroll too, and leave the land as it is.
	hud.to_top()
	await settle()
	var zoom: float = v.zoom
	var mid: Vector2 = hud.list_rect().get_center()
	finger(mid + Vector2(-30, 60), true)
	finger(mid + Vector2(30, 60), true, 1)
	slide(mid + Vector2(-30, -20))
	slide(mid + Vector2(30, -20), 1)
	finger(where_is[1], false, 1)
	finger(where_is[0], false)
	await settle()
	expect(hud._shown > 0.0 and v.zoom == zoom, "%s: two fingers do as well, and nothing zooms" % size)
	# Towards the land: it lifts the unit, wherever the list is.
	hud._go_to(hud.most())
	await settle()
	var plot_at := spare(v)
	await drag(slot(v, 11), plot(v, plot_at))
	expect(v.run.houses.has(plot_at) and v.run.gifts.size() == 6, "%s: a finger towards the land lifts the last one" % size)
	v.get_parent().free()


func check_mouse_scroll() -> void:
	var v := await new_run()
	await check_list(v, "1280x720")
	await offer(v, 12)
	var hud: Object = v.hud
	var point := func(at: Vector2, down: Variant) -> void:
		var e: InputEventMouse = InputEventMouseMotion.new() if down == null else InputEventMouseButton.new()
		e.position = root.get_final_transform() * at
		if down == null:
			e.button_mask = MOUSE_BUTTON_MASK_LEFT
		else:
			e.button_index = MOUSE_BUTTON_LEFT
			e.pressed = down
		Input.parse_input_event(e)
		Input.flush_buffered_events()
	var bar: Vector2 = hud._thumb().get_center()
	point.call(bar, true)
	point.call(bar + Vector2(0, 600), null)
	await frames(2)
	expect(is_equal_approx(hud._shown, ceilf(hud.most())), "the bar takes the list to its end")
	point.call(bar + Vector2(0, 600), false)
	await settle()
	expect(is_equal_approx(hud._shown, ceilf(hud.most())) and not hud.gripped(), "where it stays")
	var at: Vector2 = hud.slot_rect(10).get_center()
	point.call(at, true)
	point.call(at - Vector2(0, 80), null)
	await frames(1)
	expect(v.dragging() and v.carry.slot == 10 and not hud.gripped(), "a mouse that goes up on a slot lifts the unit")
	v._drop_all()
	point.call(at, false)
	v.get_parent().free()


# --- the arrow ---

## What it says of all there is to point at, and how it moves.
func check_arrow() -> void:
	var a := Arrow.new()
	expect(not a.up(), "there is no arrow at first")
	a.aim(Vector2.ZERO, Vector2(300, 0), "free")
	expect(a.up() and a._to == Vector2(300, 0), "it is where it points at once")
	a.aim(Vector2.ZERO, Vector2(500, 80), "free")
	expect(a._to == Vector2(500, 80), "and follows without a spring")
	a.aim(Vector2.ZERO, Vector2(300, 0), "free")
	expect(not Motion._springs.keys().any(func(k: Variant) -> bool: return "arrow" in str(k)), "nothing of it swings")
	expect(a._middle(a._from, a._to).y < -20.0, "bends upwards")
	a.aim(Vector2.ZERO, Vector2(300, 0), "bad")
	expect(a._colour(1.0) == Arrow.TONES.free and a._turned == Motion.now, "and does not change colour at once")
	Motion.advance(0.04)
	expect(a._colour(1.0) != Arrow.TONES.free and a._colour(0.0) == Arrow.TONES.free, "the head does first")
	for i in 4:
		Motion.advance(0.05)
	expect(a._colour(0.0).is_equal_approx(Arrow.TONES.bad), "then all of it")
	for y: float in [-1.0, 1.0]:
		expect(a._middle(Vector2.ZERO, Vector2(0.5, 300 * y)).distance_to(a._middle(Vector2.ZERO, Vector2(-0.5, 300 * y))) < 2.0, "it never jumps from one side to the other")
	a.aim(Vector2.ZERO, Vector2(300, 0), "bad")
	a.let_go(true)
	expect(not a.up() and a._over.hit, "let go, it runs into what took the unit")
	Settings._values.motion = "reduced"
	var b := Arrow.new()
	b.aim(Vector2.ZERO, Vector2(10, 0))
	b.aim(Vector2.ZERO, Vector2(300, 0), "sell")
	expect(b._to == Vector2(300, 0) and b._colour(0.0) == Arrow.TONES.sell, "with less motion it has its new colour at once")
	Settings._values.clear()
	var seen := {}
	for t: Color in Arrow.TONES.values():
		seen[t] = true
	expect(seen.size() == Arrow.TONES.size(), "every colour says something else")


# --- sizes ---

const LEAST := 43.0 # points
## These stand closer, or are there to be read and not to be hit.
const SMALLER := {"dial": 40.0, "pick": 40.0, "page": 0.0, "unit": 0.0}

## Everything that is pressed is big enough for a thumb, whole, and clear of the notch and the home bar.
func fits(v: Node, what: String) -> void:
	await settle()
	var modal := -1
	for i in v._hits.size():
		if v._hits[i][1] == "modal":
			modal = i
	for h: Array in v._hits.slice(modal + 1):
		var kind: String = h[1].get_slice(":", 0)
		if kind in ["panel", "modal"]:
			continue
		var r: Rect2 = h[0]
		var size := r.size / Ui.point
		var least: float = SMALLER.get(kind, LEAST)
		expect((size.y >= least and (kind == "dial" or size.x >= least)), "%s: %s is big enough (%.0f by %.0f points)" % [what, h[1], size.x, size.y])
		expect(Ui.whole(v.screen).grow(1.0).encloses(r) and v.screen.grow(8.0).encloses(r), "%s: %s is on the free part of the screen" % [what, h[1]])


## The box of a unit that has gained all it can: big letters, everything in it, clear of the words and of each other.
func check_box(v: Node, kind: String, name: String) -> void:
	var h := house(kind, 2, 2)
	h.merge({"grown": R.most_gain(kind), "honed": R.most_gain(kind)}, true)
	v.run.houses = {4: h}
	v.rebuild()
	v.looked = {"plot": 4}
	await settle()
	Ui.seen_text = []
	await frames(2)
	var box: Rect2 = v.card.seat
	var side: float = box.end.x - v.card.aside
	var seen := {}
	var last: int = Ui.seen_text.map(func(t: Array) -> String: return t[0]).rfind(v._name(v.looked_at()[1].kind)) # one frame of it
	for t: Array in Ui.seen_text.slice(last):
		if t[2] == v.ui and box.has_point(t[1].get_center()) and t[1].get_center().x < side:
			seen[[t[0], t[1]]] = true
	Ui.seen_text = null
	var all: Array = seen.keys()
	var said: Array = all.map(func(t: Array) -> String: return t[0])
	expect(all.all(func(t: Array) -> bool: return t[1].size.y / Ui.point >= 8.4 and t[1].end.x <= side + 1.0 and box.encloses(t[1])), "%s: all in the box of %s is big enough and in it: %s" % [name, kind, all])
	for i in all.size():
		for k in i:
			expect(not all[i][1].grow(-1.0).intersects(all[k][1].grow(-1.0)), "%s: %s and %s of %s lie over each other" % [name, all[i][0], all[k][0], kind])
	expect(not said.any(func(t: String) -> bool: return "(+" in t or t in ["Armor", "Damage", "Health", "Speed", "Range"]) and v.unit_tags(v.looked_at()[1])[0] in said, "%s: %s has its tags and no list of numbers: %s" % [name, kind, said])


## The page of heroes by finger: a tap picks, and what he does is on the page.
func check_heroes(page: Node, name: String) -> void:
	await settle()
	await tap(page.face_rect(4).get_center())
	expect(page.picked == page.ids[4], "%s: a tap on a face picks him" % name)
	await settle()
	expect(page._tip.is_empty() and not Hand.tells(), "%s: and leaves nothing lying over the page" % name)


func check_sizes() -> void:
	var app: App = load("res://scenes/app.tscn").instantiate()
	root.add_child(app)
	await frames(3)
	var name := "%dx%d" % [Fit.points.x, Fit.points.y]
	expect(Ui.low and app.screen.screen.size.y >= Fit.LEAST.y - 1.0, "%s: a phone has the low layout" % name)
	expect(Ui.CAP / Ui.point >= 8.4, "%s: and letters one can read (%.1f points)" % [name, Ui.CAP / Ui.point])
	await fits(app.screen, name + " title")
	app.screen.settings.open = true
	for tab: String in app.screen.settings.tabs():
		app.screen.settings.tab = tab
		await fits(app.screen, "%s %s settings" % [name, tab])
	app.show_heroes("versus")
	await frames(2)
	await fits(app.screen, name + " heroes")
	await check_heroes(app.screen, name)
	app.play_rounds("versus", "marshal")
	await frames(3)
	var v: Node = app.screen
	await deal(v)
	await fits(v, name + " build")
	for i in R.plots(v.run.who):
		var r: Rect2 = v.plot_rect(i)
		expect(r.size.x / Ui.point >= 41.0, "%s: a plot is big enough (%.0f points)" % [name, r.size.x / Ui.point])
		expect(not r.intersects(v.hud.mid_block()) and not r.intersects(v.hud.pad_rect()) and not r.intersects(v.hud.shop_rect()) and v.screen.encloses(r), "%s: and clear of the box, Freeze and the shop" % name)
	var rows := ["r_reroll", "r_ready"].map(func(x: String) -> Rect2: return v._hits.filter(func(h: Array) -> bool: return h[1] == x)[0][0])
	expect(rows[0].size.x == rows[1].size.x and rows[0].end.y < rows[1].position.y and v.hud.list_rect().end.y <= rows[0].position.y, "%s: Reroll has a row over Ready, under the list" % name)
	expect(v.hud.slot_h() / Ui.point >= 44.0 and v.hud.most() == 0.0 and not v._hits.any(func(h: Array) -> bool: return h[1] == "scroll"), "%s: five slots are as high as a thumb needs (%.1f points), all fit and nothing scrolls" % [name, v.hud.slot_h() / Ui.point])
	expect(not v.hud.pad_rect().intersects(v.hud.mid_block()) and not v.hud.pad_rect().intersects(v.hud.shop_rect()), "%s: Freeze is clear of them too" % name)
	for pack: String in R.PACKS:
		app.play_rounds("versus", "marshal", pack)
		await frames(3)
		v = app.screen
		await deal(v)
		for kind: String in v.run.who.pool:
			await check_box(v, kind, name)
	app.play_rounds("versus", "marshal")
	await frames(3)
	v = app.screen
	await deal(v)
	v._look_at_slot(0)
	await fits(v, name + " with a unit selected")
	v.menu = true
	await fits(v, name + " pause")
	v.menu = false
	v._go()
	v.opening = 9.0
	v._glide()
	v.paused = true
	await fits(v, name + " fight")
	for i in 4:
		expect(not v.hud.speed_rect(i).intersects(v.hud.mid_block()), "%s: the speeds are clear of the box" % name)
	v.outcome = 1
	v.phase = "result"
	await fits(v, name + " result")
	v.phase = "end"
	await fits(v, name + " end")
	app.queue_free()
	await frames(2)
