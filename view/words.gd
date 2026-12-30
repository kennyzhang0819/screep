extends RefCounted
## The words a player reads about units, with their numbers filled in from the stats (docs/squad.md, Words). What is told of a unit in rounds is in
## data/rounds/texts.json (view/texts.gd); what else is here is for the old modes, the guns and the names.

const D := preload("res://sim/squad_defs.gd")
const Auto := preload("res://sim/mission_auto.gd")
const R := preload("res://sim/rounds_defs.gd")
const Sprites := preload("res://view/sprites.gd")
const Texts := preload("res://view/texts.gd")
const Venom := preload("res://sim/kit_plants_venom.gd")

## The commander on screen, for his own words: `says` (kind -> sentence), `calls` (ability -> name).
static var who := {}

## Rule numbers a text can name as `{game:...}`.
static var GAME := {"auto": D.AUTO, "bounce": D.BOUNCE, "energy": D.ENERGY, "bark_delay": D.BARK_DELAY, "rest": Auto.REST, "stealth": D.STEALTH, "hop": Auto.HOP_AT, "crowd": Auto.LEAST, "guns": R.PACKS.humans.guns, "far": R.FAR, "venom": Venom.BITE, "marked": Venom.MARKED, "walls": R.PACKS.humans.walls, "feed": preload("res://sim/mission_knacks.gd").FEED}

## What players see each ability called; the ids in the data are only for the code.
static var NAMES := _with("name", {"brace": "Brace", "volley": "Volley", "napalm": "Firepool", "mend": "Mend", "charge": "Demolish",
	"rampart": "Thorn Wall", "rampart:warden": "Stone Wall", "nova": "Bloom Burst", "meteor": "Falling Star", "quake": "Earthshake", "build": "Set Turret", "barrage": "Rocket Rain", "siege": "Anchor", "burrow": "Underground",
	"hop": "Seed Hop", "stim": "Battle Brew", "storm": "Rot Rain", "dominate": "Puppet Strings", "copy": "Grow Double", "dig": "Deep Dig", "shield": "Ward Circle", "fear": "Gobble", "unload": "Unload", "tunnel": "Tunnel",
	"cloak": "Smoke Veil", "yamato": "Sun Cannon", "nuke": "Doomfall", "land": "Walker Form", "defend": "Kill Circle", "fungus": "Root Rot", "changeling": "Send Impostor",
	"abduct": "Tongue Snare", "shade": "Afterimage", "nova_ball": "Rolling Sun", "lift": "Updraft", "align": "Burning Focus", "stasis": "Frost Trap", "phase": "Root Gate",
	"watch": "Wide Eye", "timewarp": "Heavy Air", "leash": "Mind Leash", "sprout": "Spore Brood", "deadeye": "Deadeye", "blackout": "Blackout", "backfire": "Backfire", "haze": "Choking Haze",
	"cling": "Clinging Swarm", "jam": "Shutdown", "corrode": "Rust Rocket", "mirage": "Mirage", "reveal": "Spotlight"})
const NAMES_BY_PACK := {"hop:humans": "Jet Leap"} # where one ability has another name in one pack

## What the abilities and modes do that no unit of rounds has as a spell of its own. Plain paths read the ability itself, `mode:` the unit in its mode.
static var ABILITY := _with("text", {
	"mend": "Heals allies within {radius} tiles for {heal}.",
	"quake": "{dmg} damage and {stun} s stun within {radius} tiles.",
	"build": "Places a {turret} turret in any room for {life} s.",
	"nova": "{dmg} damage and {stun} s stun within {radius} tiles.",
	"meteor": "{dmg} damage within {radius} tiles after {fuse} s. {reach} range.",
	"barrage": "{dmg} damage and {stun} s stun within {radius} tiles. {reach} range.",
	"siege": "Immobile. {mode:dmg!} damage within {mode:splash} tiles. {mode:min}-{mode:range} range.",
	"burrow": "Goes underground. Stealth: takes {game:stealth%} less damage from attacks when undetected.",
	"stim": "+{rate%} attack speed, +{speed%} move speed for {time} s. Costs {cost} health.",
	"dominate": "Mind-controls an enemy for {time} s.",
	"copy": "Copies a unit for {time} s at {hp%} health. Not heroes.",
	"dig": "Tunnels to another room with up to {n} ground allies within {radius} tiles.",
	"shield": "Shields allies within {radius} tiles: absorbs {soak} damage for {time} s.",
	"fear": "Fears enemies within {radius} tiles for {time} s.",
	"hop": "Leaps {range} tiles, over obstacles.",
	"cloak": "Stealth: takes {game:stealth%} less damage from attacks when undetected. {drain} energy/s.",
	"yamato": "{dmg} damage to one enemy. {charge} s charge.",
	"land": "Walker: {mode:dmg!} damage, +{mode:bonus.light!} vs light, {mode:rate} attacks/s, {mode:range} range.",
	"defend": "Zone of {circle.radius} tiles, {circle.reach} range: {mode:dmg!} damage to one enemy every {mode:rate/} s. E stows it, Shift+E moves it.",
	"changeling": "Impostor for {life} s. Enemies within {changeling:passive.sight.radius} tiles are detected and take +{changeling:passive.sight.more%} damage.",
	"shade": "Teleports to its shade after {time} s. {reach} range.",
	"nova_ball": "{dmg} damage within {radius} tiles. {reach} range.",
	"lift": "Lifts an enemy for up to {time} s. Channeled.",
	"align": "+{more%} damage vs armored for {time} s.",
	"phase": "Immobile. Units for its room arrive within {mode:passive.warp.radius} tiles.",
	"watch": "Immobile. Enemies within {mode:passive.sight.radius} tiles are detected and take +{mode:passive.sight.more%} damage.",
	"timewarp": "Slows enemies within {radius} tiles by {slow%} for {time} s.",
})
## What players read for a unit's `weight`.
const WEIGHTS := {"light": "light", "heavy": "armored"}
## What each gun is called; any other is a turret by its kind.
const GUNS := {"flame": "Flame Gun", "lightning": "Lightning Gun", "mortar": "Mortar", "autogun": "Auto-gun", "stew": "Soup Pot", "rocket": "Rocket Tower", "repair": "Repair Post", "barricade": "Barricade"}
const TURRET := {
	"glue": "{turret:dmg!} damage. Slows by {turret:slow%} for {turret:slow_time} s.",
	"flame": "{turret:dps!} damage/s in a {turret:range}-tile cone.",
	"mortar": "{turret:dmg!} damage within {turret:splash} tiles every {turret:rate/} s. {turret:min}-{turret:range} range.",
	"lightning": "{turret:dmg!} damage to the healthiest enemy every {turret:rate/} s. {turret:range} range.",
	"autogun": "{turret:dmg!} damage, {turret:rate} attacks/s, {turret:range} range.",
	"briar": "{turret:dmg!} damage, {turret:rate} attacks/s, {turret:range} range.",
	"laser": "{turret:dmg!} damage in a {turret:reach}-tile line every {turret:rate/} s.",
	"rocket": "{turret:dmg!} damage within {turret:splash} tiles, {turret:rate} attacks/s, {turret:range} range.",
	"repair": "{turret:heal} health/s to allies within {turret:range} tiles.",
	"barricade": "{turret:hp} health. Taunts enemies within {turret:range} tiles.",
	"stew": "{turret:heal} health/s to allies within {turret:range} tiles.",
}
## A path's new trait on its card, filled from the unit's passives.
static var TRAITS: Dictionary = D.WORDS.traits.merged({"mobile": "Fires while moving", "hidden": "Stealth", "charge": "Charge {charge.range} tiles", "lock": "Lock-on", "spawn": "Hatches {spawn.n}", "mine": "{mine.max} mines",
	"armor": "Armor {armor}", "taunt": "Taunt", "chill": "Slow {chill.slow%}", "aura": "Aura {aura.radius} tiles", "gang": "Hunts in packs", "den": "Den {den.radius} tiles", "thorns": "Thorns {thorns}", "regen": "+{regen} health/s", "death": "Blast",
	"toss": "Tosses charges", "rest_regen": "Rest regen", "sight": "Sight {sight.radius} tiles", "sow": "Sows young", "corrupt": "Blights", "consume": "Drinks allies",
	"stride": "Ignores terrain", "ramp": "Heats up", "warp": "Calls units in", "canopy": "Allies have stealth", "drones": "{drones.n} drones", "mingle": "Walks among enemies", "salvo": "Salvo {salvo}", "sting": "Stings"})



## The later pack files' own words on top of `known`.
static func _with(what: String, known: Dictionary) -> Dictionary:
	for id: String in D.WORDS.abilities:
		known[id] = D.WORDS.abilities[id].get(what, "")
	return known


static var _hole: RegEx
static var _one: RegEx
static var _an: RegEx


## The picture of an ability; the gun of a builder has its own.
static func ability_icon(a: Dictionary) -> String:
	var icon := "icon_" + ("stew" if a.get("turret", "") == "stew" else a.name as String)
	return icon if Sprites.pixel(icon) != null else "icon_nova"


static func ability_name(id: String, kind: String) -> String:
	if who.get("calls", {}).has(id):
		return who.calls[id]
	return NAMES.get("%s:%s" % [id, kind], NAMES_BY_PACK.get("%s:%s" % [id, D.stats(kind).get("pack", "")], NAMES.get(id, id.capitalize())))


## A number as players see it: whole, or with one decimal.
static func num(x: float) -> String:
	return str(int(roundf(x))) if absf(x - roundf(x)) < 0.05 else "%.1f" % x


## What a unit's rank and house make of the numbers its sentence gives (Squad.rank_power); the card sets it.
static var power := 1.0
const POWERED := ["dmg", "dps", "heal", "soak", "light", "heavy", "venom", "pays", "thorns"]


## `text` with each `{path}` replaced by that number in `s`. In front of the path, `mode:`, `turret:`,
## `game:` or `<kind>:` reads elsewhere. Behind it, `%` makes a share a percentage, `!` what an attack or a gun
## does, times ALLY_POWER (nothing else is: no mine, poison, thorns, healing post or spell), and `/` a rate the seconds between. A path that is not there keeps its braces.
static func fill(text: String, s: Dictionary, moded := {}) -> String:
	if _hole == null:
		_hole = RegEx.create_from_string("\\{(?:(\\w+):)?([\\w.]+)([%!/]?)\\}")
		_one = RegEx.create_from_string("(?<![\\d.])1 (tile|zombie|attack|shot|unit|house|charge|mine|hatchling)s\\b")
		_an = RegEx.create_from_string("\\ba (?=8|1[18]\\b)")
	var out := ""
	var at := 0
	for m: RegExMatch in _hole.search_all(text):
		var v: Variant = _root(m.get_string(1), s, moded)
		for key: String in m.get_string(2).split("."):
			v = v.get(key) if v is Dictionary else null
		out += text.substr(at, m.get_start() - at)
		at = m.get_end()
		if v is String:
			out += v
		elif not (v is float or v is int):
			out += m.get_string()
		else:
			var x := float(v)
			var last := m.get_string(2).get_slice(".", m.get_string(2).get_slice_count(".") - 1)
			if power != 1.0 and m.get_string(1) in ["", "mode", "turret"] and m.get_string(3) in ["", "!"] and not "scraps" in m.get_string(2) and (last in POWERED or last == "hp" and m.get_string(1) == "turret"):
				x *= power
				x = roundf(x) if x >= 10.0 and m.get_string(3) == "" else x
			match m.get_string(3):
				"%":
					out += num(x * 100.0) + "%"
				"!":
					out += num(x * D.ALLY_POWER)
				"/":
					out += num(1.0 / x)
				_:
					out += num(x)
	out = _an.sub(_one.sub(out + text.substr(at), "1 $1", true), "an ", true)
	if not who.is_empty(): # a commander fights another, not the dead
		for pair: Array in [["a zombie", "an enemy"], ["A zombie", "An enemy"], ["zombies", "enemies"], ["Zombies", "Enemies"], ["zombie", "enemy"], ["Zombie", "Enemy"]]:
			out = out.replace(pair[0], pair[1])
	return out


static func _root(from: String, s: Dictionary, moded: Dictionary) -> Dictionary:
	match from:
		"":
			return s
		"mode":
			return moded
		"game":
			return GAME
		"turret":
			return D.TURRETS.get(s.get("turret", s.get("ability", {}).get("turret", "")), {})
		"sows":
			return D.UNITS.get(s.get("sows", ""), {})
	return D.UNITS.get(from, {})


## What a kind does, in one text with its numbers: that of its square in rounds, or its pack's if rounds do not know it.
static func about(kind: String) -> String:
	if not D.UNITS.has(kind):
		return ""
	var said: String = who.get("says", {}).get(kind, "")
	for k: String in [kind, D.base_of(kind)]:
		if said == "":
			var t := Texts.of(who, k)
			said = t.get("tips", {}).get("Ability", t.get("tips", {}).get("Trait", t.get("says", ""))) if not t.is_empty() else D.UNITS[k].get("desc", "")
	return filled(said, kind)


## A text of rounds about a kind, with its numbers.
static func filled(text: String, kind: String) -> String:
	return fill(text, D.stats(kind), D.stats(kind, true))


## The same, over a line with its weight and any bonus some zombie can suffer.
static func desc(kind: String) -> String:
	if not D.UNITS.has(kind):
		return ""
	var s: Dictionary = D.stats(kind)
	if float(s.dmg) <= 0.0:
		s = D.stats(kind, true)
	var out: String = WEIGHTS.get(s.get("weight", ""), "").capitalize()
	for w: String in s.get("bonus", {}):
		if s.bonus[w] > 0.0 and D.BUGS.values().any(func(b: Dictionary) -> bool: return b.weight == w):
			out += ", +%s vs %s" % [num(s.bonus[w] * D.ALLY_POWER), WEIGHTS[w]]
	return "%s\n%s\nHits: %s" % [about(kind), out, hits(kind)]


## The text of the square of a kind that has one for all it does, and what a changed mode can hit, which no number says.
static func tip(text: String, kind: String) -> String:
	return filled(text, kind) + ("\nHits: %s" % hits(kind) if D.hits(D.stats(kind)) != D.hits(D.stats(kind, true)) else "")


## What a kind's attack can hit; one whose mode changes that says both.
static func hits(kind: String) -> String:
	var said := D.hits(D.stats(kind))
	var other := D.hits(D.stats(kind, true))
	return said if said == other else "%s. %s: %s" % [said, {"defend": "Anchored", "land": "Landed"}.get(D.stats(kind).mode.name, ability_name(D.stats(kind).mode.name, kind)), other]


## What the ability or mode `a` of a `kind` does, when it goes off by itself and what it costs.
static func ability(a: Dictionary, kind: String) -> String:
	var said := Texts.tip(who, kind, a.name)
	if said == "":
		said = _told(a, kind)
	said = said.replace("{gun}", TURRET.get(a.get("turret", ""), ""))
	if a.has("energy"):
		said += "\nEnergy: {energy}/{game:energy.max}"
	elif float(a.get("cd", 0.0)) > 0.0 and float(a.cd) < 100.0:
		said += "\nCooldown: {cd} s"
	return fill(said, a, D.stats(kind, true))


## The same for one that is told of nobody in rounds.
static func _told(a: Dictionary, kind: String) -> String:
	var said: String = ABILITY.get("%s:%s" % [a.name, kind], ABILITY.get(a.name, ""))
	if said == "":
		said = Texts.spell(a.name)
	var auto: bool = a.get("auto", false)
	match a.name:
		"build":
			if a.has("near"):
				said = "Builds a %s near an enemy for {life} s." % GUNS[a.turret].to_lower()
			elif a.turret == "autogun":
				said = said.replace("a {turret} turret in any room", "an auto-gun")
			if a.get("rebuild", false) and float(a.life) > 100.0:
				said = "Places a {turret} turret in any room before the round. Lasts all round. Not rebuilt."
			elif a.get("rebuild", false):
				said += " Rebuilt automatically."
			elif a.has("max"):
				said += " Max {max}."
			said += "\n" + TURRET.get(a.turret, "")
		"burrow":
			var to: Dictionary = a.get("set", {})
			if to.has("line"):
				said += "\n{mode:dmg!} damage every {mode:rate/} s in a {mode:range}-tile line."
			elif float(to.get("dmg", 0.0)) > 0.0:
				said += "\n{mode:dmg!} damage" + (" within {mode:splash} tiles" if to.has("splash") else " to one enemy") + " every {mode:rate/} s. {mode:range} range."
			else:
				said += "\nRegenerates {mode:passive.regen} health/s. Cannot attack."
		"storm":
			if a.has("slow"):
				said += " Slows by {slow%}."
	if a.has("set"):
		said += "\nTakes {time} s. Instant before the round."
	if auto:
		said += "\nAuto-cast: " + ("ally below {game:auto.hurt%} health." if a.name == "mend" else "{game:auto.crowd}+ enemies within {radius} tiles.")
	return said


## The trait `t` of a path, for its card.
static func trait_of(t: String, passive: Dictionary) -> String:
	return "Aura, whole army" if t == "aura" and passive[t].get("army", false) else fill(TRAITS[t], passive)
