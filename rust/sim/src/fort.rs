//! sim/kit_humans_more.gd and sim/kit_humans_heroes.gd: a Prowler's shock, a Harpooner's hook, and bombs that stick to an enemy. Mines too.
use crate::body::*;
use crate::data::{Ability, Data, Kind};
use crate::rules::DT;
use crate::side::*;
use crate::v2::*;

/// One on his cable.
#[derive(Clone, Debug)]
pub struct Reel {
    pub from: V2,
    pub at: V2,
    pub to: V2,
    pub t: f64,
    pub out: f64,
    pub fly: f64,
    pub dmg: f64,
    pub then: Option<(Order, V2, i64)>, // what he was told on the way
}

impl Side {
    // --- kit_humans_fort.gd: units that are buildings, and shelter near all of them ---

    pub fn tick_fort(&mut self, i: usize, k: &Kind, d: &Data) {
        if self.all[i].hp <= 0.0 {
            return;
        }
        if k.building && k.speed <= 0.0 {
            self.sit(i);
        }
        let Some((radius, cut)) = k.shelter.filter(|_| self.sheltered != self.tick) else { return };
        self.sheltered = self.tick;
        let guns = self.turrets.iter().map(|&t| &self.all[t]).filter(|t| t.owner != NONE && t.hp > 0.0);
        let own = self.units.iter().map(|&u| &self.all[u]).filter(|u| u.hp > 0.0 && d.kinds[u.kind].building);
        let at: Vec<V2> = guns.chain(own).map(|b| b.pos).collect();
        for &u in &self.units {
            let u = &mut self.all[u];
            if at.iter().any(|b| u.pos.distance_squared_to(*b) <= radius * radius) {
                u.aura_cut = maxf(u.aura_cut, cut);
            }
        }
    }

    // --- prowler ---

    /// soften: whoever bites one of these sets off its charge in all on the ground round it, and some lose it at any hit.
    pub fn jolt(&mut self, c: &mut Ctx, j: usize) {
        let x = &c.other.all[j];
        if !x.unit || c.d.kinds[x.kind].jolt.is_none() || c.d.kinds[x.kind].heeds.is_none() && !self.striker.is_some_and(|i| c.other.find(self.all[i].id) == Some(i)) {
            return;
        }
        let him = &mut *c.other;
        him.shock(&mut Ctx { d: c.d, land: c.land, other: self }, j);
    }

    /// What is left of a shot at somebody who may carry a door before him.
    pub fn stopped(&self, c: &Ctx, j: usize, from: V2) -> f64 {
        let x = &c.other.all[j];
        if !x.unit {
            return 1.0;
        }
        match c.other.stats(c.d, j).door {
            Some((cut, front)) if V2::from_angle(x.face).dot((from - x.pos).normalized()) >= front => 1.0 - cut,
            _ => 1.0,
        }
    }

    /// _jolt, once it is ready.
    pub fn shock(&mut self, c: &mut Ctx, i: usize) {
        let k = self.stats(c.d, i);
        let Some((radius, dmg, every)) = k.jolt.filter(|_| self.tick >= self.all[i].jolt_at) else { return };
        self.all[i].jolt_at = self.tick + (every / DT).round() as i64;
        let dmg = dmg * self.dmg_of(i, k) / k.dmg;
        let (id, kind, pos) = (self.all[i].id, self.all[i].kind, self.all[i].pos);
        let hit = self.within(c, Some(k), pos, radius);
        let to = hit.iter().map(|&n| self.shades[n].pos).collect();
        for n in hit {
            self.hurt(c, n, dmg, 1.0);
        }
        tell!(self, "jolt", "id" => Val::Id(id), "kind" => Val::Kind(kind), "pos" => Val::At(pos), "radius" => Val::Num(radius), "to" => Val::Places(to));
    }

    // --- harpooner ---

    pub fn can_hook(&self, c: &Ctx, i: usize, at: V2) -> bool {
        self.all[i].reel.is_none() && self.all[i].pos.distance_to(c.land.room_point(at)) > 1.0
    }

    pub fn hook(&mut self, c: &Ctx, i: usize, a: &Ability, at: V2, power: f64) {
        let to = c.land.room_point(at);
        let from = self.all[i].pos;
        let far = from.distance_to(to);
        self.all[i].reel = Some(Reel { from, at: from, to, t: 0.0, out: far / a.hook, fly: far / a.speed, dmg: a.dmg * power, then: None });
        self.hang(i);
    }

    /// While he braces and flies he does nothing else.
    fn hang(&mut self, i: usize) {
        let u = &mut self.all[i];
        u.command(Order::Hold, u.pos, NONE);
        u.reeled = true;
        u.queue.clear();
        u.wind = 0.0;
        u.cd = maxf(u.cd, 0.1);
        let r = u.reel.as_ref().unwrap();
        u.aim = (r.to - r.from).angle();
    }

    fn come_down(&mut self, i: usize, at: V2) {
        let u = &mut self.all[i];
        (u.pos, u.last) = (at, at);
        u.queue.clear();
        u.stand(at);
        u.wind = 0.0;
    }

    pub fn haul(&mut self, c: &mut Ctx, i: usize, k: &Kind) {
        let u = &mut self.all[i];
        let Some(r) = &mut u.reel else { return };
        if u.pos.distance_to(r.at) > 1.0 {
            // Something else has moved him: he lets go of the cable.
            u.reel = None;
            if u.air {
                u.air = false;
                let at = c.land.room_point(u.pos);
                self.come_down(i, at);
            }
            return;
        }
        if !u.reeled {
            r.then = Some((u.order, u.order_at, u.order_target));
        }
        self.hang(i);
        let u = &mut self.all[i];
        let r = u.reel.as_mut().unwrap();
        r.t += DT;
        if r.t < r.out {
            r.at = u.pos;
            return;
        }
        if !u.air {
            u.air = true;
            r.from = u.pos;
            let (id, kind, pos, to) = (u.id, u.kind, u.pos, r.to);
            tell!(self, "reel", "id" => Val::Id(id), "kind" => Val::Kind(kind), "pos" => Val::At(pos), "to" => Val::At(to));
        }
        let u = &mut self.all[i];
        let r = u.reel.as_mut().unwrap();
        let part = minf(1.0, (r.t - r.out) / r.fly);
        u.pos = r.from.lerp(r.to, part);
        r.at = u.pos;
        if part < 1.0 {
            return;
        }
        u.air = false;
        let r = u.reel.take().unwrap();
        self.come_down(i, r.to);
        let a = k.spell(crate::data::Spell::Harpoon).unwrap();
        for j in self.within(c, Some(k), r.to, a.radius) {
            let b = &mut self.shades[j];
            b.stun = maxf(b.stun, a.stun);
            self.strike(c, j, r.dmg);
        }
        tell!(self, "boom", "pos" => Val::At(r.to), "radius" => Val::Num(a.radius), "kind" => Val::Word("harpooner".into()));
        if let Some((what, at, target)) = r.then {
            self.order(c, i, what, at);
            self.all[i].order_target = target;
        }
    }

    // --- saboteur ---

    /// _mark: the one nearest `at` with no bomb on it yet.
    pub fn unfused(&self, c: &Ctx, at: V2) -> Option<usize> {
        let (mut best, mut bd) = (None, INF);
        self.each_near(c.d, c.land, at, self.r.PICK, |j, b| {
            let far = b.pos.distance_to(at) - c.d.kinds[b.kind].r;
            if far < bd && !b.fused {
                bd = far;
                best = Some(j);
            }
        });
        best
    }

    pub fn stick(&mut self, i: usize, a: &Ability, j: usize, power: f64, mut z: Zone) {
        let to = self.shades[j].pos;
        let from = self.all[i].pos;
        let fly = self.r.THROW + maxf(0.1, from.distance_to(to) / 13.0);
        let b = &mut self.shades[j];
        b.fused = true;
        z.does = Does::Fuse;
        z.name = "fuse".into();
        (z.target, z.pos, z.from, z.fly, z.span) = (first_id(1 - self.seat) + j as i64, to, from, fly, fly);
        (z.t, z.time, z.least) = (a.time + fly, a.time, b.hp);
        (z.dmg, z.dps, z.lasts, z.slow) = (a.dmg * power, 0.0, a.most * power, a.share);
        (z.arm, z.far, z.radius, z.stun, z.spell) = (a.radius, a.grow, a.radius, 0.0, true);
        self.add_zone(z);
    }

    /// _fuse: the bomb rides on its enemy and swells with all the health he loses. In the zone `least` is his health at the last look, `dps` what has
    /// come to it, `lasts` the most of that, `slow` the share, `arm` how wide it is at first and `far` by how much it can grow. True once it goes off.
    pub fn fuse(&mut self, c: &mut Ctx, z: &mut Zone) -> bool {
        let on = self.find(z.target);
        let gone = on.is_none_or(|j| !self.shades[j].fused);
        let hp = on.map_or(0.0, |j| self.shades[j].hp);
        if let (Some(j), false) = (on, gone) {
            z.pos = self.shades[j].pos;
        }
        if z.fly > 0.0 {
            z.fly -= DT;
            z.least = hp;
            z.t = maxf(z.t, DT);
            return false;
        }
        if !gone {
            let now = maxf(0.0, hp);
            z.dps = minf(z.lasts, z.dps + maxf(0.0, z.least - now) * z.slow);
            z.least = now;
            z.radius = z.arm + z.far * z.dps / z.lasts;
        }
        if !gone && hp > 0.0 && z.t > 0.0 {
            return false;
        }
        z.dmg += z.dps;
        if !gone {
            self.shades[on.unwrap()].fused = false;
        }
        self.blow(c, z);
        z.t = 0.0;
        true
    }

    // --- minelayer ---

    /// mine_spot and _lay_mine.
    pub fn lay_mine(&mut self, c: &mut Ctx, i: usize, k: &Kind) {
        let p = k.mine.as_ref().unwrap();
        if self.marching {
            return;
        }
        let u = &self.all[i];
        let (id, pos, power) = (u.id, u.pos, u.power);
        let mut at = pos;
        if let Some((ahead, reach)) = p.ahead {
            let list = self.near(c, pos, reach);
            let (mut foe, mut bd) = (None, INF);
            for j in self.low(c, list) {
                let far = self.shades[j].pos.distance_to(pos);
                if far < bd && c.other.all[j].unit {
                    bd = far;
                    foe = Some(self.shades[j].pos);
                }
            }
            let Some(foe) = foe else { return };
            let side = [0.0, 1.2, -1.2][((self.tick + id) % 3) as usize];
            at = c.land.room_point(foe.move_toward(pos, ahead) + v2(0.0, p.radius * side));
        }
        let mut own = 0;
        for z in self.zones.iter().filter(|z| z.does == Does::Mine) {
            own += (z.owner == id) as i64;
            if z.pos.distance_to(at) < p.radius {
                return;
            }
        }
        if own >= p.max {
            return;
        }
        self.all[i].lay_cd = p.every;
        let mut z = Zone::new(Does::Mine, "mine", at, p.radius, 1e6);
        (z.owner, z.dmg, z.arm, z.low) = (id, p.dmg * power * (1.0 + 0.0), self.r.MINE_ARM, k.grounded());
        self.add_zone(z);
    }

    pub fn mine(&mut self, c: &mut Ctx, z: &mut Zone) {
        if z.t <= 0.0 {
            return;
        }
        z.arm -= DT;
        if z.arm > 0.0 {
            return;
        }
        let mut near = self.near(c, z.pos, self.r.MINE_TRIP);
        if z.low {
            near = self.low(c, near);
        }
        if !near.is_empty() {
            z.t = 0.0;
            z.arm = 0.0;
            self.blow(c, z);
        }
    }
}
