extends SceneTree
## The sounds of the interface (docs/sound.md): that all there are can be played, and are asked for by names there are, the limits, the
## volumes, and that a headless game makes none.
## godot --headless --path . -s tests/sound_check.gd

const Sound := preload("res://view/sound.gd")
const Settings := preload("res://view/settings.gd")
const App := preload("res://view/app.gd")
const Ui := preload("res://view/ui.gd")
const Motion := preload("res://view/motion.gd")
const Rich := preload("res://view/rich.gd")
const Offer := preload("res://view/offer.gd")
const Towns := preload("res://view/towns.gd")
const Brief := preload("res://view/rounds_brief.gd")
const Best := preload("res://view/best.gd")

var failed := 0
var ear := AudioEffectCapture.new()


func expect(ok: bool, what: String) -> void:
	if not ok:
		failed += 1
		print("FAIL: ", what)


class Ears extends Logger:
	var heard := 0

	func _log_error(_function: String, _file: String, _line: int, _code: String, _rationale: String, _notify: bool, _type: int, _traces: Array[ScriptBacktrace]) -> void:
		heard += 1


func _initialize() -> void:
	var ears := Ears.new()
	OS.add_logger(ears)
	Settings.path = "user://sound_check.cfg"
	DirAccess.remove_absolute(Settings.path)
	Offer.path = "user://sound_check_offer.cfg"
	Towns.path = "user://sound_check_towns.json"
	Brief.path = "user://sound_check_last.cfg"
	Best.path = "user://sound_check_best.cfg"
	Rich.enable(true)
	check_names()
	Settings.apply_all()
	await check_quiet()
	Sound.open(root, true)
	check_files()
	await check_limits()
	await check_volume()
	check_hover()
	await check_shop()
	Sound.close()
	await rest(0.2)
	expect(ears.heard == 0, "%d errors" % ears.heard)
	print("sound check %s" % ("ok" if failed == 0 else "FAILED (%d)" % failed))
	quit(1 if failed > 0 else 0)


## Real seconds: sounds do not go by frames.
func rest(long: float) -> void:
	var until := Time.get_ticks_msec() + long * 1000.0
	while Time.get_ticks_msec() < until:
		await process_frame


func hush() -> void:
	for p: AudioStreamPlayer in Sound._players:
		p.stop()
	Sound._when.clear()
	await rest(0.12) # what was stopped fades for a moment


# --- names and files ---

func check_names() -> void:
	var asked := {}
	var call := RegEx.create_from_string("Sound\\.play\\((.*)\\)")
	var word := RegEx.create_from_string("\"(\\w+)\"")
	for f in DirAccess.get_files_at("res://view/"):
		if f.get_extension() != "gd":
			continue
		for line: String in FileAccess.get_file_as_string("res://view/" + f).split("\n"):
			for m: RegExMatch in call.search_all(line):
				var names := word.search_all(m.get_string(1))
				expect(not names.is_empty() or "e.type" in line, "%s: a sound without a name: %s" % [f, line.strip_edges()])
				for n: RegExMatch in names:
					asked[n.get_string(1)] = f
	for name: String in Sound.TAPS.values() + ["merge", "place", "eat"]: # these two are named after what happened
		asked[name] = "sound.gd"
	for name: String in asked:
		expect(Sound.ALL.has(name), "%s asks for %s, which there is not" % [asked[name], name])
	for name: String in Sound.ALL:
		expect(asked.has(name), "nobody asks for " + name)
	var files := Array(DirAccess.get_files_at(Sound.AT))
	for name: String in Sound.ALL:
		for i: int in Sound.ALL[name][4]:
			var file: String = (name if i == 0 else "%s_%d" % [name, i + 1]) + ".qoa"
			expect(file in files, "there is no " + file)
			files.erase(file)
	expect(files.is_empty(), "nobody plays %s" % [files])


func check_files() -> void:
	var size := 0
	for name: String in Sound.ALL:
		for s: AudioStreamWAV in Sound._streams[name]:
			size += s.data.size()
			expect(s.mix_rate == 44100 and not s.stereo and s.get_length() > 0.03 and s.get_length() < 2.0, "%s is %.2f s at %d Hz" % [name, s.get_length(), s.mix_rate])
			expect(s.can_be_sampled(), name + " plays in a browser")
	expect(size < 400000, "all of them are %d KB" % (size / 1000))


# --- when nothing plays ---

func check_quiet() -> void:
	Sound.open(root)
	expect(Sound._players.is_empty() and not Sound.play("press") and Sound.playing() == 0, "a headless run is silent")
	var app: App = load("res://scenes/app.tscn").instantiate()
	root.add_child(app)
	await process_frame
	app.show_mode("freeplay")
	await process_frame
	expect(Sound._players.is_empty() and app.find_children("*", "AudioStreamPlayer", true, false).is_empty(), "and so is the game in one")
	app.free()


# --- limits ---

func check_limits() -> void:
	expect(Sound.play("press") and not Sound.play("press"), "two of a kind at the same moment are one")
	expect(Sound.play("back"), "but not two kinds")
	await hush()
	for i in 6: # it lasts longer than all six are apart
		Sound.play("level")
		await rest(0.11)
	expect(Sound.playing("level") == Sound.ALL.level[1], "%d of a kind play at once" % Sound.playing("level"))
	for name: String in Sound.ALL:
		Sound.play(name)
	expect(Sound.playing() <= Sound.PLAYERS, "and never more than there are players")
	await hush()
	expect(Sound.playing() == 0, "they stop")
	Sound.play("step")
	await rest(0.4)
	expect(Sound.playing() == 0, "or end by themselves")
	await hush()


# --- volumes ---

## The loudest sample on the Master bus in the next moment, with `name` played.
func loudest(name: String) -> float:
	await hush()
	ear.clear_buffer()
	Sound.play(name)
	await rest(0.25)
	var most := 0.0
	for v: Vector2 in ear.get_buffer(ear.get_frames_available()):
		most = maxf(most, absf(v.x))
	return most


func check_volume() -> void:
	AudioServer.add_bus_effect(0, ear)
	var usual := await loudest("press")
	expect(usual > 0.05 and usual < 0.5, "a press is heard, and is not too loud (%.3f)" % usual)
	Settings.put("interface", 5)
	var half := await loudest("press")
	expect(half > 0.3 * usual and half < 0.7 * usual, "at half the volume it is half as loud (%.3f of %.3f)" % [half, usual])
	Settings.put("interface", 10)
	await hush()
	Sound.play("run_won")
	await rest(0.1)
	Settings.put("interface", 0)
	await rest(0.12)
	ear.clear_buffer()
	await rest(0.15)
	var most := 0.0
	for v: Vector2 in ear.get_buffer(ear.get_frames_available()):
		most = maxf(most, absf(v.x))
	expect(most == 0.0, "Interface at 0 silences what plays (%.4f)" % most)
	expect(await loudest("press") == 0.0 and not Sound.play("level"), "and nothing new does")
	Settings.put("interface", 10)
	Settings.put("master", 0) # the ear is before its volume
	expect(AudioServer.get_bus_volume_linear(0) == 0.0 and await loudest("press") == 0.0, "Master at 0 is silent")
	Settings.put("master", 8)
	# All at once stays below what a sound card can do.
	await hush()
	ear.clear_buffer()
	for name: String in ["buy", "place", "merge", "level_top", "gain", "tier", "slide", "press"]:
		Sound.play(name)
	await rest(0.6)
	var peak := 0.0
	for v: Vector2 in ear.get_buffer(ear.get_frames_available()):
		peak = maxf(peak, absf(v.x))
	expect(peak > 0.2 and peak < 1.0, "eight at once do not clip (%.2f)" % peak)
	await hush()
	AudioServer.remove_bus_effect(0, 0)


# --- what is heard ---

## The kinds that were started since the last time.
func heard() -> Array:
	var out: Array = Sound._when.keys()
	Sound._when.clear()
	for p: AudioStreamPlayer in Sound._players:
		p.stop()
	out.sort()
	return out


func says(what: String, want: Array) -> void:
	var got := heard()
	want.sort()
	expect(got == want, "%s: %s, not %s" % [what, want, got])


func check_hover() -> void:
	heard()
	for finger: bool in [false, true]:
		Ui.thumb = finger
		var key := "a button %s" % finger
		Ui.over(key, true)
		says("a button that comes up under the pointer", [])
		Ui.over(key, false)
		Ui.over(key, true)
		says("a finger over a button" if finger else "a mouse over a button", [] if finger else ["hover"])
		Ui.over(key, true)
		says("and staying there", [])
	Ui.thumb = false


func check_shop() -> void:
	Sound.close()
	var app: App = load("res://scenes/app.tscn").instantiate()
	root.add_child(app)
	Sound.open(app, true)
	await process_frame
	heard()
	app.screen.settings.act("settings")
	says("settings open", ["menu_in"])
	app.screen.settings.act("tab:Audio")
	says("a tab by itself", [])
	app.screen.settings.act("dial:interface:7")
	app.screen.settings.act("dial:interface:7")
	says("a slider moved", ["step"])
	app.screen.settings.act("pick:mute_away:1")
	says("a switch", ["switch"])
	app.screen.settings.act("pick:mute_away:1")
	app.screen.settings.act("dial:interface:10")
	heard()
	app.screen.settings.act("close")
	says("settings closed", ["menu_out"])
	for way: Array in [[Node.NOTIFICATION_APPLICATION_FOCUS_OUT, Node.NOTIFICATION_APPLICATION_FOCUS_IN], [Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT, Node.NOTIFICATION_WM_WINDOW_FOCUS_IN]]:
		for away: bool in [true, false]:
			app._notification(way[0 if away else 1])
			await process_frame
			await process_frame
			expect(AudioServer.is_bus_mute(0) == away, "it is mute in the background, and only there")
	app.show_mode("freeplay")
	says("a page", ["slide"])
	app.screen.tap("pick:" + app.screen.ids[1])
	says("a card", ["pick"])
	app.screen.tap("love")
	app.screen.tap("love")
	says("a favorite marked, and no longer", ["switch"])
	app.play_rounds("marshal", "freeplay")
	await process_frame
	await process_frame
	says("a run", ["slide"])
	var v: Node = app.screen
	var run = v.run
	run.copper = 100
	var kind: String = run.shop[0].kind
	var price: int = run.shop[0].price
	for i in run.shop.size():
		run.shop[i] = {"kind": kind, "price": price}
	v._put_down({"slot": 0}, 0)
	says("bought", ["buy", "place"])
	v._put_down({"slot": 1}, 0)
	says("merged", ["buy", "merge"])
	v._put_down({"slot": 2}, 0)
	says("a new level", ["buy", "level"])
	v._put_down({"plot": 0}, 3)
	says("moved", ["place"])
	v._buy_in_front(3)
	heard()
	var other: int = run.houses.keys().filter(func(i: int) -> bool: return i != 3)[0]
	run.houses[other].kind = run.who.pool.keys().filter(func(k: String) -> bool: return k != kind)[0]
	v._put_down({"plot": 3}, other)
	says("changed places", ["swap"])
	v.act("freeze:%d" % (run.shop.size() - 1))
	says("frozen", ["freeze"])
	v.act("freeze:%d" % (run.shop.size() - 1))
	says("thawed", ["thaw"])
	v.act("r_reroll")
	says("rerolled", ["reroll"])
	v._use_pad({"plot": 3})
	says("sold", ["sell"])
	run.copper = 0
	v.act("r_reroll")
	says("no copper", ["refuse"])
	run.tier += 1
	v.rebuild()
	says("a tier", ["tier"])
	run.events = [{"type": "place", "plot": 3}, {"type": "grow", "plot": 3}, {"type": "grow", "plot": other}]
	v._tell_of_run()
	says("trained", ["gain", "place"])
	run.events = [{"type": "eat", "plot": 3, "kind": kind}, {"type": "grow", "plot": 3}]
	v._tell_of_run()
	says("fed", ["eat"])
	v._key_slot(0)
	says("a slot by its key", ["lift"])
	v.menu = true
	says("the pause menu", ["menu_in"])
	v.menu = false
	says("and closed", ["menu_out"])
	v._go()
	says("Ready", ["ready"])
	v.outcome = -1
	v.phase = "result"
	run.losses = 5
	v._next()
	says("the run is over", ["run_over"])
	v.phase = "result"
	run.losses = 0
	run.wins = 10
	v._next()
	says("the run is won", ["run_won"])
	app.free()
	expect(Sound._players.is_empty(), "with the game its sounds go")
