//! How units go and fight: `_move_units` and all it calls, in sim/clash_side.gd, sim/mission.gd and sim/squad.gd.
use crate::body::*;
use crate::data::{Data, Kind, Role, Spell};
use crate::land::Land;
use crate::rules::{self as R, DT};
use crate::side::*;
use crate::v2::*;

/// Where riders stand on their bus, the first in front (kit_humans_more.gd).
const SEATS: [f64; 4] = [0.9, 0.2, -0.5, -1.2];

/// How much `b` of the other side is to be feared by one who flies or does not.
pub fn danger(c: &Ctx, b: &Shade, j: usize, air: bool) -> i32 {
    if b.dozes() {
        return 0; // nobody wakes him while somebody else is about
    }
    let x = &c.other.all[j];
    if !x.unit && x.owner != NONE && c.d.kinds[x.kind].gun.is_some_and(|g| c.land.r.shoots(g) <= 0.0) {
        return 0;
    }
    if !x.unit || x.expires.is_some() && x.sham.is_none() {
        return 1;
    }
    let e = c.other.stats(c.d, j);
    2 * (e.armed() && e.can_hit(air) || !e.armed() && e.hurts) as i32
}

/// _rear: whether one of theirs belongs behind his front.
fn rear(c: &Ctx, b: &Shade, j: usize) -> bool {
    let x = &c.other.all[j];
    if !x.unit || b.dozes() {
        return false;
    }
    let k = &c.d.kinds[b.kind];
    let m = k.mode.as_ref().map_or(k, |m| &c.d.kinds[m.kind]);
    !k.armed() && !m.armed() || maxf(k.range, m.range) >= c.land.r.REAR
}

impl Side {
    /// unit_stat(u, "dmg")
    pub fn dmg_of(&self, i: usize, k: &Kind) -> f64 {
        let u = &self.all[i];
        self.dulled(i, k.dmg * (u.power * (1.0 + 0.0 + u.aura_dmg + u.more.unwrap_or(0.0)) * self.r.ALLY_POWER))
    }

    pub fn rate_of(&self, i: usize, k: &Kind) -> f64 {
        let u = &self.all[i];
        let v = k.rate * (1.0 + 0.0 + u.aura_rate + u.quick.unwrap_or(0.0) + self.gang(i, k));
        let v = if u.stim > 0.0 { v * (1.0 + k.spell(Spell::Stim).map_or(0.0, |a| a.rate)) } else { v };
        self.numbed(i, v * self.frenzy(i).0)
    }

    /// How much faster it attacks for every ally who has just hit the same enemy.
    fn gang(&self, i: usize, k: &Kind) -> f64 {
        let target = self.all[i].target;
        let Some((rate, most)) = k.gang.filter(|_| target != NONE) else { return 0.0 };
        let n = self.units.iter().filter(|&&v| v != i && self.all[v].target == target && self.all[v].cd > 0.0).count();
        minf(most, rate * n as f64)
    }

    /// Whether a unit's mode pins it to its spot.
    pub fn rooted(&self, d: &Data, i: usize) -> bool {
        let u = &self.all[i];
        u.moded && !d.kinds[u.kind].mode.as_ref().is_some_and(|m| m.walks)
    }

    /// Whether the other side holds this one: stunned, in the air or shut off. Then it cannot cast either (silenced).
    pub fn held(&self, c: &Ctx, i: usize) -> bool {
        c.other.shades.get(i).is_some_and(Shade::helpless)
    }

    /// Whoever is afraid runs home, unless his mode holds him.
    fn flees(&mut self, c: &mut Ctx, i: usize) -> bool {
        if !c.other.shades.get(i).is_some_and(|b| b.exists && b.fear.unwrap_or(0.0) > 0.0) || self.rooted(c.d, i) || self.all[i].shift > 0.0 {
            return false;
        }
        let k = self.stats(c.d, i);
        let home = self.spot(c.land, c.d.core.0, c.d.core.1);
        self.all[i].walking = true;
        self.walk(c, i, k, home, k.speed, false);
        true
    }

    pub fn shut_off(&self, c: &Ctx, i: usize) -> bool {
        c.other.shades.get(i).is_some_and(|b| b.exists && b.jammed())
    }

    pub fn busy(&self, i: usize) -> bool {
        self.all[i].busy_to >= self.tick
    }

    /// How far a unit reaches from where it stands: in a cloud that blinds, hardly at all.
    /// The bus of whoever rides: he sees no more than it does, and is under the web with it.
    fn within_whom(&self, i: usize) -> usize {
        if self.all[i].rides != NONE { (self.all[i].rides - first_id(self.seat)) as usize } else { i }
    }

    pub fn reach(&self, c: &Ctx, i: usize, k: &Kind) -> f64 {
        match c.other.shades.get(self.within_whom(i)) {
            Some(b) if !self.all[i].air && b.exists && b.blind.unwrap_or(0.0) > 0.0 => minf(k.range, b.blind_to),
            _ => k.range + 0.0,
        }
    }

    /// How much more a focused unit does to a heavy one.
    fn focus(&self, i: usize, k: &Kind, light: bool) -> f64 {
        if self.all[i].aligned.unwrap_or(0.0) > 0.0 && !light {
            k.spell(Spell::Align).map_or(0.0, |a| a.more)
        } else {
            0.0
        }
    }

    pub fn move_units(&mut self, c: &mut Ctx) {
        let d = c.d;
        if self.marching {
            self.marching = !self.units.iter().any(|&i| {
                let u = &self.all[i];
                u.target != NONE || u.hp < u.max_hp || (u.pos.x as f64 - c.land.w as f64 / 2.0) * self.ahead.x as f64 > -0.5
            });
        }
        for n in 0..self.units.len() {
            self.move_unit(c, self.units[n]);
        }
        for n in 0..self.units.len() {
            let i = self.units[n];
            let u = &self.all[i];
            if u.walking && u.order != Order::Attack && u.shift <= 0.0 && self.stats(d, i).mobile {
                self.fire_walking(c, i);
            }
            let u = &mut self.all[i];
            u.face = rotate_toward(u.face, u.aim, self.r.TURN * DT);
            if !u.cargo.is_empty() {
                self.ride(c, i);
            }
        }
    }

    /// The riders of a bus fight from its deck, each with its own weapon.
    fn ride(&mut self, c: &mut Ctx, i: usize) {
        let d = c.d;
        let k = &d.kinds[d.kinds[self.all[i].kind].crew.as_ref().unwrap().aboard];
        let idle = self.held(c, i);
        let u = &mut self.all[i];
        u.target = NONE;
        let side = if u.face.cos() < -0.05 { -1.0 } else { 1.0 };
        let (pos, face, dmg, rate) = (u.pos, u.face, u.aura_dmg, u.aura_rate);
        for (n, p) in u.cargo.clone().into_iter().enumerate() {
            let seat = pos + v2(SEATS[n % SEATS.len()] * side, self.r.DECK);
            let (mut dmg, mut rate) = (dmg, rate);
            for (v, a) in self.units.iter().filter_map(|&v| Some((v, d.kinds[self.all[v].kind].aura.as_ref()?))) {
                if a.army && a.whom.as_ref().is_none_or(|w| self.lifts(d, v, w, p)) {
                    dmg = maxf(dmg, a.dmg);
                    rate = maxf(rate, a.rate);
                }
            }
            let x = &mut self.all[p];
            (x.pos, x.was) = (pos, pos);
            x.firing = false;
            x.walking = false;
            x.command(Order::Hold, pos, NONE);
            (x.aura_dmg, x.aura_rate) = (dmg, rate);
            x.cd -= DT;
            x.ab -= DT;
            x.stim -= DT;
            x.energy = minf(self.r.ENERGY_MAX, x.energy + self.r.ENERGY_REGEN * DT);
            let foe = if idle || !k.armed() { None } else { self.unit_target(c, p, k) };
            let gap = |f: usize| pos.distance_to(self.shades[f].pos) - k.r - d.kinds[self.shades[f].kind].r;
            match foe.filter(|&f| gap(f) <= self.reach(c, p, k) + self.ember_reach(c, p, k, f)) {
                None => {
                    let x = &mut self.all[p];
                    x.wind = 0.0;
                    x.aim = face;
                }
                Some(f) => {
                    let x = &mut self.all[p];
                    x.pos = seat;
                    x.aim = (self.shades[f].pos - seat).angle();
                    self.all[i].target = self.foe_id(f);
                    self.attack(c, p, k, f);
                }
            }
            let x = &mut self.all[p];
            x.pos = seat;
            x.face = rotate_toward(x.face, x.aim, self.r.TURN * DT);
        }
    }

    fn move_unit(&mut self, c: &mut Ctx, i: usize) {
        let d = c.d;
        let refill = self.r.ENERGY_REGEN / (1.0 - 0.0);
        let u = &mut self.all[i];
        u.cd -= DT;
        u.ab -= DT * (1.0 + u.aura_charge);
        for t in &mut u.waits {
            *t -= DT * (1.0 + u.aura_charge);
        }
        u.energy = minf(self.r.ENERGY_MAX, u.energy + refill * (1.0 + u.aura_charge) * DT);
        u.firing = false;
        u.walking = false;
        if self.held(c, i) || self.flees(c, i) {
            let u = &mut self.all[i];
            u.push = 0.0;
            u.wind = 0.0;
            return;
        }
        let u = &mut self.all[i];
        if u.shift > 0.0 {
            // Changing mode: rooted and silent until it is done.
            u.shift -= DT;
            u.push = 0.0;
            u.wind = 0.0;
            if u.shift > 0.0 {
                return;
            }
            u.moded = u.mode_to;
            self.refit(d, c.land, i);
        }
        let busy = self.busy(i);
        let u = &mut self.all[i];
        if u.holding != NONE || busy {
            u.push = 0.0;
            u.wind = 0.0;
            return;
        }
        if self.rooted(d, i) && self.all[i].order != Order::Hold {
            let at = self.all[i].pos;
            self.all[i].command(Order::Hold, at, NONE);
            self.all[i].queue.clear();
        }
        let k = self.stats(d, i);
        let u = &mut self.all[i];
        u.push = if u.order == Order::Hold { 0.0 } else { 1.0 };
        let mut foe = None;
        if u.order == Order::Attack {
            foe = self.find(self.all[i].order_target);
            if foe.is_none_or(|f| k.carry || k.role == Role::Heal || !k.can_hit(d.kinds[self.shades[f].kind].air)) {
                self.all[i].rest();
                foe = None;
            }
        }
        if k.role == Role::Heal && !(self.all[i].order == Order::Move && k.carry) {
            if self.heal(c, i, k) {
                return;
            }
        } else if foe.is_none() && self.all[i].order != Order::Move && k.armed() {
            foe = self.unit_target(c, i, k);
        }
        if let Some(f) = foe {
            let b = &self.shades[f];
            let (at, wide) = (b.pos, d.kinds[b.kind].r);
            let reach = self.reach(c, i, k);
            let farther = self.ember_reach(c, i, k, f);
            let u = &mut self.all[i];
            let gap = u.pos.distance_to(at) - k.r - wide;
            u.aim = (at - u.pos).angle();
            if gap <= reach + farther {
                if u.dash > 0.0 {
                    self.land(c, i, k);
                }
                self.all[i].push = 0.0;
                if gap > self.r.LEADS && k.leads && self.all[i].order != Order::Hold {
                    self.all[i].walking = true;
                    self.walk(c, i, k, at, k.speed, true);
                }
                self.attack(c, i, k, f);
                return;
            }
            u.wind = 0.0;
            if let Some(ch) = &k.charge {
                if u.dash_cd <= 0.0 && gap > 1.0 && gap <= ch.range {
                    u.dash = self.r.CHARGE_TIME;
                    u.dash_cd = ch.cd;
                    let (id, kind, pos) = (u.id, u.kind, u.pos);
                    tell!(self, "charge", "id" => Val::Id(id), "kind" => Val::Kind(kind), "pos" => Val::At(pos), "to" => Val::At(at));
                }
            }
            let u = &mut self.all[i];
            if u.order != Order::Hold || u.dash > 0.0 {
                u.push = 0.15;
                u.walking = true;
                let speed = k.speed * if u.dash > 0.0 { k.charge.as_ref().map_or(1.0, |ch| ch.speed) } else { 1.0 };
                self.walk(c, i, k, at, speed, true);
            }
            return;
        }
        let u = &mut self.all[i];
        u.wind = 0.0;
        if u.order == Order::Stop {
            let off = u.pos.distance_to(u.order_at);
            if !u.returning && off <= self.r.SETTLE {
                u.order_at = u.pos;
            }
            u.returning = off > 0.25 && (u.returning || off > self.r.SETTLE);
        }
        if matches!(u.order, Order::Move | Order::March | Order::Stop) && u.pos.distance_to(u.order_at) > 0.25 {
            let before = u.pos;
            let to = u.order_at;
            u.push = if u.order != Order::Stop { 0.15 } else { 0.5 };
            u.walking = true;
            self.walk(c, i, k, to, k.speed, false);
            let u = &mut self.all[i];
            u.stuck = if before.distance_to(u.pos) < k.speed * DT * 0.3 { u.stuck + DT } else { 0.0 };
            let left = if u.left == INF { u.pos.distance_to(u.order_at) } else { u.left };
            if left < u.best - 0.05 {
                u.best = left;
                u.since = 0.0;
            } else {
                u.since += DT;
            }
            if u.since > if left < self.r.JAM { self.r.GIVE_UP } else { self.r.JAM * maxf(1.0, k.r / 0.5) } {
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
        } else if matches!(u.order, Order::Move | Order::March) {
            u.rest();
        }
    }

    /// A change of mode may lift a unit off the ground or set it down.
    fn refit(&mut self, d: &Data, land: &Land, i: usize) {
        self.all[i].air = self.stats(d, i).air;
        let u = &mut self.all[i];
        if !u.air && !land.open(u.pos.floor()) {
            u.pos = land.room_point(u.pos);
            u.last = u.pos;
        }
    }

    fn fire_walking(&mut self, c: &mut Ctx, i: usize) {
        let k = self.stats(c.d, i);
        let foe = self.unit_target(c, i, k);
        let Some(f) = foe else { return };
        let reach = self.reach(c, i, k);
        let b = &self.shades[f];
        let u = &mut self.all[i];
        if u.pos.distance_to(b.pos) - k.r - c.d.kinds[b.kind].r > reach {
            return;
        }
        let way = u.aim;
        u.aim = (b.pos - u.pos).angle();
        u.wind = windup(&self.r, k.role);
        self.attack(c, i, k, f);
        self.all[i].wind = 0.0;
        self.all[i].aim = way;
    }

    /// A charge ends on whoever it was after, dazing those around if it can.
    fn land(&mut self, c: &mut Ctx, i: usize, k: &Kind) {
        let u = &mut self.all[i];
        u.dash = 0.0;
        u.out = self.r.CHARGE_STAY;
        let Some((stun, radius)) = k.charge.as_ref().and_then(|ch| ch.stun) else { return };
        let (id, kind) = (u.id, u.kind);
        let at = u.pos + V2::from_angle(u.aim).mul(k.r);
        for j in self.within(c, Some(k), at, radius) {
            self.afflict(j, None, stun);
        }
        tell!(self, "land", "id" => Val::Id(id), "kind" => Val::Kind(kind), "pos" => Val::At(at), "radius" => Val::Num(radius));
    }

    /// Whom a unit fights, by the rules of StarCraft II (sim/clash_side.gd).
    pub fn unit_target(&mut self, c: &mut Ctx, i: usize, k: &Kind) -> Option<usize> {
        let d = c.d;
        if let Some(j) = self.puller(c, i, k) {
            self.all[i].target = self.foe_id(j);
            return Some(j);
        }
        if k.dive.is_some() {
            return None; // it picks its own (tick_wasps)
        }
        if let Some(radius) = k.circle {
            // A bomber fires only into its circle, at the toughest there.
            let mut best: Option<usize> = None;
            for j in self.near(c, self.all[i].mark, radius) {
                if k.can_hit(d.kinds[self.shades[j].kind].air) && best.is_none_or(|b| self.shades[j].hp > self.shades[b].hp) {
                    best = Some(j);
                }
            }
            self.all[i].target = best.map_or(NONE, |j| self.foe_id(j));
            return best;
        }
        let held = self.all[i].target;
        let best = self.pick(c, i, k);
        let idle = held == NONE && (self.tick + self.all[i].id) % 2 != 0;
        if self.embers.is_none() || idle || best.is_some_and(|j| self.shades[j].pos.distance_to(self.all[i].pos) <= self.reach(c, i, k) + k.r + d.kinds[self.shades[j].kind].r) {
            return best;
        }
        self.lit(c, i, k, held).inspect(|&j| self.all[i].target = self.foe_id(j)).or(best)
    }

    fn pick(&mut self, c: &mut Ctx, i: usize, k: &Kind) -> Option<usize> {
        let d = c.d;
        let u = &self.all[i];
        let melee = k.role == Role::Melee;
        let span = self.reach(c, i, k) + k.r;
        let least = k.min;
        let scan = maxf(self.r.SCAN, k.stalks);
        let looks = (self.tick + u.id) % 8 == 0;
        let mut rank = -1;
        let mut foe = None;
        let held = self.find(u.target).filter(|&f| !self.shades[f].dozes());
        if let Some(f) = held.filter(|&f| self.shades[f].hp > 0.0 && !(melee && self.shades[f].lifted())) {
            let b = &self.shades[f];
            let wide = d.kinds[b.kind].r;
            let gap = b.pos.distance_to(u.pos);
            if gap >= least && gap <= span + wide {
                if !looks {
                    return Some(f);
                }
                rank = danger(c, b, f, u.air) + if k.stalks > 0.0 && rear(c, b, f) { 3 } else { 0 };
                foe = Some(f);
            } else if !looks && gap <= maxf(scan + k.r, span) + wide && gap >= least {
                return Some(f);
            }
        } else if u.target == NONE && (self.tick + u.id) % 2 != 0 {
            return None;
        }
        let mut sight = span;
        if rank < 0 && !self.marching {
            sight = maxf(scan + k.r, span);
            if u.dash > 0.0 || u.dash_cd <= 0.0 {
                sight = maxf(sight, k.charge.as_ref().map_or(0.0, |ch| ch.range) + k.r + 0.6);
            }
        }
        let (at, air) = (u.pos, u.air);
        let mut best = foe;
        let mut near_by = INF;
        let able = [k.can_hit(false), k.can_hit(true) || k.armed() && c.other.routed(d)];
        self.each_near(d, c.land, at, sight, |j, b| {
            if !able[d.kinds[b.kind].air as usize] || melee && b.lifted() {
                return;
            }
            let far = b.pos.distance_to(at);
            if far < least {
                return;
            }
            let x = danger(c, b, j, air) + if k.stalks > 0.0 && rear(c, b, j) { 3 } else { 0 };
            if x > rank || x == rank && foe.is_none() && far < near_by {
                rank = x;
                near_by = far;
                best = Some(j);
                foe = None;
            }
        });
        self.all[i].target = best.map_or(NONE, |j| self.foe_id(j));
        best
    }

    /// Whether another healer is at work on `v`.
    fn tended(&self, v: usize, by: i64) -> bool {
        self.all[v].heal_by != by && self.all[v].heal_tick >= self.tick - 1
    }

    /// heals: some know only light units, or only armored ones.
    fn heals(&self, d: &Data, i: usize, v: usize) -> bool {
        d.kinds[self.all[i].kind].heals.is_none_or(|light| light == d.kinds[self.all[v].kind].light)
    }

    pub fn can_mend(&self, d: &Data, i: usize, v: usize, radius: f64) -> bool {
        let (u, x) = (&self.all[i], &self.all[v]);
        self.heals(d, i, v) && x.pos.distance_to(u.pos) <= radius && !self.tended(v, u.id) && (x.mend_by == u.id || self.tick >= x.mend_until)
    }

    /// Mends the most hurt ally in reach that no other healer is busy with; true while at it.
    fn heal(&mut self, c: &mut Ctx, i: usize, k: &Kind) -> bool {
        let (id, pos) = (self.all[i].id, self.all[i].pos);
        let mut best = None;
        let mut low = 0.999;
        for &v in &self.units {
            let x = &self.all[v];
            if x.hp >= x.max_hp || !self.heals(c.d, i, v) || x.sham.is_some() || self.tended(v, id) || v == i && k.carry {
                continue;
            }
            let part = x.hp / x.max_hp;
            if part < low && x.pos.distance_to(pos) <= k.range + 3.0 {
                low = part;
                best = Some(v);
            }
        }
        if best.is_none() && k.repairs {
            for &t in &self.turrets {
                let x = &self.all[t];
                let part = x.hp / x.max_hp;
                if x.hp > 0.0 && part < low && !self.tended(t, id) && x.pos.distance_to(pos) <= k.range + 3.0 {
                    low = part;
                    best = Some(t);
                }
            }
        }
        let Some(v) = best else { return false };
        let to = self.all[v].pos;
        self.all[i].aim = (to - pos).angle();
        if to.distance_to(pos) <= k.range {
            let more = self.dmg_of(i, k) * DT * crate::blood::hurry(k, &self.all[v]);
            let power = self.all[i].power;
            let tick = self.tick;
            let x = &mut self.all[v];
            x.heal_by = id;
            x.heal_tick = tick;
            x.hp = minf(x.max_hp, x.hp + more);
            crate::venom::cure(x, more, self.r.VENOM_CURE);
            crate::blood::swathe(k, power, x, more);
            let mended = x.id;
            self.thaw(v, more);
            let u = &mut self.all[i];
            u.firing = true;
            u.target = mended;
            u.push = 0.0;
        } else if self.all[i].order != Order::Hold {
            self.walk(c, i, k, to, k.speed, true);
        }
        true
    }

    // --- blows ---

    /// A mirage goes through the motions, and nothing comes of it.
    fn pretend(&mut self, d: &Data, i: usize, k: &Kind, f: usize) {
        let (foe, at) = (self.foe_id(f), self.shades[f].pos);
        let u = &mut self.all[i];
        if matches!(k.role, Role::Cone | Role::Beam) {
            u.firing = true;
            u.beam = foe;
            return;
        }
        if u.cd > 0.0 {
            return;
        }
        u.wind += DT;
        if u.wind < windup(&self.r, k.role) {
            return;
        }
        u.wind = 0.0;
        self.all[i].cd = 1.0 / self.rate_of(i, k);
        let u = &self.all[i];
        let (id, kind, pos, aim) = (u.id, u.kind, u.pos, u.aim);
        if k.role == Role::Melee {
            tell!(self, "strike", "id" => Val::Id(id), "target" => Val::Id(foe), "kind" => Val::Kind(kind), "pos" => Val::At(at), "dir" => Val::Num(aim));
            return;
        }
        self.fire(d, i, f, 0.0);
        self.shots.last_mut().unwrap().sham = true;
        tell!(self, "shoot", "id" => Val::Id(id), "kind" => Val::Kind(kind), "pos" => Val::At(pos), "dir" => Val::Num(aim));
    }

    fn attack(&mut self, c: &mut Ctx, i: usize, k: &Kind, f: usize) {
        self.striker = (k.role == Role::Melee).then_some(i);
        self.author = self.all[i].id;
        self.strike_or_shoot(c, i, k, f);
        self.striker = None;
        self.author = NONE;
    }

    fn strike_or_shoot(&mut self, c: &mut Ctx, i: usize, k: &Kind, f: usize) {
        let d = c.d;
        if c.other.shades.get(self.within_whom(i)).is_some_and(|b| b.exists && b.hush >= self.tick) {
            self.all[i].wind = 0.0;
            return;
        }
        if self.all[i].sham.is_some() {
            self.pretend(d, i, k, f);
            return;
        }
        match k.role {
            Role::Cone => {
                self.all[i].firing = true;
                let dps = self.dmg_of(i, k) * (1.0 + self.all[i].aura_rate);
                let (pos, aim) = (self.all[i].pos, self.all[i].aim);
                for j in self.within(c, Some(k), pos, k.range + k.r) {
                    let b = &self.shades[j];
                    if angle_difference(aim, (b.pos - pos).angle()).abs() < 0.55 {
                        let light = d.kinds[b.kind].light;
                        self.hurt(c, j, dps * DT * (1.0 + self.focus(i, k, light)) * k.edge(light), DT);
                        self.afflict(j, k.chill, 0.0);
                    }
                }
                return;
            }
            Role::Beam => {
                let foe = self.foe_id(f);
                let light = d.kinds[self.shades[f].kind].light;
                let u = &mut self.all[i];
                if u.beam != foe {
                    u.beam = foe;
                    u.heat = 0.0;
                } else if let Some((step, max)) = k.ramp {
                    u.heat = minf(max, u.heat + step * DT);
                }
                u.firing = true;
                let heat = u.heat;
                let dmg = self.dmg_of(i, k) * (1.0 + self.all[i].aura_rate) * (1.0 + heat) * (1.0 + self.focus(i, k, light)) * k.edge(light) * DT;
                self.hurt(c, f, dmg, DT);
                return;
            }
            _ => {}
        }
        let u = &mut self.all[i];
        if u.cd > 0.0 {
            return;
        }
        u.wind += DT;
        if u.wind < windup(&self.r, k.role) {
            return;
        }
        u.wind = 0.0;
        self.all[i].cd = 1.0 / self.rate_of(i, k);
        let mut dmg = self.dmg_of(i, k) * (1.0 + self.focus(i, k, d.kinds[self.shades[f].kind].light));
        if self.kit_attack(c, i, k, f, dmg) {
            return;
        }
        let foe = self.foe_id(f);
        let u = &mut self.all[i];
        if let Some((step, max)) = k.lock {
            u.lock = if u.locked == foe { minf(max, u.lock + step) } else { 0.0 };
            u.locked = foe;
            dmg *= 1.0 + u.lock;
        }
        let (id, kind, pos, aim) = (u.id, u.kind, u.pos, u.aim);
        if let Some(width) = k.line {
            let span = self.reach(c, i, k) + k.r;
            let end = pos + V2::from_angle(aim).mul(span);
            for j in self.within(c, Some(k), (pos + end).div(2.0), span / 2.0 + 0.5) {
                let b = &self.shades[j];
                let e = &d.kinds[b.kind];
                if closest_on(b.pos, pos, end).distance_to(b.pos) <= width + e.r {
                    self.hurt(c, j, dmg * k.edge(e.light), 1.0);
                    self.afflict(j, k.chill, k.stun);
                }
            }
            tell!(self, "line", "id" => Val::Id(id), "kind" => Val::Kind(kind), "pos" => Val::At(pos), "to" => Val::At(end), "dir" => Val::Num(aim), "width" => Val::Num(width));
        } else if k.role == Role::Melee {
            let hit = match k.cleave {
                Some(r) => self.within(c, Some(k), self.shades[f].pos, r),
                None => vec![f],
            };
            for j in hit {
                if !self.shades[j].lifted() {
                    let light = d.kinds[self.shades[j].kind].light;
                    self.hurt(c, j, dmg * k.edge(light), 1.0);
                    self.afflict(j, None, k.stun);
                    self.envenom(c, i, k, j);
                }
            }
            let at = self.shades[f].pos;
            tell!(self, "strike", "id" => Val::Id(id), "target" => Val::Id(foe), "kind" => Val::Kind(kind), "pos" => Val::At(at), "dir" => Val::Num(aim));
            if k.burst {
                self.finish(d, i);
            }
        } else {
            self.fire(d, i, f, dmg);
            if self.twice(c, i, k) {
                self.fire(d, i, f, dmg);
                self.shots.last_mut().unwrap().flight += 0.1;
            }
            if k.multi > 1 {
                let span = self.reach(c, i, k) + k.r;
                let mut rest: Vec<(f64, usize)> = vec![];
                self.each_near(d, c.land, pos, span + 0.5, |j, b| {
                    let e = &d.kinds[b.kind];
                    if j != f && k.can_hit(e.air) && b.pos.distance_to(pos) - e.r <= span {
                        rest.push((b.pos.distance_squared_to(pos), j));
                    }
                });
                rest.sort_by(|a, b| a.partial_cmp(b).unwrap());
                for &(_, j) in rest.iter().take(k.multi - 1) {
                    self.fire(d, i, j, dmg);
                }
            }
            tell!(self, "shoot", "id" => Val::Id(id), "kind" => Val::Kind(kind), "pos" => Val::At(pos), "dir" => Val::Num(aim));
        }
    }

    pub fn fire(&mut self, d: &Data, i: usize, f: usize, dmg: f64) {
        let u = &self.all[i];
        let edge = stats_of(&d.kinds, u);
        let k = &d.kinds[edge];
        let to = self.shades[f].pos;
        let lob = k.role == Role::Lob;
        let target = self.foe_id(f);
        self.shots.push(Shot {
            kind: u.kind,
            edge: Some(edge),
            flies: Flies::Plain,
            lob,
            splash: k.splash,
            pos: u.pos,
            from: u.pos,
            to,
            target,
            by: u.id,
            dmg,
            t: 0.0,
            flight: maxf(0.2, u.pos.distance_to(to) / if lob { 6.0 } else { self.r.SHOT_SPEED }),
            bounce: k.bounce,
            hop: false,
            sham: false,
            venom: k.venom.map_or(0.0, |n| n * u.power),
            been: if k.bounce > 0 { vec![target] } else { vec![] },
        });
    }

    // --- walking ---

    /// How fast a unit goes, as a part of its speed.
    fn haste(&self, c: &Ctx, i: usize) -> f64 {
        let u = &self.all[i];
        let mut k = 1.0 + u.aura_speed;
        if u.stim > 0.0 {
            k *= 1.0 + c.d.kinds[u.kind].spell(Spell::Stim).map_or(0.0, |a| a.speed);
        }
        let k = k * (1.0 + 0.0);
        let k = match c.other.shades.get(i) {
            Some(b) if b.exists => {
                if b.pinned() {
                    0.0
                } else {
                    k * if b.slow_t > 0.0 { 1.0 - b.slow } else { 1.0 }
                }
            }
            _ => k,
        };
        k * self.frenzy(i).1
    }

    pub fn walk(&mut self, c: &mut Ctx, i: usize, k: &Kind, to: V2, speed: f64, chase: bool) {
        let mut speed = if self.marching && !k.leads { minf(speed, self.pace) } else { speed };
        speed *= self.haste(c, i);
        if self.all[i].air || k.stride {
            let r = c.d.kinds[self.all[i].kind].r;
            let to = if k.stride && !self.marching { self.bear_off(c.d, c.land, i, r, to) } else { to };
            let u = &mut self.all[i];
            let dir = to - u.pos;
            u.pos = u.pos + dir.limit_length(speed * DT);
            if !chase && dir != ZERO {
                u.aim = dir.angle();
            }
            return;
        }
        let r = c.d.kinds[self.all[i].kind].r;
        let to = c.land.clamp_to_room(to, 0.35);
        let aim = self.waypoint(c.land, i, to, minf(r, self.r.WALL_R) - 0.03);
        let aim = if self.marching { aim } else { self.bear_off(c.d, c.land, i, r, aim) };
        let aim = self.way_round(c.d, c.land, i, r, aim, speed);
        let u = &mut self.all[i];
        let dir = aim - u.pos;
        let step = u.pos + dir.limit_length(speed * DT);
        u.pos = c.land.slide(u.pos, step, r);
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
        while w.i < w.pts.len() - 1 && u.pos.distance_squared_to(w.pts[w.i]) < self.r.NEAR_ENOUGH {
            w.i += 1;
        }
        if (tick + u.id) % self.r.LOOKS as i64 == 0 {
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

    /// Behind allies who stand and fight nobody queues: he bears off until his way is clear (sim/clash_side.gd).
    fn bear_off(&mut self, d: &Data, land: &Land, i: usize, r: f64, aim: V2) -> V2 {
        let (me, id) = (self.all[i].pos, self.all[i].id);
        let way = aim - me;
        let far = way.length();
        if far < 0.5 {
            return aim;
        }
        let span = minf(far, self.r.VEER_SEES);
        if (self.tick + id) % self.r.VEER_LOOKS as i64 == 0 {
            self.all[i].veer = self.veer(d, land, i, r, way, span);
        }
        let veer = self.all[i].veer;
        if veer == 0.0 {
            return aim;
        }
        me + V2::from_angle(way.angle() + veer).mul(span)
    }

    fn veer(&self, d: &Data, land: &Land, i: usize, r: f64, way: V2, span: f64) -> f64 {
        let u = &self.all[i];
        let over = self.stats(d, i).stride;
        let mut posts: Vec<(V2, f64)> = vec![];
        for &j in self.units.iter().chain(&self.turrets) {
            let x = &self.all[j];
            if j == i || if x.unit { x.push > 0.0 || x.air || self.untouched(d, j) || self.stats(d, j).stride != over } else { over } {
                continue;
            }
            let keep = r + d.kinds[x.kind].r - self.r.HUG;
            if x.pos.distance_to(u.pos) < span + keep {
                posts.push((x.pos - u.pos, keep));
            }
        }
        if posts.is_empty() {
            return 0.0;
        }
        let side = if u.veer != 0.0 {
            signf(u.veer) as f64
        } else {
            (if (u.pos.y as f64) < self.r.MIDDLE { -1.0 } else { 1.0 }) * if way.x > 0.0 { 1.0 } else { -1.0 }
        };
        let ahead = way.angle();
        for n in 0..=self.r.VEER_STEPS as i64 {
            for turn in [side, -side].into_iter().take(if n == 0 { 1 } else { 2 }) {
                let off = turn * n as f64 * self.r.VEER_STEP;
                let to = V2::from_angle(ahead + off);
                if n > 0 && !land.open((u.pos + to.mul(span)).floor()) {
                    continue;
                }
                let clear = posts.iter().all(|&(p, keep)| {
                    let along = p.dot(to);
                    !(along > 0.0 && along <= span && (p - to.mul(along)).length() < keep)
                });
                if clear {
                    return off;
                }
            }
        }
        0.0
    }

    /// Where a walker heads: `aim`, or the next step round those who stand in its way.
    fn way_round(&mut self, d: &Data, land: &Land, i: usize, r: f64, aim: V2, speed: f64) -> V2 {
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
        let pts = self.outline(d, land, i, r, aim);
        if pts.is_empty() {
            return aim;
        }
        let until = tick + (pts.len() as f64 * self.r.STRIDE / speed * R::TICK_HZ as f64 * 2.0) as i64 + R::TICK_HZ;
        let first = pts[0];
        self.all[i].round = Some(Round { pts, i: 0, until });
        first
    }

    /// The shorter way round the solid bodies touching `u` on its way to `aim`, in steps of STRIDE.
    fn outline(&self, d: &Data, land: &Land, i: usize, r: f64, aim: V2) -> Vec<V2> {
        let me = self.all[i].pos;
        let mut posts: Vec<(V2, f64)> = vec![];
        let mut first: Option<usize> = None;
        for &j in self.units.iter().chain(&self.turrets) {
            let x = &self.all[j];
            if j == i || x.unit && (x.push > 0.0 || x.walking || x.air || self.untouched(d, j) || self.stats(d, j).stride) {
                continue;
            }
            let keep = r + d.kinds[x.kind].r - self.r.HUG;
            let gap = me.distance_to(x.pos) - keep;
            if gap < 0.15 && (aim - me).dot(x.pos - me) > 0.0 && first.is_none_or(|f| gap < me.distance_to(posts[f].0) - posts[f].1) {
                first = Some(posts.len());
            }
            posts.push((x.pos, keep));
        }
        let Some(first) = first else { return vec![] };
        let body = minf(r, self.r.WALL_R) - 0.03;
        let mut best = vec![];
        let mut least = INF;
        for turn in [1.0, -1.0] {
            let mut at = first;
            let mut angle = (me - posts[at].0).angle();
            let mut seen = vec![first];
            let mut pts = vec![];
            for _ in 0..self.r.ROUND_STEPS as usize {
                angle += turn * self.r.STRIDE / posts[at].1;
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
                    let far = pts.len() as f64 * self.r.STRIDE + p.distance_to(aim);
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
}
