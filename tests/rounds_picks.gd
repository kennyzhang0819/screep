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
	await many(t, v, "%s, %s" % [mode, v.phase], [0, 1] if fights else [1])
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
		v.card.press("Attack")
		Ui.seen_text = []
		await t.frames(3)
		var said: Array = Ui.seen_text.map(func(w: Array) -> String: return w[0])
		Ui.seen_text = null
		t.expect("Mine" in said and "Damage: 105" in said and v.card.seat.has_area(), "%s: and tells what it does: %s" % [name, said])
		v.duel.sides[i].zones.erase(z)
		await t.frames(1)
		t.expect(v.mine_looked().is_empty(), "%s: until it is gone" % name)


static func _click(t: SceneTree, at: Vector2, held := "", double := false, to := Vector2.INF) -> void:
	for down in [true, false]:
		var where: Vector2 = t.root.get_final_transform() * (at if down or to == Vector2.INF else to)
		var move := InputEventMouseMotion.new()
		move.position = where
		t.root.push_input(move)
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		if held != "":
			e.set(held + "_pressed", true)
		e.double_click = double and down
		e.pressed = down
		e.position = where
		t.root.push_input(e)
	await t.frames(2)


## Many at once, the same way on either side: all of a kind, more, less and a box, for units and structures, and never both sides.
static func many(t: SceneTree, v: Node2D, name: String, sides: Array) -> void:
	v.paused = true
	var spots := [Vector2(26, 9), Vector2(26, 12), Vector2(26, 15), Vector2(30, 12)]
	var ids := {} # side -> [three of a kind, another one, two guns]
	for i: int in sides:
		var s: RefCounted = v.duel.sides[i]
		var one: Dictionary = s.units[0]
		for x: Dictionary in s.units + s.turrets:
			s._ids.erase(x.id)
			s.rival.shades.erase(x.id)
			s.rival._ids.erase(x.id)
		s.units.clear()
		s.turrets.clear()
		ids[i] = []
		for k in 6:
			var x: Dictionary = one.duplicate(true)
			if k == 3:
				x.kind = "archer" if one.kind != "archer" else "guard"
			elif k > 3:
				x = {"kind": "auto_gun" if D.TURRETS.has("auto_gun") else D.TURRETS.keys()[0], "hp": 250.0, "max_hp": 250.0, "cd": 0.0, "life": 12.0, "max_life": 12.0, "aim": 0.0, "firing": false, "beam": Vector2.ZERO, "room": 0, "plinth": false, "owner": -1, "power": 1.0}
			x.id = s._id()
			x.pos = spots[k] if k < 4 else Vector2(26 + 4 * (k - 4), 20)
			if i == 0:
				x.pos.x = 42.0 - x.pos.x
			(s.units if k < 4 else s.turrets).append(x)
			s._ids[x.id] = x
			ids[i].append(x.id)
	_settle(v)
	await t.frames(2)
	var at := func(i: int, k: int) -> Vector2: return v.hud_at_tile(v.duel.sides[i]._ids[ids[i][k]].pos)
	var now := func() -> Array:
		var out: Array = v._chosen() + v.watching()
		out.sort()
		return out
	for i: int in sides:
		var its: Array = ids[i]
		var who := "%s: of side %d" % [name, i]
		v._take([])
		await _click(t, at.call(i, 0), "", true)
		t.expect(now.call() == its.slice(0, 3), "%s, a double click takes all of the kind in view: %s of %s" % [who, now.call(), its])
		Ui.seen_text = []
		await t.frames(3)
		Ui.seen_text = null
		var tiles: Array = v._hits.filter(func(h: Array) -> bool: return h[1].begins_with("unit:")).map(func(h: Array) -> int: return int(h[1].substr(5)))
		tiles.sort()
		t.expect(tiles == its.slice(0, 3), "%s, the box has a tile for each" % who)
		await _click(t, at.call(i, 1), "shift")
		t.expect(now.call() == [its[0], its[2]], "%s, Shift+click takes one away" % who)
		await _click(t, at.call(i, 3), "shift")
		t.expect(now.call() == [its[0], its[2], its[3]], "%s, and adds one" % who)
		await _click(t, at.call(i, 1), "ctrl")
		t.expect(now.call() == its.slice(0, 3), "%s, Ctrl+click takes the kind as well" % who)
		await _click(t, at.call(i, 1), "meta")
		t.expect(now.call() == its.slice(0, 3), "%s, so does Cmd+click" % who)
		await _click(t, at.call(i, 4), "", true)
		t.expect(now.call() == its.slice(4), "%s, and structures the same way" % who)
		var corner := Vector2(90, 90)
		await _click(t, at.call(i, 1) - corner, "", false, at.call(i, 1) + corner)
		var boxed: Array = now.call()
		t.expect(its[1] in boxed and not its[4] in boxed and boxed.all(func(id: int) -> bool: return id in its), "%s, a box takes units: %s" % [who, boxed])
		await _click(t, at.call(i, 4) - Vector2(20, 20), "", false, at.call(i, 4) + Vector2(20, 20))
		t.expect(now.call() == [its[4]], "%s, and structures where there are none" % who)
		# On a tile: Shift takes it out, a click leaves it alone, Ctrl its kind.
		await _click(t, at.call(i, 0), "", true)
		await _click(t, at.call(i, 3), "shift")
		var tile := func(id: int) -> Vector2: return v._hits.filter(func(h: Array) -> bool: return h[1] == "unit:%d" % id)[0][0].get_center()
		await _click(t, tile.call(its[1]), "shift")
		t.expect(now.call() == [its[0], its[2], its[3]], "%s, Shift+click on a tile takes it out" % who)
		await _click(t, tile.call(its[0]), "ctrl")
		t.expect(now.call() == [its[0], its[2]], "%s, Ctrl+click keeps its kind" % who)
		await _click(t, tile.call(its[2]))
		t.expect(now.call() == [its[2]], "%s, a click it alone" % who)
		t.expect(v.watching().is_empty() == (i == 0) and v._chosen().is_empty() == (i == 1), "%s, on its own side" % who)
	if sides.size() == 2:
		await _click(t, at.call(1, 0), "", true)
		await _click(t, at.call(0, 0), "shift")
		t.expect(v.watching().is_empty() and v._chosen() == [ids[0][0]], "%s: one of ours takes the place of theirs, with Shift too" % name)
		await _click(t, at.call(1, 0), "shift")
		t.expect(v.watching().is_empty() and v._chosen() == [ids[0][0]], "%s: and Shift adds none of theirs to ours" % name)
		await _click(t, at.call(0, 0) - Vector2(30, 30), "", false, at.call(1, 3) + Vector2(30, 60))
		t.expect(v.watching().is_empty() and not v._chosen().is_empty(), "%s: a box over both takes ours" % name)
	# The group goes on without one that falls.
	await _click(t, at.call(1, 0), "", true)
	var dead: int = v.watched
	var side: RefCounted = v.duel.sides[1]
	side.units = side.units.filter(func(u: Dictionary) -> bool: return u.id != dead)
	side._ids.erase(dead)
	side.rival.shades.erase(dead)
	side.rival._ids.erase(dead)
	await t.frames(3)
	t.expect(v.watching().size() == 2 and not dead in v.watching(), "%s: who falls leaves the group, and the others stay" % name)
	v._take([])
	t.expect(v.watching().is_empty(), "%s: and all can be put away" % name)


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
