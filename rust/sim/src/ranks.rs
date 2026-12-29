//! sim/kit_humans_ranks.gd: what ranks do in a fight, for armies whose pack has them.
use crate::body::*;
use crate::data::{Data, Town};
use crate::side::*;
use crate::v2::*;

impl Side {
    /// R.ranks
    fn ranks(&self, grown: i64) -> i64 {
        if self.who.pack.ranks { (grown / self.r.RANK as i64).min(self.r.RANKS as i64) } else { 0 }
    }

    pub fn vet(&self, i: usize) -> i64 {
        self.ranks(self.all[i].grown.hp)
    }

    pub fn muster_ranks(&mut self, town: &Town) {
        let of = town.houses.iter().map(|h| self.ranks(h.grown.hp));
        self.vets = (of.clone().max().unwrap_or(0), of.sum());
    }

    /// One of ours who has just come.
    pub fn enlist(&self, d: &Data, u: &mut Body) {
        if !self.who.pack.ranks {
            return;
        }
        let k = &d.kinds[u.kind];
        let more = if let Some(rate) = k.drilled {
            rate * self.ranks(u.grown.hp) as f64
        } else {
            k.hails.map_or(0.0, |rate| rate * self.vets.1 as f64)
        };
        if more > 0.0 {
            u.quick = Some(u.quick.unwrap_or(0.0) + more);
        }
    }

    /// Once a tick: allies near one who honors deal more damage for each rank they have.
    pub fn honor(&mut self, d: &Data) {
        if !self.who.pack.ranks {
            return;
        }
        for n in 0..self.units.len() {
            let u = &self.all[self.units[n]];
            let (Some((radius, dmg)), pos) = (d.kinds[u.kind].honors.filter(|_| u.hp > 0.0), u.pos) else { continue };
            for m in 0..self.units.len() {
                let j = self.units[m];
                let vet = self.vet(j);
                let v = &mut self.all[j];
                if vet > 0 && v.pos.distance_to(pos) <= radius {
                    v.aura_dmg = maxf(v.aura_dmg, dmg * vet as f64);
                }
            }
        }
    }
}
