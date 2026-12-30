extends RefCounted
## Whoever is on the land can be clicked, of either side, and the box tells of him as he is now: one unit and every kind of structure.

const D := preload("res://sim/squad_defs.gd")
const Ui := preload("res://view/ui.gd")
const Texts := preload("res://view/texts.gd")
const Native := preload("res://native/native.gd")
const AT := [Vector2(17, 13), Vector2(27, 13)] # of ours and of theirs, with nobody near


## A run in this mode with a guard, and with the fight if `fights`.
static func of_mode(t: SceneTree, mode: String, fights: bool) -> void:
	var v: Node2D = load("res://view/rounds_view.gd").new()
	v.picked = "marshal"
	v.mode_of_run = mode
	v.run_seed = 3
	t.root.add_child(v)
	await t.frames(3)
	v.run.houses[5] = {"kind": "guard", "makes": "guard", "level": 1, "parts": 1, "paid": 3, "grown": 0, "honed": 0}
	Native.by_scripts = true
	v.restart()
	if fights:
		v._go()
		v.opening = 9.0
		v._glide()
		v._advance()
	await all(t, v, "%s, %s" % [mode, v.phase], [0, 1] if fights else [1])
	if fights:
		await mines(t, v, mode)
	Native.by_scripts = false
	v.queue_free()
	await t.frames(2)


## `v` shows a fight or a shop with one of each side; `t` is the check, with expect(), frames() and click_at().
static func all(t: Object, v: Node2D, name: String, sides := [0, 1]) -> void:
	await t.frames(3)
	v.paused = true
	for i: int in sides:
		var s: RefCounted = v.duel.sides[i]
		var u: Dictionary = s.units[0]
		var far := 0
		for x: Dictionary in s.units:
			x.pos = Vector2(3 if i == 0 else 39, 4 + far % 18) if x.id != u.id else AT[i]
			far += 1
		_settle(v)
		await _picked(t, v, i, u, "%s: a %s of side %d" % [name, u.kind, i])
		u.pos = Vector2(3 if i == 0 else 39, 3)
	for kind: String in D.TURRETS.keys() + ["stone"]:
		t.expect(Texts.structure(kind).get("says", "") != "" and Texts.structure(kind).says.length() <= 80, "%s has its words" % kind)
		for i: int in sides:
			var s: RefCounted = v.duel.sides[i]
			var x := {"id": s._id(), "kind": kind, "pos": AT[i], "hp": 250.0, "max_hp": 250.0, "cd": 0.0, "life": 12.0, "max_life": 12.0, "aim": 0.0, "firing": false, "beam": Vector2.ZERO, "room": 0, "plinth": false, "owner": -1, "power": 1.0}
			if kind == "stone":
				x.merge({"maker": "warden"})
			s.turrets.append(x)
			s._ids[x.id] = x
			_settle(v)
			await _picked(t, v, i, x, "%s: a %s of side %d" % [name, kind, i])
			if kind == "stone" and v.phase == "fight": # its time runs out, as the game has it
				x.life = 0.0
				v._advance()
			else:
				s.turrets.erase(x)
				s._ids.erase(x.id)
				s.rival.shades.erase(x.id)
				s.rival._ids.erase(x.id)
				_settle(v)
			await t.frames(2)
			t.expect(_told(v) == {}, "%s: and nothing once it is gone" % kind)


## Mines are no bodies, and lie there to be looked at all the same.
static func mines(t: Object, v: Node2D, name: String) -> void:
	for i in 2:
		var z := {"kind": "mine", "owner": -1, "pos": AT[i], "radius": 1.2, "dmg": 105.0, "t": 1e6, "arm": 1.0, "stun": 0.0, "low": false}
		v.duel.sides[i].zones.append(z)
		v._take([])
		await t.click_at(v.hud_at_tile(AT[i]))
		t.expect(is_same(v.mine_looked(), z) and v._chosen().is_empty() and v.watched == v.NOTHING, "%s: a mine of side %d can be selected" % [name, i])
		Ui.seen_text = []
		await t.frames(3)
		var said: Array = Ui.seen_text.map(func(w: Array) -> String: return w[0])
		Ui.seen_text = null
		t.expect("Mine" in said and "105" in said and v.card.seat.has_area(), "%s: and tells what it does: %s" % [name, said])
		v.duel.sides[i].zones.erase(z)
		await t.frames(1)
		t.expect(v.mine_looked().is_empty(), "%s: until it is gone" % name)


static func _settle(v: Node2D) -> void:
	v._was.clear()
	v.duel._watch()


## Who the box is about, {} for nobody.
static func _told(v: Node2D) -> Dictionary:
	if v._chosen().size() == 1:
		return v.m.find(v._chosen()[0])
	return v.body_of(v.watched).get("body", {}) if v._chosen().is_empty() else {}


static func _picked(t: Object, v: Node2D, side: int, x: Dictionary, name: String) -> void:
	v._take([])
	v.watched = v.NOTHING
	await t.frames(1)
	await t.click_at(v.hud_at_tile(x.pos))
	t.expect(_told(v).get("id", -1) == x.id, "%s can be selected" % name)
	t.expect((v.watched == x.id) == (side == 1), "%s: one's own for good, one of theirs to look at" % name)
	x.hp = 123.0
	Ui.seen_text = []
	await t.frames(3)
	var said: Array = Ui.seen_text.map(func(w: Array) -> String: return w[0])
	Ui.seen_text = null
	var called: String = v._name(x.kind) if x.has("rank") else v.card.turret_name(x)
	t.expect(called in said and said.any(func(w: String) -> bool: return w.begins_with("123")) and not said.any(func(w: String) -> bool: return "{" in w or "Sell" in w and side == 1), "%s: the box has its name and its health as it is now: %s" % [name, said])
	t.expect(v.card.seat.has_area(), "%s: in the box units have" % name)
