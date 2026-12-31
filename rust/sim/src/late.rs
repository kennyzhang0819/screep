//! sim/kit_late.gd: what pays off the longer a fight lasts. Those who get stronger as it goes on, huts that lay eggs, who makes eggs come
//! sooner, and beacons that call down buildings.
use crate::body::*;
use crate::data::{Data, Kind, Rise};
use crate::rules::DT;
use crate::side::*;
use crate::v2::*;

impl Side {
    pub fn warmth(&self) -> f64 {
        if self.cosy.1 >= self.tick - 1 { self.cosy.0 } else { 0.0 }
    }

    /// _sit: it lies where it was put.
    pub fn sit(&mut self, i: usize) {
        let u = &mut self.all[i];
        if u.order != Order::Hold {
            u.command(Order::Hold, u.pos, NONE);
            u.queue.clear();
        }
    }

    pub fn tick_late(&mut self, c: &mut Ctx, i: usize, k: &Kind) {
        if self.all[i].hp <= 0.0 {
            return;
        }
        if let Some(r) = k.rise.as_ref().filter(|r| self.all[i].risen < r.steps) {
            let u = &mut self.all[i];
            u.rise_t += 1;
            if u.rise_t >= r.ticks {
                u.rise_t = 0;
                self.step_up(i, r);
                let u = &self.all[i];
                tell!(self, "rise", "id" => Val::Id(u.id), "kind" => Val::Kind(u.kind), "pos" => Val::At(u.pos), "n" => Val::Id(u.risen));
            }
        }
        if let Some(more) = k.warms {
            self.cosy = (if self.cosy.1 == self.tick { maxf(self.cosy.0, more) } else { more }, self.tick);
        }
        if let Some(some) = k.upkeep {
            self.upkeep = (some, self.tick);
        }
        if k.lays.is_some() {
            if !k.lays_on {
                self.sit(i);
            }
            self.lay(c, i, k);
        }
        if k.calls.is_some() {
            self.sit(i);
            self.call_down(c, i, k);
        }
    }

    pub fn step_up(&mut self, i: usize, r: &Rise) {
        let step = self.r.EVEN;
        let u = &mut self.all[i];
        u.risen += 1;
        if r.rate {
            u.quick = Some(u.quick.unwrap_or(0.0) + r.step);
        }
        if r.dmg {
            u.more = Some(u.more.unwrap_or(0.0) + r.step);
        }
        if r.hp {
            if u.risen == 1 {
                u.rise_hp = even(u.max_hp * r.step, step);
            }
            u.tough += u.rise_hp;
            u.max_hp += u.rise_hp;
            u.hp += u.rise_hp;
            if u.expires.is_none() {
                self.whole += u.rise_hp;
            }
        }
    }

    /// An egg every so often, and with the last of them the hut falls in.
    fn lay(&mut self, c: &Ctx, i: usize, k: &Kind) {
        let p = k.lays.as_ref().unwrap();
        if self.bugs.is_empty() || self.shut_off(c, i) {
            return;
        }
        let warmth = self.warmth();
        let u = &mut self.all[i];
        let t = u.lay_t.unwrap_or(0.0) + DT * (1.0 + warmth);
        u.lay_t = Some(if t < p.every { t } else { 0.0 });
        if t < p.every {
            return;
        }
        let mut z = Zone::new(Does::Clutch, "clutch", u.pos, 0.5, 1.0);
        z.owner = u.id;
        self.add_zone(z);
    }

    pub fn drop_egg(&mut self, c: &Ctx, z: &Zone) {
        let d = c.d;
        let Some(i) = self.unit(z.owner).filter(|&i| self.all[i].hp > 0.0) else { return };
        let k = self.stats(d, i);
        let p = k.lays.as_ref().unwrap();
        let u = &mut self.all[i];
        let n = u.laid;
        u.laid += 1;
        let off = v2(self.ahead.x as f64 * (k.r + self.r.LAID_GAP) * (if k.lays_on { -1.0 } else { 1.0 }), self.r.LAID_BESIDE * [0.0, -1.0, 1.0][(n % 3) as usize]);
        let (by, kind, rank, like) = (u.id, u.kind, u.rank, (u.bulk, u.grown));
        let at = c.land.room_point(u.pos + off);
        let j = self.add_like(d, c.land, like, p.kind, at, rank);
        let of = d.kinds[p.kind].egg_of.len() as i64;
        let holds = self.rng.randi_range(0, of - 1) as usize;
        let y = &mut self.all[j];
        (y.pos, y.was, y.last, y.trod) = (at, at, at, at);
        y.expires = Some(p.life);
        y.sown = by;
        y.gone = true;
        y.holds = Some(holds);
        let id = y.id;
        tell!(self, "laid", "id" => Val::Id(id), "kind" => Val::Kind(kind), "pos" => Val::At(at), "by" => Val::Id(by), "holds" => Val::Id(holds as i64));
        if n + 1 >= p.n && !k.lays_on {
            self.finish(d, i);
        }
    }

    /// What comes down and where is settled when it is called: so far short of the nearest enemy.
    fn call_down(&mut self, c: &Ctx, i: usize, k: &Kind) {
        let p = k.calls.as_ref().unwrap();
        if self.bugs.is_empty() || self.shut_off(c, i) {
            return;
        }
        let u = &mut self.all[i];
        let t = u.call_t.unwrap_or(0.0) + DT;
        u.call_t = Some(if t < p.every { t } else { 0.0 });
        if t < p.every {
            return;
        }
        let (id, kind, pos, power) = (u.id, u.kind, u.pos, u.power);
        let (mut foe, mut bd) = (pos, INF);
        for &j in &self.bugs {
            let far = self.shades[j].pos.distance_squared_to(pos);
            if far < bd {
                bd = far;
                foe = self.shades[j].pos;
            }
        }
        let (gun, short) = p.of[self.rng.randi_range(0, p.of.len() as i64 - 1) as usize];
        let at = c.land.room_point(foe.move_toward(pos, short));
        let mut z = Zone::new(Does::Pod, "pod", at, 0.7, p.fall);
        (z.owner, z.gun, z.dmg, z.lasts) = (id, Some(gun), power, p.life);
        self.add_zone(z);
        tell!(self, "beacon", "id" => Val::Id(id), "kind" => Val::Kind(kind), "pos" => Val::At(at), "from" => Val::At(pos), "holds" => Val::Kind(c.d.gun(gun)));
    }

    /// It stands as one that a builder has set up. False if there is no room.
    pub fn set_down(&mut self, c: &Ctx, z: &Zone) -> bool {
        let Some(q) = self.build_spot(c, z.pos) else { return false };
        let (at, gun) = (q.middle(), z.gun.unwrap());
        let kind = c.d.gun(gun);
        let t = self.add_turret(c.d, kind, at, self.r.toughness(gun) * z.dmg, z.lasts);
        let t = &mut self.all[t];
        t.there = true;
        t.owner = z.owner;
        t.power = z.dmg;
        let id = t.id;
        tell!(self, "place", "id" => Val::Id(id), "kind" => Val::Kind(kind), "pos" => Val::At(at));
        self.keep_structures(c.d);
        true
    }

    /// In a pack with a limit on guns, or on the other structures, the oldest go once there are more.
    pub fn keep_structures(&mut self, d: &Data) {
        for (most, guns) in [(self.who.pack.guns, true), (self.who.pack.walls, false)] {
            if most <= 0 {
                continue;
            }
            let one = |t: &usize| self.all[*t].owner != NONE && self.all[*t].life > 0.0 && d.kinds[self.all[*t].kind].gun.is_some_and(|g| self.r.shoots(g) > 0.0) == guns;
            let list: Vec<usize> = self.turrets.iter().copied().filter(one).collect();
            for &t in list.iter().take(list.len().saturating_sub(most as usize)) {
                self.all[t].life = 0.0;
            }
        }
    }

    /// kit_humans_more.gd: a repair post heals everybody in reach whom no healer is at work on; of two only one heals a unit.
    pub fn simmer(&mut self, i: usize) {
        let tick = self.tick;
        let sip = self.r.SIP as i64;
        let t = &mut self.all[i];
        t.firing = tick < t.served;
        if (tick + t.id) % sip != 0 {
            return;
        }
        let (id, pos, power) = (t.id, t.pos, t.power);
        for n in 0..self.units.len() {
            let v = &mut self.all[self.units[n]];
            if v.hp <= 0.0 || v.hp >= v.max_hp || v.pos.distance_to(pos) > self.r.REPAIR_RANGE || v.heal_by != id && v.heal_tick >= tick - 1 {
                continue;
            }
            if v.fed_by != id && v.fed_tick >= tick - sip {
                continue;
            }
            v.fed_by = id;
            v.fed_tick = tick;
            v.hp = minf(v.max_hp, v.hp + self.r.REPAIR_HEAL * power * self.r.SIP * DT);
            crate::venom::cure(v, self.r.REPAIR_HEAL * power * self.r.SIP * DT, self.r.VENOM_CURE);
            let n = self.units[n];
            self.thaw(n, self.r.REPAIR_HEAL * power * self.r.SIP * DT);
            self.all[i].served = tick + sip + 1;
        }
    }
}
