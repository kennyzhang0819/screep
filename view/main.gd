extends Node2D
## Reads Sim state and draws it. Never mutates the sim directly.

var sim := Sim.new()
var _acc := 0.0


func _process(delta: float) -> void:
	_acc += delta
	while _acc >= 1.0 / Sim.TICK_HZ:
		sim.step()
		_acc -= 1.0 / Sim.TICK_HZ
	queue_redraw()


func _draw() -> void:
	var c := get_viewport_rect().size / 2
	draw_rect(Rect2(c - Vector2(40, 25), Vector2(80, 50)), Color("6b5ca5"))
