//! The particles of a side: born, moved and drawn as `_part`, `dust`, `puffs`, `_advance` and `_draw_part` of view/attacks.gd and view/flair.gd do.
//! Only their chances are its own, since nothing hangs on them. See docs/performance.md.
use crate::paint::{of, rgba, v2, Brush, T};
use godot::classes::RenderingServer;
use godot::prelude::*;
use screep_sim::v2::{maxf, minf, V2};
use std::f64::consts::{PI, TAU};

const NAMES: [&str; 23] = [
    "dust", "puff", "puff_s", "curl", "lick", "mist", "spore", "ice", "crystal", "spark", "dot", "drop", "chip", "casing", "shaft", "spine", "leaf", "feather", "cross", "mote", "fire", "smoke", "ember",
];
const DUST: usize = 0;
const PUFF: usize = 1;
const PUFF_S: usize = 2;
const CURL: usize = 3;
const DRAWN: usize = 20; // those from here on are never seen in the rich style
const ICE: [(f64, f64, f64, f64); 6] = [(1.0, 1.0, 1.0, 1.0), (230.0 / 255.0, 248.0 / 255.0, 1.0, 1.0), (191.0 / 255.0, 232.0 / 255.0, 1.0, 1.0), (127.0 / 255.0, 208.0 / 255.0, 240.0 / 255.0, 1.0), (0.75, 0.9, 1.0, 0.55), (0.85, 0.95, 1.0, 0.0)];
const SPORE: [(f64, f64, f64, f64); 6] = [
    (246.0 / 255.0, 1.0, 208.0 / 255.0, 1.0),
    (217.0 / 255.0, 240.0 / 255.0, 122.0 / 255.0, 1.0),
    (166.0 / 255.0, 214.0 / 255.0, 90.0 / 255.0, 1.0),
    (111.0 / 255.0, 174.0 / 255.0, 74.0 / 255.0, 1.0),
    (0.55, 0.7, 0.4, 0.5),
    (0.6, 0.7, 0.5, 0.0),
];

#[derive(Clone)]
struct Speck {
    k: usize,
    p: V2,
    v: V2,
    t: f64,
    life: f64,
    s: i64,
    g: f64,
    drag: f64,
    seed: i64,
    rot: f64,
    spin: f64,
    delay: f64,
    max: f64,
    col: Color,
    col2: Color,
}

/// How a spray is thrown: the options of `dust` and `puffs`.
#[derive(Clone, Copy)]
pub struct Spray {
    pub dir: f64,
    pub cone: f64,
    pub wide: f64,
    pub lift: f64,
    pub life: f64,
    pub s: i64,
    pub g: f64,
    pub drag: f64,
    pub delay: f64,
}

/// What `dust` takes where nothing is said.
pub const SPRAY: Spray = Spray { dir: 0.0, cone: TAU, wide: 3.0, lift: 0.0, life: 0.45, s: 0, g: 0.0, drag: 3.0, delay: 0.0 };
/// And `puffs`.
pub const CLOUD: Spray = Spray { dir: 0.0, cone: TAU, wide: 6.0, lift: 0.0, life: 0.7, s: 0, g: -26.0, drag: 3.0, delay: 0.0 };

#[derive(GodotClass)]
#[class(init, base=RefCounted)]
pub struct RustSwarm {
    all: Vec<Speck>,
    #[init(val = 1200)]
    most: i64,
    #[init(val = 0x9e37_79b9_7f4a_7c15)]
    dice: u64,
    sheets: [Option<(Rid, i32, i32, i32)>; 4], // each with the size of a cell and where they begin
    white: Option<(Rid, Rect2)>,
}

#[godot_api]
impl RustSwarm {
    /// The effect sheet a kind of particle is drawn from, and how big its cells are.
    #[func]
    fn sheet(&mut self, kind: GString, sheet: Rid, cell: i64, x: i64, y: i64) {
        if let Some(k) = NAMES[..4].iter().position(|n| *n == kind.to_string()) {
            self.sheets[k] = Some((sheet, cell as i32, x as i32, y as i32));
        }
    }

    /// A white spot on the sheet of the fight, or none.
    #[func]
    fn white(&mut self, sheet: Rid, spot: Rect2) {
        self.white = sheet.is_valid().then_some((sheet, spot));
    }

    #[func]
    fn many(&self) -> i64 {
        self.all.len() as i64
    }

    #[func]
    fn limit(&mut self, most: i64) {
        self.most = most;
    }

    #[func]
    fn clear(&mut self) {
        self.all.clear();
    }

    /// One particle, `o` as `_part` takes it. False if it does not know the kind.
    #[func]
    fn add(&mut self, kind: GString, p: Vector2, v: Vector2, life: f64, o: VarDictionary) -> bool {
        let Some(k) = NAMES[..DRAWN].iter().position(|n| *n == kind.to_string()) else { return false };
        if self.all.len() as i64 >= self.most {
            return true;
        }
        let num = |key: &str, or: f64| o.get(key).map_or(or, |x| crate::paint::number(&x));
        let col = o.get("col").and_then(|c| c.try_to::<Color>().ok());
        let turn = self.chance() * TAU;
        let speck = Speck {
            k,
            p: of(p),
            v: of(v),
            t: 0.0,
            life,
            s: num("s", 1.0) as i64,
            g: num("g", 0.0),
            drag: num("drag", 2.0),
            seed: (self.roll() % 997) as i64,
            rot: num("rot", turn),
            spin: num("spin", 0.0),
            delay: num("delay", 0.0),
            max: num("max", 3.0),
            col: col.unwrap_or(Color::WHITE),
            col2: o.get("col2").and_then(|c| c.try_to::<Color>().ok()).or(col).unwrap_or(Color::WHITE),
        };
        self.all.push(speck);
        true
    }

    /// Flair.dust, with the row of its colour.
    #[func]
    fn dust(&mut self, p: Vector2, row: i64, n: i64, speed: f64, o: VarDictionary) {
        self.throw(of(p), row, n, speed, spray(SPRAY, &o));
    }

    /// Flair.puffs, with the row of its colour.
    #[func]
    fn puffs(&mut self, p: Vector2, row: i64, n: i64, speed: f64, small: bool, o: VarDictionary) {
        self.cloud(of(p), row, n, speed, small, Spray { g: CLOUD.g, drag: CLOUD.drag, ..spray(CLOUD, &o) });
    }

    /// Attacks._advance
    #[func]
    fn advance(&mut self, dt: f64) {
        self.all.retain_mut(|q| {
            if q.delay > 0.0 {
                q.delay -= dt;
                return true;
            }
            let t = q.t + dt;
            if t >= q.life {
                return false;
            }
            q.t = t;
            q.v.y = (q.v.y as f64 + q.g * dt) as f32;
            q.v = q.v.mul((-q.drag * dt).exp());
            q.p = q.p + q.v.mul(dt);
            q.rot += q.spin * dt;
            if q.k == 5 || q.k == 6 {
                q.p = q.p + v2((t * 31.0 + q.seed as f64).sin(), (t * 27.0 + q.seed as f64 * 1.7).cos()).mul(55.0).mul(dt);
            }
            true
        });
    }

    /// One of three layers: clouds, fire, and all that is bright.
    #[func]
    fn draw(&self, ci: Rid, layer: i64, step: f64, view: Rect2) {
        let mut b = Brush { rs: RenderingServer::singleton(), ci, step, white: self.white };
        for q in &self.all {
            let own = match q.k {
                PUFF | PUFF_S => 0,
                CURL | 5 => 1,
                _ => 2,
            };
            if own == layer && q.delay <= 0.0 && view.contains_point(Vector2::new(q.p.x, q.p.y)) {
                self.speck(&mut b, q);
            }
        }
    }

    /// The two strands of Flair._heal_beam, from the row of dust that has their colour.
    #[func]
    fn strands(&self, ci: Rid, a: Vector2, b: Vector2, row: i64, time: f64, step: f64) {
        let mut brush = Brush { rs: RenderingServer::singleton(), ci, step, white: self.white };
        let (a, d) = (of(a), of(b) - of(a));
        let long = d.length();
        let n = V2 { x: d.y, y: -d.x }.normalized();
        let steps = ((long / 9.0) as i64).max(4);
        for i in 0..steps {
            let k = ((i as f64 + time * 9.0) / steps as f64) % 1.0;
            let w = (k * PI).sin() * T * 3.5;
            for side in [-1.0, 1.0] {
                let ph = k * long * 0.055 - time * 7.0;
                let at = a + d.mul(k) + n.mul(ph.sin()).mul(side).mul(w);
                self.cell(&mut brush, DUST, at, ((i % 3) * 3 + (ph.cos() * side <= 0.0) as i64) as i32, row as i32, false);
            }
        }
    }

    /// All of them as the scripts have theirs, for whoever compares.
    #[func]
    fn list(&self) -> VarArray {
        let one = |q: &Speck| {
            vdict! { "k": NAMES[q.k], "p": Vector2::new(q.p.x, q.p.y), "v": Vector2::new(q.v.x, q.v.y), "t": q.t, "life": q.life, "s": q.s, "g": q.g, "drag": q.drag, "seed": q.seed, "rot": q.rot, "spin": q.spin,
            "delay": q.delay, "max": q.max, "col": q.col, "col2": q.col2 }
        };
        self.all.iter().map(|q| one(q).to_variant()).collect()
    }
}

fn spray(or: Spray, o: &VarDictionary) -> Spray {
    let num = |key: &str, or: f64| o.get(key).map_or(or, |x| crate::paint::number(&x));
    if o.is_empty() {
        return or;
    }
    Spray {
        dir: num("dir", or.dir),
        cone: num("cone", or.cone),
        wide: num("wide", or.wide),
        lift: num("lift", or.lift),
        life: num("life", or.life),
        s: num("s", or.s as f64) as i64,
        g: num("g", or.g),
        drag: num("drag", or.drag),
        delay: num("delay", or.delay),
    }
}

/// Attacks._fire_col
fn ramp(cols: &[(f64, f64, f64, f64)], k: f64) -> Color {
    let f = k.clamp(0.0, 0.999) * (cols.len() - 1) as f64;
    let c = |i: usize| rgba(cols[i].0, cols[i].1, cols[i].2, cols[i].3);
    crate::paint::blend(c(f as usize), c(f as usize + 1), f - (f as usize) as f64)
}

fn faded(c: Color, a: f64) -> Color {
    Color { a: a as f32, ..c }
}

impl RustSwarm {
    pub fn roll(&mut self) -> u64 {
        self.dice ^= self.dice << 13;
        self.dice ^= self.dice >> 7;
        self.dice ^= self.dice << 17;
        self.dice >> 16
    }

    /// randf()
    pub fn chance(&mut self) -> f64 {
        (self.roll() & 0xffff_ffff) as f64 / 4294967296.0
    }

    /// randf_range()
    pub fn between(&mut self, a: f64, b: f64) -> f64 {
        a + (b - a) * self.chance()
    }

    /// Attacks._room
    pub fn room(&self) -> f64 {
        (1.0 - self.all.len() as f64 / self.most as f64).clamp(0.0, 1.0) * 1.4
    }

    pub fn throw(&mut self, p: V2, row: i64, n: i64, speed: f64, o: Spray) {
        let many = (n as f64 * minf(1.0, self.room())).ceil() as i64;
        for _ in 0..many {
            if self.all.len() as i64 >= self.most {
                return;
            }
            let a = o.dir + self.between(-0.5, 0.5) * o.cone;
            let at = p + v2(self.between(-1.0, 1.0), self.between(-1.0, 1.0)).mul(o.wide);
            let v = V2::from_angle(a).mul(speed).mul(self.between(0.25, 1.0)) + v2(0.0, o.lift);
            let speck = Speck {
                k: DUST, p: at, v, t: 0.0, life: o.life * self.between(0.6, 1.2), s: o.s + (self.chance() < 0.4) as i64, g: o.g, drag: o.drag, seed: (self.roll() % 997) as i64, rot: row as f64, spin: 0.0, delay: o.delay,
                max: 3.0, col: Color::WHITE, col2: Color::WHITE,
            };
            self.all.push(speck);
        }
    }

    pub fn cloud(&mut self, p: V2, row: i64, n: i64, speed: f64, small: bool, o: Spray) {
        for _ in 0..n {
            if self.all.len() as i64 >= self.most {
                return;
            }
            let at = p + v2(self.between(-1.0, 1.0), self.between(-1.0, 1.0)).mul(o.wide);
            let v = V2::from_angle(o.dir + self.between(-0.5, 0.5) * o.cone).mul(speed).mul(self.between(0.4, 1.0));
            let speck = Speck {
                k: if small { PUFF_S } else { PUFF }, p: at, v, t: 0.0, life: o.life * self.between(0.75, 1.2), s: 1, g: o.g, drag: o.drag, seed: (self.roll() % 997) as i64, rot: (row * 3 + (self.roll() % 3) as i64) as f64,
                spin: 0.0, delay: o.delay, max: 3.0, col: Color::WHITE, col2: Color::WHITE,
            };
            self.all.push(speck);
        }
    }

    /// A cell of its sheet: Rich.fx
    fn cell(&self, b: &mut Brush, k: usize, p: V2, col: i32, row: i32, flip: bool) {
        let Some((sheet, c, x, y)) = self.sheets[k] else { return };
        let side = v2(c as f64, c as f64).mul(T);
        let from = crate::paint::snap(p - side.div(2.0), b.step);
        let size = Vector2::new(if flip { -side.x } else { side.x }, side.y);
        b.cut(Rect2::new(Vector2::new(from.x, from.y), size), sheet, Rect2::new(Vector2::new((x + col * c) as f32, (y + row * c) as f32), Vector2::new(c as f32, c as f32)), Color::WHITE);
    }

    /// Flair.draw, for dust, and _draw_part
    fn speck(&self, b: &mut Brush, q: &Speck) {
        let near = minf(0.999, q.t / q.life);
        let fin = q.t / q.life;
        let fout = 1.0 - fin;
        let unit = |x: f64, y: f64| v2(x, y).mul(T);
        match q.k {
            DUST => {
                let shape = (q.seed % 3) * 3 + (q.s + (near * (3 - q.s) as f64) as i64).min(2);
                self.cell(b, q.k, q.p, shape as i32, q.rot as i32, false);
            }
            PUFF | PUFF_S => self.cell(b, q.k, q.p, (near * 6.0) as i32, q.rot as i32, false),
            CURL => self.cell(b, q.k, q.p, (near * 6.0) as i32, q.rot as i32, q.seed % 2 == 0),
            4 => {
                let fire = |k: f64| {
                    let c = |h: u32| (((h >> 16) & 255) as f64 / 255.0, ((h >> 8) & 255) as f64 / 255.0, (h & 255) as f64 / 255.0, 1.0);
                    ramp(&[c(0xfffbe6), c(0xffe07a), c(0xffb347), c(0xf2702a), c(0xd9401e), c(0x8c2a1e), (0.32, 0.27, 0.27, 0.75), (0.45, 0.42, 0.42, 0.0)], k)
                };
                b.dot(q.p, if fin < 0.5 { 2 } else { 1 }, fire(0.1 + fin * 0.6));
                b.dot(q.p + v2(0.0, -T * 1.5), 1, fire(fin * 0.5));
            }
            5 | 6 => {
                let n = (1.0 + (q.max - 1.0) * minf(1.0, fin * 1.6)).round() as i64;
                b.dot(q.p, n.max(1), ramp(if q.k == 5 { &ICE } else { &SPORE }, fin));
            }
            7 => {
                let a = minf(1.0, fout * 2.0);
                b.dot(q.p, 1, rgba(1.0, 1.0, 1.0, a));
                if fin < 0.6 {
                    let a = a as f32 as f64;
                    for d in [unit(1.0, 0.0), unit(-1.0, 0.0), unit(0.0, 1.0), unit(0.0, -1.0)] {
                        b.dot(q.p + d, 1, rgba(0.6, 0.85, 1.0, a));
                    }
                }
            }
            8 => {
                let a = minf(1.0, fout * 2.5);
                let s = if fin < 0.2 { 1 } else { 2 };
                b.dot(q.p, 1, rgba(1.0, 1.0, 1.0, a));
                for (x, y) in [(-1.0, 0.0), (1.0, 0.0), (0.0, -1.0), (0.0, 1.0)] {
                    for j in 1..=s {
                        b.dot(q.p + unit(x, y).mul(j as f64), 1, rgba(0.62, 0.86, 1.0, a));
                    }
                }
                if s > 1 {
                    for (x, y) in [(1.0, 1.0), (-1.0, 1.0), (1.0, -1.0), (-1.0, -1.0)] {
                        b.dot(q.p + unit(x, y), 1, rgba(0.85, 0.95, 1.0, a * 0.8));
                    }
                }
            }
            9 => b.line(q.p - q.v.mul(0.03), q.p, crate::paint::blend(q.col, q.col2, fin), 1),
            10 => b.dot(q.p, q.s, faded(q.col, q.col.a as f64 * fout)),
            11 => b.dot(q.p, q.s, faded(q.col, minf(1.0, fout * 2.0))),
            12 | 13 => b.dot(q.p, 1, faded(q.col, minf(1.0, fout * 2.5))),
            14 => {
                let a = V2::from_angle(q.rot).mul(T).mul(1.5);
                b.line(q.p - a, q.p + a, faded(q.col, minf(1.0, fout * 2.5)), 1);
            }
            15 => {
                let a = V2::from_angle(q.rot);
                b.line(q.p - a.mul(T).mul(3.0), q.p - a.mul(T), Color::from_rgba8(0x6b, 0x4a, 0x32, 255), 1);
                b.dot(q.p, 1, q.col);
            }
            16 => {
                let a = V2::from_angle(q.rot).mul(T).mul(0.7);
                let col = faded(q.col, minf(1.0, fout * 2.0));
                b.dot(q.p + a, 1, col);
                b.dot(q.p - a, 1, col);
            }
            17 => {
                let a = V2::from_angle(q.rot).mul(T);
                b.line(q.p - a, q.p + a, faded(q.col, minf(1.0, fout * 2.0)), 1);
            }
            18 => {
                let a = minf(1.0, fout * 2.0) * minf(1.0, fin * 8.0);
                b.dot(q.p, 1, rgba(1.0, 1.0, 1.0, a));
                for (x, y) in [(-1.0, 0.0), (1.0, 0.0), (0.0, -1.0), (0.0, 1.0)] {
                    b.dot(q.p + unit(x, y), 1, faded(q.col, a));
                }
            }
            19 => b.dot(q.p, 1, faded(q.col, maxf(0.0, fout))),
            _ => {}
        }
    }
}
