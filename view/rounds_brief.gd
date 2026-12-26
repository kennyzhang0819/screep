extends "res://view/briefing.gd"
## The page before a run of rounds: four commanders, each with the one rule he bends. A click on one starts the run.

const R := preload("res://sim/rounds_defs.gd")
const Rounds := preload("res://sim/rounds.gd")

signal start(commander: String, game_seed: int)

const CARD := Vector2(272, 380)

var game_seed := 0
var offered: Array = []


func _ready() -> void:
	super()
	if game_seed == 0:
		game_seed = randi() % 1000000000 + 1
	offered = Rounds.offer(game_seed)


func _step(by: int) -> void:
	picked = offered[posmod(offered.find(picked) + by, offered.size())] if picked != "" else offered[0]


func _columns() -> int:
	return 1


func tap(action: String) -> void:
	if action.begins_with("pick:"):
		start.emit(action.get_slice(":", 1), game_seed)
	elif action == "start" and picked != "":
		start.emit(picked, game_seed)
	elif action == "back":
		back.emit()


func card_rect(i: int) -> Rect2:
	var n := offered.size()
	var wide := minf(CARD.x, (screen.size.x - 60.0) / n - 20.0)
	return Rect2(screen.get_center() + Vector2((i - n / 2.0) * (wide + 20.0) + 10.0, -CARD.y / 2.0 + 10.0), Vector2(wide, CARD.y))


func _draw() -> void:
	_hits.clear()
	_tip = []
	draw_rect(screen, Ui.BG.darkened(0.25))
	Ui.text(self, Vector2(screen.get_center().x, card_rect(0).position.y - 56), "Choose a commander", 2.0, Ui.TEXT)
	for i in offered.size():
		_draw_card(card_rect(i), offered[i])
	_button(Rect2(screen.position.x + EDGE, screen.end.y - 82, 120, 50), "Back", "back")


func _draw_card(r: Rect2, id: String) -> void:
	var who: Dictionary = R.COMMANDERS[id]
	var col := Color(who.color)
	var hot := r.has_point(_hover) or id == picked
	_hits.append([r, "pick:" + id])
	if hot:
		r = r.grow(4)
	Ui.box(self, r, Ui.CARD.lightened(0.04) if hot else Ui.CARD, 3, col.lightened(0.2) if hot else Ui.INK, 1, 4)
	var stage := Rect2(r.position + Vector2(12, 12), Vector2(r.size.x - 24, 190))
	Ui.slot(self, stage, Ui.INK, col.darkened(0.72))
	draw_rect(Ui.snapped_rect(Rect2(stage.position.x + Ui.P, stage.end.y - 34, stage.size.x - 2 * Ui.P, 34 - Ui.P)), col.darkened(0.6))
	if Rich.has(who.face):
		var s := Sprites.screen_scale(self)
		var n := _size(who.face)
		var k := maxf(1.0, floorf(150.0 * s / (n + Rich.head(who.face) / Pix.T))) / s
		var bust: bool = who.face.begins_with("face_")
		k = minf(k, 5.0)
		_actor(who.face, "walk" if hot and not bust and Rich.count(who.face, "walk") > 0 else "idle", int(_time * (8.0 if hot else 4.0)), Vector2(stage.get_center().x, stage.end.y - (Ui.P if bust else 16.0) - n / 2.0 * k), k)
	Ui.text(self, Vector2(r.get_center().x, stage.end.y + 28), who.name, Ui.BODY if Ui.text_w(who.name, Ui.HEAD) > r.size.x - 20 else Ui.HEAD, Ui.TEXT)
	Ui.text(self, Vector2(r.get_center().x, stage.end.y + 54), who.bends, Ui.TINY, col.lightened(0.3))
	var lines := Ui.lines_of(Words.fill(who.rule, who), r.size.x - 32)
	for i in lines.size():
		Ui.prose(self, Vector2(r.get_center().x - Ui.prose_w(lines[i]) / 2.0, stage.end.y + 86 + i * 19), lines[i], Ui.MUTED)
