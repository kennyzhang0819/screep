//! sim/kit_beasts_wild.gd: who drags the enemy to its jaws, eats the dead, or hatches young out of them.
use crate::body::*;
use crate::data::Kind;
use crate::rules::DT;
use crate::side::*;
use crate::v2::*;

impl Side {
    pub fn tick_wild(&mut self, c: &mut Ctx, i: usize, k: &Kind) {
        let Some((radius, pull, heavy)) = k.drags else { return };
        let u = &self.all[i];
        if u.hp <= 0.0 || u.target == NONE || u.walking || self.held(c, i) {
            return;
        }
        let at = u.pos;
        for j in self.near(c, at, radius) {
            let x = &c.other.all[j];
            let e = &c.d.kinds[x.kind];
            let b = &mut self.shades[j];
            if !x.unit || x.air || x.moded || e.unbowed || b.lifted() || b.hauled == self.tick || e.speed <= 0.0 {
                continue;
            }
            let e = &c.d.kinds[b.kind];
            let gap = b.pos.distance_to(at) - e.r - k.r - self.r.JAWS;
            if gap <= 0.0 {
                continue;
            }
            b.hauled = self.tick;
            b.pos = c.land.slide(b.pos, b.pos + (at - b.pos).normalized().mul(minf(gap, pull * (if e.light { 1.0 } else { heavy }) * DT)), e.r);
        }
    }

    /// after: what becomes of the dead of the last tick, ours first.
    pub fn after(&mut self, c: &Ctx) {
        if self.dead.is_empty() && c.other.dead.is_empty() {
            return;
        }
        let ours = std::mem::take(&mut self.dead);
        let (mut eaters, mut breeders) = (vec![], vec![]);
        for &i in &self.units {
            let u = &self.all[i];
            if u.hp > 0.0 && u.sham.is_none() {
                let k = &c.d.kinds[u.kind];
                if k.feasts.is_some() {
                    eaters.push(i);
                } else if k.breeds.is_some() {
                    breeders.push(i);
                }
            }
        }
        for &(at, ..) in ours.iter().chain(&c.other.dead) {
            self.feed_on(c, &eaters, at);
        }
        for &(at, ..) in ours.iter().filter(|x| x.1) {
            self.breed(c, &breeders, at);
        }
        self.dead = ours;
    }

    fn nearest_of(&self, list: &[usize], at: V2, takes: impl Fn(usize) -> Option<f64>) -> Option<usize> {
        let (mut best, mut bd) = (None, INF);
        for &i in list {
            let far = self.all[i].pos.distance_to(at);
            if far < bd && takes(i).is_some_and(|radius| far <= radius) {
                bd = far;
                best = Some(i);
            }
        }
        best
    }

    fn feed_on(&mut self, c: &Ctx, eaters: &[usize], at: V2) {
        let feast = |s: &Side, i: usize| c.d.kinds[s.all[i].kind].feasts.unwrap();
        let hungry = |i: usize| Some(feast(self, i)).filter(|p| self.all[i].hp < self.all[i].max_hp || self.all[i].ate < p.3).map(|p| p.0);
        let Some(i) = self.nearest_of(eaters, at, hungry) else { return };
        let (_, heal, dmg, most) = feast(self, i);
        let u = &mut self.all[i];
        u.hp = minf(u.max_hp, u.hp + u.max_hp * heal);
        if u.ate < most {
            u.ate += 1;
            u.more = Some(u.more.unwrap_or(0.0) + dmg);
        }
        let (id, kind, pos) = (u.id, u.kind, u.pos);
        tell!(self, "feast", "id" => Val::Id(id), "kind" => Val::Kind(kind), "pos" => Val::At(at), "to" => Val::At(pos));
    }

    fn breed(&mut self, c: &Ctx, breeders: &[usize], at: V2) {
        let Some(i) = self.nearest_of(breeders, at, |i| c.d.kinds[self.all[i].kind].breeds.as_ref().map(|y| y.every)) else { return };
        let y = c.d.kinds[self.all[i].kind].breeds.as_ref().unwrap();
        let u = &self.all[i];
        let (id, kind, rank, like) = (u.id, u.kind, u.rank, (u.bulk, u.grown));
        let to = self.theirs(c);
        for _ in 0..y.n {
            let j = self.add_like(c.d, c.land, like, y.kind, at, rank);
            self.all[j].expires = Some(y.life);
            self.all[j].command(Order::March, to, NONE);
        }
        tell!(self, "hatch", "id" => Val::Id(id), "kind" => Val::Kind(kind), "pos" => Val::At(at));
    }

    /// _hurt_squad: whoever bites one with thorns is hurt himself.
    pub fn prick(&mut self, c: &mut Ctx, j: usize) {
        let Some(i) = self.striker else { return };
        let x = &c.other.all[j];
        if !x.unit {
            return;
        }
        let Some(thorns) = c.other.stats(c.d, j).thorns else { return };
        let mut dmg = thorns * x.power;
        if c.other.find(self.all[i].id) != Some(i) || c.other.shades[i].hp <= 0.0 || self.all[i].hp <= 0.0 {
            return;
        }
        let b = &mut c.other.shades[i];
        if b.expose_t.unwrap_or(0.0) > 0.0 {
            dmg *= 1.0 + b.expose;
        }
        if b.dozes() {
            b.doze = Some(0.0);
        }
        let frail = if b.rend_t.unwrap_or(0.0) > 0.0 { b.rend } else { 0.0 };
        let dim = b.dim;
        if c.d.kinds[self.all[i].kind].heeds.is_some() {
            self.shock(c, i);
        }
        self.hurt_own_by(c.d, i, dmg, frail, false, dim);
        c.other.shades[i].hp = self.all[i].hp;
    }
}
