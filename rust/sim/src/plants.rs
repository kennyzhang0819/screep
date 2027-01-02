//! sim/kit_plants_more.gd and sim/kit_plants_heroes.gd: Heartwoods, Glass Buds, Ember Poppies, Gourd Rollers, Hush Mosses, Grave Blooms and
//! Blight Lords, whoever has what they can do.
use crate::body::*;
use crate::data::{Data, Kind, Role, Whom};
use crate::land::Land;
use crate::rules::DT;
use crate::side::*;
use crate::v2::*;

const FEED: f64 = 8.0; // Knacks.FEED

impl Side {
    /// The share of its shield a plant gets back a second near a Heartwood.
    pub fn fed(&self, d: &Data, i: usize) -> f64 {
        let u = &self.all[i];
        if d.kinds[u.kind].pack != "plants" || !self.feeders.iter().any(|at| at.distance_squared_to(u.pos) <= FEED * FEED) {
            return 0.0;
        }
        self.root.and_then(|r| self.stats(d, r).feed).unwrap_or(0.0)
    }

    pub fn tick_plants_more(&mut self, c: &mut Ctx, i: usize, k: &Kind) {
        if let Some((radius, rate, max)) = k.link {
            if (self.tick + self.all[i].id) % 8 == 0 {
                let (id, kind, pos) = (self.all[i].id, self.all[i].kind, self.all[i].pos);
                let links: Vec<i64> = self.units.iter().map(|&v| &self.all[v]).filter(|v| v.id != id && v.kind == kind && v.hp > 0.0 && v.pos.distance_to(pos) <= radius).map(|v| v.id).collect();
                let gain = rate * minf(max, links.len() as f64);
                let u = &mut self.all[i];
                u.links = links;
                if gain != u.linked {
                    u.quick = Some(u.quick.unwrap_or(0.0) + gain - u.linked);
                    u.linked = gain;
                }
            }
        }
        if let Some((radius, more)) = k.ember {
            self.mark(c, i, radius, more);
        }
        if let Some((radius, step, max)) = k.court {
            if (self.tick + self.all[i].id) % 6 == 0 {
                let (id, pos) = (self.all[i].id, self.all[i].pos);
                let n = self.units.iter().map(|&v| &self.all[v]).filter(|v| v.id != id && v.hp > 0.0 && v.pos.distance_to(pos) <= radius).count() as i64;
                let n = n.min(max as i64);
                let u = &mut self.all[i];
                u.more = Some(u.more.unwrap_or(0.0) + (n - u.court) as f64 * step);
                u.court = n;
            }
        }
    }

    /// _ember: keeps one enemy marked until it dies or leaves.
    fn mark(&mut self, c: &mut Ctx, i: usize, radius: f64, more: f64) {
        let (id, kind, pos) = (self.all[i].id, self.all[i].kind, self.all[i].pos);
        let held = self.all[i].ember.max(NONE);
        let mut b = self.find(held);
        let mut gone = b.is_none_or(|j| self.shades[j].hp <= 0.0 || self.shades[j].pos.distance_to(pos) > radius + 1.0);
        if (self.tick + id) % if gone { 6 } else { 60 } == 0 {
            let tick = self.tick;
            if let Some(lit) = &mut self.embers {
                lit.retain(|e| e.2 >= tick - 1);
            }
            let mut best: Option<usize> = None;
            self.each_near(c.d, c.land, pos, radius, |j, x| {
                let who = self.foe_id(j);
                let free = who == held || !self.embers.as_ref().is_some_and(|l| l.iter().any(|e| e.0 == who));
                if c.other.all[j].unit && free && best.is_none_or(|n| x.hp > self.shades[n].hp) {
                    best = Some(j);
                }
            });
            // It leaves one for another only if that is far tougher.
            if let Some(j) = best.filter(|&j| gone || b != Some(j) && self.shades[j].hp > self.shades[b.unwrap()].hp * 2.0) {
                if let Some(lit) = &mut self.embers {
                    lit.retain(|e| e.0 != held);
                }
                b = Some(j);
                gone = false;
                let (bug, to) = (self.foe_id(j), self.shades[j].pos);
                self.all[i].ember = bug;
                tell!(self, "ember", "id" => Val::Id(id), "kind" => Val::Kind(kind), "pos" => Val::At(pos), "to" => Val::At(to), "bug" => Val::Id(bug));
            }
        }
        if gone {
            self.all[i].ember = NONE;
            return;
        }
        let bug = self.foe_id(b.unwrap());
        let now = (bug, more, self.tick);
        let lit = self.embers.get_or_insert_default();
        match lit.iter_mut().find(|e| e.0 == bug) {
            Some(e) => *e = now,
            None => lit.push(now),
        }
    }

    /// Whether the aura of `i` for some is for `v`: a finisher of a pack may lift only those who grow.
    pub fn lifts(&self, d: &Data, i: usize, whom: &Whom, v: usize) -> bool {
        if self.who.pack.lifts.contains(&self.all[i].kind) {
            d.grow.kin.contains(&self.all[v].kind)
        } else if self.who.pack.feasts.contains(&self.all[i].kind) {
            d.grow.fed.contains(&self.all[v].kind)
        } else { d.kinds[self.all[v].kind].is_one(whom) }
    }

    /// How much farther one reaches somebody whom an Ember Poppy has marked.
    pub fn ember_reach(&self, c: &Ctx, i: usize, k: &Kind, j: usize) -> f64 {
        let Some(lit) = &self.embers else { return 0.0 };
        if !matches!(k.role, Role::Ranged | Role::Lob | Role::Beam) || k.range <= 1.0 || k.line.is_some() || k.circle.is_some() || self.all[i].air && !c.land.open(self.all[i].pos.floor()) {
            return 0.0;
        }
        let id = self.foe_id(j);
        lit.iter().find(|e| e.0 == id && e.2 >= self.tick - 1).map_or(0.0, |e| e.1)
    }

    /// Whom of those marked it can reach: the one it is at already, else the nearest.
    pub fn lit(&self, c: &Ctx, i: usize, k: &Kind, held: i64) -> Option<usize> {
        let (pos, reach) = (self.all[i].pos, self.reach(c, i, k));
        let wide = |j: usize| c.d.kinds[self.shades[j].kind].r;
        let hits = |j: usize| self.shades[j].hp > 0.0 && k.can_hit(c.d.kinds[self.shades[j].kind].air);
        let more = |j: usize| self.ember_reach(c, i, k, j);
        if let Some(j) = self.find(held).filter(|&j| hits(j) && more(j) > 0.0 && self.shades[j].pos.distance_to(pos) - k.r - wide(j) <= reach + more(j)) {
            return Some(j);
        }
        let (mut best, mut bd) = (None, INF);
        for j in self.embers.iter().flatten().filter_map(|e| self.find(e.0)).filter(|&j| hits(j)) {
            let gap = pos.distance_to(self.shades[j].pos) - k.r - wide(j);
            if more(j) > 0.0 && gap < bd && gap <= reach + more(j) {
                bd = gap;
                best = Some(j);
            }
        }
        best
    }

    /// _puller: who taunts one of ours, if it can hit him.
    pub fn puller(&self, c: &Ctx, i: usize, k: &Kind) -> Option<usize> {
        let b = c.other.shades.get(i).filter(|b| b.exists && b.taunt_t > 0.0)?;
        self.find(b.taunt).filter(|&j| self.shades[j].hp > 0.0 && k.can_hit(c.d.kinds[self.shades[j].kind].air))
    }

    /// Where a web covers the most who attack.
    pub fn quiet(&self, c: &mut Ctx, i: usize, reach: f64, radius: f64) -> Option<V2> {
        let foes = self.near(c, self.all[i].pos, reach);
        let foes = self.low(c, foes);
        let (mut best, mut most) = (None, 2);
        for n in (0..foes.len()).step_by((foes.len() / 10).max(1)) {
            let b = &self.shades[foes[n]];
            if !b.biting || self.zones.iter().any(|z| z.does == Does::Hush && z.pos.distance_to(b.pos) < z.radius * 1.5) {
                continue;
            }
            let there = self.near(c, b.pos, radius);
            let all = self.low(c, there).into_iter().filter(|&j| self.shades[j].biting && !self.steady(c.d, j)).count();
            if all > most {
                most = all;
                best = Some(b.pos);
            }
        }
        best
    }

    /// A gourd sets off for the thickest of those in reach.
    #[allow(clippy::too_many_arguments)]
    pub fn roll_gourd(&mut self, c: &mut Ctx, i: usize, k: &Kind, f: usize, dmg: f64, radius: f64, speed: f64) {
        let Some(j) = self.clump(c, i, k, f, radius) else {
            self.all[i].cd = 0.4; // rock in the way: look again soon
            return;
        };
        let to = self.shades[j].pos;
        let target = self.foe_id(j);
        let u = &mut self.all[i];
        u.aim = (to - u.pos).angle();
        let (id, kind, pos, aim) = (u.id, u.kind, u.pos, u.aim);
        let mut z = Zone::new(Does::Gourd, "gourd", pos, radius, pos.distance_to(to) / speed + 1.5);
        (z.owner, z.to, z.target, z.speed, z.dmg, z.edge, z.low, z.way) = (id, to, target, speed, dmg, (k.dmg, k.bonus), true, aim);
        self.add_zone(z);
        tell!(self, "shoot", "id" => Val::Id(id), "kind" => Val::Kind(kind), "pos" => Val::At(pos), "dir" => Val::Num(aim));
    }

    /// The one on open ground in reach with the most others round it.
    fn clump(&self, c: &mut Ctx, i: usize, k: &Kind, f: usize, radius: f64) -> Option<usize> {
        let pos = self.all[i].pos;
        let far = self.reach(c, i, k) + k.r;
        let foe = &self.shades[f];
        if (self.all[i].order == Order::Attack || pos.distance_to(foe.pos) - c.d.kinds[foe.kind].r > far) && c.land.clear_line(pos, foe.pos, 0.0) {
            return Some(f);
        }
        let foes = self.near(c, pos, far);
        let foes = self.low(c, foes);
        let (mut best, mut most): (Option<usize>, usize) = (None, 0);
        for n in (0..foes.len()).step_by((foes.len() / 24).max(1)) {
            let at = self.shades[foes[n]].pos;
            if !c.land.clear_line(pos, at, 0.0) {
                continue;
            }
            let there = self.near(c, at, radius);
            let all = self.low(c, there).len();
            if all > most || all == most && best.is_some_and(|b| at.distance_squared_to(pos) < self.shades[b].pos.distance_squared_to(pos)) {
                most = all;
                best = Some(foes[n]);
            }
        }
        best
    }

    /// A tick of a gourd on its way.
    pub fn gourd_goes(&mut self, c: &mut Ctx, z: &mut Zone) {
        match self.find(z.target).filter(|&j| self.shades[j].hp > 0.0 && self.shades[j].pos.distance_to(z.to) < 1.0) {
            Some(j) => z.to = self.shades[j].pos,
            None => z.target = NONE,
        }
        let next = z.pos.move_toward(z.to, z.speed * DT);
        let open = c.land.open(next.floor());
        if open {
            z.gone += z.pos.distance_to(next);
            if z.pos.distance_to(z.to) > 0.2 {
                z.way = (z.to - z.pos).angle();
            }
            z.pos = next;
        }
        if !open || z.pos.distance_to(z.to) < 0.15 || z.t <= 0.0 {
            self.blow(c, z);
            z.t = 0.0;
        }
    }

    // --- the dead ---

    /// _raise: one of the fallen stands up again, once, if somebody who revives has the energy.
    pub fn raise(&mut self, d: &Data, i: usize) {
        if self.all[i].eaten || d.kinds[self.all[i].kind].unbowed {
            return;
        }
        for n in 0..self.units.len() {
            let v = self.units[n];
            let Some((hp, energy, ripe)) = self.stats(d, v).revive else { continue };
            if self.all[v].hp <= 0.0 || self.all[v].energy < energy || ripe && (self.all[i].grown.hp as f64) < self.r.RIPE {
                continue;
            }
            self.all[v].energy -= energy;
            let from = self.all[v].pos;
            let step = self.r.EVEN;
            let u = &mut self.all[i];
            u.raised = true;
            u.hp = even(u.max_hp * hp, step);
            u.cd = 0.0;
            let (id, kind, pos) = (u.id, u.kind, u.pos);
            tell!(self, "raise", "id" => Val::Id(id), "kind" => Val::Kind(kind), "pos" => Val::At(pos), "from" => Val::At(from));
            return;
        }
    }

    /// A Blight Lord takes the life of the ally nearest to him instead of dying.
    pub fn usurp(&mut self, d: &Data, land: &Land, i: usize) {
        let Some((hp, every, most)) = self.stats(d, i).usurp else { return };
        let u = &self.all[i];
        if u.eaten || u.fed >= 0 && ((self.tick - u.fed) as f64) < every / DT || u.lives >= most {
            return;
        }
        let pos = u.pos;
        let (mut best, mut bd) = (None, INF);
        for &v in &self.units {
            let x = &self.all[v];
            if x.hp <= 0.0 || d.kinds[x.kind].usurp.is_some() {
                continue;
            }
            let far = x.pos.distance_to(pos) + if x.expires.is_some() { 1000.0 } else { 0.0 };
            if far < bd {
                bd = far;
                best = Some(v);
            }
        }
        let Some(v) = best else { return };
        if !self.all[v].cargo.is_empty() {
            self.unload(d, land, v);
        }
        self.finish(d, v);
        let (from, prey) = (self.all[v].pos, self.all[v].kind);
        let (tick, step) = (self.tick, self.r.EVEN);
        let u = &mut self.all[i];
        u.fed = tick;
        u.lives += 1;
        u.hp = even(u.max_hp * hp, step);
        let (id, kind) = (u.id, u.kind);
        tell!(self, "usurp", "id" => Val::Id(id), "kind" => Val::Kind(kind), "pos" => Val::At(pos), "from" => Val::At(from), "prey" => Val::Kind(prey));
    }
}
