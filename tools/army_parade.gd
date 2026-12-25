extends SceneTree
## The commanders' armies on parade, one at a time: everybody stands, walks and strikes in turn, in the look
## tools/pixel/rich/army_*.py gave them (docs/missions/commanders.md).
## godot --path . -s tools/army_parade.gd -- [marshal|shepherd|fence|stoker|architect|gardener] [out=DIR secs=S fps=F]
## Left and right change army, space pauses, Escape quits. `out` saves frames instead.

const Rich := preload("res://view/rich.gd")
const Ui := preload("res://view/ui.gd")
const ARMIES := [
	["marshal", "The Marshal", [["rigger", "Rigger"], ["conscript", "Conscript"], ["archer", "Line Rifle"], ["guard", "Shieldman"], ["medic", "Surgeon"], ["flamer", "Blue Burner"], ["sapper", "Sapper"], ["howitzer", "Siege Gun"], ["walker", "Strider"], ["war_engine", "The Great Organ"]]],
	["shepherd", "The Shepherd", [["pack_grub", "Kid"], ["puffer", "Lamb"], ["wolf", "Hound"], ["quillback", "Thornback"], ["nurse", "Lamp Raven"], ["nest", "Cradle"], ["husk_shepherd", "The Shepherd"], ["rhino", "Great Ram"], ["mammoth", "Old Mammoth"], ["brood_matron", "The Old Ewe"]]],
	["fence", "The Fence", [["porter", "Porter"], ["fence", "The Fence"], ["grease_monk", "Grease Monk"], ["fuse_sister", "Fuse Sister"], ["sage", "Sage"], ["night_agent", "Night Agent"], ["harpooner", "Harpooner"], ["warden", "Warden"], ["iron_sergeant", "Iron Sergeant"], ["cruiser", "Stolen Cruiser"]]],
	["stoker", "The Stoker", [["tick", "Tick"], ["snapmine", "Ant Lion"], ["buggy", "Pillbug"], ["borer", "Borer"], ["bomber", "Firefly"], ["howitzer", "Scorpion"], ["walker", "Mantis"], ["mammoth", "Hammerclaw"], ["war_engine", "The Crucible"]]],
	["architect", "The Architect", [["gold_seed", "Seed"], ["thornblade", "Crescents"], ["bramble", "Prism Strider"], ["bulb", "Halo"], ["ironbark", "Bulwark"], ["howitzer", "Dial"], ["sun_reed", "Heron"], ["storm_lotus", "Moon Barque"], ["canopy_ark", "The Seraph"]]],
	["gardener", "The Gardener", [["sprig", "Sprig"], ["twinbud", "Twinbud"], ["thornblade", "Thornblade"], ["bulb", "Bulb Ward"], ["sporecaller", "Sporecaller"], ["bramble", "Bramble"], ["ironbark", "Ironbark"], ["sun_reed", "Sun Reed"], ["dew_lens", "Dew Lens"], ["root_smith", "Root Smith"], ["elder_bloom", "Elder Bloom"]]],
]
const D := preload("res://sim/squad_defs.gd")


class Stage extends Node2D:
	var at := 0
	var time := 0.0
	var paused := false

	func _process(delta: float) -> void:
		if not paused:
			time += delta
		queue_redraw()

	func _unhandled_input(e: InputEvent) -> void:
		if not (e is InputEventKey and e.pressed):
			return
		match e.keycode:
			KEY_LEFT: at = posmod(at - 1, ARMIES.size())
			KEY_RIGHT: at = posmod(at + 1, ARMIES.size())
			KEY_SPACE: paused = not paused
			KEY_ESCAPE: get_tree().quit()
			_: return
		time = 0.0 if e.keycode in [KEY_LEFT, KEY_RIGHT] else time

	## Stands, walks, strikes twice, and goes round.
	func _clip(kind: String, t: float) -> Array:
		var k := fmod(t, 7.0)
		if k > 2.0 and k < 4.4:
			var n := Rich.count(kind, "walk")
			return ["walk", int((k - 2.0) * 9.0)] if n > 0 else ["idle", int(t * 5.0)]
		if k >= 4.6:
			var s := fmod(k - 4.6, 1.2)
			for name: String in ["loop@2", "loop"]:
				if Rich.count(kind, name) > 0:
					return [name, int(t * 12.0)]
			for part: Array in [["wind", 0.0, 0.35], ["hit", 0.35, 0.65], ["rest", 0.65, 0.95]]:
				for name: String in [part[0] + "@2", part[0]]:
					var n := Rich.count(kind, name)
					if n > 0 and s >= part[1] and s < part[2]:
						return [name, int((s - part[1]) / (part[2] - part[1]) * n)]
		var still := Rich.count(kind, "idle")
		return ["idle", int(t * (5.0 if still > 2 else 1.8))]

	func _draw() -> void:
		var win := Vector2(get_viewport_rect().size)
		draw_rect(Rect2(Vector2.ZERO, win), Ui.BG)
		var army: Array = ARMIES[at]
		Rich.army = army[0]
		Ui.text(self, Vector2(win.x / 2.0, 44), army[1], Ui.HEAD, Ui.TEXT)
		# The small ones in front, the big ones behind them, all at one scale.
		var half := ceili(army[2].size() * 0.55)
		var rows: Array = [army[2].slice(half), army[2].slice(0, half)]
		var widths: Array = rows.map(func(r: Array) -> float: return r.reduce(func(w: float, e: Array) -> float: return w + Rich.dims(e[0]).x + 84.0, 0.0))
		var zoom := maxf(1.0, floorf(minf(win.x * 0.96 / maxf(widths[0], widths[1]), win.y / 560.0) * Rich.T)) / Rich.T # whole screen pixels to an art pixel
		for n in 2:
			var ground := win.y * (0.58 if n == 0 else 0.9)
			draw_rect(Rect2(0, ground, win.x, win.y - ground), Ui.CARD.darkened(0.08 * (1 - n)))
			draw_rect(Rect2(0, ground, win.x, 3), Ui.LINE)
			var x: float = (win.x - widths[n] * zoom) / 2.0
			for i in rows[n].size():
				var e: Array = rows[n][i]
				var kind: String = e[0]
				var d := Rich.dims(kind) * zoom
				x += 42.0 * zoom
				var c := _clip(kind, time + i * 0.17)
				var up := 34.0 * zoom + 6.0 * sin(time * 2.0 + i) if D.stats(kind).get("air", false) else 0.0
				var p := Vector2(x + d.x / 2.0, ground + 14.0 - d.y / 2.0 - up)
				draw_rect(Rect2(p.x - d.x * 0.34, ground + 10, d.x * 0.68, 6), Color(0, 0, 0, 0.3))
				draw_set_transform(p.round(), 0.0, Vector2.ONE * zoom)
				Rich.draw(self, kind, c[0], c[1], Vector2.ZERO, false)
				draw_set_transform(Vector2.ZERO)
				Ui.text(self, Vector2(p.x, ground + 30), e[1], Ui.TINY, Ui.MUTED)
				x += d.x + 42.0 * zoom


func _initialize() -> void:
	Rich.enable(true)
	var opts := {}
	var stage := Stage.new()
	for a: String in OS.get_cmdline_user_args():
		if "=" in a:
			opts[a.get_slice("=", 0)] = a.get_slice("=", 1)
		for i in ARMIES.size():
			if ARMIES[i][0] == a:
				stage.at = i
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1280, 720)
	root.title = "Armies"
	root.add_child(stage)
	if not opts.has("out"):
		return
	DirAccess.make_dir_recursive_absolute(opts.out)
	stage.paused = true
	var fps := float(opts.get("fps", "15"))
	for i in int(float(opts.get("secs", "7")) * fps):
		stage.time = i / fps
		await process_frame
		await process_frame
		root.get_texture().get_image().save_png("%s/%04d.png" % [opts.out, i])
	quit()
