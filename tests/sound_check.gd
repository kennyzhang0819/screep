extends SceneTree
## The sounds of the interface (docs/sound.md): that all there are can be played, and are asked for by names there are, the limits, the
## volumes, and that a headless game makes none.
## godot --headless --path . -s tests/sound_check.gd

const Sound := preload("res://view/sound.gd")
const Settings := preload("res://view/settings.gd")
const App := preload("res://view/app.gd")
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
	await check_game()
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
				expect(not names.is_empty(), "%s: a sound without a name: %s" % [f, line.strip_edges()])
				for n: RegExMatch in names:
					asked[n.get_string(1)] = f
	asked["click"] = "sound.gd"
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
			expect(s.mix_rate == 44100 and not s.stereo and s.get_length() > 0.03 and s.get_length() < 0.4, "%s is %.2f s at %d Hz" % [name, s.get_length(), s.mix_rate])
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
	expect(Sound.play("click") and not Sound.play("click"), "two of a kind at the same moment are one")
	expect(Sound.play("whoosh"), "but not two kinds")
	await rest(0.17) # a whoosh is not over by then
	expect(not Sound.play("whoosh") and Sound.playing("whoosh") == 1, "and one whoosh is enough")
	await rest(0.4)
	expect(Sound.playing() == 0, "they end by themselves")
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
	var usual := await loudest("click")
	expect(usual > 0.03 and usual < 0.4, "a click is heard, and is not too loud (%.3f)" % usual)
	Settings.put("interface", 5)
	var half := await loudest("click")
	expect(half > 0.3 * usual and half < 0.7 * usual, "at half the volume it is half as loud (%.3f of %.3f)" % [half, usual])
	Settings.put("interface", 10)
	await hush()
	Sound.play("whoosh")
	await rest(0.05)
	Settings.put("interface", 0)
	await rest(0.12)
	ear.clear_buffer()
	await rest(0.15)
	var most := 0.0
	for v: Vector2 in ear.get_buffer(ear.get_frames_available()):
		most = maxf(most, absf(v.x))
	expect(most == 0.0, "Interface at 0 silences what plays (%.4f)" % most)
	expect(await loudest("click") == 0.0 and not Sound.play("whoosh"), "and nothing new does")
	Settings.put("interface", 10)
	Settings.put("master", 0) # the ear is before its volume
	expect(AudioServer.get_bus_volume_linear(0) == 0.0 and await loudest("click") == 0.0, "Master at 0 is silent")
	Settings.put("master", 8)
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


func check_game() -> void:
	Sound.close()
	var app: App = load("res://scenes/app.tscn").instantiate()
	root.add_child(app)
	Sound.open(app, true)
	await process_frame
	heard()
	for action: String in ["", "panel", "modal", "slot:2", "unit:7", "dial:interface:7"]:
		Sound.tap(action)
	says("what is no button", [])
	for action: String in ["start", "tab:Audio", "pick:mute_away:1", "r_reroll", "pad", "back"]:
		Sound.tap(action)
		says("a button, " + action, ["click"])
	app.screen.settings.act("settings")
	says("settings open", ["whoosh"])
	app.screen.settings.tab = "Audio"
	app.screen.settings.act("dial:interface:7")
	says("a slider that is held", [])
	app.screen.queue_redraw()
	await process_frame
	await process_frame
	says("and let go", ["click"])
	app.screen.queue_redraw()
	await process_frame
	await process_frame
	says("once", [])
	Settings.put("interface", 10)
	app.screen.settings.act("close")
	says("settings closed", ["whoosh"])
	for way: Array in [[Node.NOTIFICATION_APPLICATION_FOCUS_OUT, Node.NOTIFICATION_APPLICATION_FOCUS_IN], [Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT, Node.NOTIFICATION_WM_WINDOW_FOCUS_IN]]:
		for away: bool in [true, false]:
			app._notification(way[0 if away else 1])
			await process_frame
			await process_frame
			expect(AudioServer.is_bus_mute(0) == away, "it is mute in the background, and only there")
	heard()
	app.show_mode("freeplay")
	says("a page", ["whoosh"])
	app.screen.tap("pick:" + app.screen.ids[1])
	says("a card", ["click"])
	app.screen.tap("love")
	says("the heart of the favorite", ["click"])
	app.screen.tap("love")
	heard()
	app.play_rounds("marshal", "freeplay")
	await process_frame
	await process_frame
	says("a run", ["whoosh"])
	var v: Node = app.screen
	var run = v.run
	v.act("r_ready")
	Sound.tap("r_ready")
	says("Ready with nobody there", ["dull"])
	run.copper = 100
	v._put_down({"slot": 0}, 0)
	says("a unit is placed", [])
	v.act("r_reroll")
	says("rerolled", ["click"])
	run.copper = 0
	v.act("r_reroll")
	Sound.tap("r_reroll")
	says("no copper", ["dull"])
	v.menu = true
	says("the pause menu", ["whoosh"])
	v.menu = false
	says("and closed", ["whoosh"])
	v._go()
	says("Ready, and the camera goes", ["click", "whoosh"])
	app.free()
	expect(Sound._players.is_empty(), "with the game its sounds go")
