extends RefCounted
## The land of a match on screen: the picture tools/maps/ painted, and a small one for the minimap.

const Rich := preload("res://view/rich.gd")

const VOID := Color("11100f") # what lies beyond it, as the void in tools/maps/terrain.py

var deck: Texture2D
var mini: Texture2D
var pad := 0 # tiles of surroundings painted round the map


func open(plan: Dictionary) -> void:
	deck = Rich._load("maps/%s.png" % plan.map)
	mini = Rich._load("maps/%s_mini.png" % plan.map)
	pad = int(plan.pad)


## Draws the land, whose picture is `at` in board units, and what is round it.
func draw(ci: CanvasItem, at: Rect2) -> void:
	ci.draw_rect(at.grow(4000.0), VOID)
	if deck != null:
		ci.draw_texture_rect(deck, at, false)
