extends RefCounted
## How big the HUD is on this screen and what of the screen is free: on a phone everything is drawn bigger, in a layout that is less high (`low`), and
## keeps clear of the notch and the home bar. Windows of a computer stay as they are. docs/motion.md, Touch.

const Ui := preload("res://view/ui.gd")

const BASE := Vector2i(1280, 720)
const PHONE := 560.0 # points: a screen less high than this is a phone's
const DENSE := 1.3 # HUD units to a point there, so that 44 points are 57 units
const LEAST := Vector2(942, 480) # HUD units the low layout needs between the margins

static var points := Vector2.ZERO # the screen in points, for tests and pictures; nothing asks the machine
static var given: Variant = null # the margins in points, [left, top, right, bottom], for a shell that knows them; null asks the machine
static var _was: Array = []
static var _web: Array = []
static var _looked := Vector2i.ZERO


## Sizes the HUD for `window`; to be called in every frame, for it costs nothing until something has changed.
static func apply(window: Window) -> void:
	if window.size.x < 1 or window.size.y < 1 or OS.has_feature("pc") and points == Vector2.ZERO:
		return
	var size := points if points != Vector2.ZERO else Vector2(window.size) / maxf(1.0, DisplayServer.screen_get_scale())
	var edges := margins(window, size)
	if [size, edges] == _was:
		return
	_was = [size, edges]
	var free := size - Vector2(edges[0] + edges[2], edges[1] + edges[3])
	Ui.low = size.y < PHONE and size.x > size.y
	var unit := 1.0 # points to a HUD unit
	if Ui.low:
		unit = 1.0 / maxf(DENSE, maxf(LEAST.x / free.x, LEAST.y / free.y))
		window.content_scale_size = Vector2i((size / unit).round())
	else:
		unit = minf(size.x / BASE.x, size.y / BASE.y)
		window.content_scale_size = BASE
	Ui.point = 1.0 / unit
	Ui.bleed = edges.map(func(e: float) -> float: return ceilf(e / unit))


## Back to how a computer has it.
static func reset(window: Window) -> void:
	points = Vector2.ZERO
	given = null
	_was = []
	Ui.low = false
	Ui.point = 1.0
	Ui.bleed = [0.0, 0.0, 0.0, 0.0]
	window.content_scale_size = BASE


## What of the screen is under a notch or a home bar, in points: [left, top, right, bottom].
static func margins(window: Window, size: Vector2) -> Array:
	if given != null:
		return given
	if OS.has_feature("web"):
		if _looked != window.size: # asking the page is slow
			_looked = window.size
			_web = _of_page()
		return _web
	if not OS.has_feature("mobile"):
		return [0.0, 0.0, 0.0, 0.0]
	var safe := Rect2(DisplayServer.get_display_safe_area())
	var scale := size.y / window.size.y
	return [safe.position.x, safe.position.y, window.size.x - safe.end.x, window.size.y - safe.end.y].map(func(e: float) -> float: return maxf(0.0, e * scale))


## The page has to say viewport-fit=cover, or the browser keeps the game out of these by itself and they are all 0.
const ASK := """(function () {
	var d = document.createElement('div');
	d.style.cssText = 'position:fixed;visibility:hidden;padding:env(safe-area-inset-top,0px) env(safe-area-inset-right,0px) env(safe-area-inset-bottom,0px) env(safe-area-inset-left,0px)';
	document.body.appendChild(d);
	var s = getComputedStyle(d);
	var out = [s.paddingLeft, s.paddingTop, s.paddingRight, s.paddingBottom].map(parseFloat).join(',');
	d.remove();
	return out;
})()"""


static func _of_page() -> Array:
	var said := str(Engine.get_singleton("JavaScriptBridge").eval(ASK)) if Engine.has_singleton("JavaScriptBridge") else ""
	var out := Array(said.split(",")).map(func(s: String) -> float: return maxf(0.0, s.to_float()))
	return out if out.size() == 4 else [0.0, 0.0, 0.0, 0.0]
