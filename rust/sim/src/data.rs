//! The game's own JSON, read as sim/squad_defs.gd and sim/rounds_defs.gd read it. A unit or commander with anything the rules
//! here do not know is kept with the reason, and a fight with him is refused: never played without it.
use crate::v2::*;
use crate::rules::{self as R, Rules, Shop, DT};
use serde_json::{Map, Value};
use std::collections::HashMap;
use std::sync::Arc;

pub type Dict = Map<String, Value>;

#[derive(Clone, Copy, PartialEq, Debug)]
pub enum Role {
    Melee,
    Ranged,
    Lob,
    Cone,
    Beam,
    Heal,
}

#[derive(Clone, Debug)]
pub struct Charge {
    pub range: f64,
    pub speed: f64,
    pub cd: f64,
    pub stun: Option<(f64, f64)>, // seconds, radius
}

/// What a body leaves where it falls: burning ground, or a blast.
#[derive(Clone, Debug)]
pub struct Death {
    pub kind: String,
    pub radius: f64,
    pub dps: f64,
    pub dmg: f64,
    pub bonus: (f64, f64),
    pub time: f64,
}

#[derive(Clone, Debug)]
pub struct Aura {
    pub radius: f64,
    pub army: bool,
    pub dmg: f64,
    pub rate: f64,
    pub armor: f64,
    pub cut: f64,
    pub charge: f64,
    /// Only for some, and then not for whoever gives it.
    pub whom: Option<Whom>,
}

/// D.is_for.
#[derive(Clone, Debug)]
pub enum Whom {
    Air,
    Melee,
    Light,
    Heavy,
    Pack(String),
}

#[derive(Clone, Debug)]
pub struct Den {
    pub radius: f64,
    pub speed: f64,
    pub heal: f64,
}

#[derive(Clone, Debug)]
pub struct Drones {
    pub n: usize,
    pub dmg: f64,
    pub rate: f64,
    pub rebuild: f64,
    pub reach: f64,
    pub leash: f64,
    pub speed: f64,
    pub life: f64,
}

#[derive(Clone, Debug)]
pub struct Toss {
    pub every: f64,
    pub range: f64,
    pub radius: f64,
    pub dmg: f64,
    pub push: f64,
    pub pays: Option<f64>,
}

#[derive(Clone, Debug)]
pub struct Consume {
    pub below: f64,
    pub hp: f64,
    pub energy: f64,
    pub every: f64,
    pub reach: f64,
}

/// Young that others send out: whose, how many, how often, for how long.
#[derive(Clone, Debug)]
pub struct Brood {
    pub name: String,
    pub kind: usize, // set once all are read
    pub n: i64,
    pub every: f64,
    pub life: f64,
}

/// What a mine does, how often one is laid and how many may lie, and how far ahead of an enemy how near.
#[derive(Clone, Debug)]
pub struct Mine {
    pub dmg: f64,
    pub radius: f64,
    pub every: f64,
    pub max: i64,
    pub ahead: Option<(f64, f64)>, // short of him, and within what reach
}

#[derive(Clone, Debug)]
pub struct Mode {
    pub time: f64,
    pub walks: bool,
    pub circle: Option<(f64, f64)>, // reach, radius
    pub kind: usize,                // what one is in it, set once all are read
}

#[derive(Clone, Copy, PartialEq, Debug)]
pub enum Spell {
    Stim,
    Mend,
    Yamato,
    Quake,
    Hop,
    Rampart,
    Storm,
    Shade,
    Align,
    Nuke,
    Build,
    Cloak,
    Fungus,
    Changeling,
    NovaBall,
    Lift,
    Stasis,
    Barrage,
    Abduct,
    Nova,
    Timewarp,
    Leash,
    Sprout,
    Deadeye,
    Blackout,
    Backfire,
    Haze,
    Cling,
    Jam,
    Corrode,
    Mirage,
    Reveal,
    Meteor,
    Fear,
    Murk,
    Hush,
    Oil,
    Devour,
    Sew,
    Lull,
    Tangle,
    Harpoon,
    FuseBomb,
    Fissure,
    Spiral,
    Lobs,
    Swathe,
}

/// The guns a side of rounds can set down.
#[derive(Clone, Copy, PartialEq, Debug)]
pub enum Gun {
    Auto,
    Flame,
    Mortar,
    Lightning,
    Rocket,
    Repair,
    Barricade,
}

pub const GUNS: &[(&str, Gun)] = &[("autogun", Gun::Auto), ("flame", Gun::Flame), ("mortar", Gun::Mortar), ("lightning", Gun::Lightning), ("rocket", Gun::Rocket), ("repair", Gun::Repair), ("barricade", Gun::Barricade)];

/// Who comes riding in a bus.
#[derive(Clone, Debug)]
pub struct Crew {
    pub name: String,
    pub n: i64,
    pub best: bool, // of the rank of the best house
    pub kind: usize,  // set once all are read
    pub aboard: usize, // the same with its body as wide as the bus
}

/// What makes one stronger as the fight goes on: so much every so often, up to so many steps.
#[derive(Clone, Copy, Debug)]
pub struct Rise {
    pub ticks: i64,
    pub step: f64,
    pub steps: i64,
    pub rate: bool,
    pub dmg: bool,
    pub hp: bool,
}

/// A beacon: how often it calls something down, how long that falls and stands, and what it may be, how far short of an enemy.
#[derive(Clone, Debug)]
pub struct Calls {
    pub every: f64,
    pub fall: f64,
    pub life: f64,
    pub of: Vec<(Gun, f64)>,
}

/// An ability. Which numbers mean anything depends on the spell; the others are 0.
#[derive(Clone, Debug)]
pub struct Ability {
    pub spell: Spell,
    pub name: String,
    pub auto: bool,
    pub aim: bool,
    pub cd: f64,
    pub energy: f64,
    pub reach: Option<f64>,
    pub range: Option<f64>,
    pub radius: f64,
    pub time: f64,
    pub dmg: f64,
    pub cost: f64,
    pub rate: f64,
    pub speed: f64,
    pub heal: f64,
    pub charge: f64,
    pub stun: f64,
    pub hp: f64,
    pub len: f64,
    pub more: f64,
    pub fuse: f64,
    pub lands: Option<f64>, // seconds until it comes down
    pub life: f64,
    pub max: i64,
    pub drain: f64,
    pub arm: f64,
    pub slow: f64,
    pub n: i64,
    pub nerve: f64,
    pub soak: f64,
    pub armor: f64,
    pub cut: f64,
    pub dps: f64,
    pub burn: f64,
    pub gun: Option<Gun>,
    pub near: Option<f64>, // how far short of an enemy it sets its gun down
    pub giant: f64,
    pub size: f64,
    pub low: bool,   // what it does passes over those who fly
    pub hurts: bool, // it has a damage, or sets down who has
    pub young: Option<Brood>,
    pub hook: f64,
    pub grow: f64,
    pub venom: f64,
    pub pays: Option<f64>, // health
    pub rank: i64, // that it takes to cast it, in an army that has any
    pub share: f64,
    pub most: f64,
    pub behind: bool, // its young land on whoever is farthest back
    pub spent: bool, // it costs its caster his life
    pub tip: Option<(f64, f64)>, // where it leaves him, in tiles ahead and down
    pub turns: f64,
    pub first: f64, // seconds into the fight before anybody does it
    pub arc: f64, // degrees
}

/// What a unit fights with, as it stands or in its mode. Only the numbers the rules here use.
#[derive(Clone, Debug)]
pub struct Kind {
    pub name: String,
    pub pack: String,
    pub light: bool,
    pub champion: bool,
    pub role: Role,
    pub air: bool,
    pub ground_only: bool,
    pub carry: bool,
    pub hp: f64,
    pub dmg: f64,
    pub rate: f64,
    pub range: f64,
    pub min: f64,
    pub speed: f64,
    pub r: f64,
    pub bark: f64,
    pub bonus: (f64, f64), // against light and heavy
    pub line: Option<f64>,
    pub multi: usize,
    pub bounce: i64,
    pub splash: f64,
    pub cleave: Option<f64>,
    pub sweep: Option<(f64, f64)>, // half, width
    pub double: bool,
    pub circle: Option<f64>, // it fires only into one, this wide
    pub armor: f64,
    pub regen: Option<f64>,
    pub regen_cap: f64,
    pub mobile: bool,
    pub lock: Option<(f64, f64)>,
    pub chill: Option<(f64, f64)>,
    pub death: Option<Death>,
    pub burst: bool,
    pub charge: Option<Charge>,
    pub hidden: bool,
    pub under: bool,
    pub spell: bool, // its attack is one
    pub mingle: bool,
    pub stride: bool,
    pub leads: bool,
    pub door: Option<(f64, f64)>, // cut, front
    pub unbowed: bool, // nobody turns him against his own
    pub returns: Option<(f64, f64)>, // time, hp: gets up by himself, once
    pub part: bool, // hangs on another, who carries it
    pub parts: Vec<(Brood, V2)>, // that hang on him, and where
    pub twin: Option<Brood>, // who gets him up again: after `every` seconds, with the share `life` of his health
    pub next: Option<Brood>, // the form that follows him `every` seconds after he fell
    pub den: Option<Den>,
    pub aura: Option<Aura>,
    pub sting: Option<(f64, f64, f64)>, // dmg, rate, range
    pub sight: Option<(f64, f64)>,      // radius, more
    pub barrier: Option<(f64, f64, f64)>, // soak, time, every
    pub ramp: Option<(f64, f64)>,
    pub toss: Option<Toss>,
    pub rest_regen: Option<(f64, f64)>,
    pub salvo: usize,
    pub gang: Option<(f64, f64)>, // rate, most
    pub corrupt: Option<(f64, f64)>,
    pub spawn: Option<Brood>,
    pub sow: Option<Brood>, // n is the most there may be
    pub consume: Option<Consume>,
    pub drones: Option<Drones>,
    pub canopy: Option<f64>,
    pub taunt: Option<(f64, f64, f64)>, // radius, time, every
    pub feed: Option<f64>,              // what a Heartwood gives plants near it of their shield
    pub revive: Option<(f64, f64, bool)>, // hp, energy, and whether only for those full grown
    pub gourd: Option<(f64, f64)>,      // radius, speed
    pub link: Option<(f64, f64, f64)>,  // radius, rate, max
    pub ember: Option<(f64, f64)>,      // radius, more
    pub court: Option<(f64, f64, f64)>, // radius, step, max
    pub venom: Option<f64>,             // stacks of poison a hit gives
    pub bursts: Option<f64>,            // health for each stack a blow takes at once
    pub reaps: Option<(f64, f64)>,      // rate, max
    pub seeds: Option<(f64, f64, f64, f64)>, // radius, reach, n, part
    pub dew: Option<(f64, f64, f64, f64)>, // radius, soak, time, every
    pub gleam: Option<f64>,             // how much harder it hits while it has a shield
    pub grove: Option<(f64, f64)>,      // more, back
    pub usurp: Option<(f64, f64, i64)>, // hp, every, most
    pub nurtures: bool,                 // it tends one of the plants that grow, between fights
    pub stun: f64,         // its blows daze for so long
    pub lash: Option<f64>, // degrees before it that a blow reaches
    pub dive: Option<f64>, // from how far off it dives at somebody
    pub fire: bool, // it sets oil alight
    pub battery: Option<f64>, // how much faster all guns of its army shoot
    pub crew: Option<Crew>,
    pub gun: Option<Gun>, // which one it is
    pub egg: Option<f64>,  // seconds until it hatches
    pub egg_of: Vec<(String, i64)>, // into whom and how many, for one that has not all of its pack in it
    pub rise: Option<Rise>,
    pub lays: Option<Brood>, // n in all
    pub lays_on: bool, // it walks as it lays, and never has done
    pub mine: Option<Mine>,
    pub jolt: Option<(f64, f64, f64)>, // radius, dmg, every
    pub heeds: Option<f64>, // from how far off somebody who pays health sets it off too
    pub rage: Option<f64>,  // how much harder it hits with nothing left
    pub stands: Option<(f64, f64)>, // seconds it does not fall, and the share of its health it needs by then
    pub twice: Option<f64>, // health it pays for a second shot
    pub tithe: Option<(f64, f64)>, // radius, share
    pub drilled: Option<f64>, // attack speed for each rank of its own
    pub hails: Option<f64>, // and for each of all houses
    pub honors: Option<(f64, f64)>, // radius, damage for each rank
    pub rushes: Option<f64>, // how much faster it heals one with nothing left
    pub swathes: Option<(f64, f64, f64)>, // share, most, time
    pub heals: Option<bool>, // whether light units, for a healer who knows only those or only the others
    pub repairs: bool,
    pub building: bool,
    pub shelter: Option<(f64, f64)>, // radius, cut: what it does for those near any building of ours
    pub thorns: Option<f64>, // what whoever bites it takes
    pub stalks: f64, // from how far off it goes for those behind the front, 0 for never
    pub drags: Option<(f64, f64, f64)>, // radius, pull, and the part of that for armored ones
    pub feasts: Option<(f64, f64, f64, i64)>, // radius, heal, dmg, and how often it gains
    pub breeds: Option<Brood>, // `every` is its radius
    pub warms: Option<f64>, // how much sooner all eggs come while it lives
    pub calls: Option<Calls>,
    pub upkeep: Option<(f64, f64)>, // cut, more: what it does for the structures of its army
    pub scraps: Option<(f64, i64, i64)>, // radius, how many an armored one leaves, most
    pub wakes: Option<(f64, f64)>, // it sleeps until so much of the army is gone, and every further one so much later
    pub abilities: Vec<Ability>,
    pub mode: Option<Mode>,
    /// D.UNITS of the kind it is a mode of, or itself.
    pub plain: usize,
    pub fights: bool, // Auto.fights
    pub hurts: bool,  // ClashSide.hurts
    pub casts: bool,  // D.casts
    pub sham: usize,  // what a mirage of it is: D.sham
}

/// D.edge, for whatever has a damage and a bonus.
pub fn edge(dmg: f64, bonus: (f64, f64), light: bool) -> f64 {
    let more = if light { bonus.0 } else { bonus.1 };
    if more > 0.0 && dmg > 0.0 {
        1.0 + more / dmg
    } else {
        1.0
    }
}

impl Kind {
    /// D.spell
    pub fn spell(&self, spell: Spell) -> Option<&Ability> {
        self.abilities.iter().find(|a| a.spell == spell)
    }
    pub fn is_one(&self, w: &Whom) -> bool {
        match w {
            Whom::Air => self.air,
            Whom::Melee => self.role == Role::Melee,
            Whom::Light => self.light,
            Whom::Heavy => !self.light,
            Whom::Pack(p) => self.pack == *p,
        }
    }
    pub fn armed(&self) -> bool {
        self.dmg > 0.0 && self.role != Role::Heal && !self.carry
    }
    pub fn can_hit(&self, air: bool) -> bool {
        self.armed() && (!air || !self.ground_only && (self.role != Role::Melee || self.air))
    }
    pub fn grounded(&self) -> bool {
        self.ground_only || self.armed() && !self.can_hit(true)
    }
    pub fn edge(&self, light: bool) -> f64 {
        edge(self.dmg, self.bonus, light)
    }
}

pub struct House {
    pub units: i64,
    pub might: f64,
    pub foe: bool, // of an army nobody can buy
}

/// R.power: what the health and damage of one of a house are multiplied by. Whoever comes from none is as strong as ever.
pub fn power(r: &Rules, house: Option<&House>, level: i64) -> f64 {
    house.map_or(1.0, |h| h.might) * r.level_mult(level)
}

/// Where a commander shops: the shared shop, or a pack.
#[derive(Clone, Debug, Default)]
pub struct Pack {
    pub name: String, // nothing for the shared shop
    /// Houses by their place in Data::pool, and their tier here, in the order the shop draws by.
    pub houses: Vec<(usize, i64)>,
    pub might: HashMap<String, f64>, // of a house that has another here
    pub scent: Option<(f64, f64)>,   // Blood Scent: rate, most
    pub keen: Vec<usize>,            // the kinds it is for
    pub grows: HashMap<usize, i64>,  // house: percent it gains each round
    pub feeds: HashMap<usize, i64>,  // and for each unit sold beside it
    pub ranks: bool,
    pub trains: Vec<usize>, // those who promote whom they are placed beside
    pub joins: Vec<usize>, // and those who gain a rank beside somebody who has one
    pub learns: HashMap<usize, i64>, // how many times that counts for it
    pub drills: HashMap<usize, i64>, // how many beside it gain a rank each round, for each level
    pub food: HashMap<usize, i64>,   // how many units it counts as when it is eaten
    pub lifts: Vec<usize>,           // kinds whose aura is for those who grow
    pub feasts: Vec<usize>,          // and for those who eat
    pub guns: i64,                   // that stand at once, 0 for any number
    pub walls: i64,                  // the same of other structures
}

impl Pack {
    pub fn tier(&self, house: usize) -> Option<i64> {
        self.houses.iter().find(|h| h.0 == house).map(|h| h.1)
    }
}

#[derive(Clone, Debug)]
pub struct Who {
    pub pack: Arc<Pack>,
    pub plots: usize,
    pub merge: i64, // copies that make one of level 2, and how many more one of the next
    pub steals: i64, // units, after a fight
    pub repeats: Option<i64>, // what the last one bought costs again, once a round
    pub free_rolls: i64, // a round
    pub income: i64, // more copper every round
    pub level_price: Option<i64>, // of the unit offered for a new level
    pub hoard: i64,
    pub line: Option<f64>, // for every full line
    pub digs: Option<f64>, // how much more health and damage they have there, for every round
    pub brood: Option<(f64, f64)>, // when light units spawn once more, and with what part of their health
    pub dig_in: Option<(f64, f64)>, // after, cut
    pub husks: Option<Husks>,
}

/// R.copies, R.stage and R.most_parts: how many copies are in a house, and back.
impl Who {
    pub fn copies(&self, level: i64, parts: i64) -> i64 {
        self.merge * (level - 1) + parts - (level - 1).min(1)
    }

    pub fn stage(&self, n: i64, levels: i64) -> (i64, i64) {
        let level = (1 + n / self.merge).min(levels);
        (level, 1 + n - self.copies(level, 1))
    }

    pub fn most_parts(&self, level: i64, levels: i64) -> i64 {
        if level >= levels {
            1
        } else {
            self.merge - (level == 1) as i64
        }
    }
}

/// What the fallen of a commander leave, to get up again.
#[derive(Clone, Debug)]
pub struct Husks {
    pub time: f64,
    pub hp: f64,
    pub light: Option<bool>,
}

/// A house of the shared pool, for the shop.
pub struct Pooled {
    pub name: String,
    pub kind: usize,
    pub pack: usize, // the number of its faction
    pub scout: bool,
    pub foe: bool, // of an army nobody can buy
}

/// What a house has gained for good, in percent of its health and of its damage: `grown` and `honed` in the scripts.
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct Gain {
    pub hp: i64,
    pub dmg: i64,
}

impl Gain {
    /// What a house is worth for it, as the lab's player sees it.
    pub fn worth(&self) -> f64 {
        ((1.0 + lush(self.hp)) * (1.0 + lush(self.dmg))).sqrt()
    }
}

/// R.lush
pub fn lush(gain: i64) -> f64 {
    gain as f64 / 100.0
}

/// What the packs say about those who gain for good, whoever has them.
#[derive(Clone, Debug, Default)]
pub struct Grow {
    pub eaters: Vec<String>,
    pub fed: Vec<usize>,      // the same as kinds
    pub growers: Vec<String>, // and whom they turn into
    pub kin: Vec<usize>,      // the same as kinds
    pub most: Vec<(String, i64)>,
    pub turns: Vec<(String, String, i64)>, // whom a house sends once it has gained so many percent of health
}

impl Grow {
    /// R.most_gain
    pub fn most(&self, kind: &str, full: f64) -> i64 {
        self.most.iter().find(|m| m.0 == kind).map_or(full as i64, |m| m.1)
    }
    /// R.makes
    pub fn makes<'a>(&'a self, kind: &'a str, grown: i64) -> &'a str {
        self.turns.iter().find(|t| t.0 == kind && grown >= t.2).map_or(kind, |t| &t.1)
    }
}

pub struct Data {
    pub grow: Grow,
    pub rules: Rules,
    pub shop: Shop,
    /// In the order of the file, which the shop draws by.
    pub pool: Vec<Pooled>,
    /// Of each of those, for a commander who has it not in his shop (R.tier_of).
    pub tiers: Vec<i64>,
    /// Who each of them is for a thief, if he can have him (R.SPOILS).
    pub stolen: Vec<Option<usize>>,
    unready: Option<String>, // why nobody can go shopping here
    pub kinds: Vec<Kind>,
    by_name: HashMap<String, Result<usize, String>>,
    houses: HashMap<String, Result<House, String>>,
    whos: HashMap<String, Result<Who, String>>,
    pub size: (i32, i32),
    pub ground: Vec<bool>,
    pub line: i64,
    pub core: (f64, f64),
    pub gather: (f64, f64),
}

/// Of no matter to a fight.
const LOOKS: &[&str] = &["name", "desc", "emoji", "color", "faces", "pack", "shop", "tier", "cost", "paths", "from", "like", "brood", "trick", "pitch", "house", "blurb", "hatch"];
const HOUSE_LOOKS: &[&str] = &["house", "tier", "says", "boss", "later", "stolen"];
const MAP: &[&str] = &["note", "size", "ground", "pad", "front"]; // the last two are where it is drawn
const PLAN: &[&str] = &["name", "brief", "map", "home", "line"];
const WHO_LOOKS: &[&str] = &["name", "bends", "face", "color", "trait", "rule", "says", "blurb"];

/// What is left of a unit in a mirage of it.
const SHAM: &[&str] = &["weight", "role", "air", "hits", "hp", "dmg", "rate", "range", "min", "speed", "r", "bark", "pack"];

const PACKS: &str = "data/squad/packs/";
pub const ZOMBIES: &str = "zombies"; // who leads them in data/rounds/zombies.json

fn dict<'a>(v: &'a Value, what: &str) -> Result<&'a Dict, String> {
    v.as_object().ok_or_else(|| format!("{what} is no dictionary"))
}

/// D._merge: `over` laid on `base`.
fn merge(base: &Dict, over: &Dict) -> Dict {
    let mut out = base.clone();
    for (k, v) in over {
        let named = |d: &Dict| d.get("name").and_then(Value::as_str).unwrap_or("").to_string();
        match (v, out.get(k)) {
            (Value::Null, _) => {
                out.shift_remove(k);
            }
            (Value::Object(new), Some(Value::Object(old))) if named(new).is_empty() || named(new) == named(old) => {
                let both = merge(old, new);
                out.insert(k.clone(), Value::Object(both));
            }
            _ => {
                out.insert(k.clone(), v.clone());
            }
        }
    }
    out
}

/// Reads a dictionary key by key and says what was never asked for.
struct Reader<'a> {
    d: &'a Dict,
    known: Vec<&'static str>,
    of: &'static str,
}

impl<'a> Reader<'a> {
    fn new(d: &'a Dict, of: &'static str) -> Reader<'a> {
        Reader { d, known: vec![], of }
    }
    fn get(&mut self, k: &'static str) -> Option<&'a Value> {
        self.known.push(k);
        self.d.get(k)
    }
    fn maybe(&mut self, k: &'static str) -> Result<Option<f64>, String> {
        match self.get(k) {
            None => Ok(None),
            Some(v) => v.as_f64().map(Some).ok_or_else(|| format!("{}{k} is no number", self.of)),
        }
    }
    fn num(&mut self, k: &'static str, other: f64) -> Result<f64, String> {
        Ok(self.maybe(k)?.unwrap_or(other))
    }
    fn must(&mut self, k: &'static str) -> Result<f64, String> {
        self.maybe(k)?.ok_or_else(|| format!("{}{k} is missing", self.of))
    }
    fn flag(&mut self, k: &'static str) -> Result<bool, String> {
        self.get(k).map_or(Ok(false), |v| v.as_bool().ok_or_else(|| format!("{}{k} is neither true nor false", self.of)))
    }
    fn part(&mut self, k: &'static str, of: &'static str) -> Result<Option<Reader<'a>>, String> {
        self.get(k).map(|v| dict(v, k).map(|d| Reader::new(d, of))).transpose()
    }
    fn done(&self, looks: &[&str]) -> Result<(), String> {
        match self.d.keys().find(|k| !self.known.contains(&k.as_str()) && !looks.contains(&k.as_str())) {
            Some(k) => Err(format!("{}{k}", self.of)),
            None => Ok(()),
        }
    }
}

fn bonus_of(d: &mut Reader) -> Result<(f64, f64), String> {
    let Some(mut b) = d.part("bonus", "bonus.")? else { return Ok((0.0, 0.0)) };
    let out = (b.num("light", 0.0)?, b.num("heavy", 0.0)?);
    b.done(&[])?;
    Ok(out)
}

fn young(name: Option<&Value>, n: f64, every: f64, life: f64) -> Result<Brood, String> {
    let name = name.and_then(Value::as_str).ok_or("young of nobody")?.to_string();
    Ok(Brood { name, kind: 0, n: n as i64, every, life })
}

fn ability_of(mut a: Reader) -> Result<Ability, String> {
    let name = a.get("name").and_then(Value::as_str).unwrap_or("").to_string();
    // The numbers each one needs; a missing one would be a mistake in the scripts as well.
    let (spell, must): (Spell, &[&str]) = match name.as_str() {
        "stim" => (Spell::Stim, &["cd", "radius", "time", "cost", "rate", "speed"]),
        "mend" => (Spell::Mend, &["cd", "radius", "heal"]),
        "yamato" => (Spell::Yamato, &["cd", "reach", "charge", "dmg", "energy"]),
        "quake" => (Spell::Quake, &["cd", "radius", "stun", "dmg"]),
        "nova" => (Spell::Nova, &["cd", "radius", "stun", "dmg"]),
        "hop" => (Spell::Hop, &["cd", "range"]),
        "rampart" => (Spell::Rampart, &["cd", "reach", "time", "hp", "len"]),
        "storm" => (Spell::Storm, &["cd", "reach", "radius", "dmg", "time"]),
        "shade" => (Spell::Shade, &["cd"]),
        "align" => (Spell::Align, &["cd", "time", "more"]),
        "nuke" => (Spell::Nuke, &["cd", "reach", "radius", "dmg", "fuse"]),
        "build" => (Spell::Build, &["cd", "life"]),
        "cloak" => (Spell::Cloak, &["cd", "drain"]),
        "fungus" => (Spell::Fungus, &["cd", "reach", "radius", "dmg", "time"]),
        "changeling" => (Spell::Changeling, &["cd", "life"]),
        "nova_ball" => (Spell::NovaBall, &["cd", "reach", "radius", "dmg", "speed"]),
        "lift" => (Spell::Lift, &["cd", "reach", "time", "drain"]),
        "stasis" => (Spell::Stasis, &["cd", "reach", "radius", "time", "arm", "max"]),
        "barrage" => (Spell::Barrage, &["cd", "reach", "radius", "dmg"]),
        "meteor" => (Spell::Meteor, &["cd", "reach", "radius", "dmg"]),
        "fear" => (Spell::Fear, &["cd", "radius", "time"]),
        "hush" => (Spell::Hush, &["cd", "reach", "radius", "time"]),
        "devour" => (Spell::Devour, &["cd", "reach", "giant", "heal"]),
        "lull" => (Spell::Lull, &["cd", "reach", "radius", "time"]),
        "tangle" => (Spell::Tangle, &["cd", "reach", "radius", "time", "share"]),
        "sew" => (Spell::Sew, &["cd", "reach", "hp", "dmg", "max"]),
        "murk" => (Spell::Murk, &["cd", "reach", "radius", "cut", "time"]),
        "oil" => (Spell::Oil, &["cd", "reach", "radius", "slow", "time", "dps", "burn", "max"]),
        "abduct" => (Spell::Abduct, &["cd", "reach"]),
        "timewarp" => (Spell::Timewarp, &["cd", "reach", "radius", "slow", "time"]),
        "leash" => (Spell::Leash, &["cd", "reach", "time"]),
        "sprout" => (Spell::Sprout, &["cd", "reach", "n", "life"]),
        "deadeye" => (Spell::Deadeye, &["cd", "reach", "dmg", "charge", "nerve"]),
        "blackout" => (Spell::Blackout, &["cd", "reach", "radius", "soak", "drain", "fuse"]),
        "backfire" => (Spell::Backfire, &["cd", "reach", "dmg"]),
        "haze" => (Spell::Haze, &["cd", "reach", "radius", "range", "time"]),
        "cling" => (Spell::Cling, &["cd", "reach", "radius", "dmg", "time"]),
        "jam" => (Spell::Jam, &["cd", "reach", "time"]),
        "corrode" => (Spell::Corrode, &["cd", "reach", "radius", "armor", "time", "fuse"]),
        "mirage" => (Spell::Mirage, &["cd", "reach", "n", "hp", "more", "time"]),
        "harpoon" => (Spell::Harpoon, &["cd", "reach", "radius", "dmg", "stun", "hook", "speed"]),
        "fuse_bomb" => (Spell::FuseBomb, &["cd", "reach", "radius", "grow", "dmg", "share", "most", "time"]),
        "reveal" => (Spell::Reveal, &["cd", "reach", "radius", "more", "time"]),
        "fissure" => (Spell::Fissure, &["cd", "reach", "radius", "dmg", "speed", "lands"]),
        "spiral" => (Spell::Spiral, &["cd", "reach", "radius", "dmg", "time", "turns", "n", "lands"]),
        "lobs" => (Spell::Lobs, &["cd", "reach", "radius", "dmg", "n", "fuse", "lands"]),
        "swathe" => (Spell::Swathe, &["cd", "reach", "radius", "dmg", "time", "arc", "lands"]),
        x => return Err(format!("ability {x}")),
    };
    if let Some(k) = must.iter().find(|k| !a.d.contains_key(**k)) {
        return Err(format!("{name} without {k}"));
    }
    let auto = a.flag("auto")?;
    // Those that go off by themselves are the only ones the passives know how to use, and the other way round.
    if auto != matches!(spell, Spell::Stim | Spell::Mend | Spell::Quake) {
        return Err(format!("{name} that goes off otherwise"));
    }
    let gun = match (spell, a.get("turret").and_then(Value::as_str)) {
        (Spell::Build, Some(t)) => Some(GUNS.iter().find(|g| g.0 == t).ok_or(format!("a turret that is a {t}"))?.1),
        (Spell::Build, None) => return Err("a turret that is none".into()),
        _ => None,
    };
    if a.d.contains_key("near") && !a.d.contains_key("reach") {
        return Err("a gun thrown who knows how far".into());
    }
    let low = match a.get("hits").map(Value::as_str) {
        None => false,
        Some(Some("ground")) => true,
        _ => return Err(format!("{name}.hits")),
    };
    let tip = match a.get("tip").map(Value::as_array) {
        None => None,
        Some(Some(v)) => match v.iter().filter_map(Value::as_f64).collect::<Vec<f64>>()[..] {
            [ahead, down] => Some((ahead, down)),
            _ => return Err(format!("{name}.tip")),
        },
        _ => return Err(format!("{name}.tip")),
    };
    let out = Ability {
        tip,
        turns: a.num("turns", 0.0)?,
        first: a.num("first", 0.0)?,
        arc: a.num("arc", 0.0)?,
        hurts: ["dmg", "sows"].iter().any(|k| a.d.contains_key(*k)) || gun.is_some_and(|g| !matches!(g, Gun::Repair | Gun::Barricade)),
        low,
        spell,
        auto,
        aim: a.flag("aim")? || spell == Spell::Hop,
        cd: a.num("cd", 0.0)?,
        energy: a.num("energy", 0.0)?,
        reach: a.maybe("reach")?,
        range: a.maybe("range")?,
        radius: a.num("radius", 2.0)?,
        time: a.num("time", 0.0)?,
        dmg: a.num("dmg", 0.0)?,
        cost: a.num("cost", 0.0)?,
        rate: a.num("rate", 0.0)?,
        speed: a.num("speed", 0.0)?,
        heal: a.num("heal", 0.0)?,
        charge: a.num("charge", 0.0)?,
        stun: a.num("stun", 0.0)?,
        hp: a.num("hp", 0.0)?,
        len: a.num("len", 0.0)?,
        more: a.num("more", 0.0)?,
        fuse: a.num("fuse", 0.35)?,
        lands: a.maybe("lands")?,
        life: a.num("life", 0.0)?,
        max: a.num("max", if spell == Spell::Build { 1e9 } else { 0.0 })? as i64,
        drain: a.num("drain", 0.0)?,
        arm: a.num("arm", 0.0)?,
        slow: a.num("slow", 0.0)?,
        n: a.num("n", 0.0)? as i64,
        nerve: a.num("nerve", 0.0)?,
        soak: a.num("soak", 0.0)?,
        armor: a.num("armor", 0.0)?,
        cut: a.num("cut", 0.0)?,
        dps: a.num("dps", 0.0)?,
        burn: a.num("burn", 0.0)?,
        gun,
        near: a.maybe("near")?,
        giant: a.num("giant", 0.0)?,
        size: a.num("size", 0.0)?,
        hook: a.num("hook", 0.0)?,
        grow: a.num("grow", 0.0)?,
        share: a.num("share", 0.0)?,
        venom: a.num("venom", 0.0)?,
        pays: a.maybe("pays")?,
        rank: a.num("rank", 0.0)? as i64,
        most: a.num("most", 0.0)?,
        behind: a.flag("behind")?,
        spent: a.flag("spent")?,
        young: match spell {
            Spell::Changeling => Some(young(a.get("kind"), 1.0, 0.0, a.num("life", 0.0)?)?),
            Spell::Sprout => Some(young(a.get("sows"), a.num("n", 0.0)?, 0.0, a.num("life", 0.0)?)?),
            _ => None,
        },
        name,
    };
    // What a Devourer learns from the dead of the squad run.
    a.done(&["tricks"])?;
    Ok(out)
}

fn kind_of(name: &str, s: &Dict) -> Result<Kind, String> {
    let mut d = Reader::new(s, "");
    let role = match d.get("role").and_then(Value::as_str) {
        Some("melee") => Role::Melee,
        Some("ranged") => Role::Ranged,
        Some("lob") => Role::Lob,
        Some("cone") => Role::Cone,
        Some("beam") => Role::Beam,
        Some("heal") => Role::Heal,
        x => return Err(format!("role {}", x.unwrap_or("none"))),
    };
    let ground_only = match d.get("hits").map(Value::as_str) {
        None => false,
        Some(Some("ground")) => true,
        _ => return Err("hits".into()),
    };
    let light = match d.get("weight").and_then(Value::as_str) {
        Some("light") => true,
        Some("heavy") => false,
        _ => return Err("weight".into()),
    };
    let mut k = Kind {
        name: name.into(),
        pack: s.get("pack").and_then(Value::as_str).unwrap_or("").into(),
        champion: s.contains_key("tier") && !s.contains_key("from"),
        light,
        role,
        ground_only,
        bonus: bonus_of(&mut d)?,
        air: d.flag("air")?,
        carry: d.maybe("carry")?.is_some(),
        hp: d.must("hp")?,
        dmg: d.must("dmg")?,
        rate: d.must("rate")?,
        range: d.must("range")?,
        min: d.num("min", 0.0)?,
        speed: d.must("speed")?,
        r: d.must("r")?,
        bark: d.num("bark", 0.0)?,
        line: d.maybe("line")?,
        multi: d.num("multi", 1.0)? as usize,
        bounce: d.num("bounce", 0.0)? as i64,
        splash: d.num("splash", 0.0)?,
        cleave: d.maybe("cleave")?,
        double: d.flag("double")?,
        sweep: None,
        circle: None,
        armor: 0.0,
        regen: None,
        regen_cap: 1.0,
        mobile: false,
        lock: None,
        chill: None,
        death: None,
        burst: false,
        charge: None,
        hidden: false,
        under: false,
        spell: d.flag("spell")?,
        mingle: false,
        stride: false,
        leads: false,
        door: None,
        unbowed: false,
        part: false,
        returns: None,
        parts: vec![],
        twin: None,
        next: None,
        den: None,
        aura: None,
        sting: None,
        sight: None,
        barrier: None,
        ramp: None,
        toss: None,
        rest_regen: None,
        salvo: 0,
        gang: None,
        corrupt: None,
        spawn: None,
        sow: None,
        consume: None,
        drones: None,
        canopy: None,
        taunt: None,
        feed: None,
        revive: None,
        gourd: None,
        link: None,
        ember: None,
        court: None,
        venom: None,
        bursts: None,
        reaps: None,
        seeds: None,
        dew: None,
        gleam: None,
        grove: None,
        usurp: None,
        nurtures: false,
        stun: d.num("stun", 0.0)?,
        lash: None,
        dive: None,
        fire: d.flag("fire")?,
        battery: None,
        crew: None,
        gun: None,
        egg: None,
        egg_of: vec![],
        rise: None,
        lays: None,
        lays_on: false,
        mine: None,
        jolt: None,
        heeds: None,
        rage: None,
        stands: None,
        twice: None,
        tithe: None,
        drilled: None,
        hails: None,
        honors: None,
        rushes: None,
        swathes: None,
        heals: match d.get("heals").map(Value::as_str) {
            None => None,
            Some(Some("light")) => Some(true),
            Some(Some("heavy")) => Some(false),
            _ => return Err("heals".into()),
        },
        repairs: d.flag("repairs")?,
        building: false,
        shelter: None,
        thorns: None,
        stalks: 0.0,
        drags: None,
        feasts: None,
        breeds: None,
        warms: None,
        calls: None,
        upkeep: None,
        scraps: None,
        wakes: None,
        abilities: vec![],
        mode: None,
        plain: 0,
        fights: false,
        hurts: false,
        casts: false,
        sham: 0,
    };
    if let Some(mut x) = d.part("sweep", "sweep.")? {
        k.sweep = Some((x.must("half")?, x.must("width")?));
        x.done(&[])?;
    }
    if let Some(mut x) = d.part("circle", "circle.")? {
        k.circle = Some(x.must("radius")?);
        x.done(&[])?;
    }
    if let Some(mut x) = d.part("lash", "lash.")? {
        k.lash = Some(x.must("arc")?);
        x.done(&[])?;
    }
    // A list, or the one it has.
    let one = d.part("ability", "ability.")?;
    if let Some(list) = d.get("abilities") {
        for a in list.as_array().ok_or("abilities are no list")? {
            k.abilities.push(ability_of(Reader::new(dict(a, "an ability")?, "ability."))?);
        }
    } else if let Some(a) = one {
        k.abilities.push(ability_of(a)?);
    }
    if let Some(mut m) = d.part("mode", "mode.")? {
        let circle = match m.part("circle", "mode.circle.")? {
            Some(mut c) => {
                let got = (c.must("reach")?, c.must("radius")?);
                c.done(&[])?;
                Some(got)
            }
            None => None,
        };
        k.mode = Some(Mode { time: m.must("time")?, walks: m.flag("walks")?, circle, kind: 0 });
        m.get("set");
        m.done(LOOKS)?;
    }
    if let Some(mut p) = d.part("passive", "passive.")? {
        k.armor = p.num("armor", 0.0)?;
        k.regen = p.maybe("regen")?;
        k.regen_cap = p.num("regen_cap", 1.0)?;
        k.mobile = p.flag("mobile")?;
        k.burst = p.flag("burst")?;
        k.hidden = p.flag("hidden")?;
        k.under = p.flag("under")?;
        k.mingle = p.flag("mingle")?;
        k.stride = p.flag("stride")?;
        k.leads = p.flag("leads")?;
        k.unbowed = p.flag("unbowed")?;
        k.part = p.flag("part")?;
        if let Some(mut x) = p.part("returns", "returns.")? {
            k.returns = Some((x.must("time")?, x.must("hp")?));
            x.done(&[])?;
        }
        if let Some(v) = p.get("parts") {
            for x in v.as_array().ok_or("parts")? {
                let at: Vec<f64> = x["at"].as_array().ok_or("parts.at")?.iter().filter_map(Value::as_f64).collect();
                let [ahead, side] = at[..] else { return Err("parts.at".into()) };
                k.parts.push((young(x.get("kind"), 1.0, 0.0, 0.0)?, v2(ahead, side)));
            }
        }
        if let Some(mut x) = p.part("twin", "twin.")? {
            k.twin = Some(young(x.get("kind"), 1.0, x.must("time")?, x.must("hp")?)?);
            x.done(&[])?;
        }
        if let Some(mut x) = p.part("next", "next.")? {
            k.next = Some(young(x.get("kind"), 1.0, x.must("time")?, 0.0)?);
            x.done(&[])?;
        }
        if let Some(mut x) = p.part("door", "door.")? {
            k.door = Some((x.must("cut")?, x.must("front")?));
            x.done(&[])?;
        }
        k.salvo = p.num("salvo", 0.0)? as usize;
        for (key, to) in [("rage", (&mut k.rage, "dmg")), ("twice", (&mut k.twice, "pays")), ("drilled", (&mut k.drilled, "rate")), ("hails", (&mut k.hails, "rate")), ("rushes", (&mut k.rushes, "more"))] {
            if let Some(mut x) = p.part(key, key)? {
                *to.0 = Some(x.must(to.1)?);
                x.done(&[])?;
            }
        }
        if let Some(mut x) = p.part("swathes", "swathes.")? {
            k.swathes = Some((x.must("share")?, x.must("most")?, x.must("time")?));
            x.done(&[])?;
        }
        let mut pair = |of: &'static str, a: &'static str, b: &'static str| -> Result<Option<(f64, f64)>, String> {
            let Some(mut x) = p.part(of, of)? else { return Ok(None) };
            let got = (x.must(a)?, x.must(b)?);
            x.done(&[])?;
            Ok(Some(got))
        };
        k.lock = pair("lock", "step", "max")?;
        k.chill = pair("chill", "slow", "time")?;
        k.stands = pair("stands", "time", "least")?;
        k.reaps = pair("reaps", "rate", "max")?;
        k.tithe = pair("tithe", "radius", "share")?;
        k.honors = pair("honors", "radius", "dmg")?;
        k.sight = pair("sight", "radius", "more")?;
        k.ramp = pair("ramp", "step", "max")?;
        k.rest_regen = pair("rest_regen", "hp", "after")?;
        k.corrupt = pair("corrupt", "more", "time")?;
        k.gang = pair("gang", "rate", "most")?;
        k.wakes = pair("wakes", "at", "later")?;
        k.upkeep = pair("upkeep", "cut", "more")?;
        if let Some(mut x) = p.part("death", "death.")? {
            let kind = x.get("kind").and_then(Value::as_str).unwrap_or("").to_string();
            if !["napalm", "puffer", "charge"].contains(&kind.as_str()) {
                return Err(format!("a death of {kind}"));
            }
            k.death = Some(Death { kind, radius: x.must("radius")?, dps: x.num("dps", 0.0)?, dmg: x.num("dmg", 0.0)?, bonus: bonus_of(&mut x)?, time: x.must("time")? });
            x.done(&[])?;
        }
        if let Some(mut x) = p.part("charge", "charge.")? {
            let stun = x.maybe("stun")?;
            k.charge = Some(Charge { range: x.must("range")?, speed: x.must("speed")?, cd: x.must("cd")?, stun: stun.map(|s| Ok::<_, String>((s, x.must("radius")?))).transpose()? });
            x.done(&[])?;
        }
        if let Some(mut x) = p.part("den", "den.")? {
            k.den = Some(Den { radius: x.must("radius")?, speed: x.num("speed", 0.0)?, heal: x.num("heal", 0.0)? });
            x.done(&[])?;
        }
        if let Some(mut x) = p.part("aura", "aura.")? {
            let whom = match x.get("for") {
                None => None,
                Some(w) => Some(match w.as_str() {
                    Some("air") => Whom::Air,
                    Some("melee") => Whom::Melee,
                    Some("light") => Whom::Light,
                    Some("heavy") => Whom::Heavy,
                    Some(p @ ("humans" | "beasts" | "plants")) => Whom::Pack(p.into()),
                    _ => return Err("an aura for somebody new".into()),
                }),
            };
            // One for the whole army reaches everywhere.
            let army = x.flag("army")?;
            let radius = if army { f64::INFINITY } else { x.must("radius")? };
            k.aura = Some(Aura { radius, army, dmg: x.num("dmg", 0.0)?, rate: x.num("rate", 0.0)?, armor: x.num("armor", 0.0)?, cut: x.num("cut", 0.0)?, charge: x.num("charge", 0.0)?, whom });
            x.done(&[])?;
        }
        if let Some(mut x) = p.part("sting", "sting.")? {
            k.sting = Some((x.must("dmg")?, x.must("rate")?, x.must("range")?));
            x.done(&[])?;
        }
        if let Some(mut x) = p.part("barrier", "barrier.")? {
            k.barrier = Some((x.must("soak")?, x.must("time")?, x.must("every")?));
            x.done(&[])?;
        }
        if let Some(mut x) = p.part("toss", "toss.")? {
            k.toss = Some(Toss { every: x.must("every")?, range: x.must("range")?, radius: x.must("radius")?, dmg: x.must("dmg")?, push: x.must("push")?, pays: x.maybe("pays")? });
            x.done(&[])?;
        }
        if let Some(mut x) = p.part("consume", "consume.")? {
            k.consume = Some(Consume { below: x.must("below")?, hp: x.must("hp")?, energy: x.must("energy")?, every: x.must("every")?, reach: x.must("reach")? });
            x.done(&[])?;
        }
        if let Some(mut x) = p.part("drones", "drones.")? {
            k.drones = Some(Drones { n: x.must("n")? as usize, dmg: x.must("dmg")?, rate: x.must("rate")?, rebuild: x.must("rebuild")?, reach: x.must("reach")?, leash: x.must("leash")?, speed: x.must("speed")?, life: x.must("life")? });
            x.done(&[])?;
        }
        if let Some(mut x) = p.part("canopy", "canopy.")? {
            k.canopy = Some(x.must("radius")?);
            x.done(&[])?;
        }
        if let Some(mut x) = p.part("spawn", "spawn.")? {
            k.spawn = Some(young(x.get("kind"), x.must("n")?, x.must("every")?, x.must("life")?)?);
            x.done(&[])?;
        }
        if let Some(mut x) = p.part("sow", "sow.")? {
            k.sow = Some(young(x.get("kind"), x.must("max")?, 0.0, x.must("life")?)?);
            x.done(&[])?;
        }
        if let Some(mut x) = p.part("egg", "egg.")? {
            k.egg = Some(x.must("time")?);
            if let Some(of) = x.get("of") {
                k.egg_of = dict(of, "egg.of")?.iter().map(|(n, v)| Ok((n.clone(), v.as_f64().ok_or("egg.of")? as i64))).collect::<Result<_, String>>()?;
            }
            x.done(&[])?;
        }
        if let Some(mut x) = p.part("rise", "rise.")? {
            let (every, step, most) = (x.must("every")?, x.must("step")?, x.must("most")?);
            k.rise = Some(Rise { ticks: (every / DT).round() as i64, step, steps: (most / step).round() as i64, rate: x.flag("rate")?, dmg: x.flag("dmg")?, hp: x.flag("hp")? });
            x.done(&["looks"])?;
        }
        if let Some(mut x) = p.part("lays", "lays.")? {
            k.lays = Some(young(x.get("kind"), x.must("n")?, x.must("every")?, x.must("life")?)?);
            k.lays_on = x.flag("walks")?;
            x.done(&[])?;
        }
        k.thorns = p.maybe("thorns")?;
        k.building = p.flag("building")?;
        if let Some(mut x) = p.part("shelter", "shelter.")? {
            k.shelter = Some((x.must("radius")?, x.must("cut")?));
            x.done(&[])?;
        }
        if let Some(mut x) = p.part("mine", "mine.")? {
            let ahead = x.maybe("ahead")?;
            let ahead = ahead.map(|far| Ok::<_, String>((far, x.must("reach")?))).transpose()?;
            k.mine = Some(Mine { dmg: x.must("dmg")?, radius: x.must("radius")?, every: x.must("every")?, max: x.must("max")? as i64, ahead });
            x.done(&[])?;
        }
        if let Some(mut x) = p.part("jolt", "jolt.")? {
            k.jolt = Some((x.must("radius")?, x.must("dmg")?, x.must("every")?));
            k.heeds = x.maybe("heeds")?;
            x.done(&[])?;
        }
        k.stalks = p.num("stalks", 0.0)?;
        if let Some(mut x) = p.part("drags", "drags.")? {
            k.drags = Some((x.must("radius")?, x.must("pull")?, x.must("heavy")?));
            x.done(&[])?;
        }
        if let Some(mut x) = p.part("feasts", "feasts.")? {
            let (dmg, most) = (x.must("dmg")?, x.must("most")?);
            k.feasts = Some((x.must("radius")?, x.must("heal")?, dmg, (most / dmg).round() as i64));
            x.done(&[])?;
        }
        if let Some(mut x) = p.part("breeds", "breeds.")? {
            k.breeds = Some(young(x.get("kind"), x.must("n")?, x.must("radius")?, x.must("life")?)?);
            x.done(&[])?;
        }
        if let Some(mut x) = p.part("warms", "warms.")? {
            k.warms = Some(x.must("more")?);
            x.done(&[])?;
        }
        if let Some(mut x) = p.part("calls", "calls.")? {
            let gun = |n: &String| GUNS.iter().find(|g| g.0 == n).map(|g| g.1).ok_or(format!("a beacon that calls a {n}"));
            let of = dict(x.get("of").ok_or("a beacon that calls nothing")?, "calls.of")?.iter().map(|(n, v)| Ok((gun(n)?, v.as_f64().ok_or("calls.of")?))).collect::<Result<_, String>>()?;
            k.calls = Some(Calls { every: x.must("every")?, fall: x.must("fall")?, life: x.must("life")?, of });
            x.done(&[])?;
        }
        if let Some(mut x) = p.part("scraps", "scraps.")? {
            k.scraps = Some((x.must("radius")?, x.must("heavy")? as i64, x.must("max")? as i64));
            x.done(&[])?;
        }
        if let Some(mut x) = p.part("dive", "dive.")? {
            k.dive = Some(x.must("range")?);
            x.done(&[])?;
        }
        k.nurtures = p.flag("nurtures")?;
        if let Some(mut x) = p.part("taunt", "taunt.")? {
            k.taunt = Some((x.must("radius")?, x.must("time")?, x.must("every")?));
            x.done(&[])?;
        }
        if let Some(mut x) = p.part("root", "root.")? {
            k.feed = Some(x.must("feed")?);
            x.done(&["name"])?;
        }
        if let Some(mut x) = p.part("revive", "revive.")? {
            k.revive = Some((x.must("hp")?, x.must("energy")?, x.flag("ripe")?));
            x.done(&[])?;
        }
        if let Some(mut x) = p.part("gourd", "gourd.")? {
            k.gourd = Some((x.must("radius")?, x.must("speed")?));
            x.done(&[])?;
        }
        if let Some(mut x) = p.part("link", "link.")? {
            k.link = Some((x.must("radius")?, x.must("rate")?, x.must("max")?));
            x.done(&[])?;
        }
        if let Some(mut x) = p.part("ember", "ember.")? {
            k.ember = Some((x.must("radius")?, x.must("more")?));
            x.done(&[])?;
        }
        if let Some(mut x) = p.part("court", "court.")? {
            k.court = Some((x.must("radius")?, x.must("step")?, x.must("max")?));
            x.done(&[])?;
        }
        k.venom = p.maybe("venom")?;
        k.bursts = p.maybe("bursts")?;
        if let Some(mut x) = p.part("seeds", "seeds.")? {
            k.seeds = Some((x.must("radius")?, x.must("reach")?, x.must("n")?, x.must("part")?));
            x.done(&[])?;
        }
        if let Some(mut x) = p.part("dew", "dew.")? {
            k.dew = Some((x.must("radius")?, x.must("soak")?, x.must("time")?, x.must("every")?));
            x.done(&[])?;
        }
        if let Some(mut x) = p.part("gleam", "gleam.")? {
            k.gleam = Some(x.must("dmg")?);
            x.done(&[])?;
        }
        if let Some(mut x) = p.part("grove", "grove.")? {
            k.grove = Some((x.must("more")?, x.must("back")?));
            x.done(&[])?;
        }
        if let Some(mut x) = p.part("usurp", "usurp.")? {
            k.usurp = Some((x.must("hp")?, x.must("every")?, x.num("most", 1e9)? as i64));
            x.done(&[])?;
        }
        if let Some(mut x) = p.part("battery", "battery.")? {
            k.battery = Some(x.must("more")?);
            x.done(&[])?;
        }
        if let Some(mut x) = p.part("crew", "crew.")? {
            let name = x.get("kind").and_then(Value::as_str).ok_or("a crew of nobody")?.to_string();
            k.crew = Some(Crew { name, n: x.must("n")? as i64, best: x.flag("best")?, kind: 0, aboard: 0 });
            x.done(&[])?;
        }
        if p.flag("ports")? != k.crew.is_some() {
            return Err("ports without a crew, or a crew without ports".into());
        }
        p.get("warp"); // where a roll of the squad run lands: of no matter here
        p.get("deep"); // whether it tunnels to another room
        p.done(&[])?;
    }
    d.done(LOOKS)?;
    // A mirage of an egg has no name and no egg in it; nobody makes one.
    if k.speed <= 0.0 && k.egg.is_none() && k.lays.is_none() && k.calls.is_none() && !k.building && !k.part && s.contains_key("name") {
        return Err("no legs".into());
    }
    Ok(k)
}

/// An entry of data/rounds/packs.json.
fn pack_of(p: &Dict, pool: &[Pooled]) -> Result<Pack, String> {
    let mut d = Reader::new(p, "");
    let mut out = Pack::default();
    if let Some(mut s) = d.part("scent", "scent.")? {
        out.scent = Some((s.must("rate")?, s.must("most")?));
        s.done(&[])?;
    }
    out.guns = d.num("guns", 0.0)? as i64;
    out.walls = d.num("walls", 0.0)? as i64;
    out.ranks = d.flag("ranks")?;
    for (k, h) in dict(d.get("houses").ok_or("no houses")?, "houses")? {
        let at = pool.iter().position(|o| o.name == *k).ok_or_else(|| format!("no house of {k}"))?;
        let mut h = Reader::new(dict(h, k)?, "house.");
        out.houses.push((at, h.must("tier")? as i64));
        if let Some(m) = h.maybe("might")? {
            out.might.insert(k.clone(), m);
        }
        if h.flag("scent")? {
            out.keen.push(pool[at].kind);
        }
        for (key, list) in [("grows", &mut out.grows), ("feeds", &mut out.feeds), ("learns", &mut out.learns), ("drills", &mut out.drills), ("food", &mut out.food)] {
            if let Some(n) = h.maybe(key)? {
                list.insert(at, n as i64);
            }
        }
        for (key, list) in [("trains", &mut out.trains), ("joins", &mut out.joins)] {
            if h.flag(key)? {
                list.push(at);
            }
        }
        match h.get("lifts").map(Value::as_str) {
            None => {}
            Some(Some("grows")) => out.lifts.push(pool[at].kind),
            Some(Some("feeds")) => out.feasts.push(pool[at].kind),
            _ => return Err("house.lifts".into()),
        }
        h.get("turns"); // read by grow_of, for whoever has one
        h.get("most");
        h.done(&["says", "desc"])?;
    }
    d.done(&["name", "icon", "trait", "rule", "blurb"])?;
    Ok(out)
}

/// R.GROWERS, R.TURNS and R.MOST: what the packs say about those who gain for good.
fn grow_of(packs: &Dict, ranks: i64) -> Result<Grow, String> {
    let mut out = Grow::default();
    for p in packs.values() {
        let ranked = p.get("ranks").and_then(Value::as_bool).unwrap_or(false);
        for (house, h) in p.get("houses").and_then(Value::as_object).into_iter().flatten() {
            if h.get("grows").is_some() {
                out.growers.push(house.clone());
            }
            if h.get("feeds").is_some() {
                out.eaters.push(house.clone());
            }
            if let Some(m) = h.get("most") {
                out.most.push((house.clone(), m.as_f64().ok_or("the most it gains is no number")? as i64));
            } else if ranked {
                out.most.push((house.clone(), ranks));
            }
            if let Some(t) = h.get("turns") {
                let mut t = Reader::new(dict(t, house)?, "turns.");
                let into = t.get("into").and_then(Value::as_str).ok_or("it turns into nobody")?.to_string();
                out.growers.push(into.clone());
                out.turns.push((house.clone(), into, t.must("at")? as i64));
                t.done(&[])?;
            }
        }
    }
    Ok(out)
}

/// The tier of a house in the first pack that has it, or in the shared shop.
fn tiers_of(houses: &Value, packs: &Value, pool: &[Pooled]) -> Vec<i64> {
    let tier = |h: &Value| h.get("stolen").unwrap_or(h).get("tier").and_then(Value::as_f64).map_or(0, |t| t as i64);
    let packed = |k: &str| packs.as_object().into_iter().flat_map(|p| p.values()).find_map(|p| p["houses"].get(k)).map(tier);
    pool.iter().map(|h| packed(&h.name).unwrap_or_else(|| tier(&houses[&h.name]).max(1))).collect()
}

/// What a commander who plays a pack is called in Data::whos: `mole@plants`.
fn paired(name: &str, pack: &str) -> String {
    if pack.is_empty() { name.into() } else { format!("{name}@{pack}") }
}

/// The commander and the pack that a town or a plan names, nothing for the one of his entry.
pub fn named(v: &Value) -> Option<(&str, &str)> {
    Some((v["who"].as_str()?, v.get("pack").map_or(Some(""), Value::as_str)?))
}

fn who_of(c: &Dict, r: &Rules, packs: &HashMap<String, Result<Arc<Pack>, String>>) -> Result<Who, String> {
    let mut d = Reader::new(c, "");
    let pack = match d.get("pack").map(|p| p.as_str().unwrap_or("?")) {
        None => packs[""].clone()?,
        Some(p) => packs.get(p).ok_or_else(|| format!("pack {p}"))?.clone()?,
    };
    let mut w = Who { pack, steals: d.num("steals", 0.0)? as i64, repeats: d.maybe("repeats")?.map(|p| p as i64), free_rolls: d.num("free_rolls", 0.0)? as i64, income: d.num("income", 0.0)? as i64, level_price: d.maybe("level_price")?.map(|p| p as i64), hoard: d.num("hoard", 0.0)? as i64, merge: d.num("merge", r.MERGE)? as i64, plots: d.num("plots", r.COLS * r.ROWS)? as usize, line: d.maybe("line")?, digs: d.maybe("digs")?, brood: None, dig_in: None, husks: None };
    if let Some(mut b) = d.part("brood", "brood.")? {
        w.brood = Some((b.must("after")?, b.must("hp")?));
        b.done(&[])?;
    }
    if let Some(mut b) = d.part("dig_in", "dig_in.")? {
        w.dig_in = Some((b.must("after")?, b.must("cut")?));
        b.done(&[])?;
    }
    if let Some(mut b) = d.part("husks", "husks.")? {
        let light = match b.get("weight").map(Value::as_str) {
            None => None,
            Some(Some("light")) => Some(true),
            Some(Some("heavy")) => Some(false),
            _ => return Err("husks.weight".into()),
        };
        w.husks = Some(Husks { time: b.must("time")?, hp: b.must("hp")?, light });
        b.done(&[])?;
    }
    d.done(WHO_LOOKS)?;
    Ok(w)
}

/// Every kind that is known through and through, those in their modes after them, and by name where it is or why it is not.
fn kinds_of(all: &HashMap<String, Dict>, rules: &Rules) -> (Vec<Kind>, HashMap<String, Result<usize, String>>) {
    let mut names: Vec<&String> = all.keys().collect();
    names.sort();
    // A kind, and what it is in its mode.
    let read = |n: &str| -> Result<(Kind, Option<Kind>), String> {
        let s = &all[n];
        let k = kind_of(n, s)?;
        let there = match s.get("mode") {
            None => None,
            Some(m) => {
                let mut both = merge(s, dict(m.get("set").ok_or("a mode without anything set")?, "mode.set")?);
                both.shift_remove("mode");
                Some(kind_of(n, &both).map_err(|e| format!("in its mode: {e}"))?)
            }
        };
        Ok((k, there))
    };
    let mut got: HashMap<&str, Result<(Kind, Option<Kind>), String>> = names.iter().map(|n| (n.as_str(), read(n))).collect();
    // Whoever sends out young that are not known is not known either.
    loop {
        let bad = names.iter().find_map(|n| {
            let (k, there) = got[n.as_str()].as_ref().ok()?;
            let young = [Some(k), there.as_ref()].into_iter().flatten().flat_map(|k| [&k.spawn, &k.sow, &k.lays, &k.breeds, &k.twin, &k.next].into_iter().flatten().chain(k.parts.iter().map(|p| &p.0)).chain(k.abilities.iter().filter_map(|a| a.young.as_ref())).map(|y| y.name.clone()).chain(k.crew.iter().map(|c| c.name.clone())).chain(k.egg_of.iter().map(|o| o.0.clone())));
            let y = young.into_iter().find(|y| !matches!(got.get(y.as_str()), Some(Ok(_))))?;
            Some((n.as_str(), format!("its young, {y}")))
        });
        match bad {
            Some((n, why)) => got.insert(n, Err(why)),
            None => break,
        };
    }
    let (mut kinds, mut by_name) = (vec![], HashMap::new());
    for n in &names {
        let at = got.remove(n.as_str()).unwrap().map(|(mut k, there)| {
            let i = kinds.len();
            k.plain = i;
            k.fights = k.armed() || k.role != Role::Heal && there.as_ref().is_some_and(Kind::armed) || k.drones.is_some();
            k.casts = k.abilities.iter().any(|a| a.energy > 0.0);
            k.hurts = k.fights || k.abilities.iter().any(|a| a.hurts) || k.spawn.is_some() || k.sting.is_some() || k.crew.is_some() || k.egg.is_some() || k.lays.is_some() || k.calls.is_some();
            if let Some(mut t) = there {
                (t.plain, t.fights, t.hurts, t.casts) = (i, k.fights, k.hurts, k.casts);
                k.mode.as_mut().unwrap().kind = i + 1;
                t.mode = k.mode.clone();
                kinds.push(k);
                kinds.push(t);
            } else {
                kinds.push(k);
            }
            i
        });
        by_name.insert(n.to_string(), at);
    }
    // What a mirage of each is, behind all of them.
    for i in 0..kinds.len() {
        let k: &Kind = &kinds[i];
        let s = &all[&k.name];
        let bare: Dict = SHAM.iter().filter_map(|f| s.get(*f).map(|v| (f.to_string(), v.clone()))).collect();
        let mut t = kind_of(&k.name, &bare).unwrap();
        (t.champion, t.plain, t.fights, t.hurts, t.casts) = (k.champion, k.plain, k.fights, k.hurts, k.casts);
        t.sham = kinds.len();
        kinds[i].sham = kinds.len();
        kinds.push(t);
    }
    // What a side sets down, as the other has it in D.BUGS (M.enlist).
    for (n, r) in GUNS.iter().map(|g| (g.0, 0.45)).chain([("stone", 0.32)]) {
        let bare: Dict = serde_json::from_str(r#"{"role": "ranged", "weight": "heavy", "hp": 1, "dmg": 0, "rate": 1, "range": 0, "speed": 1}"#).unwrap();
        let mut s = bare.clone();
        s.insert("r".into(), r.into());
        let mut k = kind_of(n, &s).unwrap();
        if n == "barricade" {
            k.r = rules.BARRICADE_R;
        }
        k.speed = 0.0;
        k.plain = kinds.len();
        k.gun = GUNS.iter().find(|g| g.0 == n).map(|g| g.1);
        k.fire = matches!(k.gun, Some(Gun::Flame | Gun::Mortar));
        k.ground_only = k.fire;
        by_name.insert(n.into(), Ok(k.plain));
        kinds.push(k);
    }
    for i in 0..kinds.len() {
        let place = |y: &mut Brood| y.kind = *by_name[&y.name].as_ref().unwrap();
        let k = &mut kinds[i];
        k.spawn.iter_mut().chain(k.sow.iter_mut()).chain(k.lays.iter_mut()).chain(k.breeds.iter_mut()).chain(k.twin.iter_mut()).chain(k.next.iter_mut()).chain(k.parts.iter_mut().map(|p| &mut p.0)).for_each(place);
        k.abilities.iter_mut().filter_map(|a| a.young.as_mut()).for_each(place);
    }
    // Riders reach from the side of their bus.
    for i in 0..kinds.len() {
        let Some(crew) = kinds[i].crew.clone() else { continue };
        let kind = *by_name[&crew.name].as_ref().unwrap();
        let mut rider = kinds[kind].clone();
        rider.r = kinds[kinds[i].plain].r;
        kinds.push(rider);
        kinds[i].crew = Some(Crew { kind, aboard: kinds.len() - 1, ..crew });
    }
    (kinds, by_name)
}

impl Data {
    /// From the folder with `data/` in it.
    pub fn open(root: &str) -> Result<Data, String> {
        let at = std::path::Path::new(root);
        let mut files = HashMap::new();
        let packs = at.join(PACKS);
        for e in std::fs::read_dir(&packs).map_err(|e| format!("{}: {e}", packs.display()))? {
            let n = e.map_err(|e| e.to_string())?.file_name().to_string_lossy().into_owned();
            if n.ends_with(".json") {
                files.insert(format!("{PACKS}{n}"), String::new());
            }
        }
        for p in Data::files() {
            files.insert(p, String::new());
        }
        for (p, text) in files.iter_mut() {
            *text = std::fs::read_to_string(at.join(p)).map_err(|e| format!("{p}: {e}"))?;
        }
        Data::read(&files)
    }

    /// What is read besides the packs.
    pub fn files() -> Vec<String> {
        Self::FILES.iter().map(|f| f.to_string()).chain(Rules::files()).collect()
    }

    const FILES: &'static [&'static str] = &["data/rounds/houses.json", "data/rounds/packs.json", "data/rounds/commanders.json", "data/rounds/zombies.json", "data/missions/arena.json", "data/missions/maps/arena.json"];

    /// From the texts of the files by path.
    pub fn read(files: &HashMap<String, String>) -> Result<Data, String> {
        let json = |p: &str| -> Result<Value, String> { crate::godot::json(files.get(p).ok_or_else(|| format!("{p} is missing"))?).map_err(|e| format!("{p}: {e}")) };
        let rules = Rules::read(files)?;
        let mut packs: Vec<&String> = files.keys().filter(|p| p.starts_with(PACKS)).collect();
        packs.sort();
        let mut all: HashMap<String, Dict> = HashMap::new();
        let mut variants: Vec<(String, String, Dict)> = vec![];
        for p in packs {
            let pack = p[PACKS.len()..].split('.').next().unwrap().to_string();
            let d = json(p)?;
            for (what, own) in [("units", true), ("variants", false)] {
                let Some(list) = d.get(what) else { continue };
                for (kind, s) in dict(list, p)? {
                    let mut s = dict(s, kind)?.clone();
                    if own {
                        s.insert("pack".into(), pack.clone().into());
                        all.insert(kind.clone(), s);
                    } else {
                        variants.push((kind.clone(), pack.clone(), s));
                    }
                }
            }
        }
        let over = |base: &Dict, v: &Dict| {
            let mut s = merge(base, v);
            if v.contains_key("ability") != v.contains_key("abilities") {
                s.shift_remove(if v.contains_key("ability") { "abilities" } else { "ability" });
            }
            s
        };
        let mut like: Vec<(String, String)> = all.iter().filter_map(|(k, s)| Some((k.clone(), s.get("like")?.as_str()?.to_string()))).collect();
        while !like.is_empty() {
            // Whoever is like one who is like a third waits for him.
            let (now, later): (Vec<_>, Vec<_>) = like.iter().cloned().partition(|(_, of)| !like.iter().any(|(k, _)| k == of));
            if now.is_empty() {
                return Err(format!("{} is like himself", like[0].0));
            }
            for (kind, of) in now {
                let s = over(all.get(&of).ok_or_else(|| format!("{kind} is like nobody"))?, &all[&kind]);
                all.insert(kind, s);
            }
            like = later;
        }
        // The first of a list is its `ability` too.
        for s in all.values_mut() {
            if let Some(a) = s.get("abilities").and_then(|l| l.get(0)).cloned() {
                s.insert("ability".into(), a);
            }
        }
        for (kind, pack, v) in variants {
            let from = v.get("from").and_then(Value::as_str).unwrap_or("");
            let mut s = over(all.get(from).ok_or_else(|| format!("{kind} is a path of nobody"))?, &v);
            s.insert("pack".into(), pack.into());
            all.insert(kind, s);
        }
        let (kinds, by_name) = kinds_of(&all, &rules);
        let mut houses = HashMap::new();
        let (mut pool, mut packs_of, mut unready) = (vec![], vec![], None);
        let mut shared = Pack::default();
        let zombies = json("data/rounds/zombies.json")?;
        let theirs = dict(&zombies["houses"], "the houses of the zombies")?;
        let mut horde = Pack { name: ZOMBIES.into(), ..Pack::default() };
        for (k, h) in dict(&json("data/rounds/houses.json")?, "houses")?.iter().chain(theirs) {
            let pack = all.get(k).and_then(|s| s["pack"].as_str()).ok_or_else(|| format!("house of nobody: {k}"))?.to_string();
            let tier = h.get("tier").map_or(Some(0.0), Value::as_f64).ok_or_else(|| format!("the tier of {k} is no number"))? as i64;
            let faction = packs_of.iter().position(|p| *p == pack).unwrap_or_else(|| {
                packs_of.push(pack.clone());
                packs_of.len() - 1
            });
            let mut h = Reader::new(dict(h, k)?, "house.");
            let scout = h.get("scout").is_some_and(|s| s.as_bool() != Some(false));
            let foe = theirs.contains_key(k);
            let house = House { units: h.must("units")? as i64, might: h.num("might", 1.0)?, foe };
            // A house with something about it that is not known here is as good as none.
            match h.done(HOUSE_LOOKS) {
                Ok(()) => houses.insert(k.clone(), Ok(house)),
                Err(why) => {
                    unready = Some(format!("the house of {k}: {why}"));
                    houses.insert(k.clone(), Err(why))
                }
            };
            match &by_name[k] {
                Ok(kind) => {
                    if tier > 0 {
                        if theirs.contains_key(k) { &mut horde } else { &mut shared }.houses.push((pool.len(), tier));
                    }
                    pool.push(Pooled { name: k.clone(), kind: *kind, pack: faction, scout, foe });
                }
                Err(why) => unready = Some(format!("{k}: {why}")),
            }
        }
        let mut shops: HashMap<String, Result<Arc<Pack>, String>> = HashMap::from([(String::new(), Ok(Arc::new(shared)))]);
        let packs = json("data/rounds/packs.json")?;
        let grow = grow_of(dict(&packs, "packs")?, (rules.RANK * rules.RANKS) as i64)?;
        for (k, p) in dict(&packs, "packs")? {
            let got = pack_of(dict(p, k)?, &pool);
            if let Err(why) = &got {
                unready = Some(format!("the pack of {k}: {why}"));
            }
            let got = got.map(|p| Arc::new(Pack { name: k.clone(), ..p }));
            shops.insert(k.clone(), got);
        }
        let mut whos = HashMap::new();
        let mut enlist = |k: &str, c: &Dict| {
            whos.insert(k.to_string(), who_of(c, &rules, &shops));
            for p in shops.keys().filter(|p| !p.is_empty()) {
                let mut his = c.clone();
                his.insert("pack".into(), p.as_str().into());
                whos.insert(paired(k, p), who_of(&his, &rules, &shops));
            }
        };
        for (k, c) in dict(&json("data/rounds/commanders.json")?, "commanders")? {
            enlist(k, dict(c, k)?);
        }
        // Whom the balance lab measures the others by: no rule and no hero.
        enlist("lab_plain", &Dict::new());
        // Without a pack he has everybody.
        let mut known = dict(&json("data/rounds/houses.json")?, "houses")?.clone();
        known.extend(theirs.clone());
        let known = Value::Object(known);
        let tiers = tiers_of(&known, &packs, &pool);
        let of = |h: &Pooled| known[&h.name]["stolen"]["of"].as_str();
        let stolen = pool.iter().enumerate().map(|(i, h)| if h.foe { pool.iter().position(|s| of(s) == Some(&h.name)) } else { Some(i) }).collect();
        let shared = shops[""].clone()?;
        let all = Pack { houses: (0..pool.len()).filter(|&h| !theirs.contains_key(&pool[h].name)).map(|h| (h, shared.tier(h).unwrap_or(tiers[h]))).collect(), ..Pack::default() };
        whos.insert("lab_plain".into(), who_of(&Dict::new(), &rules, &HashMap::from([(String::new(), Ok(Arc::new(all)))])));
        // Who leads the zombies has nobody else, and nobody has them in his shop.
        let boss = who_of(dict(&zombies["who"], "who leads the zombies")?, &rules, &HashMap::from([(String::new(), Ok(Arc::new(horde)))]));
        whos.insert(ZOMBIES.into(), boss);
        let map = json("data/missions/maps/arena.json")?;
        if let Some(k) = dict(&map, "the map")?.keys().find(|k| !MAP.contains(&k.as_str())) {
            return Err(format!("the map has something new: {k}"));
        }
        let size = (map["size"][0].as_f64().unwrap_or(0.0) as i32, map["size"][1].as_f64().unwrap_or(0.0) as i32);
        let ground: Vec<bool> = map["ground"].as_array().map(|rows| rows.iter().flat_map(|r| r.as_str().unwrap_or("").chars().map(|c| c != '#')).collect()).unwrap_or_default();
        if ground.is_empty() || ground.len() != (size.0 * size.1) as usize {
            return Err("the arena's ground is not as big as its size".into());
        }
        let plan = json("data/missions/arena.json")?;
        if let Some(k) = dict(&plan, "the arena")?.keys().find(|k| !PLAN.contains(&k.as_str())) {
            return Err(format!("the arena has something new: {k}"));
        }
        if plan["map"] != "arena" {
            return Err("the arena has another map".into());
        }
        let line = plan["line"].as_f64().ok_or("the arena has no line")? as i64;
        let place = |k: &str| Some((plan["home"][k][0].as_f64()?, plan["home"][k][1].as_f64()?));
        let (core, gather) = place("core").zip(place("gather")).ok_or("the arena has no home")?;
        // A fight does without the shop, so one that cannot be read stops only the shopping.
        let shop = Shop::read(files).unwrap_or_else(|why| {
            unready = Some(why);
            Shop::default()
        });
        for p in shops.values().flatten().chain(whos.values().flatten().map(|w| &w.pack).filter(|p| p.name != ZOMBIES)) {
            if let Some(t) = (1..=shop.tiers).find(|t| !p.houses.iter().any(|h| h.1 == *t)) {
                unready = Some(format!("nobody is of tier {t}"));
            }
        }
        let mut grow = grow;
        grow.fed = grow.eaters.iter().filter_map(|k| by_name.get(k).and_then(|i| i.as_ref().ok().copied())).collect();
        grow.kin = grow.growers.iter().filter_map(|k| by_name.get(k).and_then(|i| i.as_ref().ok().copied())).collect();
        Ok(Data { grow, shop, tiers, stolen, pool, unready, rules, kinds, by_name, houses, whos, size, ground, line, core, gather })
    }

    pub fn kind(&self, name: &str) -> Result<usize, String> {
        match self.by_name.get(name) {
            None => Err(format!("no unit is called {name}")),
            Some(Err(why)) => Err(format!("{name} is not ported yet: {why}")),
            Some(Ok(i)) => Ok(*i),
        }
    }

    pub fn gun(&self, gun: Gun) -> usize {
        *self.by_name[GUNS.iter().find(|g| g.1 == gun).unwrap().0].as_ref().unwrap()
    }

    /// R.who: a commander as he plays a pack, or the one of his entry.
    pub fn who(&self, name: &str, pack: &str) -> Result<&Who, String> {
        let name = &paired(name, pack);
        match self.whos.get(name) {
            None => Err(format!("no commander is called {name}")),
            Some(Err(why)) => Err(format!("commander {name} is not ported yet: {why}")),
            Some(Ok(w)) => Ok(w),
        }
    }

    /// Whether the shop can be played: everybody who may be on offer has to be known.
    pub fn shop_ready(&self) -> Result<(), String> {
        self.unready.as_ref().map_or(Ok(()), |why| Err(format!("not ported yet, {why}")))
    }

    pub fn house_index(&self, name: &str) -> Result<usize, String> {
        self.pool.iter().position(|h| h.name == name).ok_or_else(|| format!("no house of {name}"))
    }

    /// R.spoils: whom a thief can take out of these houses, each once, and a scout only where there is nobody else.
    pub fn spoils(&self, houses: &[usize]) -> Vec<usize> {
        let mut all: Vec<usize> = vec![];
        for s in houses.iter().filter_map(|&h| self.stolen[h]) {
            if !all.contains(&s) {
                all.push(s);
            }
        }
        let some: Vec<usize> = all.iter().copied().filter(|&h| !self.pool[h].scout).collect();
        if some.is_empty() { all } else { some }
    }

    /// The house that sends a kind, if any does.
    pub fn house(&self, name: &str) -> Option<&House> {
        self.houses.get(name)?.as_ref().ok()
    }

    /// Why the house of a kind is not known, for young who are as strong as those it sends.
    pub fn house_unknown(&self, name: &str) -> Option<&String> {
        self.houses.get(name)?.as_ref().err()
    }

    /// The houses whose units are ported.
    pub fn ported(&self) -> Vec<&str> {
        let mut out: Vec<&str> = self.houses.keys().filter(|k| self.kind(k).is_ok() && self.house(k).is_some()).map(String::as_str).collect();
        out.sort();
        out
    }
}

pub struct Post {
    pub plot: usize,
    pub kind: String, // whose house it is
    pub makes: usize,
    pub level: i64,
    pub parts: i64, // 1, and one more for each copy put on it since it reached its level
    pub n: Option<i64>, // how many stand there, where an army of zombies says so
    pub grown: Gain,
    pub at: Option<(f64, f64)>, // where a group with a banner was put (sim/banners.gd), which then stands in ranks,
    pub spots: Vec<(f64, f64)>, // where each of its units is, if that is known,
    pub lines: Option<i64>, // in how many lines it is, and
    pub bulk: f64, // how much stronger than its kind
}

pub struct Town {
    pub who: Who,
    pub tier: i64, // that its shop has reached
    pub round: f64,
    pub houses: Vec<Post>, // by plot
}

impl Town {
    /// A town as sim/rounds.gd hands it out. What `Rounds.fair` there turns down is turned down here.
    pub fn read(data: &Data, v: &Value) -> Result<Town, String> {
        let t = v.as_object().ok_or("no town")?;
        if t.get("v").and_then(Value::as_f64).map(f64::trunc) != Some(R::VERSION) {
            return Err("a town of other rules".into());
        }
        if let Some(k) = ["id", "run", "round", "wins", "houses", "hero"].iter().find(|k| !t.contains_key(**k)) {
            return Err(format!("a town without {k}"));
        }
        let (name, pack) = named(v).ok_or("a town of nobody")?;
        let who = data.who(name, pack)?.clone();
        let mut houses: Vec<Post> = vec![];
        for h in v["houses"].as_array().ok_or("the houses of a town are no list")? {
            let word = |k: &str| h[k].as_str().ok_or_else(|| format!("a house without {k}"));
            let num = |k: &str| h[k].as_f64().map(f64::trunc).ok_or_else(|| format!("a house without {k}"));
            let (kind, plot, level) = (word("kind")?, num("plot")?, num("level")?);
            match data.houses.get(kind) {
                None => return Err(format!("no house of {kind}")),
                Some(Err(why)) => return Err(format!("the house of {kind} is not ported yet: {why}")),
                Some(Ok(_)) => {}
            }
            if name != ZOMBIES && data.house(kind).is_some_and(|h| h.foe) {
                return Err(format!("{kind} is an enemy"));
            }
            if name != ZOMBIES && who.steals == 0 && !who.pack.houses.iter().any(|h| data.pool[h.0].name == kind) {
                return Err(format!("{kind} is not in his shop"));
            }
            let gained = |k: &str| h.get(k).map_or(Some(0.0), Value::as_f64).ok_or("what a house has gained is no number").map(|n| n.trunc() as i64);
            let grown = Gain { hp: gained("grown")?, dmg: gained("honed")? };
            if grown.hp.min(grown.dmg) < 0 || grown.hp.max(grown.dmg) > data.grow.most(kind, data.rules.FULL) {
                return Err(format!("a house of {kind} that has gained {grown:?}"));
            }
            let makes = word("makes")?;
            if makes != data.grow.makes(kind, grown.hp) {
                return Err(format!("a house of {kind} that sends others"));
            }
            if !(0.0..who.plots as f64).contains(&plot) || houses.iter().any(|o| o.plot == plot as usize) {
                return Err(format!("plot {plot} is taken, or is none"));
            }
            if !(1.0..=data.rules.LEVELS).contains(&level) {
                return Err(format!("a house of level {level}"));
            }
            let parts = h.get("parts").map_or(Some(1.0), Value::as_f64).ok_or("the parts of a house are no number")?.trunc();
            let at = match h.get("at") {
                None => None,
                Some(at) => Some((at[0].as_f64().ok_or("a house that stands nowhere")?, at[1].as_f64().ok_or("a house that stands nowhere")?)),
            };
            let mut spots = vec![];
            for s in h.get("spots").and_then(Value::as_array).into_iter().flatten() {
                spots.push((s[0].as_f64().ok_or("a unit that stands nowhere")?, s[1].as_f64().ok_or("a unit that stands nowhere")?));
            }
            if parts < 1.0 || at.is_none() && parts > who.most_parts(level as i64, data.rules.LEVELS as i64) as f64 {
                return Err(format!("a house of level {level} with {parts} parts"));
            }
            let n = match h.get("n") {
                None => None,
                Some(n) => Some(n.as_f64().filter(|&n| n >= 1.0 && name == ZOMBIES).ok_or("a house that says how many it sends")? as i64),
            };
            houses.push(Post { n, plot: plot as usize, makes: data.kind(makes)?, kind: kind.into(), level: level as i64, parts: parts as i64, grown, at, spots, lines: h.get("lines").and_then(Value::as_f64).map(|n| n as i64), bulk: h.get("bulk").and_then(Value::as_f64).unwrap_or(1.0) });
        }
        houses.sort_by_key(|h| h.plot);
        let tier = t.get("tier").map_or(Some(data.shop.tiers as f64), Value::as_f64).ok_or("the tier of a town is no number")?.trunc() as i64;
        let round = v["round"].as_f64().ok_or("a town with no number for its round")?;
        Ok(Town { who, tier, round, houses })
    }

    pub fn at(&self, plot: usize) -> Option<&Post> {
        self.houses.iter().find(|h| h.plot == plot)
    }
}
