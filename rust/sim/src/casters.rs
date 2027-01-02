//! The abilities of the casters, and when a unit that has a choice uses which: sim/kit_casters.gd.
use crate::body::*;
use crate::data::{Ability, Data, Gun, Spell};
use crate::side::*;
use crate::v2::*;

/// Where to cast, at whom (one of theirs, or one of ours for a mirage), and what that is worth.
pub struct Got {
    pub at: V2,
    pub whom: Option<usize>,
    pub worth: f64,
}

/// Those whose time and place are found here.
pub fn planned(s: Spell) -> bool {
    use Spell::*;
    matches!(s, Leash | Sprout | Deadeye | Blackout | Backfire | Haze | Cling | Jam | Corrode | Mirage | Reveal | Storm | Fungus | Nuke | Abduct | Lull | Tangle)
}

/// The zone that belongs to a spell.
fn zone_of(s: Spell) -> Option<Does> {
    Some(match s {
        Spell::Storm => Does::Storm,
        Spell::Fungus => Does::Fungus,
        Spell::Haze => Does::Haze,
        Spell::Cling => Does::Cling,
        Spell::Blackout => Does::Blackout,
        Spell::Corrode => Does::Corrode,
        _ => return None,
    })
}

impl Side {
    // --- casts ---

    /// What a paid cast does; `z` is a zone made ready for it, `mark` the one body it takes.
    pub fn cast_of_casters(&mut self, c: &mut Ctx, i: usize, a: &Ability, at: V2, mut z: Zone, mark: Option<usize>) {
        let d = c.d;
        let u = &self.all[i];
        let (id, kind, pos, rank, power) = (u.id, u.kind, u.pos, u.rank, u.power * (1.0 + 0.0));
        let hold = self.tick + self.r.HELD as i64;
        z.from = pos;
        match a.spell {
            Spell::Leash => self.take(c, i, a, mark.unwrap(), z),
            Spell::Sprout => {
                let y = a.young.as_ref().unwrap();
                for n in 0..a.n {
                    let to = c.land.room_point(at + V2::from_angle(n as f64 * 2.4).mul(self.r.ASIDE_BY).mul((n as f64).sqrt()));
                    let j = self.add_like(d, c.land, (self.all[i].bulk, self.all[i].grown), y.kind, to, rank);
                    let to = self.theirs(c);
                    self.all[j].expires = Some(y.life);
                    self.all[j].command(Order::March, to, NONE);
                }
                tell!(self, "hatch", "id" => Val::Id(id), "kind" => Val::Kind(kind), "pos" => Val::At(at));
            }
            Spell::Deadeye => {
                let j = mark.unwrap();
                let u = &mut self.all[i];
                u.busy_to = hold;
                z.does = Does::Deadeye;
                z.least = u.hp + u.bark - a.nerve * (u.max_hp + u.max_bark);
                z.target = self.foe_id(j);
                z.pos = self.shades[j].pos;
                z.radius = 0.5;
                z.dmg = a.dmg * power;
                z.t = a.charge;
                z.time = a.charge;
                z.energy = a.energy;
                self.add_zone(z);
            }
            Spell::Blackout | Spell::Corrode => {
                z.owner = NONE;
                z.t = a.fuse;
                z.time = a.fuse;
                if a.spell == Spell::Blackout {
                    z.does = Does::Blackout;
                    z.dmg = a.soak * power;
                    z.energy = a.drain;
                } else {
                    z.does = Does::Corrode;
                    z.armor = a.armor;
                    z.lasts = a.time;
                }
                self.add_zone(z);
            }
            Spell::Backfire => {
                let j = mark.unwrap();
                let had = c.other.all[j].energy;
                c.other.all[j].energy = 0.0;
                self.strike(c, j, had * a.dmg * power);
            }
            Spell::Haze => {
                z.owner = NONE;
                z.does = Does::Haze;
                z.far = a.range.unwrap_or(0.0);
                self.add_zone(z);
            }
            Spell::Cling => {
                let j = mark.unwrap();
                z.owner = NONE;
                z.does = Does::Cling;
                z.target = self.foe_id(j);
                z.pos = self.shades[j].pos;
                z.dps = a.dmg * power / a.time;
                self.add_zone(z);
            }
            Spell::Jam => self.shades[mark.unwrap()].jam = Some(a.time),
            Spell::Mirage => {
                let v = mark.unwrap();
                let step = self.r.EVEN;
                let (whose, at, rank, like) = (self.all[v].kind, self.all[v].pos, self.all[v].rank, (self.all[v].bulk, self.all[v].grown));
                for _ in 0..a.n {
                    let j = self.add_like(d, c.land, like, whose, at, rank);
                    let to = self.theirs(c);
                    let y = &mut self.all[j];
                    y.sham = Some(a.more);
                    y.expires = Some(a.time);
                    y.max_hp = even(y.max_hp * a.hp, step);
                    y.hp = y.max_hp;
                    y.max_bark = even(y.max_bark * a.hp, step);
                    y.bark = y.max_bark;
                    y.command(Order::March, to, NONE);
                }
                self.all[v].copied_to = self.tick + (a.time * crate::rules::TICK_HZ as f64) as i64;
            }
            Spell::Lull => {
                for j in self.near(c, at, a.radius) {
                    if c.other.all[j].unit && !self.steady(d, j) {
                        self.shades[j].doze = Some(maxf(self.shades[j].doze.unwrap_or(0.0), a.time));
                    }
                }
            }
            Spell::Tangle => self.tangle(c, i, a, at),
            Spell::Reveal => {
                for j in self.near(c, at, a.radius) {
                    self.expose(j, a.more, a.time);
                    self.shades[j].spotted = Some(a.time);
                    if c.other.all[j].unit && c.other.hidden(c.d, j) {
                        c.other.all[j].seen = Some(a.time);
                    }
                }
            }
            _ => {}
        }
    }

    /// Once a tick for every zone of theirs but the swarms.
    pub fn zone_of_casters(&mut self, c: &mut Ctx, z: &mut Zone) {
        match z.does {
            Does::Leash => self.hold(c, z),
            Does::Deadeye => self.take_aim(c, z),
            Does::Blackout if z.t <= 0.0 => {
                for j in self.near(c, z.pos, z.radius) {
                    let x = &mut c.other.all[j];
                    if x.unit {
                        x.bark = maxf(0.0, x.bark - z.dmg);
                        x.bark_t = 0.0;
                        x.ward_t = 0.0;
                        x.energy = maxf(0.0, x.energy - z.energy);
                    }
                }
                tell!(self, "boom", "pos" => Val::At(z.pos), "radius" => Val::Num(z.radius), "kind" => Val::Word(z.name.clone()));
            }
            Does::Corrode if z.t <= 0.0 => {
                for j in self.near(c, z.pos, z.radius) {
                    let b = &mut self.shades[j];
                    b.rend = if b.rend_t.unwrap_or(0.0) > 0.0 { maxf(z.armor, b.rend) } else { z.armor };
                    b.rend_t = Some(z.lasts);
                }
                tell!(self, "boom", "pos" => Val::At(z.pos), "radius" => Val::Num(z.radius), "kind" => Val::Word(z.name.clone()));
            }
            Does::Haze => {
                for j in self.near(c, z.pos, z.radius) {
                    if self.steady(c.d, j) {
                        continue;
                    }
                    let b = &mut self.shades[j];
                    b.blind = Some(0.1);
                    b.blind_to = z.far;
                }
            }
            _ => {}
        }
    }

    // --- one body changes sides ---

    fn take(&mut self, c: &mut Ctx, i: usize, a: &Ability, j: usize, mut z: Zone) {
        let other = &mut *c.other;
        other.units.retain(|&v| v != j);
        other.all[j].there = false;
        self.bugs.retain(|&v| v != j);
        self.shades[j] = Shade::default();
        let x = &other.all[j];
        let (kind, at, rank, like) = (x.kind, x.pos, x.rank, (x.bulk, x.grown));
        let t = self.add_like(c.d, c.land, like, kind, at, rank);
        if let Some(r) = &c.d.kinds[kind].rise {
            for _ in 0..c.other.all[j].risen {
                self.step_up(t, r);
            }
        }
        pass_on(&mut c.other.all[j], &mut self.all[t]);
        let to = self.theirs(c);
        self.all[t].expires = Some(a.time + 0.2);
        self.all[t].command(Order::March, to, NONE);
        c.other.taken.push(j);
        self.all[i].busy_to = self.tick + self.r.HELD as i64;
        z.does = Does::Leash;
        z.target = self.all[t].id;
        z.body = j;
        z.pos = self.all[t].pos;
        z.radius = 0.5;
        z.free = a.spent;
        self.add_zone(z);
        if a.spent {
            self.all[i].raised = true;
            self.finish(c.d, i);
        }
    }

    fn hold(&mut self, c: &mut Ctx, z: &mut Zone) {
        let j = z.body;
        let Some(t) = self.unit(z.target).filter(|&t| self.all[t].hp > 0.0) else {
            c.other.taken.retain(|&v| v != j);
            c.other.all[j].pos = z.pos;
            c.other.all[j].hp = 0.0;
            if !c.other.all[j].cargo.is_empty() {
                c.other.unload(c.d, c.land, j);
            }
            c.other.fell(c.d, c.land, j);
            z.t = 0.0;
            return;
        };
        let at = self.all[t].pos;
        z.pos = at;
        let x = &mut c.other.all[j];
        x.pos = at;
        x.hp = x.max_hp * (self.all[t].hp / self.all[t].max_hp);
        if z.free && z.t > 0.0 && !c.other.units.is_empty() {
            z.from = at;
            return;
        }
        let owner = self.unit(z.owner).filter(|&i| self.all[i].hp > 0.0 && !self.held(c, i));
        if let (Some(i), true, false) = (owner, z.t > 0.0, c.other.units.is_empty()) {
            let hold = self.tick + self.r.HELD as i64;
            let u = &mut self.all[i];
            z.from = u.pos;
            u.busy_to = hold;
            u.aim = (at - u.pos).angle();
            return;
        }
        self.units.retain(|&v| v != t);
        self.all[t].there = false;
        c.other.taken.retain(|&v| v != j);
        pass_on(&mut self.all[t], &mut c.other.all[j]);
        self.all[t].hp = 0.0;
        c.other.units.push(j);
        let x = &mut c.other.all[j];
        x.there = true;
        let (id, kind, pos) = (x.id, x.kind, x.pos);
        tell!(c.other, "freed", "id" => Val::Id(id), "kind" => Val::Kind(kind), "pos" => Val::At(pos));
        z.t = 0.0;
    }

    /// The aim is lost when its owner is stopped or hit hard; nothing is lost when his target is gone.
    fn take_aim(&mut self, c: &mut Ctx, z: &mut Zone) {
        let Some(i) = self.unit(z.owner).filter(|&i| self.all[i].hp > 0.0 && !self.held(c, i) && self.all[i].hp + self.all[i].bark >= z.least) else {
            tell!(self, "missed", "id" => Val::Id(z.owner), "pos" => Val::At(z.from));
            z.t = 0.0;
            return;
        };
        let hold = self.tick + self.r.HELD as i64;
        let Some(j) = self.find(z.target).filter(|&j| self.shades[j].hp > 0.0) else {
            let u = &mut self.all[i];
            u.energy = minf(self.r.ENERGY_MAX, u.energy + z.energy);
            z.t = 0.0;
            return;
        };
        let to = self.shades[j].pos;
        let u = &mut self.all[i];
        z.from = u.pos;
        z.pos = to;
        u.aim = (to - u.pos).angle();
        if z.t > 0.0 {
            u.busy_to = hold;
            return;
        }
        let (id, kind, pos) = (u.id, u.kind, u.pos);
        self.strike(c, j, z.dmg);
        tell!(self, "deadeye", "id" => Val::Id(id), "kind" => Val::Kind(kind), "pos" => Val::At(pos), "to" => Val::At(to));
    }

    // --- whom ---

    pub fn can_take(&self, c: &Ctx, i: usize, a: &Ability, j: usize) -> bool {
        let b = &self.shades[j];
        let x = &c.other.all[j];
        let e = &c.d.kinds[b.kind];
        if !x.unit || b.pos.distance_to(self.all[i].pos) > a.reach.unwrap_or(0.0) + e.r {
            return false;
        }
        match a.spell {
            Spell::Leash => x.expires.is_none() && c.other.units.len() > 1 && !e.unbowed,
            Spell::Backfire => e.casts && x.energy > 0.0,
            Spell::Jam => !e.light && !b.jammed() && !e.unbowed,
            Spell::Abduct => !e.unbowed,
            Spell::Cling => x.air && !self.zones.iter().any(|z| z.does == Does::Cling && z.target == self.foe_id(j)),
            _ => true,
        }
    }

    // --- when ---

    pub fn advise(&self, c: &mut Ctx, i: usize, a: &Ability) -> Option<Got> {
        let mean = self.mean(c);
        let mut got = match a.spell {
            Spell::Sprout => self.beside(c, i, a, mean),
            Spell::Mirage => self.likeness(c, i, a),
            Spell::Leash | Spell::Deadeye | Spell::Backfire | Spell::Jam | Spell::Abduct => self.best(c, i, a, mean),
            _ => self.spot_for(c, i, a, mean),
        }?;
        got.worth /= mean.0 * self.price(a);
        Some(got)
    }

    fn price(&self, a: &Ability) -> f64 {
        maxf(a.energy, self.r.MINOR) / self.r.PAR
    }

    /// What a unit of ours is at stake for (ClashSide.stake).
    pub fn stake(&self, d: &Data, i: usize) -> f64 {
        let x = &self.all[i];
        let house = d.house(&d.kinds[x.kind].name);
        let part = house.map_or(self.r.BIT, |h| 1.0 / h.units as f64) * self.r.level_mult(x.rank) * x.bulk;
        if x.expires.is_some() && x.sham.is_none() {
            part * 0.5
        } else {
            part
        }
    }

    /// What an average unit over there is at stake for, and its health with its shield.
    fn mean(&self, c: &Ctx) -> (f64, f64) {
        let (mut worth, mut tough, mut n) = (0.0, 0.0, 0);
        for &j in &self.bugs {
            let x = &c.other.all[j];
            if x.unit {
                worth += c.other.stake(c.d, j);
                tough += self.shades[j].max_hp + x.max_bark;
                n += 1;
            }
        }
        if n > 0 {
            (worth / n as f64, maxf(1.0, tough / n as f64))
        } else {
            (1.0, 1.0)
        }
    }

    /// What casting `a` is worth against one of them who is in it.
    fn gain(&self, c: &Ctx, i: usize, a: &Ability, j: usize, mean: (f64, f64)) -> f64 {
        let (b, x, r) = (&self.shades[j], &c.other.all[j], &self.r);
        let power = self.all[i].power;
        let all = b.hp + x.bark;
        let at_stake = c.other.stake(c.d, j);
        let hit = minf(1.0, a.dmg * power / all);
        let casts = c.d.kinds[x.kind].casts;
        let steady = c.d.kinds[x.kind].unbowed;
        match a.spell {
            Spell::Storm => at_stake * hit * r.PART_STORM,
            Spell::Nuke => at_stake * hit * r.PART_NUKE,
            Spell::Fungus => at_stake * (hit + if steady { 0.0 } else { r.PART_FUNGUS }),
            Spell::Blackout => at_stake * minf(x.bark + if x.ward_t > 0.0 { x.ward } else { 0.0 }, a.soak * power) / all + if casts { minf(x.energy, a.drain) / r.PAR * mean.0 * r.PART_ENERGY } else { 0.0 },
            Spell::Haze => {
                let k = c.other.stats(c.d, j);
                if !x.air && !steady && k.armed() && k.range > 1.0 {
                    at_stake * r.PART_HAZE
                } else {
                    0.0
                }
            }
            Spell::Corrode if b.rend_t.unwrap_or(0.0) < 1.0 => at_stake * r.PART_CORRODE,
            Spell::Reveal => at_stake * r.PART_REVEAL * (if b.expose_t.unwrap_or(0.0) < 1.0 { a.more } else { 0.0 } + if b.dim { 1.0 / (1.0 - r.STEALTH) - 1.0 } else { 0.0 }),
            Spell::Cling if x.air => at_stake * hit,
            Spell::Lull if !steady && b.stun <= 0.0 && !b.dozes() => at_stake * r.PART_LULL,
            Spell::Tangle if x.knot.to < self.tick => at_stake * r.PART_TANGLE,
            Spell::Leash => at_stake * r.PART_LEASH,
            Spell::Jam if b.stun <= 0.0 && !b.lifted() => at_stake * r.PART_JAM,
            Spell::Abduct => {
                let k = c.other.stats(c.d, j);
                if b.fetched.unwrap_or(0.0) <= 0.0 && (!k.armed() || k.range >= r.FAR) {
                    at_stake * r.PART_ABDUCT
                } else {
                    0.0
                }
            }
            Spell::Deadeye => {
                let id = self.foe_id(j);
                let mut left = all;
                for z in &self.zones {
                    if z.does == Does::Deadeye && z.target == id {
                        left -= z.dmg;
                    }
                }
                if left > 0.0 {
                    at_stake * minf(hit, left / all)
                } else {
                    0.0
                }
            }
            Spell::Backfire => at_stake * minf(1.0, x.energy * a.dmg * power / all) + x.energy / r.PAR * mean.0 * r.PART_ENERGY,
            _ => 0.0,
        }
    }

    /// Whether one of the same is at work there already, or on its way.
    fn covered(&self, a: &Ability, at: V2, r: f64) -> bool {
        let does = zone_of(a.spell);
        self.zones.iter().any(|z| (Some(z.does) == does || a.spell == Spell::Nuke && z.name == "nuke") && z.pos.distance_to(at) <= z.radius + r)
    }

    /// The place in reach where `a` is worth most, counting everybody round it whom none of the same covers yet.
    fn spot_for(&self, c: &Ctx, i: usize, a: &Ability, mean: (f64, f64)) -> Option<Got> {
        let me = self.all[i].pos;
        let reach = a.reach.unwrap_or(0.0);
        let mut list: Vec<(V2, f64, f64, Option<usize>)> = vec![]; // where, from how far off he is in it, for how much, whom
        for j in self.near(c, me, reach + a.radius) {
            if c.other.all[j].unit {
                let b = &self.shades[j];
                let gain = if self.covered(a, b.pos, c.d.kinds[b.kind].r) { 0.0 } else { self.gain(c, i, a, j, mean) };
                list.push((b.pos, a.radius + c.d.kinds[b.kind].r, gain, (a.spell == Spell::Cling).then_some(j)));
            }
        }
        let (mut best, mut most) = (None, 0.0);
        for n in (0..list.len()).step_by((list.len() / 10).max(1)) {
            let (at, _, gain, whom) = list[n];
            if gain <= 0.0 || at.distance_to(me) > reach {
                continue;
            }
            let mut sum = 0.0;
            for &(p, wide, gain, _) in &list {
                if gain > 0.0 && p.distance_to(at) <= wide {
                    sum += gain;
                }
            }
            if sum > most {
                most = sum;
                best = Some(Got { at, whom, worth: sum });
            }
        }
        best
    }

    /// Whom in reach `a` is worth most against.
    fn best(&self, c: &Ctx, i: usize, a: &Ability, mean: (f64, f64)) -> Option<Got> {
        let (mut best, mut most) = (None, 0.0);
        for j in self.near(c, self.all[i].pos, a.reach.unwrap_or(0.0)) {
            if !self.can_take(c, i, a, j) {
                continue;
            }
            let gain = self.gain(c, i, a, j, mean);
            if gain > most {
                most = gain;
                best = Some(Got { at: self.shades[j].pos, whom: Some(j), worth: gain });
            }
        }
        best
    }

    /// Young come up just short of the nearest enemy.
    fn beside(&self, c: &Ctx, i: usize, a: &Ability, mean: (f64, f64)) -> Option<Got> {
        let u = &self.all[i];
        let (mut best, mut bd) = (None, INF);
        self.each_near(c.d, c.land, u.pos, a.reach.unwrap_or(0.0), |_, b| {
            let far = if a.behind { -b.pos.x as f64 * self.ahead.x as f64 } else { b.pos.distance_to(u.pos) };
            if far < bd {
                bd = far;
                best = Some(b.pos);
            }
        });
        let at = best?;
        let k = &c.d.kinds[a.young.as_ref().unwrap().kind];
        let power = crate::data::power(&self.r, c.d.house(&k.name), u.rank) * u.bulk;
        let one = k.dmg * k.rate * self.r.ALLY_POWER * power;
        Some(Got { at: at.move_toward(u.pos, if a.behind { 0.0 } else { self.r.NEAR }), whom: None, worth: one * a.n as f64 * a.life * self.r.PART_YOUNG / mean.1 * mean.0 })
    }

    /// The strongest of ours in reach that is in the fight, and has no likeness yet.
    fn likeness(&self, c: &Ctx, i: usize, a: &Ability) -> Option<Got> {
        let me = self.all[i].pos;
        let (mut best, mut most) = (None, 0.0);
        for &n in &self.units {
            let v = &self.all[n];
            let worth = self.stake(c.d, n);
            if n != i && worth > most && v.target != NONE && v.copied_to < self.tick {
                let k = self.stats(c.d, n);
                if k.armed() && !(c.d.kinds[v.kind].champion || v.moded || v.expires.is_some() || v.sham.is_some()) && v.shift <= 0.0 && v.pos.distance_to(me) <= a.reach.unwrap_or(0.0) {
                    most = worth;
                    best = Some(Got { at: v.pos, whom: Some(n), worth: worth * a.hp * a.n as f64 / a.more * self.r.PART_SHAM });
                }
            }
        }
        best
    }

    /// What an ability of another kit is worth at `at`, for a unit that has others beside it.
    pub fn worth(&self, c: &Ctx, i: usize, a: &Ability, at: V2) -> f64 {
        let mean = self.mean(c);
        let power = self.all[i].power;
        let near = self.near(c, at, if a.spell == Spell::Yamato { 0.1 } else { a.radius });
        let near = near.into_iter().filter(|&j| c.other.all[j].unit);
        let sum = match a.spell {
            Spell::Build if a.gun == Some(Gun::Barricade) => self.r.BARRICADE_HP * power * self.r.PART_SHAM / mean.1 * mean.0,
            Spell::Build if a.gun == Some(Gun::Repair) => self.r.REPAIR_HEAL * a.life * 3.0 * power * self.r.PART_SHAM / mean.1 * mean.0,
            Spell::Build => self.r.shoots(a.gun.unwrap()) * self.r.ALLY_POWER * power * a.life * self.r.PART_YOUNG / mean.1 * mean.0,
            Spell::Rampart => a.hp * self.r.PART_SHAM / mean.1 * mean.0,
            Spell::Stasis | Spell::Timewarp => {
                let part = if a.spell == Spell::Stasis { self.r.PART_TRAP } else { self.r.PART_WARP };
                near.filter(|&j| a.spell == Spell::Timewarp || !self.steady(c.d, j)).fold(0.0, |sum, j| sum + c.other.stake(c.d, j) * part)
            }
            Spell::Hush => near.filter(|&j| !self.steady(c.d, j)).fold(0.0, |sum, j| sum + c.other.stake(c.d, j) * self.r.PART_HAZE),
            Spell::Nova | Spell::NovaBall | Spell::Barrage | Spell::Yamato => near.fold(0.0, |sum, j| sum + c.other.stake(c.d, j) * minf(1.0, a.dmg * power / (self.shades[j].hp + c.other.all[j].bark))),
            Spell::Hop => return INF,
            _ => mean.0,
        };
        sum / (mean.0 * self.price(a))
    }
}

/// Everything about how a body stands goes from one side's to the other's.
fn pass_on(from: &mut Body, to: &mut Body) {
    (to.pos, to.was, to.last, to.trod, to.mark) = (from.pos, from.pos, from.pos, from.pos, from.mark);
    (to.energy, to.cd, to.ab, to.aim, to.face, to.air) = (from.energy, from.cd, from.ab, from.aim, from.face, from.air);
    (to.moded, to.mode_to, to.shift) = (from.moded, from.mode_to, from.shift);
    to.hp = to.max_hp * (from.hp / from.max_hp);
    to.bark = if from.max_bark > 0.0 { to.max_bark * (from.bark / from.max_bark) } else { 0.0 };
    if !from.waits.is_empty() {
        to.waits = from.waits.clone();
    }
    if from.drones.is_some() {
        to.drones = from.drones.clone();
        to.drone_t = from.drone_t;
    }
    to.trail = None;
    (to.holding, to.target, to.wind, to.dash) = (NONE, NONE, 0.0, 0.0);
    to.queue.clear();
    to.stand(to.pos);
}
