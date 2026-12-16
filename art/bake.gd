extends SceneTree
## Offline importer. RGB = edge-extended paint, alpha = signed distance.
const SIDE := 384
const RANGE := 48.0
const SHEETS := {
	"meadow": ["prop_bush", "prop_berries", "prop_oak", "prop_outcrop", "prop_lake", "prop_reeds"],
	"monsters": ["enemy_crawler", "enemy_skitter", "enemy_shellback", "enemy_shade",
		"enemy_splitter", "enemy_moth", "enemy_boogeyman", "prop_rock", "prop_tree"],
	"shots": ["shot_slingshot", "shot_bubble", "shot_mortar"],
	"td_slingshot": ["tower_slingshot_1_base", "tower_slingshot_1_head", "tower_slingshot_2_base", "tower_slingshot_2_head", "tower_slingshot_3_base", "tower_slingshot_3_head"],
	"td_bubble": ["tower_bubble_1_base", "tower_bubble_1_head", "tower_bubble_2_base", "tower_bubble_2_head", "tower_bubble_3_base", "tower_bubble_3_head"],
	"td_mortar": ["tower_mortar_1_base", "tower_mortar_1_head", "tower_mortar_2_base", "tower_mortar_2_head", "tower_mortar_3_base", "tower_mortar_3_head"],
	"td_robot": ["tower_robot_1_base", "tower_robot_1_head", "tower_robot_2_base", "tower_robot_2_head", "tower_robot_3_base", "tower_robot_3_head"],
	"td_nightlight": ["tower_nightlight_1_base", "tower_nightlight_1_head", "tower_nightlight_2_base", "tower_nightlight_2_head", "tower_nightlight_3_base", "tower_nightlight_3_head"],
	"td_piggy": ["tower_piggy_1_base", "tower_piggy_1_head", "tower_piggy_2_base", "tower_piggy_2_head", "tower_piggy_3_base", "tower_piggy_3_head"],
	"scenery": ["prop_toybox", "prop_books", "prop_sock", "prop_laundry", "bed", "closet"],
	"frost": ["prop_snowbush", "prop_iceboulder", "prop_pine", "prop_icepond"],
	"dunes": ["prop_drybush", "prop_sandstone", "prop_cactus", "prop_oasis"],
	"ember": ["prop_ashbush", "prop_obsidian", "prop_spire", "prop_lavapool"]
}


func _initialize() -> void:
	for sheet in SHEETS:
		var img := Image.new()
		var path := "res://art/masters/%s.png" % sheet
		if img.load_png_from_buffer(FileAccess.get_file_as_bytes(path)) != OK:
			push_error(path)
			quit(1)
			return
		var cell := img.get_size() / 3
		for i in range(SHEETS[sheet].size()):
			var name: String = SHEETS[sheet][i]
			var sprite := img.get_region(Rect2i(Vector2i(i%3, i/3)*cell, cell))
			if not bake(sprite, name, sheet.begins_with("td_")):
				push_error("Invalid sprite: " + name)
				quit(1)
				return
		print("Baked ", sheet)
	quit()


## Tower parts keep the whole cell so base and head share one pivot.
func bake(cell: Image, sprite_name: String, whole_cell := false) -> bool:
	# Ignore translucent light spill and leave space for ink outside the silhouette.
	var bounds := Rect2i()
	for y in cell.get_height():
		for x in cell.get_width():
			if cell.get_pixel(x,y).a > 0.65:
				bounds = bounds.merge(Rect2i(x,y,1,1)) if bounds.has_area() else Rect2i(x,y,1,1)
	if not bounds.has_area():
		return false
	if whole_cell:
		bounds = Rect2i(Vector2i.ZERO, cell.get_size())
	var src := cell.get_region(bounds)
	var size := Vector2i(Vector2(bounds.size) * (288.0 / bounds.size[bounds.size.max_axis_index()]))
	src.resize(size.x,size.y,Image.INTERPOLATE_LANCZOS)
	var canvas := Image.create(SIDE,SIDE,false,Image.FORMAT_RGBA8)
	canvas.blit_rect(src,Rect2i(Vector2i.ZERO,size),(Vector2i(SIDE,SIDE)-size)/2)
	var bytes := canvas.get_data()
	var inside := PackedByteArray()
	inside.resize(SIDE*SIDE)
	for i in inside.size():
		inside[i] = int(bytes[4*i+3] >= 160)
	var solid := nearest(inside,1)
	var clear := nearest(inside,0)
	for i in inside.size():
		var j := clear[i] if inside[i] else solid[i]
		var dx := (i%SIDE)-(j%SIDE)
		var dy := (i/SIDE)-(j/SIDE)
		var distance := sqrt(dx*dx+dy*dy)-0.5
		if not inside[i]:
			distance = -distance
			for k in 3:
				bytes[i*4+k] = bytes[j*4+k]
		bytes[i*4+3] = clampi(roundi(127.5+distance*127.5/RANGE),0,255)
	var result := Image.create_from_data(SIDE,SIDE,false,Image.FORMAT_RGBA8,bytes)
	return result.save_png("res://assets/sprites/"+sprite_name+".png") == OK


# Exact Euclidean nearest-site transform. Scan rows, then take the lower
# envelope of the squared-distance parabolas in each column.
func nearest(mask: PackedByteArray, value: int) -> PackedInt32Array:
	var rows := PackedInt32Array()
	var result := PackedInt32Array()
	rows.resize(mask.size())
	result.resize(mask.size())
	for y in SIDE:
		var left := -SIDE*2
		var right := SIDE*3
		for x in SIDE:
			var i := y*SIDE+x
			if mask[i] == value:
				left = x
			rows[i] = left
		for x in range(SIDE-1,-1,-1):
			var i := y*SIDE+x
			if mask[i] == value:
				right = x
			if right-x < x-rows[i]:
				rows[i] = right
	var sites := PackedInt32Array()
	var starts := PackedFloat64Array()
	sites.resize(SIDE)
	starts.resize(SIDE)
	for x in SIDE:
		var top := -1
		for y in SIDE:
			var u := rows[y*SIDE+x]
			if u < 0 or u >= SIDE:
				continue
			var cross := -INF
			while top >= 0:
				var prev := sites[top]
				var v := rows[prev*SIDE+x]
				cross = ((x-u)*(x-u)+y*y-(x-v)*(x-v)-prev*prev)/(2.0*(y-prev))
				if cross > starts[top]:
					break
				top -= 1
			top += 1
			sites[top] = y
			starts[top] = cross if top > 0 else -INF
		var k := 0
		for y in SIDE:
			while k < top and starts[k+1] <= y:
				k += 1
			var base := sites[k]*SIDE
			result[y*SIDE+x] = base+rows[base+x]
	return result
