//! One town of a fight: its bodies, and the other side's as this one has them. The functions have the names of those in
//! sim/clash_side.gd, sim/mission.gd and sim/squad.gd they are ported from, and run in the same order.
use crate::body::*;
use crate::data::{Data, Kind, Post, Role, Town, Who};
use crate::godot::Rng;
use crate::land::Land;
use crate::rules::{self as R, Rules, DT};
use crate::v2::*;

pub const INF: f64 = f64::INFINITY;

/// What a side acts on: the data, the land, and the other side.
pub struct Ctx<'a> {
    pub d: &'a Data,
    pub land: &'a mut Land,
    pub other: &'a mut Side,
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
    refs: Vec<usize>,
    pos: Vec<V2>,
    rad: Vec<f32>,
    push: Vec<f32>,
    side: Vec<u8>, // 0 theirs, 1 ours, 2 a gun or stone, 3 flies, 4 touches nothing, 5 strides
    doze: Vec<bool>,
    cross: Vec<f32>,
    cap: Vec<f32>,
    sent: Vec<u8>,
    rolls: Vec<bool>,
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
    ahead: Chains,
    spots: Vec<(V2, f64)>,
}

pub struct Side {
    pub r: Rules,
    pub seat: usize,
    pub ahead: V2,
    pub who: Who,
    pub all: Vec<Body>,
    pub units: Vec<usize>, // who is there, in order
    pub turrets: Vec<usize>,
    pub shades: Vec<Shade>,
    pub bugs: Vec<usize>, // whom of the others we see, in order
    pub shots: Vec<Shot>,
    pub zones: Vec<Zone>,
    pub husks: Vec<Husk>,
    pub taken: Vec<usize>, // units of ours that fight for the other side for now
    pub asleep: Vec<usize>, // who lies below the land
    pub rising: Vec<Riser>,
    pub began: i64, // units the army began with
    pub lost: i64,  // how many of them are gone
    pub woken: i64,
    pub tier: i64,
    pub points: i64, // what the dead have left for the Mega Beast
    pub all_points: i64,
    pub beast: Option<usize>, // it, once it was called
    pub called: i64, // the tick of that
    new: Option<usize>, // it, in the tick it came up
    pub due: Vec<(i64, i64, i64)>, // a plot, the points of its house, how many units they are shared among
    pub fell: V2, // the places where ours fell, added up
    pub falls: i64,
    pub embers: Option<Vec<(i64, f64, i64)>>, // whom Ember Poppies have marked: his id, how much farther he is reached, and the tick
    pub root: Option<usize>, // the first Heartwood
    pub feeders: Vec<V2>, // where they all stand
    pub like: i64, // how far whoever is added next has grown
    pub events: Vec<Event>,
    pub record: bool, // whether events are kept
    pub rng: Rng,
    pub tick: i64,
    pub marching: bool,
    pub whole: f64,
    /// Something the port has no rule for came up: the fight is no result.
    pub astray: Option<String>,
    pub pace: f64,
    pub sent: i64,
    pub cosy: (f64, i64), // how much sooner eggs come, and the last tick somebody warmed them
    pub upkeep: ((f64, f64), i64), // what somebody does for our structures, and the last tick he did
    pub kills: i64, // of theirs that we saw fall
    serial: i64,
    pub routed: (i64, bool), // the tick it was last looked at, and what was seen
    bucket: Chains,
    s: Scratch,
}

macro_rules! tell {
    ($side:expr, $what:literal $(, $key:literal => $val:expr)* $(,)?) => {
        if $side.record {
            $side.events.push(Event { what: $what, with: vec![$(($key, $val)),*] });
        }
    };
}
pub(crate) use tell;

/// The first id of a side: _next_id is counted up before it is given.
pub fn first_id(seat: usize) -> i64 {
    2 + seat as i64 * R::IDS as i64
}

/// R.even: a whole multiple of `step`.
pub fn even(x: f64, step: f64) -> f64 {
    if x > 0.0 {
        maxf(step, (x / step + 0.5).floor() * step)
    } else {
        0.0
    }
}

impl Side {
    pub fn new(d: &Data, seat: usize, game_seed: u64, who: Who) -> Side {
        Side {
            r: d.rules,
            seat,
            ahead: V2 { x: if seat == 0 { 1.0 } else { -1.0 }, y: 0.0 },
            who,
            all: vec![],
            units: vec![],
            turrets: vec![],
            shades: vec![],
            bugs: vec![],
            shots: vec![],
            zones: vec![],
            husks: vec![],
            taken: vec![],
            asleep: vec![],
            rising: vec![],
            began: 0,
            lost: 0,
            woken: 0,
            points: 0,
            all_points: 0,
            beast: None,
            called: -1,
            new: None,
            due: vec![],
            fell: ZERO,
            falls: 0,
            embers: None,
            root: None,
            feeders: vec![],
            like: -1,
            tier: 1,
            events: vec![],
            record: false,
            rng: Rng::new(game_seed.wrapping_mul(2).wrapping_add(seat as u64)),
            tick: 0,
            marching: true,
            whole: 0.0,
            astray: None,
            pace: INF,
            sent: 0,
            kills: 0,
            upkeep: ((0.0, 0.0), -9),
            cosy: (0.0, -9),
            serial: 0,
            routed: (-1, false),
            bucket: Chains::default(),
            s: Scratch::default(),
        }
    }

    pub fn spot(&self, land: &Land, x: f64, y: f64) -> V2 {
        v2(if self.seat == 0 { x } else { land.w as f64 - x }, y)
    }

    /// A body's stats as it stands, in its mode or out of it.
    pub fn stats<'a>(&self, d: &'a Data, i: usize) -> &'a Kind {
        &d.kinds[stats_of(&d.kinds, &self.all[i])]
    }

    /// The place of one of the other side's bodies by its id: find(), for those who are neither gone nor hidden.
    pub fn find(&self, id: i64) -> Option<usize> {
        let i = id - first_id(1 - self.seat);
        (i >= 0 && (i as usize) < self.shades.len() && self.shades[i as usize].known).then_some(i as usize)
    }

    /// One of our own units by its id: _unit().
    pub fn unit(&self, id: i64) -> Option<usize> {
        let i = id - first_id(self.seat);
        (i >= 0 && (i as usize) < self.all.len() && self.all[i as usize].unit && self.all[i as usize].there).then_some(i as usize)
    }

    pub fn foe_id(&self, j: usize) -> i64 {
        first_id(1 - self.seat) + j as i64
    }

    pub fn add_zone(&mut self, mut z: Zone) {
        self.serial += 1;
        z.serial = self.serial;
        self.zones.push(z);
    }

    // --- setting down ---

    fn new_body(&self, d: &Data, kind: usize, unit: bool, at: V2) -> Body {
        let face = self.ahead.angle();
        Body {
            id: first_id(self.seat) + self.all.len() as i64,
            kind,
            unit,
            there: unit,
            rank: 1,
            plot: -1,
            pos: at,
            was: at,
            last: at,
            trod: at,
            mark: at,
            hp: 0.0,
            max_hp: 0.0,
            cd: 0.0,
            ab: 0.0,
            energy: self.r.ENERGY_START,
            aim: if unit { face } else { 0.0 },
            face: if unit { face } else { 0.0 },
            firing: false,
            walking: false,
            air: d.kinds[kind].air,
            target: NONE,
            stuck: 0.0,
            still: 0.0,
            push: 1.0,
            wind: 0.0,
            bark: 0.0,
            max_bark: 0.0,
            bark_t: 0.0,
            lock: 0.0,
            locked: NONE,
            order: Order::Stop,
            order_at: at,
            order_target: NONE,
            queue: vec![],
            sore: -1,
            power: 1.0,
            bulk: 1.0,
            more: None,
            quick: None,
            grown: -1,
            links: vec![],
            linked: 0.0,
            ember: -2,
            court: 0,
            fed: -1,
            lives: 0,
            taunt_cd: 0.0,
            moded: false,
            mode_to: false,
            shift: 0.0,
            aura_dmg: 0.0,
            aura_rate: 0.0,
            aura_armor: 0.0,
            aura_cut: 0.0,
            aura_charge: 0.0,
            aura_speed: 0.0,
            aura_heal: 0.0,
            stim: 0.0,
            dash: 0.0,
            dash_cd: 0.0,
            out: 0.0,
            ward: 0.0,
            ward_t: 0.0,
            ward_cd: 0.0,
            lay_cd: 0.0,
            veil: 0.0,
            heat: 0.0,
            beam: NONE,
            heal_by: NONE,
            heal_tick: -9,
            mend_by: NONE,
            mend_until: 0,
            expires: None,
            sown: NONE,
            raised: false,
            relit: false,
            gone: false,
            waited: false,
            idle: 0.0,
            holding: NONE,
            hold_t: 0.0,
            aligned: None,
            cloaked: false,
            rest: 0.0,
            rest_hp: None,
            toss_cd: 0.0,
            roll_wait: 0.0,
            jam: 0.0,
            rolled: None,
            sip: 0.0,
            firm: 0.0,
            behind: 0.0,
            waits: vec![],
            busy_to: -1,
            urge: 0,
            sham: None,
            seen: None,
            copied_to: -1,
            warm: 0.0,
            holds: None,
            risen: 0,
            rise_t: 0,
            rise_hp: 0.0,
            lay_t: None,
            laid: 0,
            call_t: None,
            fed_by: NONE,
            fed_tick: -99,
            served: 0,
            scraps: 0,
            sewn: 0,
            size: 1.0,
            tough: 0.0,
            eaten: false,
            mega: false,
            murk: 0.0,
            murk_until: -1,
            drain: 0.0,
            drones: None,
            drone_t: 0.0,
            life: 0.0,
            max_life: 0.0,
            owner: NONE,
            maker: kind,
            haste: 0.0,
            hasty: -1,
            cargo: vec![],
            rides: NONE,
            best: INF,
            since: 0.0,
            left: INF,
            returning: false,
            round: None,
            trail: None,
            veer: 0.0,
        }
    }

    /// _add_unit: somebody new near `at`, `bulk` times as strong as one of his house.
    pub fn add_unit(&mut self, d: &Data, land: &Land, kind: usize, at: V2, rank: i64, bulk: f64) -> usize {
        let (x, y) = (self.rng.randf_range(-0.6, 0.6), self.rng.randf_range(-0.6, 0.6));
        let mut spot = at + V2 { x, y };
        if !land.open(spot.floor()) {
            spot = at;
        }
        let k = &d.kinds[kind];
        if let Some(why) = d.house_unknown(&k.name) {
            self.astray = Some(format!("{} came up, whose house is not ported yet: {why}", k.name));
        }
        let i = self.all.len();
        let mut u = self.new_body(d, kind, true, spot);
        u.rank = rank;
        // Whoever comes from no house of his own is as strong as ever.
        u.power = crate::data::power(&self.r, d.house(&k.name), rank) * bulk;
        u.bulk = bulk;
        let lush = d.grow.lush(self.like);
        u.grown = self.like;
        u.more = Some(lush).filter(|&m| m > 0.0);
        u.max_hp = even((k.hp * (u.power * (1.0 + 0.0)) + 0.0) * (1.0 + lush), self.r.EVEN);
        u.hp = u.max_hp;
        u.max_bark = even(k.bark * u.power * (1.0 + lush), self.r.EVEN);
        u.bark = u.max_bark;
        tell!(self, "join", "id" => Val::Id(u.id), "kind" => Val::Kind(kind), "pos" => Val::At(spot), "rank" => Val::Id(rank));
        self.all.push(u);
        self.units.push(i);
        i
    }

    /// _add_like: one that `of` brings, or that stands in for it, as strong for its kind as he is for his.
    pub fn add_like(&mut self, d: &Data, land: &Land, of: (f64, i64), kind: usize, at: V2, rank: i64) -> usize {
        self.like = of.1;
        let i = self.add_unit(d, land, kind, at, rank, of.0);
        self.like = -1;
        i
    }

    /// A gun or a stone.
    pub fn add_turret(&mut self, d: &Data, kind: usize, at: V2, hp: f64, life: f64) -> usize {
        let mut t = self.new_body(d, kind, false, at);
        (t.hp, t.max_hp, t.life, t.max_life) = (hp, hp, life, life);
        self.all.push(t);
        self.turrets.push(self.all.len() - 1);
        self.all.len() - 1
    }

    pub fn settle_in(&mut self, d: &Data, land: &Land, town: &Town, against: &Town) {
        let groups: Vec<(usize, i64, i64)> = town.houses.iter().flat_map(|h| self.wants(d, h).into_iter().map(|(level, want)| (h.plot, level, want))).collect();
        let many = self.muster(&groups.iter().map(|g| g.2).collect::<Vec<_>>());
        for (k, &(plot, level, want)) in groups.iter().enumerate() {
            let on = |some: std::ops::Range<usize>| some.filter(|&o| groups[o].0 == plot).map(|o| many[o]).sum::<i64>();
            self.send(d, land, town, against, plot, (level, want, many[k]), (on(0..k), on(0..groups.len())));
        }
        self.began = self.units.iter().map(|&i| 1 + self.all[i].cargo.len() as i64).sum();
        for h in &town.houses {
            let n = self.points_of(d, &h.kind) * self.who.copies(h.level, h.parts);
            if n > 0 {
                let here = self.units.iter().chain(self.units.iter().flat_map(|&i| &self.all[i].cargo)).filter(|&&i| self.all[i].plot == h.plot as i64).count() + self.husks.iter().filter(|k| k.plot == h.plot as i64).count();
                self.due.push((h.plot as i64, n, here as i64));
                self.all_points += n;
            }
        }
        self.tier = town.tier;
        let ahead = self.ahead.x as f64;
        let front = self.units.iter().fold(-INF, |x, &i| maxf(x, self.all[i].pos.x as f64 * ahead));
        for &i in &self.units {
            self.whole += self.all[i].cargo.iter().fold(self.all[i].max_hp, |sum, &p| sum + self.all[p].max_hp);
            let u = &mut self.all[i];
            u.behind = (front - u.pos.x as f64 * ahead) * self.r.DEEP / self.r.PLOT;
            if d.kinds[u.kind].speed > 0.0 && d.kinds[u.kind].wakes.is_none() {
                self.pace = minf(self.pace, d.kinds[u.kind].speed);
            }
        }
    }

    /// Whom a house would send if there were no limit: level, how many. R.sends is in it.
    fn wants(&self, d: &Data, h: &Post) -> Vec<(i64, i64)> {
        let house = d.house(&d.kinds[h.makes].name).unwrap();
        let n = house.units;
        let twice = 1 + (self.who.brood.is_some() && d.kinds[h.makes].light) as i64;
        let some = if h.level == 1 { [(1, h.parts), (1, 0)] } else { [(h.level, self.r.level_units(house.many, h.level)), (1, h.parts - 1)] };
        some.into_iter().filter(|g| g.1 > 0).map(|(level, times)| (level, n * times * twice)).collect()
    }

    /// R.muster: how many each house really sends.
    fn muster(&self, wants: &[i64]) -> Vec<i64> {
        let limit = self.r.LIMIT as i64;
        let sum = |cap: i64| wants.iter().map(|&n| n.min(cap)).sum::<i64>();
        if sum(1 << 30) <= limit {
            return wants.to_vec();
        }
        let mut most = limit;
        while most > 1 && sum(most) > limit {
            most -= 1;
        }
        let mut left = limit - sum(most);
        let more = |n: i64| {
            let one = (n > most && left > 0) as i64;
            left -= one;
            n.min(most) + one
        };
        wants.iter().copied().map(more).collect()
    }

    #[allow(clippy::too_many_arguments)]
    fn send(&mut self, d: &Data, land: &Land, town: &Town, against: &Town, i: usize, (level, want, n): (i64, i64, i64), (before, all): (i64, i64)) {
        let (rows, cols) = (self.r.ROWS as usize, self.r.COLS as usize);
        let h = town.at(i).unwrap();
        let k = &d.kinds[h.makes];
        let wave = town.who.brood.filter(|_| k.light);
        let now = if wave.is_some() { (n + 1) / 2 } else { n };
        let bulk = want as f64 / n as f64 * town.who.pack.might.get(&k.name).map_or(1.0, |m| m / d.house(&k.name).unwrap().might);
        let y = self.r.MIDDLE + ((i % rows) as f64 - 1.5) * self.r.PLOT;
        let mut at = self.spot(land, self.r.EDGE + ((i / rows) as f64 + 0.5) * self.r.PLOT, y);
        let digs = town.who.digs.filter(|_| i / rows == 0 && !against.houses.is_empty()).map(|more| more * town.round);
        if digs.is_some() {
            at = v2(if self.seat == 1 { self.r.DUG } else { land.w as f64 - self.r.DUG }, at.y as f64);
        }
        let apart = minf(k.r * self.r.APART, maxf(0.0, self.r.PLOT / 2.0 - k.r) / maxf(1.0, (all - 1) as f64).sqrt());
        let lines = (0..rows).all(|r| town.at(i / rows * rows + r).is_some()) as i64 + (0..cols).all(|c| town.at(c * rows + i % rows).is_some()) as i64;
        let more = town.who.line.map_or(0.0, |line| line * lines as f64) + digs.unwrap_or(0.0);
        for j in before..before + n {
            let off = V2::from_angle(j as f64 * 2.4).mul(apart).mul((j as f64).sqrt());
            let to = land.room_point(at + V2 { x: off.x * self.ahead.x, y: off.y });
            if let Some((t, _)) = wave.filter(|_| j >= before + now) {
                self.husks.push(Husk { kind: h.makes, pos: to, face: self.ahead.x as f64, rank: level, bulk, grown: h.grown, t, time: t, wave: true, plot: i as i64 });
                self.sent += 1;
                continue;
            }
            let i_body = self.add_like(d, land, (bulk, h.grown), h.makes, to, level);
            let u = &mut self.all[i_body];
            (u.pos, u.was, u.last, u.trod) = (to, to, to, to);
            u.plot = i as i64;
            u.gone = true;
            self.sent += 1;
            self.man(d, land, i_body);
            for n in std::iter::once(i_body).chain(self.all[i_body].cargo.clone()) {
                let u = &mut self.all[n];
                if let Some(more) = digs {
                    u.max_hp = even(u.max_hp * (1.0 + more / (1.0 + d.grow.lush(h.grown))), self.r.EVEN);
                }
                u.hp = u.max_hp;
                if more > 0.0 {
                    u.more = Some(u.more.unwrap_or(0.0) + more);
                }
            }
        }
    }

    /// Puts those it comes with into a bus.
    fn man(&mut self, d: &Data, land: &Land, i: usize) {
        let u = &self.all[i];
        let Some(crew) = &d.kinds[u.kind].crew else { return };
        let (at, rank, plot, id, grown) = (u.pos, u.rank, u.plot, u.id, u.grown);
        let bulk = u.power / crate::data::power(&self.r, d.house(&crew.name), rank);
        for _ in 0..crew.n {
            let j = self.add_like(d, land, (bulk, grown), crew.kind, at, rank);
            self.units.pop();
            let p = &mut self.all[j];
            p.there = false;
            p.plot = plot;
            p.gone = true;
            p.rides = id;
            self.all[i].cargo.push(j);
        }
    }

    /// _drop: those inside get out where it stands.
    pub fn unload(&mut self, d: &Data, land: &Land, i: usize) {
        let wide = if self.all[i].hp <= 0.0 || d.kinds[self.all[i].kind].air { 0.0 } else { self.stats(d, i).r };
        let h = &mut self.all[i];
        let out = std::mem::take(&mut h.cargo);
        let (id, kind, at) = (h.id, h.kind, land.room_point(h.pos));
        for (n, &j) in out.iter().enumerate() {
            let to = land.room_point(at + V2::from_angle(n as f64 * 2.4).mul(0.3 + 0.3 * (n as f64).sqrt() + wide));
            let p = &mut self.all[j];
            (p.pos, p.last) = (to, to);
            p.rides = NONE;
            p.queue.clear();
            p.stand(to);
            p.target = NONE;
            p.walking = false;
            p.wind = 0.0;
            p.there = true;
            self.units.push(j);
        }
        tell!(self, "unload", "id" => Val::Id(id), "kind" => Val::Kind(kind), "pos" => Val::At(at), "n" => Val::Id(out.len() as i64));
    }

    /// Auto.fights
    pub fn fights(&self, d: &Data, i: usize) -> bool {
        d.kinds[self.all[i].kind].fights || !self.all[i].cargo.is_empty()
    }

    /// Whether a unit has a weapon, or will: an egg has.
    fn will_fight(&self, d: &Data, i: usize) -> bool {
        self.fights(d, i) || d.kinds[self.all[i].kind].egg.is_some()
    }

    // --- those who sleep below the land, and the Mega Beast ---

    pub fn open_tick(&mut self, d: &Data, land: &Land, other: &Side) {
        self.tick += 1;
        for &i in &self.units {
            self.all[i].was = self.all[i].pos;
        }
        if self.tick == 1 {
            self.lie_down(d);
        }
        self.count_lost();
        self.count_points();
        self.rouse(d, land, other);
        if self.husks.is_empty() && self.routed(d) {
            for n in 0..self.turrets.len() {
                let t = &mut self.all[self.turrets[n]];
                if t.owner != NONE {
                    t.life = 0.0;
                }
            }
        }
    }

    fn lie_down(&mut self, d: &Data) {
        for n in 0..self.units.len() {
            let i = self.units[n];
            if d.kinds[self.all[i].kind].wakes.is_some() {
                self.asleep.push(i);
                self.all[i].there = false;
                let (id, kind, pos) = (self.all[i].id, self.all[i].kind, self.all[i].pos);
                tell!(self, "sleep", "id" => Val::Id(id), "kind" => Val::Kind(kind), "pos" => Val::At(pos));
            }
        }
        let asleep = &self.asleep;
        self.units.retain(|i| !asleep.contains(i));
    }

    /// R.points: what a copy of a house leaves for the Mega Beast.
    fn points_of(&self, d: &Data, house: &str) -> i64 {
        let pack = &self.who.pack;
        let (Some(mega), Ok(at)) = (&pack.mega, d.house_index(house)) else { return 0 };
        let tier = pack.tier(at).unwrap_or(d.tiers[at]);
        mega.points[tier as usize - 1] * pack.gives.get(house).copied().unwrap_or(1)
    }

    /// Who is there only for a while never counts, nor does the Mega Beast; whoever is led astray or sleeps is not gone.
    fn count_lost(&mut self) {
        self.lost = (self.began - self.here().count() as i64).max(0);
    }

    /// Those of the army who are left.
    fn here(&self) -> impl Iterator<Item = &Body> + '_ {
        let all = self.units.iter().chain(&self.taken).chain(&self.asleep).copied().chain(self.rising.iter().map(|r| r.body)).map(|i| &self.all[i]);
        all.flat_map(|u| (u.hp > 0.0 && u.expires.is_none() && !u.mega).then_some(u).into_iter().chain(u.cargo.iter().map(|&p| &self.all[p])))
    }

    /// What the dead have left, whole points only. Shells about to get up are not dead.
    fn count_points(&mut self) {
        if self.due.is_empty() {
            return;
        }
        let mut here = vec![0; self.due.len()];
        for plot in self.here().map(|u| u.plot).chain(self.husks.iter().map(|h| h.plot)) {
            if let Some(n) = self.due.iter().position(|due| due.0 == plot) {
                here[n] += 1;
            }
        }
        self.points = self.due.iter().zip(here).map(|(due, n)| due.1 * (due.2 - n).max(0) / due.2).sum();
    }

    /// Once nobody of the army is left and nobody is to come any more, a Mega Beast rises where they fell.
    pub fn call_beast(&mut self, d: &Data, land: &Land) {
        if self.beast.is_some() || self.due.is_empty() || !self.husks.is_empty() || self.here().next().is_some() {
            return;
        }
        self.count_points();
        let (kind, rise) = self.who.pack.mega.as_ref().map(|m| (m.kind, m.rise)).unwrap();
        let at = land.room_point(if self.falls > 0 { self.fell.div(self.falls as f64) } else { v2(land.w as f64 / 2.0, land.h as f64 / 2.0) });
        let i = self.add_unit(d, land, kind, at, 1, self.points as f64);
        self.units.pop();
        let u = &mut self.all[i];
        (u.there, u.mega, u.gone) = (false, true, true);
        let id = u.id;
        self.beast = Some(i);
        self.called = self.tick;
        self.rising.push(Riser { body: i, pos: at, t: rise, time: rise });
        tell!(self, "gather", "id" => Val::Id(id), "kind" => Val::Kind(kind), "pos" => Val::At(at), "time" => Val::Num(rise), "points" => Val::Id(self.points));
    }

    /// Nothing holds the Mega Beast.
    pub fn shake_off(&self, other: &mut Side) {
        let Some(b) = self.beast.filter(|&i| self.all[i].there).and_then(|i| other.shades.get_mut(i)).filter(|b| b.exists) else { return };
        (b.stun, b.taunt_t) = (0.0, 0.0);
        for t in [&mut b.lift, &mut b.pin, &mut b.stasis, &mut b.jam, &mut b.fear, &mut b.doze].into_iter().flatten() {
            *t = 0.0;
        }
    }

    /// Whoever stands round where it came up is thrown back, the nearest the farthest.
    pub fn throw_back(&mut self, c: &mut Ctx) {
        let Some(i) = self.new.take() else { return };
        let (radius, far) = self.who.pack.mega.as_ref().unwrap().throw;
        let at = self.all[i].pos;
        self.fill_buckets(c.land);
        for j in self.near(c, at, radius) {
            let pos = self.shades[j].pos;
            let d = pos.distance_to(at);
            if d < radius {
                self.fling(c, j, pos + (pos - at).normalized().mul(far * (1.0 - d / radius)));
            }
        }
    }

    /// Sleepers wake one after another, each at his share of the army lost, or all at once when nobody else who can fight is left.
    fn rouse(&mut self, d: &Data, land: &Land, other: &Side) {
        self.rising.iter_mut().for_each(|r| r.t -= DT);
        while self.rising.first().is_some_and(|r| r.t <= 0.0) {
            let r = self.rising.remove(0);
            self.come_up(other, r.body, r.pos);
        }
        if self.asleep.is_empty() {
            return;
        }
        if !self.units.iter().any(|&i| self.all[i].expires.is_none() && self.will_fight(d, i)) {
            self.rouse_all(d, land, other);
        }
        while let Some(&i) = self.asleep.first() {
            let (at, later) = d.kinds[self.all[i].kind].wakes.unwrap();
            if (self.lost as f64) < self.began as f64 * (at + later * self.woken as f64) {
                return;
            }
            self.stir(d, land, other);
        }
    }

    pub fn rouse_all(&mut self, d: &Data, land: &Land, other: &Side) {
        while !self.asleep.is_empty() {
            self.stir(d, land, other);
        }
    }

    fn stir(&mut self, d: &Data, land: &Land, other: &Side) {
        let i = self.asleep.remove(0);
        let at = self.behind_them(d, land, other, self.rising.len() as i64);
        self.woken += 1;
        self.rising.push(Riser { body: i, pos: at, t: self.r.RISE, time: self.r.RISE });
        let (id, kind, time) = (self.all[i].id, self.all[i].kind, self.r.RISE);
        tell!(self, "stir", "id" => Val::Id(id), "kind" => Val::Kind(kind), "pos" => Val::At(at), "time" => Val::Num(time));
    }

    /// A place behind the last of the enemy's army, for the `k`th who comes up now.
    fn behind_them(&self, d: &Data, land: &Land, other: &Side, k: i64) -> V2 {
        let ahead = self.ahead.x as f64;
        let (mut n, mut x, mut y, mut last) = (0, 0.0, 0.0, -INF);
        for v in other.units.iter().map(|&j| &other.all[j]).filter(|v| v.hp > 0.0 && v.expires.is_none()) {
            n += 1;
            x += v.pos.x as f64 * ahead;
            y += v.pos.y as f64;
            last = maxf(last, v.pos.x as f64 * ahead);
        }
        if n == 0 {
            return v2(if self.seat == 0 { land.w as f64 - d.core.0 } else { d.core.0 }, d.core.1);
        }
        let to = (minf(last, x / n as f64 + self.r.STRAY) + self.r.PAST) * ahead;
        let off = self.r.BESIDE * ((k + 1) / 2) as f64 * if k % 2 == 0 { 1.0 } else { -1.0 };
        land.room_point(v2(to.clamp(1.5, land.w as f64 - 1.5), (y / n as f64 + off).clamp(1.5, land.h as f64 - 1.5)))
    }

    /// To which side of a place most of the enemy is, as an angle.
    fn most_of_them(&self, other: &Side, at: V2) -> f64 {
        let x = other.units.iter().fold(0.0, |x, &j| x + (other.all[j].pos.x as f64 - at.x as f64));
        if x == 0.0 {
            self.ahead.angle()
        } else if x > 0.0 {
            0.0
        } else {
            std::f64::consts::PI
        }
    }

    fn come_up(&mut self, other: &Side, i: usize, at: V2) {
        let face = if self.all[i].mega { self.most_of_them(other, at) } else { (-self.ahead).angle() };
        let u = &mut self.all[i];
        (u.pos, u.was, u.last, u.trod, u.mark) = (at, at, at, at, at);
        u.stand(at);
        u.target = NONE;
        (u.face, u.aim) = (face, face);
        u.there = true;
        let (id, kind) = (u.id, u.kind);
        if u.mega {
            self.new = Some(i);
        }
        self.units.push(i);
        tell!(self, "breach", "id" => Val::Id(id), "kind" => Val::Kind(kind), "pos" => Val::At(at));
    }

    // --- the other side, as this one has it ---

    /// Whether nobody with a weapon is left. It is looked at once a tick, when somebody first asks.
    pub fn routed(&mut self, d: &Data) -> bool {
        if self.routed.0 != self.tick {
            let armed = self.units.iter().chain(&self.taken).chain(&self.asleep).copied().chain(self.rising.iter().map(|r| r.body)).any(|i| {
                let u = &self.all[i];
                u.hp > 0.0 && u.expires.is_none() && self.will_fight(d, i)
            });
            self.routed = (self.tick, !armed);
        }
        self.routed.1
    }

    /// Whether nobody picks this one as a target.
    fn hidden(&self, d: &Data, i: usize) -> bool {
        let u = &self.all[i];
        let s = self.stats(d, i);
        u.seen.unwrap_or(0.0) <= 0.0 && !(u.moded && u.cd > 0.0 && s.bared) && (u.veil > 0.0 || s.hidden)
    }

    /// Whether somebody of ours stands so near one that hides that it is seen, or one with an eye for them has it in sight.
    fn spots(&self, d: &Data, at: V2) -> bool {
        self.units.iter().chain(&self.turrets).any(|&i| {
            let u = &self.all[i];
            at.distance_squared_to(u.pos) < self.r.SPOTTED * self.r.SPOTTED || u.unit && d.kinds[u.kind].sight.is_some_and(|(radius, _)| at.distance_to(u.pos) < radius)
        })
    }

    pub fn watch(&mut self, d: &Data, other: &mut Side) {
        self.bugs.clear();
        if self.shades.len() < other.all.len() {
            self.shades.resize_with(other.all.len(), Shade::default);
        }
        for n in 0..other.units.len() + other.turrets.len() {
            let i = if n < other.units.len() { other.units[n] } else { other.turrets[n - other.units.len()] };
            let x = &other.all[i];
            let b = &mut self.shades[i];
            if !b.exists {
                *b = Shade { exists: true, kind: x.kind, biting: true, was: x.pos, target: NONE, ..Shade::default() };
            }
            b.pos = x.pos;
            b.seen_at = x.pos;
            b.hp = x.hp;
            b.max_hp = x.max_hp;
            b.aim = x.aim;
            if x.unit {
                b.was = x.was;
                b.target = x.target;
                b.biting = !x.walking;
                if (x.veil > 0.0 || x.moded || d.kinds[x.kind].hidden) && other.hidden(d, i) && !(other.routed(d) || self.spots(d, other.all[i].pos)) {
                    self.shades[i].known = false;
                    continue;
                }
            }
            self.shades[i].known = true;
            self.bugs.push(i);
        }
    }

    /// What was done to a stand-in's place or health directly goes on to its body.
    pub fn pass_on(&mut self, c: &mut Ctx) {
        for n in 0..self.bugs.len() {
            let j = self.bugs[n];
            let b = &mut self.shades[j];
            let x = &mut c.other.all[j];
            if b.pos != b.seen_at && x.unit {
                x.pos = b.pos;
                x.last = b.pos;
                x.trail = None;
                b.seen_at = b.pos;
            }
            if b.hp <= 0.0 && x.hp > 0.0 {
                c.other.hurt_own(c.d, j, INF, 0.0);
                self.shades[j].hp = c.other.all[j].hp;
            }
        }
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
        for b in self.shades.iter_mut().filter(|b| b.exists) {
            b.slow_t -= DT;
            b.taunt_t -= DT;
            for t in [&mut b.expose_t, &mut b.pin, &mut b.stasis, &mut b.lift, &mut b.jam, &mut b.blind, &mut b.rend_t, &mut b.spotted, &mut b.fetched, &mut b.doze].into_iter().flatten() {
                *t -= DT;
            }
            if b.stun > 0.0 {
                b.stun -= DT;
            }
            if let Some(t) = b.fear.as_mut().filter(|t| **t > 0.0) {
                *t -= DT;
            }
        }
    }

    /// The other side's bodies whose edge is within `r` of `at`. In which order depends on how wide the search is, and matters.
    pub fn each_near(&self, d: &Data, land: &Land, at: V2, r: f64, mut each: impl FnMut(usize, &Shade)) {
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

    pub fn near(&self, c: &Ctx, at: V2, r: f64) -> Vec<usize> {
        let mut out = vec![];
        self.each_near(c.d, c.land, at, r, |i, _| out.push(i));
        out
    }

    /// _low: none in the air, unless those over there have nobody armed left.
    pub fn low(&self, c: &mut Ctx, mut list: Vec<usize>) -> Vec<usize> {
        if !c.other.routed(c.d) {
            list.retain(|&j| !c.d.kinds[self.shades[j].kind].air);
        }
        list
    }

    /// within: those near `at` that a blow of `k` can harm.
    pub fn within(&self, c: &mut Ctx, k: Option<&Kind>, at: V2, r: f64) -> Vec<usize> {
        let list = self.near(c, at, r);
        if k.is_some_and(Kind::grounded) {
            self.low(c, list)
        } else {
            list
        }
    }

    // --- who hurts whom ---

    /// _hurt_bug: `over` is the part of a second that a steady burn covers.
    pub fn hurt(&mut self, c: &mut Ctx, j: usize, mut dmg: f64, over: f64) {
        let b = &mut self.shades[j];
        let x = &c.other.all[j];
        if b.hp <= 0.0 || x.hp <= 0.0 {
            return;
        }
        if b.expose_t.unwrap_or(0.0) > 0.0 {
            dmg *= 1.0 + b.expose;
        }
        if over < 1.0 {
            b.sear += dmg;
            b.sear_t += over;
            if b.sear_t < self.r.OWN_BURN && b.sear < x.hp {
                return;
            }
            dmg = b.sear;
            b.sear = 0.0;
            b.sear_t = 0.0;
        }
        let b = &mut self.shades[j];
        if b.dozes() {
            b.doze = Some(0.0);
        }
        let frail = if b.exists && b.rend_t.unwrap_or(0.0) > 0.0 { b.rend } else { 0.0 };
        c.other.hurt_own(c.d, j, dmg, frail);
        self.shades[j].hp = c.other.all[j].hp;
    }

    /// _hurt_squad: one of ours is hit; `frail` is how much armor the other side has taken off him.
    pub fn hurt_own(&mut self, d: &Data, i: usize, mut dmg: f64, frail: f64) {
        let k = self.stats(d, i);
        let x = &mut self.all[i];
        x.sore = self.tick;
        if dmg < INF {
            dmg *= 1.0 - self.who.dig_in.map_or(0.0, |(after, cut)| if x.firm >= after { cut } else { 0.0 });
        }
        if !x.unit {
            dmg *= 1.0 - if self.upkeep.1 >= self.tick - 1 { self.upkeep.0 .0 } else { 0.0 };
        }
        if x.hp <= 0.0 {
            return;
        }
        let (id, kind, pos) = (x.id, x.kind, x.pos);
        if x.unit {
            dmg *= (1.0 - x.aura_cut) * x.sham.unwrap_or(1.0);
            if dmg < INF && x.murk_until >= self.tick {
                dmg *= 1.0 - x.murk;
            }
            if dmg <= 0.0 {
                return;
            }
            dmg = maxf(1.0, dmg - k.armor - x.aura_armor - 0.0 + frail);
            if dmg < INF {
                if let Some((soak, time, every)) = k.barrier {
                    if x.ward_cd <= 0.0 {
                        x.ward = soak * x.power;
                        x.ward_t = time;
                        x.ward_cd = every;
                        tell!(self, "barrier", "id" => Val::Id(id), "kind" => Val::Kind(kind), "pos" => Val::At(pos));
                    }
                }
                let x = &mut self.all[i];
                if x.ward_t > 0.0 {
                    let held = minf(x.ward, dmg);
                    x.ward -= held;
                    dmg -= held;
                    if x.ward <= 0.0 {
                        x.ward_t = 0.0;
                    }
                    if dmg <= 0.0 {
                        return;
                    }
                }
            }
            let x = &mut self.all[i];
            if x.max_bark > 0.0 {
                x.bark_t = 0.0;
                let soak = minf(x.bark, dmg);
                x.bark -= soak;
                dmg -= soak;
                if dmg <= 0.0 {
                    return;
                }
            }
        }
        let x = &mut self.all[i];
        x.hp -= dmg;
        if x.hp > 0.0 {
            return;
        }
        let power = x.power * (1.0 + 0.0);
        tell!(self, "down", "id" => Val::Id(id), "kind" => Val::Kind(kind), "pos" => Val::At(pos));
        if !self.all[i].unit {
            return;
        }
        if let Some(e) = &k.death {
            let mut z = Zone::new(if e.kind == "napalm" { Does::Burn } else { Does::Blast }, &e.kind, pos, e.radius, e.time);
            z.dps = e.dps * power;
            z.dmg = e.dmg * power;
            z.edge = (e.dmg, e.bonus);
            z.low = k.grounded();
            self.add_zone(z);
            self.all[i].raised |= k.burst;
        }
    }

    pub fn afflict(&mut self, j: usize, chill: Option<(f64, f64)>, stun: f64) {
        let b = &mut self.shades[j];
        if let Some((slow, time)) = chill {
            b.slow = maxf(if b.slow_t > 0.0 { b.slow } else { 0.0 }, slow);
            b.slow_t = maxf(b.slow_t, time);
        }
        if stun > 0.0 {
            b.stun = maxf(b.stun, stun);
        }
    }

    pub fn expose(&mut self, j: usize, more: f64, time: f64) {
        let b = &mut self.shades[j];
        let left = maxf(0.0, b.expose_t.unwrap_or(0.0));
        if left > 0.0 && b.expose > more {
            return;
        }
        b.expose_t = Some(if left > 0.0 && b.expose == more { maxf(left, time) } else { time });
        b.expose = more;
    }

    /// Throws one of theirs to `to`, or as near as there is floor on the way.
    pub fn fling(&mut self, c: &Ctx, j: usize, to: V2) {
        if !c.other.all[j].unit || c.d.kinds[self.shades[j].kind].unbowed {
            return;
        }
        let from = self.shades[j].pos;
        for i in 0..12 {
            let p = to.lerp(from, i as f64 / 12.0);
            if c.land.open(p.floor()) {
                self.shades[j].pos = p;
                break;
            }
        }
        let b = &mut self.shades[j];
        b.was = b.pos;
        b.target = NONE;
        tell!(self, "fling", "id" => Val::Id(self.foe_id(j)), "kind" => Val::Kind(self.shades[j].kind), "pos" => Val::At(from), "to" => Val::At(self.shades[j].pos));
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

    /// A burster on its way slips between its friends.
    fn rolling(&self, d: &Data, i: usize) -> bool {
        self.all[i].dash > 0.0 && self.stats(d, i).burst
    }

    pub fn untouched(&self, d: &Data, i: usize) -> bool {
        let k = self.stats(d, i);
        k.under || k.mingle
    }

    pub fn collide(&mut self, d: &Data, land: &Land) {
        let front = self.span(d);
        let mut s = std::mem::take(&mut self.s);
        for v in [&mut s.rad, &mut s.push, &mut s.cross, &mut s.cap] {
            v.clear();
        }
        s.refs.clear();
        s.pos.clear();
        s.side.clear();
        s.doze.clear();
        s.sent.clear();
        s.rolls.clear();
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
            s.refs.push(i);
            s.pos.push(b.pos);
            s.rad.push(k.r as f32);
            s.push.push(if b.stasis.unwrap_or(0.0) > 0.0 { 0.0 } else { 1.0 });
            s.side.push(if b.lifted() {
                4
            } else if k.air {
                3
            } else {
                0
            });
            s.doze.push(true);
            s.cross.push(if b.biting { 0.0 } else { 1.0 });
            s.sent.push(0);
            s.rolls.push(false);
            s.cap.push((k.speed * DT * self.r.PUSH_SPEED) as f32);
        }
        let foes = s.pos.len();
        for &i in self.units.iter().chain(&self.turrets) {
            let u = &self.all[i];
            let k = &d.kinds[u.kind];
            s.left_out.push(gone);
            s.refs.push(i);
            s.pos.push(u.pos);
            s.rad.push(k.r as f32);
            s.doze.push(false);
            if !u.unit {
                s.push.push(0.0);
                s.side.push(2);
                s.cross.push(0.0);
                s.sent.push(0);
                s.rolls.push(false);
                s.cap.push(0.0);
                continue;
            }
            let (idle, hold) = (u.order == Order::Stop, u.order == Order::Hold);
            s.push.push((u.push * if k.champion { 0.4 } else { 1.0 }) as f32);
            s.side.push(if u.air {
                3
            } else if self.untouched(d, i) {
                4
            } else if self.stats(d, i).stride {
                5
            } else {
                1
            });
            s.cross.push(if u.walking && !hold { 1.0 } else { 0.0 });
            s.sent.push(if hold || u.shift > 0.0 || k.speed <= 0.0 || idle == u.walking {
                0
            } else if idle {
                2
            } else {
                1
            });
            s.rolls.push(self.rolling(d, i));
            s.cap.push((k.speed * DT * self.r.PUSH_SPEED) as f32);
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
            if si == 4 {
                continue;
            }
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
                        let want = ri + s.rad[j] as f64 - self.r.SLOP;
                        let gap = s.pos[j] - pi;
                        let len2 = gap.length_squared();
                        if len2 >= want * want {
                            continue;
                        }
                        let sj = s.side[j];
                        if sj == 4 || si != sj && (si >= 3 || sj >= 3) || si == 1 && sj == 1 && s.rolls[i] != s.rolls[j] {
                            continue;
                        }
                        let len = len2.sqrt();
                        let way = if len > 0.0001 {
                            gap.div(len)
                        } else {
                            let place = |i: usize| i as i64 + if i < foes { s.left_out[i] } else { gone } as i64;
                            V2 { x: 1.0, y: 0.0 }.rotated((place(i) * 7 + place(j)) as f64 * 0.7)
                        };
                        let push = way.mul(want - len).mul(self.r.SEPARATE);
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
                            let mut way = V2::from_angle(self.all[s.refs[by]].aim).orthogonal();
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
            let side = s.side[i];
            if side == 2 || side == 4 {
                continue;
            }
            let u = &mut self.all[s.refs[i]];
            let cap = s.cap[i] as f64;
            let to = s.pos[i] + s.moved[i].limit_length(cap);
            if side == 3 || side == 5 {
                if side == 3 || u.walking || land.open(to.floor()) {
                    u.pos = to;
                }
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
        for n in 0..self.units.len() {
            let i = self.units[n];
            let strides = self.stats(d, i).stride;
            let u = &mut self.all[i];
            if u.air {
                continue;
            }
            if strides {
                if land.open(u.pos.floor()) {
                    u.last = u.pos;
                }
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
        let most = self.units.len() + self.turrets.len() + self.bugs.len();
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
            if u.air || self.untouched(d, i) || self.stats(d, i).stride {
                s.mine.push(-1);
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
        let others = s.at.len(); // from here on nobody of ours who walks
        for &i in &self.turrets {
            let r = d.kinds[self.all[i].kind].r;
            widest = maxf(widest, r);
            s.at.push(self.all[i].pos);
            s.wide.push(r);
            s.stop.put(place(self.all[i].pos), s.at.len() - 1);
        }
        let front = self.span(d) + v2(-self.r.ASIDE, self.r.ASIDE);
        for &i in &self.bugs {
            let b = &self.shades[i];
            let k = &d.kinds[b.kind];
            if k.air || b.lifted() {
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
        let mut rolls = false;
        for n in 0..self.units.len() {
            let i = self.units[n];
            let me = s.mine[n];
            if me < 0 || self.all[i].pos == self.all[i].was {
                continue;
            }
            let roll = self.rolling(d, i);
            if roll && !rolls {
                rolls = true;
                s.ahead.clear(cells, most);
                for k in others..s.at.len() {
                    s.ahead.put(place(s.at[k]), k);
                }
            }
            let u = &mut self.all[i];
            let k = &d.kinds[u.kind];
            let grid = if roll {
                &s.ahead
            } else if u.walking {
                &s.stop
            } else {
                &s.foes
            };
            clear_of(land, u, k, grid, &s.at, &s.wide, me as usize, widest, &mut s.spots);
            if !land.open(u.pos.floor()) {
                u.pos = u.was;
            }
            s.at[me as usize] = u.pos;
        }
        self.s = s;
    }

    // --- the end of a tick ---

    pub fn reap(&mut self, d: &Data, land: &Land) {
        let down: Vec<usize> = self.units.iter().copied().filter(|&i| self.all[i].hp <= 0.0).collect();
        for &i in down.iter().filter(|&&i| self.all[i].expires.is_none()) {
            self.fell += self.all[i].pos;
            self.falls += 1;
        }
        for b in &mut self.shades {
            b.known = false;
        }
        for n in 0..self.units.len() {
            let i = self.units[n];
            if self.all[i].hp <= 0.0 && !self.all[i].cargo.is_empty() {
                self.unload(d, land, i);
            }
        }
        for n in 0..self.units.len() {
            let i = self.units[n];
            if self.all[i].hp <= 0.0 && self.all[i].expires.is_none() && !self.all[i].raised {
                self.raise(d, i);
            }
        }
        for n in 0..self.units.len() {
            let i = self.units[n];
            if self.all[i].hp <= 0.0 {
                self.scrap(d, i);
                self.usurp(d, land, i);
            }
        }
        let shades = &mut self.shades;
        let seen = self.bugs.len();
        self.bugs.retain(|&i| {
            shades[i].known = shades[i].hp > 0.0;
            shades[i].known
        });
        self.kills += (seen - self.bugs.len()) as i64;
        self.units.retain(|&i| self.all[i].hp > 0.0);
        let before = self.turrets.len();
        for n in 0..before {
            let t = &self.all[self.turrets[n]];
            if t.hp <= 0.0 && d.kinds[t.kind].name != "stone" {
                let (kind, pos, expired) = (t.kind, t.pos, t.life <= 0.0);
                tell!(self, "gone", "kind" => Val::Kind(kind), "pos" => Val::At(pos), "expired" => Val::Flag(expired));
            }
        }
        self.turrets.retain(|&i| self.all[i].hp > 0.0);
        for x in &mut self.all {
            x.there = false;
        }
        for &i in self.units.iter().chain(&self.turrets) {
            self.all[i].there = true;
        }
        if self.turrets.len() < before {
            tell!(self, "broke");
        }
        for i in down {
            if self.all[i].hp <= 0.0 {
                self.fell(d, land, i);
            }
        }
    }

    /// Knacks.fell: what a machine of the Stoker's leaves where it fell, once.
    pub fn fell(&mut self, d: &Data, land: &Land, i: usize) {
        let Some(e) = &self.who.husks else { return };
        let u = &self.all[i];
        let k = &d.kinds[u.kind];
        if d.house(&k.name).is_none() || u.expires.is_some() || u.relit || u.eaten || e.light.is_some_and(|l| l != k.light) {
            return;
        }
        self.husks.push(Husk { kind: u.kind, pos: land.room_point(u.pos), face: u.face, rank: u.rank, bulk: u.bulk, grown: u.grown, t: e.time, time: e.time, wave: false, plot: u.plot });
    }

    /// What is left of one of ours is taken up by those near who sew.
    fn scrap(&mut self, d: &Data, i: usize) {
        let x = &self.all[i];
        if x.expires.is_some() || x.eaten {
            return;
        }
        let (at, light) = (x.pos, d.kinds[x.kind].light);
        for n in 0..self.units.len() {
            let v = self.units[n];
            let Some((radius, heavy, max)) = self.stats(d, v).scraps else { continue };
            let u = &mut self.all[v];
            if u.hp <= 0.0 || u.scraps >= max || u.pos.distance_to(at) > radius {
                continue;
            }
            let more = if light { 1 } else { heavy };
            u.scraps = (u.scraps + more).min(max);
            let (id, kind) = (u.id, u.kind);
            tell!(self, "scrap", "id" => Val::Id(id), "kind" => Val::Kind(kind), "pos" => Val::At(at), "n" => Val::Id(more));
        }
    }

    pub fn forget(&mut self, other: &Side) {
        for (i, b) in self.shades.iter_mut().enumerate() {
            if b.exists && !other.all[i].there {
                b.exists = false;
                b.known = false;
            }
        }
    }

    /// _all: everything that is left, supports, guns and stones too, and who sleeps or is on his way up.
    fn left<'a>(&'a self) -> impl Iterator<Item = &'a Body> + 'a {
        self.present().filter(|x| x.unit).chain(self.asleep.iter().copied().chain(self.rising.iter().map(|r| r.body)).chain(self.units.iter().chain(&self.taken).flat_map(|&i| self.all[i].cargo.iter().copied())).map(|i| &self.all[i]).filter(|x| x.hp > 0.0))
    }

    fn present<'a>(&'a self) -> impl Iterator<Item = &'a Body> + 'a {
        self.units.iter().chain(&self.taken).chain(&self.turrets).map(|&i| &self.all[i]).filter(|x| x.hp > 0.0 && x.sham.is_none())
    }

    /// Whether anything is left.
    pub fn stands(&self) -> bool {
        !self.husks.is_empty() || self.left().next().is_some()
    }

    /// How much health all that is left has, as a part of what the army began with.
    pub fn share(&self) -> f64 {
        if self.whole > 0.0 {
            self.left().fold(0.0, |sum, x| sum + x.hp) / self.whole
        } else {
            0.0
        }
    }

    /// The same of the units it came with only: what the clock goes by.
    pub fn army_share(&self) -> f64 {
        if self.whole > 0.0 {
            self.left().fold(0.0, |sum, x| sum + if x.unit && x.expires.is_none() && !x.mega { x.hp } else { 0.0 }) / self.whole
        } else {
            0.0
        }
    }

    /// Whether anybody here can hurt anything the other side has left.
    pub fn can_harm(&self, d: &Data, other: &mut Side) -> bool {
        let there: Vec<bool> = other.present().map(|x| x.unit && x.air).collect();
        !self.husks.is_empty()
            || !self.taken.is_empty()
            || !self.rising.is_empty()
            || self.units.iter().any(|&i| {
                if !d.kinds[self.all[i].kind].hurts || self.all[i].sham.is_some() || self.all[i].cargo.is_empty() && d.kinds[self.all[i].kind].crew.is_some() {
                    return false;
                }
                let k = self.stats(d, i);
                !k.armed() || other.routed(d) && !there.is_empty() || there.iter().any(|&air| k.can_hit(air))
            })
            || self.turrets.iter().any(|&i| {
                let k = &d.kinds[self.all[i].kind];
                k.gun.is_some_and(|g| self.r.shoots(g) > 0.0) && (!k.ground_only || there.contains(&false) || other.routed(d) && !there.is_empty())
            })
    }
}

/// D.WINDUP
pub fn windup(r: &Rules, role: Role) -> f64 {
    match role {
        Role::Melee => r.WINDUP_MELEE,
        Role::Lob => r.WINDUP_LOB,
        _ => r.WINDUP_RANGED,
    }
}

/// Where the circles `a` and `b` cross, the crossing nearer `p`.
pub fn crossing_point(a: (V2, f64), b: (V2, f64), p: V2) -> V2 {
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
fn clear_of(land: &Land, x: &mut Body, k: &Kind, grid: &Chains, at: &[V2], wide: &[f64], own: usize, widest: f64, spots: &mut Vec<(V2, f64)>) {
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
                    let keep = r + wide[n] - land.r.SOLID_SLOP;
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
