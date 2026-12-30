//! Draws the units of a fight: their shadows, bodies and bars, with the very canvas commands the scripts give, in the same order
//! (view/squad_view.gd and view/mission_view.gd, function by function). Whoever has something about him that only the scripts
//! know how to draw is a stop: `next` gives his id, the script draws him, and it goes on behind him. See docs/performance.md.
use crate::swarm::{RustSwarm, Spray, CLOUD, SPRAY};
use godot::classes::RenderingServer;
use godot::prelude::*;
use screep_sim::v2::{maxf, minf, V2};
use std::collections::HashMap;
use std::f64::consts::PI;

pub const TILE: f64 = 48.0;
pub const T: f64 = 3.0; // board units to an art pixel
const LIFT: f64 = 10.0; // art pixels a flyer hovers
const STRIKE: f64 = 0.1;
const RECOVER: f64 = 0.26;
const FLINCH: f64 = 0.16;
const SPELL: f64 = 0.56; // Anim.SHOW
const CRY: f64 = 0.6;
const LANDS: f64 = 0.14;
const LIFTS: f64 = 0.4;
const CAST: f64 = 0.16;
const LOADS: i32 = 4;
const HIT_AT: [f64; 3] = [0.045, 0.1, 0.19];
const SLOW_GUN: f64 = 0.5;
const CALL_OPEN: f64 = 0.6;
const CALL: f64 = 1.1;
const GROWS: f64 = 0.25; // Grows.SIZE
const STEPS: f64 = 5.0; // of Blood Scent, and the seconds it flares up at each: view/extras/scent.gd
const HOWL: f64 = 0.7;

pub const DONE: i64 = -1;

pub fn at(v: V2) -> Vector2 {
    Vector2::new(v.x, v.y)
}

pub fn of(v: Vector2) -> V2 {
    V2 { x: v.x, y: v.y }
}

pub fn v2(x: f64, y: f64) -> V2 {
    V2 { x: x as f32, y: y as f32 }
}

/// Pix.snap
pub fn snap(p: V2, step: f64) -> V2 {
    let q = p.div(step) + V2 { x: 0.25, y: 0.25 };
    V2 { x: q.x.floor(), y: q.y.floor() }.mul(step)
}

fn lerpf(a: f64, b: f64, k: f64) -> f64 {
    a + (b - a) * k
}

pub fn times(a: Color, b: Color) -> Color {
    Color { r: a.r * b.r, g: a.g * b.g, b: a.b * b.b, a: a.a * b.a }
}

pub fn blend(a: Color, b: Color, k: f64) -> Color {
    let k = k as f32;
    Color { r: a.r + (b.r - a.r) * k, g: a.g + (b.g - a.g) * k, b: a.b + (b.b - a.b) * k, a: a.a + (b.a - a.a) * k }
}

pub fn rgba(r: f64, g: f64, b: f64, a: f64) -> Color {
    Color { r: r as f32, g: g as f32, b: b as f32, a: a as f32 }
}

/// Rich.left
pub fn left(angle: f64) -> bool {
    angle.cos() < -0.05
}

/// Rich.aim
fn aim(angle: f64) -> usize {
    let folded = angle.sin().atan2(angle.cos().abs()) * (180.0 / PI);
    ((folded + 60.0) / 30.0).round().clamp(0.0, 4.0) as usize
}

const WHITE: Color = Color { r: 1.0, g: 1.0, b: 1.0, a: 1.0 };

/// Where the canvas commands go, and what they are drawn with.
pub struct Brush {
    pub rs: Gd<RenderingServer>,
    pub ci: Rid,
    pub step: f64,
    pub white: Option<(Rid, Rect2)>, // a white spot on the sheet of a fight: a plain rectangle would have the graphics chip change sheets
}

impl Brush {
    pub fn rect(&mut self, r: Rect2, col: Color) {
        match self.white {
            Some((sheet, spot)) => self.cut(r.abs(), sheet, spot, col),
            None => self.rs.canvas_item_add_rect(self.ci, r.abs(), col),
        }
    }

    pub fn cut(&mut self, to: Rect2, sheet: Rid, from: Rect2, tint: Color) {
        self.rs.canvas_item_add_texture_rect_region_ex(self.ci, to, sheet, from).modulate(tint).done();
    }

    /// Pix.line
    pub fn line(&mut self, a: V2, b: V2, col: Color, w: i32) {
        let a = snap(a, self.step);
        let d = (b - a).div(T);
        let (dx, dy, w) = (d.x as f64, d.y as f64, w as f64);
        let flat = dx.abs() >= dy.abs();
        let run = if flat { dx.abs() } else { dy.abs() };
        let rise = if flat { dy.abs() } else { dx.abs() };
        if run > 4000.0 {
            return;
        }
        let dir = v2(if dx < 0.0 { -1.0 } else { 1.0 }, if dy < 0.0 { -1.0 } else { 1.0 }).mul(T);
        let steps = (rise - 0.01).ceil() as i64;
        for j in 0..=steps {
            let (n, many) = (j as f64, steps as f64);
            let from = if j > 0 { (n - 0.5) / many * run } else { -0.5 };
            let to = if j < steps { (n + 0.5) / many * run } else { run + 0.5 };
            let off = if steps > 0 { n * rise / many } else { 0.0 };
            let p = if flat { v2(from, off - w * 0.5) } else { v2(off - w * 0.5, from) };
            let q = if flat { v2(to, off + w * 0.5) } else { v2(off + w * 0.5, to) };
            let (p2, q2) = (V2 { x: p.x * dir.x, y: p.y * dir.y }, V2 { x: (q.x - p.x) * dir.x, y: (q.y - p.y) * dir.y });
            self.rect(Rect2::new(at(a + p2), at(q2)), col);
        }
    }

    /// Pix.dot
    pub fn dot(&mut self, p: V2, n: i64, col: Color) {
        let n = n.max(1) as f64;
        let side = V2 { x: 1.0, y: 1.0 }.mul(n).mul(T);
        self.rect(Rect2::new(at(snap(p - side.div(2.0), self.step)), at(side)), col);
    }
}

/// Ellipses of whole art pixels, as Pix has them: on its sheet, or as rectangles for as long as they are not there.
#[derive(Default)]
struct Shapes {
    sheet: Option<Rid>,
    spots: HashMap<(i32, i32, bool), Option<Rect2>>,
    rects: HashMap<(i32, i32, bool), Vec<Rect2>>,
    wants: Vec<(i32, i32, bool)>,
}

impl Shapes {
    /// Pix._oval, without `exact`.
    fn oval(&mut self, b: &mut Brush, c: V2, rx: f64, ry: f64, col: Color, hollow: bool) {
        let size = v2(maxf(rx, T * 0.5), maxf(ry, T * 0.5)).mul(2.0);
        let half = size.div(2.0 * T);
        let n = ((half.x.round().max(1.0) as i32) * 2, (half.y.round().max(1.0) as i32) * 2);
        let whole = v2(n.0 as f64, n.1 as f64);
        let from = snap(c - whole.mul(T).div(2.0), b.step);
        let key = (n.0, n.1, hollow);
        match (self.spots.get(&key), self.sheet) {
            (Some(Some(spot)), Some(sheet)) => {
                let side = V2 { x: whole.x * T as f32, y: whole.y * T as f32 };
                b.cut(Rect2::new(at(from), at(side)), sheet, *spot, col);
                return;
            }
            (None, _) => {
                self.spots.insert(key, None);
                self.wants.push(key);
            }
            _ => {}
        }
        for r in self.rects.entry(key).or_insert_with(|| if hollow { edge(&oval_rows(n)) } else { fill(&oval_rows(n)) }) {
            let to = Rect2::new(at(from + of(r.position).mul(T)), at(of(r.size).mul(T)));
            b.rect(to, col);
        }
    }

    /// _draw_shadow
    fn shadow(&mut self, b: &mut Brush, u: &Seen, dims: V2) {
        let (d, up) = (dims.x as f64, u.high);
        let feet = u.stand + v2(0.0, dims.y as f64 * 0.5 - 2.0 * T);
        self.oval(b, feet, lerpf(maxf(4.0 * T, d * 0.36), maxf(3.0 * T, d * 0.28), up), lerpf(2.0, 1.5, up) * T, rgba(0.0, 0.0, 0.0, lerpf(0.3, 0.38, up)), false);
    }

    /// Pix.ring
    fn ring(&mut self, b: &mut Brush, c: V2, r: f64, col: Color, w: i64, squash: f64) {
        for i in 0..w.max(1) {
            let rr = r - i as f64 * T;
            if rr < T * 0.5 {
                break;
            }
            self.oval(b, c, rr, rr * squash, col, true);
        }
    }
}

pub fn oval_rows(n: (i32, i32)) -> Vec<[i32; 3]> {
    (0..n.1)
        .map(|y| {
            let v = (y as f64 + 0.5) * 2.0 / n.1 as f64 - 1.0;
            let side = ((n.0 as f64 * 0.5 * (1.0 - (1.0 - v * v).sqrt())).round() as i32).min((n.0 - 1) / 2);
            [y, side, n.0 - side]
        })
        .collect()
}

fn whole(x: i32, y: i32, w: i32, h: i32) -> Rect2 {
    Rect2::new(Vector2::new(x as f32, y as f32), Vector2::new(w as f32, h as f32))
}

pub fn fill(rows: &[[i32; 3]]) -> Vec<Rect2> {
    let (mut out, mut i) = (vec![], 0);
    while i < rows.len() {
        let mut j = i;
        while j + 1 < rows.len() && rows[j + 1][1..] == rows[i][1..] && rows[j + 1][0] == rows[j][0] + 1 {
            j += 1;
        }
        out.push(whole(rows[i][1], rows[i][0], rows[i][2] - rows[i][1], (j - i + 1) as i32));
        i = j + 1;
    }
    out
}

pub fn edge(rows: &[[i32; 3]]) -> Vec<Rect2> {
    let mut out = vec![];
    for (i, &[y, x0, x1]) in rows.iter().enumerate() {
        let (mut from, mut to) = (x1, x0);
        if i > 0 && i < rows.len() - 1 {
            from = x0.max(rows[i - 1][1].max(rows[i + 1][1])) + 1;
            to = x1.min(rows[i - 1][2].min(rows[i + 1][2])) - 1;
        }
        if to <= from {
            out.push(whole(x0, y, x1 - x0, 1));
        } else {
            out.push(whole(x0, y, from - x0, 1));
            out.push(whole(to, y, x1 - to, 1));
        }
    }
    out
}

#[derive(Clone, Copy, PartialEq)]
enum Role {
    Melee,
    Ranged,
    Lob,
    Cone,
    Beam,
    Heal,
}

/// What of a kind's stats matters to its picture, in one of its forms.
#[derive(Clone, Copy)]
struct Stat {
    role: Role,
    rate: f64,
    speed: f64,
    r: f64,
    every: f64, // seconds between those it lets out
    rush: f64,  // passive.charge.speed
}

pub struct Kind {
    pub name: String,
    plain: Stat,
    moded: Stat,
    under: (bool, bool),
    mode_time: f64,
    plated: bool, // it sits on a plate in its other form
    rise: Option<(i64, i64, bool)>, // steps, sets of pictures, whether it attacks faster
    lays: Option<f64>,
    top: f32, // how far above others on the ground it lies
    eggs: Vec<Color>,
    pub noted: bool, // the scripts have something to draw for it
    arts: [HashMap<i64, Art>; 2], // by side, and by how far it has risen
    stirs: [Stirs; 2],
}

/// What a kind stirs up as it goes, by side: rows of the dust sheet, and where its jet and its stack end, looking to the right.
#[derive(Clone, Copy, Default)]
struct Stirs {
    charges: bool, // that is for the scripts
    way: i64,      // 0 feet, 1 hovers, 2 rolls
    wheels: bool,
    walker: bool,
    jets: bool, // three of them
    jet: Option<V2>,
    stack: Option<V2>,
    fuel: Option<i64>,
    fire: i64,
    under: i64, // the dust under one that hovers
}

/// Rows of the sheets of dust and puffs that anybody may stir up.
#[derive(Clone, Copy, Default)]
struct Rows {
    red: i64,
    purple: i64,
    leather: i64,
    stone: i64,
    cloud: i64, // leather, of the puffs
    smoke: i64,
}

#[derive(Clone, Copy, Default)]
struct Clip {
    first: i32,
    many: i32,
    there: bool,
}

/// A set of pictures.
struct Art {
    sheet: Option<Rid>,
    corner: (i32, i32), // where its cells begin on that sheet
    cell: i32,
    across: i32,
    side: V2, // a cell in board units
    dims: V2,
    up: f64,
    s_up: f64,
    slow: f64, // Rich.grown
    still: bool,
    rise: f64,
    idle: Clip,
    walk: Clip,
    run: Clip,
    s_idle: Clip,
    s_walk: Clip,
    set: Clip,
    call: Clip,
    cast: Clip,
    lift: Clip,
    lights: Vec<Vec<[i32; 4]>>, // by cell, what of it does not fade
    aimed: [[Clip; 10]; 5], // LOOP, WIND, HIT, REST, HOLD for every aim, then sieged
}

const LOOP: usize = 0;
const WIND: usize = 1;
const HIT: usize = 2;
const REST: usize = 3;
const HOLD: usize = 4;

/// A unit as its picture needs it.
#[derive(Clone)]
pub struct Seen {
    pub id: i64,
    pub kind: usize,
    pub pos: V2,
    pub was: V2,
    pub hp: f64,
    pub max_hp: f64,
    pub bark: f64,
    pub max_bark: f64,
    pub rank: i64,
    pub face: f64,
    pub wind: f64,
    pub shift: f64,
    pub moded: bool,
    pub mode_to: bool,
    pub walking: bool,
    pub firing: bool,
    pub aims: bool, // it has a target
    pub cd: f64,
    pub rate: f64, // shots a second as it is now
    pub lay_cd: f64,
    pub dash: f64,
    pub veil: f64,
    pub ward_t: f64,
    pub stim: f64,
    pub air: bool,
    pub holding: bool,
    pub risen: i64,
    pub holds: Option<usize>,
    pub laid: i64,
    pub gained: i64, // percent of health and of damage together
    pub size: f64,
    pub fades: bool,
    pub sham: bool,
    pub keen: bool,
    pub dozes: bool,
    pub venom: f64,
    pub grip: bool, // the other side has laid something on it
    pub odd: bool,  // the scripts draw it
    pub noted: bool,
    // worked out in every frame
    pub stand: V2,
    pub top: V2,
    pub high: f64,
    pub charge: f64,
    pub shown: bool,
    pub marked: bool,
}

impl Default for Seen {
    fn default() -> Seen {
        let o = V2::default();
        Seen {
            id: 0, kind: 0, pos: o, was: o, hp: 1.0, max_hp: 1.0, bark: 0.0, max_bark: 0.0, rank: 1, face: 0.0, wind: 0.0, shift: 0.0, moded: false, mode_to: false, walking: false,
            firing: false, aims: false, cd: 0.0, rate: 0.0, lay_cd: 0.0, dash: 0.0, veil: 0.0, ward_t: 0.0, stim: 0.0, air: false, holding: false, risen: 0, holds: None, laid: 0, gained: 0,
            size: 1.0, fades: false, sham: false, keen: false, venom: 0.0,
            dozes: false, grip: false, odd: false, noted: false, stand: o, top: o, high: 0.0, charge: -1.0, shown: false, marked: false,
        }
    }
}

/// What kits.gd has of a body that is on its way somewhere.
#[derive(Clone, Copy)]
struct Mood {
    high: f64,
    over: f64,
    glide: Option<(V2, f64)>, // from where it is thrown, and how much of the way it has gone
    charge: f64,
}

#[derive(Clone, Copy)]
struct Act {
    t: f64,
    dir: f64,
    ranged: bool,
    wind_only: bool,
}

#[derive(Default)]
struct Camp {
    units: Vec<Seen>,
    acts: HashMap<i64, Act>,
    shows: HashMap<i64, (bool, f64, f64)>, // Anim._shows: whether it is a cry, t, pace
    hurts: HashMap<i64, (f64, f64)>, // t, dir
    scent: i64,
    howl: f64,
    steps: HashMap<i64, i64>, // the half stride each last put down
}

#[derive(Clone, Copy)]
enum Step {
    Floor(usize, usize),
    Body(usize, usize),
    Bars(usize, usize),
    Dug(usize, usize), // one lying in the floor, who casts no shadow
    House(i64),
}

struct Now {
    ci: Rid,
    base: V2,
    time: f64,
    step: f64,
    bar: f64,
    seen: f64,
    rule: i64, // whose bars: 0 nobody's, 1 the hurt, 2 all
    dots: bool,
}

#[derive(GodotClass)]
#[class(init, base=RefCounted)]
pub struct RustPaint {
    kinds: Vec<Kind>,
    names: HashMap<String, usize>,
    camps: [Camp; 2],
    moods: HashMap<i64, Mood>,
    shapes: Shapes,
    now: Option<Now>,
    todo: Vec<Step>,
    next: usize,
    wants: Vec<(usize, usize, i64)>,
    rows: Rows,
    white: Option<(Rid, Rect2)>,
    pub unknown: Vec<String>,
    again: bool, // it is told of the same tick once more
}

fn stat(d: &VarDictionary) -> Stat {
    let num = |k: &str| d.get(k).map_or(0.0, |v| number(&v));
    let passive: VarDictionary = d.get("passive").and_then(|v| v.try_to().ok()).unwrap_or_default();
    let deep = |a: &str, b: &str| passive.get(a).and_then(|v| v.try_to::<VarDictionary>().ok()).and_then(|x| x.get(b)).map_or(0.0, |v| number(&v));
    let role = d.get("role").map_or(String::new(), |v| v.to_string());
    Stat {
        role: match role.as_str() {
            "ranged" => Role::Ranged,
            "lob" => Role::Lob,
            "cone" => Role::Cone,
            "beam" => Role::Beam,
            "heal" => Role::Heal,
            _ => Role::Melee,
        },
        rate: num("rate"),
        speed: num("speed"),
        r: num("r"),
        every: deep("spawn", "every"),
        rush: deep("charge", "speed"),
    }
}

pub fn number(v: &Variant) -> f64 {
    v.try_to::<f64>().or_else(|_| v.try_to::<i64>().map(|n| n as f64)).unwrap_or(0.0)
}

#[godot_api]
impl RustPaint {
    // --- what there is to draw with ---

    /// A kind by its stats in both forms. `more`: under, s_under, mode_time, plated, steps, looks, hot, lays, eggs, noted.
    #[func]
    fn kind(&mut self, name: GString, plain: VarDictionary, moded: VarDictionary, more: VarDictionary) {
        let is = |k: &str| more.get(k).and_then(|v| v.try_to::<bool>().ok()).unwrap_or(false);
        let num = |k: &str| more.get(k).map_or(0.0, |v| number(&v));
        let known = Kind {
            name: name.to_string(),
            plain: stat(&plain),
            moded: stat(&moded),
            under: (is("under"), is("s_under")),
            mode_time: num("mode_time"),
            plated: is("plated"),
            rise: more.contains_key("steps").then(|| (num("steps") as i64, num("looks") as i64, is("hot"))),
            lays: more.contains_key("lays").then(|| num("lays")),
            top: num("top") as f32,
            eggs: more.get("eggs").and_then(|v| v.try_to::<PackedColorArray>().ok()).map_or(vec![], |c| c.to_vec()),
            noted: is("noted"),
            arts: Default::default(),
            stirs: Default::default(),
        };
        if let Some(&i) = self.names.get(&known.name) {
            self.kinds[i] = known;
        } else {
            self.names.insert(known.name.clone(), self.kinds.len());
            self.kinds.push(known);
        }
    }

    /// Whether it is told of the same tick once more, now that it knows the kinds.
    #[func]
    fn once_more(&mut self, yes: bool) {
        self.again = yes;
    }

    /// Kinds that came up and are not known: `kind` has to be called for them.
    #[func]
    fn strangers(&mut self) -> PackedStringArray {
        self.unknown.drain(..).map(|n| GString::from(&n)).collect()
    }

    /// Pictures that are missing, as [side, kind, set]: `dress` has to be called for them.
    #[func]
    fn undressed(&mut self) -> VarArray {
        let list = std::mem::take(&mut self.wants);
        list.into_iter().map(|(seat, kind, look)| varray![seat as i64, self.kinds[kind].name.as_str(), look].to_variant()).collect()
    }

    /// The pictures of a kind for a side: its entry in Rich._info, its sheet, how many cells that has in a row, and Rich.grown.
    #[func]
    fn dress(&mut self, seat: i64, kind: GString, look: i64, info: VarDictionary, sheet: Rid, across: i64, slow: f64, still: bool) {
        let Some(&i) = self.names.get(&kind.to_string()) else { return };
        let num = |k: &str| info.get(k).map(|v| number(&v));
        let anims: VarDictionary = info.get("anims").and_then(|v| v.try_to().ok()).unwrap_or_default();
        let clip = |name: &str| -> Clip {
            let list: Option<VarArray> = anims.get(name).and_then(|v| v.try_to().ok());
            list.map_or(Clip::default(), |c| Clip { first: number(&c.at(0)) as i32, many: number(&c.at(1)) as i32, there: true })
        };
        let cell = num("cell").unwrap_or(1.0) as i32;
        let dims = V2 { x: 1.0, y: 1.0 }.mul(num("n").unwrap_or(0.0)).mul(T);
        let mut aimed = [[Clip::default(); 10]; 5];
        for (row, name) in aimed.iter_mut().zip(["loop", "wind", "hit", "rest", "hold"]) {
            for (k, c) in row.iter_mut().enumerate() {
                let turned = clip(&format!("{name}@{k}"));
                *c = if k >= 5 { clip(&format!("s_{name}")) } else if turned.many > 0 { turned } else { clip(name) };
            }
        }
        let up = num("up").unwrap_or(0.0);
        let r = self.kinds[i].plain.r;
        let rise = if r > 0.0 { maxf(0.0, dims.y as f64 * 0.5 - maxf(9.0 * T, r * TILE * 0.9)) } else { 0.0 };
        let art = Art {
            sheet: sheet.is_valid().then_some(sheet),
            corner: (0, 0),
            cell,
            across: across.max(1) as i32,
            side: V2 { x: 1.0, y: 1.0 }.mul(cell as f64).mul(T),
            dims,
            up: up * T,
            s_up: num("s_up").unwrap_or(up) * T,
            slow,
            still,
            rise,
            idle: clip("idle"),
            walk: clip("walk"),
            run: clip("run"),
            s_idle: clip("s_idle"),
            s_walk: clip("s_walk"),
            set: clip("set"),
            call: clip("call"),
            cast: clip("cast"),
            lift: clip("lift"),
            lights: boxes(&info),
            aimed,
        };
        self.kinds[i].arts[seat as usize].insert(look, art);
    }

    /// The pictures of a kind are on the sheet of the fight from now on: its cells begin at x, y there, `across` in a row.
    #[func]
    fn pack(&mut self, seat: i64, kind: GString, look: i64, sheet: Rid, x: i64, y: i64, across: i64) {
        let Some(&i) = self.names.get(&kind.to_string()) else { return };
        if let Some(art) = self.kinds[i].arts[seat as usize].get_mut(&look) {
            (art.sheet, art.corner, art.across) = (Some(sheet), (x as i32, y as i32), across as i32);
        }
    }

    /// A white spot on the sheet of the fight, or none.
    #[func]
    fn white(&mut self, sheet: Rid, spot: Rect2) {
        self.white = sheet.is_valid().then_some((sheet, spot));
    }

    /// What a dressed kind stirs up as it goes. `o` has what of Stirs is not nothing.
    #[func]
    fn stirs(&mut self, seat: i64, kind: GString, o: VarDictionary) {
        let Some(&i) = self.names.get(&kind.to_string()) else { return };
        let is = |k: &str| o.get(k).is_some_and(|v| v.booleanize());
        let spot = |k: &str| o.get(k).and_then(|v| v.try_to::<Vector2>().ok()).map(of);
        let row = |k: &str| o.get(k).map(|v| number(&v) as i64);
        self.kinds[i].stirs[seat as usize] = Stirs {
            charges: is("charges"),
            way: row("way").unwrap_or(0),
            wheels: is("wheels"),
            walker: is("walker"),
            jets: is("jets"),
            jet: spot("jet"),
            stack: spot("stack"),
            fuel: row("fuel"),
            fire: row("fire").unwrap_or(0),
            under: row("under").unwrap_or(0),
        };
    }

    #[func]
    fn rows(&mut self, red: i64, purple: i64, leather: i64, stone: i64, cloud: i64, smoke: i64) {
        self.rows = Rows { red, purple, leather, stone, cloud, smoke };
    }

    /// Forgets all pictures, for another army or style.
    #[func]
    fn undress(&mut self) {
        self.kinds.iter_mut().for_each(|k| k.arts = Default::default());
        self.wants.clear();
    }

    /// Ellipses it has drawn that are not on the sheet yet, as [wide, high, whether only the edge].
    #[func]
    fn shapes(&mut self) -> VarArray {
        std::mem::take(&mut self.shapes.wants).into_iter().map(|(x, y, h)| varray![x as i64, y as i64, h].to_variant()).collect()
    }

    #[func]
    fn shape(&mut self, wide: i64, high: i64, hollow: bool, sheet: Rid, spot: Rect2) {
        self.shapes.sheet = Some(sheet);
        self.shapes.spots.insert((wide as i32, high as i32, hollow), Some(spot));
    }

    // --- who is there ---

    /// Units from their dictionaries: for the town, where nothing changes from frame to frame, and for fights that the scripts play.
    #[func]
    fn take(&mut self, seat: i64, units: VarArray, stepped: bool) {
        let list = units.iter_shared().filter_map(|v| v.try_to::<VarDictionary>().ok()).map(|d| self.read(&d)).collect();
        self.set(seat as usize, list, stepped);
    }

    /// Bodies that kits.gd has on their way, six numbers each: how high (NAN for as ever), how far over their place, from where they are thrown
    /// and how much of the way they have gone (NAN for not thrown), and how far charged.
    #[func]
    fn moods(&mut self, ids: PackedInt64Array, of_them: PackedFloat64Array) {
        self.moods.clear();
        for (id, m) in ids.as_slice().iter().zip(of_them.as_slice().chunks_exact(6)) {
            self.moods.insert(*id, Mood { high: m[0], over: m[1], glide: (!m[4].is_nan()).then(|| (v2(m[2], m[3]), m[4])), charge: m[5] });
        }
    }

    /// Whom the scripts draw for now, whatever else is said of them, or put something on.
    #[func]
    fn mark(&mut self, whole: PackedInt64Array, grip: PackedInt64Array) {
        for u in self.camps.iter_mut().flat_map(|c| &mut c.units) {
            u.marked = whole.as_slice().contains(&u.id);
            u.grip |= grip.as_slice().contains(&u.id);
        }
    }

    #[func]
    fn act(&mut self, seat: i64, id: i64, t: f64, dir: f64, ranged: bool, wind_only: bool) {
        self.camps[seat as usize].acts.insert(id, Act { t, dir, ranged, wind_only });
    }

    /// Anim.play
    #[func]
    fn play(&mut self, seat: i64, id: i64, cry: bool, pace: f64) {
        self.camps[seat as usize].shows.insert(id, (cry, 0.0, pace));
    }

    #[func]
    fn stop(&mut self, seat: i64, id: i64) {
        self.camps[seat as usize].acts.remove(&id);
    }

    #[func]
    fn calm(&mut self, seat: i64) {
        self.camps[seat as usize].acts.clear();
        self.camps[seat as usize].shows.clear();
        self.camps[seat as usize].hurts.clear();
    }

    #[func]
    fn hurt(&mut self, seat: i64, id: i64, dir: f64) {
        self.camps[seat as usize].hurts.insert(id, (0.0, dir));
    }

    /// Anim.advance
    #[func]
    fn age(&mut self, dt: f64) {
        for c in &mut self.camps {
            c.acts.retain(|_, a| {
                a.t += dt;
                !(a.t > STRIKE + RECOVER || a.t >= 0.0 && a.wind_only)
            });
            c.shows.retain(|_, s| {
                s.1 += dt * if s.1 < LANDS { s.2 } else { 1.0 };
                s.1 < if s.0 { CRY } else { SPELL }
            });
            c.hurts.retain(|_, h| {
                h.0 += dt;
                h.0 <= FLINCH
            });
        }
    }

    #[func]
    fn scent(&mut self, seat: i64, steps: i64, howl: f64) {
        (self.camps[seat as usize].scent, self.camps[seat as usize].howl) = (steps, howl);
    }

    #[func]
    fn forget(&mut self) {
        self.camps = Default::default();
        self.moods.clear();
    }

    /// Units of a side the scripts have something to draw or to stir for, by their ids.
    #[func]
    fn notable(&self, seat: i64) -> PackedInt64Array {
        self.camps[seat as usize].units.iter().filter(|u| u.noted || self.kinds[u.kind].noted).map(|u| u.id).collect()
    }

    #[func]
    fn firing(&self, seat: i64) -> PackedInt64Array {
        self.camps[seat as usize].units.iter().filter(|u| u.firing).map(|u| u.id).collect()
    }

    // --- a frame ---

    /// Works out where everybody is. `lag` is the share of a tick the picture is behind.
    #[func]
    fn begin(&mut self, ci: Rid, base: Vector2, time: f64, lag: f64, step: f64, view: Rect2, bar: f64, seen: f64, rule: i64, dots: bool) {
        self.now = Some(Now { ci, base: of(base), time, step, bar, seen, rule, dots });
        let (kinds, moods) = (&self.kinds, &self.moods);
        let mut wants = vec![];
        for (seat, camp) in self.camps.iter_mut().enumerate() {
            for u in &mut camp.units {
                let k = &kinds[u.kind];
                let mood = moods.get(&u.id);
                let look = k.look(u.risen);
                if !k.arts[seat].contains_key(&look) {
                    wants.push((seat, u.kind, look));
                }
                if !k.arts[seat].contains_key(&0) {
                    wants.push((seat, u.kind, 0));
                }
                let rise = k.arts[seat].get(&look).map_or(0.0, |a| a.rise);
                place(u, rise, mood, time, lag, step);
                u.charge = mood.map_or(-1.0, |m| m.charge);
                u.shown = view.contains_point(at(u.pos.mul(TILE))) || mood.is_some_and(|m| m.over != 0.0 || m.glide.is_some());
            }
        }
        wants.sort();
        wants.dedup();
        self.wants = wants;
        self.todo.clear();
        self.next = 0;
    }

    /// Flair._moving for a side: footfalls in step with the walk, track dust, jets, chimney smoke. Gives the ids of those it leaves to the scripts,
    /// and first of all 1 if the ground shook.
    #[func]
    fn stir(&mut self, seat: i64, mut swarm: Gd<RustSwarm>, dt: f64, time: f64, lag: f64, step: f64, view: Rect2) -> PackedInt64Array {
        let mut w = swarm.bind_mut();
        let room = minf(1.0, w.room());
        let mut out = vec![0];
        let rows = self.rows;
        let camp = &mut self.camps[seat as usize];
        for u in &mut camp.units {
            let k = &self.kinds[u.kind];
            let own = &k.stirs[seat as usize];
            let Some(art) = k.arts[seat as usize].get(&0) else { continue };
            if own.charges {
                out.push(u.id);
                continue;
            }
            let rise = k.dims(seat as usize, u).map_or(0.0, |a| a.rise);
            place(u, rise, self.moods.get(&u.id), time, lag, step);
            let c = u.top;
            if !view.contains_point(at(c)) {
                continue;
            }
            let s = k.stat(u);
            let odds = dt * room;
            let ground = u.pos.mul(TILE);
            if u.dozes && w.chance() < 2.5 * odds {
                w.throw(c - v2(0.0, 8.0 * T), rows.purple, 1, 10.0, Spray { life: 1.1, lift: -50.0, wide: 8.0, ..SPRAY });
            }
            if u.keen && camp.scent > 0 && u.hp > 0.0 && w.chance() < 1.2 * camp.scent as f64 * odds {
                let d = k.dims(seat as usize, u).map_or(art.dims, |a| a.dims);
                w.throw(c + v2(0.0, d.y as f64 * 0.2), rows.red, 1, 30.0, Spray { life: 0.7, lift: -70.0, wide: d.x as f64 * 0.35, ..SPRAY });
            }
            if u.stim > 0.0 && w.chance() < 9.0 * odds {
                let p = c + v2(w.between(-10.0, 10.0), 6.0);
                w.throw(p, rows.red, 1, 20.0, Spray { life: 0.45, lift: -60.0, s: 1, ..SPRAY });
            }
            if u.dash > 0.0 && w.chance() < 50.0 * odds {
                w.cloud(ground + v2(0.0, 22.0), rows.cloud, 1, 30.0, true, Spray { wide: 6.0, life: 0.4, ..CLOUD });
            }
            let lefty = left(u.face);
            let turned = |p: V2| V2 { x: if lefty { -p.x } else { p.x }, y: p.y }.mul(T);
            let (back, dir) = if u.face.cos() < -0.2 { (1.0, 0.0) } else { (-1.0, PI) };
            if u.air {
                if let Some(jet) = own.jet {
                    if !u.moded && w.chance() < (if own.jets { 40.0 } else { 20.0 }) * odds {
                        let lower = if own.jets { ((w.roll() % 3) as f64 - 1.0) * 5.0 * T } else { 0.0 };
                        w.throw(c + turned(jet) + v2(0.0, lower), own.fire, 1, 90.0, Spray { dir, cone: 0.5, life: 0.35, wide: 2.0, ..SPRAY });
                    }
                } else if let Some(fuel) = own.fuel {
                    if w.chance() < 16.0 * odds {
                        let p = c + v2(w.between(-26.0, 26.0), 24.0);
                        w.throw(p, fuel, 1, 20.0, Spray { life: 0.35, lift: 70.0, ..SPRAY });
                    }
                }
                if w.chance() < (if own.fuel.is_some() { 7.0 } else { 2.0 }) * odds {
                    let p = ground + v2(w.between(-18.0, 18.0), 34.0);
                    w.cloud(p, rows.cloud, 1, 60.0, true, Spray { life: 0.45, ..CLOUD });
                }
                continue;
            }
            if let Some(stack) = own.stack {
                if w.chance() < (if u.walking { 12.0 } else { 4.0 }) * odds {
                    w.cloud(c + turned(stack), rows.smoke, 1, 14.0, false, Spray { wide: 2.0, life: 1.1, ..CLOUD });
                }
            }
            if !u.walking {
                continue;
            }
            let feet = ground + v2(0.0, art.dims.y as f64 * 0.5 - 2.0 * T - rise);
            if own.way == 1 {
                if w.chance() < 26.0 * odds {
                    let p = feet + v2(w.between(-26.0, 26.0), 0.0);
                    w.throw(p, own.under, 1, 50.0, Spray { dir, cone: 1.0, life: 0.35, s: 1, ..SPRAY });
                }
                continue;
            }
            if own.way == 2 {
                if w.chance() < (if own.wheels { 20.0 } else { 12.0 }) * odds {
                    w.cloud(feet + v2(back * 26.0, 2.0), rows.cloud, 1, 50.0, true, Spray { dir, cone: 1.0, wide: 5.0, life: 0.5, ..CLOUD });
                    w.throw(feet + v2(back * 20.0, 0.0), rows.leather, 2, 110.0, Spray { dir, cone: 1.2, life: 0.35, g: 300.0, lift: -60.0, s: 1, ..SPRAY });
                }
                if !own.walker {
                    continue;
                }
            }
            let heavy = own.way == 2 || s.r >= 0.65;
            let half = (gait(art, u.id, time, s.speed) * 2.0).floor() as i64;
            if camp.steps.insert(u.id, half).is_none_or(|was| was == half) || !view.contains_point(at(feet)) {
                continue;
            }
            w.throw(feet, rows.leather, if heavy { 4 + (s.r * 6.0) as i64 } else { 3 }, 60.0, Spray { dir, cone: 1.4, life: 0.32, lift: -18.0, s: 1, ..SPRAY });
            if heavy && s.r >= 0.85 {
                w.cloud(feet, rows.cloud, 2 + (s.r * 2.0) as i64, 80.0, s.r < 1.1, Spray { wide: 26.0 * s.r, life: 0.55, ..CLOUD });
            }
            if heavy && s.r >= 1.1 {
                w.throw(feet, rows.stone, 5, 130.0, Spray { life: 0.45, g: 460.0, lift: -90.0, wide: 22.0, s: 1, ..SPRAY });
                out[0] = 1;
            }
        }
        PackedInt64Array::from(out)
    }

    /// Where the scripts have some of them stand and be drawn instead, in this frame.
    #[func]
    fn put(&mut self, ids: PackedInt64Array, stand: PackedVector2Array, top: PackedVector2Array) {
        let there: HashMap<i64, usize> = ids.as_slice().iter().enumerate().map(|(i, &id)| (id, i)).collect();
        for u in self.camps.iter_mut().flat_map(|c| &mut c.units) {
            if let Some(&i) = there.get(&u.id) {
                (u.stand, u.top) = (of(stand.as_slice()[i]), of(top.as_slice()[i]));
            }
        }
    }

    /// How far some are charged, everybody else not at all: it is known only once the floor is drawn.
    #[func]
    fn charges(&mut self, ids: PackedInt64Array, far: PackedFloat64Array) {
        let there: HashMap<i64, f64> = ids.as_slice().iter().copied().zip(far.as_slice().iter().copied()).collect();
        self.camps.iter_mut().flat_map(|c| &mut c.units).for_each(|u| u.charge = there.get(&u.id).copied().unwrap_or(-1.0));
    }

    /// Nobody has moved since the last tick.
    #[func]
    fn still(&mut self) {
        self.camps.iter_mut().flat_map(|c| &mut c.units).for_each(|u| u.was = u.pos);
    }

    /// Those of a side who lie in the floor: a stop is for what is under them as well.
    #[func]
    fn dug(&mut self, seat: i64) -> i64 {
        let units = &self.camps[seat as usize].units;
        self.todo = (0..units.len()).filter(|&i| units[i].shown && self.kinds[units[i].kind].dug(&units[i])).map(|i| Step::Dug(seat as usize, i)).collect();
        self.next = 0;
        self.next()
    }

    /// The shadows of a side.
    #[func]
    fn floors(&mut self, seat: i64) -> i64 {
        let camp = &self.camps[seat as usize];
        self.todo = (0..camp.units.len()).filter(|&i| camp.units[i].shown && !self.kinds[camp.units[i].kind].dug(&camp.units[i])).map(|i| Step::Floor(seat as usize, i)).collect();
        self.next = 0;
        self.next()
    }

    /// Everybody on the ground, from the back to the front, with the structures of both sides among them: they are stops, given by how far down
    /// the land they stand.
    #[func]
    fn bodies(&mut self, ours: PackedFloat32Array, theirs: PackedFloat32Array) -> i64 {
        let mut order: Vec<(f32, Step)> = vec![];
        for (seat, houses) in [ours, theirs].iter().enumerate() {
            for (i, u) in self.camps[seat].units.iter().enumerate() {
                if u.high <= 0.0 && u.shown && !self.kinds[u.kind].dug(u) {
                    order.push((u.pos.y + self.kinds[u.kind].top, Step::Body(seat, i)));
                }
            }
            order.extend(houses.as_slice().iter().enumerate().map(|(i, &y)| (y, Step::House((seat * 100000 + i) as i64))));
        }
        order.sort_by(|a, b| a.0.total_cmp(&b.0));
        self.todo = order.into_iter().map(|o| o.1).collect();
        self.next = 0;
        self.next()
    }

    /// Those of a side in the air.
    #[func]
    fn flyers(&mut self, seat: i64) -> i64 {
        let units = &self.camps[seat as usize].units;
        let mut order: Vec<(i64, usize)> = (0..units.len()).filter(|&i| units[i].high > 0.0).map(|i| ((units[i].pos.y as f64 * 64.0) as i64, i)).collect();
        order.sort();
        self.todo = order.into_iter().filter(|o| units[o.1].shown).map(|o| Step::Body(seat as usize, o.1)).collect();
        self.next = 0;
        self.next()
    }

    /// The bars of a side, of those on the ground or in the air.
    #[func]
    fn bars(&mut self, seat: i64, air: bool) -> i64 {
        let Some(now) = &self.now else { return DONE };
        let units = &self.camps[seat as usize].units;
        let told = |u: &Seen| now.rule == 2 || u.hp < u.max_hp || u.bark < u.max_bark || now.dots && u.rank > 1;
        self.todo = (0..units.len()).filter(|&i| (units[i].high > 0.0) == air && units[i].shown && told(&units[i])).map(|i| Step::Bars(seat as usize, i)).collect();
        self.next = 0;
        self.next()
    }

    /// Goes on to the next stop: DONE at the end; an id times two for somebody the scripts have to draw, and one more if they only have
    /// something to add; and below that a structure, -2 less its number, those of the other side from 100000 on.
    #[func]
    fn next(&mut self) -> i64 {
        let Some(now) = &self.now else { return DONE };
        let mut b = Brush { rs: RenderingServer::singleton(), ci: now.ci, step: now.step, white: None };
        while self.next < self.todo.len() {
            let step = self.todo[self.next];
            self.next += 1;
            match step {
                Step::House(i) => return -2 - i,
                Step::Floor(seat, i) => {
                    let u = &self.camps[seat].units[i];
                    let k = &self.kinds[u.kind];
                    let Some(art) = k.dims(seat, u).filter(|_| k.casts(u)) else { return u.id * 2 };
                    self.shapes.shadow(&mut b, u, art.dims);
                }
                Step::Dug(seat, i) => {
                    let u = &self.camps[seat].units[i];
                    let k = &self.kinds[u.kind];
                    let odd = !k.casts(u) || u.ward_t > 0.0 || u.grip;
                    let (Some(art), Some(dims)) = (k.arts[seat].get(&k.look(u.risen)).filter(|a| a.still && !odd), k.dims(seat, u)) else { return u.id * 2 };
                    body(&mut b, now, &self.camps[seat], u, k, art, dims.dims);
                }
                Step::Body(seat, i) => {
                    let u = &self.camps[seat].units[i];
                    let k = &self.kinds[u.kind];
                    let odd = u.marked || u.odd || u.ward_t > 0.0;
                    let (Some(art), Some(dims)) = (k.arts[seat].get(&k.look(u.risen)).filter(|a| a.still && !odd), k.dims(seat, u)) else { return u.id * 2 };
                    b.white = self.white;
                    body(&mut b, now, &self.camps[seat], u, k, art, dims.dims);
                    b.white = None;
                    if u.grip {
                        return u.id * 2 + 1;
                    }
                }
                Step::Bars(seat, i) => {
                    let u = &self.camps[seat].units[i];
                    let k = &self.kinds[u.kind];
                    let (Some(art), Some(dims)) = (k.arts[seat].get(&k.look(u.risen)).filter(|_| !u.odd), k.dims(seat, u)) else { return u.id * 2 };
                    bars(&mut b, now, u, k, art, dims.dims, seat == 1);
                }
            }
        }
        DONE
    }

    /// The glow under those of a side who have Blood Scent: Scent.draw_floor.
    #[func]
    fn glow(&mut self, seat: i64, blood: Color) {
        let Some(now) = &self.now else { return };
        let mut b = Brush { rs: RenderingServer::singleton(), ci: now.ci, step: now.step, white: None };
        let camp = &self.camps[seat as usize];
        let k = camp.scent as f64 / STEPS;
        let hot = maxf(0.0, 1.0 - camp.howl / HOWL);
        for u in &camp.units {
            let Some(art) = self.kinds[u.kind].dims(seat as usize, u).filter(|_| u.hp > 0.0 && u.shown && u.keen) else { continue };
            let d = art.dims.x as f64;
            let c = u.stand + v2(0.0, art.dims.y as f64 * 0.5 - 3.0 * T);
            self.shapes.oval(&mut b, c, d * (0.42 + 0.12 * k), d * (0.2 + 0.06 * k), Color { a: (0.16 + 0.26 * k + 0.3 * hot) as f32, ..blood }, false);
            self.shapes.ring(&mut b, c, d * (0.44 + 0.12 * k), Color { a: (0.35 + 0.45 * k) as f32, ..blood }, 1 + camp.scent / 3, 0.48);
        }
    }
}

/// Where a body stands and is drawn: stands() and _unit_drawn().
fn place(u: &mut Seen, rise: f64, mood: Option<&Mood>, time: f64, lag: f64, step: f64) {
    let mut p = u.pos;
    if u.was.distance_squared_to(p) < 1.0 {
        p = p.lerp(u.was, lag);
    }
    if let Some(Mood { glide: Some((from, way)), .. }) = mood {
        p = from.lerp(p, *way);
    }
    u.stand = snap(p.mul(TILE) - v2(0.0, rise), step);
    u.high = mood.map(|m| m.high).filter(|h| !h.is_nan()).unwrap_or(if u.air { 1.0 } else { 0.0 });
    let lift = (LIFT + 0.5 + 0.5 * ((time * 0.8 + u.id as f64 * 0.37) * PI).sin()) * T;
    u.top = snap(u.stand - v2(0.0, lift * u.high + mood.map_or(0.0, |m| m.over)), step).div(TILE).mul(TILE);
}

impl RustPaint {
    /// The number of a kind here; one that is not known is asked for, and drawn by the scripts until then.
    pub fn number_of(&mut self, name: &str) -> Option<usize> {
        let got = self.names.get(name).copied();
        if got.is_none() && !self.unknown.iter().any(|n| n == name) {
            self.unknown.push(name.into());
        }
        got
    }

    /// Who is there from now on. `stepped`: a tick has gone by, so everybody was where he was drawn last.
    pub fn set(&mut self, seat: usize, mut list: Vec<Seen>, stepped: bool) {
        let camp = &mut self.camps[seat];
        let from = |u: &Seen| if self.again { u.was } else { u.pos };
        let before: HashMap<i64, V2> = if stepped { camp.units.iter().map(|u| (u.id, from(u))).collect() } else { HashMap::new() };
        for u in &mut list {
            u.was = before.get(&u.id).copied().unwrap_or(u.pos);
        }
        camp.units = list;
    }

    fn read(&mut self, d: &VarDictionary) -> Seen {
        let num = |k: &str| d.get(k).map_or(0.0, |v| number(&v));
        let is = |k: &str| d.get(k).is_some_and(|v| v.booleanize());
        let kind = self.number_of(&d.get("kind").map_or(String::new(), |v| v.to_string()));
        let risen = d.get("risen").and_then(|v| v.try_to::<i64>().ok()).unwrap_or(0);
        Seen {
            id: num("id") as i64,
            kind: kind.unwrap_or(0),
            pos: d.get("pos").and_then(|v| v.try_to::<Vector2>().ok()).map_or(V2::default(), of),
            hp: num("hp"),
            max_hp: num("max_hp"),
            bark: num("bark"),
            max_bark: num("max_bark"),
            rank: num("rank") as i64,
            face: num("face"),
            wind: num("wind"),
            shift: num("shift"),
            moded: is("moded"),
            mode_to: is("mode_to"),
            walking: is("walking"),
            firing: is("firing"),
            aims: num("target") >= 0.0,
            cd: num("cd"),
            lay_cd: num("lay_cd"),
            dash: num("dash"),
            veil: num("veil"),
            ward_t: num("ward_t"),
            venom: num("venom"),
            stim: num("stim"),
            air: is("air"),
            holding: d.get("holding").is_some_and(|v| number(&v) >= 0.0),
            risen,
            holds: d.get("holds").map(|v| number(&v) as usize),
            laid: num("laid") as i64,
            gained: num("grown") as i64 + num("honed") as i64,
            size: d.get("size").map_or(1.0, |v| number(&v)),
            sham: is("sham"),
            odd: kind.is_none() || d.contains_key("look") || d.contains_key("ghost"),
            ..Seen::default()
        }
    }
}

impl Kind {
    fn stat(&self, u: &Seen) -> &Stat {
        if u.moded { &self.moded } else { &self.plain }
    }

    /// Whether it lies in the floor.
    fn dug(&self, u: &Seen) -> bool {
        if u.moded { self.under.1 } else { self.under.0 }
    }

    /// Whether its shadow is as everybody's, and not drawn by the scripts or a plate.
    fn casts(&self, u: &Seen) -> bool {
        !(u.marked || u.odd || (u.moded || u.shift > 0.0) && self.plated)
    }

    /// Late.art: which set of pictures one wears that has risen so far. 0 is the kind's own.
    fn look(&self, risen: i64) -> i64 {
        match self.rise {
            Some((steps, looks, _)) if risen > 0 && looks > 1 => (risen as f64 / steps as f64 * (looks - 1) as f64 + 0.001) as i64,
            _ => 0,
        }
    }

    /// _unit_dims: how big it is.
    fn dims(&self, seat: usize, u: &Seen) -> Option<&Art> {
        self.arts[seat].get(&self.look(u.risen))
    }

    /// _turned
    fn turned(&self, u: &Seen) -> f64 {
        if u.shift <= 0.0 {
            return if u.moded { 1.0 } else { 0.0 };
        }
        let k = (1.0 - u.shift / self.mode_time).clamp(0.0, 1.0);
        if u.mode_to { k } else { 1.0 - k }
    }
}

/// How a body is shown in a frame, besides its clip.
struct Pose {
    off: V2,
    tint: Color,
}

fn ease_out(k: f64) -> f64 {
    let k = k.clamp(0.0, 1.0);
    1.0 - (1.0 - k) * (1.0 - k)
}

fn ease_in_out(k: f64) -> f64 {
    let k = k.clamp(0.0, 1.0);
    k * k * (3.0 - 2.0 * k)
}

/// Anim.pose
fn pose(camp: &Camp, u: &Seen, ready: f64) -> Pose {
    let (mut off, mut tint) = (V2::default(), WHITE);
    if let Some(a) = camp.acts.get(&u.id) {
        let p = if a.t < STRIKE { a.t / STRIKE } else { 1.0 + (a.t - STRIKE) / RECOVER };
        let d = V2::from_angle(a.dir);
        if a.ranged {
            off = off - d.mul(TILE).mul(0.08).mul(1.0 - p.clamp(0.0, 2.0) / 2.0);
        } else {
            let k = if p < 1.0 { ease_out(p) } else { 1.0 - ease_in_out(p - 1.0) };
            off = off + d.mul(TILE).mul(0.16).mul(k);
        }
    } else if ready > 0.0 {
        off = off - V2::from_angle(u.face).mul(TILE).mul(0.07).mul(ready);
    }
    if let Some(&(t, dir)) = camp.hurts.get(&u.id) {
        let k = 1.0 - t / FLINCH;
        off = off + V2::from_angle(dir).mul(TILE).mul(0.07).mul(k);
        tint = blend(WHITE, rgba(1.0, 0.45, 0.45, 1.0), k * 0.8);
    }
    Pose { off, tint }
}

fn gait(art: &Art, id: i64, time: f64, speed: f64) -> f64 {
    time * speed * 0.62 / art.slow + id as f64 * 0.37
}

/// Kits.tint
fn tint(camp: &Camp, u: &Seen, k: &Kind) -> Color {
    let mut out = WHITE;
    if camp.scent > 0 && u.keen {
        let n = camp.scent as f64 / STEPS;
        let hot = maxf(0.0, 1.0 - camp.howl / HOWL);
        out = times(out, rgba(1.0 + 0.22 * n + 1.2 * hot, 1.0 - 0.2 * n + 0.3 * hot, 1.0 - 0.22 * n + 0.2 * hot, 1.0));
    }
    let mut own = WHITE;
    if let Some((steps, _, true)) = k.rise {
        if u.risen > 0 {
            own = blend(own, rgba(1.45, 1.12, 0.85, 1.0), u.risen as f64 / steps as f64);
        }
    }
    if let Some(i) = u.holds {
        own = times(own, blend(WHITE, k.eggs.get(i).copied().unwrap_or(WHITE), 0.75));
    }
    if let Some(n) = k.lays {
        own = times(own, blend(WHITE, rgba(0.5, 0.45, 0.5, 1.0), u.laid as f64 / n));
    }
    if u.dozes {
        own = times(own, rgba(0.62, 0.52, 0.95, 1.0));
    }
    out = times(out, own);
    if u.venom > 0.0 {
        out = times(out, blend(WHITE, rgba(0.6, 1.3, 0.45, 1.0), 0.05 * minf(15.0, (u.venom / 2.0).ceil()))); // view/extras/plants_bonds.gd, the last there
    }
    out
}

/// "lights" of an entry in Rich._info.
fn boxes(info: &VarDictionary) -> Vec<Vec<[i32; 4]>> {
    let list = |v: &Variant| v.try_to::<VarArray>().unwrap_or_default();
    let all = info.get("lights").map(|v| list(&v)).unwrap_or_default();
    all.iter_shared().map(|cell| list(&cell).iter_shared().map(|q| std::array::from_fn(|i| number(&list(&q).at(i)) as i32)).collect()).collect()
}

/// _draw_unit
fn body(b: &mut Brush, now: &Now, camp: &Camp, u: &Seen, k: &Kind, art: &Art, dims: V2) {
    let (s, c, id) = (k.stat(u), u.top, u.id as f64);
    if u.high > 0.0 {
        let ground = u.stand + v2(0.0, dims.y as f64 * 0.5 - 2.0 * T);
        b.line(ground, c + v2(0.0, dims.y as f64 * 0.5 - T), Color { a: 0.22, ..Color::from_rgba8(0xf2, 0xed, 0xe6, 255) }, 1);
    }
    let mut ready = 0.0;
    if u.wind > 0.0 {
        ready = u.wind / match s.role {
            Role::Melee => 0.12,
            Role::Lob => 0.2,
            _ => 0.1,
        };
    }
    if u.charge >= 0.0 {
        ready = minf(u.charge, 1.0);
    }
    let mut p = pose(camp, u, ready);
    p.tint = times(p.tint, tint(camp, u, k));
    if u.fades {
        p.tint.a = 0.55;
        if u.veil > 0.0 {
            p.tint = rgba(0.62, 0.95, 1.0, 0.5 + 0.12 * (now.time * 5.0 + id).sin());
        }
    }
    if u.sham {
        p.tint = times(p.tint, rgba(0.55, 0.9, 1.0, 0.5 + 0.2 * (now.time * 9.0 + id * 2.0).sin()));
    }
    if u.walking {
        p.off = p.off + v2(0.0, -T * ((now.time * 8.0 + id * 0.37) * PI / 2.0).sin().abs());
    }
    let grown = u.size * (1.0 + u.gained as f64 / 200.0).powf(GROWS);
    let bigger = grown != 1.0;
    if bigger {
        let feet = (c + v2(0.0, dims.y as f64 * 0.5)).mul(1.0 - grown);
        let g = grown as f32;
        b.rs.canvas_item_add_set_transform(b.ci, Transform2D::from_cols(Vector2::new(g, 0.0), Vector2::new(0.0, g), at(now.base + feet)));
    }
    let far = matches!(s.role, Role::Ranged | Role::Lob);
    let busy = u.firing || far && !u.walking && u.aims && u.cd > 0.0;
    let (clip, frame) = clip(now, camp, u, k, s, art, ready, busy);
    if let (true, Some(sheet)) = (clip.there && clip.many > 0, art.sheet) {
        let n = clip.first + (frame.rem_euclid(clip.many as i64)) as i32;
        let from = Rect2::new(Vector2::new((art.corner.0 + n % art.across * art.cell) as f32, (art.corner.1 + n / art.across * art.cell) as f32), Vector2::new(art.cell as f32, art.cell as f32));
        let flip = left(u.face);
        let size = if flip { Vector2::new(-art.side.x, art.side.y) } else { at(art.side) };
        let middle = c + p.off;
        if u.fades && u.veil > 0.0 {
            let swim = middle + v2((now.time * 7.0 + id).sin() * 2.0 * T, 0.0);
            b.cut(Rect2::new(at(snap(swim - art.side.div(2.0), b.step)), size), sheet, from, rgba(0.4, 0.9, 1.0, 0.22));
        }
        let corner = at(snap(middle - art.side.div(2.0), b.step));
        b.cut(Rect2::new(corner, size), sheet, from, p.tint);
        for &[x, y, w, h] in art.lights.get(n as usize).filter(|_| u.fades).into_iter().flatten() { // Rich.draw_lights
            let t = T as f32;
            let to = corner + Vector2::new(if flip { art.cell - x - w } else { x } as f32, y as f32) * t;
            let its = Vector2::new(w as f32, h as f32);
            b.cut(Rect2::new(to, Vector2::new(if flip { -its.x } else { its.x }, its.y) * t), sheet, Rect2::new(from.position + Vector2::new(x as f32, y as f32), its), Color::WHITE);
        }
    }
    if bigger {
        b.rs.canvas_item_add_set_transform(b.ci, Transform2D::from_cols(Vector2::RIGHT, Vector2::DOWN, at(now.base)));
    }
}

/// Anim.clip
#[allow(clippy::too_many_arguments)]
fn clip(now: &Now, camp: &Camp, u: &Seen, k: &Kind, s: &Stat, art: &Art, ready: f64, busy: bool) -> (Clip, i64) {
    let (time, id) = (now.time, u.id as f64);
    let mut pre = (u.moded || u.charge >= 0.0) && art.s_idle.many > 0;
    let aim = aim(u.face);
    let of = |row: usize, pre: bool| art.aimed[row][aim + if pre { 5 } else { 0 }];
    if u.firing && matches!(s.role, Role::Cone | Role::Heal | Role::Beam) || u.holding {
        let c = of(LOOP, pre);
        if c.many > 0 {
            return (c, (time * 14.0) as i64);
        }
    }
    if u.shift > 0.0 {
        let turn = k.turned(u);
        if art.set.many > 0 {
            return (art.set, (art.set.many as i64 - 1).min((turn * art.set.many as f64) as i64));
        }
        pre = turn > 0.5 && art.s_idle.many > 0;
    }
    if s.every > 0.0 && u.lay_cd > 0.0 && !pre && art.call.many > 0 {
        let t = CALL_OPEN + if u.lay_cd > s.every * 0.5 { s.every - u.lay_cd } else { -u.lay_cd };
        if (0.0..CALL).contains(&t) {
            return (art.call, (t / CALL * art.call.many as f64) as i64);
        }
    }
    if let (Some(&(cry, t, _)), false) = (camp.shows.get(&u.id), pre) {
        let its = if cry { art.call } else { art.cast };
        let n = its.many as i64;
        let at = if !cry && n > 4 {
            if t < LANDS { ((t / LANDS * 4.0) as i64).min(3) } else { (4 + ((t - LANDS) / (SPELL - LANDS) * (n - 4) as f64) as i64).min(n - 1) }
        } else {
            ((t / if cry { CRY } else { SPELL } * n as f64) as i64).min(n - 1)
        };
        if n > 0 {
            return (its, at);
        }
    }
    if let Some(a) = camp.acts.get(&u.id) {
        if a.t < 0.0 {
            let draw = of(WIND, pre);
            if draw.many > 0 {
                return (draw, (draw.many as i64 - 1).min(((1.0 + a.t / CAST) * draw.many as f64) as i64));
            }
        }
        let hit = of(HIT, pre);
        for i in 0..hit.many {
            if a.t < HIT_AT[i.min(2) as usize] {
                return (hit, i as i64);
            }
        }
        let rest = of(REST, pre);
        if rest.many > 0 {
            return (rest, (rest.many as i64 - 1).min(((a.t - HIT_AT[2]) / (STRIKE + RECOVER - HIT_AT[2]) * rest.many as f64) as i64));
        }
    }
    if ready > 0.0 {
        let wind = of(WIND, pre);
        if wind.many > 0 {
            return (wind, (wind.many as i64 - 1).min((ready * wind.many as f64) as i64));
        }
    }
    if u.walking {
        let rush = if u.dash > 0.0 { s.rush } else { 0.0 };
        let runs = rush > 0.0 && art.run.many > 0;
        let walk = if pre && art.s_walk.many > 0 { art.s_walk } else if runs { art.run } else { art.walk };
        if walk.many > 0 {
            return (walk, (gait(art, u.id, time, s.speed * if runs { rush } else { 1.0 }) * walk.many as f64) as i64);
        }
    }
    let slow = s.role == Role::Ranged && s.rate <= SLOW_GUN || s.role == Role::Melee && art.lift.many > 0;
    let load = if !slow || s.rate <= 0.0 || u.walking || !u.aims || u.cd <= 0.0 { 0.0 } else { (1.0 - u.cd * u.rate).clamp(0.01, 1.0) };
    if load > LIFTS && art.lift.many > 0 {
        let n = art.lift.many as i64;
        return (art.lift, (n - 1).min(((load - LIFTS) / (1.0 - LIFTS) * n as f64) as i64));
    }
    if load > 0.0 {
        let full = of(WIND, pre);
        if full.many >= LOADS {
            return (full, (full.many as i64 - 1).min((load * full.many as f64) as i64));
        }
    }
    if busy {
        let hold = of(HOLD, pre);
        if hold.many > 0 {
            return (hold, (time * 6.0 + id) as i64);
        }
    }
    let idle = if pre { art.s_idle } else { art.idle };
    (idle, (time * (if u.air { 14.0 } else if idle.many > 2 { 5.0 } else { 1.8 }) / art.slow + id * 0.37) as i64)
}

/// _draw_bars, for one unit without statuses and energy.
fn bars(b: &mut Brush, now: &Now, u: &Seen, k: &Kind, art: &Art, dims: V2, theirs: bool) {
    let grown = u.size * (1.0 + u.gained as f64 / 200.0).powf(GROWS);
    let head = if k.turned(u) > 0.5 { art.s_up } else { art.up };
    let mut top = u.top - v2(0.0, dims.y as f64 * (grown - 0.5) + 2.0 * now.bar + head);
    let wide = maxf(10.0 * T, dims.x as f64 * 0.7);
    let barred = now.rule == 2 || now.rule == 1 && (u.hp < u.max_hp || u.bark < u.max_bark);
    if barred {
        let k = u.hp / u.max_hp;
        let col = if theirs { (0xef, 0x44, 0x44) } else if k > 0.5 { (0x22, 0xc5, 0x5e) } else if k > 0.25 { (0xf5, 0x9e, 0x0b) } else { (0xdc, 0x26, 0x26) };
        bar(b, now, top, wide, k, col);
        if u.max_bark > 0.0 {
            top = top - v2(0.0, 2.0 * now.bar);
            bar(b, now, top, wide, u.bark / u.max_bark, (0x38, 0xbd, 0xf8));
        }
    }
    if now.dots {
        for i in 0..u.rank - 1 {
            let off = v2((i as f64 - (u.rank - 2) as f64 / 2.0) * 3.0 - 1.0, -4.0).mul(now.bar);
            b.rect(Rect2::new(at(snap(top + off, b.step)), at(v2(2.0, 2.0).mul(now.bar))), Color { a: now.seen as f32, ..Color::from_rgba8(0xfb, 0xbf, 0x24, 255) });
        }
    }
}

/// _hp_bar
fn bar(b: &mut Brush, now: &Now, c: V2, w: f64, k: f64, col: (u8, u8, u8)) {
    let n = ((w / T).round() as i64).max(4) as f64;
    let from = snap(c - v2((n + 2.0) / 2.0, 1.5).mul(now.bar), b.step);
    b.rect(Rect2::new(at(from), at(v2(n + 2.0, 3.0).mul(now.bar))), rgba(0.0, 0.0, 0.0, 0.6 * now.seen));
    if k > 0.0 {
        let col = Color { a: now.seen as f32, ..Color::from_rgba8(col.0, col.1, col.2, 255) };
        b.rect(Rect2::new(at(from + v2(now.bar, now.bar)), at(v2((n * k).clamp(1.0, n), 1.0).mul(now.bar))), col);
    }
}
