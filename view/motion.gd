extends RefCounted
## All that moves on the HUD: a spring for every key, solved exactly for whatever time has passed, so it is the same at any
## frame rate, and a few easings for what has a beginning and an end. View only (docs/motion.md).
## Hit areas never move: ask here only for what is drawn.

const Settings := preload("res://view/settings.gd")

## How a spring feels: [quickness in radians a second, damping]. Damping below 1 swings past the target.
const SNAP := [32.0, 1.0] # colours and fades
const SPRING := [26.0, 0.38] # what the pointer is on
const PRESS := [40.0, 0.6]
const GLIDE := [17.0, 1.0] # drawers, knobs, bars
const SOFT := [20.0, 0.6]

const FORGOTTEN := 0.3 # seconds a key may go unasked before it starts at rest again
const LONGEST := 0.05 # a frame that took longer, as one that builds a screen, counts as this
const BREAK := 0.11 # and one that only counts how long it has been there: a little more than the longest frame
const DONE := 0.0005

static var now := 0.0
static var clicked := false # the left button went down since the last frame
static var holding := false # and is down

static var _springs := {} # key -> [value, speed, target, when that was]
static var _states := {} # key -> [state, since when, when last asked]
static var _frame := -1
static var _swept := 0.0


## Once a frame, by whichever screen is up; further calls in the same frame do nothing.
static func frame(delta: float) -> void:
	var at := Engine.get_process_frames()
	if at == _frame:
		return
	_frame = at
	advance(delta)
	var down := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	clicked = down and not holding
	holding = down


static func advance(delta: float) -> void:
	now += minf(delta, LONGEST)
	if now - _swept > 4.0:
		_swept = now
		for all: Dictionary in [_springs, _states]:
			for key: Variant in all.keys():
				if now - all[key][-1] > 4.0:
					all.erase(key)


static func full() -> bool:
	return Settings.get_value("motion") == "full"


## 1, or 0 when the player wants less motion: what sizes and distances are multiplied by.
static func amount() -> float:
	return 1.0 if full() else 0.0


# --- springs ---

## Sends the spring of `key` to `target` and returns where it is. A new one is there at once.
static func to(key: Variant, target: float, feel := SPRING) -> float:
	var s: Variant = _springs.get(key)
	if s == null or now - s[3] > FORGOTTEN:
		_springs[key] = [target, 0.0, target, now]
		return target
	var dt: float = now - s[3]
	if dt > 0.0:
		_run(s, dt, feel)
		s[3] = now
	s[2] = target
	return s[0]


## `s` after `dt` seconds on its way to its target.
static func _run(s: Array, dt: float, feel: Array) -> void:
	var x: float = s[0] - s[2]
	var v: float = s[1]
	if absf(x) < DONE and absf(v) < DONE * 20.0:
		s[0] = s[2]
		s[1] = 0.0
		return
	var w: float = feel[0]
	var z: float = feel[1] if full() else 1.0
	var e := exp(-z * w * dt)
	if z >= 1.0:
		var c := v + w * x
		s[0] = s[2] + (x + c * dt) * e
		s[1] = (v - w * c * dt) * e
		return
	var d := w * sqrt(1.0 - z * z)
	var c := cos(d * dt)
	var n := sin(d * dt) / d
	s[0] = s[2] + (x * c + (v + z * w * x) * n) * e
	s[1] = (v * c - (z * w * v + w * w * x) * n) * e


## Where the spring of `key` is on its way to, INF for one that is not in use.
static func goal(key: Variant) -> float:
	var s: Variant = _springs.get(key)
	return s[2] if s != null and now - s[3] <= FORGOTTEN else INF


## How fast the spring of `key` goes, a second.
static func speed(key: Variant) -> float:
	var s: Variant = _springs.get(key)
	return s[1] if s != null else 0.0


## Pushes the spring of `key`; it swings back to its target.
static func kick(key: Variant, by: float) -> void:
	if not full():
		return
	if not _springs.has(key) or now - _springs[key][3] > FORGOTTEN:
		_springs[key] = [0.0, 0.0, 0.0, now]
	_springs[key][1] += by


## Puts the spring of `key` at `value`, from where it goes on to its target.
static func put(key: Variant, value: float, target := 0.0) -> void:
	_springs[key] = [value, 0.0, target, now]


# --- since when ---

## Seconds since `state` under `key` became what it is, INF if it has been that since it was first seen.
static func since(key: Variant, state: Variant) -> float:
	var s: Variant = _states.get(key)
	if s == null or now - s[2] > FORGOTTEN:
		_states[key] = [state, -INF, now]
		return INF
	if typeof(s[0]) != typeof(state) or s[0] != state:
		s[0] = state
		s[1] = now
	s[2] = now
	return now - s[1]


## Seconds that `key` has been asked for without a break: since what it stands for came up.
static func lasting(key: Variant) -> float:
	var s: Variant = _states.get(key)
	if s == null or now - s[2] > BREAK:
		s = [null, now, now]
		_states[key] = s
	s[2] = now
	return now - s[1]


# --- easings ---

## Fast, then slow: 0 to 1 while `t` goes from 0 to `long`.
static func out(t: float, long := 0.36) -> float:
	return 1.0 - pow(1.0 - clampf(t / long, 0.0, 1.0), 4.0)


## The same for the `i`th of a row that come one after the other.
static func turn(t: float, i: float, long := 0.36, apart := 0.03) -> float:
	return out(t - i * apart, long)


## Slow, fast, slow.
static func through(t: float, long := 0.36) -> float:
	return smoothstep(0.0, 1.0, clampf(t / long, 0.0, 1.0))


## From 0 past 1 and back to it.
static func pop(t: float, long := 0.4) -> float:
	if not full():
		return 1.0
	var k := clampf(t / long, 0.0, 1.0)
	return 1.0 - exp(-7.0 * k) * cos(11.0 * k) if k < 1.0 else 1.0


## The size of what comes up from `least`, swinging into place; at once with less motion, which has fade() for it.
static func grow(least: float, t: float, long := 0.4) -> float:
	return lerpf(least, 1.0, pop(t, long)) if full() else 1.0


## How opaque what came up `t` seconds ago is: all of it, unless the player wants less motion.
static func fade(t: float) -> float:
	return 1.0 if full() else clampf(t / 0.12, 0.0, 1.0)


## Two hops, the second one small: how high, 1 at most.
static func hop(t: float, long := 0.42) -> float:
	if t <= 0.0 or t >= long or not full():
		return 0.0
	var k := t / long
	return sin(PI * k / 0.64) if k < 0.64 else 0.28 * sin(PI * (k - 0.64) / 0.36)
