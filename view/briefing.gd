extends Node2D
## The page before a mission: what it is about, its three commanders side by side, and how hard it should be. A
## card shows the commander's army on parade, the rule he breaks, his roster, his powers and what he builds;
## hovering a picture says what it is. A click picks a card, Start plays it.

const Ui := preload("res://view/ui.gd")
const Pix := preload("res://view/pix.gd")
const Rich := preload("res://view/rich.gd")
const RichFloor := preload("res://view/rich_floor.gd")
const Sprites := preload("res://view/sprites.gd")
const Words := preload("res://view/words.gd")
const Progress := preload("res://view/progress.gd")
const D := preload("res://sim/squad_defs.gd")
const M := preload("res://sim/mission_defs.gd")
const Mission := preload("res://sim/mission.gd")

signal go(commander: String, level: int)
signal back

const GAP := 20.0
const HIGH := 494.0
const STAGE := 168.0 # how high the parade is
const AMBER := Color("f2bf45")
## Where the five stand, in art pixels from the middle of the stage's foot, and who is in front.
const PLACES := [Vector2(-46, -6), Vector2(-24, 0), Vector2(2, 3), Vector2(27, 0), Vector2(50, -5)]

var mission := M.FIRST_MISSION
var picked := "marshal"
var level := 1
var screen := Rect2()
var _hover := Vector2(-99, -99)
var _hits: Array = []
var _tip := []
var _time := 0.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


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
			KEY_LEFT, KEY_RIGHT:
				var ids: Array = M.COMMANDER_IDS
				picked = ids[posmod(ids.find(picked) + (1 if event.keycode == KEY_RIGHT else -1), ids.size())]


func tap(action: String) -> void:
	match action.get_slice(":", 0):
		"pick":
			picked = action.get_slice(":", 1)
		"level":
			level = int(action.get_slice(":", 1))
		"start":
			go.emit(picked, level)
		"back":
			back.emit()


func card_rect(i: int) -> Rect2:
	var n: int = M.COMMANDER_IDS.size()
	var w := minf(380.0, (screen.size.x - 40 - (n - 1) * GAP) / n)
	var x := screen.get_center().x - (n * w + (n - 1) * GAP) / 2.0
	return Rect2(x + i * (w + GAP), screen.get_center().y - HIGH / 2.0 + 14, w, HIGH)


func _draw() -> void:
	_hits.clear()
	_tip = []
	draw_rect(screen, Ui.BG.darkened(0.25))
	var plan: Dictionary = M.MISSIONS[mission]
	var top := card_rect(0)
	var c := screen.get_center().x
	Ui.text(self, Vector2(c, top.position.y - 66), plan.name, 2.0, Ui.TEXT)
	var lines := Ui.lines_of(plan.brief, 720.0)
	for i in lines.size():
		Ui.prose(self, Vector2(c - Ui.prose_w(lines[i]) / 2.0, top.position.y - 38 + i * 18), lines[i], Ui.MUTED)
	for i in M.COMMANDER_IDS.size():
		_draw_card(card_rect(i), M.COMMANDERS[M.COMMANDER_IDS[i]])
	var y := top.end.y + 20
	_button(Rect2(top.position.x, y, 120, 50), "Back", "back")
	_button(Rect2(card_rect(M.COMMANDER_IDS.size() - 1).end.x - 220, y, 220, 50), "Start", "start", true)
	for i in M.LEVELS.size():
		var r := Rect2(c - 180 + i * 122, y + 4, 116, 42)
		var on := i == level
		Ui.box(self, r, Ui.CARD.lerp(Ui.ACCENT, 0.4) if on else Ui.button_fill(false, r.has_point(_hover)), 2, Ui.ACCENT if on else Ui.INK, 2)
		Ui.text(self, r.get_center() - Vector2(0, Ui.P), M.LEVELS[i].name, Ui.BODY, Ui.TEXT if on else Ui.MUTED)
		_hits.append([r, "level:%d" % i])
	if not _tip.is_empty():
		Ui.tip(self, screen, _tip[0], _tip[1], _tip[2])


func _button(r: Rect2, label: String, action: String, main := false) -> void:
	Ui.button(self, r, label, main, r.has_point(_hover))
	_hits.append([r, action])


func _draw_card(r: Rect2, who: Dictionary) -> void:
	Rich.army = who.id
	var on: bool = who.id == picked
	if on:
		r.position.y -= 6
	Ui.box(self, r, Ui.CARD, 3, Color(who.color) if on else Ui.INK, 2, 4 if on else 2)
	_hits.append([r, "pick:" + who.id])
	var stage := Ui.snapped_rect(Rect2(r.position + Vector2(8, 8), Vector2(r.size.x - 16, STAGE)))
	_draw_stage(stage, who)
	var x := r.position.x + 18
	var y := stage.end.y + 24
	Ui.text(self, Vector2(x, y), who.name, Ui.HEAD, Color(who.color).lightened(0.25), HORIZONTAL_ALIGNMENT_LEFT)
	var best := Progress.best(mission, who.id, level)
	if not best.is_empty():
		Ui.text(self, Vector2(r.end.x - 18, y), Mission.time_text(best.time), Ui.BODY, AMBER, HORIZONTAL_ALIGNMENT_RIGHT)
	Ui.prose(self, Vector2(x, y + 25), who.title, Ui.TEXT)
	var lines := Ui.lines_of(who.rule, r.size.x - 36)
	for i in lines.size():
		Ui.prose(self, Vector2(x, y + 48 + i * 18), lines[i], Ui.MUTED)
	var row := y + 48 + 3 * 18 + 6
	# Everybody he can send, then what he calls on and what he builds.
	var men: Array = who.roster.map(func(e: Dictionary) -> String: return e.kind)
	if who.has("hero"):
		men.push_front(who.hero.kind)
	_label(Vector2(x, row), "Troops" if not who.has("gang") else "Outlaws")
	for i in men.size():
		var s := Rect2(x + i * 44, row + 10, 40, 40)
		_slot(s, who.has("hero") and i == 0)
		_icon(men[i], s.get_center(), 28)
		_note(s, M.name_of(who, men[i]), Words.desc(men[i]))
	row += 60
	_label(Vector2(x, row), "Powers")
	for i in who.powers.size():
		var p: Dictionary = who.powers[i]
		var s := Rect2(x + i * 44, row + 10, 40, 40)
		_slot(s, false)
		_icon(p.get("kind", p.get("icon", "")), s.get_center(), 28 if p.has("kind") else 26)
		_note(s, p.name, Words.fill(p.text, p))
	var guns := M.setups(who, "gun")
	_label(Vector2(r.end.x - 18 - guns.size() * 44, row), "Guns")
	for i in guns.size():
		_building(guns[i], Rect2(r.end.x - 14 - (guns.size() - i) * 44, row + 10, 40, 40))
	row += 60
	_label(Vector2(x, row), "Houses and great halls")
	var town := M.setups(who, "house") + M.setups(who, "hall")
	var wide := maxf(12.0, (r.size.x - 32.0) / town.size())
	for i in town.size():
		_building(town[i], Rect2(x + i * wide, row + 10, wide - 4.0, 40))
	Rich.army = ""


## One building, and under the pointer what it does.
func _building(kind: String, s: Rect2) -> void:
	var e: Dictionary = M.BUILDINGS[kind]
	_slot(s, false)
	_icon(kind, s.get_center(), 28)
	var says: String = e.get("desc", "")
	if e.of == "gun":
		says = Words.desc(kind) if e.has("unit") else Words.fill(Words.TURRET[kind], {"turret": kind})
	elif e.of == "house":
		var faces: Array = e.get("faces", {}).keys().map(func(k: String) -> String: return M.name_of(M.COMMANDERS[e.whose], k) if D.UNITS.has(k) else k.capitalize())
		says = "A bed for one more outlaw." if e.has("beds") else (says + "\n" if says != "" else "") + "Every one of these puts more of them on the reels: %s." % ", ".join(faces)
	_note(s, e.name, says)


func _label(at: Vector2, s: String) -> void:
	Ui.text(self, at, s, Ui.TINY, Ui.FAINT, HORIZONTAL_ALIGNMENT_LEFT)


func _slot(r: Rect2, hero: bool) -> void:
	Ui.slot(self, r, Ui.ACCENT if r.has_point(_hover) else AMBER if hero else Ui.INK)


func _note(r: Rect2, title: String, text: String) -> void:
	if r.has_point(_hover):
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


## The commander's own on parade before his base, two screen pixels to an art pixel.
func _draw_stage(r: Rect2, who: Dictionary) -> void:
	Ui.slot(self, r, Ui.INK, Ui.BG.darkened(0.2))
	var inner := r.grow(-Ui.P)
	var deck := inner.end.y - 46
	draw_rect(Rect2(inner.position.x, deck, inner.size.x, inner.end.y - deck), Ui.TRACK.lightened(0.04))
	draw_rect(Rect2(inner.position.x, deck, inner.size.x, Ui.P), Ui.LINE.lightened(0.2))
	for i in range(1, 9):
		draw_rect(Rect2(inner.position.x + inner.size.x * i / 9.0, deck, Ui.P, inner.end.y - deck), Color(0, 0, 0, 0.16))
	if not Rich.on:
		return
	var k := Ui.P # HUD units per art pixel
	var foot := Vector2(inner.get_center().x, inner.end.y - 14)
	_actor(who.core.kind, "idle", int(_time * 7.0), Vector2(foot.x, deck + 6 * k - 24 * k), k)
	var order := [0, 4, 1, 3, 2]
	for i: int in order:
		var kind: String = who.show[i]
		var info: Dictionary = Rich._info[Rich.art(kind)]
		var p: Vector2 = foot + PLACES[i] * 1.35 * k
		var up: float = 10.0 * k if D.stats(kind).get("air", false) else 0.0
		draw_rect(Rect2(p + Vector2(-float(info.n) * 0.32, -1.5) * k, Vector2(float(info.n) * 0.64, 3) * k), Color(0, 0, 0, 0.3))
		_actor(kind, "idle", int(_time * (12.0 if up > 0.0 else 2.2) + i * 1.7), p - Vector2(0, float(info.n) / 2.0 * k + up), k)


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
