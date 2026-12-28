extends RefCounted
## What each kind's attack looks like in the rich style, read by view/flair.gd. Fields, all optional:
## shot: sprite in the `sheet` sheet ("shot" unless named) that flies, turned to its heading; or spin: one
## in the `sheet` sheet ("tumble" unless named) that tumbles. dust: material of its trail and sparks.
## flash: muzzle colour (a row of muzzle_s); big: a cannon's flash and shake, or a big blade. casing: throws brass.
## star, pop: colours of the glint and ring where it lands; splash: material that spatters; arc: sparks jump.
## boom: blast colour (a row of boom_s) for shots that splash; burst: a splash of a material instead, no fire.
## slash: crescent colour (a row of slash_s) round the attacker; cut: [sheet, name], a nine-direction mark
## on the target (claws, jaws); stomp: tiles, a shockwave under the blow, or where its `tip` is with fists. s: fields that differ in its second mode.
const LOOK := {
	"archer": {"shot": "ray", "dust": "cyan", "star": "cyan", "pop": "cyan"},
	"marksman": {"shot": "rayred", "dust": "red", "star": "red", "pop": "red"},
	"skirmisher": {"shot": "rayfire", "dust": "orange", "star": "gold", "pop": "fire"},
	"combat_medic": {"shot": "bullet", "dust": "orange", "flash": "fire", "star": "gold", "casing": true},
	"spotter": {"shot": "rayred", "dust": "red", "flash": "red", "star": "red", "pop": "red"},
	"bombardier": {"shot": "bullet", "dust": "orange", "flash": "fire", "star": "gold", "casing": true},
	"cadet": {"shot": "bullet", "dust": "orange", "flash": "fire", "star": "gold", "casing": true},
	"command_car": {"shot": "ray", "dust": "cyan", "flash": "cyan", "star": "cyan", "pop": "cyan"},
	"rover": {"shot": "bolt", "dust": "cyan", "flash": "cyan", "big": true, "star": "cyan", "pop": "cyan"},
	"lancer": {"shot": "rayred", "dust": "red", "flash": "red", "big": true, "star": "red", "pop": "red"},
	"howitzer": {"shot": "shell", "dust": "fire", "flash": "fire", "big": true, "boom": "fire"},
	"bastion": {"shot": "bigshell", "dust": "fire", "flash": "fire", "big": true, "boom": "fire"},
	"breaker": {"shot": "stunshell", "dust": "cyan", "flash": "cyan", "big": true, "boom": "cyan"},
	"iron_sergeant": {"shot": "bigshell", "dust": "fire", "flash": "fire", "big": true, "boom": "fire"},
	"war_engine": {"shot": "bigshell", "dust": "fire", "flash": "fire", "big": true, "boom": "fire"},
	"hive": {"sheet": "crystal_bolt", "shot": "bolt", "dust": "cyan", "flash": "cyan", "star": "cyan", "pop": "cyan"},
	"mortar": {"shot": "bigshell", "dust": "fire", "flash": "fire", "big": true, "boom": "fire"},
	"welder": {"shot": "plasma", "dust": "fire", "flash": "fire", "star": "fire", "pop": "fire"},
	"forgemaster": {"shot": "plasma", "dust": "fire", "star": "fire", "pop": "fire", "slash": "fire"},
	"mechanic": {"shot": "bolt", "dust": "cyan", "flash": "cyan", "star": "cyan", "arc": true},
	"technician": {"shot": "bolt", "dust": "cyan", "flash": "cyan", "star": "cyan", "arc": true},
	"lineman": {"shot": "bolt", "dust": "cyan", "flash": "cyan", "big": true, "star": "cyan", "pop": "cyan", "arc": true},
	"astronaut": {"shot": "ray", "dust": "cyan", "flash": "cyan", "star": "cyan", "pop": "cyan"},
	"lightsmith": {"shot": "prism", "dust": "pink", "flash": "pink", "star": "pink", "pop": "pink"},
	"saucer": {"shot": "ringray", "dust": "purple", "flash": "purple", "star": "purple", "pop": "purple"},
	"chemist": {"spin": "vial", "dust": "leaf", "pop": "leaf", "splash": "leaf"},
	"brewer": {"spin": "pot", "dust": "gold", "pop": "gold", "splash": "gold"},
	"herbalist": {"shot": "dart", "dust": "ice", "flash": "cyan", "star": "ice", "pop": "ice", "splash": "ice"},
	"sage": {"shot": "orb", "dust": "purple", "flash": "purple", "star": "purple", "pop": "purple"},
	"tinkerer": {"shot": "bolt", "dust": "cyan", "star": "cyan", "arc": true},
	"night_agent": {"shot": "orb", "dust": "purple", "flash": "purple", "star": "purple", "pop": "purple"},
	"thrall": {"star": "cyan", "dust": "rot"},
	"thrall_brute": {"stomp": 0.8, "big": true, "star": "cyan", "dust": "rot"},
	"sapper": {"shot": "shell", "dust": "fire", "flash": "fire", "big": true, "star": "fire", "pop": "fire"},
	"grenadier": {"shot": "stunshell", "dust": "cyan", "flash": "cyan", "big": true, "star": "cyan", "pop": "cyan"},
	"demolisher": {"shot": "shell", "dust": "fire", "flash": "fire", "big": true, "boom": "fire"},
	"buggy": {"dust": "fire", "flash": "fire"},
	"outrider": {"shot": "bullet", "dust": "orange", "flash": "fire", "star": "gold", "casing": true},
	"glue": {"shot": "glob", "dust": "gold", "pop": "gold", "splash": "gold"},
	"guard": {"slash": "orange", "star": "gold", "dust": "gold"},
	"bulwark": {"slash": "cyan", "star": "cyan", "dust": "cyan"},
	"berserker": {"slash": "red", "big": true, "star": "red", "dust": "red"},
	"warden": {"slash": "blue", "big": true, "star": "white", "dust": "ice"},
	"borer": {"star": "gold", "dust": "fire"},
	"walker": {"shot": "bullet", "dust": "orange", "flash": "fire", "big": true, "star": "gold", "casing": true},
	"thunderer": {"shot": "shell", "dust": "purple", "flash": "purple", "big": true, "star": "purple", "pop": "purple"},
	"aegis": {"shot": "bolt", "dust": "cyan", "flash": "cyan", "big": true, "star": "cyan", "pop": "cyan"},
}
