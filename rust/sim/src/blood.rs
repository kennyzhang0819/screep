//! sim/kit_humans_blood.gd: who pays health for what he does, and who gains by it.
use crate::body::*;
use crate::data::{Data, Kind};
use crate::rules::TICK_HZ;
use crate::side::*;
use crate::v2::*;

impl Side {
    pub fn tick_blood(&mut self, d: &Data, i: usize, k: &Kind) {
        let tick = self.tick;
        let u = &mut self.all[i];
        if let Some(dmg) = k.rage {
            let now = dmg * (1.0 - maxf(0.0, u.hp) / u.max_hp);
            if now != u.raged {
                u.more = Some(u.more.unwrap_or(0.0) + now - u.raged);
                u.raged = now;
            }
        }
        if let Some((_, least)) = k.stands {
            if u.stood == tick - 1 && u.hp < u.max_hp * least {
                self.finish(d, i);
            }
        }
    }

    /// fallen: one who stands lives on for a while, once.
    pub fn stand_up(&mut self, d: &Data, i: usize) {
        let u = &mut self.all[i];
        let Some((time, _)) = d.kinds[u.kind].stands else { return };
        if u.hp > 0.0 || u.eaten || u.sham.is_some() || u.stood != NEVER {
            return;
        }
        u.stood = self.tick + (time * TICK_HZ as f64).round() as i64;
        u.hp = 1.0;
        let (id, kind, pos) = (u.id, u.kind, u.pos);
        tell!(self, "stand", "id" => Val::Id(id), "kind" => Val::Kind(kind), "pos" => Val::At(pos));
    }

    pub fn affords(&self, i: usize, n: f64) -> bool {
        self.all[i].hp > n * self.all[i].power * self.r.BLOOD_SPARE
    }

    /// pay: one of ours pays health for something, and never the last of it.
    pub fn bleed(&mut self, c: &mut Ctx, i: usize, n: f64) {
        let u = &mut self.all[i];
        let paid = minf(n, u.hp - 1.0);
        if paid <= 0.0 {
            return;
        }
        u.hp -= paid;
        let (id, kind, pos) = (u.id, u.kind, u.pos);
        tell!(self, "pay", "id" => Val::Id(id), "kind" => Val::Kind(kind), "pos" => Val::At(pos), "n" => Val::Num(paid));
        for m in 0..self.units.len() {
            let v = self.units[m];
            let x = &mut self.all[v];
            if x.hp <= 0.0 {
                continue;
            }
            let k = &c.d.kinds[x.kind];
            let far = x.pos.distance_to(pos);
            if let Some((radius, share)) = k.tithe {
                if far <= radius {
                    x.hp = minf(x.max_hp, x.hp + paid * share);
                }
            } else if k.heeds.is_some_and(|heeds| far <= heeds) {
                self.shock(c, v);
            }
        }
    }

    pub fn twice(&mut self, c: &mut Ctx, i: usize, k: &Kind) -> bool {
        let Some(pays) = k.twice.filter(|&n| self.affords(i, n)) else { return false };
        self.bleed(c, i, pays * self.all[i].power);
        true
    }
}

/// swathe: a part of what he heals stays on the healed as a shield.
pub fn swathe(k: &Kind, power: f64, x: &mut Body, healed: f64) {
    if let Some((share, most, time)) = k.swathes {
        x.ward = minf(most * power, if x.ward_t > 0.0 { x.ward } else { 0.0 } + healed * share);
        x.ward_t = maxf(x.ward_t, time);
    }
}

pub fn hurry(k: &Kind, x: &Body) -> f64 {
    k.rushes.map_or(1.0, |more| 1.0 + more * (1.0 - maxf(0.0, x.hp) / x.max_hp))
}

pub const NEVER: i64 = -9;
