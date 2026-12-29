extends RefCounted
## What is only so in a browser (docs/web.md): the build that is on, and what of the window is under a phone's notch or home bar.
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


## The page takes its loading bar away.
static func ready() -> void:
	JavaScriptBridge.eval("window.screepReady && screepReady()", true)


## The window round its free part.
static func whole(free: Rect2) -> Rect2:
	var all := free.size / edges.size
	return Rect2(free.position - edges.position * all, all)


## What of the window buttons and text may be on.
static func free_part(of: Viewport) -> Rect2:
	var all := of.get_visible_rect()
	return Rect2(all.position + edges.position * all.size, edges.size * all.size)
