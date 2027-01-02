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
		check_bodies()
		check_walk()
		check_effects()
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

## Whether nobody stands in anybody, and all are on our side.
func loose(run: Banners) -> bool:
	var all: Array = run.houses.keys().reduce(func(out: Array, i: int) -> Array: return out + run.bodies[i], [])
	return all.all(func(a: Dictionary) -> bool: return Banners.FIELD.grow(0.01).has_point(a.spot)) \
		and range(all.size()).all(func(i: int) -> bool: return range(i).all(func(j: int) -> bool: return all[i].air != all[j].air or all[i].spot.distance_to(all[j].spot) > (all[i].r + all[j].r) * 0.93))


func spots(run: Banners) -> Array:
	var out: Array = []
	for i in Banners.GROUPS:
		out += run.bodies.get(i, []).map(func(b: Dictionary) -> Vector2: return b.spot)
	return out


func moved_by(run: Banners, i: int, was: Array) -> float:
	return range(was.size()).reduce(func(sum: float, k: int) -> float: return sum + run.bodies[i][k].spot.distance_to(was[k]), 0.0) / was.size()


func check_places() -> void:
	var run := started()
	var at := Vector2(10.3, 8.7)
	var one := put(run, "guard", at)
	expect(run.houses[one].at == at and run.copper == 96, "a group stands exactly where it is put, and costs what it costs")
	var two := put(run, "archer", at)
	expect(run.houses[two].at == at and run.houses[one].at == at, "another may be put right on top of it: no group keeps another out")
	expect(loose(run), "and their units push each other aside until nobody stands in anybody")
	run.shift(two, Vector2(40, 40))
	expect(run.box(two).end.is_equal_approx(Banners.FIELD.end) and loose(run), "only the edge of our side holds")
	expect(range(6).all(func(k: int) -> bool: return run.bodies[one][k].spot.distance_to(at + R.in_rank(k, 6, D.stats("guard").r)) < 0.02), "who is rid of the others stands in his ranks again")
	for i in 20:
		put(run, "conscript")
	expect(run.houses.size() == Banners.GROUPS and loose(run), "there is room for %d groups, and no more are to be had" % Banners.GROUPS)
	for i: int in run.houses:
		run.shift(i, Vector2(12, 13))
	expect(run.bodies.values().reduce(func(n: int, l: Array) -> int: return n + l.size(), 0) > 90 and loose(run), "all nine on one spot make a crowd in which everybody has his place")
	var copper := run.copper
	run.shop[0] = {"kind": "medic", "price": R.PRICE}
	var new := run.replace(0, two)
	expect(new >= 0 and run.houses[new].kind == "medic" and run.houses[new].at == Vector2(12, 13) and run.copper == copper - 2, "with a full army one takes the place of another, which is sold")
	expect(not run.move(one, new) and run.houses.size() == Banners.GROUPS, "nothing merges")


func check_bodies() -> void:
	var run := started("marshal")
	var big := put(run, "howitzer", Vector2(10, 12))
	var small := put(run, "conscript", Vector2(10, 20))
	var ranks: Array = run.bodies[big].map(func(b: Dictionary) -> Vector2: return b.spot)
	var few: Array = run.bodies[small].map(func(b: Dictionary) -> Vector2: return b.spot - Vector2(0, 8))
	run.shift(small, Vector2(10, 12))
	expect(loose(run) and moved_by(run, big, ranks) < moved_by(run, small, few) * 0.7, "big ones push small ones, not the other way (%.2f, %.2f)" % [moved_by(run, big, ranks), moved_by(run, small, few)])
	var again := started("marshal")
	put(again, "howitzer", Vector2(6, 6))
	put(again, "conscript", Vector2(10, 12))
	again.shift(0, Vector2(10, 12))
	expect(spots(run) == spots(again), "the same groups stand alike, however they came there")
	var sky := started("marshal")
	var air := put(sky, "chopper", Vector2(10, 12))
	var was: Array = sky.bodies[air].map(func(b: Dictionary) -> Vector2: return b.spot)
	put(sky, "guard", Vector2(10, 12))
	expect(moved_by(sky, air, was) == 0.0, "flyers and those on the ground are not in each other's way")


func check_walk() -> void:
	var run := started("marshal")
	run.live = true
	var one := put(run, "guard", Vector2(15, 12))
	expect(run.calm and run.bodies[one].all(func(b: Dictionary) -> bool: return b.pos == b.spot), "who is bought stands at once where he is dropped")
	var wall := put(run, "conscript", Vector2(9, 12))
	var stood: Array = run.bodies[wall].map(func(b: Dictionary) -> Vector2: return b.pos)
	run.shift(one, Vector2(5.5, 12))
	var shoved := 0.0
	var fast := 0.0
	var ticks := 0
	while not run.calm and ticks < 900:
		fast = maxf(fast, fastest(run))
		ticks += 1
		for k in stood.size():
			shoved = maxf(shoved, run.bodies[wall][k].pos.distance_to(stood[k]))
	expect(shoved > 0.1 and shoved < 2.0, "who walks through others shoves them aside (%.2f)" % shoved)
	expect(run.calm and range(stood.size()).all(func(k: int) -> bool: return run.bodies[wall][k].pos == stood[k]), "and they step back to their places")
	expect(ticks >= floori(9.5 / D.stats("guard").speed * D.TICK_HZ) - 1, "a walk takes as long as the way is at their speed (%d ticks)" % ticks)
	run.shift(one, Vector2(16, 20))
	for n in 8:
		run.walk()
	var here: Vector2 = run.bodies[one][0].pos
	run.shift(one, Vector2(16, 6))
	expect(run.bodies[one][0].pos == here, "one on his way is sent elsewhere from where he is")
	run.walk()
	var t := run.town()
	var c := Clash.new()
	c.open(t, run.ahead(), 1)
	expect(c.sides[0].units.filter(func(u: Dictionary) -> bool: return u.plot == one)[0].pos.distance_to(run.bodies[one][0].pos) < 0.02, "Ready while he walks: the fight has him where he is")
	var was: Array = run.bodies[one].map(func(b: Dictionary) -> Vector2: return b.pos)
	for i in 7:
		put(run, ["howitzer", "conscript", "chopper", "archer", "guard", "walker", "conscript"][i], Vector2(12, 13))
	expect(range(was.size()).all(func(k: int) -> bool: return run.bodies[one][k].pos == was[k]), "buying moves nobody in a jump")
	for i: int in run.houses:
		run.shift(i, Vector2(12, 13))
	ticks = 0
	while not run.calm and ticks < 900:
		fast = maxf(fast, fastest(run))
		ticks += 1
	expect(run.calm, "nine groups on one spot come to rest (%d ticks)" % ticks)
	expect(fast <= 1.001, "nobody is ever faster than his own speed, shoved or not (%.3f of it)" % fast)
	var post := started("marshal")
	post.live = true
	var tower := put(post, "guard_tower", Vector2(8, 8))
	post.shift(tower, Vector2(14, 15))
	expect(post.calm and post.bodies[tower][0].pos.distance_to(Vector2(14, 15)) < 1.5, "what cannot walk is there at once")
	var two: Array = post.bodies[tower].map(func(b: Dictionary) -> Vector2: return b.pos)
	put(post, "conscript", Vector2(14, 15))
	expect(range(two.size()).all(func(k: int) -> bool: return post.bodies[tower][k].spot.distance_to(two[k]) < 0.02), "and nobody pushes it away")


## A tick, and the share of his speed that the fastest made in it.
func fastest(run: Banners) -> float:
	var was := {}
	for i: int in run.bodies:
		was[i] = run.bodies[i].map(func(b: Dictionary) -> Vector2: return b.pos)
	run.walk()
	var most := 0.0
	for i: int in run.bodies:
		for k in was[i].size():
			var b: Dictionary = run.bodies[i][k]
			if b.pos != was[i][k]:
				most = maxf(most, b.pos.distance_to(was[i][k]) / maxf(0.001, b.speed * Banners.DT))
	return most


func check_effects() -> void:
	var run := started("marshal")
	var ranked := put(run, "guard", Vector2(8, 8))
	run.gain(ranked, 15, 15)
	var far := put(run, "archer", Vector2(8, 20))
	var it := {"kind": "conscript", "makes": "conscript"}
	expect(run.effects(it, Vector2(11, 8)) == [{"from": ranked, "to": -1, "sort": "rank", "by": 15}], "a Conscript near one with a rank is told his gain")
	expect(run.effects(it, Vector2(16, 14)).is_empty() and run.effects({"kind": "medic", "makes": "medic"}, Vector2(11, 8)).is_empty(), "nothing where nothing would happen")
	it = {"kind": "tinkerer", "makes": "tinkerer"}
	expect(run.effects(it, Vector2(11, 8)) == [{"from": -1, "to": ranked, "sort": "rank", "by": 30}] and run.houses.size() == 2, "a Tinkerer trains who is near, and asking changes nothing")
	var tink := put(run, "tinkerer", Vector2(14, 20))
	expect(run.effects(run.houses[tink], Vector2(11, 8), tink).is_empty(), "but only as he is placed, not as he is moved")
	var serge := put(run, "sergeant", Vector2(15, 13))
	expect(run.effects(run.houses[serge], Vector2(8, 16.5), serge) == [{"from": serge, "to": far, "sort": "rank", "by": 15}], "a Sergeant who is moved near somebody drills him")
	var line := started("architect")
	for x in [6.0, 11.0]:
		put(line, "thornblade", Vector2(x, 10))
	var got := line.effects({"kind": "thornblade", "makes": "thornblade"}, Vector2(16, 10))
	expect(got.size() == 3 and got.all(func(e: Dictionary) -> bool: return e.sort == "line" and e.by == 60), "a third in line tells all three of them")


## Ticks until nobody walks.
func rested(run: Banners) -> int:
	for n in 400:
		if run.calm:
			return n
		run.walk()
	return 400


func check_armies() -> void:
	var of: Array = range(1, 4).map(func(p: int) -> String: return Banners.lands(p)[0].id)
	var shapes := {}
	var met := 0
	for n in range(1, 16):
		for i in Banners.armies(n, of).size():
			var name := "army %d of round %d" % [i, n]
			var count := func(t: Dictionary) -> Dictionary: return t.houses.reduce(func(sum: Dictionary, h: Dictionary) -> Dictionary: return sum.merged({[h.makes, h.level]: sum.get([h.makes, h.level], 0) + h.n}, true), {})
			expect(count.call(Banners.host(n, i, of)) == count.call(Banners.army(n, i, of)), "%s is who it is with a grid" % name)
			met += 1
			for strength: float in [Banners.strength_of(n), 1.4]:
				var t := Banners.host(n, i, of, strength)
				expect(t.houses.size() <= Banners.GROUPS and t.houses.all(func(h: Dictionary) -> bool: return h.spots.size() == h.n), "%s has a place for everybody" % name)
				var all: Array = []
				for h: Dictionary in t.houses:
					var s: Dictionary = D.stats(h.makes)
					all += h.spots.map(func(at: Array) -> Array: return [Vector2(at[0], at[1]), s.r, s.get("air", false)])
				expect(all.all(func(b: Array) -> bool: return Banners.THEIRS.grow(0.02).encloses(Rect2(b[0], Vector2.ZERO).grow(b[1]))), "%s stands on its own side" % name)
				var worst := 9.0
				for a in all.size():
					for b in a:
						if all[a][2] == all[b][2]:
							worst = minf(worst, all[a][0].distance_to(all[b][0]) / (all[a][1] + all[b][1]))
				expect(worst > 0.97, "nobody of %s stands in another (%.2f)" % [name, worst])
			shapes[Banners.host(n, i, of).houses.map(func(h: Dictionary) -> Array: return h.at)] = true
	expect(shapes.size() == met, "no two armies stand alike")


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
	var of: Array = R.spoils(thief.beaten)
	var got: String = thief.gifts[0].kind
	expect(thief.gifts.size() == 1 and got in of and thief.gifts[0].price == 0 and of.all(func(k: String) -> bool: return R.tier_of(thief.who, k) <= R.tier_of(thief.who, got)), "the Night Agent steals one group of the strongest he has beaten (%s of %s)" % [got, of])
	var at := thief.place(thief.shop.size(), Vector2(10, 12))
	expect(at >= 0 and thief.bodies[at].size() == Banners.PARTS * R.HOUSES[got].units and thief.copper >= 0, "as large as a bought one, and for nothing")
	var fight := Clash.new()
	fight.open(thief.town(), thief.ahead(), 1)
	expect(fight.sides[0].units.size() == thief.bodies[at].size(), "and it fights for him")
	thief.settle(-1, thief.ahead())
	expect(thief.gifts.is_empty(), "nothing after a loss")
	thief.wins = 4
	thief.settle(1, thief.ahead())
	expect(thief.gifts.size() == 1 and not R.HOUSES[thief.gifts[0].kind].get("boss", false) and not R.is_zombie(thief.gifts[0].kind), "no boss (%s)" % thief.gifts[0].kind)
	thief.copper = 99
	for i in 9:
		put(thief, "guard")
	var gift: int = thief.shop.size()
	expect(thief.bar_buy(gift) == "full" and thief.may_replace(gift, 0) and thief.replace(gift, 0) >= 0 and R.HOUSES[thief.houses[0].kind].has("stolen") and thief.houses.size() == 9, "with nine groups it takes the place of one")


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
		expect(range(mine.size()).all(func(k: int) -> bool: return mine[k].pos.distance_to(run.bodies[i][k].spot) < 0.02), "each unit starts where it stood")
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
	v.run.rest()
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


## Where a fingertip has to be for the group to go to a tile: it goes over it.
func under(v: Node, tile: Vector2) -> Vector2:
	return here(v, tile) + Vector2(0, v.RAISED * Ui.point)


## They walk to where they were sent.
func arrive(v: Node) -> void:
	for n in 900:
		if v.run.calm:
			break
		v._advance()
	await settle()


func check_mouse_drag() -> void:
	var v: Node = await banners()
	await pull(v.hud.slot_rect(0).get_center(), here(v, Vector2(15, 8)))
	expect(v.run.houses.size() == 1 and v.run.houses[0].at.distance_to(Vector2(15, 8)) < 0.3, "a group is dragged out of the shop to where one wants it")
	expect(v.m.units.size() == Banners.PARTS * R.HOUSES.guard.units, "and stands there once")
	await arrive(v)
	await pull(v._cloth(0).get_center(), v._cloth(0).get_center() + here(v, Vector2(6, 12)) - here(v, Vector2.ZERO) - (v._cloth(0).get_center() - here(v, Vector2.ZERO)))
	expect(v.run.houses[0].at.distance_to(Vector2(6, 12)) < 0.4, "its banner takes it along (%s)" % v.run.houses[0].at)
	await arrive(v)
	await pull(here(v, v.m.units[0].pos), here(v, Vector2(15, 17)))
	expect(v.run.houses[0].at.distance_to(Vector2(15, 17)) < 0.4, "and so does anybody of it (%s)" % v.run.houses[0].at)
	await arrive(v)
	var from: Vector2 = here(v, v.m.units[0].pos)
	var stood: Vector2 = v.m.units[0].pos
	mouse(from)
	mouse(from, 1)
	for k in 4:
		mouse(from.lerp(here(v, Vector2(7, 8)), (k + 1) / 4.0))
		await frames(1)
	await frames(2)
	expect(v.arrow.up() and v.arrow.tone == "free" and v.arrow._to.distance_to(here(v, Vector2(7, 8))) < 3.0 and v.arrow._from.distance_to(v._plot(0) * v.zoom + v.pan) < 3.0, "who is dragged on the land has the arrow of the shop, from him to where he goes")
	expect(v.m.units[0].pos == stood and v.run.calm, "and stays where he is meanwhile")
	mouse(here(v, Vector2(7, 8)), -1)
	await frames(2)
	expect(not v.run.calm and v.m.units.all(func(u: Dictionary) -> bool: return u.walking), "let go, they walk there on their own feet")
	await arrive(v)
	expect(v.m.units.all(func(u: Dictionary) -> bool: return not u.walking) and v.m.units[0].pos.distance_to(Vector2(7, 8)) < 2.0, "and stand there")
	mouse(v.hud.slot_rect(2).get_center())
	await frames(1)
	mouse(v.hud.slot_rect(2).get_center(), 1, true)
	mouse(v.hud.slot_rect(2).get_center(), -1, true)
	await frames(2)
	expect(v.run.houses.size() == 2, "a Shift click finds a place for it")
	await arrive(v)
	var copper: int = v.run.copper
	await pull(here(v, v.run.houses[1].at), v.hud.pad_rect().get_center())
	expect(v.run.houses.size() == 1 and v.run.copper == copper + 1, "a group is sold by dragging")
	await arrive(v)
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
	await arrive(v)
	expect(v.phase == "build" and v.run.houses[0].at == at and v.run.round == 2, "and in the next round all stand where they were")
	v.get_parent().queue_free()
	await frames(2)


func check_finger_drag() -> void:
	var v: Node = await banners()
	await drag(v.hud.slot_rect(1).get_center(), under(v, Vector2(12, 14)))
	expect(v.run.houses.size() == 1, "a finger drags a group out of the shop")
	await arrive(v)
	var at: Vector2 = v.run.houses[0].at
	var goes := Vector2(16, 7)
	await drag(here(v, v.m.units[0].pos), under(v, goes))
	expect(v.run.houses[0].at.distance_to(goes) < 0.5, "and moves it (%s)" % v.run.houses[0].at)
	await arrive(v)
	v.run.copper = 99
	for i in 8:
		v.run.shop[0] = {"kind": ["spotter", "conscript", "archer", "medic"][i % 4], "price": R.PRICE}
		v.run.place(0)
	v.rebuild()
	await arrive(v)
	var flags: Array = v.run.houses.keys().map(func(i: int) -> Rect2: return v._cloth(i))
	expect(flags.size() == 9 and range(9).all(func(i: int) -> bool: return range(i).all(func(j: int) -> bool: return not flags[i].intersects(flags[j]))), "no banner lies on another with all nine groups there")
	expect(flags.all(func(r: Rect2) -> bool: return not r.intersects(v.hud.title_rect())), "nor on the name of the land")
	expect(v.run.houses.keys().all(func(i: int) -> bool: return v.plot_under(flags[i].get_center()) == i), "and each takes its own group")
	for i: int in range(1, 9):
		v.run.houses.erase(i)
	v.run.shop[0] = {"kind": "guard", "price": R.PRICE}
	v.rebuild()
	await arrive(v)
	var flag: Vector2 = v._cloth(0).get_center()
	await drag(flag, under(v, Vector2(8, 16)))
	expect(v.run.houses[0].at.distance_to(Vector2(8, 16)) < 0.6, "by its banner as well (%s)" % v.run.houses[0].at)
	await arrive(v)
	await drag(here(v, v.m.units[0].pos), under(v, goes))
	await arrive(v)
	await tap(v.hud.slot_rect(0).get_center())
	await tap(here(v, Vector2(8, 16)))
	expect(v.run.houses.size() == 2, "a tap in the shop and one on the land buy as well")
	await arrive(v)
	await through(v)
