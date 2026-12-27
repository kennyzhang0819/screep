extends RefCounted
## The land of a match on screen: the picture tools/maps/ painted, and a small one for the minimap.

const Rich := preload("res://view/rich.gd")

const VOID := Color("11100f") # as the void in tools/maps/terrain.py

var deck: Texture2D
var mini: Texture2D
var pad := 0 # tiles of surroundings painted round the map
var void_col := VOID # and what lies beyond them


## `look` is another picture of the same ground.
func open(plan: Dictionary, look := "", beyond := VOID) -> void:
	deck = Rich._load("maps/%s.png" % (look if look != "" else plan.map))
	mini = Rich._load("maps/%s_mini.png" % plan.map)
	pad = int(plan.pad)
	void_col = beyond
