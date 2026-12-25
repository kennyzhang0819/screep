extends Node2D
## The page before a mission, laid out like StarCraft II's co-op menu: the commanders' faces and nothing else. A click on
## one moves the faces to the side and opens the rest about him: his army on parade, the rule he breaks, his powers, whom
## he sends and what he builds, and under it how hard it should be and Start. Hovering a picture says what it is.

const Ui := preload("res://view/ui.gd")
const Pix := preload("res://view/pix.gd")
const Rich := preload("res://view/rich.gd")
const Sprites := preload("res://view/sprites.gd")
const Words := preload("res://view/words.gd")
const Progress := preload("res://view/progress.gd")
const D := preload("res://sim/squad_defs.gd")
const M := preload("res://sim/mission_defs.gd")
const Mission := preload("res://sim/mission.gd")

signal go(commander: String, level: int)
signal back

const BIG := 200.0 # a face while nobody is picked
const APART := 62.0 # between two rows of them, for the names
const SMALL := 136.0 # and beside the details
const EDGE := 40.0 # from the edges of the screen
const TOP := 112.0 # where the details begin
const STAGE := 300.0 # how high the parade is
const OPENING := 0.24 # seconds the faces take to move aside
const AMBER := Color("f2bf45")
const TALL := 30 # art pixels from which a unit stands in the back row

var mission := M.FIRST_MISSION
var picked := "" # nobody yet
var level := 1
var screen := Rect2()
var _hover := Vector2(-99, -99)
var _hits: Array = []
var _tip := []
var _time := 0.0
var _open := 0.0 # 0 only faces, 1 the details beside them
var _best := {} # "id:level" -> the best win, {} for none


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_open = 1.0 if picked != "" else 0.0
	screen = get_viewport().get_visible_rect()
	for id: String in M.COMMANDER_IDS:
		for i in M.LEVELS.size():
			_best["%s:%d" % [id, i]] = Progress.best(mission, id, i)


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


func _columns() -> int:
	return 2 if picked != "" else 3


func _step(by: int) -> void:
	var ids: Array = M.COMMANDER_IDS
	picked = ids[posmod(ids.find(picked) + by, ids.size())] if picked != "" else ids[0]


func tap(action: String) -> void:
	match action.get_slice(":", 0):
		"pick":
			picked = action.get_slice(":", 1)
		"level":
			level = int(action.get_slice(":", 1))
		"start":
			if picked != "":
				go.emit(picked, level)
		"back":
			back.emit()


## Where a commander's face is, on its way between the middle of the page and the side.
func face_rect(i: int) -> Rect2:
	var n: int = M.COMMANDER_IDS.size()
	var across := mini(n, 3)
	var rows := ceili(n / float(across))
	var c := screen.get_center()
	var first := c - Vector2(across * BIG + (across - 1) * 28.0, rows * BIG + (rows - 1) * APART) / 2.0 + Vector2(0, 26)
	var alone := Rect2(first + Vector2(i % across, i / across) * Vector2(BIG + 28.0, BIG + APART), Vector2.ONE * BIG)
	var aside := Rect2(screen.position + Vector2(EDGE, TOP) + Vector2(i % 2, i / 2) * (SMALL + 12.0), Vector2.ONE * SMALL)
	var k := ease(_open, 0.4) if _open < 1.0 else 1.0
	return Rect2(alone.position.lerp(aside.position, k), alone.size.lerp(aside.size, k))


func _draw() -> void:
	_hits.clear()
	_tip = []
	draw_rect(screen, Ui.BG.darkened(0.25))
	var plan: Dictionary = M.MISSIONS[mission]
	var c := screen.get_center().x
	Ui.text(self, Vector2(c, screen.position.y + 42), plan.name, 2.0, Ui.TEXT)
	var lines := Ui.lines_of(plan.brief, 720.0)
	for i in lines.size():
		Ui.prose(self, Vector2(c - Ui.prose_w(lines[i]) / 2.0, screen.position.y + 70 + i * 18), lines[i], Ui.MUTED)
	for i in M.COMMANDER_IDS.size():
		_draw_face(face_rect(i), M.COMMANDER_IDS[i])
	if picked != "" and _open > 0.4:
		var x := screen.position.x + EDGE + 2 * SMALL + 12.0 + 28.0
		var r := Rect2(x + (1.0 - _open) * 80.0, screen.position.y + TOP, screen.end.x - EDGE - x, screen.size.y - TOP - 32.0)
		Rich.army = picked
		Words.who = M.COMMANDERS[picked]
		_draw_about(r, M.COMMANDERS[picked])
		Rich.army = ""
		Words.who = {}
	_button(Rect2(screen.position.x + EDGE, screen.end.y - 82, 120, 50), "Back", "back")
	if not _tip.is_empty():
		Ui.tip(self, screen, _tip[0], _tip[1], _tip[2])


func _button(r: Rect2, label: String, action: String, main := false) -> void:
	Ui.button(self, r, label, main, r.has_point(_hover))
	_hits.append([r, action])


## A bust in a frame of his colour. The one that is picked, or under the pointer, stands out.
func _draw_face(r: Rect2, id: String) -> void:
	var who: Dictionary = M.COMMANDERS[id]
	var col := Color(who.color)
	var on := id == picked
	var hot := r.has_point(_hover)
	_hits.append([r, "pick:" + id])
	if on or hot:
		r = r.grow(4)
	Ui.box(self, r, col.darkened(0.74), 3, col.lightened(0.2) if on else col.darkened(0.25) if hot else Ui.INK, 0, 4 if on or hot else 2)
	var s := Sprites.screen_scale(self)
	var k := maxf(1.0, floorf((r.size.x - 6.0) * s / 64.0)) / s # HUD units to an art pixel, whole screen pixels
	var foot := Vector2(r.get_center().x, r.end.y - Ui.P)
	for step: Array in [[29.0, 0.64], [21.0, 0.54]]:
		var c := foot - Vector2(0, 34.0 * k)
		var w := roundf(step[0]) * k
		for j in range(-int(step[0]), int(step[0]) + 1):
			var half := floorf(sqrt(step[0] * step[0] - j * j)) * k
			if c.y + j * k > r.position.y + Ui.P and c.y + (j + 1) * k <= foot.y and half <= w:
				draw_rect(Rect2(c.x - half, c.y + j * k, half * 2.0, k), col.darkened(step[1]))
	if Rich.has("face_" + id):
		_actor("face_" + id, "idle", int(_time * 7.0) if on or hot else 0, foot - Vector2(0, 32.0 * k), k)
	var stars: int = _stars(id)
	for i in stars:
		_icon("icon_prize", Vector2(r.position.x + 16 + i * 18, r.position.y + 16), 16)
	if _open < 0.5:
		Ui.text(self, Vector2(r.get_center().x, r.end.y + 20), who.name, Ui.BODY, col.lightened(0.3) if hot else Ui.TEXT)
	elif hot and not on:
		_tip = [r, who.name, who.title]


## How many difficulties he has won this mission on.
func _stars(id: String) -> int:
	return range(M.LEVELS.size()).filter(func(i: int) -> bool: return not _best["%s:%d" % [id, i]].is_empty()).size()


func _draw_about(r: Rect2, who: Dictionary) -> void:
	Ui.panel(self, r)
	var col := Color(who.color).lightened(0.25)
	var stage := Ui.snapped_rect(Rect2(r.position + Vector2(10, 10), Vector2(r.size.x - 20, STAGE)))
	_draw_stage(stage, who)
	var x := r.position.x + 24
	var y := stage.end.y + 30
	var half := r.size.x * 0.46
	Ui.text(self, Vector2(x, y), who.name, 2.0, col, HORIZONTAL_ALIGNMENT_LEFT)
	Ui.prose(self, Vector2(x, y + 32), who.title, Ui.TEXT)
	var lines := Ui.lines_of(Words.fill(who.rule, who), half - 40)
	for i in lines.size():
		Ui.prose(self, Vector2(x, y + 60 + i * 19), lines[i], Ui.MUTED)
	# What he can do, whom he sends, what he sets up.
	var at := Vector2(r.position.x + half + 12, y - 8)
	_label(at, "Powers")
	for i in who.powers.size():
		var p: Dictionary = who.powers[i]
		_cell(Rect2(at + Vector2(i * 58, 12), Vector2(52, 52)), p.kind if p.has("kind") else p.icon, p.name, Words.fill(p.text, p))
	_label(at + Vector2(226, 0), "Defences")
	for i in who.guns.size():
		var g: Dictionary = who.guns[i]
		var kind: String = g.get("kind", g.get("unit"))
		_cell(Rect2(at + Vector2(226 + i * 58, 12), Vector2(52, 52)), kind, g.name, Words.desc(kind) if g.has("unit") else Words.fill(Words.TURRET[kind], {"turret": kind}))
	at.y += 88
	var men: Array = who.roster.map(func(e: Dictionary) -> String: return e.kind)
	if who.has("hero"):
		men.push_front(who.hero.kind)
	_label(at, "Army" if not who.has("gang") else "Outlaws")
	var wide := minf(52.0, (r.end.x - 20 - at.x) / men.size() - 6.0)
	for i in men.size():
		_cell(Rect2(at + Vector2(i * (wide + 6), 12), Vector2.ONE * wide), men[i], M.name_of(who, men[i]), Words.desc(men[i]), who.has("hero") and i == 0)
	# How hard, and off.
	var foot := r.end.y - 66
	for i in M.LEVELS.size():
		var b := Rect2(x + i * 122, foot + 4, 116, 42)
		var on := i == level
		Ui.box(self, b, Ui.CARD.lerp(Ui.ACCENT, 0.4) if on else Ui.button_fill(false, b.has_point(_hover)), 2, Ui.ACCENT if on else Ui.INK, 2)
		Ui.text(self, b.get_center() - Vector2(0, Ui.P), M.LEVELS[i].name, Ui.BODY, Ui.TEXT if on else Ui.MUTED)
		_hits.append([b, "level:%d" % i])
	var best: Dictionary = _best["%s:%d" % [who.id, level]]
	if not best.is_empty():
		_icon("icon_prize", Vector2(x + 392, foot + 24), 20)
		Ui.text(self, Vector2(x + 408, foot + 24), Mission.time_text(best.time), Ui.BODY, AMBER, HORIZONTAL_ALIGNMENT_LEFT)
	_button(Rect2(r.end.x - 244, foot, 220, 50), "Start", "start", true)


func _label(at: Vector2, s: String) -> void:
	Ui.text(self, at, s, Ui.TINY, Ui.FAINT, HORIZONTAL_ALIGNMENT_LEFT)


func _cell(r: Rect2, kind: String, title: String, text: String, hero := false) -> void:
	var hot := r.has_point(_hover)
	Ui.slot(self, r, Ui.ACCENT if hot else AMBER if hero else Ui.INK)
	_icon(kind, r.get_center(), r.size.x * 0.72)
	if hot:
		_tip = [r, title, text]


func _icon(kind: String, at: Vector2, size: float) -> void:
	var p := Sprites.pixel(kind)
	if p == null:
		return
	var s := Sprites.screen_scale(self)
	var w := float(maxi(p.get_width(), p.get_height()))
	var fit := size * s * 1.25
	var n := floorf(fit / w) if fit >= w else 1.0 / ceilf(w / fit)
	var d := Vector2(p.get_size()) * n / s
	draw_texture_rect(p, Rect2(((at - d / 2.0) * s).round() / s, d), false)


## His army before his base, the big ones behind, two screen pixels to an art pixel. Whoever is pointed at marches.
func _draw_stage(r: Rect2, who: Dictionary) -> void:
	var col := Color(who.color)
	Ui.slot(self, r, Ui.INK, col.darkened(0.8))
	var inner := r.grow(-Ui.P)
	var deck := inner.end.y - 104
	for i in 6: # his colour behind them, in flat bands
		draw_rect(Rect2(inner.position.x, deck - (i + 1) * 18, inner.size.x, 18), col.darkened(0.65 + i * 0.025))
	draw_rect(Rect2(inner.position.x, deck, inner.size.x, inner.end.y - deck), Ui.TRACK.lightened(0.04))
	draw_rect(Rect2(inner.position.x, deck, inner.size.x, Ui.P), Ui.LINE.lightened(0.2))
	for i in range(1, 13):
		draw_rect(Rect2(inner.position.x + inner.size.x * i / 13.0, deck, Ui.P, inner.end.y - deck), Color(0, 0, 0, 0.16))
	if not Rich.on:
		return
	var men: Array = who.roster.map(func(e: Dictionary) -> String: return e.kind)
	if who.has("hero"):
		men.append(who.hero.kind)
	var small: Array = men.filter(func(m: String) -> bool: return _size(m) < TALL)
	# The big ones to either side of the gate, the wider ones first.
	var tall: Array = men.filter(func(m: String) -> bool: return _size(m) >= TALL)
	tall.sort_custom(func(a: String, b: String) -> bool: return _size(a) > _size(b))
	var sides: Array = [[], []]
	for m: String in tall:
		sides[0 if _wide(sides[0]) < _wide(sides[1]) else 1].append(m)
	var s := Sprites.screen_scale(self)
	var k := floorf(3.0 * s) / s # HUD units per art pixel, whole screen pixels
	var half := inner.size.x / 2.0 - 10.0
	var top: float = tall.reduce(func(most: float, m: String) -> float: return maxf(most, _size(m) + Rich.head(m) / Pix.T), 0.0)
	if maxf(_wide(sides[0]), _wide(sides[1])) * k > half - 22 * k or _wide(small) * k > inner.size.x - 30 or top * k > inner.size.y - 66:
		k = Ui.P
	_actor(who.core.kind, "idle", int(_time * 7.0), Vector2(inner.get_center().x, deck + 6 * k - 24 * k), k)
	var gate := 22.0 * k
	_line_up(sides[0], who, inner.position.x + 10, inner.get_center().x - gate, inner.end.y - 60, k)
	_line_up(sides[1], who, inner.get_center().x + gate, inner.end.x - 10, inner.end.y - 60, k)
	_line_up(small, who, inner.position.x + 20, inner.end.x - 20, inner.end.y - 14, k)


func _wide(row: Array) -> float:
	return row.reduce(func(sum: float, m: String) -> float: return sum + _size(m) + 8.0, 0.0)


## A row between two places, each with room for its width and the rest shared out.
func _line_up(row: Array, who: Dictionary, a: float, b: float, ground: float, k: float) -> void:
	var spare := (b - a - _wide(row) * k) / (row.size() + 1.0)
	var at := a + spare
	for m: String in row:
		var w: float = (_size(m) + 8.0) * k
		_draw_man(m, who, Vector2(at + w / 2.0, ground), k)
		at += w + spare


func _size(kind: String) -> float:
	return float(Rich._info[Rich.art(kind)].n)


func _draw_man(kind: String, who: Dictionary, p: Vector2, k: float) -> void:
	var n := _size(kind)
	var up: float = 12.0 * k if D.stats(kind).get("air", false) else 0.0
	var box := Rect2(p - Vector2(n * 0.5, n) * k - Vector2(0, up), Vector2(n, n) * k)
	var hot := box.has_point(_hover) and _tip.is_empty()
	draw_rect(Rect2(p + Vector2(-n * 0.34, -1.5) * k, Vector2(n * 0.68, 3) * k), Color(0, 0, 0, 0.3))
	var clip := "walk" if hot and Rich.count(kind, "walk") > 0 else "idle"
	_actor(kind, clip, int(_time * (9.0 if hot or up > 0.0 else 5.0 if Rich.count(kind, "idle") > 2 else 1.8) + p.x * 0.01), p - Vector2(0, n / 2.0 * k + up), k)
	if hot:
		_tip = [box, M.name_of(who, kind), Words.desc(kind)]


## One sprite with its middle at `at`, `k` HUD units to an art pixel.
func _actor(kind: String, clip: String, frame: int, at: Vector2, k: float) -> void:
	var s := Sprites.screen_scale(self)
	at = (at * s).round() / s
	draw_set_transform(at, 0.0, Vector2.ONE * k / Pix.T)
	var step := Pix.step
	Pix.step = Pix.T / 2.0
	Rich.draw(self, kind, clip, frame, Vector2.ZERO, false)
	Pix.step = step
	draw_set_transform_matrix(Transform2D.IDENTITY)
