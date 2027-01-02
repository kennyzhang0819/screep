//! The fight in Rust as a Godot extension: a RustClash steps it and writes what changed into the dictionaries that the view reads
//! (native/clash.gd). What a body has for the view is a line in one of the tables here, UNIT, SHADE and GUN.
use godot::builtin::inner::InnerVector2;
use godot::prelude::*;
use screep_sim::body::{Body, Does, Flies, Shade, Val};
use screep_sim::data::Town;
use screep_sim::side::{first_id, Side};
use screep_sim::v2::{lend, Trig, V2};
use screep_sim::{rules, Clash, Data};
use std::cell::RefCell;
use std::collections::HashMap;
use std::panic::{catch_unwind, AssertUnwindSafe};
use std::rc::Rc;

mod brush;
mod paint;
mod swarm;

struct Screep;

#[gdextension]
unsafe impl ExtensionLibrary for Screep {}

fn vec(v: V2) -> Vector2 {
    Vector2::new(v.x, v.y)
}

/// A number a body has for the view.
#[derive(Clone, Copy)]
enum Is {
    F(f64),
    I(i64),
    B(bool),
    P(V2),
    /// The scripts have it only once there is something to say: nothing is written before that.
    Not,
    /// The same, for what goes back to what it was: this is written if something else was before.
    Back(bool),
    BackTo(i64),
    Ebb, // and to 0.0
}
use Is::*;

impl Is {
    fn same(self, o: Is) -> bool {
        match (self, o) {
            (F(a), F(b)) => a.to_bits() == b.to_bits(),
            (I(a) | BackTo(a), I(b) | BackTo(b)) => a == b,
            (B(a) | Back(a), B(b) | Back(b)) => a == b,
            (P(a), P(b)) => a.x.to_bits() == b.x.to_bits() && a.y.to_bits() == b.y.to_bits(),
            (Not, Not) | (Ebb, Ebb) => true,
            _ => false,
        }
    }
    fn var(self) -> Variant {
        match self {
            F(v) => v.to_variant(),
            I(v) | BackTo(v) => v.to_variant(),
            B(v) | Back(v) => v.to_variant(),
            P(v) => vec(v).to_variant(),
            Ebb => 0.0.to_variant(),
            Not => Variant::nil(),
        }
    }
}

/// A flag the scripts set only when it is so for the first time.
fn once(v: bool) -> Is {
    if v {
        B(true)
    } else {
        Back(false)
    }
}

/// What is not there at 0.
fn from_1(v: i64) -> Is {
    if v > 0 {
        I(v)
    } else {
        Not
    }
}

/// A tick or an id, which is below 0 as long as there is none.
fn from_0(v: i64) -> Is {
    if v >= 0 {
        I(v)
    } else {
        Not
    }
}

fn some(v: Option<f64>) -> Is {
    v.map_or(Not, F)
}

type Table<T> = &'static [(&'static str, fn(&T) -> Is)];

/// What a unit has, by its name in the scripts. `order` and `drones` are written by themselves.
const UNIT: Table<Body> = &[
    ("pos", |u| P(u.pos)),
    ("was", |u| P(u.was)),
    ("last", |u| P(u.last)),
    ("trod", |u| P(u.trod)),
    ("mark", |u| P(u.mark)),
    ("hp", |u| F(u.hp)),
    ("max_hp", |u| F(u.max_hp)),
    ("bark", |u| F(u.bark)),
    ("max_bark", |u| F(u.max_bark)),
    ("bark_t", |u| F(u.bark_t)),
    ("cd", |u| F(u.cd)),
    ("ab", |u| F(u.ab)),
    ("energy", |u| F(u.energy)),
    ("wind", |u| F(u.wind)),
    ("aim", |u| F(u.aim)),
    ("face", |u| F(u.face)),
    ("push", |u| F(u.push)),
    ("still", |u| F(u.still)),
    ("stuck", |u| F(u.stuck)),
    ("lock", |u| F(u.lock)),
    ("heat", |u| F(u.heat)),
    ("shift", |u| F(u.shift)),
    ("stim", |u| F(u.stim)),
    ("dash", |u| F(u.dash)),
    ("dash_cd", |u| F(u.dash_cd)),
    ("out", |u| F(u.out)),
    ("ward", |u| F(u.ward)),
    ("ward_t", |u| F(u.ward_t)),
    ("ward_cd", |u| F(u.ward_cd)),
    ("lay_cd", |u| F(u.lay_cd)),
    ("veil", |u| F(u.veil)),
    ("aura_dmg", |u| F(u.aura_dmg)),
    ("aura_rate", |u| F(u.aura_rate)),
    ("rise_hp", |u| if u.rise_hp > 0.0 { F(u.rise_hp) } else { Not }),
    ("aura_armor", |u| F(u.aura_armor)),
    ("aura_cut", |u| F(u.aura_cut)),
    ("aura_charge", |u| F(u.aura_charge)),
    ("aura_speed", |u| F(u.aura_speed)),
    ("aura_heal", |u| F(u.aura_heal)),
    ("walking", |u| B(u.walking)),
    ("firing", |u| B(u.firing)),
    ("air", |u| B(u.air)),
    ("moded", |u| B(u.moded)),
    ("mode_to", |u| B(u.mode_to)),
    ("returning", |u| B(u.returning)),
    ("target", |u| I(u.target)),
    ("locked", |u| I(u.locked)),
    ("beam", |u| I(u.beam)),
    ("heal_by", |u| I(u.heal_by)),
    ("heal_tick", |u| I(u.heal_tick)),
    ("mend_by", |u| I(u.mend_by)),
    ("mend_until", |u| I(u.mend_until)),
    ("expires", |u| some(u.expires)),
    ("aligned", |u| some(u.aligned)),
    ("sore", |u| from_0(u.sore)),
    ("sown", |u| from_0(u.sown)),
    ("holding", |u| if u.holding >= 0 { I(u.holding) } else { BackTo(-1) }),
    ("rides", |u| if u.rides >= 0 { I(u.rides) } else { BackTo(-1) }),
    ("hold_t", |u| if u.holding >= 0 || u.hold_t != 0.0 { F(u.hold_t) } else { Not }),
    ("cloaked", |u| once(u.cloaked)),
    ("relit", |u| once(u.relit)),
    ("raised", |u| once(u.raised)),
    ("gone", |u| once(u.gone)),
    ("busy_to", |u| from_0(u.busy_to)),
    ("copied_to", |u| from_0(u.copied_to)),
    ("seen", |u| some(u.seen)),
    ("sham", |u| some(u.sham)),
    ("warm", |u| if u.warm > 0.0 { F(u.warm) } else { Not }),
    ("scraps", |u| if u.scraps > 0 { I(u.scraps) } else { BackTo(0) }),
    ("sewn", |u| if u.sewn > 0 { I(u.sewn) } else { Not }),
    ("size", |u| if u.sewn > 0 { F(u.size) } else { Not }),
    ("risen", |u| if u.risen > 0 { I(u.risen) } else { Not }),
    ("ate", |u| if u.ate > 0 { I(u.ate) } else { Not }),
    ("holds", |u| u.holds.map_or(Not, |h| I(h as i64))),
    ("lay_t", |u| some(u.lay_t)),
    ("call_t", |u| some(u.call_t)),
    ("fed_tick", |u| from_0(u.fed_tick)),
    ("laid", |u| if u.laid > 0 { I(u.laid) } else { Not }),
    ("eaten", |u| once(u.eaten)),
    ("bulk", |u| if u.bulk != 1.0 { F(u.bulk) } else { Not }),
    ("murk", |u| if u.murk_until >= 0 { F(u.murk) } else { Not }),
    ("murk_until", |u| from_0(u.murk_until)),
    ("grown", |u| from_1(u.grown.hp)),
    ("honed", |u| from_1(u.grown.dmg)),
    ("ember", |u| if u.ember >= -1 { I(u.ember) } else { Not }),
    ("fed", |u| from_0(u.fed)),
    ("linked", |u| if u.risen > 0 { Not } else if u.linked != 0.0 { F(u.linked) } else { Ebb }),
    ("lives", |u| if u.lives > 0 { I(u.lives) } else { Not }),
    ("venom", |u| if u.venom > 0.0 { F(u.venom) } else { Ebb }),
    ("ablaze", |u| if u.ablaze > 0.0 { F(u.ablaze) } else { Ebb }),
    ("curse", |u| if u.curse > 0 { I(u.curse) } else { Not }),
    ("frost", |u| if u.frost > 0.0 { F(u.frost) } else if u.frost_at > -999 { Ebb } else { Not }),
    ("wild", |u| if u.wild > 0.0 { F(u.wild) } else { Ebb }),
    ("raged", |u| if u.raged != 0.0 { F(u.raged) } else { Ebb }),
    ("last_stand", |u| from_0(u.stood)),
    ("knot", |u| if u.knot.to >= 0 { I(u.knot.by) } else { Not }),
    ("knot_to", |u| from_0(u.knot.to)),
    ("knot_part", |u| if u.knot.to >= 0 { F(u.knot.part) } else { Not }),
    ("lit", |u| once(u.lit)),
    ("court", |u| if u.court > 0 { I(u.court) } else { BackTo(0) }),
    ("taunt_cd", |u| F(u.taunt_cd)),
    ("drain", |u| if u.drain != 0.0 { F(u.drain) } else { Not }),
];

/// How a side has a body of the other's, and what it has laid on it.
const SHADE: Table<Shade> = &[
    ("pos", |x| P(x.pos)),
    ("was", |x| P(x.was)),
    ("seen_at", |x| P(x.seen_at)),
    ("hp", |x| F(x.hp)),
    ("max_hp", |x| F(x.max_hp)),
    ("aim", |x| F(x.aim)),
    ("stun", |x| F(x.stun)),
    ("slow", |x| F(x.slow)),
    ("slow_t", |x| F(x.slow_t)),
    ("target", |x| I(x.target)),
    ("biting", |x| B(x.biting)),
    ("dim", |x| B(x.dim)),
    ("lift", |x| some(x.lift)),
    ("pin", |x| some(x.pin)),
    ("stasis", |x| some(x.stasis)),
    ("expose_t", |x| some(x.expose_t)),
    ("expose", |x| if x.expose_t.is_some() { F(x.expose) } else { Not }),
    ("jam", |x| some(x.jam)),
    ("blind", |x| some(x.blind)),
    ("blind_to", |x| if x.blind.is_some() { F(x.blind_to) } else { Not }),
    ("rend_t", |x| some(x.rend_t)),
    ("rend", |x| if x.rend_t.is_some() { F(x.rend) } else { Not }),
    ("spotted", |x| some(x.spotted)),
    ("fetched", |x| some(x.fetched)),
    ("fear", |x| some(x.fear)),
    ("doze", |x| some(x.doze)),
    ("taunt_t", |x| F(x.taunt_t)),
    ("taunt", |x| if x.taunt > 0 { I(x.taunt) } else { Not }),
    ("fused", |x| once(x.fused)),
    ("hush", |x| if x.hush > 0 { I(x.hush) } else { Not }),
];

/// What changes about a gun or a stone. The rest it has from the start (`fn gun`).
const GUN: Table<Body> = &[
    ("hp", |u| F(u.hp)),
    ("max_hp", |u| F(u.max_hp)),
    ("cd", |u| F(u.cd)),
    ("life", |u| F(u.life)),
    ("aim", |u| F(u.aim)),
    ("sore", |u| from_0(u.sore)),
    ("firing", |u| B(u.firing)),
    ("haste", |u| if u.hasty >= 0 { F(u.haste) } else { Not }),
    ("hasty", |u| from_0(u.hasty)),
    ("served", |u| if u.served > 0 { I(u.served) } else { Not }),
];

#[derive(Clone, Copy, PartialEq)]
enum Lazy {
    Not,
    Rules,
    RunsOut,
}

fn lazy<T>(of: Table<T>) -> Vec<Lazy> {
    let how = |name: &str| if FOR_RULES.contains(&name) { Lazy::Rules } else if RUN_OUT.contains(&name) { Lazy::RunsOut } else { Lazy::Not };
    of.iter().map(|f| how(f.0)).collect()
}

/// Names as Godot has them, so that they need not be made again for every number.
fn names<T>(of: Table<T>) -> Vec<Variant> {
    of.iter().map(|f| f.0.to_variant()).collect()
}

/// Fields that change all the time and that only the rules read: they are written when the scripts take over (`settle`).
const FOR_RULES: [&str; 7] = ["was", "last", "trod", "ward_cd", "dash_cd", "out", "seen_at"];
/// Seconds left: that they are over is written once, and how long ago only for the scripts.
const RUN_OUT: [&str; 8] = ["cd", "ab", "stim", "dash", "veil", "ward_t", "taunt_t", "slow_t"];

/// A dictionary of the game's, and what was last written into it.
struct Linked {
    out: VarDictionary,
    last: Vec<Is>,
    due: Vec<(usize, Is)>, // what of the last tick has not been written, by its place in the table
    table: usize,
}

impl Linked {
    fn new(out: VarDictionary) -> Linked {
        Linked { out, last: vec![], due: vec![], table: 0 }
    }

    fn write<T>(&mut self, of: Table<T>, table: usize, lazy: &[Vec<Lazy>; 3], names: &[Vec<Variant>; 3], x: &T) {
        self.due.clear();
        self.table = table;
        let (lazy, names) = (&lazy[table], &names[table]);
        let fresh = self.last.is_empty();
        if fresh {
            self.last = vec![Not; of.len()];
        }
        for (i, f) in of.iter().enumerate() {
            let now = f.1(x);
            let was = self.last[i];
            if now.same(was) || matches!(now, Not) || matches!((now, was), (Back(_) | BackTo(_) | Ebb, Not)) {
                continue;
            }
            if !fresh && (lazy[i] == Lazy::Rules || lazy[i] == Lazy::RunsOut && matches!((now, was), (F(a), F(b)) if a <= 0.0 && b <= 0.0)) {
                self.due.push((i, now));
                continue;
            }
            self.out.set(&names[i], &now.var());
            self.last[i] = now;
        }
    }

    /// Writes what is due.
    fn settle(&mut self, names: &[Vec<Variant>; 3]) {
        for (i, now) in self.due.drain(..) {
            self.out.set(&names[self.table][i], &now.var());
            self.last[i] = now;
        }
    }
}

/// What a side of the fight has in the game.
#[derive(Default)]
struct Mirror {
    bodies: Vec<Option<Linked>>, // by their places in Side::all
    orders: Vec<Option<VarDictionary>>,
    shades: Vec<Option<Linked>>, // by their places in Side::shades
    leaving: Vec<usize>,         // of them, who is gone: near() finds them for one tick more, as in the scripts
    shown: Vec<usize>,           // units, guns and whoever is led astray, as they were there last
    led: usize,                  // how many of the last
    fresh: bool,                 // somebody has come since
    seen: Vec<usize>,            // whom of the others it saw last
}

fn slot<T>(list: &mut Vec<Option<T>>, i: usize) -> &mut Option<T> {
    if list.len() <= i {
        list.resize_with(i + 1, || None);
    }
    &mut list[i]
}

thread_local! {
    /// The rules and the units, read once.
    static RULES: RefCell<Option<Rc<Data>>> = const { RefCell::new(None) };
}

fn texts_of(texts: &VarDictionary) -> HashMap<String, String> {
    texts.iter_shared().map(|(k, v)| (k.to_string(), v.to_string())).collect()
}

/// What went wrong in the library must not take the game with it.
fn safely<T>(does: impl FnOnce() -> Result<T, String>) -> Result<T, String> {
    catch_unwind(AssertUnwindSafe(does)).unwrap_or_else(|_| Err("it broke".into()))
}

#[derive(GodotClass)]
#[class(init, base=RefCounted)]
struct RustClash {
    data: Option<Rc<Data>>,
    clash: Option<Clash>,
    mirrors: [Mirror; 2],
    #[init(val = [names(UNIT), names(SHADE), names(GUN)])]
    names: [Vec<Variant>; 3],
    #[init(val = [lazy(UNIT), lazy(SHADE), lazy(GUN)])]
    lazy: [Vec<Lazy>; 3],
    broken: bool,
}

#[godot_api]
impl RustClash {
    /// The paths of the files it reads besides the packs.
    #[func]
    fn files() -> PackedStringArray {
        Data::files().iter().map(GString::from).collect()
    }

    /// One word for the scripts of a fight in `texts`, path -> text, which has all of sim/: to be the one it was built for (native/native.gd).
    #[func]
    fn word(texts: VarDictionary) -> GString {
        GString::from(&safely(|| rules::word_of(&texts_of(&texts))).unwrap_or_default())
    }

    /// Reads the rules and the units from `texts`, path -> text. Gives why it cannot, or nothing.
    #[func]
    fn learn(texts: VarDictionary) -> GString {
        lend(Trig {
            angle: |v| InnerVector2::from_outer(&vec(v)).angle() as f32,
            from_angle: |a| {
                let v = InnerVector2::from_angle(a as f64);
                V2 { x: v.x, y: v.y }
            },
            asin: godot::global::asin,
        });
        let got = safely(|| Data::read(&texts_of(&texts)));
        let why = got.as_ref().err().cloned().unwrap_or_default();
        RULES.with(|r| *r.borrow_mut() = got.ok().map(Rc::new));
        GString::from(&why)
    }

    /// Every number of the rules it has read: [script, constant, value].
    #[func]
    fn numbers() -> VarArray {
        RULES.with(|r| r.borrow().as_ref().map_or(VarArray::new(), |d| d.rules.numbers().into_iter().map(|(file, name, v)| varray![file, name, v].to_variant()).collect()))
    }

    /// A town is JSON. Gives why it cannot be fought here, or nothing.
    #[func]
    fn open(&mut self, left: GString, right: GString, game_seed: i64) -> GString {
        let begin = || -> Result<(Rc<Data>, Clash), String> {
            let data = RULES.with(|r| r.borrow().clone()).ok_or("no rules")?;
            let town = |t: &GString| Town::read(&data, &screep_sim::godot::json(&t.to_string())?);
            let mut clash = Clash::open(&data, &town(&left)?, &town(&right)?, game_seed as u64);
            clash.sides.iter_mut().for_each(|s| s.record = true);
            Ok((data, clash))
        };
        match safely(begin) {
            Ok((data, clash)) => {
                (self.data, self.clash) = (Some(data), Some(clash));
                GString::new()
            }
            Err(why) => GString::from(&why),
        }
    }

    /// One tick. Gives why the fight cannot go on here, or nothing.
    #[func]
    fn step(&mut self) -> GString {
        let (Some(c), Some(d)) = (&mut self.clash, &self.data) else { return "not open".into() };
        for s in &mut c.sides {
            s.events.clear();
        }
        let broken = self.broken;
        let went = safely(|| {
            assert!(!broken, "as asked");
            c.step(d);
            c.astray().map_or(Ok(()), |why| Err(why.into()))
        });
        GString::from(&went.err().unwrap_or_default())
    }

    /// Shows a painter who is there now (paint.rs). `stepped`: a tick has gone by since it was shown them last.
    #[func]
    fn show(&self, mut paint: Gd<paint::RustPaint>, stepped: bool) {
        let (Some(c), Some(d)) = (&self.clash, &self.data) else { return };
        let mut paint = paint.bind_mut();
        for (seat, s) in c.sides.iter().enumerate() {
            let other = &c.sides[1 - seat];
            let list = s
                .units
                .iter()
                .map(|&i| {
                    let u = &s.all[i];
                    let k = &d.kinds[u.kind];
                    let x = other.shades.get(i).filter(|x| x.exists);
                    let on = |v: Option<f64>| v.unwrap_or(0.0) > 0.0;
                    let kind = paint.number_of(&k.name);
                    paint::Seen {
                        id: u.id,
                        kind: kind.unwrap_or(0),
                        pos: u.pos,
                        hp: u.hp,
                        max_hp: u.max_hp,
                        bark: u.bark,
                        max_bark: u.max_bark,
                        rank: u.rank,
                        face: u.face,
                        wind: u.wind,
                        shift: u.shift,
                        moded: u.moded,
                        mode_to: u.mode_to,
                        walking: u.walking,
                        firing: u.firing,
                        aims: u.target >= 0,
                        cd: u.cd,
                        rate: if s.stats(d, i).rate <= 1.0 { s.rate_of(i, s.stats(d, i)) } else { 0.0 }, // only slow guns and heavy weapons that are lifted show how far they are
                        lay_cd: u.lay_cd,
                        dash: u.dash,
                        veil: u.veil,
                        ward_t: u.ward_t,
                        stim: u.stim,
                        air: u.air,
                        holding: u.holding >= 0,
                        risen: u.risen,
                        holds: u.holds,
                        laid: u.laid,
                        gained: u.grown.hp.max(0) + u.grown.dmg.max(0),
                        size: if u.sewn > 0 { u.size } else { 1.0 },
                        fades: x.map_or_else(|| s.hidden(d, i), |x| x.dim),
                        sham: u.sham.is_some(),
                        keen: u.expires.is_none() && s.who.pack.keen.contains(&u.kind),
                        dozes: x.is_some_and(|x| x.dozes()),
                        venom: u.venom,
                        grip: x.is_some_and(|x| x.stun > 0.0 || on(x.jam) || on(x.rend_t) || on(x.spotted) || on(x.doze) || on(x.stasis) || on(x.pin) || x.hush >= other.tick),
                        odd: kind.is_none() || s.who.dig_in.is_some(),
                        noted: u.firing || u.veil > 0.0 || u.holding >= 0 || u.ember >= 0 || u.court > 0 || u.wild > 0.0 || u.ablaze > 0.0 || u.frost > 0.0 || u.curse > 0 || u.sewn > 0 || u.fed_tick >= 0 || u.aligned.is_some() || u.seen.is_some() || u.sham.is_some() || u.drones.is_some() || !u.links.is_empty() || !u.cargo.is_empty(), // Kits.special
                        ..paint::Seen::default()
                    }
                })
                .collect();
            paint.set(seat, list, stepped);
        }
    }

    /// For the tests: the next tick breaks.
    #[func]
    fn spoil(&mut self) {
        self.broken = true;
    }

    #[func]
    fn decided(&self) -> bool {
        self.clash.as_ref().is_some_and(|c| c.decided)
    }

    #[func]
    fn result(&self) -> i64 {
        self.clash.as_ref().map_or(0, |c| c.result as i64)
    }

    #[func]
    fn print_of(&self) -> i64 {
        self.clash.as_ref().map_or(0, |c| c.print_of())
    }

    #[func]
    fn stopped(&self) -> i64 {
        self.clash.as_ref().map_or(0, |c| c.stopped)
    }

    /// What a side is besides its bodies: [marching, routed, the state of its random numbers, whom it saw fall, the last id it gave, how many
    /// of its army are gone, sleepers woken, steps of Blood Scent, how many it began with, with how much health, and how much of its shield everybody gets back a second, with the last tick of that, and the plot of the house that lasted longest].
    #[func]
    fn standing(&self, seat: i64) -> VarArray {
        self.side(seat).map_or(VarArray::new(), |s| varray![s.marching, s.routed.1, s.rng.state as i64, s.kills, first_id(s.seat) + s.all.len() as i64 - 1, s.lost, s.woken, s.scent, s.began, s.whole, s.grove.0, s.grove.1, s.lasted])
    }

    /// Units that have come since they were last asked for, as [id, kind, rank], those who ride in others last: each wants a dictionary (`link`).
    #[func]
    fn newcomers(&self, seat: i64) -> VarArray {
        let (Some(s), Some(d)) = (self.side(seat), &self.data) else { return VarArray::new() };
        let here = &self.mirrors[s.seat].bodies;
        let all = s.units.iter().chain(s.units.iter().flat_map(|&i| &s.all[i].cargo));
        all.filter(|&&i| here.get(i).is_none_or(|l| l.is_none())).map(|&i| varray![s.all[i].id, d.kinds[s.all[i].kind].name.as_str(), s.all[i].rank].to_variant()).collect()
    }

    /// The dictionary of a unit, which is kept up to date from now on.
    #[func]
    fn link(&mut self, seat: i64, unit: VarDictionary) {
        let i = (unit.at("id").to::<i64>() - first_id(seat as usize)) as usize;
        let m = &mut self.mirrors[seat as usize];
        *slot(&mut m.orders, i) = Some(unit.at("order").to());
        *slot(&mut m.bodies, i) = Some(Linked::new(unit));
        m.shown.push(i);
        m.fresh = true;
    }

    /// The same for a body of the other's as this side has it.
    #[func]
    fn link_shade(&mut self, seat: i64, shade: VarDictionary) {
        let j = (shade.at("id").to::<i64>() - first_id(1 - seat as usize)) as usize;
        let m = &mut self.mirrors[seat as usize];
        m.leaving.retain(|&k| k != j);
        *slot(&mut m.shades, j) = Some(Linked::new(shade));
    }

    /// Writes how the bodies of a side are now, those who fell in this tick included. Says whether others are there than before.
    #[func]
    fn write(&mut self, seat: i64) -> bool {
        let (Some(c), Some(d)) = (&self.clash, &self.data) else { return false };
        let s = &c.sides[seat as usize];
        let m = &mut self.mirrors[seat as usize];
        for &i in &s.turrets {
            if slot(&mut m.bodies, i).is_none() {
                m.bodies[i] = Some(Linked::new(gun(s, d, i)));
                m.shown.push(i);
                m.fresh = true;
            }
        }
        // Whoever comes up from below the land was not there before, and is known all the same.
        let mut known = vec![false; s.all.len()];
        m.shown.iter().for_each(|&i| known[i] = true);
        let back: Vec<usize> = s.units.iter().copied().filter(|&i| !known[i] && m.bodies.get(i).is_some_and(|l| l.is_some())).collect();
        m.fresh |= !back.is_empty();
        m.shown.extend(back);
        for &i in &m.shown {
            if d.kinds[s.all[i].kind].crew.is_some() {
                let inside: VarArray = s.all[i].cargo.iter().filter_map(|&p| m.bodies.get(p)?.as_ref().map(|l| l.out.to_variant())).collect();
                if let Some(l) = &mut m.bodies[i] {
                    if l.out.at("cargo").to::<VarArray>().len() != inside.len() {
                        l.out.set("cargo", &inside);
                    }
                }
            }
            let (Some(l), u) = (&mut m.bodies[i], &s.all[i]) else { continue };
            if !u.unit {
                l.write(GUN, 2, &self.lazy, &self.names, u);
                continue;
            }
            if l.last.is_empty() {
                // What it has from the start.
                if u.plot >= 0 {
                    l.out.set("plot", u.plot);
                    l.out.set("behind", u.behind);
                }
                if let Some(more) = u.more {
                    l.out.set("boon", &vdict! {"dmg" => more});
                }
            }
            l.write(UNIT, 0, &self.lazy, &self.names, u);
            if s.who.dig_in.is_some() {
                l.out.set("firm", u.firm);
            }
            if let Some(drones) = &u.drones {
                let list: VarArray = drones.iter().map(|e| vdict! {"pos" => vec(e.pos), "target" => e.target, "cd" => e.cd, "aim" => e.aim, "life" => e.life}.to_variant()).collect();
                l.out.set("drones", &list);
            }
            if let Some(r) = &u.reel {
                l.out.set("reel", &vdict! {"from" => vec(r.from), "at" => vec(r.at), "to" => vec(r.to), "t" => r.t, "out" => r.out, "fly" => r.fly, "dmg" => r.dmg, "room" => 0, "then" => &VarDictionary::new()});
            } else if d.kinds[u.kind].spell(screep_sim::data::Spell::Harpoon).is_some() {
                l.out.remove("reel");
            }
            if !u.waits.is_empty() {
                l.out.set("waits", &u.waits.iter().map(|t| t.to_variant()).collect::<VarArray>());
            }
            if d.kinds[u.kind].link.is_some() && u.sham.is_none() {
                l.out.set("links", &u.links.iter().map(|id| id.to_variant()).collect::<VarArray>());
            }
            if u.more.is_some() || u.quick.is_some() {
                let mut boon = VarDictionary::new();
                for (k, v) in [("hp", Some(u.tough).filter(|&t| t != 0.0)), ("dmg", u.more), ("rate", u.quick)] {
                    if let Some(v) = v {
                        boon.set(k, v);
                    }
                }
                l.out.set("boon", &boon);
            }
            if d.kinds[u.kind].dive.is_some() {
                l.out.set("queue", &u.queue.iter().map(|&at| vdict! {"type" => "attack_move", "at" => vec(at), "target" => -1, "n" => 1}.to_variant()).collect::<VarArray>());
            }
            if let Some(order) = &mut m.orders[i] {
                order.set("type", u.order.name());
                order.set("at", vec(u.order_at));
                order.set("target", u.order_target);
                if u.reeled {
                    order.set("reel", true);
                } else if d.kinds[u.kind].spell(screep_sim::data::Spell::Harpoon).is_some() {
                    order.remove("reel");
                }
            }
        }
        let inside = s.units.iter().chain(&s.taken).flat_map(|&i| &s.all[i].cargo);
        let now: Vec<usize> = s.units.iter().chain(&s.turrets).chain(&s.taken).chain(inside).copied().collect();
        let other = std::mem::take(&mut m.fresh) || now != m.shown || m.led != s.taken.len();
        m.led = s.taken.len();
        m.shown = now;
        other
    }

    /// The dictionaries of the units that are there, in order, or of the guns and stones.
    #[func]
    fn bodies(&self, seat: i64, guns: bool) -> VarArray {
        let Some(s) = self.side(seat) else { return VarArray::new() };
        let here = &self.mirrors[s.seat].bodies;
        if guns { &s.turrets } else { &s.units }.iter().filter_map(|&i| here.get(i)?.as_ref().map(|l| l.out.to_variant())).collect()
    }

    /// The dictionaries of those who fight for the other side for now.
    #[func]
    fn taken(&self, seat: i64) -> VarArray {
        let Some(s) = self.side(seat) else { return VarArray::new() };
        let here = &self.mirrors[s.seat].bodies;
        s.taken.iter().filter_map(|&i| here.get(i)?.as_ref().map(|l| l.out.to_variant())).collect()
    }

    /// The dictionaries of those who sleep below the land.
    #[func]
    fn asleep(&self, seat: i64) -> VarArray {
        let Some(s) = self.side(seat) else { return VarArray::new() };
        let here = &self.mirrors[s.seat].bodies;
        s.asleep.iter().filter_map(|&i| here.get(i)?.as_ref().map(|l| l.out.to_variant())).collect()
    }

    /// And of those on their way up.
    #[func]
    fn rising(&self, seat: i64) -> VarArray {
        let Some(s) = self.side(seat) else { return VarArray::new() };
        let here = &self.mirrors[s.seat].bodies;
        s.rising.iter().filter_map(|r| here.get(r.body)?.as_ref().map(|l| vdict! {"unit" => &l.out, "pos" => vec(r.pos), "t" => r.t, "time" => s.r.RISE}.to_variant())).collect()
    }

    /// The ids of those of the other's whom this side has seen for the first time: each wants a dictionary (`link_shade`).
    #[func]
    fn strangers(&self, seat: i64) -> PackedInt64Array {
        let Some(s) = self.side(seat) else { return PackedInt64Array::new() };
        let m = &self.mirrors[s.seat];
        // Who comes back from the other side in the very tick he was gone is new as well.
        // Who came and went within one tick is still among those it has seen in it (`bugs`).
        let new = |j: usize| m.shades.get(j).is_none_or(|l| l.is_none());
        (0..s.shades.len()).filter(|&j| if s.shades[j].exists { new(j) || m.leaving.contains(&j) } else { new(j) && s.bugs.contains(&j) }).map(|j| s.foe_id(j)).collect()
    }

    /// Writes how this side has the other's bodies, and what it has laid on them. Gives the ids of those that are gone.
    #[func]
    fn write_shades(&mut self, seat: i64) -> PackedInt64Array {
        let Some(c) = &self.clash else { return PackedInt64Array::new() };
        let s = &c.sides[seat as usize];
        let mut gone = PackedInt64Array::new();
        let m = &mut self.mirrors[seat as usize];
        for j in std::mem::take(&mut m.leaving) {
            m.shades[j] = None;
        }
        for (j, l) in m.shades.iter_mut().enumerate() {
            let Some(link) = l else { continue };
            link.write(SHADE, 1, &self.lazy, &self.names, &s.shades[j]);
            if !s.shades[j].exists {
                gone.push(s.foe_id(j));
                m.leaving.push(j);
            }
        }
        gone
    }

    /// Writes what only the rules read as well, as it was after the last tick, for the scripts to go on from there.
    #[func]
    fn settle(&mut self) {
        for m in &mut self.mirrors {
            for l in m.bodies.iter_mut().chain(&mut m.shades).flatten() {
                l.settle(&self.names);
            }
        }
    }

    /// Whom of the other's this side sees, in order. Nothing if they are the same as when it was last asked.
    #[func]
    fn bugs(&mut self, seat: i64) -> Variant {
        let Some(c) = &self.clash else { return Variant::nil() };
        let s = &c.sides[seat as usize];
        let m = &mut self.mirrors[seat as usize];
        if m.seen == s.bugs {
            return Variant::nil();
        }
        m.seen = s.bugs.clone();
        s.bugs.iter().filter_map(|&j| m.shades.get(j)?.as_ref().map(|l| l.out.to_variant())).collect::<VarArray>().to_variant()
    }

    /// The zones of a side, each with a `serial` of its own.
    #[func]
    fn zones(&self, seat: i64) -> VarArray {
        let Some(s) = self.side(seat) else { return VarArray::new() };
        s.zones
            .iter()
            .map(|z| {
                let mut out = vdict! {"serial" => z.serial, "kind" => z.name.as_str(), "pos" => vec(z.pos), "radius" => z.radius, "t" => z.t};
                let mut put = |k: &str, v: Variant| {
                    out.set(k, &v);
                };
                if z.owner >= 0 {
                    put("owner", z.owner.to_variant());
                }
                match z.does {
                    Does::Burn | Does::Blast => {
                        put("dps", z.dps.to_variant());
                        put("dmg", z.dmg.to_variant());
                        put("stun", z.stun.to_variant());
                        put("low", z.low.to_variant());
                        put("fuse", z.time.to_variant());
                    }
                    Does::Storm | Does::Fungus => {
                        put("dps", z.dps.to_variant());
                        put("slow", z.slow.to_variant());
                    }
                    Does::Ball => {
                        put("to", vec(z.to).to_variant());
                        put("speed", z.speed.to_variant());
                        put("dmg", z.dmg.to_variant());
                        put("stun", 0.0.to_variant());
                        put("low", z.low.to_variant());
                    }
                    Does::Trap => {
                        put("time", z.time.to_variant());
                        put("arm", z.arm.to_variant());
                        put("armed", z.armed.to_variant());
                    }
                    Does::Warp => put("slow", z.slow.to_variant()),
                    Does::Yamato => {
                        put("target", z.target.to_variant());
                        put("from", vec(z.from).to_variant());
                        put("dmg", z.dmg.to_variant());
                        put("charge", z.time.to_variant());
                        put("energy", z.energy.to_variant());
                    }
                    Does::Leash => {
                        put("target", z.target.to_variant());
                        put("from", vec(z.from).to_variant());
                        put("time", z.time.to_variant());
                        if z.free {
                            put("free", true.to_variant());
                        }
                        put("whose", (first_id(1 - s.seat) + z.body as i64).to_variant());
                    }
                    Does::Deadeye => {
                        put("target", z.target.to_variant());
                        put("from", vec(z.from).to_variant());
                        put("time", z.time.to_variant());
                        put("dmg", z.dmg.to_variant());
                        put("energy", z.energy.to_variant());
                        put("least", z.least.to_variant());
                    }
                    Does::Blackout => {
                        put("from", vec(z.from).to_variant());
                        put("time", z.time.to_variant());
                        put("dmg", z.dmg.to_variant());
                        put("energy", z.energy.to_variant());
                    }
                    Does::Corrode => {
                        put("from", vec(z.from).to_variant());
                        put("time", z.time.to_variant());
                        put("armor", z.armor.to_variant());
                        put("lasts", z.lasts.to_variant());
                    }
                    Does::Haze => {
                        put("time", z.time.to_variant());
                        put("far", z.far.to_variant());
                    }
                    Does::Oil => {
                        put("from", vec(z.from).to_variant());
                        put("fly", z.fly.to_variant());
                        put("span", z.span.to_variant());
                        put("slow", z.slow.to_variant());
                        put("dps", z.dps.to_variant());
                        put("burn", z.burn.to_variant());
                        put("spark", f64::INFINITY.to_variant());
                        put("wade", z.wade.to_variant());
                        put("lit", z.lit.to_variant());
                    }
                    Does::Mine => {
                        put("arm", z.arm.to_variant());
                        put("dmg", z.dmg.to_variant());
                    }
                    Does::Fuse => {
                        put("bug", z.target.to_variant());
                        put("from", vec(z.from).to_variant());
                        put("fly", z.fly.to_variant());
                        put("span", z.span.to_variant());
                        put("time", z.time.to_variant());
                        put("dmg", z.dmg.to_variant());
                        put("more", z.dps.to_variant());
                        put("most", z.lasts.to_variant());
                        put("share", z.slow.to_variant());
                        put("small", z.arm.to_variant());
                        put("grow", z.far.to_variant());
                        put("last", z.least.to_variant());
                    }
                    Does::Shell => put("egg", z.owner.to_variant()),
                    Does::Clutch => {}
                    Does::Pod => {
                        put("time", z.time.to_variant());
                        put("dmg", z.dmg.to_variant());
                        put("lasts", z.lasts.to_variant());
                        put("holds", z.gun.map_or("", |g| screep_sim::data::GUNS.iter().find(|o| o.1 == g).unwrap().0).to_variant());
                    }
                    Does::Murk => {
                        put("time", z.time.to_variant());
                        put("cut", z.armor.to_variant());
                    }
                    Does::Hush => put("time", z.time.to_variant()),
                    Does::Gourd => {
                        put("to", vec(z.to).to_variant());
                        put("target", z.target.to_variant());
                        put("speed", z.speed.to_variant());
                        put("dmg", z.dmg.to_variant());
                        put("stun", 0.0.to_variant());
                        put("low", z.low.to_variant());
                        put("way", z.way.to_variant());
                        put("gone", z.gone.to_variant());
                    }
                    Does::Cling => {
                        put("target", z.target.to_variant());
                        put("time", z.time.to_variant());
                        put("dps", z.dps.to_variant());
                    }
                    Does::Wrath => {
                        let w = z.wrath.as_ref().unwrap();
                        put("from", vec(z.from).to_variant());
                        put("time", z.time.to_variant());
                        put("dmg", z.dmg.to_variant());
                        put("stun", z.stun.to_variant());
                        put("lands", w.lands.to_variant());
                        put("side", w.side.to_variant());
                        put("aim", w.aim.to_variant());
                        if w.spots.is_empty() {
                            put("to", vec(z.to).to_variant());
                            put("reach", w.reach.to_variant());
                            put("arc", w.arc.to_variant());
                        } else {
                            put("spots", w.spots.iter().map(|&p| vec(p)).collect::<PackedVector2Array>().to_variant());
                            put("when", w.when.iter().copied().collect::<PackedFloat64Array>().to_variant());
                            if w.fuse > 0.0 {
                                put("fuse", w.fuse.to_variant());
                            }
                        }
                    }
                }
                out.to_variant()
            })
            .collect()
    }

    /// Whom of the other's this side sees, by the cell they are in: `_bucket`, for near().
    #[func]
    fn bucket(&self, seat: i64) -> VarArray {
        let (Some(s), Some(d)) = (self.side(seat), &self.data) else { return VarArray::new() };
        let (m, size) = (&self.mirrors[s.seat], d.size);
        let mut out = VarArray::new();
        out.resize((size.0 * size.1) as usize, &Variant::nil());
        for &j in &s.bugs {
            let (Some(Some(l)), at) = (m.shades.get(j), s.shades[j].pos) else { continue };
            if at.x < 0.0 || at.y < 0.0 || at.x >= size.0 as f32 || at.y >= size.1 as f32 {
                continue;
            }
            let k = (at.x as i32 + at.y as i32 * size.0) as usize;
            let mut here: VarArray = out.at(k).try_to().unwrap_or_default();
            here.push(&l.out.to_variant());
            out.set(k, &here.to_variant());
        }
        out
    }

    #[func]
    fn husks(&self, seat: i64) -> VarArray {
        let (Some(s), Some(d)) = (self.side(seat), &self.data) else { return VarArray::new() };
        s.husks
            .iter()
            .map(|h| {
                let mut out = vdict! {"kind" => d.kinds[h.kind].name.as_str(), "pos" => vec(h.pos), "face" => h.face, "rank" => h.rank, "bulk" => h.bulk, "t" => h.t, "time" => h.time};
                if h.wave {
                    out.set("wave", true);
                }
                if let Some(hp) = h.hp {
                    out.set("hp", hp);
                }
                if let Some(t) = h.twin {
                    out.set("twin", d.kinds[t].name.as_str());
                }
                if let Some(life) = h.life {
                    out.set("life", life);
                }
                for (key, gained) in [("grown", h.grown.hp), ("honed", h.grown.dmg)] {
                    if gained > 0 {
                        out.set(key, gained);
                    }
                }
                out.to_variant()
            })
            .collect()
    }

    /// Where the Heartwoods of a side stand, and the id of the first, -1 for none.
    #[func]
    fn feeders(&self, seat: i64) -> VarArray {
        let Some(s) = self.side(seat) else { return VarArray::new() };
        let at: PackedVector2Array = s.feeders.iter().map(|&at| vec(at)).collect();
        varray![&at, s.root.map_or(-1, |i| s.all[i].id)]
    }

    #[func]
    fn shots(&self, seat: i64) -> VarArray {
        let (Some(s), Some(d)) = (self.side(seat), &self.data) else { return VarArray::new() };
        s.shots
            .iter()
            .map(|x| {
                let mut out = vdict! {
                    "kind" => d.kinds[x.kind].name.as_str(), "pos" => vec(x.pos), "from" => vec(x.from), "to" => vec(x.to), "target" => x.target,
                    "dmg" => x.dmg, "t" => x.t, "flight" => x.flight, "splash" => x.splash, "lob" => x.lob,
                };
                if x.by >= 0 {
                    out.set("by", x.by);
                }
                if x.by >= 0 && matches!(x.flies, Flies::Plain) {
                    out.set("bounce", x.bounce);
                }
                if x.hop {
                    out.set("hop", true);
                }
                if x.sham {
                    out.set("sham", true);
                }
                match x.flies {
                    Flies::Toss(push) => out.set("toss", &vdict! {"push" => push}),
                    Flies::Yamato => out.set("yamato", true),
                    Flies::Plain => {}
                }
                out.to_variant()
            })
            .collect()
    }

    /// What happened to a side in the last tick, worded as the scripts do.
    #[func]
    fn events(&self, seat: i64) -> VarArray {
        let (Some(s), Some(d)) = (self.side(seat), &self.data) else { return VarArray::new() };
        s.events
            .iter()
            .map(|e| {
                let mut out = vdict! {"type" => e.what};
                for (k, v) in &e.with {
                    let v = match v {
                        Val::Id(v) => v.to_variant(),
                        Val::Num(v) => v.to_variant(),
                        Val::At(v) => vec(*v).to_variant(),
                        Val::Kind(v) => d.kinds[*v].name.to_variant(),
                        Val::Word(v) => v.to_variant(),
                        Val::Flag(v) => v.to_variant(),
                        Val::Ids(v) => v.iter().map(|&i| i.to_variant()).collect::<VarArray>().to_variant(),
                        Val::Places(v) => v.iter().map(|p| vec(*p).to_variant()).collect::<VarArray>().to_variant(),
                    };
                    out.set(*k, &v);
                }
                out.to_variant()
            })
            .collect()
    }
}

impl RustClash {
    fn side(&self, seat: i64) -> Option<&Side> {
        self.clash.as_ref()?.sides.get(seat as usize)
    }
}

/// A gun or a stone as the scripts set it down.
fn gun(s: &Side, d: &Data, i: usize) -> VarDictionary {
    let t = &s.all[i];
    let mut out = vdict! {
        "id" => t.id, "kind" => d.kinds[t.kind].name.as_str(), "pos" => vec(t.pos), "firing" => false,
    };
    if t.owner >= 0 {
        for (k, v) in [("max_life", t.max_life.to_variant()), ("owner", t.owner.to_variant()), ("power", t.power.to_variant()), ("beam", Vector2::ZERO.to_variant()), ("room", 0.to_variant()), ("plinth", false.to_variant())] {
            out.set(k, &v);
        }
    } else {
        out.set("maker", d.kinds[t.maker].name.as_str());
    }
    out
}
