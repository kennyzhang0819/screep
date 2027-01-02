//! What units do by themselves: sim/mission_auto.gd.
use crate::body::*;
use crate::casters::{planned, Got};
use crate::data::{Ability, Spell};
use crate::rules as R;
use crate::side::*;
use crate::v2::*;

impl Side {
    /// Auto.act
    pub fn act_by_themselves(&mut self, c: &mut Ctx) {
        let d = c.d;
        let think = self.r.THINK as i64;
        let lead = self.units.iter().any(|&i| (self.tick + self.all[i].id) % think == 0 && !self.fights(d, i)).then(|| self.first(c)).flatten();
        for i in self.units.clone() {
            let u = &self.all[i];
            if (self.tick + u.id) % think != 0 || u.hp <= 0.0 || u.shift > 0.0 || u.reel.is_some() {
                continue;
            }
            let at = u.pos.floor();
            let own = (if self.seat == 0 { at.x } else { c.land.w - 1 - at.x }) < d.line as i32;
            if !u.air && own && (self.tick + u.id) % (think * 6) == 0 && !c.land.leads_out(at) {
                // _step_over: whoever is shut in gets out.
                let to = c.land.way_out(u.pos);
                let u = &mut self.all[i];
                (u.pos, u.was, u.last) = (to, to, to);
                u.trail = None;
            }
            self.cast_something(c, i);
            if self.busy(i) || self.all[i].sham.is_none() && self.set_up(c, i) || self.rooted(d, i) {
                continue;
            }
            let u = &self.all[i];
            if !self.fights(d, i) {
                self.follow(c, i, lead);
            } else if !self.out(c, i) {
                self.gather(c, i);
            } else if (d.kinds[u.kind].drones.is_some() || !u.cargo.is_empty()) && u.target != NONE {
                // _carry_on: a carrier stands while its drones or riders have somebody.
                if u.order != Order::Stop {
                    let at = u.pos;
                    self.order(c, i, Order::Stop, at);
                }
            } else if u.order == Order::Stop || u.waited {
                self.all[i].waited = false;
                let at = self.goal(c, i);
                self.order(c, i, Order::March, at);
            }
        }
    }

    /// The first of the army: of those who fight and are on their way, the one with the least left to go.
    fn first(&self, c: &Ctx) -> Option<usize> {
        let goal = self.theirs(c);
        let (mut front, mut lead) = (INF, None);
        for &i in &self.units {
            if self.fights(c.d, i) && self.out(c, i) {
                let left = self.all[i].pos.distance_squared_to(goal);
                if left < front {
                    front = left;
                    lead = Some(i);
                }
            }
        }
        lead
    }

    fn out(&self, c: &Ctx, i: usize) -> bool {
        let u = &self.all[i];
        u.gone || u.expires.is_some() || (u.pos.x as f64 - self.spot(c.land, c.d.gather.0, c.d.gather.1).x as f64) * self.ahead.x as f64 > 8.0
    }

    /// order(): one unit is told to go somewhere.
    pub fn order(&mut self, c: &Ctx, i: usize, what: Order, at: V2) {
        let rooted = self.rooted(c.d, i);
        let u = &mut self.all[i];
        u.trail = None;
        if rooted || u.shift > 0.0 {
            return;
        }
        let at = if matches!(what, Order::Stop | Order::Hold) { u.pos } else if u.air { at } else { c.land.room_point(at) };
        u.queue.clear();
        u.command(what, at, NONE);
        u.stuck = 0.0;
        u.best = INF;
        u.since = 0.0;
        if what == Order::Move {
            u.wind = 0.0;
        }
    }

    /// A place of its own among those who wait for the wave.
    fn gather(&mut self, c: &Ctx, i: usize) {
        if self.all[i].waited {
            return;
        }
        self.all[i].waited = true;
        let n = self.sent + self.all[i].id;
        let at = self.spot(c.land, c.d.gather.0, c.d.gather.1) + v2(-self.ahead.x as f64 * (n / 7 % 4) as f64, (n % 7 - 3) as f64).mul(self.r.GATHER_APART);
        self.order(c, i, Order::March, c.land.room_point(at));
    }

    /// Behind the first of the army, if there is one.
    fn follow(&mut self, c: &mut Ctx, i: usize, lead: Option<usize>) {
        // Who is left alone goes on toward the enemy, up to where he can still cast.
        let alone = if lead.is_none() { self.goal(c, i) } else { ZERO };
        let u = &self.all[i];
        let to = match lead {
            Some(l) => {
                let to = self.all[l].pos - self.ahead.mul(u.behind);
                if self.marching {
                    V2 { x: to.x, y: u.pos.y }
                } else {
                    to
                }
            }
            None if alone.distance_to(u.pos) < 6.0 => u.pos,
            None => alone,
        };
        if u.pos.distance_to(to) > 1.5 && (u.order == Order::Stop || u.order_at.distance_to(to) > 1.5) {
            self.order(c, i, Order::Move, c.land.room_point(to));
        }
    }

    /// Where the other side's base would stand.
    pub fn theirs(&self, c: &Ctx) -> V2 {
        let (x, y) = c.d.core;
        v2(if self.seat == 0 { c.land.w as f64 - x } else { x }, y)
    }

    /// Straight ahead to the middle at first, then whoever is nearest of those it can hit, or else of all.
    fn goal(&mut self, c: &mut Ctx, i: usize) -> V2 {
        let u = &self.all[i];
        if self.marching {
            return v2(c.land.w as f64 / 2.0, u.pos.y as f64);
        }
        let k = self.stats(c.d, i);
        let mut best = self.theirs(c);
        let mut least = INF;
        for &j in &self.bugs {
            let b = &self.shades[j];
            let far = b.pos.distance_squared_to(u.pos) + if k.can_hit(c.d.kinds[b.kind].air) || c.other.routed(c.d) { 0.0 } else { 1e6 };
            if far < least {
                least = far;
                best = b.pos;
            }
        }
        best
    }

    // --- modes ---

    /// Changes a unit's mode where that helps; true while it has nothing else to do.
    fn set_up(&mut self, c: &mut Ctx, i: usize) -> bool {
        let d = c.d;
        let plain = &d.kinds[self.all[i].kind];
        let Some(mode) = &plain.mode else { return false };
        let there = &d.kinds[mode.kind];
        let u = &self.all[i];
        if plain.dmg > 0.0 && there.dmg <= 0.0 {
            if if u.moded { u.hp > u.max_hp * self.r.REST_HIGH } else { u.hp < u.max_hp * self.r.REST_LOW } {
                self.set_mode(c, i, !u.moded, None);
            }
            return self.all[i].moded;
        }
        if !there.armed() {
            return false;
        }
        let pos = u.pos;
        let mut foe = false;
        if let Some((reach, radius)) = mode.circle {
            if let Some(at) = self.crowd(c, pos, reach, radius, 1, true, false) {
                self.all[i].idle = 0.0;
                if !self.all[i].moded || self.near(c, self.all[i].mark, radius).is_empty() {
                    self.set_mode(c, i, true, Some(at));
                }
                return true;
            }
        } else {
            self.each_near(d, c.land, pos, there.range + there.r - if u.moded { 0.0 } else { 1.0 }, |_, b| {
                foe |= b.pos.distance_to(pos) >= there.min && there.can_hit(d.kinds[b.kind].air);
            });
        }
        if foe {
            self.all[i].idle = 0.0;
            if !self.all[i].moded {
                self.set_mode(c, i, true, None);
            }
            return true;
        }
        let u = &mut self.all[i];
        u.idle += self.r.THINK * R::DT;
        if u.moded && u.idle >= self.r.PACK_UP {
            self.set_mode(c, i, false, None);
        }
        self.all[i].moded
    }

    fn set_mode(&mut self, c: &Ctx, i: usize, on: bool, at: Option<V2>) {
        let mode = c.d.kinds[self.all[i].kind].mode.as_ref().unwrap();
        let u = &mut self.all[i];
        if let (true, Some((reach, _)), Some(at)) = (on, mode.circle, at) {
            u.mark = u.pos + (at - u.pos).limit_length(reach);
            if u.moded && u.shift <= 0.0 {
                u.target = NONE;
                return;
            }
        }
        if (if u.shift > 0.0 { u.mode_to } else { u.moded }) == on {
            return;
        }
        u.mode_to = on;
        u.queue.clear();
        u.command(if on && !mode.walks { Order::Hold } else { Order::Stop }, u.pos, NONE);
        u.wind = 0.0;
        u.walking = false;
        u.shift = mode.time;
        let (id, kind, pos) = (u.id, u.kind, u.pos);
        tell!(self, "mode", "id" => Val::Id(id), "kind" => Val::Kind(kind), "on" => Val::Flag(on), "pos" => Val::At(pos));
    }

    /// The place within `reach` of `mid` with the most enemies round it, if there are `least`.
    fn crowd(&self, c: &mut Ctx, mid: V2, reach: f64, r: f64, least: i64, low: bool, stops: bool) -> Option<V2> {
        let mut foes = self.near(c, mid, reach);
        if low {
            foes = self.low(c, foes);
        }
        let (mut best, mut most) = (None, least - 1);
        for n in (0..foes.len()).step_by((foes.len() / 10).max(1)) {
            let at = self.shades[foes[n]].pos;
            let all = self.near(c, at, r).into_iter().filter(|&j| !stops || !self.steady(c.d, j)).count() as i64;
            if all > most && at.distance_to(mid) <= reach {
                most = all;
                best = Some(at);
            }
        }
        best
    }

    // --- abilities ---

    fn cast_something(&mut self, c: &mut Ctx, i: usize) {
        let k = self.stats(c.d, i);
        if k.abilities.is_empty() || self.all[i].holding != NONE || self.held(c, i) {
            return;
        }
        let (mut best, mut most) = (None, -INF);
        for (which, a) in k.abilities.iter().enumerate() {
            if a.auto || !self.can_use(c.d, i, which) {
                continue;
            }
            let got = if planned(a.spell) {
                self.advise(c, i, a)
            } else {
                self.aim_for(c, i, a).map(|at| Got { at, whom: None, worth: if k.abilities.len() > 1 { self.worth(c, i, a, at) } else { INF } })
            };
            if let Some(g) = got.filter(|g| g.worth > most) {
                most = g.worth;
                best = Some((which, g));
            }
        }
        let Some((which, g)) = best else { return };
        let u = &mut self.all[i];
        if most < maxf(self.r.FLOOR, self.r.BAR - self.r.EASE * u.urge as f64) {
            u.urge += 1;
            return;
        }
        u.urge = 0;
        let a = &k.abilities[which];
        if a.spell == Spell::Cling && g.whom.is_some_and(|j| !self.can_take(c, i, a, j)) {
            return; // it clings to him already, and he was pulled out of its cloud since: Squad.cast
        }
        self.use_ability(c, i, g.at, which, g.whom);
    }

    /// The spot where a dark cloud covers the most who are being hit.
    fn shelter(&self, c: &Ctx, i: usize, reach: f64, radius: f64) -> Option<V2> {
        let me = self.all[i].pos;
        let mut held: Vec<V2> = vec![];
        for &v in &self.units {
            let x = &self.all[v];
            if held.len() < 24 && x.pos.distance_to(me) <= reach + radius && !x.air && x.murk_until < self.tick && !self.near(c, x.pos, 1.2).is_empty() {
                held.push(x.pos);
            }
        }
        let (mut best, mut most) = (None, 0);
        for n in (0..held.len()).step_by(1 + held.len() / 10) {
            let at = held[n];
            if at.distance_to(me) > reach {
                continue;
            }
            let all = held.iter().filter(|p| p.distance_to(at) <= radius).count();
            if all >= 2 && all > most {
                most = all;
                best = Some(at);
            }
        }
        best
    }

    /// Where to use an ability now, or nowhere yet.
    fn aim_for(&self, c: &mut Ctx, i: usize, a: &Ability) -> Option<V2> {
        let some = self.r.LEAST as i64;
        let k = self.stats(c.d, i);
        let u = &self.all[i];
        let reach = a.reach.unwrap_or(0.0);
        match a.spell {
            Spell::Barrage | Spell::Meteor | Spell::Timewarp | Spell::NovaBall => self.crowd(c, u.pos, reach, a.radius, some, false, false),
            Spell::Harpoon => self.crowd(c, u.pos, reach, a.radius, some, true, false).filter(|at| at.distance_to(u.pos) >= 1.5),
            Spell::Yamato | Spell::Lift | Spell::FuseBomb => {
                // Whoever in reach has the most health left that the ability can take.
                let (mut best, mut most) = (None, if a.spell == Spell::FuseBomb { 100.0 } else { 150.0 });
                self.each_near(c.d, c.land, u.pos, reach, |j, b| {
                    let fits = b.pos.distance_to(u.pos) <= reach + c.d.kinds[b.kind].r && (a.spell != Spell::Lift || !b.lifted() && !c.d.kinds[b.kind].unbowed) && (a.spell != Spell::FuseBomb || !b.fused);
                    if c.other.all[j].unit && b.hp > most && fits {
                        most = b.hp;
                        best = Some(b.pos);
                    }
                });
                best
            }
            Spell::Nova => (self.near(c, u.pos, a.radius).len() as i64 >= some).then_some(u.pos),
            Spell::Fear => (self.near(c, u.pos, a.radius).into_iter().filter(|&j| !self.steady(c.d, j)).count() as i64 >= some).then_some(u.pos),
            Spell::Devour => {
                let (mut best, mut most) = (None, 0.0);
                for j in self.near(c, u.pos, reach) {
                    if self.edible(c, i, a, j) && self.shades[j].hp > most {
                        most = self.shades[j].hp;
                        best = Some(self.shades[j].pos);
                    }
                }
                best
            }
            Spell::Sew => {
                // The toughest fighter gains the most from getting tougher.
                let (mut best, mut most) = (None, 0.0);
                for &v in self.units.iter().filter(|_| u.scraps >= a.max / 3) {
                    if self.sewable(i, a, v) && self.stats(c.d, v).armed() && self.all[v].max_hp > most {
                        most = self.all[v].max_hp;
                        best = Some(self.all[v].pos);
                    }
                }
                best
            }
            Spell::Murk => self.shelter(c, i, reach, a.radius),
            Spell::Hush => self.quiet(c, i, reach, a.radius),
            Spell::Stasis => {
                let at = self.crowd(c, u.pos, reach, a.radius, some, true, true)?;
                (!self.zones.iter().any(|z| z.does == Does::Trap && z.pos.distance_to(at) < z.radius * 2.0)).then_some(at)
            }
            Spell::Oil => {
                let at = self.crowd(c, u.pos, reach, a.radius, some, true, false)?;
                (!self.zones.iter().any(|z| z.does == Does::Oil && z.pos.distance_to(at) < z.radius + a.radius * 0.5)).then_some(at)
            }
            Spell::Changeling => (!self.near(c, u.pos, 10.0).is_empty()).then_some(u.pos),
            Spell::Cloak => (!u.cloaked && !self.near(c, u.pos, k.range + 1.5).is_empty()).then_some(u.pos),
            Spell::Align => self.near(c, u.pos, k.range + 1.0).iter().any(|&j| !c.d.kinds[self.shades[j].kind].light).then_some(u.pos),
            Spell::Rampart => {
                let foes: Vec<usize> = self.near(c, u.pos, reach).into_iter().filter(|&j| c.other.all[j].unit).collect();
                (foes.len() as i64 >= some).then(|| u.pos.lerp(self.shades[foes[0]].pos, 0.6))
            }
            Spell::Build => {
                let gun = a.gun.unwrap();
                let mut at = u.pos + self.ahead.mul(1.5);
                if let Some(short) = a.near {
                    // Thrown at the nearest it can hit, to land so far short of him.
                    let mut foes = self.near(c, u.pos, reach);
                    if c.d.kinds[c.d.gun(gun)].ground_only {
                        foes = self.low(c, foes);
                    }
                    let (mut best, mut bd) = (None, INF);
                    for j in foes {
                        let far = self.shades[j].pos.distance_to(u.pos);
                        if far < bd {
                            bd = far;
                            best = Some(self.shades[j].pos);
                        }
                    }
                    at = best?.move_toward(u.pos, short);
                }
                (self.build_spot(c, at).is_some() && !self.near(c, at, self.r.range(gun)).is_empty()).then_some(at)
            }
            Spell::Hop => {
                // The hurt leap back out of it, onto open floor.
                let to = u.pos - self.ahead.mul(a.range.unwrap_or(0.0));
                (u.hp < u.max_hp * self.r.HOP_AT && c.land.open(to.floor()) && !self.near(c, u.pos, 1.5).is_empty()).then_some(to)
            }
            s if crate::wrath::wrathful(s) => self.plan(c, i, a).map(|_| u.pos),
            // Nobody has told them when, or casters.rs has.
            _ => None,
        }
    }
}
