extends "res://sim/mission.gd"
## One town of a round's fight: a side of a match whose houses stand from the start, without money, and whose troops set out
## as they come. What its commander's rule does in a fight is here, or in mission_knacks.gd where a match has it too.

const R := preload("res://sim/rounds_defs.gd")

var town := {} # as sim/rounds.gd hands it out
var _plots := {} # plot -> its house in `town`


func _who(commander: String) -> Dictionary:
	var c: Dictionary = R.COMMANDERS[commander]
	if c.has("hero") and not town.get("hero", false):
		c = c.duplicate()
		c.erase("hero")
	return c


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
		t.safe = true # the other side never sees it, so nobody attacks it and it works to the end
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


func sent_out(t: Dictionary, u: Dictionary) -> void:
	u.gone = true # nobody waits for a wave
	# He is there at the line at once: a full town would only shut him in.
	_set_down(u, room_point(0, spot([plan.line + 1.0, t.pos.y + rng.randf_range(-0.8, 0.8)])))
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
