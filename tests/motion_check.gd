extends SceneTree
## What moves on the HUD, and the fonts it is written in (docs/motion.md).
## godot --headless --path . -s tests/motion_check.gd [-- part=motion|fonts] [font=ID: that one alone] [phone=WxH: on a phone of so many points] [notch=L,T,R,B: points it hides]

const Ui := preload("res://view/ui.gd")
const Fonts := preload("res://view/fonts.gd")
const Motion := preload("res://view/motion.gd")
const Settings := preload("res://view/settings.gd")
const Rich := preload("res://view/rich.gd")
const App := preload("res://view/app.gd")
const Offer := preload("res://view/offer.gd")
const Towns := preload("res://view/towns.gd")
const Brief := preload("res://view/rounds_brief.gd")
const Bot := preload("res://sim/rounds_bot.gd")
const R := preload("res://sim/rounds_defs.gd")
const D := preload("res://sim/squad_defs.gd")
const Fit := preload("res://view/fit.gd")

var failed := 0
var only := "" # the one font to look at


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
		elif a.begins_with("font="):
			only = a.get_slice("=", 1)
		elif a.begins_with("phone="):
			Fit.points = Vector2(float(a.trim_prefix("phone=").get_slice("x", 0)), float(a.get_slice("x", 1)))
		elif a.begins_with("notch="):
			Fit.given = Array(a.trim_prefix("notch=").split(",")).map(func(s: String) -> float: return s.to_float())
	Settings.path = "user://motion_check.cfg"
	DirAccess.remove_absolute(Settings.path)
	Offer.path = "user://motion_check_offer.cfg"
	Towns.path = "user://motion_check_towns.json"
	Brief.path = "user://motion_check_last.cfg"
	Rich.enable(true)
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP # a headless window is square
	if part in ["", "motion"]:
		check_springs()
		check_reduced()
		await check_still()
		await check_swap()
	if part in ["", "fonts"]:
		check_letters()
		await check_room()
	expect(ears.heard == 0, "%d script errors" % ears.heard)
	print("motion check %s" % ("ok" if failed == 0 else "FAILED (%d)" % failed))
	quit(1 if failed > 0 else 0)


# --- springs ---

## Where a spring is after every 1/6 s of a push and a change of mind, at so many frames a second.
func _course(fps: int, feel: Array) -> Array:
	var key := "course %d" % fps
	Motion.put(key, 0.0, 1.0)
	var out: Array = []
	for i in fps:
		if i == fps / 2:
			Motion.to(key, 0.0, feel)
			Motion.kick(key, 9.0)
		var goal := 1.0 if i < fps / 2 else 0.0
		if i % (fps / 6) == 0:
			out.append(Motion.to(key, goal, feel))
		else:
			Motion.to(key, goal, feel)
		Motion.advance(1.0 / fps)
	return out


func check_springs() -> void:
	for feel: Array in [Motion.SPRING, Motion.GLIDE, Motion.PRESS, Motion.SOFT, Motion.SNAP]:
		var slow := _course(30, feel)
		var fast := _course(144, feel)
		expect(range(slow.size()).all(func(i: int) -> bool: return absf(slow[i] - fast[i]) < 0.001), "a spring goes the same way at 30 and at 144 frames a second (%s: %s, %s)" % [feel, slow, fast])
		Motion.put("rest", 0.0, 1.0)
		var most := 0.0
		for i in 60:
			Motion.advance(1.0 / 60.0)
			most = maxf(most, Motion.to("rest", 1.0, feel))
		expect(Motion.to("rest", 1.0, feel) == 1.0 and Motion.speed("rest") == 0.0, "and is at rest within a second (%s)" % [feel])
		expect(most < 1.4 and (most > 1.0) == (feel[1] < 1.0), "past its target only if it is a springy one (%s: %.2f)" % [feel, most])
	expect(Motion.to("new", 5.0) == 5.0, "a new one begins at its target")
	expect(Motion.since("state", 1) == INF and Motion.since("state", 2) == 0.0, "and what was not seen before has not just changed")


func check_reduced() -> void:
	Settings._values.motion = "reduced"
	Motion.put("calm", 0.0, 1.0)
	Motion.kick("calm", 50.0)
	var most := 0.0
	for i in 60:
		Motion.advance(1.0 / 60.0)
		most = maxf(most, Motion.to("calm", 1.0))
	expect(most <= 1.0 and Motion.amount() == 0.0 and Motion.pop(0.01) == 1.0 and Motion.hop(0.1) == 0.0 and Motion.fade(0.01) < 0.2, "with less motion nothing swings or hops: it fades")
	Settings._values.clear()


# --- the screens ---

func frames(n := 2) -> void:
	for i in n:
		await process_frame


## Until all is where it comes to rest, and the screen before is gone.
func settle() -> void:
	await process_frame
	for n: Node in root.find_children("*", "CanvasLayer", true, false).filter(func(x: Node) -> bool: return x is App.Swap):
		n.free()
	for i in 12:
		Motion.advance(0.05)
		root.propagate_call("queue_redraw")
		await process_frame


func point(at: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = root.get_final_transform() * at
	root.push_input(e)


func click(at: Vector2) -> void:
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = root.get_final_transform() * at
		root.push_input(e)


func where(screen: Node, action: String) -> Rect2:
	for h: Array in screen._hits:
		if h[1] == action:
			return h[0]
	expect(false, "there is a button for " + action)
	return Rect2()


func new_app() -> App:
	var app: App = load("res://scenes/app.tscn").instantiate()
	root.add_child(app)
	await frames(3)
	return app


## A run some rounds in, with a town.
func in_a_run(app: App, who := "marshal", rounds := 5) -> Node:
	app.play_rounds(who, "freeplay")
	await frames(3)
	var v: Node = app.screen
	var bot := Bot.new(7)
	for i in rounds:
		bot.build(v.run)
		v.run.settle(1 if i % 3 != 1 else -1, {})
	v.restart()
	await settle()
	return v


func _places(screen: Node) -> Dictionary:
	var out := {}
	for h: Array in screen._hits:
		out[h[1]] = h[0]
	return out


## Hit areas are the same with the pointer on them, in every frame of what that sets off, and as a screen comes.
func check_still() -> void:
	var app := await new_app()
	var title: Node = app.screen
	var first := _places(title)
	await settle()
	expect(_places(title) == first, "the buttons of the title can be pressed where they come to rest, from the first frame")
	for action: String in ["start", "quit"]:
		point(where(title, action).get_center())
		for i in 12:
			await process_frame
			expect(_places(title) == first, "and do not move under the pointer")
	var v: Node = await in_a_run(app)
	point(Vector2(-99, -99))
	await frames(2)
	var before := _places(v)
	expect(before.has("slot:0") or before.has("slot:1"), "there is something to buy")
	for i in v.run.shop.size():
		if not before.has("slot:%d" % i):
			continue
		point(before["slot:%d" % i].get_center())
		for k in 6:
			await process_frame
			var now := _places(v)
			expect(before.keys().filter(func(a: String) -> bool: return a.begins_with("slot") or a.begins_with("r_")).all(func(a: String) -> bool: return now.get(a) == before[a]), "nor does the shop")
	# Units hop under the pointer, but who is clicked goes by where they stand.
	var plot: int = v.run.houses.keys()[0]
	var u: Dictionary = v.m.units.filter(func(x: Dictionary) -> bool: return x.plot == plot)[0]
	var stood: Vector2 = v._unit_drawn(u)
	v._hops[plot] = [Motion.now - 0.1, 5.0]
	expect(v._hopping(u) > 0.0 and v._unit_drawn(u) == stood, "a hop is only drawn")
	v._leave_picture(Image.create_empty(64, 36, false, Image.FORMAT_RGBA8))
	var pic: TextureRect = root.find_children("*", "TextureRect", true, false)[0]
	expect(pic.get_global_rect() == v.screen, "the picture a fight leaves behind lies where the screen was (%s)" % pic.get_global_rect())
	await settle()
	var camera: Transform2D = v.transform
	v.menu = true
	await settle()
	expect(v.transform == camera and root.canvas_transform.origin.x < 0.0, "the land stands aside for the menu, and the camera stays")
	v.menu = false
	await settle()
	expect(root.canvas_transform.origin.is_zero_approx(), "and comes back")
	app.queue_free()
	await frames(2)


## Clicks count from the first frame of a screen, while the one before it is still on its way out.
func check_swap() -> void:
	var app := await new_app()
	click(where(app.screen, "freeplay").get_center())
	await frames(1)
	expect(app.current == "rounds_brief" and is_instance_valid(app._going), "another screen is up at once, with the old one still going")
	await frames(1)
	click(where(app.screen, "pick:mole").get_center())
	expect(app.screen.picked == "mole" and is_instance_valid(app._going), "and takes clicks meanwhile")
	click(where(app.screen, "back").get_center())
	await frames(2)
	expect(app.current == "title" and app.get_children().filter(func(n: Node) -> bool: return n is App.Swap and not n.is_queued_for_deletion()).size() == 1, "back again before it was gone, there is one old screen, not two")
	click(where(app.screen, "freeplay").get_center())
	await frames(2)
	click(where(app.screen, "start").get_center())
	await frames(3)
	expect(app.current == "rounds", "and so on into a run")
	var v: Node = app.screen
	var purse: int = v.run.copper
	click(where(v, "r_reroll").get_center())
	expect(v.run.copper < purse or v.run.reroll_cost() == 0, "where a reroll counts while the shop slides in")
	for i in 90:
		if not is_instance_valid(app._going):
			break
		OS.delay_msec(10)
		await process_frame
	expect(not is_instance_valid(app._going), "the old screen is freed")
	app.queue_free()
	await frames(2)


# --- fonts ---

func check_letters() -> void:
	var words: Array = D.UNITS.values().map(func(u: Dictionary) -> String: return u.name)
	words.append_array(R.COMMANDERS.values().map(func(c: Dictionary) -> String: return c.name + c.rule))
	words.append("0123456789 +-×/%.,:;!?'() Lv. 2 x4 Ready... FIGHT!")
	var labels: Array = Settings.ALL.font.pick.map(func(p: Array) -> String: return p[0])
	expect(labels == ["pixel"] + Fonts.FACES.keys(), "every face can be picked, and the bitmap font")
	Settings._values.font = "baloo"
	for w: Array in [["225/225", Ui.BODY, true], ["225/225", Ui.TINY, true], ["+70%", Ui.BODY, true], ["Lv. 2", Ui.BODY, true], ["Lv. 2", Ui.TINY, false], ["Settings", Ui.HEAD, true], ["Settings", Ui.BODY, false], ["3 free rerolls", Ui.BODY, false]]:
		expect(Ui._face(w[0], w[1]).is_empty() == w[2], "%s at %s is in the %s font" % [w[0], w[1], "bitmap" if w[2] else "picked"])
	for f: String in Fonts.FACES:
		Settings._values.font = f
		var lost := {}
		for w: String in words:
			for ch in w:
				if not Fonts.label().has_char(ch.unicode_at(0)) or not Fonts.prose().has_char(ch.unicode_at(0)):
					lost[ch] = true
		expect(lost.is_empty(), "%s has every letter, missing: %s" % [f, lost.keys()])
		expect(FileAccess.file_exists(Fonts.DIR + Fonts.FACES[f].file + ".OFL.txt"), "%s comes with its licence" % f)
		expect(is_equal_approx(Ui.text_w("Ab" + Ui.COPPER + "c"), Ui.text_w("Ab") + Ui.text_w(Ui.COPPER) + Ui.text_w("c")), "icons stand between letters in %s" % f)
	Settings._values.clear()


## All that is written on what is up: nothing over anything else, and nothing over the edge.
func _reads(what: String, screen: Rect2) -> void:
	await process_frame
	Ui.seen_text = []
	root.propagate_call("queue_redraw")
	await process_frame
	var seen: Array = Ui.seen_text
	Ui.seen_text = null
	var all := {}
	for s: Array in seen:
		# The labels on the land are in its own measure.
		if String(s[0]).strip_edges() != "" and not "duel" in s[2]:
			all["%s %s" % [s[0], (s[1] as Rect2).position.round()]] = s
	var list := all.values()
	expect(list.size() > 2, "%s says something" % what)
	for i in list.size():
		var r: Rect2 = list[i][1]
		if not screen.grow(1.0).encloses(r):
			expect(false, "%s: \"%s\" goes over the edge (%s)" % [what, list[i][0], r])
		for k in i:
			# The same words twice are a rim, or the same thing a frame later.
			if list[k][0] != list[i][0] and (list[k][1] as Rect2).grow(-1.0).intersects(r.grow(-1.0)):
				expect(false, "%s: \"%s\" lies over \"%s\"" % [what, list[i][0], list[k][0]])


func check_room() -> void:
	seed(5)
	for f: Array in Settings.ALL.font.pick:
		if only != "" and f[0] != only:
			continue
		Settings._values.font = f[0]
		var app := await new_app()
		await settle()
		var page: Node = app.screen
		var screen: Rect2 = page.screen
		await _reads("title in %s" % f[1], screen)
		page.settings.open = true
		for tab: String in page.settings.tabs():
			page.settings.tab = tab
			await settle()
			await _reads("%s settings in %s" % [tab, f[1]], screen)
		for mode: String in ["start", "freeplay"]:
			app.show_mode(mode)
			for id: String in app.screen.ids if mode == "freeplay" else app.screen.ids.slice(0, 1):
				app.screen.picked = id
				await settle()
				await _reads("%s with %s in %s" % [mode, id, f[1]], screen)
			if mode == "start": # everybody comes up there at some time
				var all: Array = R.COMMANDERS.keys()
				for i in range(0, all.size(), 3):
					app.screen.ids = range(3).map(func(k: int) -> String: return all[(i + k) % all.size()])
					app.screen.picked = app.screen.ids[1]
					await settle()
					await _reads("start with %s in %s" % [app.screen.ids, f[1]], screen)
					for lines: Array in app.screen._texts()[0] + app.screen._texts()[1]:
						expect(lines.size() <= (2 if Ui.low else 1) and lines.all(func(l: String) -> bool: return Ui.prose_w(l, int(app.screen._of("told"))) <= app.screen._wide() - 2.0 * app.screen._of("pad")), "a card of Start has its words in one line in %s: %s" % [f[1], lines])
		for who: String in ["marshal", "mole", "copyvine"]:
			var v: Node = await in_a_run(app, who)
			for kind: String in v.run.who.pool:
				var said := Ui.lines_of(v.says(kind), v.hud.aside() - 26.0, v.card.SAID)
				expect(said.size() <= 5, "there is room for what %s does in %s" % [kind, f[1]])
			await _reads("building with %s in %s" % [who, f[1]], screen)
			for kind: String in v.run.who.pool:
				v.run.shop[0] = {"kind": kind, "price": R.PRICE}
				v.samples.clear()
				point(v.hud.slot_rect(0, v.run.shop.size() + v.run.gifts.size()).get_center())
				for i in 8:
					await process_frame
					Motion.advance(0.05)
				await _reads("%s on offer in %s" % [kind, f[1]], screen)
			point(Vector2(-99, -99))
			var pool: Array = v.run.who.pool.keys()
			for i in range(0, pool.size() - 3, 2):
				v.run.gifts.clear()
				for k in 4:
					v.run.gifts.append({"kind": pool[i + k], "price": R.PRICE, "pair": i + k / 2})
				await settle()
				await _reads("%s and %s to pick from in %s" % [pool[i], pool[i + 1], f[1]], screen)
			v.run.gifts.clear()
			v.menu = true
			await settle()
			await _reads("the pause menu in %s" % f[1], screen)
			v.menu = false
			v._go()
			v.opening = 9.0
			v._glide()
			v.paused = true
			await settle()
			await _reads("the fight in %s" % f[1], screen)
			for outcome in [1, 0, -1]:
				v.outcome = outcome
				v.phase = "result"
				await settle()
				await _reads("the result in %s" % f[1], screen)
			v.phase = "end"
			await settle()
			await _reads("the end in %s" % f[1], screen)
		app.queue_free()
		await frames(2)
	Settings._values.clear()
