extends RefCounted
## The words a player reads about units, with their numbers filled in from the stats (docs/squad.md, Words).

const D := preload("res://sim/squad_defs.gd")

## The commander on screen, for his own words: `says` (kind -> sentence), `calls` (ability -> name) and `bark`.
static var who := {}

## Rule numbers a text can name as `{game:...}`.
const GAME := {"auto": D.AUTO, "bounce": D.BOUNCE, "energy": D.ENERGY, "bark_delay": D.BARK_DELAY}

## What players see each ability called; the ids in the data are only for the code.
static var NAMES := _with("name", {"brace": "Brace", "volley": "Volley", "napalm": "Firepool", "mend": "Mend", "charge": "Demolish",
	"rampart": "Thorn Wall", "rampart:warden": "Stone Wall", "nova": "Bloom Burst", "meteor": "Falling Star", "quake": "Earthshake", "build": "Set Turret", "barrage": "Rocket Rain", "siege": "Anchor", "burrow": "Go to Ground",
	"hop": "Seed Hop", "stim": "Battle Brew", "storm": "Rot Rain", "dominate": "Puppet Strings", "copy": "Grow Double", "dig": "Deep Dig", "shield": "Ward Circle", "fear": "Gobble", "unload": "Unload", "tunnel": "Tunnel",
	"cloak": "Smoke Veil", "yamato": "Sun Cannon", "nuke": "Doomfall", "land": "Walker Form", "defend": "Kill Circle", "fungus": "Root Rot", "changeling": "Send Impostor",
	"abduct": "Tongue Snare", "shade": "Afterimage", "nova_ball": "Rolling Sun", "lift": "Updraft", "align": "Burning Focus", "stasis": "Frost Trap", "phase": "Root Gate",
	"watch": "Wide Eye", "timewarp": "Heavy Air"})
const NAMES_BY_PACK := {"hop:humans": "Jet Leap"} # where one ability has another name in one pack

## What each ability and mode does. Plain paths read the ability itself, `mode:` the unit in its mode.
static var ABILITY := _with("text", {
	"mend": "Heals every ally within {radius} tiles for {heal} health.",
	"quake": "Deals {dmg} damage to every zombie within {radius} tiles and stuns them for {stun} s.",
	"build": "Sets down a {turret} turret on any floor, in any room. It stands {life} s.",
	"rampart": "Raises a wall {len} tiles long with {hp} health, for {time} s.",
	"nova": "Deals {dmg} damage to every zombie within {radius} tiles and stuns them for {stun} s.",
	"meteor": "Calls down a meteor up to {reach} tiles away. After {fuse} s it deals {dmg} damage within {radius} tiles.",
	"barrage": "Fires rockets up to {reach} tiles away: {dmg} damage within {radius} tiles, and a {stun} s stun.",
	"siege": "Roots in place and lobs shells up to {mode:range} tiles away: {mode:dmg!} damage within {mode:splash} tiles. Cannot hit within {mode:min} tiles.",
	"burrow": "Digs in, and zombies cannot see it. Everyone walks over it.",
	"stim": "Trades {cost} health for {rate%} faster attacks and {speed%} faster feet, for {time} s.",
	"dominate": "Takes over the zombie nearest the spot. It fights for you for {time} s.",
	"copy": "Grows a second one of the troop you click, with {hp%} of its health, for {time} s. Not heroes.",
	"dig": "Click any other room: digs there with up to {n} ground allies within {radius} tiles.",
	"shield": "Shields every ally within {radius} tiles: each shield soaks {soak} damage and lasts {time} s.",
	"fear": "Every zombie within {radius} tiles runs away for {time} s.",
	"storm": "A storm of spores up to {reach} tiles away: {dmg} damage over {time} s to every zombie within {radius} tiles.",
	"hop": "Leaps up to {range} tiles, over walls and gaps, into any room that near.",
	"cloak": "Zombies cannot see it while its energy lasts. Drains {drain} energy a second. Use it again to end it.",
	"yamato": "Charges for {charge} s, then deals {dmg} damage to the zombie nearest the spot.",
	"nuke": "Marks a spot up to {reach} tiles away. After {fuse} s a bomb deals {dmg} damage within {radius} tiles.",
	"land": "Lands as a walker: {mode:rate} shots a second of {mode:dmg!} damage, +{mode:bonus.light!} to light, up to {mode:range} tiles away. Again to take off.",
	"defend": "Covers {circle.radius} tiles around a spot up to {circle.reach} tiles away: {mode:dmg!} damage to one zombie there every {mode:rate/} s. E stows it, Shift+E moves it.",
	"fungus": "Roots every zombie within {radius} tiles for {time} s and deals {dmg} damage over that time.",
	"changeling": "Sends out an impostor for {life} s. Zombies take it for their own, and those within {changeling:passive.sight.radius} tiles of it take {changeling:passive.sight.more%} more damage.",
	"abduct": "Its tongue pulls one zombie to it from up to {reach} tiles away.",
	"shade": "Sends her afterimage up to {reach} tiles away. After {time} s she is where it stands.",
	"nova_ball": "Rolls a ball of light up to {reach} tiles away. There it deals {dmg} damage within {radius} tiles.",
	"lift": "Lifts one zombie off the ground, helpless, for up to {time} s while energy lasts. It does nothing else meanwhile.",
	"align": "Deals {more%} more damage to heavy zombies for {time} s.",
	"stasis": "Sets a trap, ready after {arm} s, {max} at most. The first zombie to touch it freezes with all within {radius} tiles for {time} s.",
	"phase": "Stands still and opens a field: troops for the room below arrive within {mode:passive.warp.radius} tiles of it, even in battle.",
	"watch": "Stands still. Zombies within {mode:passive.sight.radius} tiles take {mode:passive.sight.more%} more damage.",
	"timewarp": "Slows every zombie within {radius} tiles of a spot by {slow%} for {time} s.",
})
const TURRET := {
	"glue": "Each shot deals {turret:dmg!} damage and slows by {turret:slow%} for {turret:slow_time} s.",
	"flame": "It burns every zombie in a {turret:range}-tile cone for {turret:dps!} damage a second.",
	"mortar": "Every {turret:rate/} s it deals {turret:dmg!} damage within {turret:splash} tiles, {turret:min} to {turret:range} tiles away.",
	"lightning": "Every {turret:rate/} s it deals {turret:dmg!} damage to the healthiest zombie within {turret:range} tiles.",
	"autogun": "It fires {turret:rate} shots a second of {turret:dmg!} damage, up to {turret:range} tiles away.",
	"briar": "It spits {turret:rate} thorns a second of {turret:dmg!} damage, up to {turret:range} tiles away.",
	"laser": "Every {turret:rate/} s it deals {turret:dmg!} damage to every zombie in a {turret:reach}-tile line.",
	"stew": "It heals every ally within {turret:range} tiles by {turret:heal} health a second, but nobody a healer is at work on.",
}
## A path's new trait on its card, filled from the unit's passives.
static var TRAITS: Dictionary = D.WORDS.traits.merged({"mobile": "Fires on the move", "hidden": "Unseen", "charge": "Charge {charge.range} tiles", "lock": "Homes in", "spawn": "Hatches {spawn.n}", "mine": "{mine.max} mines",
	"armor": "Armor {armor}", "taunt": "Taunt", "chill": "Slow {chill.slow%}", "aura": "Aura {aura.radius} tiles", "den": "Den {den.radius} tiles", "thorns": "Thorns {thorns}", "regen": "Heals {regen}/s", "death": "Blast",
	"toss": "Tosses charges", "rest_regen": "Heals at rest", "sight": "Sight {sight.radius} tiles", "sow": "Sows young", "corrupt": "Blights", "consume": "Drinks allies",
	"stride": "Walks over all", "ramp": "Heats up", "warp": "Calls troops in", "canopy": "Hides allies", "drones": "{drones.n} drones", "mingle": "Goes among zombies", "salvo": "Salvo {salvo}", "sting": "Stings"})



## The later pack files' own words on top of `known`.
static func _with(what: String, known: Dictionary) -> Dictionary:
	for id: String in D.WORDS.abilities:
		known[id] = D.WORDS.abilities[id].get(what, "")
	return known


static var _hole: RegEx
static var _one: RegEx
static var _an: RegEx


static func ability_name(id: String, kind: String) -> String:
	if who.get("calls", {}).has(id):
		return who.calls[id]
	return NAMES.get("%s:%s" % [id, kind], NAMES_BY_PACK.get("%s:%s" % [id, D.stats(kind).get("pack", "")], NAMES.get(id, id.capitalize())))


## A number as players see it: whole, or with one decimal.
static func num(x: float) -> String:
	return str(int(roundf(x))) if absf(x - roundf(x)) < 0.05 else "%.1f" % x


## `text` with each `{path}` replaced by that number in `s`. In front of the path, `mode:`, `turret:`,
## `game:` or `<kind>:` reads elsewhere. Behind it, `%` makes a share a percentage, `!` damage what
## a hit really does and `/` a rate the seconds between. A path that is not there keeps its braces.
static func fill(text: String, s: Dictionary, moded := {}) -> String:
	if _hole == null:
		_hole = RegEx.create_from_string("\\{(?:(\\w+):)?([\\w.]+)([%!/]?)\\}")
		_one = RegEx.create_from_string("(?<![\\d.])1 (tile|zombie|shot|troop|charge|mine|hatchling)s\\b")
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
	return D.UNITS.get(from, {})


## A kind's sentence from its pack.
static func about(kind: String) -> String:
	return fill(who.get("says", {}).get(kind, D.stats(kind).get("desc", "")), D.stats(kind), D.stats(kind, true)) if D.UNITS.has(kind) else ""


## The same, over a line with its weight, bark and any bonus some zombie can suffer.
static func desc(kind: String) -> String:
	if not D.UNITS.has(kind):
		return ""
	var s: Dictionary = D.stats(kind)
	if float(s.dmg) <= 0.0:
		s = D.stats(kind, true)
	var out: String = s.get("weight", "").capitalize()
	if s.has("bark"):
		out += ", %s %s that comes back after %s s unhurt" % [num(s.bark), who.get("bark", "bark"), num(D.BARK_DELAY)]
	for w: String in s.get("bonus", {}):
		if s.bonus[w] > 0.0 and D.BUGS.values().any(func(b: Dictionary) -> bool: return b.weight == w):
			out += ", +%s damage to %s" % [num(s.bonus[w] * D.ALLY_POWER), w]
	return "%s\n%s\nHits: %s" % [about(kind), out, hits(kind)]


## What a kind's attack can hit; one whose mode changes that says both.
static func hits(kind: String) -> String:
	var said := D.hits(D.stats(kind))
	var other := D.hits(D.stats(kind, true))
	return said if said == other else "%s. %s: %s" % [said, ability_name(D.stats(kind).mode.name, kind), other]


## What the ability or mode `a` of a `kind` does, when it goes off by itself and what it costs.
static func ability(a: Dictionary, kind: String) -> String:
	var said: String = ABILITY.get("%s:%s" % [a.name, kind], ABILITY.get(a.name, ""))
	var auto: bool = a.get("auto", false)
	match a.name:
		"build":
			if a.turret == "autogun":
				said = said.replace("a {turret} turret", "an auto-gun")
			if a.get("rebuild", false) and float(a.life) > 100.0:
				said = "Sets down a {turret} turret on any floor, in any room, before the round. It stands all round and is not rebuilt."
			elif a.get("rebuild", false):
				said += " In a wave the builder sets it up again by itself."
			else:
				said += " Up to {max} at a time."
			said += "\n" + TURRET.get(a.turret, "")
		"burrow":
			var to: Dictionary = a.get("set", {})
			if to.has("line"):
				said += "\nIts spines deal {mode:dmg!} damage every {mode:rate/} s to every zombie in a {mode:range}-tile line."
			elif float(to.get("dmg", 0.0)) > 0.0:
				said += "\nEvery {mode:rate/} s it deals {mode:dmg!} damage" + (" within {mode:splash} tiles" if to.has("splash") else " to one zombie") + ", up to {mode:range} tiles away."
			else:
				said += "\nHeals {mode:passive.regen} health a second, but does not fight."
		"storm":
			if a.has("slow"):
				said += " Slows them by {slow%}."
	if a.has("set"):
		said += "\nInstant in prep, {time} s in a wave."
	if auto:
		said += "\nBy itself, once " + ("an ally in the room is below {game:auto.hurt%} health." if a.name == "mend" else "{game:auto.crowd} zombies are within {radius} tiles.")
	if a.has("energy"):
		said += "\nCosts {energy} of {game:energy.max} energy."
	elif float(a.get("cd", 0.0)) > 0.0 and float(a.cd) < 100.0:
		said += "\nCooldown {cd} s."
	return fill(said, a, D.stats(kind, true))


## The trait `t` of a path, for its card.
static func trait_of(t: String, passive: Dictionary) -> String:
	return fill(TRAITS[t], passive)
