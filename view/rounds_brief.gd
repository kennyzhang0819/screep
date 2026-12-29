extends Node2D
## The page of Freeplay, after StarCraft II's co-op menu: every hero's face on the left with the last one
## played picked, and on the right the picked one, big, over what he does and who is in his pack. The heart beside him marks him as the
## favorite, who is always on offer in Start. Start and Back are at the bottom left.
## The page of Start (view/rounds_start.gd) stands on it.

const Ui := preload("res://view/ui.gd")
const Rich := preload("res://view/rich.gd")
const Sprites := preload("res://view/sprites.gd")
const Words := preload("res://view/words.gd")
const Motion := preload("res://view/motion.gd")
const Hand := preload("res://view/hand.gd")
const Sound := preload("res://view/sound.gd")
const PackArt := preload("res://view/pack_art.gd")
const Offer := preload("res://view/offer.gd")
const Hud := preload("res://view/mission_hud.gd")
const RoundsView := preload("res://view/rounds_view.gd")
const D := preload("res://sim/squad_defs.gd")
const R := preload("res://sim/rounds_defs.gd")

signal start(commander: String, pack: String) # nothing for the pack of his entry
signal back

const EDGE := 40.0 # from the edges of the screen
const ACROSS := 3 # faces in a row
const FACE := 134.0
const GAP := 6.0
const TOP := 74.0 # where the faces begin
const BUST := 32.0 # art pixels: every face is drawn this big, so all have the same scale
const UNDER := 188.0 # how high the part under the big one is: his name, what he does and what his pack does
const SAID := 20 # the size of those words
const FACES := 46.0 # a unit of the pack at most; two rows of them, tier by tier
const APART := 10.0 # from one tier to the next
const SIGN := 28.0 # from the sign of a pack to the words about it

static var path := "user://last.cfg" # who was played last, and the pack last picked in Start

var ids: Array = R.COMMANDERS.keys()
var picked := ""
var screen := Rect2()
var way := 1.0 # the side it comes from: 1 right, -1 left
var _since := Motion.now
var _came := 0.0 # seconds since it did
var _hue := Color.TRANSPARENT # behind the picked one, on its way to his colour
var _hover := Vector2(-99, -99)
var _hits: Array = []
var _tip := []
var _time := 0.0
var _faces := Hud.new() # who draws the units of a pack
var _units: Array = [] # [rect, kind] of those
var _loved := "" # the favorite


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	screen = Ui.safe(get_viewport().get_visible_rect())
	_loved = Offer.favorite()
	_open()


## Who can be picked, and who is at first.
func _open() -> void:
	if picked == "":
		var cfg := ConfigFile.new()
		cfg.load(path)
		picked = str(cfg.get_value("last", "commander", ""))
	if not picked in ids:
		picked = ids[0]


func _process(delta: float) -> void:
	Motion.frame(delta)
	Hand.frame(delta)
	_came = Motion.now - _since
	_time += delta
	var col := Color(R.COMMANDERS[picked].color)
	_hue = col if _hue.a == 0.0 else _hue.lerp(col, 1.0 - exp(-14.0 * delta))
	screen = Ui.safe(get_viewport().get_visible_rect())
	Ui.fit(get_viewport().get_final_transform().get_scale().x)
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if Hand.take(event):
		_hover = Hand.AWAY
		return
	if event is InputEventMouse:
		_hover = get_global_transform_with_canvas().affine_inverse() * event.position
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			for i in range(_hits.size() - 1, -1, -1):
				if _hits[i][0].has_point(_hover):
					tap(_hits[i][1])
					return
		if Hand.finger and not Hand.down:
			if event is InputEventMouseButton and not Hand.moved and not Hand.long and _unit_at(_hover) != "":
				Hand.pinned = true # a tap on a unit goes on telling of it
			else:
				_hover = Hand.AWAY # a finger that is up is nowhere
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
	Sound.play("click")
	picked = ids[posmod(ids.find(picked) + by, ids.size())]


func tap(action: String) -> void:
	Sound.tap(action)
	if action.begins_with("pick:"):
		if action.get_slice(":", 1) in ids:
			picked = action.get_slice(":", 1)
	elif action == "love":
		Offer.mark(picked)
		_loved = Offer.favorite()
	elif action == "start":
		_begin()
	elif action == "back":
		back.emit()


func _begin() -> void:
	var cfg := ConfigFile.new()
	cfg.load(path)
	cfg.set_value("last", "commander", picked)
	if _chosen() != "":
		cfg.set_value("last", "pack", _chosen())
	cfg.save(path)
	start.emit(picked, _chosen())


## The pack that was picked, or nothing where everybody plays his own.
func _chosen() -> String:
	return ""


func _button(r: Rect2, label: String, action: String, main := false) -> void:
	Ui.button(self, r, label, main, r.has_point(_hover), true, Ui.HEAD if main else Ui.BODY)
	_hits.append([r, action])


## From here to Ui.pop() it is the `i`th part of the page, which slides to its place as the page comes.
func _part(i: float, far := 260.0) -> void:
	Ui.shift(self, Ui.arriving(_came, i, way, far))


func face_rect(i: int) -> Rect2:
	if Ui.low: # as big as they can be over the buttons, without the line at the top
		var rows := ceili(ids.size() / float(ACROSS))
		var wide := floorf((screen.size.y - 26.0 - Ui.thick()) / rows) - GAP
		return Rect2(screen.position + Vector2(10, 10) + Vector2(i % ACROSS, i / ACROSS) * (wide + GAP), Vector2.ONE * wide)
	return Rect2(screen.position + Vector2(EDGE, TOP) + Vector2(i % ACROSS, i / ACROSS) * (FACE + GAP), Vector2.ONE * FACE)


func _draw() -> void:
	_hits.clear()
	_tip = []
	Words.who = R.COMMANDERS[picked]
	Ui.ground(self, screen, Ui.BG.darkened(0.25))
	var x := face_rect(ACROSS - 1).end.x + (14.0 if Ui.low else 30.0)
	_part(3.0, 420.0)
	_units = []
	_draw_picked(Rect2(x, screen.position.y, screen.end.x - x, screen.size.y), R.COMMANDERS[picked])
	Ui.pop(self)
	_part(0.0)
	if not Ui.low:
		Ui.text(self, screen.position + Vector2(EDGE, 42), "Choose a hero", 2.0, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	Ui.pop(self)
	for i in ids.size():
		_part(i % ACROSS + i / ACROSS)
		_draw_face(face_rect(i), ids[i])
		Ui.pop(self)
	var foot := maxf(screen.end.y - 72.0, face_rect(ids.size() - 1).end.y + 8.0)
	_part(4.0)
	if Ui.low:
		var row := Rect2(screen.position.x + 12, screen.end.y - 8.0 - Ui.thick(), face_rect(ACROSS - 1).end.x - screen.position.x - 14.0, Ui.thick())
		_button(Rect2(row.position, Vector2(roundf(row.size.x * 0.62), row.size.y)), "Start", "start", true)
		_button(Rect2(row.position.x + roundf(row.size.x * 0.62) + 4.0, row.position.y, roundf(row.size.x * 0.38) - 4.0, row.size.y), "Back", "back")
	else:
		_button(Rect2(screen.position.x + EDGE, foot, 274, 50), "Start", "start", true)
		_button(Rect2(screen.position.x + EDGE + 276, foot, 138, 50), "Back", "back")
	Ui.pop(self)
	if not _tip.is_empty() and Hand.tells():
		Ui.tip(self, screen, _tip[0], _tip[1], _tip[2])


## A commander in a frame of his colour. The one that is picked, or under the pointer, stands out.
func _draw_face(r: Rect2, id: String) -> void:
	var who: Dictionary = R.COMMANDERS[id]
	var col := Color(who.color)
	var on := id == picked
	var hot := r.has_point(_hover)
	_hits.append([r, "pick:" + id])
	var felt := Ui.touch(Ui.key_of(self, r), hot)
	var out := (2.0 * Motion.to("on " + id, float(on)) + 3.0 * felt.x - 5.0 * felt.y) * Motion.amount()
	var up := 5.0 * felt.x * Motion.amount()
	var b := Ui.snapped_rect(r.grow(out))
	Ui.box(self, b, col.darkened(0.6 if on else 0.74).lerp(col, 0.18 * clampf(felt.x, 0.0, 1.0) + 0.5 * felt.z), 3, col.lightened(0.35) if on else col.darkened(0.1) if hot else Ui.INK, 0, 2)
	_bust(who.face, Vector2(r.get_center().x, r.end.y - Ui.P - up), _fit(r.size.x - 6.0), on or hot, r.grow(-Ui.P))
	if id == _loved:
		PackArt.heart(self, Vector2(r.end.x - 17.0, r.position.y + 16.0), true)
	if hot and not on:
		_tip = [r, who.name, "%s\n%s" % [Words.fill(who.rule, who), PackArt.says(who)]]


## The most HUD units to an art pixel at which a bust fits into `room`, whole screen pixels.
func _fit(room: float) -> float:
	var s := Sprites.screen_scale(self)
	return maxf(1.0, floorf(room * s / BUST)) / s


## Himself, as big as there is room, over his name, a plain line of what he does, one of his pack, and who is in it: no box, no names for the rules.
func _draw_picked(r: Rect2, who: Dictionary) -> void:
	var col := Color(who.color)
	var side := _unit_side(r.size.x, who)
	var stage := Rect2(r.position, Vector2(r.size.x, r.size.y - UNDER - 2.0 * side - 12.0 - (28.0 if Ui.low and r.size.x < 600.0 else 0.0))) # a line more in a narrow one
	Ui.stage(self, stage.grow_individual(0, Ui.bleed[1], Ui.bleed[2], 0), _hue, true)
	# Whoever is picked comes in from the right, and his name after him.
	var t := Motion.since("picked", who.name)
	if Rich.has(who.face):
		_bust(who.face, Vector2(stage.get_center().x + 150.0 * (1.0 - Motion.pop(t, 0.5)) * Motion.amount(), stage.end.y - Ui.P), _fit(stage.size.y - 40.0), true, stage.grow_individual(0, 0, 0, -Ui.P))
	_draw_heart(heart_rect(), who)
	var at := Vector2(r.position.x + 24, stage.end.y + 32)
	Ui.shift(self, Ui.arriving(t, 1.0, 1.0, 90.0))
	Ui.text(self, at, who.name, 2.0, col.lightened(0.3), HORIZONTAL_ALIGNMENT_LEFT)
	Ui.pop(self)
	var wide := r.size.x - 24.0 - EDGE
	Ui.shift(self, Ui.arriving(t, 2.0, 1.0, 90.0))
	var y := _write(_lines(says(who), wide), at + Vector2(0, 36), Ui.TEXT)
	PackArt.sign(self, who, Vector2(at.x, y + 8.0))
	_write(_lines(PackArt.says(who), wide - SIGN), Vector2(at.x + SIGN, y + 8.0), col.lightened(0.45))
	Ui.pop(self)
	Ui.shift(self, Ui.arriving(t, 3.0, 1.0, 90.0))
	_draw_units(Vector2(at.x, r.end.y - 2.0 * side - (10.0 if Ui.low else 18.0)), side, who)
	Ui.pop(self)


func heart_rect() -> Rect2:
	var side := maxf(48.0, Ui.thick())
	return Rect2(Vector2(screen.end.x - side - 14.0, screen.position.y + 14.0), Vector2.ONE * side)


## Marks the picked one as the favorite, or no longer.
func _draw_heart(r: Rect2, who: Dictionary) -> void:
	var hot := r.has_point(_hover)
	_hits.append([r, "love"])
	Ui.press(self, r, Ui.button_fill(false, hot), hot)
	Ui.swell(self, r.get_center(), Vector2.ONE * Motion.grow(0.6, Motion.since("loved", _loved)))
	PackArt.heart(self, r.get_center(), who.key == _loved, 2, hot)
	Ui.pop(self)
	Ui.pop(self)
	if hot:
		_tip = [r, "Favorite", "Always offered on Start."]


## The kinds of a pack, a list for each tier.
static func tiers_of(who: Dictionary) -> Array:
	return range(1, R.TIERS + 1).map(func(t: int) -> Array: return who.pool.keys().filter(func(k: String) -> bool: return who.pool[k] == t))


## How big each of them is in a part of the page so wide, whole screen pixels.
func _unit_side(wide: float, who: Dictionary) -> float:
	var across: int = tiers_of(who).reduce(func(sum: int, some: Array) -> int: return sum + ceili(some.size() / 2.0), 0)
	var s := Sprites.screen_scale(self)
	return floorf(minf(FACES if not Ui.low else Ui.thick(), (wide - 48.0 - (R.TIERS - 1) * APART) / across) * s) / s


## Everybody in his pack, tier by tier, in the colours of the shop.
func _draw_units(at: Vector2, side: float, who: Dictionary) -> void:
	var tiers := tiers_of(who)
	var x := at.x
	for t in tiers.size():
		var col: Color = RoundsView.TIERS[t + 1]
		var across := ceili(tiers[t].size() / 2.0)
		for i: int in tiers[t].size():
			_units.append([Rect2(x + i % across * side, at.y + i / across * side, side, side), tiers[t][i]])
			var r: Rect2 = _units[-1][0].grow(-2.0)
			var hot: bool = _units[-1][0].has_point(_hover)
			Ui.slot(self, r, col.lightened(0.3) if hot else Ui.INK, col.darkened(0.35 if hot else 0.55))
			_faces.face(self, tiers[t][i], r)
			if hot:
				_tip = [r, "%s x%d" % [D.UNITS[tiers[t][i]].name, R.HOUSES[tiers[t][i]].units], RoundsView.says_of(who, tiers[t][i])]
		x += across * side + APART


func _unit_at(p: Vector2) -> String:
	for u: Array in _units:
		if u[0].has_point(p):
			return u[1]
	return ""


## What he does.
func says(who: Dictionary) -> String:
	Words.who = who
	return Words.fill(who.rule, who) + (" %s: %s" % [D.UNITS[who.hero.kind].name, Words.about(who.hero.kind)] if who.has("hero") else "")


## `text` in lines, in which seconds and copper stay with their number.
func _lines(text: String, wide: float) -> Array:
	return Ui.lines_of(text.replace(" s ", "\u00a0s ").replace(" copper", "\u00a0copper"), wide, SAID)


## Writes `lines` from `at` on, and returns where the next would go.
func _write(lines: Array, at: Vector2, col: Color, high := SAID + 6.0) -> float:
	for l: String in lines:
		Ui.prose(self, at, l, col, SAID)
		at.y += high
	return at.y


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
	var sheet := Rich._load(Rich.art(kind) + "_sheet.png")
	draw_texture_rect_region(sheet, shown, Rect2(Rich.cell_at(sheet, n, int(cell)) + (shown.position - from) / k, shown.size / k))
