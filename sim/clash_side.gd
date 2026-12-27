extends "res://sim/mission.gd"
## One town of a round's fight: a side of a match with a base, a tower and no houses on the land, without money. What the
## town sends comes in waves, on the same ticks for both sides, and stands before the base as the houses stand in
## the yard. What its commander's rule does in a fight is here, or in mission_knacks.gd where a match has it too.

const R := preload("res://sim/rounds_defs.gd")
const APART := 0.75 # tiles between units of one house

var town := {} # as sim/rounds.gd hands it out
var senders: Array = [] # one for each house: {plot, makes, level, rate, pace (what multiplies the rate), lined, owed}
var waves := 0 # that have come


func _who(commander: String) -> Dictionary:
	var c: Dictionary = R.COMMANDERS[commander]
	if c.has("hero") and not town.get("hero", false):
		c = c.duplicate()
		c.erase("hero")
	return c


## Puts up the base and the tower, and reads what the town sends.
func settle_in() -> void:
	payday = INF
	rank_mult = R.LEVEL_MULT
	Works.open(self)
	for u: Dictionary in units:
		_set_down(u, spot(plan.home.front))
	var plots := {}
	for h: Dictionary in town.houses:
		plots[int(h.plot)] = h
	var order := plots.keys()
	order.sort()
	for i: int in order:
		var h: Dictionary = plots[i]
		var pace: float = 1.0 + R.KIN * R.kin(plots, i).size()
		if who.has("brood") and D.stats(h.makes).weight == "light":
			pace *= who.brood.pace
		senders.append({"plot": i, "makes": h.makes, "level": int(h.level), "rate": float(R.HOUSES[h.kind].wave), "pace": pace, "lined": who.has("line") and R.in_line(plots, i), "owed": 0})


## How many of its towers stand.
func towers() -> int:
	return turrets.filter(func(t: Dictionary) -> bool: return t.get("of", "") == "bunker" and t.hp > 0.0).size()


func open_tick() -> void:
	var due := waves < R.WAVES and tick >= roundi(waves * R.WAVE * D.TICK_HZ)
	for g: Dictionary in gang:
		if g.id == -1 and not due:
			g.back = maxf(g.back, DT * 1.5) # a hero comes back with a wave
	super()
	if due:
		send_wave()


## Everybody who is due, at once. Whoever the army has no room for comes with the next wave.
func send_wave() -> void:
	waves += 1
	var free := Works.room(self)
	for i in range(senders.size() - 1, -1, -1): # the front first
		var h: Dictionary = senders[i]
		h.owed += R.sent_by(h.rate, h.pace, waves) - R.sent_by(h.rate, h.pace, waves - 1)
		var n := mini(h.owed, free)
		h.owed -= n
		free -= n
		for k in n:
			_send(h, k)
	events.append({"type": "wave", "pos": spot(plan.home.front)})


func _send(h: Dictionary, k: int) -> void:
	var at: Vector2 = spot(R.stand(h.plot))
	if who.has("digs") and int(h.plot) / R.ROWS == 0:
		at = rival.spot([plan.home.bunkers[0][0] - R.UPSET, at.y])
	var off := Vector2.from_angle(k * 2.4) * APART * sqrt(k)
	at += Vector2(off.x * ahead.x, off.y) # a mirror of the other side's
	var u := _add_unit(h.makes, at, h.level)
	_set_down(u, room_point(0, at))
	sent += 1
	u.gone = true # nobody waits
	if who.has("brood") and D.stats(u.kind).weight == "light":
		u.max_hp *= who.brood.hp
		u.hp = u.max_hp
	if h.lined:
		Works._boost(u, {"dmg": who.line})
	events[-1].pos = u.pos # where it joined
	events.append({"type": "trained", "id": u.id, "kind": u.kind, "pos": u.pos})
	if who.has("digs") and int(h.plot) / R.ROWS == 0:
		events.append({"type": "dug", "pos": u.pos})


func _set_down(u: Dictionary, at: Vector2) -> void:
	for k: String in ["pos", "was", "last", "trod"]:
		u[k] = at
