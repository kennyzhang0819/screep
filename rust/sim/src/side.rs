//! One town of a fight: its bodies, and the other side's as this one has them. The functions have the names of those in
//! sim/clash_side.gd, sim/mission.gd and sim/squad.gd they are ported from, and run in the same order.
use crate::data::{Data, Kind, Role, Town};
use crate::godot::Rng;
use crate::land::Land;
use crate::rules::{self as R, DT};
use crate::v2::*;

const INF: f64 = f64::INFINITY;
/// Nobody, as a target.
pub const NONE: i32 = -1;

#[derive(Clone, Copy, PartialEq, Debug)]
pub enum Order {
    Stop,
    March, // attack_move
}

#[derive(Clone, Debug)]
struct Round {
    pts: Vec<V2>,
    i: usize,
    until: i64,
}

#[derive(Clone, Debug)]
struct Trail {
    to: V2,
    pts: Vec<V2>,
    i: usize,
    seen: i64,
}

/// A body of ours. Its place in `Side::all` never changes; `target` and `locked` are places in the other side's.
#[derive(Clone, Debug)]
pub struct Unit {
    pub id: i64,
    pub kind: usize,
    pub rank: i64,
    pub plot: usize,
    pub pos: V2,
    pub was: V2,
    pub last: V2,
    pub hp: f64,
    pub max_hp: f64,
    pub cd: f64,
    pub aim: f64,
    pub face: f64,
    pub walking: bool,
    pub target: i32,
    pub stuck: f64,
    pub still: f64,
    pub push: f64,
    pub wind: f64,
    pub bark: f64,
    pub max_bark: f64,
    pub bark_t: f64,
    pub lock: f64,
    pub locked: i32,
    pub order: Order,
    pub order_at: V2,
    pub sore: i64, // the tick it was last hurt, -1 for never
    power: f64,    // rank_power
    more: f64,     // boon.dmg
    trod: V2,
    best: f64,
    since: f64,
    left: f64,
    returning: bool,
    round: Option<Round>,
    trail: Option<Trail>,
}

/// One of the other side's bodies as this side has it.
#[derive(Clone, Debug)]
pub struct Shade {
    pub pos: V2,
    pub hp: f64,
    pub slow: f64,
    pub slow_t: f64,
    pub biting: bool,
    pub kind: usize,
    known: bool, // in _ids
}

#[derive(Clone, Debug)]
pub struct Shot {
    pub kind: usize,
    pub pos: V2,
    pub from: V2,
    pub to: V2,
    pub target: i32,
    pub by: i64,
    pub dmg: f64,
    pub t: f64,
    pub flight: f64,
    pub bounce: i64,
    pub hop: bool,
    been: Vec<i32>,
}

/// What happened, for whoever draws it. Places in the other side's bodies are already ids.
#[derive(Clone, Debug)]
pub enum Event {
    Strike { id: i64, target: i64, kind: usize, pos: V2, dir: f64 },
    Shoot { id: i64, kind: usize, pos: V2, dir: f64 },
    Line { id: i64, kind: usize, pos: V2, to: V2, dir: f64, width: f64 },
    Hit { kind: usize, pos: V2, dir: f64 },
    Down { id: i64, kind: usize, pos: V2 },
}

/// The bodies near each other, by cell of the land, in lists that keep the order they were filled in.
#[derive(Default)]
struct Chains {
    first: Vec<i32>,
    last: Vec<i32>,
    next: Vec<i32>,
}

impl Chains {
    fn clear(&mut self, cells: usize, n: usize) {
        for (v, n) in [(&mut self.first, cells), (&mut self.last, cells), (&mut self.next, n)] {
            v.clear();
            v.resize(n, -1);
        }
    }
    fn put(&mut self, k: usize, i: usize) {
        if self.first[k] < 0 {
            self.first[k] = i as i32;
        } else {
            self.next[self.last[k] as usize] = i as i32;
        }
        self.last[k] = i as i32;
    }
}

/// Kept from tick to tick only so that nothing is allocated anew.
#[derive(Default)]
struct Scratch {
    pos: Vec<V2>,
    rad: Vec<f32>,
    push: Vec<f32>,
    side: Vec<u8>,
    doze: Vec<bool>,
    cross: Vec<f32>,
    cap: Vec<f32>,
    sent: Vec<u8>,
    span: Vec<i32>,
    cell: Vec<i32>,
    moved: Vec<V2>,
    left_out: Vec<i32>,
    heads: Chains,
    heads_up: Chains,
    at: Vec<V2>,
    wide: Vec<f64>,
    mine: Vec<i32>,
    stop: Chains,
    foes: Chains,
    spots: Vec<(V2, f64)>,
}

pub struct Side {
    pub seat: usize,
    pub ahead: V2,
    pub all: Vec<Unit>,
    pub units: Vec<usize>, // who is there, in order
    pub shades: Vec<Shade>,
    pub bugs: Vec<usize>, // whom of the others we see, in order
    pub shots: Vec<Shot>,
    pub events: Vec<Event>,
    pub record: bool, // whether events are kept
    pub rng: Rng,
    pub tick: i64,
    pub marching: bool,
    pub whole: f64,
    /// Something the port has no rule for came up: the fight is no result.
    pub astray: Option<String>,
    pace: f64,
    routed: (i64, bool), // the tick it was last looked at, and what was seen
    bucket: Chains,
    s: Scratch,
}

fn stat_dmg(u: &Unit, k: &Kind) -> f64 {
    k.dmg * (u.power * (1.0 + 0.0 + 0.0 + u.more) * R::ALLY_POWER)
}

impl Side {
    pub fn new(seat: usize, game_seed: u64) -> Side {
        Side {
            seat,
            ahead: V2 { x: if seat == 0 { 1.0 } else { -1.0 }, y: 0.0 },
            all: vec![],
            units: vec![],
            shades: vec![],
            bugs: vec![],
            shots: vec![],
            events: vec![],
            record: false,
            rng: Rng::new(game_seed.wrapping_mul(2).wrapping_add(seat as u64)),
            tick: 0,
            marching: true,
            whole: 0.0,
            astray: None,
            pace: INF,
            routed: (-1, false),
            bucket: Chains::default(),
            s: Scratch::default(),
        }
    }

    pub fn id_of(seat: usize, i: i32) -> i64 {
        if i < 0 {
            -1
        } else {
            2 + seat as i64 * R::IDS as i64 + i as i64
        }
    }

    fn spot(&self, land: &Land, x: f64, y: f64) -> V2 {
        v2(if self.seat == 0 { x } else { land.w as f64 - x }, y)
    }

    // --- setting down ---

    pub fn settle_in(&mut self, d: &Data, land: &Land, town: &Town, against: &Town) {
        for h in &town.houses {
            self.send(d, land, town, against, h.plot);
        }
        for &i in &self.units {
            let u = &self.all[i];
            self.whole += u.max_hp;
            self.pace = minf(self.pace, d.kinds[u.kind].speed);
        }
    }

    fn send(&mut self, d: &Data, land: &Land, town: &Town, against: &Town, i: usize) {
        let (rows, cols) = (R::ROWS as usize, R::COLS as usize);
        let h = town.at(i).unwrap();
        let house = &d.houses[&h.kind];
        let k = &d.kinds[h.makes];
        let mut n = house.units * (R::LEVEL_UNITS as i64).pow((h.level - 1) as u32);
        let brood = town.who.brood.filter(|_| k.light);
        if let Some((units, _)) = brood {
            n = (n as f64 * units).round() as i64;
        }
        let y = R::MIDDLE + ((i % rows) as f64 - 1.5) * R::PLOT;
        let mut at = self.spot(land, R::EDGE + ((i / rows) as f64 + 0.5) * R::PLOT, y);
        if town.who.digs && i / rows == 0 && !against.houses.is_empty() {
            at = v2(if self.seat == 1 { R::DUG } else { land.w as f64 - R::DUG }, at.y as f64);
        }
        let apart = minf(k.r * R::APART, maxf(0.0, R::PLOT / 2.0 - k.r) / maxf(1.0, (n - 1) as f64).sqrt());
        let full = (0..rows).all(|r| town.at(i / rows * rows + r).is_some()) || (0..cols).all(|c| town.at(c * rows + i % rows).is_some());
        let more = town.who.line.filter(|_| full).unwrap_or(0.0);
        // Whoever comes from no house of his own is as strong as ever.
        let power = d.houses.get(&k.name).map_or(1.0, |h| h.might) * R::LEVEL_MULT.powf((h.level - 1) as f64);
        for j in 0..n {
            let off = V2::from_angle(j as f64 * 2.4).mul(apart).mul((j as f64).sqrt());
            let to = land.room_point(at + V2 { x: off.x * self.ahead.x, y: off.y });
            // Where it would have been dropped does not matter, but that it was thrown for does.
            let spot = to + V2 { x: self.rng.randf_range(-0.6, 0.6), y: self.rng.randf_range(-0.6, 0.6) };
            let hp = k.hp * (power * (1.0 + 0.0)) * brood.map_or(1.0, |b| b.1);
            let bark = k.bark * power;
            self.units.push(self.all.len());
            self.all.push(Unit {
                id: Side::id_of(self.seat, self.all.len() as i32),
                kind: h.makes,
                rank: h.level,
                plot: i,
                pos: to,
                was: to,
                last: to,
                trod: to,
                hp,
                max_hp: hp,
                cd: 0.0,
                aim: self.ahead.angle(),
                face: self.ahead.angle(),
                walking: false,
                target: NONE,
                stuck: 0.0,
                still: 0.0,
                push: 1.0,
                wind: 0.0,
                bark,
                max_bark: bark,
                bark_t: 0.0,
                lock: 0.0,
                locked: NONE,
                order: Order::Stop,
                order_at: spot,
                sore: -1,
                power,
                more,
                best: INF,
                since: 0.0,
                left: INF,
                returning: false,
                round: None,
                trail: None,
            });
        }
    }

    // --- the other side, as this one has it ---

    pub fn watch(&mut self, other: &Side) {
        self.bugs.clear();
        for &i in &other.units {
            let x = &other.all[i];
            if self.shades.len() <= i {
                self.shades.push(Shade { pos: x.pos, hp: x.hp, slow: 0.0, slow_t: 0.0, biting: true, kind: x.kind, known: true });
            }
            let b = &mut self.shades[i];
            b.pos = x.pos;
            b.hp = x.hp;
            b.biting = !x.walking;
            b.known = true;
            self.bugs.push(i);
        }
    }

    /// Whether `i` can still be looked up: `find()` gives nothing for whoever is gone.
    fn known(&self, i: i32) -> bool {
        i >= 0 && self.shades[i as usize].known
    }

    pub fn fill_buckets(&mut self, land: &Land) {
        self.bucket.clear((land.w * land.h) as usize, self.shades.len());
        for &i in &self.bugs {
            let at = self.shades[i].pos;
            if at.x >= 0.0 && at.y >= 0.0 && at.x < land.w as f32 && at.y < land.h as f32 {
                self.bucket.put((at.x as i32 + at.y as i32 * land.w) as usize, i);
            }
        }
    }

    pub fn wear_off(&mut self) {
        for b in &mut self.shades {
            b.slow_t -= DT;
        }
    }

    /// The other side's bodies whose edge is within `r` of `at`. In which order depends on how wide the search is, and matters.
    fn near(&self, d: &Data, land: &Land, at: V2, r: f64, mut each: impl FnMut(usize, &Shade)) {
        let m = ONE.mul(r + 1.0);
        let (lo, hi) = ((at - m).floor(), (at + m).floor());
        let (x0, y0, x1, y1) = (lo.x.max(0), lo.y.max(0), hi.x.min(land.w - 1), hi.y.min(land.h - 1));
        let mut look = |i: usize| {
            let b = &self.shades[i];
            if b.hp > 0.0 && b.pos.distance_to(at) <= r + d.kinds[b.kind].r {
                each(i, b);
            }
        };
        if (x1 - x0 + 1) as i64 * (y1 - y0 + 1) as i64 > self.bugs.len() as i64 {
            self.bugs.iter().for_each(|&i| look(i));
            return;
        }
        for y in y0..=y1 {
            for k in (y * land.w + x0)..=(y * land.w + x1) {
                let mut i = self.bucket.first[k as usize];
                while i >= 0 {
                    look(i as usize);
                    i = self.bucket.next[i as usize];
                }
            }
        }
    }

    // --- what units do by themselves ---

    /// Auto.act: whoever stands idle sets out again.
    pub fn act_by_themselves(&mut self, d: &Data, land: &Land, other: &mut Side) {
        for n in 0..self.units.len() {
            let u = &self.all[self.units[n]];
            if (self.tick + u.id) % R::THINK as i64 != 0 || u.hp <= 0.0 {
                continue;
            }
            let air = d.kinds[u.kind].air;
            let c = u.pos.floor();
            let own = (if self.seat == 0 { c.x } else { land.w - 1 - c.x }) < d.line as i32;
            if !air && own && (self.tick + u.id) % (R::THINK as i64 * 6) == 0 && !land.open(c) {
                self.astray = Some(format!("{} stands in the rock at {:?}", u.id, u.pos));
            }
            if u.order == Order::Stop {
                let at = self.goal(d, land, u, other);
                let at = if air { at } else { land.room_point(at) };
                let u = &mut self.all[self.units[n]];
                u.trail = None;
                u.round = None;
                u.order = Order::March;
                u.order_at = at;
                u.stuck = 0.0;
                u.best = INF;
                u.since = 0.0;
            }
        }
    }

    fn goal(&self, d: &Data, land: &Land, u: &Unit, other: &mut Side) -> V2 {
        if self.marching {
            return v2(land.w as f64 / 2.0, u.pos.y as f64);
        }
        let k = &d.kinds[u.kind];
        let mut best = self.spot_of_theirs(land);
        let mut least = INF;
        for &i in &self.bugs {
            let b = &self.shades[i];
            let far = b.pos.distance_squared_to(u.pos) + if k.can_hit(d.kinds[b.kind].air) || other.routed() { 0.0 } else { 1e6 };
            if far < least {
                least = far;
                best = b.pos;
            }
        }
        if least >= 1e6 {
            // Nobody in sight whom it can hit: it goes and looks for those who hide.
            for &i in &other.units {
                let x = &other.all[i];
                let far = x.pos.distance_squared_to(u.pos);
                if far < least && k.can_hit(d.kinds[x.kind].air) {
                    least = far;
                    best = x.pos;
                }
            }
        }
        best
    }

    /// Where the other side's base would stand.
    fn spot_of_theirs(&self, land: &Land) -> V2 {
        v2(if self.seat == 0 { land.w as f64 - 2.0 } else { 2.0 }, 9.5)
    }

    pub fn passives(&mut self, d: &Data) {
        for &i in &self.units {
            let u = &mut self.all[i];
            if u.max_bark > 0.0 {
                u.bark_t += DT;
                if u.bark < u.max_bark {
                    let rate = if u.bark_t >= R::BARK_DELAY { R::BARK_RATE } else { 0.0 };
                    u.bark = minf(u.max_bark, u.bark + u.max_bark * rate * DT);
                }
            }
            if let Some(regen) = d.kinds[u.kind].regen {
                if u.hp < u.max_hp {
                    u.hp = minf(u.max_hp, u.hp + regen * DT);
                }
            }
        }
    }

    // --- moving and fighting ---

    pub fn move_units(&mut self, d: &Data, land: &mut Land, other: &mut Side) {
        if self.marching {
            self.marching = !self.units.iter().any(|&i| {
                let u = &self.all[i];
                u.target != NONE || u.hp < u.max_hp || (u.pos.x as f64 - land.w as f64 / 2.0) * self.ahead.x as f64 > -0.5
            });
        }
        for n in 0..self.units.len() {
            self.move_unit(d, land, other, self.units[n]);
        }
        for n in 0..self.units.len() {
            let i = self.units[n];
            if self.all[i].walking && d.kinds[self.all[i].kind].mobile {
                self.fire_walking(d, land, other, i);
            }
            let u = &mut self.all[i];
            u.face = rotate_toward(u.face, u.aim, R::TURN * DT);
        }
    }

    fn move_unit(&mut self, d: &Data, land: &mut Land, other: &mut Side, i: usize) {
        let k = &d.kinds[self.all[i].kind];
        let u = &mut self.all[i];
        u.cd -= DT;
        u.walking = false;
        u.push = 1.0;
        let foe = self.unit_target(d, land, other, i, k);
        if let Some(f) = foe {
            let b = &self.shades[f];
            let (at, wide) = (b.pos, d.kinds[b.kind].r);
            let u = &mut self.all[i];
            let gap = u.pos.distance_to(at) - k.r - wide;
            u.aim = (at - u.pos).angle();
            if gap <= k.range + 0.0 {
                u.push = 0.0;
                self.attack(d, land, other, i, k, f);
                return;
            }
            u.wind = 0.0;
            u.push = 0.15;
            u.walking = true;
            self.walk(d, land, other, i, k, at, true);
            return;
        }
        let u = &mut self.all[i];
        u.wind = 0.0;
        if u.order == Order::Stop {
            let off = u.pos.distance_to(u.order_at);
            if !u.returning && off <= R::SETTLE {
                u.order_at = u.pos;
            }
            u.returning = off > 0.25 && (u.returning || off > R::SETTLE);
        }
        if u.pos.distance_to(u.order_at) > 0.25 {
            let before = u.pos;
            let to = u.order_at;
            u.push = if u.order != Order::Stop { 0.15 } else { 0.5 };
            u.walking = true;
            self.walk(d, land, other, i, k, to, false);
            let u = &mut self.all[i];
            u.stuck = if before.distance_to(u.pos) < k.speed * DT * 0.3 { u.stuck + DT } else { 0.0 };
            let left = if u.left == INF { u.pos.distance_to(u.order_at) } else { u.left };
            if left < u.best - 0.05 {
                u.best = left;
                u.since = 0.0;
            } else {
                u.since += DT;
            }
            if u.since > if left < R::JAM { R::GIVE_UP } else { R::JAM * maxf(1.0, k.r / 0.5) } {
                if u.order == Order::Stop {
                    u.order_at = u.pos;
                    u.returning = false;
                    u.since = 0.0;
                } else {
                    u.rest();
                }
                return;
            }
            if u.stuck > 0.35 && u.pos.distance_to(u.order_at) < 0.6 + 0.35 * 1f64.sqrt() {
                if u.order == Order::Stop {
                    u.order_at = u.pos;
                } else {
                    u.rest();
                }
            }
        } else if u.order == Order::March {
            u.rest();
        }
    }

    fn fire_walking(&mut self, d: &Data, land: &Land, other: &mut Side, i: usize) {
        let k = &d.kinds[self.all[i].kind];
        let Some(f) = self.unit_target(d, land, other, i, k) else { return };
        let b = &self.shades[f];
        let u = &mut self.all[i];
        if u.pos.distance_to(b.pos) - k.r - d.kinds[b.kind].r > k.range + 0.0 {
            return;
        }
        let way = u.aim;
        u.aim = (b.pos - u.pos).angle();
        u.wind = windup(k);
        self.attack(d, land, other, i, k, f);
        self.all[i].wind = 0.0;
        self.all[i].aim = way;
    }

    /// Whom a unit fights, by the rules of StarCraft II (sim/clash_side.gd).
    fn unit_target(&mut self, d: &Data, land: &Land, other: &mut Side, i: usize, k: &Kind) -> Option<usize> {
        let u = &self.all[i];
        let span = k.range + k.r;
        let least = 0.0;
        let looks = (self.tick + u.id) % 8 == 0;
        let mut rank = -1;
        let mut foe = None;
        if self.known(u.target) && self.shades[u.target as usize].hp > 0.0 {
            let f = u.target as usize;
            let b = &self.shades[f];
            let wide = d.kinds[b.kind].r;
            let gap = b.pos.distance_to(u.pos);
            if gap >= least && gap <= span + wide {
                if !looks {
                    return Some(f);
                }
                rank = danger(k, &d.kinds[b.kind]);
                foe = Some(f);
            } else if !looks && gap <= maxf(R::SCAN + k.r, span) + wide && gap >= least {
                return Some(f);
            }
        } else if u.target == NONE && (self.tick + u.id) % 2 != 0 {
            return None;
        }
        let sight = if rank < 0 && !self.marching { maxf(R::SCAN + k.r, span) } else { span };
        let at = u.pos;
        let mut best = foe;
        let mut near_by = INF;
        let able = [k.can_hit(false), k.can_hit(true) || other.routed()];
        self.near(d, land, at, sight, |j, b| {
            let e = &d.kinds[b.kind];
            if !able[e.air as usize] {
                return;
            }
            let far = b.pos.distance_to(at);
            let x = danger(k, e);
            if x > rank || x == rank && foe.is_none() && far < near_by {
                rank = x;
                near_by = far;
                best = Some(j);
                foe = None;
            }
        });
        self.all[i].target = best.map_or(NONE, |j| j as i32);
        best
    }

    fn attack(&mut self, d: &Data, land: &Land, other: &mut Side, i: usize, k: &Kind, f: usize) {
        let u = &mut self.all[i];
        if u.cd > 0.0 {
            return;
        }
        u.wind += DT;
        if u.wind < windup(k) {
            return;
        }
        u.wind = 0.0;
        u.cd = 1.0 / k.rate;
        let mut dmg = stat_dmg(u, k);
        if let Some((step, max)) = k.lock {
            u.lock = if u.locked == f as i32 { minf(max, u.lock + step) } else { 0.0 };
            u.locked = f as i32;
            dmg *= 1.0 + u.lock;
        }
        let (id, kind, pos, aim) = (u.id, u.kind, u.pos, u.aim);
        if let Some(width) = k.line {
            let span = k.range + k.r;
            let end = pos + V2::from_angle(aim).mul(span);
            let low = k.ground_only && !other.routed(); // _low
            let mut hit = vec![];
            self.near(d, land, (pos + end).div(2.0), span / 2.0 + 0.5, |j, b| {
                let e = &d.kinds[b.kind];
                if !(low && e.air) && closest_on(b.pos, pos, end).distance_to(b.pos) <= width + e.r {
                    hit.push((j, e.light));
                }
            });
            for (j, light) in hit {
                self.hurt(d, other, j, dmg * k.edge(light));
                self.afflict(j, k.chill);
            }
            self.tell(|| Event::Line { id, kind, pos, to: end, dir: aim, width });
        } else if k.role == Role::Melee {
            let light = d.kinds[self.shades[f].kind].light;
            self.hurt(d, other, f, dmg * k.edge(light));
            let (seat, at) = (1 - self.seat, self.shades[f].pos);
            self.tell(|| Event::Strike { id, target: Side::id_of(seat, f as i32), kind, pos: at, dir: aim });
        } else {
            self.fire(i, k, f, dmg);
            if k.multi > 1 {
                let span = k.range + k.r;
                let mut rest = vec![];
                self.near(d, land, pos, span + 0.5, |j, b| {
                    let e = &d.kinds[b.kind];
                    if j != f && k.can_hit(e.air) && b.pos.distance_to(pos) - e.r <= span {
                        rest.push((b.pos.distance_squared_to(pos), j));
                    }
                });
                rest.sort_by(|a, b| a.partial_cmp(b).unwrap());
                for &(_, j) in rest.iter().take(k.multi - 1) {
                    self.fire(i, k, j, dmg);
                }
            }
            self.tell(|| Event::Shoot { id, kind, pos, dir: aim });
        }
    }

    fn tell(&mut self, what: impl FnOnce() -> Event) {
        if self.record {
            self.events.push(what());
        }
    }

    fn fire(&mut self, i: usize, k: &Kind, f: usize, dmg: f64) {
        let u = &self.all[i];
        let to = self.shades[f].pos;
        self.shots.push(Shot {
            kind: u.kind,
            pos: u.pos,
            from: u.pos,
            to,
            target: f as i32,
            by: u.id,
            dmg,
            t: 0.0,
            flight: maxf(0.2, u.pos.distance_to(to) / R::SHOT_SPEED),
            bounce: k.bounce,
            hop: false,
            been: if k.bounce > 0 { vec![f as i32] } else { vec![] },
        });
    }

    fn afflict(&mut self, j: usize, chill: Option<(f64, f64)>) {
        if let Some((slow, time)) = chill {
            let b = &mut self.shades[j];
            b.slow = maxf(if b.slow_t > 0.0 { b.slow } else { 0.0 }, slow);
            b.slow_t = maxf(b.slow_t, time);
        }
    }

    /// _hurt_bug and, on the other side, _hurt_squad.
    fn hurt(&mut self, d: &Data, other: &mut Side, j: usize, dmg: f64) {
        let x = &mut other.all[j];
        if self.shades[j].hp <= 0.0 || x.hp <= 0.0 {
            return;
        }
        x.sore = other.tick;
        let mut dmg = maxf(1.0, dmg - d.kinds[x.kind].armor - 0.0 - 0.0);
        if x.max_bark > 0.0 {
            x.bark_t = 0.0;
            let soak = minf(x.bark, dmg);
            x.bark -= soak;
            dmg -= soak;
            if dmg <= 0.0 {
                self.shades[j].hp = x.hp;
                return;
            }
        }
        x.hp -= dmg;
        self.shades[j].hp = x.hp;
        if x.hp <= 0.0 {
            let (id, kind, pos) = (x.id, x.kind, x.pos);
            other.tell(|| Event::Down { id, kind, pos });
        }
    }

    pub fn update_shots(&mut self, d: &Data, land: &Land, other: &mut Side) {
        let mut hops = vec![];
        let mut shots = std::mem::take(&mut self.shots);
        shots.retain_mut(|s| {
            s.t += DT;
            let there = self.known(s.target);
            if there {
                s.to = self.shades[s.target as usize].pos;
            }
            let part = minf(1.0, s.t / s.flight);
            s.pos = s.from.lerp(s.to, part);
            if part < 1.0 {
                return true;
            }
            let k = &d.kinds[s.kind];
            if there {
                let f = s.target as usize;
                let light = d.kinds[self.shades[f].kind].light;
                self.hurt(d, other, f, s.dmg * k.edge(light));
                self.afflict(f, k.chill);
                let (kind, pos, dir) = (s.kind, s.to, (s.to - s.from).angle());
                self.tell(|| Event::Hit { kind, pos, dir });
            }
            if s.bounce > 0 {
                let low = k.ground_only && !other.routed();
                let (mut next, mut bd) = (NONE, INF);
                self.near(d, land, s.to, R::BOUNCE_RANGE, |j, b| {
                    let far = b.pos.distance_to(s.to);
                    if !(low && d.kinds[b.kind].air) && far < bd && !s.been.contains(&(j as i32)) {
                        bd = far;
                        next = j as i32;
                    }
                });
                if next != NONE {
                    let mut been = s.been.clone();
                    been.push(next);
                    hops.push(Shot {
                        from: s.to,
                        pos: s.to,
                        to: self.shades[next as usize].pos,
                        target: next,
                        dmg: s.dmg * R::BOUNCE_KEEP,
                        t: 0.0,
                        flight: maxf(0.1, bd / R::SHOT_SPEED),
                        bounce: s.bounce - 1,
                        been,
                        hop: true,
                        kind: s.kind,
                        by: s.by,
                    });
                }
            }
            false
        });
        shots.append(&mut hops);
        self.shots = shots;
    }

    // --- walking ---

    fn walk(&mut self, d: &Data, land: &mut Land, other: &Side, i: usize, k: &Kind, to: V2, chase: bool) {
        let mut speed = if self.marching { minf(k.speed, self.pace) } else { k.speed };
        let b = &other.shades[i];
        speed *= 1.0 * (1.0 - if b.slow_t > 0.0 { b.slow } else { 0.0 });
        if k.air {
            let u = &mut self.all[i];
            let dir = to - u.pos;
            u.pos = u.pos + dir.limit_length(speed * DT);
            if !chase && dir != ZERO {
                u.aim = dir.angle();
            }
            return;
        }
        let to = land.clamp_to_room(to, 0.35);
        let aim = self.waypoint(land, i, to, minf(k.r, R::WALL_R) - 0.03);
        let aim = self.way_round(d, land, i, k, aim, speed);
        let u = &mut self.all[i];
        let dir = aim - u.pos;
        let step = u.pos + dir.limit_length(speed * DT);
        u.pos = land.slide(u.pos, step, k.r);
        if !chase && dir != ZERO {
            u.aim = dir.angle();
        }
    }

    /// lead(): the point itself once it is in sight, else the next corner.
    fn lead(&mut self, land: &mut Land, i: usize, to: V2, r: f64) -> V2 {
        let tick = self.tick;
        let u = &mut self.all[i];
        let mut w = match u.trail.take() {
            Some(w) if !(w.to.distance_squared_to(to) > 1.0 || tick - w.seen > R::TICK_HZ) => w,
            _ => Trail { to, pts: land.trail(u.pos, to, r), i: 0, seen: tick },
        };
        w.seen = tick;
        while w.i < w.pts.len() - 1 && u.pos.distance_squared_to(w.pts[w.i]) < R::NEAR_ENOUGH {
            w.i += 1;
        }
        if (tick + u.id) % R::LOOKS as i64 == 0 {
            if w.i < w.pts.len() - 1 && land.clear_line(u.pos, w.pts[w.i + 1], r) {
                w.i += 1;
            } else if !land.clear_line(u.pos, w.pts[w.i], r) {
                w.pts = land.trail(u.pos, to, r);
                w.i = 0;
            }
        }
        let out = if w.i == w.pts.len() - 1 && w.pts[w.i].distance_squared_to(w.to) < 0.01 { to } else { w.pts[w.i] };
        u.trail = Some(w);
        out
    }

    fn waypoint(&mut self, land: &mut Land, i: usize, to: V2, r: f64) -> V2 {
        let p = self.lead(land, i, to, r);
        let u = &mut self.all[i];
        if p == to {
            u.left = INF;
            return to;
        }
        if u.left == INF {
            u.best = INF;
        }
        let w = u.trail.as_ref().unwrap();
        let mut far = u.pos.distance_to(p);
        for j in w.i + 1..w.pts.len() {
            far += w.pts[j - 1].distance_to(w.pts[j]);
        }
        u.left = far;
        p
    }

    /// Where a walker heads: `aim`, or the next step round those who stand in its way.
    fn way_round(&mut self, d: &Data, land: &Land, i: usize, k: &Kind, aim: V2, speed: f64) -> V2 {
        let tick = self.tick;
        let u = &mut self.all[i];
        u.still = if u.pos.distance_to(u.trod) < speed * DT * 0.3 { u.still + DT } else { minf(u.still, 0.0) };
        u.trod = u.pos;
        if let Some(w) = &mut u.round {
            while w.i < w.pts.len() && u.pos.distance_to(w.pts[w.i]) < if w.i < w.pts.len() - 1 { 0.3 } else { 0.1 } {
                w.i += 1;
            }
            u.best = INF;
            u.since = 0.0;
            if w.i < w.pts.len() && tick < w.until && u.still < 0.4 {
                return w.pts[w.i];
            }
            u.round = None;
            return aim;
        }
        if u.still < 0.1 {
            return aim;
        }
        u.still = -0.5;
        let pts = self.outline(d, land, i, k, aim);
        if pts.is_empty() {
            return aim;
        }
        let until = tick + (pts.len() as f64 * R::STRIDE / speed * R::TICK_HZ as f64 * 2.0) as i64 + R::TICK_HZ;
        let first = pts[0];
        self.all[i].round = Some(Round { pts, i: 0, until });
        first
    }

    /// The shorter way round the solid bodies touching `u` on its way to `aim`, in steps of STRIDE.
    fn outline(&self, d: &Data, land: &Land, i: usize, k: &Kind, aim: V2) -> Vec<V2> {
        let me = self.all[i].pos;
        let mut posts: Vec<(V2, f64)> = vec![];
        let mut first: Option<usize> = None;
        for &j in &self.units {
            let x = &self.all[j];
            let o = &d.kinds[x.kind];
            if j == i || x.push > 0.0 || x.walking || o.air {
                continue;
            }
            let keep = k.r + o.r - R::HUG;
            let gap = me.distance_to(x.pos) - keep;
            if gap < 0.15 && (aim - me).dot(x.pos - me) > 0.0 && first.is_none_or(|f| gap < me.distance_to(posts[f].0) - posts[f].1) {
                first = Some(posts.len());
            }
            posts.push((x.pos, keep));
        }
        let Some(first) = first else { return vec![] };
        let body = minf(k.r, R::WALL_R) - 0.03;
        let mut best = vec![];
        let mut least = INF;
        for turn in [1.0, -1.0] {
            let mut at = first;
            let mut angle = (me - posts[at].0).angle();
            let mut seen = vec![first];
            let mut pts = vec![];
            for _ in 0..R::ROUND_STEPS as usize {
                angle += turn * R::STRIDE / posts[at].1;
                let mut p = posts[at].0 + V2::from_angle(angle).mul(posts[at].1);
                for j in 0..posts.len() {
                    if j != at && p.distance_to(posts[j].0) < posts[j].1 - 0.001 {
                        p = crossing_point(posts[at], posts[j], p);
                        at = j;
                        angle = (p - posts[j].0).angle();
                        if !seen.contains(&j) {
                            seen.push(j);
                        }
                        break;
                    }
                }
                if !land.open(p.floor()) || land.clearance(p, body) < body {
                    break;
                }
                pts.push(p);
                if seen.iter().all(|&s| closest_on(posts[s].0, p, aim).distance_to(posts[s].0) > posts[s].1 - 0.02) {
                    let far = pts.len() as f64 * R::STRIDE + p.distance_to(aim);
                    if far < least {
                        least = far;
                        best = pts;
                    }
                    break;
                }
            }
        }
        best
    }

    // --- bodies ---

    /// From where to where along the land our units reach with their bodies.
    fn span(&self, d: &Data) -> V2 {
        let mut out = V2 { x: f32::INFINITY, y: f32::NEG_INFINITY };
        for &i in &self.units {
            let u = &self.all[i];
            let (x, r) = (u.pos.x as f64, d.kinds[u.kind].r);
            out.x = minf(out.x as f64, x - r) as f32;
            out.y = maxf(out.y as f64, x + r) as f32;
        }
        out
    }

    pub fn collide(&mut self, d: &Data, land: &Land) {
        let front = self.span(d);
        let mut s = std::mem::take(&mut self.s);
        for v in [&mut s.rad, &mut s.push, &mut s.cross, &mut s.cap] {
            v.clear();
        }
        s.pos.clear();
        s.side.clear();
        s.doze.clear();
        s.sent.clear();
        s.left_out.clear();
        let mut gone = 0;
        for &i in &self.bugs {
            let b = &self.shades[i];
            let k = &d.kinds[b.kind];
            if b.pos.x as f64 + k.r < front.x as f64 || b.pos.x as f64 - k.r > front.y as f64 {
                gone += 1;
                continue;
            }
            s.left_out.push(gone);
            s.pos.push(b.pos);
            s.rad.push(k.r as f32);
            s.push.push(1.0);
            s.side.push(if k.air { 3 } else { 0 });
            s.doze.push(true);
            s.cross.push(if b.biting { 0.0 } else { 1.0 });
            s.sent.push(0);
            s.cap.push((k.speed * DT * R::PUSH_SPEED) as f32);
        }
        let foes = s.pos.len();
        for &i in &self.units {
            let u = &self.all[i];
            let k = &d.kinds[u.kind];
            let idle = u.order == Order::Stop;
            s.left_out.push(gone);
            s.pos.push(u.pos);
            s.rad.push(k.r as f32);
            s.push.push(u.push as f32);
            s.side.push(if k.air { 3 } else { 1 });
            s.doze.push(false);
            s.cross.push(if u.walking { 1.0 } else { 0.0 });
            s.sent.push(if idle == u.walking {
                0
            } else if idle {
                2
            } else {
                1
            });
            s.cap.push((k.speed * DT * R::PUSH_SPEED) as f32);
        }
        let n = s.pos.len();
        let cells = (land.w * land.h) as usize;
        let (wide, last, low) = (land.w, land.w - 1, land.h - 1);
        s.heads.clear(cells, n);
        s.heads_up.clear(cells, n);
        s.cell.clear();
        s.span.clear();
        for i in 0..n {
            let c = s.pos[i].floor();
            let k = c.x.clamp(0, last) + c.y.clamp(0, low) * wide;
            s.cell.push(k);
            s.heads.put(k as usize, i);
            if !s.doze[i] {
                s.heads_up.put(k as usize, i);
            }
            let r = s.rad[i] as f64;
            s.span.push(if r <= 0.5 { 1 } else { (r * 2.0).ceil() as i32 });
        }
        s.moved.clear();
        s.moved.resize(n, ZERO);
        for i in 0..n {
            let si = s.side[i];
            let by_far = s.span[i];
            let (cx, cy) = (s.cell[i] % wide, s.cell[i] / wide);
            let pi = s.pos[i];
            let ri = s.rad[i] as f64;
            let heads = if s.doze[i] { &s.heads_up } else { &s.heads };
            for y in (cy - by_far).max(0)..=(cy + by_far).min(low) {
                for k in (y * wide + (cx - by_far).max(0))..=(y * wide + (cx + by_far).min(last)) {
                    let mut then = heads.first[k as usize];
                    while then >= 0 {
                        let j = then as usize;
                        then = heads.next[j];
                        if s.span[j] > by_far || s.span[j] == by_far && j <= i {
                            continue;
                        }
                        let want = ri + s.rad[j] as f64 - R::SLOP;
                        let gap = s.pos[j] - pi;
                        let len2 = gap.length_squared();
                        if len2 >= want * want {
                            continue;
                        }
                        let sj = s.side[j];
                        if si != sj && (si >= 3 || sj >= 3) {
                            continue;
                        }
                        let len = len2.sqrt();
                        let way = if len > 0.0001 {
                            gap.div(len)
                        } else {
                            let place = |i: usize| i as i64 + if i < foes { s.left_out[i] } else { gone } as i64;
                            V2 { x: 1.0, y: 0.0 }.rotated((place(i) * 7 + place(j)) as f64 * 0.7)
                        };
                        let push = way.mul(want - len).mul(R::SEPARATE);
                        let (mut wa, mut wb) = (s.push[i] as f64, s.push[j] as f64);
                        if si + sj == 1 {
                            wa = s.cross[i] as f64;
                            wb = s.cross[j] as f64;
                            if wa + wb <= 0.0 {
                                if si == 0 {
                                    wa = 1.0;
                                } else {
                                    wb = 1.0;
                                }
                            }
                        } else if s.sent[i] + s.sent[j] == 3 && si == sj {
                            let by = if s.sent[i] == 1 { i } else { j };
                            let rest = if by == i { j } else { i };
                            let mut way = V2::from_angle(self.all[self.units[by - foes]].aim).orthogonal();
                            if way.dot(s.pos[rest] - s.pos[by]) < 0.0 {
                                way = -way;
                            }
                            s.moved[rest] += way.mul(want - len);
                            s.moved[by] += (if by == j { push } else { -push }).mul(0.1);
                            continue;
                        }
                        let total = wa + wb;
                        if total <= 0.0 {
                            continue;
                        }
                        s.moved[i] -= push.mul(wa).div(total);
                        s.moved[j] += push.mul(wb).div(total);
                    }
                }
            }
        }
        for i in foes..n {
            let u = &mut self.all[self.units[i - foes]];
            let cap = s.cap[i] as f64;
            let to = s.pos[i] + s.moved[i].limit_length(cap);
            if s.side[i] == 3 {
                u.pos = to;
                continue;
            }
            let r = s.rad[i] as f64;
            if s.moved[i] != ZERO {
                u.pos = land.slide(s.pos[i], to, r);
            }
            let c = u.pos.floor();
            let k = c.x as i64 + c.y as i64 * wide as i64;
            if k < 0 || k >= cells as i64 || land.tight[k as usize] {
                u.pos = land.ease_off(u.pos, r, cap * 0.5);
            }
        }
        self.s = s;
    }

    pub fn keep_in_rooms(&mut self, d: &Data, land: &Land) {
        for &i in &self.units {
            let u = &mut self.all[i];
            if d.kinds[u.kind].air {
                continue;
            }
            u.pos = land.clamp_to_room(u.pos, 0.02);
            if land.open(u.pos.floor()) {
                u.last = u.pos;
            } else {
                u.pos = u.last;
            }
        }
    }

    pub fn solid(&mut self, d: &Data, land: &Land) {
        let mut s = std::mem::take(&mut self.s);
        let cells = (land.w * land.h) as usize;
        let most = self.units.len() + self.bugs.len();
        s.at.clear();
        s.wide.clear();
        s.mine.clear();
        s.stop.clear(cells, most);
        s.foes.clear(cells, most);
        let mut widest = 1.0;
        let place = |p: V2| {
            let c = p.floor();
            (c.x.clamp(0, land.w - 1) + c.y.clamp(0, land.h - 1) * land.w) as usize
        };
        for &i in &self.units {
            let u = &self.all[i];
            let k = &d.kinds[u.kind];
            if k.air {
                s.mine.push(NONE);
                continue;
            }
            let n = s.at.len();
            s.mine.push(n as i32);
            widest = maxf(widest, k.r);
            s.at.push(u.pos);
            s.wide.push(k.r);
            if u.push == 0.0 {
                s.stop.put(place(u.pos), n);
            }
        }
        let front = self.span(d) + v2(-R::ASIDE, R::ASIDE);
        for &i in &self.bugs {
            let b = &self.shades[i];
            let k = &d.kinds[b.kind];
            if k.air {
                continue;
            }
            widest = maxf(widest, k.r);
            if b.pos.x as f64 + k.r < front.x as f64 || b.pos.x as f64 - k.r > front.y as f64 {
                continue;
            }
            let n = s.at.len();
            s.at.push(b.pos);
            s.wide.push(k.r);
            s.stop.put(place(b.pos), n);
            s.foes.put(place(b.pos), n);
        }
        for n in 0..self.units.len() {
            let u = &mut self.all[self.units[n]];
            let me = s.mine[n];
            if me < 0 || u.pos == u.was {
                continue;
            }
            let k = &d.kinds[u.kind];
            let grid = if u.walking { &s.stop } else { &s.foes };
            clear_of(land, u, k, grid, &s.at, &s.wide, me as usize, widest, &mut s.spots);
            if !land.open(u.pos.floor()) {
                u.pos = u.was;
            }
            s.at[me as usize] = u.pos;
        }
        self.s = s;
    }

    // --- the end of a tick ---

    pub fn reap(&mut self) {
        let shades = &mut self.shades;
        self.bugs.retain(|&i| {
            shades[i].known = shades[i].hp > 0.0;
            shades[i].known
        });
        let all = &self.all;
        self.units.retain(|&i| all[i].hp > 0.0);
    }

    pub fn forget(&mut self, other: &Side) {
        for (i, b) in self.shades.iter_mut().enumerate() {
            b.known = b.known && other.all[i].hp > 0.0;
        }
    }

    /// Whether nobody with a weapon is left. It is looked at once a tick, when somebody first asks.
    pub fn routed(&mut self) -> bool {
        if self.routed.0 != self.tick {
            self.routed = (self.tick, !self.stands());
        }
        self.routed.1
    }

    /// Whether anybody here can hurt anything the other side has left.
    pub fn can_harm(&self, d: &Data, other: &mut Side) -> bool {
        let there: Vec<bool> = other.units.iter().map(|&i| &other.all[i]).filter(|x| x.hp > 0.0).map(|x| d.kinds[x.kind].air).collect();
        self.units.iter().any(|&i| {
            let k = &d.kinds[self.all[i].kind];
            other.routed() && !there.is_empty() || there.iter().any(|&air| k.can_hit(air))
        })
    }

    /// Whether anybody is left. All who are ported have a weapon.
    pub fn stands(&self) -> bool {
        self.units.iter().any(|&i| self.all[i].hp > 0.0)
    }

    /// The part of the army's health that is left.
    pub fn share(&self) -> f64 {
        if self.whole > 0.0 {
            self.units.iter().map(|&i| self.all[i].hp).filter(|&hp| hp > 0.0).fold(0.0, |sum, hp| sum + hp) / self.whole
        } else {
            0.0
        }
    }
}

impl Unit {
    /// _next_order with nothing queued: standing idle where it is.
    fn rest(&mut self) {
        self.stuck = 0.0;
        self.best = INF;
        self.since = 0.0;
        self.order = Order::Stop;
        self.order_at = self.pos;
        self.round = None;
    }
}

fn windup(k: &Kind) -> f64 {
    match k.role {
        Role::Melee => R::WINDUP_MELEE,
        Role::Ranged => R::WINDUP_RANGED,
    }
}

/// How much `b` is to be feared by `u`: everybody here is armed, so whoever can hit it.
fn danger(u: &Kind, b: &Kind) -> i32 {
    2 * b.can_hit(u.air) as i32
}

/// Where the circles `a` and `b` cross, the crossing nearer `p`.
fn crossing_point(a: (V2, f64), b: (V2, f64), p: V2) -> V2 {
    let d = b.0 - a.0;
    let len = maxf(d.length(), 0.001);
    let along = (len * len + a.1 * a.1 - b.1 * b.1) / (2.0 * len);
    let off = maxf(0.0, a.1 * a.1 - along * along).sqrt();
    let mid = a.0 + d.div(len).mul(along);
    let side = d.orthogonal().div(len).mul(off);
    if p.distance_squared_to(mid + side) < p.distance_squared_to(mid - side) {
        mid + side
    } else {
        mid - side
    }
}

/// Moves `x` out of the solid bodies in `grid`, or back to where it began the tick if that fails and it was better off there.
#[allow(clippy::too_many_arguments)]
fn clear_of(land: &Land, x: &mut Unit, k: &Kind, grid: &Chains, at: &[V2], wide: &[f64], own: usize, widest: f64, spots: &mut Vec<(V2, f64)>) {
    let r = k.r;
    let me = x.pos;
    let (mx, my) = (me.x as f64, me.y as f64);
    let far = r + widest;
    let most = (far + 0.3) * (far + 0.3);
    let x0 = ((mx - far).floor() as i32).max(0);
    let x1 = ((mx + far).floor() as i32).min(land.w - 1);
    spots.clear();
    for cy in ((my - far).floor() as i32).max(0)..=((my + far).floor() as i32).min(land.h - 1) {
        for c in cy * land.w + x0..=cy * land.w + x1 {
            let mut i = grid.first[c as usize];
            while i >= 0 {
                let n = i as usize;
                let gap = at[n].distance_squared_to(me);
                if gap < most {
                    let keep = r + wide[n] - R::SOLID_SLOP;
                    if gap < (keep + 0.2) * (keep + 0.2) && n != own {
                        spots.push((at[n], keep));
                    }
                }
                i = grid.next[n];
            }
        }
    }
    if spots.is_empty() {
        return;
    }
    let mut p = me;
    for _ in 0..4 {
        let mut moved = false;
        for &(spot, keep) in spots.iter() {
            let d = p - spot;
            let len = d.length();
            if len < keep && len > 0.0001 {
                let to = spot + d.div(len).mul(keep);
                let c = to.floor();
                let n = c.x as i64 + c.y as i64 * land.w as i64;
                p = if n >= 0 && n < land.tight.len() as i64 && !land.tight[n as usize] { to } else { land.slide(p, to, r) };
                moved = true;
            }
        }
        if !moved {
            break;
        }
    }
    let was = x.was;
    p = was + (p - was).limit_length(maxf(me.distance_to(was), 2.0 * k.speed * DT));
    let (mut now, mut before) = (0.0, 0.01);
    for &(spot, keep) in spots.iter() {
        now = maxf(now, keep - p.distance_to(spot));
        before = maxf(before, keep - was.distance_to(spot));
    }
    x.pos = if now <= before { p } else { was };
}
