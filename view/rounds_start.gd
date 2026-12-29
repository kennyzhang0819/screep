extends "res://view/rounds_brief.gd"
## The page of Start: three commanders are on offer (view/offer.gd), each a big card with all there is to read about him,
## and one of them is picked. A double click on a card begins too; 1 to 3 pick one.

const Offer := preload("res://view/offer.gd")

const BETWEEN := 20.0 # cards
const WIDEST := 460.0 # a card
const HEAD := 74.0 # from the top of the title to the cards
const FOOT := 74.0 # from the cards to the bottom of the buttons
const LINE := 24.0
const PAD := 20.0 # from the side of a card to its words
const NAME := 58.0 # from the floor he stands on to the first line about him
const PART := 12.0 # between his rule and his pack
const LEAST := 252.0 # a card's words have this much room, or more if they are longer


func _open() -> void:
	ids = Offer.now()
	picked = ids[0]


func _begin() -> void:
	Offer.renew()
	super()


func _unhandled_input(event: InputEvent) -> void:
	super(event)
	if event is InputEventMouseButton and event.double_click and event.button_index == MOUSE_BUTTON_LEFT:
		if range(ids.size()).any(func(i: int) -> bool: return card_rect(i).has_point(_hover)):
			tap("start")
	elif event is InputEventKey and event.pressed and not event.echo:
		for first: int in [KEY_1, KEY_KP_1]:
			if event.keycode >= first and event.keycode < first + ids.size():
				picked = ids[event.keycode - first]


func _wide() -> float:
	return minf(WIDEST, floorf((screen.size.x - 2.0 * EDGE - (ids.size() - 1) * BETWEEN) / ids.size()))


## The lines about each of them, [his rule, his pack], and how high the most of either are.
func _texts() -> Array:
	return ids.map(func(id: String) -> Array:
		var who: Dictionary = R.COMMANDERS[id]
		return [_lines(says(who), _wide() - 2.0 * PAD), _lines(pack_says(who), _wide() - 2.0 * PAD - SIGN)])


func _most(texts: Array, part: int) -> float:
	return texts.map(func(t: Array) -> int: return t[part].size()).max() * LINE


func _under(texts: Array) -> float:
	return maxf(LEAST, NAME + _most(texts, 0) + PART + _most(texts, 1) + PART)


## Title, cards and buttons stand together in the middle; in a tall window the cards grow only as far as the busts do.
func card_rect(i: int) -> Rect2:
	return _card(i, _under(_texts()))


func _card(i: int, under: float) -> Rect2:
	var size := Vector2(_wide(), minf(screen.size.y - HEAD - FOOT - 32.0, _wide() + under))
	var all := Vector2(ids.size() * (size.x + BETWEEN) - BETWEEN, HEAD + size.y + FOOT)
	var from := screen.get_center() - all / 2.0
	return Rect2(from + Vector2(i * (size.x + BETWEEN), HEAD), size)


func _draw() -> void:
	_hits.clear()
	var texts := _texts()
	var under := _under(texts)
	draw_rect(screen, Ui.BG.darkened(0.25))
	var first := _card(0, under)
	var mid := screen.get_center().x
	Ui.text(self, Vector2(mid, first.position.y - 40.0), "Choose a commander", 2.0, Ui.TEXT)
	for i in ids.size():
		_draw_card(_card(i, under), ids[i], texts[i], under, _most(texts, 0))
	var foot := first.end.y + FOOT - 50.0
	_button(Rect2(mid - 207.0, foot, 274, 50), "Start", "start", true)
	_button(Rect2(mid + 73.0, foot, 134, 50), "Back", "back")


## Himself on his colour, and under him his name, his rule and his pack's.
func _draw_card(r: Rect2, id: String, text: Array, under: float, rule: float) -> void:
	var who: Dictionary = R.COMMANDERS[id]
	var col := Color(who.color)
	var on := id == picked
	var hot := r.has_point(_hover)
	_hits.append([r, "pick:" + id])
	r = Ui.snapped_rect(r)
	if on:
		Ui.box(self, r.grow(2.0 * Ui.P), col.lightened(0.35), 4, Ui.INK, 0, 2)
	Ui.box(self, r, Ui.CARD if on else Ui.BG, 3, Ui.INK if on else col.darkened(0.1) if hot else Ui.INK, 0, 0 if on else 2)
	var stage := Rect2(r.position, Vector2(r.size.x, r.size.y - under)).grow_individual(-Ui.P, -Ui.P, -Ui.P, 0)
	_bands(stage, col, on or hot)
	_bust(who.face, Vector2(stage.get_center().x, stage.end.y - Ui.P), _fit(minf(stage.size.y - 12.0, stage.size.x)), on or hot, stage.grow_individual(0, 0, 0, -Ui.P))
	var at := Vector2(r.position.x + PAD, stage.end.y + 28.0)
	Ui.text(self, at, who.name, 2.0, col.lightened(0.3), HORIZONTAL_ALIGNMENT_LEFT)
	at.y = stage.end.y + NAME + LINE / 2.0
	_write(text[0], at, Ui.TEXT, LINE)
	at.y += rule + PART
	_sign(who, at)
	_write(text[1], at + Vector2(SIGN, 0), col.lightened(0.45), LINE)
