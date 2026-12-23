extends RefCounted
## Test maps: rooms of the given layouts in a straight line, the nest at the right, the hive at the left.

const D := preload("res://sim/squad_defs.gd")
const ROW := 12 # the middle row of everything


static func lay(sim: RefCounted, ids: Array) -> void:
	var plan := {"rooms": [], "halls": [], "vault": Rect2i(2, ROW - D.VAULT / 2, D.VAULT, D.VAULT)}
	var x := 2 + D.VAULT + D.VAULT_GAP
	plan.castle = Rect2i(x, ROW - 4, 9, 9)
	plan.hive = Vector2i(x + 1, ROW)
	x += 9
	for id: String in ids:
		var size: Vector2i = D.ROOMS[id].size
		plan.halls.append(Rect2i(x, ROW - D.HALL / 2, D.HALL, D.HALL))
		x += D.HALL
		plan.rooms.append({"id": id, "at": Vector2i(x, ROW - size.y / 2)})
		x += size.x
	plan.halls.append(Rect2i(x, ROW - D.HALL / 2, D.HALL, D.HALL))
	x += D.HALL
	plan.nest = Rect2i(Vector2i(x, ROW - D.NEST_YARD.y / 2), D.NEST_YARD)
	plan.size = Vector2i(x + D.NEST_YARD.x + 2, 25)
	sim.lay_out(plan)
