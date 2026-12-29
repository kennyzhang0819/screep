//! sim/kit_plants_bonds.gd: Bindweeds, Tangle Lilies, Dewcups, Dew Lenses and the Mother Tree.
use crate::body::*;
use crate::data::{Ability, Data, Kind};
use crate::rules::{DT, TICK_HZ};
use crate::side::*;
use crate::v2::*;

/// What ties a body to others of its side.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Tie {
    pub by: i64,
    pub to: i64, // the last tick it holds
    pub part: f64,
}

pub const LOOSE: Tie = Tie { by: NONE, to: -1, part: 0.0 };

impl Side {
    pub fn tick_bonds(&mut self, i: usize, k: &Kind) {
        if self.all[i].hp <= 0.0 {
            return;
        }
        let tick = self.tick;
        if let Some(p) = k.dew {
            self.dew(i, p);
        }
        if let Some(more) = k.gleam {
            let u = &mut self.all[i];
            let lit = u.bark > 0.0 || u.ward_t > 0.0;
            if lit != u.lit {
                u.lit = lit;
                u.more = Some(u.more.unwrap_or(0.0) + if lit { more } else { -more });
            }
        }
        if let Some((_, back)) = k.grove {
            self.grove = (if self.grove.1 == tick { maxf(self.grove.0, back) } else { back }, tick);
        }
    }

    /// Shields the ally near it that has the least left, of those hit a moment ago.
    fn dew(&mut self, i: usize, (radius, soak, time, every): (f64, f64, f64, f64)) {
        let u = &mut self.all[i];
        u.dew_cd = maxf(0.0, u.dew_cd - DT);
        if u.dew_cd > 0.0 || (self.tick + u.id) % 3 != 0 {
            return;
        }
        let (id, kind, pos, power) = (u.id, u.kind, u.pos, u.power);
        let since = (self.tick - self.r.SORE_FOR as i64).max(0);
        let (mut best, mut low) = (None, INF);
        for &v in &self.units {
            let x = &self.all[v];
            let k = (x.hp + x.bark) / (x.max_hp + x.max_bark);
            if k < low && x.hp > 0.0 && x.id != id && x.ward_t <= 0.0 && x.sore >= since && x.pos.distance_to(pos) <= radius {
                (best, low) = (Some(v), k);
            }
        }
        let Some(v) = best else { return };
        self.all[i].dew_cd = every;
        let x = &mut self.all[v];
        (x.ward, x.ward_t) = (soak * power, time);
        let (to, bug) = (x.pos, x.id);
        tell!(self, "dew", "id" => Val::Id(id), "kind" => Val::Kind(kind), "pos" => Val::At(pos), "to" => Val::At(to), "bug" => Val::Id(bug));
    }

    /// Ties together all of theirs round a place.
    pub fn tangle(&mut self, c: &mut Ctx, i: usize, a: &Ability, at: V2) {
        let to = self.tick + (a.time * TICK_HZ as f64).round() as i64;
        for j in self.near(c, at, a.radius) {
            if c.other.all[j].unit {
                c.other.all[j].knot = Tie { by: self.all[i].id, to, part: a.share };
            }
        }
    }

    /// soften: whoever is tied to one who is hit has a part of it.
    pub fn shared(&mut self, d: &Data, i: usize, dmg: f64) {
        let (tick, id, knot) = (self.tick, self.all[i].id, self.all[i].knot);
        if knot.to < tick {
            return;
        }
        for v in self.units.clone() {
            let x = &self.all[v];
            if x.id != id && x.hp > 0.0 && x.knot.by == knot.by && x.knot.to >= tick {
                self.hurt_own_by(d, v, dmg * knot.part, 0.0, true, false);
            }
        }
    }
}
