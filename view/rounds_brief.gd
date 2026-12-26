extends Node2D
## The page before a run of rounds, laid out like StarCraft II's co-op menu: every commander's face and nothing else. A
## click on one moves the faces to the side and opens the rest about him: his base and himself, the rule he bends, the
## houses everybody shares, and Start. Hovering a picture says what it is.

const Ui := preload("res://view/ui.gd")
const Rich := preload("res://view/rich.gd")
const Sprites := preload("res://view/sprites.gd")
const Words := preload("res://view/words.gd")
const D := preload("res://sim/squad_defs.gd")
const R := preload("res://sim/rounds_defs.gd")

signal start(commander: String, game_seed: int)
signal back

const EDGE := 40.0 # from the edges of the screen
const ACROSS := 6 # faces in a row while nobody is picked
const BIG := 168.0 # and how big they are
const APART := 60.0 # between two rows of them, for the names
const BESIDE := 3 # in a row beside the details
const SMALL := 134.0
const TOP := 80.0 # where the details begin
const STAGE := 290.0
const MOST := 6.0 # HUD units to an art pixel, or the small ones are all blocks
const OPENING := 0.24 # seconds the faces take to move aside

var ids: Array = R.COMMANDERS.keys()
var picked := "" # nobody yet
var _open := 0.0 # 0 only faces, 1 the details beside them
var _tip := []
var screen := Rect2()
var _hover := Vector2(-99, -99)
var _hits: Array = []
var _time := 0.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	screen = get_viewport().get_visible_rect()
	_open = 1.0 if picked != "" else 0.0


func _process(delta: float) -> void:
	_time += delta
	_open = move_toward(_open, 1.0 if picked != "" else 0.0, delta / OPENING)
	screen = get_viewport().get_visible_rect()
	Ui.fit(get_viewport().get_final_transform().get_scale().x)
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_hover = get_global_transform_with_canvas().affine_inverse() * event.position
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			for i in range(_hits.size() - 1, -1, -1):
				if _hits[i][0].has_point(_hover):
					tap(_hits[i][1])
					return
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE:
				tap("back")
			KEY_ENTER, KEY_KP_ENTER:
				tap("start")
			KEY_LEFT:
				_step(-1)
			KEY_RIGHT:
				_step(1)
			KEY_UP:
				_step(-_columns())
			KEY_DOWN:
				_step(_columns())


func _button(r: Rect2, label: String, action: String, main := false) -> void:
	Ui.button(self, r, label, main, r.has_point(_hover))
	_hits.append([r, action])


func _size(kind: String) -> float:
	return float(Rich._info[Rich.art(kind)].n)


func _columns() -> int:
	return BESIDE if picked != "" else ACROSS


func _step(by: int) -> void:
	picked = ids[posmod(ids.find(picked) + by, ids.size())] if picked != "" else ids[0]


func tap(action: String) -> void:
	if action.begins_with("pick:"):
		picked = action.get_slice(":", 1)
	elif action == "start" and picked != "":
		start.emit(picked, randi() % 1000000000 + 1)
	elif action == "back":
		back.emit()


## Where a commander's face is, on its way between the middle of the page and the side.
func face_rect(i: int) -> Rect2:
	var rows := ceili(ids.size() / float(ACROSS))
	var first := screen.get_center() - Vector2(ACROSS * BIG + (ACROSS - 1) * 24.0, rows * BIG + (rows - 1) * APART) / 2.0 + Vector2(0, 10)
	var alone := first + Vector2(i % ACROSS, i / ACROSS) * Vector2(BIG + 24.0, BIG + APART)
	var aside := screen.position + Vector2(EDGE, TOP) + Vector2(i % BESIDE, i / BESIDE) * (SMALL + 6.0)
	var k := ease(_open, 0.4) if _open < 1.0 else 1.0
	return Rect2(alone.lerp(aside, k), Vector2.ONE * lerpf(BIG, SMALL, k))


func _draw() -> void:
	_hits.clear()
	_tip = []
	draw_rect(screen, Ui.BG.darkened(0.25))
	Ui.text(self, Vector2(screen.get_center().x, screen.position.y + 42), "Choose a commander", 2.0, Ui.TEXT)
	for i in ids.size():
		_draw_face(face_rect(i), ids[i])
	if picked != "" and _open > 0.4:
		var x := screen.position.x + EDGE + BESIDE * (SMALL + 6.0) + 20.0
		_draw_about(Rect2(x + (1.0 - _open) * 80.0, screen.position.y + TOP, screen.end.x - EDGE - x, screen.size.y - TOP - 26.0), R.COMMANDERS[picked])
	_button(Rect2(screen.position.x + EDGE, screen.end.y - 72, 120, 46), "Back", "back")
	if not _tip.is_empty():
		Ui.tip(self, screen, _tip[0], _tip[1], _tip[2])


## A commander in a frame of his colour. The one that is picked, or under the pointer, stands out.
func _draw_face(r: Rect2, id: String) -> void:
	var who: Dictionary = R.COMMANDERS[id]
	var col := Color(who.color)
	var on := id == picked
	var hot := r.has_point(_hover)
	_hits.append([r, "pick:" + id])
	if on or hot:
		r = r.grow(3)
	Ui.box(self, r, col.darkened(0.74), 3, col.lightened(0.2) if on else col.darkened(0.25) if hot else Ui.INK, 0, 4 if on or hot else 2)
	var foot := Vector2(r.get_center().x, r.end.y - Ui.P)
	var k := _fit(64.0, r.size.x - 6.0)
	for step: Array in [[29.0, 0.64], [21.0, 0.54]]:
		var c := foot - Vector2(0, 34.0 * k)
		for j in range(-int(step[0]), int(step[0]) + 1):
			var half := floorf(sqrt(step[0] * step[0] - j * j)) * k
			if c.y + j * k > r.position.y + Ui.P and c.y + (j + 1) * k <= foot.y:
				draw_rect(Rect2(c.x - half, c.y + j * k, half * 2.0, k), col.darkened(step[1]))
	_stand(who.face, foot, r.size.x - 6.0, on or hot, r.grow(-Ui.P))
	if _open < 0.5:
		Ui.text(self, Vector2(r.get_center().x, r.end.y + 20), who.name, Ui.BODY, col.lightened(0.3) if hot else Ui.TEXT)
	elif hot and not on:
		_tip = [r, who.name, Words.fill(who.rule, who)]


## The most HUD units to an art pixel at which `n` of them fit into `room`, whole screen pixels.
func _fit(n: float, room: float) -> float:
	var s := Sprites.screen_scale(self)
	return maxf(1.0, floorf(room * s / n)) / s


## A face or a body as large as `room` lets it be, its foot at `foot` and nothing of it outside `frame`. A bust stands on
## the frame, a body a little over it.
func _stand(kind: String, foot: Vector2, room: float, lively: bool, frame: Rect2) -> void:
	if not Rich.has(kind):
		return
	var bust := kind.begins_with("face_")
	var n := _size(kind)
	var k := _fit(n, room) if bust else minf(MOST, _fit(Rich.still(kind).get_width(), room - 12.0))
	var clip := "walk" if lively and not bust and Rich.count(kind, "walk") > 0 else "idle"
	_actor(kind, clip, int(_time * 8.0) if lively else 0, foot - Vector2(0, n / 2.0 * k + (0.0 if bust else 8.0)), k, frame)


func _draw_about(r: Rect2, who: Dictionary) -> void:
	Ui.panel(self, r)
	var col := Color(who.color).lightened(0.25)
	var stage := Ui.snapped_rect(Rect2(r.position + Vector2(10, 10), Vector2(r.size.x - 20, STAGE)))
	_draw_stage(stage, who)
	var x := r.position.x + 24
	var y := stage.end.y + 32
	var half := r.size.x * 0.44
	Ui.text(self, Vector2(x, y), who.name, 2.0, col, HORIZONTAL_ALIGNMENT_LEFT)
	Ui.text(self, Vector2(x, y + 28), who.bends, Ui.TINY, Ui.FAINT, HORIZONTAL_ALIGNMENT_LEFT)
	var lines := Ui.lines_of(Words.fill(who.rule, who), half - 40)
	for i in lines.size():
		Ui.prose(self, Vector2(x, y + 58 + i * 20), lines[i], Ui.TEXT)
	# Whom the houses of the shop send, the same for everybody, a row to a tier.
	var at := Vector2(r.position.x + half + 8, y - 8)
	Ui.text(self, at, "Shared houses", Ui.TINY, Ui.FAINT, HORIZONTAL_ALIGNMENT_LEFT)
	var row := 0
	for tier: int in R.PRICE:
		var kinds: Array = R.HOUSES.keys().filter(func(k: String) -> bool: return R.HOUSES[k].tier == tier)
		for i in kinds.size():
			if i > 0 and i % 12 == 0:
				row += 1
			_cell(Rect2(at + Vector2(i % 12 * 33, 14 + row * 38), Vector2.ONE * 32), kinds[i], "Tier %d. %s" % [tier, Words.desc(kinds[i])])
		row += 1
	_button(Rect2(r.end.x - 240, r.end.y - 64, 220, 50), "Start", "start", true)


func _cell(r: Rect2, kind: String, text: String) -> void:
	var hot := r.has_point(_hover)
	Ui.slot(self, r, Ui.ACCENT if hot else Ui.INK)
	var p := Sprites.pixel(kind)
	if p != null:
		var s := Sprites.screen_scale(self)
		var w := float(maxi(p.get_width(), p.get_height()))
		var fit := r.size.x * 0.9 * s
		var n := floorf(fit / w) if fit >= w else 1.0 / ceilf(w / fit)
		var d := Vector2(p.get_size()) * n / s
		draw_texture_rect(p, Rect2(((r.get_center() - d / 2.0) * s).round() / s, d), false)
	if hot:
		_tip = [r, D.UNITS[kind].name, text]


## Himself before his base, on a floor in his colour.
func _draw_stage(r: Rect2, who: Dictionary) -> void:
	var col := Color(who.color)
	Ui.slot(self, r, Ui.INK, col.darkened(0.8))
	var inner := r.grow(-Ui.P)
	var deck := inner.end.y - 84
	for i in 6: # his colour behind them, in flat bands
		draw_rect(Rect2(inner.position.x, deck - (i + 1) * 18, inner.size.x, 18), col.darkened(0.65 + i * 0.025))
	draw_rect(Rect2(inner.position.x, deck, inner.size.x, inner.end.y - deck), Ui.TRACK.lightened(0.04))
	draw_rect(Rect2(inner.position.x, deck, inner.size.x, Ui.P), Ui.LINE.lightened(0.2))
	for i in range(1, 13):
		draw_rect(Rect2(inner.position.x + inner.size.x * i / 13.0, deck, Ui.P, inner.end.y - deck), Color(0, 0, 0, 0.16))
	if not Rich.on:
		return
	var hero: String = who.hero.kind if who.has("hero") else who.face
	var bust := hero.begins_with("face_")
	_stand(who.core.kind, Vector2(inner.position.x + inner.size.x * 0.3, deck + 40), inner.size.y - 60, false, inner)
	_stand(hero, Vector2(inner.position.x + inner.size.x * 0.68, inner.end.y - (0.0 if bust else 14.0)), inner.size.y - 30, true, inner)


## One sprite with its middle at `at`, `k` HUD units to an art pixel, cut off where `frame` ends.
func _actor(kind: String, clip: String, step: int, at: Vector2, k: float, frame: Rect2) -> void:
	var s := Sprites.screen_scale(self)
	var info: Dictionary = Rich._info[Rich.art(kind)]
	var cell := float(info.cell)
	var from := ((at - Vector2.ONE * cell * k / 2.0) * s).round() / s
	var shown := Rect2(from, Vector2.ONE * cell * k).intersection(frame)
	var n: int = int(info.anims[clip][0]) + posmod(step, int(info.anims[clip][1]))
	draw_texture_rect_region(Rich._load(Rich.art(kind) + "_sheet.png"), shown, Rect2(Vector2(n * cell, 0) + (shown.position - from) / k, shown.size / k))
