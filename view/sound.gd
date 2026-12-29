extends RefCounted
## The sounds of the interface, by name, on the Interface bus (docs/sound.md). They are made by tools/sound/interface.py. View only.
## view/app.gd opens it; until then, and in a headless run, nothing plays.

const Settings := preload("res://view/settings.gd")

const AT := "res://art/sound/"
const BUS := "Interface"
const PLAYERS := 12 # sounds at once, of all kinds
## Per sound: how loud in dB, how many at once, seconds between two, by how much the pitch differs each time, and how many takes there are.
## All files are equally loud. tools/sound/interface.py reads the first number.
const ALL := {
	"hover": [-15.0, 2, 0.045, 0.04, 1],
	"press": [-7.0, 2, 0.04, 0.02, 3],
	"pick": [-7.0, 2, 0.04, 0.02, 1],
	"back": [-7.0, 2, 0.08, 0.01, 1],
	"slide": [-14.0, 1, 0.1, 0.05, 1],
	"menu_in": [-9.0, 1, 0.08, 0.01, 1],
	"menu_out": [-10.0, 1, 0.08, 0.01, 1],
	"step": [-9.0, 3, 0.025, 0.0, 1],
	"switch": [-8.0, 2, 0.04, 0.0, 1],
	"lift": [-9.0, 2, 0.04, 0.05, 1],
	"place": [-6.0, 2, 0.04, 0.03, 3],
	"swap": [-6.0, 2, 0.08, 0.03, 1],
	"buy": [-9.0, 2, 0.04, 0.02, 2],
	"sell": [-6.0, 2, 0.08, 0.02, 1],
	"reroll": [-7.0, 2, 0.06, 0.05, 1],
	"freeze": [-8.0, 2, 0.06, 0.02, 1],
	"thaw": [-9.0, 2, 0.06, 0.02, 1],
	"refuse": [-8.0, 1, 0.12, 0.0, 1],
	"merge": [-5.0, 2, 0.05, 0.0, 1],
	"level": [-1.0, 2, 0.1, 0.0, 1],
	"level_top": [0.0, 1, 0.1, 0.0, 1],
	"eat": [-6.0, 2, 0.08, 0.04, 1],
	"gain": [-8.0, 2, 0.1, 0.02, 1],
	"tier": [-4.0, 1, 0.2, 0.0, 1],
	"ready": [-4.0, 1, 0.2, 0.0, 1],
	"round_won": [-3.0, 1, 0.5, 0.0, 1],
	"round_lost": [-5.0, 1, 0.5, 0.0, 1],
	"round_draw": [-6.0, 1, 0.5, 0.0, 1],
	"run_won": [0.0, 1, 0.5, 0.0, 1],
	"run_over": [-3.0, 1, 0.5, 0.0, 1],
}
## What a press on a button sounds like, by its action. One that is not here makes its own sound where it takes effect, or none.
const TAPS := {"start": "press", "freeplay": "press", "tab": "press", "reset": "press", "restart": "press", "r_next": "press", "r_on": "press", "fights": "press",
	"pick": "pick", "pack": "pick", "ahead": "pick", "back": "back", "leave": "back"}

static var _streams := {} # name -> its takes
static var _players: Array = []
static var _names: Array = [] # what each of them played last
static var _when := {} # name -> when it last played, in seconds
static var _woken := true # a browser is silent until the first press, and would then play all at once what was asked for before


## From here on there is sound, for as long as `home` is there. `even_so` is for tests: headless there is none.
static func open(home: Node, even_so := false) -> void:
	if DisplayServer.get_name() == "headless" and not even_so:
		return
	close()
	_woken = not OS.has_feature("web")
	for name: String in ALL:
		_streams[name] = range(ALL[name][4]).map(func(i: int) -> AudioStream: return _load(name if i == 0 else "%s_%d" % [name, i + 1]))
	for i in PLAYERS:
		var p := AudioStreamPlayer.new()
		p.bus = BUS
		home.add_child(p)
		_players.append(p)
		_names.append("")
	_players[0].tree_exiting.connect(close)


static func close() -> void:
	_players.clear()
	_names.clear()
	_streams.clear()
	_when.clear()


static func _load(file: String) -> AudioStream:
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_QOA
	s.data = FileAccess.get_file_as_bytes(AT + file + ".qoa")
	s.mix_rate = s.data[9] << 16 | s.data[10] << 8 | s.data[11] # as its first frame says
	if OS.has_feature("web") and not AudioServer.is_stream_registered_as_sample(s):
		AudioServer.register_stream_as_sample(s) # now, not at the first press
	return s


## Plays `name`, unless there are too many of it already. False if it did not.
static func play(name: String, pitch := 1.0) -> bool:
	if _players.is_empty() or not _woken and name == "hover" or Settings.get_value("interface") == 0 or Settings.get_value("master") == 0:
		return false
	_woken = true
	var how: Array = ALL[name]
	var now := Time.get_ticks_usec() / 1e6
	if now - _when.get(name, -INF) < how[2]:
		return false
	var free := -1
	var many := 0
	for i in _players.size():
		if not _players[i].playing:
			free = i
		elif _names[i] == name:
			many += 1
	if free < 0 or many >= how[1]:
		return false
	_when[name] = now
	_names[free] = name
	var p: AudioStreamPlayer = _players[free]
	p.stream = _streams[name].pick_random()
	p.volume_db = how[0]
	p.pitch_scale = pitch * (1.0 + randf_range(-how[3], how[3]))
	p.play()
	return true


## A press on a button that does `action`.
static func tap(action: String) -> void:
	var what := action.get_slice(":", 0)
	if TAPS.has(what) and action.get_slice_count(":") < 3: # with three parts it is a setting, not a card
		play(TAPS[what])


## One more in a house, `n` of those it takes to its next level: higher with every one, up to where the sound of a level begins.
static func merge(n: int) -> void:
	play("merge", pow(2.0, [0, 4, 7][clampi(n - 1, 0, 2)] / 12.0))


## How many play now, of one kind or of all.
static func playing(name := "") -> int:
	return range(_players.size()).filter(func(i: int) -> bool: return _players[i].playing and (name == "" or _names[i] == name)).size()
