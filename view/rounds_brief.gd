extends Node2D
## The page before a run of rounds, after StarCraft II's co-op menu: every commander's face on the left with the last one
## played picked, and on the right the picked one, big, over what he does. Start and Back are at the bottom left.

const Ui := preload("res://view/ui.gd")
const Rich := preload("res://view/rich.gd")
const Sprites := preload("res://view/sprites.gd")
const Words := preload("res://view/words.gd")
const D := preload("res://sim/squad_defs.gd")
const R := preload("res://sim/rounds_defs.gd")

signal start(commander: String, game_seed: int)
signal back

const EDGE := 40.0 # from the edges of the screen
const ACROSS := 3 # faces in a row
const FACE := 134.0
const GAP := 6.0
const TOP := 74.0 # where the faces begin
const BUST := 32.0 # art pixels: every face is drawn this big, so all have the same scale
const TRAITS := 236.0 # how high the part under the big one is

static var path := "user://last.cfg" # who was played last

var ids: Array = R.COMMANDERS.keys()
var picked := ""
var screen := Rect2()
var _hover := Vector2(-99, -99)
var _hits: Array = []
var _tip := []
var _time := 0.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	screen = get_viewport().get_visible_rect()
	if picked == "":
		var cfg := ConfigFile.new()
		cfg.load(path)
		picked = str(cfg.get_value("last", "commander", ""))
	if not picked in ids:
		picked = ids[0]


func _process(delta: float) -> void:
	_time += delta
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
				_step(-ACROSS)
			KEY_DOWN:
				_step(ACROSS)


func _step(by: int) -> void:
	picked = ids[posmod(ids.find(picked) + by, ids.size())]


func tap(action: String) -> void:
	if action.begins_with("pick:"):
		picked = action.get_slice(":", 1)
	elif action == "start":
		var cfg := ConfigFile.new()
		cfg.set_value("last", "commander", picked)
		cfg.save(path)
		start.emit(picked, randi() % 1000000000 + 1)
	elif action == "back":
		back.emit()


func _button(r: Rect2, label: String, action: String, main := false) -> void:
	Ui.button(self, r, label, main, r.has_point(_hover))
	_hits.append([r, action])


func face_rect(i: int) -> Rect2:
	return Rect2(screen.position + Vector2(EDGE, TOP) + Vector2(i % ACROSS, i / ACROSS) * (FACE + GAP), Vector2.ONE * FACE)


func _draw() -> void:
	_hits.clear()
	_tip = []
	Words.who = R.COMMANDERS[picked]
	draw_rect(screen, Ui.BG.darkened(0.25))
	var x := face_rect(ACROSS - 1).end.x + 30.0
	_draw_picked(Rect2(x, screen.position.y, screen.end.x - x, screen.size.y), R.COMMANDERS[picked])
	Ui.text(self, screen.position + Vector2(EDGE, 42), "Choose a commander", 2.0, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	for i in ids.size():
		_draw_face(face_rect(i), ids[i])
	var foot := screen.end.y - 72.0
	_button(Rect2(screen.position.x + EDGE, foot, 274, 50), "Start", "start", true)
	_button(Rect2(screen.position.x + EDGE + 280, foot, 134, 50), "Back", "back")
	if not _tip.is_empty():
		Ui.tip(self, screen, _tip[0], _tip[1], _tip[2])


## A commander in a frame of his colour. The one that is picked, or under the pointer, stands out.
func _draw_face(r: Rect2, id: String) -> void:
	var who: Dictionary = R.COMMANDERS[id]
	var col := Color(who.color)
	var on := id == picked
	var hot := r.has_point(_hover)
	_hits.append([r, "pick:" + id])
	if on:
		r = r.grow(2)
	Ui.box(self, r, col.darkened(0.6 if on else 0.74), 3, col.lightened(0.35) if on else col.darkened(0.1) if hot else Ui.INK, 0, 2)
	_bust(who.face, Vector2(r.get_center().x, r.end.y - Ui.P), _fit(r.size.x - 6.0), on or hot, r.grow(-Ui.P))
	if who.has("pack"):
		var mark := Rect2(r.end - Vector2(30, 30), Vector2(26, 26))
		Ui.slot(self, mark, Ui.INK, Ui.CARD)
		_icon(R.PACKS[who.pack].icon, mark.get_center())
	if hot and not on:
		_tip = [r, who.name, Words.fill(who.rule, who)]


## The most HUD units to an art pixel at which a bust fits into `room`, whole screen pixels.
func _fit(room: float) -> float:
	var s := Sprites.screen_scale(self)
	return maxf(1.0, floorf(room * s / BUST)) / s


## Himself, as big as there is room, over his trait, and what his pack has of its own or his hero.
func _draw_picked(r: Rect2, who: Dictionary) -> void:
	var col := Color(who.color)
	var stage := Rect2(r.position, Vector2(r.size.x, r.size.y - TRAITS))
	var bands := 12
	for i in bands: # his colour behind him, in flat bands that rise from the floor
		var h := stage.size.y / bands
		draw_rect(Ui.snapped_rect(Rect2(stage.position.x, stage.position.y + i * h, stage.size.x, h + 1.0)), Ui.BG.darkened(0.25).lerp(col.darkened(0.55), i / float(bands)))
	draw_rect(Ui.snapped_rect(Rect2(stage.position.x, stage.end.y - Ui.P, stage.size.x, Ui.P)), col.darkened(0.2))
	if Rich.has(who.face):
		_bust(who.face, Vector2(stage.get_center().x, stage.end.y - Ui.P), _fit(stage.size.y - 40.0), true, stage.grow_individual(0, 0, 0, -Ui.P))
	var at := Vector2(r.position.x + 24, stage.end.y + 32)
	Ui.text(self, at, who.name, 2.0, col.lightened(0.3), HORIZONTAL_ALIGNMENT_LEFT)
	var wide := (r.size.x - 24.0 - EDGE - 16.0) / 2.0
	var box := Rect2(at + Vector2(0, 28), Vector2(wide, 142))
	_trait(box, who.trait, Words.fill(who.rule, who), col)
	var pack: Dictionary = R.PACKS[who.pack] if who.has("pack") else {"name": "Mixed"} # whose units he has
	var from := 32.0 if pack.has("icon") else 12.0
	var chip := Rect2(at + Vector2(Ui.text_w(who.name, 2.0) + 16, -13), Vector2(Ui.text_w(pack.name) + from + 12, 26))
	Ui.box(self, chip, Ui.CARD, 2, Ui.INK, 1, 1)
	if pack.has("icon"):
		_icon(pack.icon, chip.position + Vector2(17, 13))
	Ui.text(self, chip.position + Vector2(from, 13), pack.name, Ui.BODY, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	if pack.has("trait") and not who.has("hero"):
		_trait(Rect2(box.position + Vector2(wide + 16.0, 0), box.size), pack.trait, Words.fill(pack.rule, pack), col, "", "Pack")
	if who.has("hero"):
		box.position.x += wide + 16.0
		_trait(box, D.UNITS[who.hero.kind].name, "%s Respawns after %s s." % [Words.about(who.hero.kind), Words.num(who.hero.back)], col, who.hero.kind)


## One thing about him: its name and what it does. A hero has his picture and the word for it.
func _trait(r: Rect2, title: String, text: String, col: Color, hero := "", what := "Trait") -> void:
	Ui.box(self, r, Ui.CARD, 2, Ui.INK, 1, 2)
	var x := r.position.x + 16
	if hero != "":
		var pic := Rect2(r.position + Vector2(12, 12), Vector2.ONE * 40)
		Ui.slot(self, pic, Ui.INK, col.darkened(0.65))
		var p := Sprites.pixel(hero)
		if p != null:
			var s := Sprites.screen_scale(self)
			var w := float(maxi(p.get_width(), p.get_height()))
			var fit := 36.0 * s
			var n := floorf(fit / w) if fit >= w else 1.0 / ceilf(w / fit)
			var d := Vector2(p.get_size()) * n / s
			draw_texture_rect(p, Rect2(((pic.get_center() - d / 2.0) * s).round() / s, d), false)
		x = pic.end.x + 12
	Ui.text(self, Vector2(x, r.position.y + 22), title, Ui.BODY, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	Ui.text(self, Vector2(x, r.position.y + 42), what if hero == "" else "Hero", Ui.TINY, col.lightened(0.3), HORIZONTAL_ALIGNMENT_LEFT)
	var lines := Ui.lines_of(text, r.size.x - 32)
	for i in lines.size():
		Ui.prose(self, Vector2(r.position.x + 16, r.position.y + 72 + i * 19), lines[i], Ui.TEXT)


## A small picture with its middle at `at`, whole screen pixels to an art pixel.
func _icon(id: String, at: Vector2) -> void:
	var pic := Sprites.pixel(id)
	if pic == null:
		return
	var s := Sprites.screen_scale(self)
	var size := Vector2(pic.get_size()) * maxf(1.0, floorf(20.0 * s / pic.get_width())) / s
	draw_texture_rect(pic, Rect2(((at - size / 2.0) * s).round() / s, size), false)


## A bust with its foot at `foot`, `k` HUD units to an art pixel, cut off where `frame` ends.
func _bust(kind: String, foot: Vector2, k: float, lively: bool, frame: Rect2) -> void:
	if not Rich.has(kind):
		return
	var s := Sprites.screen_scale(self)
	var info: Dictionary = Rich._info[Rich.art(kind)]
	var cell := float(info.cell)
	var from := ((foot - Vector2(cell / 2.0, (cell + BUST) / 2.0) * k) * s).round() / s
	var shown := Rect2(from, Vector2.ONE * cell * k).intersection(frame)
	var n: int = int(info.anims.idle[0]) + (int(_time * 7.0) % int(info.anims.idle[1]) if lively else 0)
	draw_texture_rect_region(Rich._load(Rich.art(kind) + "_sheet.png"), shown, Rect2(Vector2(n * cell, 0) + (shown.position - from) / k, shown.size / k))
