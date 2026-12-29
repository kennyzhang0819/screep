extends SceneTree
## Every word a player reads in a unit's box, of every unit of data/rounds/texts.json for every hero, as the card itself puts it together: to hold two versions of the texts
## against each other, word for word.
## godot --headless --path . -s tools/unit_texts.gd -- OUT.json            writes them all down
## godot --headless --path . -s tools/unit_texts.gd -- OUT.json WAS.json   and says what is not as it was; exit code 1 if anything is

const View := preload("res://view/rounds_view.gd")
const Words := preload("res://view/words.gd")
const Texts := preload("res://view/texts.gd")
const Clash := preload("res://sim/clash.gd")
const R := preload("res://sim/rounds_defs.gd")
const D := preload("res://sim/squad_defs.gd")


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var all := {}
	for who: String in R.COMMANDERS:
		all[who] = await _of(who)
	FileAccess.open(args[0], FileAccess.WRITE).store_string(JSON.stringify(all, "\t"))
	var bad := 0
	if args.size() > 1:
		bad = _apart(all, JSON.parse_string(FileAccess.get_file_as_string(args[1])))
	print("%d heroes, %d boxes each%s" % [all.size(), all.values()[0].size(), "" if args.size() < 2 else ", %d differ" % bad])
	quit(int(bad > 0))


## What a player with this hero reads: "kind level" -> {says, asleep: what its picture says while it sleeps, squares: [[name, icon, tip]]}.
func _of(who: String) -> Dictionary:
	var v := View.new()
	v.picked = who
	v.hide() # only its words are wanted
	root.add_child(v)
	await process_frame
	v.set_process(false)
	Words.who = v.run.who
	var out := {}
	var t: Dictionary = v.run.town()
	t.houses = [{"plot": 0, "kind": "guard", "makes": "guard", "level": 1}]
	t.hero = false
	var c := Clash.new()
	c.open(t, View.NOBODY, 1)
	var s: RefCounted = c.sides[0]
	for level in [1, 2, 3]:
		for kind: String in Texts.ALL.units:
			var u: Dictionary = s._add_unit(kind, Vector2(10.0, 9.5), level)
			v.with_side(s, func() -> void:
				Words.power = s.rank_power(u)
				out["%s %d" % [kind, level]] = {"says": v.says(kind), "asleep": Words.about(kind) if D.stats(kind).get("passive", {}).has("wakes") else "", "squares": v.card.squares_of(u).map(func(q: Dictionary) -> Array: return [q.name, q.icon, q.tip])}
				Words.power = 1.0)
			s.units.erase(u)
			s._ids.erase(u.id)
	return out


func _apart(now: Dictionary, was: Dictionary) -> int:
	var bad := 0
	for who: String in now:
		for box: String in now[who]:
			var a: Dictionary = was.get(who, {}).get(box, {})
			var b: Dictionary = now[who][box]
			if a.is_empty():
				bad += 1
				print("%s, %s was not there" % [who, box])
			for what: String in a:
				if b.has(what) and a[what] != b[what]:
					bad += 1
					print("%s, %s, %s:\n  was %s\n  is  %s" % [who, box, what, a[what], b.get(what)])
	return bad
