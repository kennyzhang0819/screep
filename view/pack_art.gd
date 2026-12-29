extends RefCounted
## The sign of the pack a hero plays, and a line about it. View only.

const Ui := preload("res://view/ui.gd")
const Sprites := preload("res://view/sprites.gd")
const Words := preload("res://view/words.gd")
const R := preload("res://sim/rounds_defs.gd")


## Which pack `who` plays, and what is special about it.
static func says(who: Dictionary) -> String:
	if not who.has("pack"):
		return ""
	var pack: Dictionary = R.PACKS[who.pack]
	return "%s: %s" % [pack.name, Words.fill(pack.rule, pack)]


## The sign of the pack `who` plays, as big as fits in `room`, its left end and its middle at `at`.
static func sign(ci: CanvasItem, who: Dictionary, at: Vector2, room := 22.0) -> void:
	if not who.has("pack"):
		return
	var pic := Sprites.pixel(R.PACKS[who.pack].icon)
	var s := Sprites.screen_scale(ci)
	var size := Vector2(pic.get_size()) * maxf(1.0, floorf(room * s / pic.get_width())) / s
	ci.draw_texture_rect(pic, Rect2((Vector2(at.x, at.y - size.y / 2.0) * s).round() / s, size), false)
