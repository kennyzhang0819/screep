//! Numbers of the rules that are constants in GDScript. They are read from the scripts each time, so that others can be tried without
//! building anything. Everything else in the scripts has its twin in this port: `scripts` gives one word for all of it, and a port is
//! only good for the scripts it has been held against (tools/rust/check.py).
use crate::data::Gun;
use std::collections::{BTreeMap, HashMap};

/// Those that much else hangs on: not to be changed without a look at the port.
pub const TICK_HZ: i64 = 30;
pub const DT: f64 = 1.0 / TICK_HZ as f64;
pub const VERSION: f64 = 20.0;
pub const IDS: f64 = 1000000.0;

#[derive(Clone, Copy, PartialEq, Debug)]
pub enum Is {
    Num, // written with a point: a whole one would divide otherwise
    Int,
}

macro_rules! numbers {
    ($($name:ident: $is:ident $file:literal $path:literal,)*) => {
        #[derive(Clone, Copy, Debug, Default)]
        #[allow(non_snake_case)]
        pub struct Rules { $(pub $name: f64),* }

        /// Every number that is read: its script, its constant (and the way into it, if that is a dictionary), and what it must be.
        const READ: &[(&str, &str, Is)] = &[$(($file, $path, Is::$is)),*];

        impl Rules {
            fn put(&mut self, n: usize, v: f64) {
                *[$(&mut self.$name),*][n] = v;
            }
            fn list(&self) -> Vec<f64> {
                vec![$(self.$name),*]
            }
        }
    };
}

numbers! {
    FIGHT: Num "rounds_defs" "FIGHT",
    CLEARING: Num "rounds_defs" "CLEARING",
    COLS: Int "rounds_defs" "COLS",
    ROWS: Int "rounds_defs" "ROWS",
    MERGE: Int "rounds_defs" "MERGE",
    DEEP: Num "rounds_defs" "DEEP",
    LEVELS: Int "rounds_defs" "LEVELS",
    LEVEL_MULT: Num "rounds_defs" "LEVEL_MULT",
    TOP_MULT: Num "rounds_defs" "TOP_MULT",
    GIFT: Int "rounds_defs" "GIFT",
    GIFT_FROM: Int "rounds_defs" "GIFT_FROM",
    GIFT_LAST: Int "rounds_defs" "GIFT_LAST",
    FULL: Int "rounds_defs" "FULL",
    RIPE: Int "rounds_defs" "RIPE",
    RANK: Int "rounds_defs" "RANK",
    RANKS: Int "rounds_defs" "RANKS",
    EVEN: Num "rounds_defs" "EVEN",
    LIMIT: Int "rounds_defs" "LIMIT",
    RISE: Num "rounds_defs" "RISE",
    PAST: Num "rounds_defs" "PAST",
    STRAY: Num "rounds_defs" "STRAY",
    BESIDE: Num "rounds_defs" "BESIDE",
    PLOT: Num "rounds_defs" "PLOT",
    EDGE: Num "rounds_defs" "EDGE",
    MIDDLE: Num "rounds_defs" "MIDDLE",
    SCAN: Num "rounds_defs" "SCAN",
    DUG: Num "rounds_defs" "DUG",
    ABREAST: Num "rounds_defs" "ABREAST",
    WIDER: Num "rounds_defs" "WIDER",
    APART: Num "clash_side" "APART",
    LEAN: Num "clash_paths" "LEAN",
    CRANE: Num "clash_paths" "CRANE",
    WAY_PATIENCE: Int "clash_paths" "PATIENCE",
    WAY_CRAMPED: Int "clash_paths" "CRAMPED",
    WAY_DETOUR: Num "clash_paths" "DETOUR",
    WAY_SHARE: Num "clash_paths" "SHARE",
    WAY_KEEPS: Int "clash_paths" "KEEPS",
    WAY_LOOKS: Int "clash_paths" "LOOKS",
    WAY_WAITS: Int "clash_paths" "WAITS",
    WAY_MOST: Int "clash_paths" "MOST",
    WAY_WIDE: Num "clash_paths" "WIDE",
    WAY_TIGHT: Num "clash_paths" "TIGHT",
    WAY_SEES: Num "clash_paths" "SEES",
    ALLY_POWER: Num "squad_defs" "ALLY_POWER",
    TURN: Num "squad_defs" "TURN",
    SETTLE: Num "squad_defs" "SETTLE",
    CHARGE_TIME: Num "squad_defs" "CHARGE_TIME",
    CHARGE_STAY: Num "squad_defs" "CHARGE_STAY",
    PICK: Num "squad_defs" "PICK",
    SEPARATE: Num "squad_defs" "SEPARATE",
    PUSH_SPEED: Num "squad_defs" "PUSH_SPEED",
    STEALTH: Num "squad_defs" "STEALTH",
    WALL_R: Num "squad_defs" "WALL_R",
    GIVE_UP: Num "squad_defs" "GIVE_UP",
    JAM: Num "squad_defs" "JAM",
    BARK_RATE: Num "squad_defs" "BARK_RATE",
    BARK_DELAY: Num "squad_defs" "BARK_DELAY",
    SLOP: Num "squad" "SLOP",
    HUG: Num "squad" "HUG",
    SOLID_SLOP: Num "squad" "SOLID_SLOP",
    ASIDE: Num "squad" "ASIDE",
    LEADS: Num "squad" "LEADS",
    SHOT_SPEED: Num "squad" "SHOT_SPEED",
    OWN_BURN: Num "squad" "OWN_BURN",
    TURRET_SNAP: Num "squad" "TURRET_SNAP",
    BEHIND: Num "mission_auto" "BEHIND",
    PACK_UP: Num "mission_auto" "PACK_UP",
    HOP_AT: Num "mission_auto" "HOP_AT",
    LEAST: Int "mission_auto" "LEAST",
    VOLLEY_GAP: Num "kit_humans" "VOLLEY_GAP",
    TOSS_SPEED: Num "kit_humans" "TOSS_SPEED",
    YAMATO_SPEED: Num "kit_humans" "YAMATO_SPEED",
    YAMATO_SEEK: Num "kit_humans" "YAMATO_SEEK",
    LOOK: Int "kit_beasts" "LOOK",
    WAIT: Num "kit_beasts" "WAIT",
    WANDER: Int "kit_beasts" "WANDER",
    HEALTHY: Num "kit_beasts" "HEALTHY",
    SPARE: Num "kit_beasts" "SPARE",
    BIT: Num "clash_side" "BIT",
    FETCHED: Num "kit_beasts" "FETCHED",
    BAR: Num "mission_auto" "BAR",
    EASE: Num "mission_auto" "EASE",
    FLOOR: Num "mission_auto" "FLOOR",
    HELD: Int "kit_casters" "HELD",
    WRATH_HELD: Int "kit_wrath" "HELD",
    WRATH_LEAST: Int "kit_wrath" "LEAST",
    WRATH_PART: Int "kit_wrath" "PART",
    WRATH_LOOKS: Int "kit_wrath" "LOOKS",
    WRATH_STEP: Num "kit_wrath" "STEP",
    WRATH_TURN: Num "kit_wrath" "TURN",
    WRATH_INNER: Num "kit_wrath" "INNER",
    WRATH_GAP: Num "kit_wrath" "GAP",
    WRATH_LEAN: Num "kit_wrath" "LEAN",
    WRATH_AFTER: Num "kit_wrath" "AFTER",
    NEAR: Num "kit_casters" "NEAR",
    ASIDE_BY: Num "kit_casters" "ASIDE",
    FAR: Num "kit_casters" "FAR",
    MINOR: Num "kit_casters" "MINOR",
    PAR: Num "kit_casters" "PAR",
    PART_STORM: Num "kit_casters" "PART.storm",
    PART_FUNGUS: Num "kit_casters" "PART.fungus",
    PART_NUKE: Num "kit_casters" "PART.nuke",
    PART_LEASH: Num "kit_casters" "PART.leash",
    PART_HAZE: Num "kit_casters" "PART.haze",
    PART_JAM: Num "kit_casters" "PART.jam",
    PART_CORRODE: Num "kit_casters" "PART.corrode",
    PART_REVEAL: Num "kit_casters" "PART.reveal",
    PART_ABDUCT: Num "kit_casters" "PART.abduct",
    PART_ENERGY: Num "kit_casters" "PART.energy",
    PART_YOUNG: Num "kit_casters" "PART.young",
    PART_SHAM: Num "kit_casters" "PART.sham",
    PART_WARP: Num "kit_casters" "PART.warp",
    PART_TRAP: Num "kit_casters" "PART.trap",
    WASP_LOOK: Int "kit_beasts_more" "LOOK",
    TRIP: Num "kit_plants" "TRIP",
    PERCH: Num "kit_plants" "PERCH",
    LOOKS: Int "mission" "LOOKS",
    NEAR_ENOUGH: Num "mission" "NEAR_ENOUGH",
    STRETCH: Int "mission" "STRETCH",
    THINK: Int "mission_auto" "THINK",
    DRONE_SPEED: Num "kit_plants" "SHOT_SPEED",
    ROLL_JAM: Num "kit_beasts" "JAM",
    WINDUP_MELEE: Num "squad_defs" "WINDUP.melee",
    WINDUP_RANGED: Num "squad_defs" "WINDUP.ranged",
    WINDUP_LOB: Num "squad_defs" "WINDUP.lob",
    REST_LOW: Num "mission_auto" "REST.low",
    REST_HIGH: Num "mission_auto" "REST.high",
    ENERGY_MAX: Num "squad_defs" "ENERGY.max",
    ENERGY_START: Num "squad_defs" "ENERGY.start",
    ENERGY_REGEN: Num "squad_defs" "ENERGY.regen",
    AUTO_CROWD: Int "squad_defs" "AUTO.crowd",
    AUTO_HURT: Num "squad_defs" "AUTO.hurt",
    FLAME_HP: Num "squad_defs" "TURRETS.flame.hp",
    FLAME_DPS: Num "squad_defs" "TURRETS.flame.dps",
    FLAME_RANGE: Num "squad_defs" "TURRETS.flame.range",
    FLAME_CONE: Num "squad_defs" "TURRETS.flame.cone",
    MORTAR_HP: Num "squad_defs" "TURRETS.mortar.hp",
    MORTAR_DMG: Num "squad_defs" "TURRETS.mortar.dmg",
    MORTAR_RATE: Num "squad_defs" "TURRETS.mortar.rate",
    MORTAR_RANGE: Num "squad_defs" "TURRETS.mortar.range",
    MORTAR_MIN: Num "squad_defs" "TURRETS.mortar.min",
    MORTAR_SPLASH: Num "squad_defs" "TURRETS.mortar.splash",
    MORTAR_FLIGHT: Num "squad_defs" "TURRETS.mortar.flight",
    LIGHTNING_HP: Num "squad_defs" "TURRETS.lightning.hp",
    LIGHTNING_DMG: Num "squad_defs" "TURRETS.lightning.dmg",
    LIGHTNING_RATE: Num "squad_defs" "TURRETS.lightning.rate",
    LIGHTNING_RANGE: Num "squad_defs" "TURRETS.lightning.range",
    OIL_LOOK: Int "kit_humans_heroes" "LOOK",
    DECK: Num "kit_humans_more" "DECK",
    GUN_HP: Num "squad_defs" "TURRETS.autogun.hp",
    GUN_DMG: Num "squad_defs" "TURRETS.autogun.dmg",
    GUN_RATE: Num "squad_defs" "TURRETS.autogun.rate",
    GUN_RANGE: Num "squad_defs" "TURRETS.autogun.range",
    ROCKET_HP: Num "squad_defs" "TURRETS.rocket.hp",
    ROCKET_DMG: Num "squad_defs" "TURRETS.rocket.dmg",
    ROCKET_RATE: Num "squad_defs" "TURRETS.rocket.rate",
    ROCKET_RANGE: Num "squad_defs" "TURRETS.rocket.range",
    ROCKET_SPLASH: Num "squad_defs" "TURRETS.rocket.splash",
    REPAIR_HP: Num "squad_defs" "TURRETS.repair.hp",
    REPAIR_HEAL: Num "squad_defs" "TURRETS.repair.heal",
    REPAIR_RANGE: Num "squad_defs" "TURRETS.repair.range",
    BARRICADE_HP: Num "squad_defs" "TURRETS.barricade.hp",
    BARRICADE_RANGE: Num "squad_defs" "TURRETS.barricade.range",
    BARRICADE_HOLD: Num "squad_defs" "TURRETS.barricade.hold",
    BARRICADE_R: Num "squad_defs" "TURRETS.barricade.r",
    BARRICADE_RATE: Num "squad_defs" "TURRETS.barricade.rate",
    SIP: Int "kit_humans_more" "SIP",
    MINE_ARM: Num "squad_defs" "MINE_ARM",
    MINE_TRIP: Num "squad_defs" "MINE_TRIP",
    THROW: Num "kit_humans_heroes" "THROW",
    REAR: Num "rounds_defs" "FAR",
    JAWS: Num "kit_beasts_wild" "CLOSE",
    LAID_BESIDE: Num "kit_late" "BESIDE",
    LAID_GAP: Num "kit_late" "GAP",
    POD_AGAIN: Num "kit_late" "AGAIN",
    PART_LULL: Num "kit_casters" "PART.lull",
    PART_TANGLE: Num "kit_casters" "PART.tangle",
    BLOOD_SPARE: Num "kit_humans_blood" "SPARE",
    VENOM_BITE: Num "kit_plants_venom" "BITE",
    VENOM_CURE: Num "kit_plants_venom" "CURE",
    VENOM_MARKED: Num "kit_plants_venom" "MARKED",
    VENOM_COUNT: Int "kit_plants_venom" "COUNT",
    SORE_FOR: Int "kit_plants_bonds" "SORE",
    BOUNCE_RANGE: Num "squad_defs" "BOUNCE.range",
    BOUNCE_KEEP: Num "squad_defs" "BOUNCE.keep",
}

/// Numbers that only the shop goes by: another one is no other fight.
const SHOP: &[&str] = &["WINS", "LIVES", "SHOP", "REROLL", "INCOME", "PRICE", "TIERS", "TIER_OPENS", "TIER_ROUND", "TIER_SCOUT"];

/// Scripts in sim/ that have no part in a fight: scripted players, and the shop but for what says whether a town is fair.
const APART: &[&str] = &["rounds_bot.gd", "squad_bot.gd", "squad_pro.gd", "zombies.gd", "banners.gd"];
const SHOP_SCRIPT: &str = "rounds.gd";
const FAIR: &str = "static func fair(";

/// A script without its comments and empty lines.
fn bare(text: &str) -> String {
    let mut out = String::new();
    for line in text.lines() {
        let (mut quote, mut skip, mut end) = (None, false, line.len());
        for (i, ch) in line.char_indices() {
            if skip {
                skip = false;
            } else if let Some(q) = quote {
                if ch == '\\' {
                    skip = true;
                } else if ch == q {
                    quote = None;
                }
            } else if ch == '"' || ch == '\'' {
                quote = Some(ch);
            } else if ch == '#' {
                end = i;
                break;
            }
        }
        let line = line[..end].trim_end();
        if !line.is_empty() {
            out.push_str(line);
            out.push('\n');
        }
    }
    out
}

/// What can stand behind a constant that is written out: numbers, words, lists and dictionaries.
#[derive(Debug, Clone)]
enum Lit {
    Num(f64, Is, String),
    Word(String),
    List(Vec<Lit>),
    Dict(Vec<(String, Lit)>),
}

impl Lit {
    /// Reads one from the start of `t`; gives how long it was as well.
    fn read(t: &str) -> Option<(Lit, usize)> {
        let gap = |t: &str| t.len() - t.trim_start().len();
        let mut at = gap(t);
        let ch = t[at..].chars().next()?;
        if ch == '[' || ch == '{' {
            let close = if ch == '[' { ']' } else { '}' };
            at += 1;
            let (mut list, mut dict) = (vec![], vec![]);
            loop {
                at += gap(&t[at..]);
                if t[at..].starts_with(close) {
                    return Some((if ch == '[' { Lit::List(list) } else { Lit::Dict(dict) }, at + 1));
                }
                let (first, n) = Lit::read(&t[at..])?;
                at += n;
                if ch == '[' {
                    list.push(first);
                } else {
                    at += gap(&t[at..]);
                    t[at..].starts_with(':').then_some(())?;
                    let (v, n) = Lit::read(&t[at + 1..])?;
                    at += 1 + n;
                    let key = match first {
                        Lit::Word(w) => w,
                        Lit::Num(_, _, w) => w,
                        _ => return None,
                    };
                    dict.push((key, v));
                }
                at += gap(&t[at..]);
                if t[at..].starts_with(',') {
                    at += 1;
                } else if !t[at..].starts_with(close) {
                    return None;
                }
            }
        }
        if ch == '"' {
            let n = t[at + 1..].find('"')?;
            let word = &t[at + 1..at + 1 + n];
            return (!word.contains('\\')).then(|| (Lit::Word(word.into()), at + n + 2));
        }
        let n = t[at..].find(|c: char| !(c.is_ascii_alphanumeric() || "+-._".contains(c))).unwrap_or(t.len() - at);
        let word = &t[at..at + n];
        if word == "true" || word == "false" || word == "null" {
            return Some((Lit::Word(format!("={word}")), at + n));
        }
        if !word.chars().all(|c| c.is_ascii_digit() || "+-.eE".contains(c)) {
            return None; // a sum, or the name of another
        }
        word.parse::<f64>().ok()?;
        let v = crate::godot::to_float(word);
        Some((Lit::Num(v, if word.contains(['.', 'e', 'E']) { Is::Num } else { Is::Int }, word.into()), at + n))
    }

    fn at(&mut self, path: &str) -> Option<&mut Lit> {
        path.split('.').filter(|k| !k.is_empty()).try_fold(self, |v, k| match v {
            Lit::Dict(d) => d.iter_mut().find(|e| e.0 == k).map(|e| &mut e.1),
            _ => None,
        })
    }

    fn write(&self, out: &mut String) {
        match self {
            Lit::Num(_, _, w) => out.push_str(w),
            Lit::Word(w) => out.push_str(&format!("\"{w}\"")),
            Lit::List(l) => {
                out.push('[');
                l.iter().for_each(|v| {
                    v.write(out);
                    out.push(',');
                });
                out.push(']');
            }
            Lit::Dict(d) => {
                out.push('{');
                d.iter().for_each(|(k, v)| {
                    out.push_str(&format!("\"{k}\":"));
                    v.write(out);
                    out.push(',');
                });
                out.push('}');
            }
        }
    }
}

/// Where the value of a constant is in a bare script.
fn place(text: &str, name: &str) -> Option<usize> {
    let mut at = 0;
    for line in text.split_inclusive('\n') {
        if let Some(rest) = line.strip_prefix("const ").and_then(|l| l.trim_start().strip_prefix(name)) {
            if rest.starts_with([' ', ':', '=']) {
                return line.find('=').map(|n| at + n + 1);
            }
        }
        at += line.len();
    }
    None
}

/// What a constant of a bare script is, if that is written out in full, and where.
fn value(text: &str, name: &str) -> Option<(Lit, std::ops::Range<usize>)> {
    let start = place(text, name)?;
    let (v, len) = Lit::read(&text[start..])?;
    let rest = &text[start + len..];
    (rest.is_empty() || rest.starts_with('\n')).then_some((v, start..start + len))
}

impl Rules {
    /// The scripts it reads.
    pub fn files() -> Vec<String> {
        let mut out: Vec<String> = READ.iter().map(|r| format!("sim/{}.gd", r.0)).collect();
        out.sort();
        out.dedup();
        out
    }

    /// From the texts of the scripts by path.
    pub fn read(files: &HashMap<String, String>) -> Result<Rules, String> {
        let mut out = Rules::default();
        let bares: HashMap<String, String> = Rules::files().into_iter().map(|f| files.get(&f).map(|t| (f.clone(), bare(t))).ok_or(format!("{f} is missing"))).collect::<Result<_, _>>()?;
        for (n, (file, path, is)) in READ.iter().enumerate() {
            let text = &bares[&format!("sim/{file}.gd")];
            let (name, way) = path.split_once('.').unwrap_or((path, ""));
            let mut v = value(text, name).ok_or(format!("{file}.{name} is not written out"))?.0;
            match v.at(way) {
                Some(Lit::Num(v, now, _)) if now == is && v.is_finite() && (*is == Is::Num || *v >= 1.0) => out.put(n, *v),
                _ => return Err(format!("{file}.{path} is no number like the one it was")),
            }
        }
        Ok(out)
    }

    pub fn level_mult(&self, level: i64) -> f64 {
        match level {
            ..=1 => 1.0,
            2 => self.LEVEL_MULT,
            _ => self.TOP_MULT,
        }
    }

    /// How far a gun reaches.
    pub fn range(&self, gun: Gun) -> f64 {
        match gun {
            Gun::Auto => self.GUN_RANGE,
            Gun::Flame => self.FLAME_RANGE,
            Gun::Mortar => self.MORTAR_RANGE,
            Gun::Lightning => self.LIGHTNING_RANGE,
            Gun::Rocket => self.ROCKET_RANGE,
            Gun::Repair => self.REPAIR_RANGE,
            Gun::Barricade => self.BARRICADE_RANGE,
        }
    }

    /// Its damage in a second.
    pub fn shoots(&self, gun: Gun) -> f64 {
        match gun {
            Gun::Auto => self.GUN_DMG * self.GUN_RATE,
            Gun::Flame => self.FLAME_DPS,
            Gun::Mortar => self.MORTAR_DMG * self.MORTAR_RATE,
            Gun::Lightning => self.LIGHTNING_DMG * self.LIGHTNING_RATE,
            Gun::Rocket => self.ROCKET_DMG * self.ROCKET_RATE,
            Gun::Repair | Gun::Barricade => 0.0,
        }
    }

    pub fn toughness(&self, gun: Gun) -> f64 {
        match gun {
            Gun::Auto => self.GUN_HP,
            Gun::Flame => self.FLAME_HP,
            Gun::Mortar => self.MORTAR_HP,
            Gun::Lightning => self.LIGHTNING_HP,
            Gun::Rocket => self.ROCKET_HP,
            Gun::Repair => self.REPAIR_HP,
            Gun::Barricade => self.BARRICADE_HP,
        }
    }

    /// What was read: script, constant, value.
    pub fn numbers(&self) -> Vec<(&'static str, &'static str, f64)> {
        READ.iter().zip(self.list()).map(|(r, v)| (r.0, r.1, v)).collect()
    }
}

/// The numbers of the shop, from sim/rounds_defs.gd.
#[derive(Clone, Debug, Default)]
pub struct Shop {
    pub slots: usize,
    pub reroll: i64,
    pub income: i64,
    pub price: i64,
    pub tiers: i64,
    pub opens: Vec<i64>, // the rounds of the second and those after it
    pub each: i64, // round
    pub scout: i64,
}

impl Shop {
    pub fn read(files: &HashMap<String, String>) -> Result<Shop, String> {
        let text = bare(files.get("sim/rounds_defs.gd").ok_or("sim/rounds_defs.gd is missing")?);
        let int = |v: &Lit| match v {
            Lit::Num(v, Is::Int, _) if *v >= 0.0 => Some(*v as i64),
            _ => None,
        };
        let get = |name: &str| value(&text, name).and_then(|v| int(&v.0)).ok_or(format!("rounds_defs.{name} is no number like the one it was"));
        for n in ["WINS", "LIVES"] {
            (get(n)? > 0).then_some(()).ok_or("a run that is over before it begins")?;
        }
        if get("SHOP")? < 1 || get("TIERS")? < 1 {
            return Err("a shop with no slots, or no tiers".into());
        }
        let opens = match value(&text, "TIER_OPENS") {
            Some((Lit::List(l), _)) => l.iter().map(int).collect::<Option<Vec<i64>>>(),
            _ => None,
        };
        let opens = opens.filter(|o| o.len() as i64 >= get("TIERS").unwrap_or(0) - 1 && o.first().is_none_or(|&r| r > 1) && o.windows(2).all(|w| w[0] < w[1])).ok_or("rounds_defs.TIER_OPENS is no rising list of a round for every tier")?;
        Ok(Shop { slots: get("SHOP")? as usize, reroll: get("REROLL")?, income: get("INCOME")?, price: get("PRICE")?, tiers: get("TIERS")?, opens, each: get("TIER_ROUND")?, scout: get("TIER_SCOUT")? })
    }
}

/// One word for the script of the shop.
pub fn shop_script(root: &str) -> Result<String, String> {
    let at = std::path::Path::new(root).join("sim").join(SHOP_SCRIPT);
    Ok(word(bare(&std::fs::read_to_string(&at).map_err(|e| format!("{}: {e}", at.display()))?).bytes()))
}

fn word(bytes: impl Iterator<Item = u8>) -> String {
    let h = bytes.fold(0x6c62272e07bb014262b821756295c58du128, |h, b| (h ^ b as u128).wrapping_mul(0x0000000001000000000000000000013b));
    format!("{h:032x}")
}

/// One word for all in the scripts of a version that a fight hangs on, but for the numbers that are read from them anyway.
pub fn scripts(root: &str) -> Result<String, String> {
    let at = std::path::Path::new(root).join("sim");
    let mut all = HashMap::new();
    for e in std::fs::read_dir(&at).map_err(|e| format!("{}: {e}", at.display()))? {
        let e = e.map_err(|e| e.to_string())?;
        let n = e.file_name().to_string_lossy().into_owned();
        if n.ends_with(".gd") {
            all.insert(format!("sim/{n}"), std::fs::read_to_string(e.path()).map_err(|e| e.to_string())?);
        }
    }
    word_of(&all)
}

/// The same from the texts by path, of all that is in sim/ and maybe other files, which do not count.
pub fn word_of(texts: &HashMap<String, String>) -> Result<String, String> {
    let named = texts.iter().filter_map(|(p, t)| p.strip_prefix("sim/").filter(|n| n.ends_with(".gd") && !APART.contains(n)).map(|n| (n.to_string(), bare(t))));
    let mut all: BTreeMap<String, String> = named.collect();
    // The last line of a function is the last that is indented.
    let shop = all.get_mut(SHOP_SCRIPT).ok_or("rounds.gd is missing")?;
    let from = shop.find(FAIR).ok_or("rounds.gd does not say what is fair")?;
    let mut lines = shop[from..].split_inclusive('\n');
    *shop = lines.next().into_iter().chain(lines.take_while(|l| l.starts_with(['\t', ' ']))).collect();
    // By script and constant: the ways to the numbers that are read out of it.
    let mut ways: BTreeMap<(&str, &str), Vec<&str>> = BTreeMap::new();
    for (file, path, _) in READ {
        let (name, way) = path.split_once('.').unwrap_or((path, ""));
        ways.entry((file, name)).or_default().push(way);
    }
    SHOP.iter().for_each(|n| ways.entry(("rounds_defs", n)).or_default().push(""));
    for ((file, name), ways) in ways {
        let text = all.get_mut(&format!("{file}.gd")).ok_or(format!("{file}.gd is missing"))?;
        let (mut v, place) = value(text, name).ok_or(format!("{file}.{name} is not written out"))?;
        for way in ways {
            *v.at(way).ok_or(format!("{file}.{name} has no {way}"))? = Lit::Word("#".into());
        }
        let mut now = String::new();
        v.write(&mut now);
        text.replace_range(place, &now);
    }
    Ok(word(all.iter().flat_map(|(n, t)| n.bytes().chain([0]).chain(t.bytes()).chain([0]))))
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn literals() {
        let got = |t: &str| {
            let (v, n) = Lit::read(t).unwrap();
            let mut s = String::new();
            v.write(&mut s);
            (s, n)
        };
        assert_eq!(got(" 1.5\n"), ("1.5".into(), 4));
        assert_eq!(got("{2: 6, 3: 9}"), ("{\"2\":6,\"3\":9,}".into(), 12));
        assert_eq!(got("{\n\t\"a\": {\"b\": -1, \"c\": true},\n}\nx").0, "{\"a\":{\"b\":-1,\"c\":\"=true\",},}");
        for t in ["1.0 / TICK_HZ", "D.DT", "[1, X]"] {
            assert!(value(&format!("const A := {t}\n"), "A").is_none(), "{t}");
        }
        assert_eq!(bare("a = \"#\" # b\n\n# c\n"), "a = \"#\"\n");
        assert_eq!(place("const LOOKS := 8\nconst LOOK := 3\n", "LOOK"), Some(30));
    }
}
