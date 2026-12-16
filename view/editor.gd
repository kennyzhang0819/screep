extends RefCounted

const Art := preload("res://view/art.gd")
const Defs := preload("res://sim/defs.gd")
const Sim := preload("res://sim/sim.gd")
const TOOLS := ["Path","Erase","rock","outcrop","bush","berries","oak","lake",
	"reeds","tree","books","sock","toybox","laundry"]
const ACTIONS := ["New","Undo","Original","Load","Cancel","Save & play"]
var save_path := "user://grove-map.json"
var game: Node2D
var cells: Array[Vector2i] = []
var props: Array = []
var history: Array = []
var tool := "Path"
var message := ""
var dragging := false
var last := Vector2i(-1,-1)
var preview: Sim

func _init(owner: Node2D) -> void:
	game = owner
	read_map(game.room)

func read_map(data: Dictionary) -> void:
	cells.clear()
	props = data.props.duplicate(true)
	for pair in data.path:
		var c := Vector2i(pair[0],pair[1])
		if not cells.is_empty():
			var step := (c - cells[-1]).sign()
			if c == cells[-1]:
				continue
			while cells[-1] + step != c and cells.size() < 96:
				cells.append(cells[-1] + step)
		cells.append(c)
	refresh()

func data_for_play() -> Dictionary:
	var data: Dictionary = game.original.duplicate(true)
	data.compact = true
	data.props = props.duplicate(true)
	data.path = []
	for c in cells:
		data.path.append([c.x,c.y])
	return data

func refresh() -> void:
	preview = Sim.new()
	game.trail.visible = not cells.is_empty()
	if game.trail.visible:
		preview.load_room(data_for_play())
		game.trail.rebuild(preview,game.ORIGIN,game.TILE)

func snapshot() -> void:
	history.append([cells.duplicate(),props.duplicate(true)])
	if history.size() > 100:
		history.pop_front()

func action(label: String) -> void:
	message = ""
	match label:
		"Cancel":
			game.editor = null
			game.trail.visible = true
			game.trail.rebuild(game.sim,game.ORIGIN,game.TILE)
		"Undo":
			if history.size():
				var old: Array = history.pop_back()
				cells = old[0]
				props = old[1]
				refresh()
		"Original":
			snapshot()
			read_map(game.original)
		"New":
			snapshot()
			cells.clear()
			props.clear()
			tool = "Path"
			refresh()
		"Load":
			if not FileAccess.file_exists(save_path):
				message = "No saved map yet"
				return
			var data = JSON.parse_string(FileAccess.get_file_as_string(save_path))
			if not valid(data):
				message = "Invalid save"
				return
			snapshot()
			read_map(data)
		"Save & play":
			if cells.size() < 3:
				message = "Draw at least three tiles"
				return
			var data := data_for_play()
			var file := FileAccess.open(save_path,FileAccess.WRITE)
			if not file or not file.store_string(JSON.stringify(data)):
				message = "Could not save map"
				return
			file.close()
			game.room = data
			game.editor = null
			game.trail.visible = true
			game.restart()

func valid(data: Variant) -> bool:
	if not data is Dictionary or not data.get("path") is Array or not data.get("props") is Array:
		return false
	var used := {}
	var prev := Vector2i.ZERO
	for pair in data.path:
		if not valid_pair(pair):
			return false
		var c := Vector2i(pair[0],pair[1])
		if used.has(c) or (used.size() and (prev-c).length_squared()!=1):
			return false
		used[c] = true
		prev = c
	for item in data.props:
		if not item is Dictionary or not Defs.PROPS.has(item.get("kind")) or not valid_pair(item.get("at")):
			return false
		var size: Vector2i = Defs.PROPS[item.kind].size
		for x in size.x:
			for y in size.y:
				var c := Vector2i(item.at[0],item.at[1])+Vector2i(x,y)
				if used.has(c) or not game.sim.in_bounds(c):
					return false
				used[c] = true
	return data.path.size() >= 3

func valid_pair(pair: Variant) -> bool:
	return pair is Array and pair.size()==2 and typeof(pair[0]) in [TYPE_FLOAT,TYPE_INT] and typeof(pair[1]) in [TYPE_FLOAT,TYPE_INT] and game.sim.in_bounds(Vector2i(pair[0],pair[1]))

func prop_index(c: Vector2i) -> int:
	for i in props.size():
		var p: Dictionary = props[i]
		if Rect2i(Vector2i(p.at[0],p.at[1]),Defs.PROPS[p.kind].size).has_point(c):
			return i
	return -1

func paint(c: Vector2i) -> void:
	if not game.sim.in_bounds(c) or last == c:
		return
	last = c
	message = ""
	var idx := prop_index(c)
	if tool == "Path":
		if cells.has(c):
			cells.resize(cells.find(c)+1)
		elif cells.is_empty():
			if idx >= 0:
				message = "Erase the obstacle first"
				return
			cells.append(c)
		else:
			var start := cells.size()
			while cells[-1] != c:
				var d := c-cells[-1]
				var next := cells[-1]+(Vector2i(signi(d.x),0) if absi(d.x)>=absi(d.y) else Vector2i(0,signi(d.y)))
				if prop_index(next)>=0 or cells.has(next):
					cells.resize(start)
					message = "Route blocked"
					return
				cells.append(next)
		refresh()
	elif tool == "Erase":
		if idx>=0:
			props.remove_at(idx)
		elif cells.has(c):
			cells.resize(cells.find(c))
			refresh()
	else:
		var size: Vector2i = Defs.PROPS[tool].size
		for x in size.x:
			for y in size.y:
				var at := c+Vector2i(x,y)
				if not game.sim.in_bounds(at) or cells.has(at) or prop_index(at)>=0:
					message = "Choose free ground"
					return
		props.append({"kind":tool,"at":[c.x,c.y]})

func pointer(at: Vector2, down: bool, motion: bool) -> void:
	if not down:
		dragging = false
		return
	var cell := Vector2i(((at-game.ORIGIN)/game.TILE).floor())
	if not motion:
		dragging = false
		message = ""
		for i in ACTIONS.size():
			if button(i).has_point(at):
				action(ACTIONS[i])
				return
		for i in TOOLS.size():
			if slot(i).has_point(at):
				tool = TOOLS[i]
				return
		if game.sim.in_bounds(cell):
			dragging = true
			last = Vector2i(-1,-1)
			snapshot()
	if dragging:
		paint(cell)

func button(i: int) -> Rect2:
	return Rect2(548+i*120,game.screen.position.y+12,114,48)

func slot(i: int) -> Rect2:
	return Rect2(12 if i < 8 else 1140,81+(i%8)*79,128,72)

func draw(ui: Node2D) -> void:
	ui.draw_rect(Rect2(game.screen.position,Vector2(game.screen.size.x,72)),Color("061f30"))
	Art.text(ui,Vector2(82,game.screen.position.y+35),"Map editor",23,Color.WHITE,5)
	var hint := "Drag from portal to shrine" if tool=="Path" else "Click or drag on the grid"
	Art.text(ui,Vector2(350,game.screen.position.y+35),message if message else hint,19,Color.SALMON if message else Color("a8f4ed"),4)
	for i in ACTIONS.size():
		var r := button(i)
		Art.panel(ui,r,Color("267959") if i==5 else Color("16445a"),11,2)
		Art.text(ui,r.get_center(),ACTIONS[i],17,Color.WHITE,3)
	for i in TOOLS.size():
		var r := slot(i)
		var key: String = TOOLS[i]
		Art.panel(ui,r,Color("247f72") if key==tool else Color("102f43"),10,2)
		if i<2:
			Art.text(ui,r.get_center(),key,20,Color.WHITE,4)
		else:
			Art.inked(ui,"prop_"+key,Rect2(r.position+Vector2(42,1),Vector2(44,44)))
			Art.text(ui,r.get_center()+Vector2(0,19),Defs.PROPS[key].name,15,Color.WHITE,3)
	var tile: float = game.TILE
	for x in 12:
		for y in 8:
			ui.draw_rect(Rect2(game.px(Vector2(x,y)),Vector2.ONE*tile),Color(1,1,1,0.18),false,1)
	for p in props:
		Art.inked(ui,"prop_"+p.kind,Rect2(game.px(Vector2(p.at[0],p.at[1])),Vector2(Defs.PROPS[p.kind].size)*tile))
	if cells.size():
		Art.inked(ui,"closet",Rect2(game.px(cells[0]),Vector2.ONE*tile))
	if cells.size()>1:
		Art.inked(ui,"bed",Rect2(game.px(cells[-1]),Vector2.ONE*tile))
	Art.text(ui,Vector2(1204,576),"%d tiles" % cells.size(),19,Color.WHITE,4)
	for i in 4:
		Art.text(ui,Vector2(1204,618+i*23),["New clears","the board.","Tap a bend","to trim."][i],16,Color.WHITE,3)
