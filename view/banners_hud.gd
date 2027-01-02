extends "res://view/rounds_hud.gd"
## The screen of a run with banners (docs/banners.md): as in rounds, with how many groups one has of those one may have.

const FLAG := ["#.....", "#####.", "######", "#####.", "#.....", "#....."]


## Where the name of the land and its pips are.
func title_rect() -> Rect2:
	var x := roundf(v.screen.get_center().x + (shop_w() / 2.0 if Ui.low else 0.0))
	var wide := maxf(Ui.text_w(v.run.act().name, Ui.HEAD), 84.0) + 12.0
	return Rect2(x - wide / 2.0, v.screen.position.y, wide, 46.0 if Ui.low else 62.0)


func _draw_score(x: float, off := 0.0) -> void:
	super(x, off)
	if v.phase != "build":
		return
	var has: int = v.run.houses.size()
	var full: bool = has >= v.Banners.GROUPS
	if Motion.since("groups", has) == 0.0:
		Motion.kick("groups", 5.0)
	var at := Ui.snap(Vector2(shop_rect().end.x + 16.0, v.screen.position.y + (8.0 if Ui.low else 16.0) - Motion.to("groups", 0.0)))
	for layer in 2:
		for y in FLAG.size():
			for i in FLAG[y].length():
				if FLAG[y][i] == "#":
					var r := Rect2(at + Vector2(i, y) * 3.0, Vector2(3, 3))
					v.ui.draw_rect(Ui.snapped_rect(r.grow(2.0) if layer == 0 else r), Ui.INK if layer == 0 else DAY if full else Ui.TEXT)
	Ui.float_text(v.ui, at + Vector2(28, 9), "%d/%d" % [has, v.Banners.GROUPS], Ui.HEAD if not Ui.low else Ui.BODY, DAY if full else Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT)


## A hero's rule may be another one here.
func _says_who(who: Dictionary) -> String:
	return super(v.Banners.of(who))
