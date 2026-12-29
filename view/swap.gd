extends CanvasLayer
## One screen goes and another is there: the new one is up and takes clicks from the first frame, and the old one, lifted over it,
## slides off with a blade of bands at the seam. Nothing waits for it. With less motion it only fades.

const Ui := preload("res://view/ui.gd")
const Motion := preload("res://view/motion.gd")
const Sound := preload("res://view/sound.gd")

const LONG := 0.42
const FADE := 0.14
const SLANT := 0.3 # how far the seam leans, for its height
const BLADE := [[8.0, Ui.INK], [170.0, Ui.ACCENT], [8.0, Ui.INK], [24.0, Ui.TEXT], [8.0, Ui.INK]] # how wide each band is, from the old screen on

var old: CanvasItem
var way := 1.0 # 1 goes on: the old one leaves to the left; -1 goes back
var _t := 0.0
var _n := 0 # the frame it began in, which builds the new screen and is a long one
var _under: Array = [] # the layers of the old screen, which do not follow this one
var _pane := Control.new() # cuts off what the old screen draws past its own edge
var _blade := Node2D.new()


func _init(gone: CanvasItem, dir: float) -> void:
	layer = 5
	old = gone
	way = dir
	old.set_process_unhandled_input(false)
	old.set_process_unhandled_key_input(false)
	old.set_process_input(false)
	old.queue_redraw()
	Sound.play("slide", 1.0 if dir > 0.0 else 0.88)


## Takes the old screen over. It may just be in the middle of the click that sends it off, so this is called deferred.
func take() -> void:
	if not is_instance_valid(old):
		queue_free()
		return
	var seen := old.get_viewport().get_visible_rect()
	_pane.clip_contents = true
	_pane.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pane.position = seen.position
	_pane.size = seen.size
	add_child(_pane)
	old.reparent(_pane)
	_n = Engine.get_process_frames()
	for c: Node in old.get_children():
		if c is CanvasLayer:
			c.layer = 6
			_under.append(c)
	var top := CanvasLayer.new()
	top.layer = 7
	add_child(top)
	top.add_child(_blade)
	_blade.draw.connect(_draw_blade)
	_step()


## A run stops where it is; a page goes on, for the button that was pressed on it still springs back.
func _enter_tree() -> void:
	if "duel" in old:
		old.set_process(false)


func _process(delta: float) -> void:
	if Engine.get_process_frames() > _n + 1:
		_t += minf(delta, Motion.LONGEST)
	_step()
	if _t >= (LONG if Motion.full() else FADE):
		queue_free()


func _step() -> void:
	if not Motion.full():
		var left := 1.0 - clampf(_t / FADE, 0.0, 1.0)
		old.modulate.a = left
		for c: CanvasLayer in _under:
			for n: Node in c.get_children():
				if n is CanvasItem:
					n.modulate.a = left
		return
	var s := old.get_viewport().get_visible_rect().size.x
	offset.x = roundf(-way * _gone() * (s + 420.0) * get_viewport().get_final_transform().get_scale().x) / get_viewport().get_final_transform().get_scale().x
	for c: CanvasLayer in _under:
		c.offset.x = offset.x
	_blade.queue_redraw()


func _gone() -> float:
	return Motion.out(_t, LONG)


func _draw_blade() -> void:
	if not Motion.full() or not is_inside_tree():
		return
	var s := get_viewport().get_visible_rect()
	var step := 4.0 * Ui.P # the seam is cut in steps, like all corners
	var x := (s.end.x if way > 0.0 else s.position.x) + offset.x - way * s.size.y * SLANT * 0.5
	for b: Array in BLADE:
		var from: float = x if way > 0.0 else x - b[0]
		for i in ceili(s.size.y / step):
			var lean := roundf((s.size.y / 2.0 - (i + 0.5) * step) * SLANT / step) * step
			_blade.draw_rect(Ui.snapped_rect(Rect2(from + lean, s.position.y + i * step, b[0], step)), b[1])
		x += way * b[0]
