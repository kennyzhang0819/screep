extends "res://tests/touch_check.gd"
## The run with banners (docs/banners.md): its rules, and its screen by mouse and by finger, through to the next round.
## godot --headless --path . -s tests/banners_check.gd     (`-- part=rules`, `view`: shares to run side by side)

const Banners := preload("res://sim/banners.gd")
const View := preload("res://view/banners_view.gd")
const Clash := preload("res://sim/clash.gd")
const Best := preload("res://view/best.gd")


func _initialize() -> void:
	var ears := Ears.new()
	OS.add_logger(ears)
	var part := ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("part="):
			part = a.get_slice("=", 1)
	Settings.path = "user://banners_check.cfg"
	DirAccess.remove_absolute(Settings.path)
	Towns.path = "user://banners_check_towns.json"
	Brief.path = "user://banners_check_last.cfg"
	Best.path = "user://banners_check_best.cfg"
	Rich.enable(true)
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	if part in ["", "rules"]:
		check_places()
		check_armies()
		check_rules_of_heroes()
		check_near()
		check_swells()
		check_fight_starts_there()
	if part in ["", "view"]:
		await check_mouse_drag()
		for phone: Variant in [null, PHONES[0]]:
			on(phone)
			await check_finger_drag()
		on(null)
	expect(ears.heard == 0, "%d script errors" % ears.heard)
	print("banners check %s" % ("ok" if failed == 0 else "FAILED (%d)" % failed))
	quit(1 if failed > 0 else 0)


func started(hero := "marshal", game_seed := 5) -> Banners:
	var run := Banners.new()
	run.start(hero, game_seed)
	run.copper = 99
	return run


func put(run: Banners, kind: String, at := Vector2.INF) -> int:
	run.shop[0] = {"kind": kind, "price": R.PRICE}
	return run.place(0, at)


# --- rules ---

func apart(run: Banners, much := 1.0) -> bool:
	return run.houses.keys().all(func(i: int) -> bool: return Banners.FIELD.grow(0.01).encloses(run.box(i)) and run.houses.keys().all(func(j: int) -> bool: return i == j or not solid(run.box(i), much).intersects(solid(run.box(j), much))))


func solid(r: Rect2, much: float) -> Rect2:
	return r.grow_individual(-r.size.x * (1.0 - much) / 2.0, -r.size.y * (1.0 - much) / 2.0, -r.size.x * (1.0 - much) / 2.0, -r.size.y * (1.0 - much) / 2.0)


func check_places() -> void:
	var run := started()
	var free := Vector2(10.3, 8.7)
	var one := put(run, "guard", free)
	expect(run.houses[one].at == free, "a group stands exactly where it is put")
	expect(run.copper == 96, "and costs what it costs")
	var two := put(run, "archer", free + Vector2(0.2, 0.1))
	expect(run.houses[two].at != free and run.houses[one].at == free and apart(run), "one put on top of it stands beside it, and the first stays")
	expect(run.houses[two].at.distance_to(free) < 4.0, "no further than it has to")
	run.shift(two, Vector2(40, 40))
	expect(apart(run) and run.box(two).end.is_equal_approx(Banners.FIELD.end), "nobody is put over the middle or off the land")
	for i in 20:
		put(run, "conscript")
	expect(run.houses.size() == Banners.GROUPS and apart(run, 0.45), "there is room for %d groups, and no more are to be had" % Banners.GROUPS)
	expect(run.houses.values().all(func(h: Dictionary) -> bool: return h.parts == Banners.PARTS and h.level == 1), "none of them is two in one")
	var dice := RandomNumberGenerator.new()
	for i in 200:
		run.shift(dice.randi_range(0, 8), Vector2(dice.randf_range(0, 25), dice.randf_range(0, 27)))
	expect(apart(run, 0.4), "wherever they are moved, they stay apart and on the field")
	var was: Vector2 = run.houses[two].at
	run.shop[0] = {"kind": "medic", "price": R.PRICE}
	var copper := run.copper
	var new := run.replace(0, two)
	expect(new >= 0 and run.houses[new].kind == "medic" and run.houses[new].at.distance_to(was) < 1.0 and run.copper == copper - 2, "with a full army one takes the place of another, which is sold")
	expect(not run.move(one, new) and run.houses.size() == Banners.GROUPS, "nothing merges")


func check_armies() -> void:
	for a: Dictionary in R.ZOMBIES.acts:
		if a.get("parked", false):
			continue
		for n in range(int(a.place) * 5 - 4, int(a.place) * 5 + 1):
			var of: Array = range(1, 4).map(func(p: int) -> String: return Banners.lands(p)[0].id)
			for i in Banners.armies(n, of).size():
				var t := Banners.spread(Banners.army(n, i, of), Banners.strength_of(n))
				var boxes: Array = t.houses.map(func(h: Dictionary) -> Rect2: return Rect2(Vector2(h.at[0], h.at[1]) - Banners.half_of(h.makes, h.n), Banners.half_of(h.makes, h.n) * 2.0))
				expect(boxes.all(func(r: Rect2) -> bool: return r.position.y > 2.0 and r.end.y < 25.0 and r.position.x > 1.0 and r.end.x < 20.0), "army %d of round %d stands on its own side" % [i, n])
				expect(range(boxes.size()).all(func(j: int) -> bool: return range(j).all(func(k: int) -> bool: return not boxes[j].grow(-0.05).intersects(boxes[k]))), "and no group of it on another (round %d, %d)" % [n, i])


func check_rules_of_heroes() -> void:
	for hero: String in R.COMMANDERS:
		var run := started(hero)
		for i in 4:
			for k in 3:
				run.place(k)
			run.settle(1, run.ahead())
		var c := Clash.new()
		c.open(run.town(), run.ahead(), 1)
		expect(c.sides[0].units.size() > 0 and run.round == 5, "%s can be played" % hero)
	var line := started("architect")
	for x in [6.0, 11.0]:
		put(line, "guard", Vector2(x, 10))
	expect(line.town().houses.all(func(h: Dictionary) -> bool: return h.lines == 0), "two are no line")
	put(line, "guard", Vector2(16, 10.5))
	expect(line.town().houses.all(func(h: Dictionary) -> bool: return h.lines == 1), "three behind each other are one")
	var c := Clash.new()
	c.open(line.town(), line.ahead(), 1)
	expect(c.sides[0].lines_at(0) == 1, "and the fight knows")
	var twins := started("duplicator")
	put(twins, "guard", Vector2(8, 10))
	var alone: float = hp_of(twins, 0)
	put(twins, "guard", Vector2(15, 10))
	expect(is_equal_approx(hp_of(twins, 0), R.even(alone * 1.25)), "two of a kind are stronger for the Duplicator")
	var thief := started("night_agent")
	thief.settle(1, thief.ahead())
	expect(thief.gifts.size() == 1, "the Night Agent steals one")


func hp_of(run: Banners, plot: int) -> float:
	var c := Clash.new()
	c.open(run.town(), run.ahead(), 1)
	return c.sides[0].units.filter(func(u: Dictionary) -> bool: return u.plot == plot)[0].max_hp


func check_near() -> void:
	var run := started("marshal")
	var near := put(run, "guard", Vector2(8, 10))
	var far := put(run, "guard", Vector2(8, 20))
	put(run, "tinkerer", Vector2(10.5, 10))
	expect(run.houses[near].grown > 0 and run.houses[far].grown == 0, "who trains does so for those near, not for those far away")
	expect(run.beside(near).size() == 1 and run.beside(far).is_empty(), "near is a short way")


func check_swells() -> void:
	Banners.swells = true
	var run := started()
	var one := put(run, "guard", Vector2(10, 10))
	run.shop[0] = {"kind": "guard", "price": R.PRICE}
	var small := run.box(one).get_area()
	expect(run.buy(0, one) and run.houses[one].parts == 2 * Banners.PARTS and run.houses.size() == 1 and run.box(one).get_area() > small, "the other way to play: a group of the same kind grows")
	var two := put(run, "guard", Vector2(10, 18))
	expect(run.move(two, one) and run.houses[one].parts == 3 * Banners.PARTS and run.houses.size() == 1, "two groups of a kind can be put together")
	expect(run.takers("guard").is_empty(), "up to a limit")
	Banners.swells = false


func check_fight_starts_there() -> void:
	var run := started()
	var wing := put(run, "guard", Vector2(15.25, 5.9))
	var back := put(run, "archer", Vector2(6.0, 20.0))
	var c := Clash.new()
	c.open(run.town(), run.ahead(), 3)
	for i: int in [wing, back]:
		var mine: Array = c.sides[0].units.filter(func(u: Dictionary) -> bool: return u.plot == i)
		var mid: Vector2 = mine.reduce(func(sum: Vector2, u: Dictionary) -> Vector2: return sum + u.pos, Vector2.ZERO) / mine.size()
		expect(mid.distance_to(run.houses[i].at) < 0.7, "a group starts the fight where it was put (%s, %s)" % [mid, run.houses[i].at])
	c.finish()
	expect(c.decided, "and the fight comes to an end")


# --- the screen ---

func banners() -> Node:
	var app: App = load("res://scenes/app.tscn").instantiate()
	root.add_child(app)
	await frames(3)
	app.play_rounds("banners", "marshal")
	await frames(3)
	var v: Node = app.screen
	v.run.copper = 50
	for i in 5:
		v.run.shop[i] = {"kind": ["guard", "archer", "conscript", "medic", "buggy"][i], "price": R.PRICE}
	await settle()
	return v


func mouse(at: Vector2, button := 0, shift := false) -> void:
	var e: InputEventMouse = InputEventMouseMotion.new()
	if button != 0:
		e = InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = button > 0
	e.position = root.get_final_transform() * at
	e.global_position = e.position
	if e is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		e.button_mask = MOUSE_BUTTON_MASK_LEFT
	e.shift_pressed = shift
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func pull(from: Vector2, to: Vector2) -> void:
	mouse(from)
	await frames(1)
	mouse(from, 1)
	await frames(1)
	for i in 4:
		mouse(from.lerp(to, (i + 1) / 4.0))
		await frames(1)
	mouse(to, -1)
	await frames(3)


func here(v: Node, tile: Vector2) -> Vector2:
	return v.hud_at_tile(tile)


func check_mouse_drag() -> void:
	var v: Node = await banners()
	await pull(v.hud.slot_rect(0).get_center(), here(v, Vector2(15, 8)))
	expect(v.run.houses.size() == 1 and v.run.houses[0].at.distance_to(Vector2(15, 8)) < 0.3, "a group is dragged out of the shop to where one wants it")
	expect(v._new.is_empty() and v.m.units.size() == Banners.PARTS * R.HOUSES.guard.units, "and stands there once")
	await settle()
	await pull(v._cloth(0).get_center(), v._cloth(0).get_center() + here(v, Vector2(6, 12)) - here(v, Vector2.ZERO) - (here(v, Vector2(15, 8)) - here(v, Vector2.ZERO)))
	expect(v.run.houses[0].at.distance_to(Vector2(6, 12)) < 0.4, "its banner takes it along (%s)" % v.run.houses[0].at)
	await settle()
	var somebody: Vector2 = v.m.units[0].pos
	await pull(here(v, somebody), here(v, somebody + Vector2(9, 5)))
	expect(v.run.houses[0].at.distance_to(Vector2(15, 17)) < 0.4, "and so does anybody of it (%s)" % v.run.houses[0].at)
	await settle()
	mouse(v.hud.slot_rect(2).get_center())
	await frames(1)
	mouse(v.hud.slot_rect(2).get_center(), 1, true)
	mouse(v.hud.slot_rect(2).get_center(), -1, true)
	await frames(2)
	expect(v.run.houses.size() == 2, "a Shift click finds a place for it")
	await settle()
	var copper: int = v.run.copper
	await pull(here(v, v.run.houses[1].at), v.hud.pad_rect().get_center())
	expect(v.run.houses.size() == 1 and v.run.copper == copper + 1, "a group is sold by dragging")
	await settle()
	await pull(v.hud.slot_rect(3).get_center(), v.hud.pad_rect().get_center())
	expect(v.run.frozen(3) and v.run.houses.size() == 1, "and one on offer is frozen")
	await through(v)


## The fight starts from where the group stands, and another round follows.
func through(v: Node) -> void:
	var at: Vector2 = v.run.houses[0].at
	v.act("r_ready")
	await frames(2)
	var mine: Array = v.m.units.filter(func(u: Dictionary) -> bool: return u.plot == 0)
	var mid: Vector2 = mine.reduce(func(sum: Vector2, u: Dictionary) -> Vector2: return sum + u.pos, Vector2.ZERO) / mine.size()
	expect(v.phase == "fight" and mid.distance_to(at) < 0.9, "the fight starts from where the group was dragged (%s, %s)" % [mid, at])
	expect(v._groups(true).size() == v.foe.houses.size(), "every group of theirs has a banner")
	v.opening = v.OPENED
	while not v.duel.over():
		v._advance()
	v._ending = v.LOOK
	await frames(3)
	expect(v.phase == "result", "the fight ends")
	v.act("r_next")
	await settle()
	expect(v.phase == "build" and v.run.houses[0].at == at and v.run.round == 2, "and in the next round all stand where they were")
	v.get_parent().queue_free()
	await frames(2)


func check_finger_drag() -> void:
	var v: Node = await banners()
	await drag(v.hud.slot_rect(1).get_center(), here(v, Vector2(12, 14)))
	expect(v.run.houses.size() == 1, "a finger drags a group out of the shop")
	await settle()
	var at: Vector2 = v.run.houses[0].at
	var goes := Vector2(16, 7)
	await drag(here(v, at), here(v, goes))
	expect(v.run.houses[0].at.distance_to(goes) < 0.5, "and moves it (%s)" % v.run.houses[0].at)
	await settle()
	v.run.copper = 99
	for i in 8:
		v.run.shop[0] = {"kind": ["spotter", "conscript", "archer", "medic"][i % 4], "price": R.PRICE}
		v.run.place(0)
	v.rebuild()
	await settle()
	var flags: Array = v.run.houses.keys().map(func(i: int) -> Rect2: return v._cloth(i))
	expect(flags.size() == 9 and range(9).all(func(i: int) -> bool: return range(i).all(func(j: int) -> bool: return not flags[i].intersects(flags[j]))), "no banner lies on another with all nine groups there")
	expect(flags.all(func(r: Rect2) -> bool: return not r.intersects(v.hud.title_rect())), "nor on the name of the land")
	expect(v.run.houses.keys().all(func(i: int) -> bool: return v.plot_under(flags[i].get_center()) == i), "and each takes its own group")
	for i: int in range(1, 9):
		v.run.houses.erase(i)
	v.run.shop[0] = {"kind": "guard", "price": R.PRICE}
	v.rebuild()
	await settle()
	var flag: Vector2 = v._cloth(0).get_center()
	await drag(flag, flag + here(v, Vector2(8, 16)) - here(v, goes))
	expect(v.run.houses[0].at.distance_to(Vector2(8, 16)) < 0.6, "by its banner as well (%s)" % v.run.houses[0].at)
	await settle()
	await drag(here(v, v.run.houses[0].at), here(v, goes))
	await settle()
	await tap(v.hud.slot_rect(0).get_center())
	await tap(here(v, Vector2(8, 16)))
	expect(v.run.houses.size() == 2, "a tap in the shop and one on the land buy as well")
	await settle()
	await through(v)
