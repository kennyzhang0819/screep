extends SceneTree
## Headless check: godot --headless -s tests/check.gd

func _initialize() -> void:
	var failures := 0
	var sim := Sim.new()
	for i in Sim.TICK_HZ * 10:
		sim.step()
	if sim.tick != Sim.TICK_HZ * 10:
		push_error("sim tick mismatch: %d" % sim.tick)
		failures += 1
	print("check %s" % ("ok" if failures == 0 else "FAILED"))
	quit(1 if failures else 0)
