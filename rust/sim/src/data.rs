//! The game's own JSON, read as sim/squad_defs.gd and sim/rounds_defs.gd read it. A unit or commander with anything the rules
//! here do not know is kept with the reason, and a fight with him is refused: never played without it.
use crate::rules as R;
use serde_json::{Map, Value};
use std::collections::HashMap;

pub type Dict = Map<String, Value>;

#[derive(Clone, Copy, PartialEq, Debug)]
pub enum Role {
    Melee,
    Ranged,
}

/// What a unit fights with. Only the numbers the rules here use.
#[derive(Clone, Debug)]
pub struct Kind {
    pub name: String,
    pub light: bool,
    pub role: Role,
    pub air: bool,
    pub ground_only: bool,
    pub hp: f64,
    pub dmg: f64,
    pub rate: f64,
    pub range: f64,
    pub speed: f64,
    pub r: f64,
    pub bark: f64,
    pub armor: f64,
    pub regen: Option<f64>,
    pub mobile: bool,
    pub lock: Option<(f64, f64)>,
    pub chill: Option<(f64, f64)>,
    pub bonus: (f64, f64), // against light and heavy
    pub line: Option<f64>,
    pub multi: usize,
    pub bounce: i64,
}

impl Kind {
    pub fn can_hit(&self, air: bool) -> bool {
        !air || !self.ground_only && (self.role != Role::Melee || self.air)
    }
    /// D.edge
    pub fn edge(&self, light: bool) -> f64 {
        let more = if light { self.bonus.0 } else { self.bonus.1 };
        if more > 0.0 && self.dmg > 0.0 {
            1.0 + more / self.dmg
        } else {
            1.0
        }
    }
}

pub struct House {
    pub units: i64,
    pub might: f64,
    pub pack: String,
}

#[derive(Clone, Debug)]
pub struct Who {
    pub plots: usize,
    pub line: Option<f64>,
    pub digs: bool,
    pub brood: Option<(f64, f64)>, // units, hp
}

pub struct Data {
    pub kinds: Vec<Kind>,
    by_name: HashMap<String, Result<usize, String>>,
    pub houses: HashMap<String, House>,
    whos: HashMap<String, Result<Who, String>>,
    pub size: (i32, i32),
    pub ground: Vec<bool>,
    pub line: i64,
}

/// Of no matter to a fight.
const LOOKS: &[&str] = &["name", "desc", "emoji", "color", "faces", "pack", "shop", "tier", "cost", "paths", "from", "brood", "trick", "pitch", "house", "blurb"];
const WHO_LOOKS: &[&str] = &["name", "bends", "face", "color", "trait", "rule", "says", "blurb"];
/// Rules of the shop, over before a fight begins.
const WHO_SHOP: &[&str] = &["steals", "repeats", "free_rolls", "merge", "rewards", "hoard"];

const PACKS: &str = "data/squad/packs/";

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

fn kind_of(name: &str, s: &Dict) -> Result<Kind, String> {
    let mut d = Reader::new(s, "");
    let role = match d.get("role").and_then(Value::as_str) {
        Some("melee") => Role::Melee,
        Some("ranged") => Role::Ranged,
        x => return Err(format!("role {}", x.unwrap_or("none"))),
    };
    let ground_only = match d.get("hits").map(Value::as_str) {
        None => false,
        Some(Some("ground")) => true,
        _ => return Err("hits".into()),
    };
    let light = match d.get("weight").map_or(Some("light"), Value::as_str) {
        Some("light") => true,
        Some("heavy") => false,
        _ => return Err("weight".into()),
    };
    let mut bonus = (0.0, 0.0);
    if let Some(mut b) = d.part("bonus", "bonus.")? {
        bonus = (b.num("light", 0.0)?, b.num("heavy", 0.0)?);
        b.done(&[])?;
    }
    let mut k = Kind {
        name: name.into(),
        light,
        role,
        ground_only,
        bonus,
        air: d.flag("air")?,
        hp: d.must("hp")?,
        dmg: d.must("dmg")?,
        rate: d.must("rate")?,
        range: d.must("range")?,
        speed: d.must("speed")?,
        r: d.must("r")?,
        bark: d.num("bark", 0.0)?,
        line: d.maybe("line")?,
        multi: d.num("multi", 1.0)? as usize,
        bounce: d.num("bounce", 0.0)? as i64,
        armor: 0.0,
        regen: None,
        mobile: false,
        lock: None,
        chill: None,
    };
    if let Some(mut p) = d.part("passive", "passive.")? {
        k.armor = p.num("armor", 0.0)?;
        k.regen = p.maybe("regen")?;
        k.mobile = p.flag("mobile")?;
        if let Some(mut l) = p.part("lock", "lock.")? {
            k.lock = Some((l.must("step")?, l.must("max")?));
            l.done(&[])?;
        }
        if let Some(mut c) = p.part("chill", "chill.")? {
            k.chill = Some((c.must("slow")?, c.must("time")?));
            c.done(&[])?;
        }
        p.done(&[])?;
    }
    d.done(LOOKS)?;
    if k.dmg <= 0.0 || k.rate <= 0.0 || k.speed <= 0.0 {
        return Err("no weapon, or no legs".into());
    }
    Ok(k)
}

fn who_of(c: &Dict) -> Result<Who, String> {
    let mut d = Reader::new(c, "");
    let mut w = Who { plots: d.num("plots", R::COLS * R::ROWS)? as usize, line: d.maybe("line")?, digs: d.flag("digs")?, brood: None };
    if let Some(mut b) = d.part("brood", "brood.")? {
        w.brood = Some((b.must("units")?, b.must("hp")?));
        b.done(&[])?;
    }
    d.done(&[WHO_LOOKS, WHO_SHOP].concat())?;
    Ok(w)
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
        for p in Self::FILES {
            files.insert(p.to_string(), String::new());
        }
        for (p, text) in files.iter_mut() {
            *text = std::fs::read_to_string(at.join(p)).map_err(|e| format!("{p}: {e}"))?;
        }
        Data::read(&files)
    }

    /// What is read besides the packs.
    pub const FILES: &'static [&'static str] = &["data/rounds/houses.json", "data/rounds/commanders.json", "data/missions/arena.json", "data/missions/maps/arena.json"];

    /// From the texts of the files by path.
    pub fn read(files: &HashMap<String, String>) -> Result<Data, String> {
        let json = |p: &str| -> Result<Value, String> { serde_json::from_str(files.get(p).ok_or_else(|| format!("{p} is missing"))?).map_err(|e| format!("{p}: {e}")) };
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
        for (kind, pack, v) in variants {
            let from = v.get("from").and_then(Value::as_str).unwrap_or("");
            let mut s = merge(all.get(from).ok_or_else(|| format!("{kind} is a path of nobody"))?, &v);
            s.insert("pack".into(), pack.into());
            all.insert(kind, s);
        }
        let (mut kinds, mut by_name) = (vec![], HashMap::new());
        let mut names: Vec<&String> = all.keys().collect();
        names.sort();
        for n in names {
            let got = kind_of(n, &all[n]).map(|k| {
                kinds.push(k);
                kinds.len() - 1
            });
            by_name.insert(n.clone(), got);
        }
        let mut houses = HashMap::new();
        for (k, h) in dict(&json("data/rounds/houses.json")?, "houses")? {
            let pack = all.get(k).and_then(|s| s["pack"].as_str()).ok_or_else(|| format!("house of nobody: {k}"))?.to_string();
            let units = h["units"].as_f64().ok_or_else(|| format!("{k} sends nobody"))? as i64;
            houses.insert(k.clone(), House { units, might: h.get("might").and_then(Value::as_f64).unwrap_or(1.0), pack });
        }
        let mut whos = HashMap::new();
        for (k, c) in dict(&json("data/rounds/commanders.json")?, "commanders")? {
            whos.insert(k.clone(), who_of(dict(c, k)?));
        }
        // Whom the balance lab measures the others by: no rule and no hero.
        whos.insert("lab_plain".into(), who_of(&Dict::new()));
        let map = json("data/missions/maps/arena.json")?;
        let size = (map["size"][0].as_f64().unwrap_or(0.0) as i32, map["size"][1].as_f64().unwrap_or(0.0) as i32);
        let ground: Vec<bool> = map["ground"].as_array().map(|rows| rows.iter().flat_map(|r| r.as_str().unwrap_or("").chars().map(|c| c != '#')).collect()).unwrap_or_default();
        if ground.is_empty() || ground.len() != (size.0 * size.1) as usize {
            return Err("the arena's ground is not as big as its size".into());
        }
        let line = json("data/missions/arena.json")?["line"].as_f64().ok_or("the arena has no line")? as i64;
        Ok(Data { kinds, by_name, houses, whos, size, ground, line })
    }

    pub fn kind(&self, name: &str) -> Result<usize, String> {
        match self.by_name.get(name) {
            None => Err(format!("no unit is called {name}")),
            Some(Err(why)) => Err(format!("{name} is not ported yet: {why}")),
            Some(Ok(i)) => Ok(*i),
        }
    }

    pub fn who(&self, name: &str) -> Result<&Who, String> {
        match self.whos.get(name) {
            None => Err(format!("no commander is called {name}")),
            Some(Err(why)) => Err(format!("commander {name} is not ported yet: {why}")),
            Some(Ok(w)) => Ok(w),
        }
    }

    /// The houses whose units are ported.
    pub fn ported(&self) -> Vec<&str> {
        let mut out: Vec<&str> = self.houses.keys().filter(|k| self.kind(k).is_ok()).map(String::as_str).collect();
        out.sort();
        out
    }
}

pub struct Post {
    pub plot: usize,
    pub kind: String, // whose house it is
    pub makes: usize,
    pub level: i64,
}

pub struct Town {
    pub who: Who,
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
        let who = data.who(v["who"].as_str().unwrap_or(""))?.clone();
        let mut houses: Vec<Post> = vec![];
        for h in v["houses"].as_array().ok_or("the houses of a town are no list")? {
            let word = |k: &str| h[k].as_str().ok_or_else(|| format!("a house without {k}"));
            let num = |k: &str| h[k].as_f64().map(f64::trunc).ok_or_else(|| format!("a house without {k}"));
            let (kind, plot, level) = (word("kind")?, num("plot")?, num("level")?);
            if !data.houses.contains_key(kind) {
                return Err(format!("no house of {kind}"));
            }
            if word("makes")? != kind {
                return Err(format!("a house of {kind} that sends others"));
            }
            if !(0.0..who.plots as f64).contains(&plot) || houses.iter().any(|o| o.plot == plot as usize) {
                return Err(format!("plot {plot} is taken, or is none"));
            }
            if !(1.0..=R::LEVELS).contains(&level) {
                return Err(format!("a house of level {level}"));
            }
            houses.push(Post { plot: plot as usize, makes: data.kind(kind)?, kind: kind.into(), level: level as i64 });
        }
        houses.sort_by_key(|h| h.plot);
        Ok(Town { who, houses })
    }

    pub fn at(&self, plot: usize) -> Option<&Post> {
        self.houses.iter().find(|h| h.plot == plot)
    }
}
