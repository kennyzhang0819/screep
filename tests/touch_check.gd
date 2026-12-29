extends SceneTree
## The game with a finger: everything here is done by touch events alone, as the system sends them; Godot makes the mouse events of them.
## godot --headless --path . -s tests/touch_check.gd [-- part=shop|sizes|arrow]

const App := preload("res://view/app.gd")
const Ui := preload("res://view/ui.gd")
const Fit := preload("res://view/fit.gd")
const Hand := preload("res://view/hand.gd")
const Arrow := preload("res://view/arrow.gd")
const Motion := preload("res://view/motion.gd")
const Settings := preload("res://view/settings.gd")
const Rich := preload("res://view/rich.gd")
const Offer := preload("res://view/offer.gd")
const Towns := preload("res://view/towns.gd")
const Brief := preload("res://view/rounds_brief.gd")
const R := preload("res://sim/rounds_defs.gd")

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
	Offer.path = "user://touch_check_offer.cfg"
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
			await check_pairs()
			await check_strays()
			await check_long()
			await check_fight()
		on(null)
		await check_mouse()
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
	app.play_rounds("marshal", "freeplay")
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
	expect(not v.run.frozen(3), "%s: and then it says Thaw" % size)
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
	expect(not v.run.frozen(3), "%s: and thawed the next time" % size)
	had = v.run.copper
	worth = v.run.worth(4)
	await drag(plot(v, 4), v.hud.shop_rect().get_center())
	expect(not v.run.houses.has(4) and v.run.copper == had + worth, "%s: dropped on the shop it is sold" % size)
	await drag(plot(v, 6), v.hud.pad_rect().get_center())
	expect(not v.run.houses.has(6), "%s: and where Sell is for a selected one" % size)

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
	# And somebody who trains whoever is beside him.
	var gives := int(R.entry(v.run.who, "medic").trains.hp)
	finger(slot(v, 3), true)
	slide(plot(v, 8))
	await frames(1)
	expect(v.target().tone == "free" and v.gains() == {4: [2 * gives, 0]} and v.gainers() == [4], "%s: a medic shows whom he would train, and how much (%s)" % [size, v.gains()])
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


## `kinds` on offer after the shop's slots, every two of them a choice.
func give_pairs(v: Node, kinds: Array) -> void:
	v.run.gifts.clear()
	for i in kinds.size():
		v.run.gifts.append({"kind": kinds[i], "price": R.PRICE, "pair": 50 + i / 2})
	await settle()


## Two units offered for a new level, of which one can be bought.
func check_pairs() -> void:
	var v: Node = await new_run()
	var size := "low" if Ui.low else "high"
	var purse: int = v.run.copper
	await give_pairs(v, ["cruiser", "walker", "rover", "howitzer"])
	expect(range(5, 9).all(func(i: int) -> bool: return v.hud.slot_under(slot(v, i)) == i), "%s: each of two pairs has a place of its own" % size)
	await tap(slot(v, 6))
	expect(v.marked(6) and v.run.copper == purse and v.looked_at()[1].kind == "walker" and v.run.gifts.size() == 4, "%s: a tap on one of a pair selects it and buys nothing" % size)
	await tap(v.hud.pad_rect().get_center())
	expect(v.run.frozen(5) and v.run.frozen(6) and not v.run.frozen(7), "%s: Freeze freezes both" % size)
	await tap(v.hud.pad_rect().get_center())
	expect(not v.run.frozen(5) and not v.run.frozen(6), "%s: and thaws both" % size)
	var to := spare(v)
	await tap(plot(v, to))
	expect(v.run.houses[to].kind == "walker" and v.run.copper == purse - R.PRICE and v.run.gifts.map(func(g: Dictionary) -> String: return g.kind) == ["rover", "howitzer"], "%s: a tap on a plot buys it, and the other one is gone" % size)
	expect(v.hud._given_up.map(func(g: Array) -> String: return g[0].kind) == ["cruiser"], "%s: and is seen to go" % size)
	await settle()
	expect(v.hud._given_up.is_empty(), "%s: for a moment" % size)
	to = spare(v)
	await drag(slot(v, 5), plot(v, to))
	expect(v.run.houses[to].kind == "rover" and v.run.gifts.is_empty() and v.run.copper == purse - 2 * R.PRICE, "%s: so does a drag" % size)
	# Without the copper it says so, and both stay.
	await give_pairs(v, ["cruiser", "walker"])
	v.run.copper = R.PRICE - 1
	await drag(slot(v, 5), plot(v, spare(v)))
	expect(v.run.gifts.size() == 2 and v.hud._refused.text == "Not enough copper", "%s: without the copper both stay" % size)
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
	var square: Vector2 = v.card.seat.position + Vector2(v.card.TEXT_X + 20.0, 56.0)
	finger(square, true)
	Hand.advance(Hand.LONG + 0.05)
	await frames(2)
	expect(v._mouse.distance_to(square) < 1.0 and Hand.tells() and v.marked(1), "%s: and a press on a square of it asks for its numbers, with the unit still selected" % size)
	finger(square, false)
	await frames(2)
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


# --- the arrow ---

## What it says of all there is to point at, and how it moves.
func check_arrow() -> void:
	var a := Arrow.new()
	expect(not a.up(), "there is no arrow at first")
	a.aim(Vector2.ZERO, Vector2(300, 0), "free")
	expect(a.up() and a._tip.length() < 1.0, "it grows out of the unit")
	var most := 0.0
	for i in 60:
		Motion.advance(1.0 / 60.0)
		a.aim(Vector2.ZERO, Vector2(300, 0), "free")
		most = maxf(most, a._tip.x)
	expect(a._tip.distance_to(Vector2(300, 0)) < 1.0 and most > 302.0 and most < 345.0, "springs a little past what it points at and is there within a second (%.0f)" % most)
	expect(a._mid.y < -20.0, "bends upwards")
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
	expect(b._tip == Vector2(300, 0) and b._mid == b._middle(Vector2.ZERO, Vector2(300, 0)) and b._colour(0.0) == Arrow.TONES.sell, "with less motion it is where it points at once")
	Settings._values.clear()
	var seen := {}
	for t: Color in Arrow.TONES.values():
		seen[t] = true
	expect(seen.size() == Arrow.TONES.size(), "every colour says something else")


# --- sizes ---

const LEAST := 43.0 # points
## These stand closer, or are there to be read and not to be hit.
const SMALLER := {"slot": 41.0, "dial": 40.0, "pick": 40.0, "page": 0.0, "unit": 0.0}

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
	expect(said.any(func(t: String) -> bool: return t.begins_with("(+")) and "Armor" in said and v.unit_tags(v.looked_at()[1])[0] in said, "%s: %s has its numbers, what it gained and its tags: %s" % [name, kind, said])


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
	for mode: String in ["start", "freeplay"]:
		app.show_mode(mode)
		await frames(2)
		await fits(app.screen, "%s %s" % [name, mode])
	app.play_rounds("marshal", "freeplay")
	await frames(3)
	var v: Node = app.screen
	await deal(v)
	await fits(v, name + " build")
	for i in R.plots(v.run.who):
		var r: Rect2 = v.plot_rect(i)
		expect(r.size.x / Ui.point >= 41.0, "%s: a plot is big enough (%.0f points)" % [name, r.size.x / Ui.point])
		expect(not r.intersects(v.hud.mid_block()) and not r.intersects(v.hud.pad_rect()) and not r.intersects(v.hud.shop_rect()) and v.screen.encloses(r), "%s: and clear of the box, Freeze and the shop" % name)
	expect(not v.hud.pad_rect().intersects(v.hud.mid_block()) and not v.hud.pad_rect().intersects(v.hud.shop_rect()), "%s: Freeze is clear of them too" % name)
	for n in [2, 4, 6]:
		await give_pairs(v, ["marksman", "howitzer", "battle_bus", "war_engine", "rover", "hacker"].slice(0, n))
		await fits(v, "%s with %d pairs" % [name, n / 2])
		for i in 5 + n:
			var r: Rect2 = v.hud.slot_rect(i, 5 + n)
			expect(minf(r.size.x, r.size.y) / Ui.point >= 44.0, "%s: slot %d can be pressed with %d pairs open (%.0f points)" % [name, i, n / 2, r.size.y / Ui.point])
		for k in n / 2:
			var frame: Rect2 = v.hud.pair_rect(k, n / 2)
			expect(v.screen.encloses(frame) and not frame.intersects(v.hud.pad_rect()) and not frame.intersects(v.hud.mid_block()) and not frame.intersects(v.hud.shop_rect()) and range(R.plots(v.run.who)).all(func(p: int) -> bool: return not frame.intersects(v.plot_rect(p))), "%s: a pair is clear of the plots, the box, Freeze and the shop" % name)
	v.run.gifts.clear()
	for pack: String in R.PACKS:
		app.play_rounds("marshal", "freeplay", pack)
		await frames(3)
		v = app.screen
		await deal(v)
		for kind: String in v.run.who.pool:
			await check_box(v, kind, name)
	app.play_rounds("marshal", "freeplay")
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
