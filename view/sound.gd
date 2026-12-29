extends RefCounted
## The sounds of the interface, by name, on the Interface bus (docs/sound.md). They are made by tools/sound/interface.py. View only.
## view/app.gd opens it; until then, and in a headless run, nothing plays.

const Settings := preload("res://view/settings.gd")

const AT := "res://art/sound/"
const BUS := "Interface"
const PLAYERS := 6 # sounds at once, of all kinds
## Per sound: how loud in dB, how many at once, seconds between two, by how much the pitch differs each time, and how many takes there are.
## All files are equally loud. tools/sound/interface.py reads the first number.
const ALL := {
	"click": [-4.0, 2, 0.05, 0.05, 3],
	"dull": [-5.0, 1, 0.12, 0.04, 2],
	"whoosh": [-10.0, 1, 0.15, 0.08, 3],
}
const NO_BUTTON := ["", "modal", "panel", "slot", "unit", "dial", "speed"] # sliders and speeds, which one drags along, call for themselves

static var _streams := {} # name -> its takes
static var _players: Array = []
static var _names: Array = [] # what each of them played last
static var _when := {} # name -> when it last played, in seconds


## From here on there is sound, for as long as `home` is there. `even_so` is for tests: headless there is none.
static func open(home: Node, even_so := false) -> void:
	if DisplayServer.get_name() == "headless" and not even_so:
		return
	close()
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
	if _players.is_empty() or Settings.get_value("interface") == 0 or Settings.get_value("master") == 0:
		return false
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


## Something that does `action` was pressed: a click, unless it was not possible and has just said so.
static func tap(action: String) -> void:
	if not action.get_slice(":", 0) in NO_BUTTON and Time.get_ticks_usec() / 1e6 - _when.get("dull", -INF) > 0.05:
		play("click")


## How many play now, of one kind or of all.
static func playing(name := "") -> int:
	return range(_players.size()).filter(func(i: int) -> bool: return _players[i].playing and (name == "" or _names[i] == name)).size()
