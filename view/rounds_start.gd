extends "res://view/rounds_brief.gd"
## The page of Start: the three heroes on offer (view/offer.gd), of whom one is picked. A card is his picture, his name, a few words about his rule,
## and the sign and some units of his pack; the rest is a tooltip. A click picks, and so do 1 2 3 and the arrow keys. A double click begins.

const BETWEEN := 20.0 # cards
const WIDEST := 470.0 # a card
const HEAD := 46.0 # over the cards, for the line there
const FOOT := 68.0 # from the cards to the bottom of the buttons
const RIM := 14.0 # least room over and under it all
const PAD := 18.0 # from the side of a card to its words
const NAME := 41.0 # from the picture to the first line under the name
const LINE := 21.0
const TOLD := 17 # the size of the words
const TROOP := 132.0 # the picture of his pack
const PACK := 30.0 # over it, for its sign and name
const WAIT := 0.45 # seconds the pointer rests on a card before the rest is told
const LIFT := 6.0
## The same on a phone, where there is little height.
const LOW := {"edge": 14.0, "between": 12.0, "head": 36.0, "rim": 4.0, "pad": 14.0, "name": 36.0, "line": 18.0, "told": 15, "troop": 92.0, "pack": 24.0}


func _open() -> void:
	ids = Offer.now()
	picked = ids[0]


func _unhandled_input(event: InputEvent) -> void:
	super(event)
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed and (event.double_click or Hand.twice):
		if range(ids.size()).any(func(i: int) -> bool: return card_rect(i).has_point(_hover)):
			tap("start")
	elif event is InputEventKey and event.pressed and not event.echo:
		for first: int in [KEY_1, KEY_KP_1]:
			if event.keycode >= first and event.keycode < first + ids.size():
				tap("pick:" + ids[event.keycode - first])


# --- where all of it is ---

func _of(what: String) -> float:
	return (Ui.thick() + 8.0 if what == "foot" else LOW[what]) if Ui.low else {"edge": EDGE, "between": BETWEEN, "head": HEAD, "foot": FOOT, "rim": RIM, "pad": PAD, "name": NAME, "line": LINE, "told": TOLD, "troop": TROOP, "pack": PACK}[what]


func _wide() -> float:
	return minf(WIDEST, floorf((screen.size.x - 2.0 * _of("edge") - (ids.size() - 1) * _of("between")) / ids.size()))


## The few words of each card.
func _texts() -> Array:
	return ids.map(func(id: String) -> Array: return Ui.lines_of(Words.fill(R.COMMANDERS[id].blurb, R.COMMANDERS[id]), _wide() - 2.0 * _of("pad"), int(_of("told"))))


## How much of every card is under his picture.
func _under() -> float:
	var most: int = _texts().reduce(func(m: int, lines: Array) -> int: return maxi(m, lines.size()), 1)
	return _of("name") + most * _of("line") + 9.0 + _of("pack") + _of("troop")


## The cards and the buttons stand together in the middle; in a tall window the pictures grow until they are square.
func card_rect(i: int) -> Rect2:
	var wide := _wide()
	var high := floorf(minf(screen.size.y - 2.0 * _of("rim") - _of("head") - _of("foot"), wide + _under()))
	var all := _of("head") + high + _of("foot")
	var from := Vector2(screen.get_center().x - (ids.size() * (wide + _of("between")) - _of("between")) / 2.0, floorf(screen.get_center().y - all / 2.0) + _of("head"))
	return Rect2(from + Vector2(i * (wide + _of("between")), 0), Vector2(wide, high))


# --- drawing ---

func _draw() -> void:
	_hits.clear()
	_tip = []
	Words.who = R.COMMANDERS[picked]
	Ui.ground(self, screen, Ui.BG.darkened(0.25))
	var texts := _texts()
	var under := _under()
	var first := card_rect(0)
	_part(0.0)
	Ui.text(self, Vector2(first.position.x + 2.0, first.position.y - _of("head") / 2.0 - (1.0 if Ui.low else 3.0)), "Choose a hero", Ui.HEAD if Ui.low else 2.0, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	Ui.pop(self)
	for i in ids.size():
		_part(0.5 + (i if way > 0.0 else ids.size() - 1 - i), 560.0)
		_draw_card(card_rect(i), ids[i], texts[i], under)
		Ui.pop(self)
	var mid := screen.get_center().x
	var high := Ui.thick() if Ui.low else 50.0
	var foot := first.end.y + _of("foot") - (high + 1.0 if Ui.low else high)
	_part(4.0)
	_button(Rect2(mid - 207.0, foot, 274, high), "Start", "start", true)
	_button(Rect2(mid + 69.0, foot, 138, high), "Back", "back")
	Ui.pop(self)
	if not _tip.is_empty() and Hand.tells() and Motion.lasting("tip " + _tip[1]) > WAIT:
		Ui.tip(self, screen, _tip[0], _tip[1], _tip[2])


## His picture, his name and a few words, and some of his pack under its sign.
func _draw_card(r: Rect2, id: String, text: Array, under: float) -> void:
	var who: Dictionary = R.COMMANDERS[id]
	var col := Color(who.color)
	var action := "pick:" + id
	var on := id == picked
	var hot := r.has_point(_hover)
	_hits.append([r, action])
	if hot:
		_tip = [r, who.name, "%s\n%s" % [says(who), PackArt.says(who)]]
	var felt := Ui.card(self, r, col, on, hot, LIFT)
	r = Ui.snapped_rect(r)
	var lit := on or hot
	var stage := Rect2(r.position, Vector2(r.size.x, r.size.y - under)).grow_individual(-4, -4, -4, 0)
	var aside := clampf((_hover.x - r.get_center().x) / r.size.x * 2.0, -1.0, 1.0) * felt.x * Motion.amount() if hot else 0.0
	var since := Motion.since(action, on) if on else INF
	Ui.stage(self, stage, col, lit)
	_bust(who.face, Vector2(stage.get_center().x + aside * 3.0, stage.end.y - Ui.P - 10.0 * Motion.hop(since)), _fit(minf(stage.size.y - 6.0, stage.size.x - 70.0)), lit, stage.grow_individual(0, 0, 0, -Ui.P))
	var at := Vector2(r.position.x + _of("pad"), stage.end.y + 21.0)
	Ui.text(self, at, who.name, Ui.HEAD, col.lightened(0.45) if lit else col.lightened(0.15), HORIZONTAL_ALIGNMENT_LEFT)
	at.y = stage.end.y + _of("name") + _of("line") / 2.0 - 2.0
	for l: String in text:
		Ui.prose(self, at, l, Ui.TEXT if lit else Ui.MUTED, int(_of("told")))
		at.y += _of("line")
	var troop := Rect2(r.position.x + 4.0, r.end.y - _of("troop"), r.size.x - 8.0, _of("troop") - 4.0)
	at.y = troop.position.y - _of("pack") / 2.0
	PackArt.sign(self, who, at)
	Ui.text(self, at + Vector2(SIGN, 0), R.PACKS[who.pack].name, Ui.BODY, PackArt.color(who.pack).lightened(0.45 if lit else 0.2), HORIZONTAL_ALIGNMENT_LEFT)
	PackArt.draw(self, who, troop, lit, _time, aside, since)
	if id == _loved:
		PackArt.heart(self, stage.position + Vector2(26.0, 24.0), true, 2)
	if on:
		_tick(stage.position + Vector2(stage.size.x - 24.0, 24.0), col.lightened(0.35), Motion.since(action, on))
	Ui.pop(self)


## The mark of the one that is picked.
func _tick(at: Vector2, col: Color, since: float) -> void:
	Ui.swell(self, at, Vector2.ONE * Motion.grow(0.4, since))
	var p := Ui.P
	Ui.box(self, Rect2(at - Vector2(7, 7) * p, Vector2(14, 14) * p), col, 2, Ui.INK, 1)
	for c: Vector2 in [Vector2(-4, 0), Vector2(-3, 1), Vector2(-2, 2), Vector2(-1, 1), Vector2(0, 0), Vector2(1, -1), Vector2(2, -2), Vector2(3, -3)]:
		draw_rect(Ui.snapped_rect(Rect2(at + (c - Vector2(0, 1)) * p, Vector2(1, 2) * p)), Ui.INK)
	Ui.pop(self)
