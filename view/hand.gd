extends RefCounted
## What points at the screen: a mouse or fingers. Godot sends a mouse event for all the first finger does, so every screen listens to the mouse
## alone and asks here what is different about a finger: it is nowhere once it is up, a long press stands for resting the pointer on something,
## and a second one makes a pinch of it. Nothing is ever done for a touch event itself, or a tap would count twice.

const Ui := preload("res://view/ui.gd")

const SLACK := 10.0 # points a finger may slip and still tap
const MOUSE_SLACK := 8.0 # HUD units, for a mouse
const LONG := 0.38 # seconds until a press is a long one
const TWICE := 0.32 # seconds between the two taps of a double one
const NEAR := 24.0 # points a finger may miss by
const MOUSE_NEAR := 10.0
const AWAY := Vector2(-9999, -9999)

static var finger := false # it is a finger that points, or was the last to
static var down := false
static var at := AWAY
static var moved := false # further than it may slip, since it came down
static var long := false # it has been there for a while without moving
static var pinned := false # it tapped something that only tells: that goes on telling until the next touch
static var twice := false # this press is the second of two
static var many := false # there were two since there was none: whatever the first one does until then is no tap and no drag
static var pinch := {} # what two fingers did last: {by, at, move}, for who reads the event that says so
static var _from := Vector2.ZERO
static var _held := 0.0
static var _tapped := -INF
static var _where := AWAY
static var _clock := 0.0
static var _touches := {} # index -> where
static var _frame := -1


static func reset() -> void:
	finger = false
	Ui.thumb = false
	down = false
	at = AWAY
	moved = false
	long = false
	pinned = false
	twice = false
	many = false
	_tapped = -INF
	_touches.clear()


## Once a frame, by whichever screen is up.
static func frame(delta: float) -> void:
	var n := Engine.get_process_frames()
	if n == _frame:
		return
	_frame = n
	advance(delta)


static func advance(delta: float) -> void:
	_clock += delta
	if down and finger and not moved and not many:
		_held += delta
		long = long or _held >= LONG


## Takes an event in before a screen does. True if the screen is to do nothing about it but let go of what it holds, and maybe zoom by `pinch`.
static func take(e: InputEvent) -> bool:
	pinch = {}
	if e is InputEventScreenTouch and e.device != InputEvent.DEVICE_ID_EMULATION:
		if e.pressed:
			if _touches.has(e.index): # its end was lost
				_touches.clear()
				many = false
			_touches[e.index] = e.position
			many = many or _touches.size() > 1
		else:
			_touches.erase(e.index)
			if _touches.is_empty():
				many = false
				return false
		return many
	if e is InputEventScreenDrag and e.device != InputEvent.DEVICE_ID_EMULATION:
		if many and _touches.size() == 2 and _touches.has(e.index):
			var other: Vector2 = _touches[_touches.keys().filter(func(i: int) -> bool: return i != e.index)[0]]
			var was: Vector2 = _touches[e.index]
			pinch = {"by": clampf(maxf(20.0, e.position.distance_to(other)) / maxf(20.0, was.distance_to(other)), 0.5, 2.0), "at": (was + other) / 2.0, "move": (e.position - was) / 2.0}
		_touches[e.index] = e.position
		return many
	if not e is InputEventMouse:
		return false
	# A browser tells of a finger that moves as a mouse as well, before it does so as a touch.
	finger = e.device == InputEvent.DEVICE_ID_EMULATION or finger and down and e is InputEventMouseMotion
	Ui.thumb = finger
	at = e.position
	if e is InputEventMouseMotion:
		moved = moved or down and at.distance_to(_from) > slack()
	elif e.button_index == MOUSE_BUTTON_LEFT:
		down = e.pressed
		if e.pressed:
			twice = finger and _clock - _tapped < TWICE and at.distance_to(_where) < 3.0 * slack()
			_from = at
			_held = 0.0
			moved = false
			long = false
			pinned = false
		else:
			_tapped = -INF if moved or long or many or twice else _clock
			_where = at
			if e.canceled: # the system took the finger away
				return true
	return finger and many


## How far a press may go and still be a tap or a click, in HUD units.
static func slack() -> float:
	return SLACK * Ui.point if finger else MOUSE_SLACK


## How far beside something it may come down, in HUD units.
static func reach() -> float:
	return NEAR * Ui.point if finger else MOUSE_NEAR


## Whether what it is on may tell about itself: at once for a mouse, after a long press for a finger.
static func tells() -> bool:
	return not finger or down and long or pinned


## Whether it is on anything at all.
static func there() -> bool:
	return not finger or down or pinned
