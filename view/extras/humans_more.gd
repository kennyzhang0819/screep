extends RefCounted
## How the units of sim/kit_humans_more.gd look beyond their sprites and attacks. View only: it reads the sim through
## `v` (the squad view) and never writes to it. view/kits.gd calls the hooks.

const Pix := preload("res://view/pix.gd")
const Rich := preload("res://view/rich.gd")
const D := preload("res://sim/squad_defs.gd")
const Kit := preload("res://sim/kit_humans_more.gd")
const TILE := 48.0
const T := Pix.T
const LEGS := 8 # art pixels of a rider the parapet hides
const FLAG := Color("f2bf45")
const SOUP := Color("ffd06a")
const RAY := [Color("165f86"), Color("2aa2c0"), Color("b5f8f5")]
const CAST := 0.16 # a caster's wind-up, as Anim.CAST

var v: Node2D
var _time := 0.0


func clear() -> void:
	pass


func tick(dt: float) -> void:
	_time += dt
	if not Rich.on:
		return
	var room: float = minf(1.0, v.atk._room())
	for u: Dictionary in v.sim.units:
		if not u.cargo.is_empty():
			for p: Dictionary in u.cargo:
				if p.firing:
					_streaming(p, dt, room)
		if u.kind == "herald":
			if randf() < 5.0 * dt * room:
				_cheer(u)
		elif u.kind == "prowler":
			if randf() < 2.0 * dt * room:
				var c: Vector2 = v.stands(u)
				v.atk.dust(c + Vector2(randf_range(-12, 12), randf_range(-6, 6)), "cyan", 1, 50.0, {"life": 0.3, "s": 1})
		elif u.kind == "battle_bus" and u.walking and randf() < 14.0 * dt * room:
			var back := 1.0 if Rich.left(u.face) else -1.0
			v.atk.puffs(v.atk._feet(u) + Vector2(back * 66.0, -4), 1, 50.0, {"col": "leather", "small": true, "dir": PI if back < 0 else 0.0, "cone": 1.0, "wide": 6.0, "life": 0.5})
		if u.get("fed_tick", -99) >= v.sim.tick - Kit.SIP and randf() < 2.5 * dt:
			v.atk._cross(v.px(v._unit_drawn(u)) + Vector2(randf_range(-9, 9), randf_range(-10, 4)), SOUP)
	for t: Dictionary in v.sim.turrets:
		if t.kind == "stew" and randf() < (4.0 if t.firing else 2.0) * dt * room:
			v.atk.puffs(v.px(t.pos) + Vector2(randf_range(-12, 12), -26), 1, 16.0, {"small": true, "wide": 3.0, "dir": -PI / 2.0, "cone": 1.0, "life": 0.9})


## True when the look of this event is done here.
func event(e: Dictionary) -> bool:
	match e.type:
		"jolt":
			_jolt(e)
			return true
		"cast":
			if e.ability == "mantle":
				_mantle(e)
				return true
	return false


## True when the zone is one of these units'.
func draw_zone(_ci: CanvasItem, _z: Dictionary) -> bool:
	return false


## Under every body, over them on the ground, and over the flyers.
func draw_floor(ci: CanvasItem) -> void:
	for u: Dictionary in v.sim.units:
		var picked: bool = u.id in v.selected
		match u.kind:
			"herald":
				_reach(ci, v.stands(u), D.stats("herald").passive.aura.radius * TILE, FLAG, picked, u.id)
			"science_balloon":
				if picked:
					Pix.ring(ci, v.stands(u), D.stats("science_balloon").passive.mantle.radius * TILE, Color(RAY[1], 0.5))
			"prowler":
				if picked:
					Pix.ring(ci, v.stands(u), D.stats("prowler").passive.jolt.radius * TILE, Color(RAY[1], 0.5))
	for t: Dictionary in v.sim.turrets:
		if t.kind == "stew":
			_reach(ci, v.px(t.pos), D.TURRETS.stew.range * TILE, SOUP, v.selected.has(t.get("owner", -1)), t.id)


func draw_over(ci: CanvasItem) -> void:
	for u: Dictionary in v.sim.units:
		if u.kind == "battle_bus" and not u.cargo.is_empty():
			_riders(ci, u)


func draw_air(_ci: CanvasItem) -> void:
	pass


## More chips for a unit's card: Card._fx(name, tip, good, left, strong) dictionaries.
func on_card(u: Dictionary) -> Array:
	var out: Array = []
	if u.get("fed_tick", -99) >= v.sim.tick - Kit.SIP:
		out.append(v.card._fx("Hot Soup", "Being healed.", 1))
	if u.get("mantle_cd", 0.0) > 0.0:
		out.append(v.card._fx("Recharging", "Next shield.", 0, u.mantle_cd))
	return out


## A faint ring on the floor with a slow wave running out to it.
func _reach(ci: CanvasItem, c: Vector2, r: float, col: Color, bright: bool, id: int) -> void:
	if not v.atk.view.grow(r).has_point(c):
		return
	Pix.ring(ci, c, r, Color(col, 0.6 if bright else 0.28))
	var k := fmod(_time * 0.4 + id * 0.17, 1.0)
	Pix.ring(ci, c, r * k, Color(col, 0.3 * (1.0 - k)), 1, 1.0, true)


## Sparks of gold off someone the flag drives on.
func _cheer(u: Dictionary) -> void:
	var r: float = D.stats("herald").passive.aura.radius
	var all: Array = v.sim.units
	for i in 4:
		var w: Dictionary = all[randi() % all.size()]
		if w.id != u.id and w.aura_rate > 0.0 and w.pos.distance_to(u.pos) <= r:
			v.atk.dust(v.px(v._unit_drawn(w)) + Vector2(randf_range(-12, 12), 14), "gold", 2, 20.0, {"life": 0.6, "lift": -90.0, "s": 1})
			return


func _jolt(e: Dictionary) -> void:
	var at: Vector2 = v.px(e.pos) - Vector2(0, 6)
	if not Rich.on:
		v.fx.ring(at, RAY[1], 6.0, e.radius * TILE, 0.25, 3.0)
		return
	v.fx.ring(at, RAY[2], 10.0, e.radius * TILE, 0.22, 2.0)
	v.atk._fxs("pop", at, 0.22, {"name": "cyan"})
	v.atk.dust(at, "cyan", 8, 190.0, {"life": 0.35, "drag": 4.0})
	for i in mini(6, e.to.size()):
		var to: Vector2 = v.px(e.to[i])
		v.atk._fxs("arc", at, 0.2, {"b": to, "name": "cyan", "delay": i * 0.012})
		v.atk.star(to, "cyan")


## A ray from under the basket to whoever gets the shield.
func _mantle(e: Dictionary) -> void:
	var at: Vector2 = v.px(e.pos)
	var u: Dictionary = v.sim.find(e.id)
	var w: Dictionary = v.sim.find(e.target)
	if w.has("face"):
		at = v.px(v._unit_drawn(w))
	if not Rich.on or not u.has("face"):
		v.fx.ring(at, RAY[1], TILE, TILE * 0.4, 0.3, 3.0)
		return
	var from: Vector2 = v.atk.unit_tip(u)
	v.atk._fxs("ray", from, 0.34, {"b": at, "cols": RAY, "w": 5, "delay": CAST})
	v.atk._fxs("pop", at, 0.3, {"name": "cyan", "delay": CAST})
	v.atk._fxs("star", from, 0.24, {"name": "cyan", "delay": CAST})
	v.atk.dust(at, "cyan", 14, 130.0, {"life": 0.5, "drag": 3.0, "delay": CAST})
	v.fx.ring(at, RAY[2], TILE * 1.1, TILE * 0.5, 0.4, 2.0)


# --- the bus ---

## The troops on the deck, cut off at the parapet as the bus is drawn this frame.
func _riders(ci: CanvasItem, u: Dictionary) -> void:
	var c: Vector2 = v.px(v._unit_drawn(u)) + v.anim.pose(u.id, u.face, 0.0, TILE).off
	if not v.atk.view.grow(TILE * 2.0).has_point(c):
		return
	var side := -1.0 if Rich.left(u.face) else 1.0
	if not Rich.has(u.kind):
		for i in u.cargo.size():
			v.Sprites.draw(ci, u.cargo[i].kind, 0, c + Vector2(Kit.SEATS[i % Kit.SEATS.size()] * side, Kit.DECK * 2.0) * TILE, TILE * 0.8, u.cargo[i].face, v.fx.base)
		return
	var bus: Dictionary = Rich._info[Rich.art(u.kind)]
	var k: Array = v.anim.clip(u.kind, u.id, {"face": u.face, "walking": u.walking, "time": v._time, "speed": v.sim.ustats(u).speed})
	var rocks: Array = bus.rocks.get(k[0], [0])
	var rail: float = (bus.deck - bus.n / 2.0 + rocks[posmod(k[1], rocks.size())]) * T
	# From the front, so nobody's back hides the face of the one behind.
	for i in u.cargo.size():
		var p: Dictionary = u.cargo[i]
		if Rich.has(p.kind):
			_rider(ci, p, c + Vector2(Kit.SEATS[i % Kit.SEATS.size()] * side * TILE, rail))
	# The battlement they stand behind.
	Rich.draw(ci, u.kind, "rail", 0, c + Vector2(0, rocks[posmod(k[1], rocks.size())] * T), Rich.left(u.face), v.fx.base)


## One rider down to the rail that `at` lies on.
func _rider(ci: CanvasItem, p: Dictionary, at: Vector2) -> void:
	var s: Dictionary = D.stats(p.kind)
	var look: Dictionary = Rich._info[Rich.art(p.kind)]
	var k: Array = v.anim.clip(p.kind, p.id, {"face": p.face, "ready": p.wind / D.WINDUP.get(s.role, 0.1) if p.wind > 0.0 else 0.0, "busy": s.role in ["ranged", "lob"] and p.target >= 0 and p.cd > 0.0,
		"loop": p.firing and s.role in ["cone", "heal"], "time": v._time, "speed": s.speed})
	if not look.anims.has(k[0]):
		return
	var cell := float(look.cell)
	var high := (cell + float(look.n)) / 2.0 - LEGS
	var frame := int(look.anims[k[0]][0]) + posmod(k[1], int(look.anims[k[0]][1]))
	v.atk.seats[p.id] = at + Vector2(0, (cell / 2.0 - high) * T) - v.px(p.pos)
	var sheet := Rich._load(Rich.art(p.kind) + "_sheet.png")
	Rich._blit(ci, sheet, Rect2(Rich.cell_at(sheet, frame, int(cell)), Vector2(cell, high)), at - Vector2(0, high * T / 2.0), Rich.left(p.face), v.fx.base, Color.WHITE)
	if p.firing and s.role == "heal":
		var to: Dictionary = v.sim.find(p.target)
		if to.has("face"):
			v.atk._heal_beam(ci, v.px(p.pos) + Rich.tip(p.kind, p.face), v.px(v._unit_drawn(to)), v.atk.HEAL)


## A rider's flame, or the light a healer sends over the side.
func _streaming(p: Dictionary, dt: float, room: float) -> void:
	var s: Dictionary = D.stats(p.kind)
	var at: Vector2 = v.px(p.pos) + Rich.tip(p.kind, p.face)
	if not v.atk._seen(at):
		return
	if s.role == "cone":
		v.atk._stream(at, v.px(p.pos), p.aim, s.range + 0.5, v.atk.family(p.kind), dt * room, false)
	elif randf() < 5.0 * dt:
		var to: Dictionary = v.sim.find(p.target)
		if to.has("face"):
			v.atk._cross(v.px(v._unit_drawn(to)) + Vector2(randf_range(-9, 9), randf_range(-10, 4)), v.atk.HEAL)
