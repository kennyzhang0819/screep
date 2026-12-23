extends SceneTree
## Unit tracker report: counts docs/units/catalog.csv per pack and status, and checks it.
## godot --headless --path . -s tools/units_status.gd [-- --todo]
## Errors (exit 1): unknown pack, unknown emoji, duplicate or reserved kind, bad status, path_of pointing nowhere,
## a kind marked implemented/in_progress that no pack JSON defines.
## Warnings: emoji used twice, pack JSON kinds missing from the catalog, emoji or pack that differ from the JSON.

const CATALOG := "res://docs/units/catalog.csv"
const EMOJI_INDEX := "res://art/fluent/index.json"
const PACK_DIR := "res://data/squad/packs/"
## The game's packs (data/squad/packs/<id>.json), plus "later" for rows parked until a pack fits them.
const PACKS := ["humans", "beasts", "plants", "specials", "later"]
const STATUSES := ["implemented", "in_progress", "designed", "idea", "merged", "cut"]
const ABILITIES := ["", "none", "passive", "mode", "auto", "active"]
## Kinds the squad game already uses for bugs, turrets and the hive.
const RESERVED := ["basic", "brute", "slinger", "runner", "spitter", "bloater", "seer", "ghoul", "caller", "hulk", "fast", "tank", "boss", "glue", "flame", "mortar", "lightning", "laser", "autogun", "stew", "briar", "base", "stone", "hive"]
## Bug and turret emoji, so a unit never looks like an enemy or a turret.
const RESERVED_EMOJI := ["🧟", "🧟‍♂️", "🪳", "🪲", "🦂", "🕷️", "🍯", "🔥", "💣", "⚡", "🔦", "🪨", "🏰"]


func _init() -> void:
	var errors: Array[String] = []
	var warnings: Array[String] = []
	var rows := _read_csv(CATALOG)
	if rows.is_empty():
		print("cannot read ", CATALOG)
		quit(1)
		return
	var emoji_ok: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(EMOJI_INDEX))
	var game_pack := {}
	var game := _game_kinds(game_pack)

	var kinds := {}
	var emoji_of := {}
	var packs: Array[String] = []
	var counts := {} # pack -> status -> n
	for r: Dictionary in rows:
		var pack: String = r.pack if r.pack != "" else "(none)"
		if not r.pack in PACKS:
			errors.append("%s: unknown pack '%s'" % [_label(r), r.pack])
		if not pack in packs:
			packs.append(pack)
		if not counts.has(pack):
			counts[pack] = {}
		counts[pack][r.status] = counts[pack].get(r.status, 0) + 1
		if not r.status in STATUSES:
			errors.append("%s: unknown status '%s'" % [_label(r), r.status])
		if not r.ability_kind in ABILITIES:
			errors.append("%s: unknown ability_kind '%s'" % [_label(r), r.ability_kind])
		var kind: String = r.screep_kind
		if kind == "":
			if r.status in ["merged", "cut"]:
				continue
			errors.append("%s: no screep_kind" % _label(r))
			continue
		if kinds.has(kind):
			errors.append("duplicate screep_kind '%s'" % kind)
		kinds[kind] = r
		if kind in RESERVED:
			errors.append("screep_kind '%s' is a bug or turret kind" % kind)
		if not emoji_ok.has(r.emoji):
			errors.append("%s: emoji '%s' is not in art/fluent/index.json" % [kind, r.emoji])
		elif r.emoji in RESERVED_EMOJI:
			errors.append("%s: emoji '%s' is a bug or turret" % [kind, r.emoji])
		emoji_of[r.emoji] = emoji_of.get(r.emoji, []) + [kind]
		if r.status in ["implemented", "in_progress"] and not game.is_empty() and not game.has(kind):
			errors.append("%s is %s but no pack JSON defines it" % [kind, r.status])
		if game.has(kind) and game[kind] != "" and game[kind] != r.emoji:
			warnings.append("%s: catalog emoji %s, pack JSON %s" % [kind, r.emoji, game[kind]])
		if game_pack.has(kind) and game_pack[kind] != r.pack:
			warnings.append("%s: catalog pack %s, pack JSON %s" % [kind, r.pack, game_pack[kind]])
	for r: Dictionary in rows:
		if r.path_of != "" and not kinds.has(r.path_of):
			errors.append("%s: path_of '%s' is not a kind" % [_label(r), r.path_of])
	# A path may share its base's emoji (paths are the same unit with new gear); other repeats warn.
	var base_of := {}
	for r: Dictionary in rows:
		if r.screep_kind != "":
			base_of[r.screep_kind] = r.path_of if r.path_of != "" else r.screep_kind
	for e: String in emoji_of:
		var families := {}
		for k: String in emoji_of[e]:
			families[base_of.get(k, k)] = true
		if families.size() > 1:
			warnings.append("emoji %s used by %s" % [e, ", ".join(emoji_of[e])])
	for k: String in game:
		if not kinds.has(k):
			warnings.append("pack JSON kind '%s' is not in the catalog" % k)

	_print_table(packs, counts)
	if "--todo" in OS.get_cmdline_user_args():
		print("\nnext up (priority 1, designed):")
		for r: Dictionary in rows:
			if r.status == "designed" and r.priority == "1":
				print("  %-14s %-10s %s %s" % [r.screep_kind, r.pack, r.emoji, r.ability_idea])
	for w in warnings:
		print("warning: ", w)
	for e in errors:
		print("ERROR: ", e)
	print("%d rows, %d kinds, %d errors, %d warnings" % [rows.size(), kinds.size(), errors.size(), warnings.size()])
	quit(1 if errors.size() > 0 else 0)


func _label(r: Dictionary) -> String:
	return r.screep_kind if r.screep_kind != "" else "row '%s'" % r.source_name


func _read_csv(path: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return out
	var head := f.get_csv_line()
	while not f.eof_reached():
		var line := f.get_csv_line()
		if line.size() < head.size():
			continue
		var r := {}
		for i in head.size():
			r[head[i]] = line[i]
		out.append(r)
	return out


## kind -> emoji for every unit and variant in the pack JSON files (plain data, no game code);
## fills `pack_of` with kind -> pack id.
func _game_kinds(pack_of: Dictionary) -> Dictionary:
	var out := {}
	if not DirAccess.dir_exists_absolute(PACK_DIR):
		return out
	for file in DirAccess.get_files_at(PACK_DIR):
		if not file.ends_with(".json"):
			continue
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(PACK_DIR + file))
		if not data is Dictionary:
			continue
		for group in ["units", "variants"]:
			var d: Dictionary = data.get(group, {})
			for k: String in d:
				out[k] = d[k].get("emoji", "")
				pack_of[k] = file.get_slice(".", 0)
	return out


func _print_table(packs: Array[String], counts: Dictionary) -> void:
	var cols := STATUSES
	var head := "%-12s" % "pack"
	for c in cols:
		head += "%12s" % c
	head += "%8s" % "total"
	print(head)
	var totals := {}
	for p in packs:
		var line := "%-12s" % p
		var sum := 0
		for c in cols:
			var n: int = counts[p].get(c, 0)
			totals[c] = totals.get(c, 0) + n
			sum += n
			line += "%12s" % (str(n) if n > 0 else "-")
		print(line + "%8d" % sum)
	var line := "%-12s" % "all"
	var sum := 0
	for c in cols:
		line += "%12d" % totals.get(c, 0)
		sum += totals.get(c, 0)
	print(line + "%8d" % sum)
