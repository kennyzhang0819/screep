extends "res://sim/mission.gd"
## One town of a round's fight: a side of a match whose houses stand from the start, without money, and whose troops set out
## as they come, each from the middle of its house. Houses are ghosts: everybody walks through them. What its commander's rule does in a fight is here, or in mission_knacks.gd where a match has it too.

const R := preload("res://sim/rounds_defs.gd")

var town := {} # as sim/rounds.gd hands it out
var _plots := {} # plot -> its house in `town`


func _who(commander: String) -> Dictionary:
	var c: Dictionary = R.COMMANDERS[commander]
	if c.has("hero") and not town.get("hero", false):
		c = c.duplicate()
		c.erase("hero")
	return c


func solids() -> Array:
	return turrets.filter(func(t: Dictionary) -> bool: return not t.has("safe"))


## Only the base takes ground, and it is the first to be put up.
func _claim(cells: Rect2i, yes: bool) -> void:
	if core.is_empty() or cells == core.cells:
		super(cells, yes)


## Puts up the town.
func settle_in() -> void:
	payday = INF
	Works.open(self)
	for h: Dictionary in town.houses:
		_plots[int(h.plot)] = h
	for i: int in _plots:
		var h: Dictionary = _plots[i]
		var t := Works._raise(self, R.HOUSES[h.kind].house, spot(R.plot_at(i)), 1.0)
		t.plot = i
		t.safe = true # the other side never sees it, so nobody attacks it and it works to the end; nor does anybody bump into it
		t.makes = h.makes
		t.level = int(h.level)
		t.pace = 1.0 + R.KIN * R.kin(_plots, i).size()
		if who.has("brood") and D.stats(h.makes).weight == "light":
			t.pace *= who.brood.pace
		t.lined = who.has("line") and R.in_line(_plots, i)
		# The front column's first troops come at once, those behind a little later each.
		t.done = Works.every(self, h.makes) - (R.COLS - 1 - i / R.ROWS) * R.LATER * t.pace
	_index()


func open_tick() -> void:
	for t: Dictionary in turrets:
		if t.has("pace"):
			t.done += DT * (t.pace - 1.0)
	super()


func door(t: Dictionary) -> Vector2:
	return t.pos if t.has("safe") else super(t)


func sent_out(t: Dictionary, u: Dictionary, n: int) -> void:
	u.gone = true # nobody waits for a wave
	# The same place every time, a litter side by side.
	_set_down(u, t.pos + Vector2.from_angle(n * 2.4) * 0.45 * sqrt(n))
	for e: Dictionary in events.slice(-2):
		if e.get("id", -1) == u.id:
			e.pos = u.pos
	if who.has("brood") and D.stats(u.kind).weight == "light":
		u.max_hp *= who.brood.hp
		u.hp = u.max_hp
	if t.get("lined", false):
		Works._boost(u, {"dmg": who.line})
	if who.has("digs") and int(t.plot) / R.ROWS == 0:
		var at: Vector2 = rival.spot([plan.line - R.UPSET, t.pos.y])
		_set_down(u, room_point(0, at))
		events.append({"type": "dug", "pos": u.pos})


func _set_down(u: Dictionary, at: Vector2) -> void:
	for k: String in ["pos", "was", "last", "trod"]:
		u[k] = at
