extends "res://view/rounds_brief.gd"
## The page of Start: a row of packs over the row of commanders on offer (view/offer.gd), and one is picked out of each. Both are the same kind of
## card: a picture, a name and a few words; the rest is a tooltip. A click picks, and so do Q W E for the packs, 1 2 3 for the commanders,
## and the arrow keys for the row one is in. A double click on a commander begins.

const Offer := preload("res://view/offer.gd")

const BETWEEN := 20.0 # cards
const WIDEST := 470.0 # a card
const HEAD := 36.0 # over each row, for its name
const ROWS := 12.0 # from the upper row to the name of the lower
const FOOT := 68.0 # from the cards to the bottom of the buttons
const RIM := 12.0 # least room over and under it all
const PAD := 18.0 # from the side of a card to its words
const NAME := 41.0 # from the picture to the first line under the name
const LINE := 21.0
const TOLD := 17 # the size of the words
const WAIT := 0.45 # seconds the pointer rests on a card before the rest is told
const LIFT := 6.0
## The same on a phone, where there is little height.
const LOW := {"edge": 14.0, "between": 12.0, "head": 27.0, "rows": 4.0, "rim": 4.0, "pad": 14.0, "name": 36.0, "line": 18.0, "told": 15}

var packs: Array = R.PACKS.keys().slice(0, Offer.MANY)
var pack := ""
var _row := 1 # the one the arrow keys go along: 0 packs, 1 commanders
var _by_keys := false # they were used last, so the name of the other row is dim


func _open() -> void:
	ids = Offer.now()
	picked = ids[0]
	var cfg := ConfigFile.new()
	cfg.load(path)
	pack = str(cfg.get_value("last", "pack", ""))
	if not pack in packs:
		pack = packs[0]


func _unhandled_input(event: InputEvent) -> void:
	super(event)
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed and (event.double_click or Hand.twice):
		if range(ids.size()).any(func(i: int) -> bool: return card_rect(i).has_point(_hover)):
			tap("start")
	elif event is InputEventKey and event.pressed and not event.echo:
		for first: int in [KEY_1, KEY_KP_1]:
			if event.keycode >= first and event.keycode < first + ids.size():
				tap("pick:" + ids[event.keycode - first])
		# By their place on the keyboard: they are a row there too.
		var at := [KEY_Q, KEY_W, KEY_E].find(event.physical_keycode if event.physical_keycode != 0 else event.keycode)
		if at >= 0 and at < packs.size():
			tap("pack:" + packs[at])


func tap(action: String) -> void:
	_by_keys = false
	if action.begins_with("pack:"):
		Sound.tap(action)
		if action.get_slice(":", 1) in packs:
			pack = action.get_slice(":", 1)
			_row = 0
		return
	if action.begins_with("pick:"):
		_row = 1
	super(action)


## Along the row, or from one to the other.
func _step(by: int) -> void:
	_by_keys = true
	if absi(by) == ACROSS:
		_row = int(by > 0)
	elif _row == 0:
		Sound.play("pick")
		pack = packs[posmod(packs.find(pack) + by, packs.size())]
	else:
		super(by)


func _chosen() -> String:
	return pack


# --- where all of it is ---

func _of(what: String) -> float:
	return (Ui.thick() + 8.0 if what == "foot" else LOW[what]) if Ui.low else {"edge": EDGE, "between": BETWEEN, "head": HEAD, "rows": ROWS, "foot": FOOT, "rim": RIM, "pad": PAD, "name": NAME, "line": LINE, "told": TOLD}[what]


func _wide() -> float:
	return minf(WIDEST, floorf((screen.size.x - 2.0 * _of("edge") - (ids.size() - 1) * _of("between")) / ids.size()))


## The few words of each card, [packs, commanders].
func _texts() -> Array:
	var room := _wide() - 2.0 * _of("pad")
	return [packs.map(func(id: String) -> Array: return _brief(Words.fill(R.PACKS[id].blurb, R.PACKS[id]), room)),
		ids.map(func(id: String) -> Array: return _brief(Words.fill(R.COMMANDERS[id].blurb, R.COMMANDERS[id]), room))]


func _brief(text: String, room: float) -> Array:
	return Ui.lines_of(text, room, int(_of("told")))


## How much of every card is under its picture.
func _under() -> float:
	var most := 1
	for row: Array in _texts():
		for lines: Array in row:
			most = maxi(most, lines.size())
	return _of("name") + most * _of("line") + 9.0


## Both rows and the buttons stand together in the middle; in a tall window the pictures grow until they are square.
func _place(row: int, i: int, n: int) -> Rect2:
	var wide := _wide()
	var high := floorf(minf((screen.size.y - 2.0 * _of("rim") - 2.0 * _of("head") - _of("rows") - _of("foot")) / 2.0, wide + _under()))
	var all := 2.0 * (_of("head") + high) + _of("rows") + _of("foot")
	var from := Vector2(screen.get_center().x - (n * (wide + _of("between")) - _of("between")) / 2.0, floorf(screen.get_center().y - all / 2.0) + _of("head"))
	return Rect2(from + Vector2(i * (wide + _of("between")), row * (high + _of("rows") + _of("head"))), Vector2(wide, high))


func pack_rect(i: int) -> Rect2:
	return _place(0, i, packs.size())


func card_rect(i: int) -> Rect2:
	return _place(1, i, ids.size())


# --- drawing ---

func _draw() -> void:
	_hits.clear()
	_tip = []
	Words.who = R.COMMANDERS[picked]
	Ui.ground(self, screen, Ui.BG.darkened(0.25))
	var texts := _texts()
	var under := _under()
	for row in 2:
		var list: Array = [packs, ids][row]
		var first := _place(row, 0, list.size())
		_part(row * 2.5)
		Ui.text(self, Vector2(first.position.x + 2.0, first.position.y - _of("head") / 2.0 - (1.0 if Ui.low else 3.0)), ["Pack", "Commander"][row], Ui.BODY if Ui.low else Ui.HEAD, Ui.FAINT if _by_keys and row != _row else Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
		Ui.pop(self)
		for i in list.size():
			_part(row * 2.5 + 0.5 + (i if way > 0.0 else list.size() - 1 - i), 560.0)
			if row == 0:
				_draw_pack(_place(row, i, list.size()), list[i], texts[row][i], under)
			else:
				_draw_who(_place(row, i, list.size()), list[i], texts[row][i], under)
			Ui.pop(self)
	var mid := screen.get_center().x
	var foot := card_rect(0).end.y + _of("foot") - (Ui.thick() + 1.0 if Ui.low else 50.0)
	_part(6.5)
	var high := Ui.thick() if Ui.low else 50.0
	_button(Rect2(mid - 207.0, foot, 274, high), "Start", "start", true)
	_button(Rect2(mid + 69.0, foot, 138, high), "Back", "back")
	Ui.pop(self)
	if not _tip.is_empty() and Hand.tells() and Motion.lasting("tip " + _tip[1]) > WAIT:
		Ui.tip(self, screen, _tip[0], _tip[1], _tip[2])


func _draw_pack(r: Rect2, id: String, text: Array, under: float) -> void:
	var what: Dictionary = R.PACKS[id]
	_draw_card(r, "pack:" + id, id == pack, PackArt.color(id), what.name, text, under, Words.fill(what.rule, what), func(stage: Rect2, lit: bool, aside: float, since: float) -> void:
		PackArt.draw(self, id, stage, lit, _time, aside, since))


func _draw_who(r: Rect2, id: String, text: Array, under: float) -> void:
	var who: Dictionary = R.COMMANDERS[id]
	var col := Color(who.color)
	_draw_card(r, "pick:" + id, id == picked, col, who.name, text, under, says(who), func(stage: Rect2, lit: bool, aside: float, since: float) -> void:
		Ui.stage(self, stage, col, lit)
		var foot := Vector2(stage.get_center().x + aside * 3.0, stage.end.y - Ui.P - 10.0 * Motion.hop(since))
		_bust(who.face, foot, _fit(minf(stage.size.y - 6.0, stage.size.x - 70.0)), lit, stage.grow_individual(0, 0, 0, -Ui.P)))


## A card of either row: its picture, its name and a few words, and `more` for whoever rests on it.
func _draw_card(r: Rect2, action: String, on: bool, col: Color, title: String, text: Array, under: float, more: String, paint: Callable) -> void:
	var hot := r.has_point(_hover)
	_hits.append([r, action])
	if hot:
		_tip = [r, title, more]
	var felt := Ui.card(self, r, col, on, hot, LIFT)
	r = Ui.snapped_rect(r)
	var stage := Rect2(r.position, Vector2(r.size.x, r.size.y - under)).grow_individual(-4, -4, -4, 0)
	var aside := clampf((_hover.x - r.get_center().x) / r.size.x * 2.0, -1.0, 1.0) * felt.x * Motion.amount() if hot else 0.0
	paint.call(stage, on or hot, aside, Motion.since(action, on) if on else INF)
	var at := Vector2(r.position.x + _of("pad"), stage.end.y + 21.0)
	Ui.text(self, at, title, Ui.HEAD, col.lightened(0.45) if on or hot else col.lightened(0.15), HORIZONTAL_ALIGNMENT_LEFT)
	at.y = stage.end.y + _of("name") + _of("line") / 2.0 - 2.0
	for l: String in text:
		Ui.prose(self, at, l, Ui.TEXT if on or hot else Ui.MUTED, int(_of("told")))
		at.y += _of("line")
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
