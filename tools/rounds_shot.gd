extends SceneTree
## Renders a run of rounds and saves a PNG.
## godot --path . -s tools/rounds_shot.gd -- out.png [start|build|merged|fight|result|end] [commander] [round] [seed=N] [t=SECONDS into the fight] [open=SECONDS since Ready was pressed] [pick=ours|theirs|all|foes|KIND: a unit clicked, one of theirs of that kind, or all of ours or of theirs] [square=Attack|Defense|...: open in its box] [houses=PLOT:KIND:LEVEL:PARTS:PERCENT GAINED,...: these in place of the player's] [shop=KIND,...: on offer] [freeze=SLOT] [key=N: the slot that key selects] [paused=1: with the sign for it] [admin=1: with the admin panel] [menu=1: with the pause menu] [fight=scripts: played by them] [drag=SLOT of the shop, or drag=plotN, to the mouse] [mouse=X,Y] [win=WxH] [hide=1] [SETTING=VALUE, as bar_size=5] [zoom=Z, or zoom=out as far as it goes] [at=X,Y: the tile in the middle, as far as the view may go]
## [phone=WxH: a phone of so many points, with win= its pixels] [notch=L,T,R,B: points it hides] [touch=1: a finger, not a mouse] [take=SLOT, or take=plotN: selected] [reduced=1]
## [gifts=KIND,...: free units on offer] [levels=KIND,...: units offered for a new level] [copper=N] [scroll=N: the shop, by so many slots] `pack=ID` is the pack that is played.
## `mode=banners` is a run without a grid (docs/banners.md), `swells=1` with groups that grow.
## `start` is the page where a hero is picked, `mode=ID` the mode of the run: `zombies` or `versus`. In a run against zombies `round` is the stage, and
## `army=N` which of its armies waits; `act=SECONDS` since its act began, with its name over the land; `lands=ID,ID,ID` the lands of its acts, with their own enemies, drawn or not.
## The scripted player builds up to `round`; the fights before it are not played.

const View := preload("res://view/rounds_view.gd")
const BannersView := preload("res://view/banners_view.gd")
const Brief := preload("res://view/rounds_brief.gd")
const Bot := preload("res://sim/rounds_bot.gd")
const Rich := preload("res://view/rich.gd")
const Towns := preload("res://view/towns.gd")
const Motion := preload("res://view/motion.gd")
const Fit := preload("res://view/fit.gd")
const Hand := preload("res://view/hand.gd")


var _square := "" # to be opened in the box
var _view: Node2D


func _initialize() -> void:
	var opts := {}
	var args: Array = []
	for a: String in OS.get_cmdline_user_args():
		if "=" in a:
			opts[a.get_slice("=", 0)] = a.get_slice("=", 1)
		else:
			args.append(a)
	for k: String in opts:
		if View.Settings.ALL.has(k):
			View.Settings._values[k] = type_convert(opts[k], typeof(View.Settings.ALL[k].default))
	Rich.enable(true)
	Towns.path = "user://rounds_shot_towns.json"
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1280, 720)
	if opts.has("win"):
		await process_frame
		root.size = Vector2i(int(opts.win.get_slice("x", 0)), int(opts.win.get_slice("x", 1)))
		for i in 10:
			await process_frame
	if opts.has("phone"):
		Fit.points = Vector2(float(opts.phone.get_slice("x", 0)), float(opts.phone.get_slice("x", 1)))
		Fit.given = Array(opts.get("notch", "0,0,0,0").split(",")).map(func(s: String) -> float: return s.to_float())
		Fit.apply(root)
		await process_frame
	var what: String = args[1] if args.size() > 1 else "build"
	var game_seed := int(opts.get("seed", "7"))
	var mouse := Vector2(-99, -99)
	if opts.has("mouse"):
		mouse = Vector2(float(opts.mouse.get_slice(",", 0)), float(opts.mouse.get_slice(",", 1)))
	if what == "start":
		var b := Brief.new()
		b.picked = args[2] if args.size() > 2 else ""
		root.add_child(b)
		await process_frame
		for i in 20:
			await process_frame
		b._hover = mouse
		_finger(opts, mouse)
		await _keep(args[0])
		return
	if opts.has("swells"):
		BannersView.Banners.swells = true
	var v: View = BannersView.new() if opts.get("mode", "") == "banners" else View.new()
	_view = v
	v.picked = args[2] if args.size() > 2 else "marshal"
	v.pack = opts.get("pack", "")
	v.run_seed = game_seed
	v.mode_of_run = opts.get("mode", "versus")
	root.add_child(v)
	await process_frame
	var bot := Bot.new(game_seed)
	for i in (int(args[3]) if args.size() > 3 else 5) - 1:
		bot.build(v.run)
		v.run.settle(1 if i % 3 != 1 or v.mode_of_run in ["zombies", "banners"] else -1, v.run.ahead())
	if opts.has("lands"):
		load("res://sim/zombies.gd").early = true
		v.run.acts = Array(opts.lands.split(","))
	if v.mode_of_run in ["zombies", "banners"] and opts.has("army"):
		v.run.picks[v.run.stage() - 1] = int(opts.army)
	if what == "merged":
		for k in 3:
			v.run.gifts.append({"kind": "rhino", "price": 0})
		var free: Array = v.run.free_plots()
		for k in 3:
			v.run.buy(v.run.shop.size(), free[mini(k, 1)])
	elif what != "build" or opts.has("built"):
		bot.build(v.run)
	if opts.has("houses"):
		v.run.houses.clear()
		v.run.events.clear()
		for h: String in opts.houses.split(","):
			var x := h.split(":")
			v.run.houses[int(x[0])] = {"kind": x[1], "makes": x[1], "level": int(x[2]) if x.size() > 2 else 1, "parts": int(x[3]) if x.size() > 3 else 1, "paid": 3, "grown": int(x[4]) if x.size() > 4 else 0, "honed": int(x[4]) if x.size() > 4 else 0}
			v.run.houses[int(x[0])].makes = View.R.makes(x[1], v.run.houses[int(x[0])].grown)
	for k: String in opts.get("gifts", "").split(",", false):
		v.run.gifts.append({"kind": k, "price": 0})
	for k: String in opts.get("levels", "").split(",", false):
		v.run.gifts.append({"kind": k, "price": v.run.who.get("level_price", v.R.PRICE)})
	v.run.copper = int(opts.get("copper", str(v.run.copper)))
	if opts.has("shop"):
		for i in opts.shop.get_slice_count(","):
			v.run.shop[i] = {"kind": opts.shop.get_slice(",", i), "price": v.R.PRICE}
	if v.run.has_method("rest"):
		v.run.rest()
	v.restart()
	if what in ["fight", "result", "end"]:
		v._go()
		v.opening = float(opts.get("open", "9"))
		v._glide()
		for i in int(float(opts.get("t", "20")) * 30):
			if v.duel.over():
				break
			v._advance()
			v._animate(1.0 / 30.0)
		if what != "fight":
			v.outcome = 1
			v.phase = what
	if opts.get("pick", "") == "all":
		v._take(v._ours())
	elif opts.get("pick", "") == "ours":
		v._take([v.m.units[0].id])
	elif opts.has("pick") and v.D.UNITS.has(opts.pick):
		v._watch([v.foes().filter(func(b: Dictionary) -> bool: return b.body.kind == opts.pick)[0].id])
	elif opts.has("pick"):
		v._watch(v.foes().map(func(b: Dictionary) -> int: return b.id).slice(0, 1000 if opts.pick == "foes" else 1))
	v.paused = true
	if "_met" in v and not v.m.marching:
		v._met = 9.0 # the banners are furled by then
	if opts.has("zoom"):
		v.zoom = clampf(float(opts.zoom), v._zoom_out(), v.ZOOM_MAX) if opts.zoom != "out" else v._zoom_out()
		v.look_at_tile(Vector2(v.m.size) / 2.0)
	if opts.has("at"):
		v.look_at_tile(Vector2(float(opts.at.get_slice(",", 0)), float(opts.at.get_slice(",", 1))))
	for i in 6:
		await process_frame
	v.set_process(false)
	v.paused = opts.has("paused")
	v.admin = opts.has("admin")
	v.menu = opts.has("menu")
	v._mouse = mouse
	v.act_since = Motion.now + 1.5 - float(opts.act) if opts.has("act") else -INF
	if opts.has("scroll"):
		v.hud.scroll(float(opts.scroll))
	if opts.has("freeze"):
		v.act("freeze:" + opts.freeze)
	if opts.has("key"):
		v._key_slot(int(opts.key) - 1)
	_finger(opts, mouse)
	_square = opts.get("square", "")
	if opts.has("take"):
		if "plot" in opts.take:
			v.looked = {"plot": int(opts.take.trim_prefix("plot"))}
		else:
			v._look_at_slot(int(opts.take))
	if opts.has("drag"):
		v.carry = {"from": Vector2(-999, -999)}
		v.carry["plot" if "plot" in opts.drag else "slot"] = int(opts.drag.trim_prefix("plot"))
		if v.carry.has("plot"):
			v.carry.from = v.plot_rect(v.carry.plot).get_center()
		v._pointed = true
	v.queue_redraw()
	v.ui.queue_redraw()
	await _keep(args[0])


## A finger that has been down on `mouse` for long.
func _finger(opts: Dictionary, mouse: Vector2) -> void:
	if opts.has("touch"):
		Hand.finger = true
		Hand.Ui.thumb = true
		Hand.down = true
		Hand.long = not opts.has("drag")
		Hand.at = mouse


func _keep(out: String) -> void:
	for i in 30: # whatever is on its way arrives
		if i == 10 and _square != "":
			_view.card.press(_square)
		Motion.advance(0.05)
		root.propagate_call("queue_redraw")
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out)
	print("saved ", out)
	quit()
