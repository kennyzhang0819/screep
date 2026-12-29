extends RefCounted
## What is only so in a browser (docs/web.md): the build that is on, and what of the window is under a phone's notch or home bar,
## for view/fit.gd, which keeps buttons and text off it.
## Everywhere else all of this is nothing.

static var edges := Rect2(0, 0, 1, 1) # the part of the window that is free, in shares of it


static func on() -> bool:
	return OS.has_feature("web")


## The commit and the day this was built from, nothing outside a browser.
static func build() -> String:
	return ProjectSettings.get_setting("application/config/version", "") if on() else ""


## Asks the page (tools/web/shell.html) what is free. It changes as the phone is turned.
static func look() -> void:
	var got: Variant = JSON.parse_string(str(JavaScriptBridge.eval("window.screepEdges ? screepEdges() : '[]'", true)))
	if got is Array and got.size() == 4:
		edges = Rect2(got[0], got[1], got[2], got[3])


## The colour of the page round the game, where a browser leaves some of it.
static func tint(col: Color) -> void:
	if on():
		JavaScriptBridge.eval("window.screepTint && screepTint('#%s')" % col.to_html(false), true)


## Milliseconds the page has been at work for the game since it was opened with ?perf.
static func work() -> float:
	return float(JavaScriptBridge.eval("window.screepWork || 0", true)) if on() else 0.0


## How the page lies on the screen, in points.
static func page() -> String:
	return str(JavaScriptBridge.eval("window.screepPage ? screepPage() : ''", true)) if on() else ""


## The page takes its loading bar away.
static func ready() -> void:
	JavaScriptBridge.eval("window.screepReady && screepReady()", true)
