//! sim/kit_plants_venom.gd: poison, who is quicker for it, bursts it, or passes it on.
use crate::body::*;
use crate::data::{Data, Kind};
use crate::rules::DT;
use crate::side::*;
use crate::v2::*;

impl Side {
    pub fn tick_venom(&mut self, c: &Ctx, i: usize, k: &Kind) {
        let Some((rate, max)) = k.reaps.filter(|_| (self.tick + self.all[i].id) % self.r.VENOM_COUNT as i64 == 0) else { return };
        let n = c.other.units.iter().filter(|&&x| c.other.all[x].hp > 0.0 && c.other.all[x].venom > 0.0).count() as i64;
        let n = n.min(max as i64);
        let u = &mut self.all[i];
        if n != u.reaped {
            u.quick = Some(u.quick.unwrap_or(0.0) + (n - u.reaped) as f64 * rate);
            u.reaped = n;
        }
    }

    /// add: stacks more for one of theirs, and a part of them for each he is tied to.
    pub fn poison(&mut self, c: &mut Ctx, j: usize, mut n: f64) {
        if n <= 0.0 || !c.other.all[j].unit || c.other.all[j].hp <= 0.0 {
            return;
        }
        let (id, tick) = (self.foe_id(j), self.tick);
        if self.embers.as_ref().is_some_and(|l| l.iter().any(|e| e.0 == id && e.2 >= tick - 1)) {
            n *= self.r.VENOM_MARKED;
        }
        let x = &mut c.other.all[j];
        x.venom += n;
        let (knot, own) = (x.knot, x.id);
        if knot.to >= tick {
            for k in 0..c.other.units.len() {
                let v = c.other.units[k];
                let v = &mut c.other.all[v];
                if v.id != own && v.hp > 0.0 && v.knot.by == knot.by && v.knot.to >= tick {
                    v.venom += n * knot.part;
                }
            }
        }
    }

    /// _envenom: what a blade does with it.
    pub fn envenom(&mut self, c: &mut Ctx, i: usize, k: &Kind, j: usize) {
        if let Some(each) = k.bursts {
            let x = &mut c.other.all[j];
            if x.venom > 0.0 && x.hp > 0.0 {
                let n = std::mem::take(&mut x.venom);
                let (pos, bug) = (self.shades[j].pos, self.foe_id(j));
                tell!(self, "venom", "pos" => Val::At(pos), "bug" => Val::Id(bug), "n" => Val::Num(n));
                self.hurt_by(c, j, n * each, 1.0, true);
            }
        }
        if let Some(n) = k.venom {
            let n = n * self.all[i].power;
            self.poison(c, j, n);
        }
    }

    /// work: once a tick for all of ours, and what becomes of that of their dead.
    pub fn sicken(&mut self, c: &mut Ctx) {
        for n in 0..self.units.len() {
            let i = self.units[n];
            let u = &mut self.all[i];
            if u.venom > 0.0 && u.hp > 0.0 {
                let bite = u.venom * self.r.VENOM_BITE * DT;
                if bite >= u.hp {
                    self.finish(c.d, i);
                } else {
                    u.hp -= bite;
                }
            }
        }
        for n in 0..c.other.dead.len() {
            let (at, _, left, ..) = c.other.dead[n];
            if left > 0.0 {
                self.seed(c, at, left);
            }
        }
    }

    fn seed(&mut self, c: &mut Ctx, at: V2, left: f64) {
        let d: &Data = c.d;
        let by = self.units.iter().map(|&i| &self.all[i]).filter(|u| u.hp > 0.0 && u.sham.is_none()).find_map(|u| d.kinds[u.kind].seeds.filter(|p| u.pos.distance_to(at) <= p.0));
        let Some((_, reach, n, part)) = by else { return };
        let mut near: Vec<(f64, i64, usize)> = self.near(c, at, reach).into_iter().filter(|&j| c.other.all[j].unit && c.other.all[j].hp > 0.0).map(|j| (self.shades[j].pos.distance_squared_to(at), self.foe_id(j), j)).collect();
        near.sort_by(|a, b| a.0.total_cmp(&b.0).then(a.1.cmp(&b.1)));
        near.truncate(n as usize);
        for &(_, _, j) in &near {
            self.poison(c, j, left * part);
        }
        if !near.is_empty() {
            let to = near.iter().map(|x| self.shades[x.2].pos).collect();
            tell!(self, "seeds", "pos" => Val::At(at), "to" => Val::Places(to));
        }
    }
}

/// Healing takes it off.
pub fn cure(x: &mut crate::body::Body, healed: f64, cure: f64) {
    if x.venom > 0.0 {
        x.venom = maxf(0.0, x.venom - healed * cure);
    }
}
