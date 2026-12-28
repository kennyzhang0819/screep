extends RefCounted
## The land of a match on screen: the picture tools/maps/ painted, and a small one for the minimap.

const Rich := preload("res://view/rich.gd")

const T := preload("res://view/pix.gd").T
const REACH := 24000.0 # board units drawn past the picture: more than a window ten times as wide as high shows, from the end of the land and zoomed all the way out
const VOID := Color("11100f") # as the void in tools/maps/terrain.py

var deck: Texture2D
var far: Texture2D # what goes on round the picture for ever; it repeats, and the picture's own edge is a piece of it
var mini: Texture2D
var pad := 0 # tiles of surroundings painted round the map
var void_col := VOID # and what lies beyond them


## `look` is another picture of the same ground.
func open(plan: Dictionary, look := "", beyond := VOID) -> void:
	deck = Rich._load("maps/%s.png" % (look if look != "" else plan.map))
	far = Rich._load("maps/%s_far.png" % look) if look != "" else null
	mini = Rich._load("maps/%s_mini.png" % plan.map)
	pad = int(plan.pad)
	void_col = beyond


## All that is drawn round a picture that is `at` in board units: whole repeats, so that they fit it.
func around(at: Rect2) -> Rect2:
	var step := far.get_size() * T
	var n := (Vector2.ONE * REACH / step).ceil()
	return Rect2(at.position - n * step, (n * 2.0 + Vector2.ONE * 2.0) * step)


## Draws the land, whose picture is `at` in board units, and what is round it.
func draw(ci: CanvasItem, at: Rect2) -> void:
	if far == null:
		ci.draw_rect(at.grow(4000.0), void_col)
	else:
		# One quad: the card repeats the texture and cuts off what no window shows.
		var all := around(at)
		ci.draw_set_transform(all.position, 0.0, Vector2.ONE * T)
		ci.draw_texture_rect(far, Rect2(Vector2.ZERO, all.size / T), true)
		ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	if deck != null:
		ci.draw_texture_rect(deck, at, false)
