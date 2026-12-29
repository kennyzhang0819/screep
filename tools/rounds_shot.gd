extends SceneTree
## Renders a run of rounds and saves a PNG.
## godot --path . -s tools/rounds_shot.gd -- out.png [start|brief|build|merged|fight|result|end] [commander] [round] [seed=N] [t=SECONDS into the fight] [open=SECONDS since Ready was pressed] [pick=ours|theirs|all: a unit clicked, or all of ours] [houses=PLOT:KIND:LEVEL:PARTS:PERCENT GAINED,...: these in place of the player's] [shop=KIND,...: on offer] [freeze=SLOT] [key=N: the slot that key selects] [paused=1: with the sign for it] [admin=1: with the admin panel] [menu=1: with the pause menu] [fight=scripts: played by them] [drag=SLOT of the shop, or drag=plotN, to the mouse] [mouse=X,Y] [win=WxH] [hide=1] [SETTING=VALUE, as bar_size=5] [zoom=Z, or zoom=out as far as it goes] [at=X,Y: the tile in the middle, as far as the view may go]
## [phone=WxH: a phone of so many points, with win= its pixels] [notch=L,T,R,B: points it hides] [touch=1: a finger, not a mouse] [take=SLOT, or take=plotN: selected] [reduced=1]
## [gifts=KIND,...: free units on offer] [levels=KIND,...: units offered for a new level] [copper=N] [scroll=N: the shop, by so many slots] `pack=ID` is the pack that is played, or picked on the page of Start.
## `start` is the page of Start and `brief` that of Freeplay; `offer=ID,ID,ID` are the three on offer, `mode=start` the mode of the run.
## `mode=zombies` is a run against zombies: `round` is the stage then, and `army=N` which of its armies waits.
## The scripted player builds up to `round`; the fights before it are not played.

const View := preload("res://view/rounds_view.gd")
const Brief := preload("res://view/rounds_brief.gd")
const StartPage := preload("res://view/rounds_start.gd")
const Bot := preload("res://sim/rounds_bot.gd")
const Rich := preload("res://view/rich.gd")
const Towns := preload("res://view/towns.gd")
const Motion := preload("res://view/motion.gd")
const Fit := preload("res://view/fit.gd")
const Hand := preload("res://view/hand.gd")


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
	if what in ["start", "brief"]:
		var b: Brief = StartPage.new() if what == "start" else Brief.new()
		StartPage.Offer.path = "user://rounds_shot_offer.cfg"
		b.picked = args[2] if args.size() > 2 else ""
		root.add_child(b)
		await process_frame
		if opts.has("offer"):
			b.ids = Array(opts.offer.split(","))
			b.picked = args[2] if args.size() > 2 else b.ids[0]
		if opts.has("pack") and what == "start":
			b.pack = opts.pack
		for i in 20:
			await process_frame
		b._hover = mouse
		_finger(opts, mouse)
		await _keep(args[0])
		return
	var v := View.new()
	v.picked = args[2] if args.size() > 2 else "marshal"
	v.pack = opts.get("pack", "")
	v.run_seed = game_seed
	v.mode_of_run = opts.get("mode", "freeplay")
	root.add_child(v)
	await process_frame
	var bot := Bot.new(game_seed)
	for i in (int(args[3]) if args.size() > 3 else 5) - 1:
		bot.build(v.run)
		v.run.settle(1 if i % 3 != 1 or v.mode_of_run == "zombies" else -1, {})
	if v.mode_of_run == "zombies" and opts.has("army"):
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
	elif opts.has("pick"):
		v.watched = v.m.bugs.filter(func(b: Dictionary) -> bool: return b.body.has("rank"))[0].id
	v.paused = true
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
	if opts.has("scroll"):
		v.hud.scroll(float(opts.scroll))
	if opts.has("freeze"):
		v.act("freeze:" + opts.freeze)
	if opts.has("key"):
		v._key_slot(int(opts.key) - 1)
	_finger(opts, mouse)
	if opts.has("take"):
		if "plot" in opts.take:
			v.looked = {"plot": int(opts.take.trim_prefix("plot"))}
		else:
			v._look_at_slot(int(opts.take))
	if opts.has("drag"):
		v.carry = {"from": Vector2(-999, -999)}
		v.carry["plot" if "plot" in opts.drag else "slot"] = int(opts.drag.trim_prefix("plot"))
		if v.carry.has("plot"):
			v.carry.from = v.hud_at_tile(v.m.spot(v.R.plot_at(v.carry.plot)))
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
		Motion.advance(0.05)
		root.propagate_call("queue_redraw")
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out)
	print("saved ", out)
	quit()
