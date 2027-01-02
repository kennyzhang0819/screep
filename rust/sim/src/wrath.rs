//! sim/kit_wrath.gd: what the bosses do from far off. Lines of spikes, spirals of them, lumps that are lobbed, and a beam that sweeps.
use crate::body::*;
use crate::data::{Ability, Spell};
use crate::side::*;
use crate::v2::*;
use std::f64::consts::{PI, TAU};

#[derive(Clone, Debug, Default)]
pub struct Wrath {
    pub from: V2,
    pub side: f64,
    pub aim: f64,
    pub lands: f64,
    pub time: f64,
    pub spots: Vec<V2>,
    pub when: Vec<f64>,
    pub done: usize,
    pub been: Vec<usize>,
    pub fuse: f64,
    pub reach: f64,
    pub arc: f64,
    pub to: V2,
}

pub fn wrathful(s: Spell) -> bool {
    matches!(s, Spell::Fissure | Spell::Spiral | Spell::Lobs | Spell::Swathe)
}

/// An angle up (-) or down from straight ahead on `side`, and the way it points.
fn lean(off: V2, side: f64) -> f64 {
    v2(off.x as f64 * side, off.y as f64).angle()
}

fn way(lean: f64, side: f64) -> V2 {
    let out = V2::from_angle(lean);
    v2(out.x as f64 * side, out.y as f64)
}

impl Side {
    /// How many enemies have to be caught.
    fn worth_it(&self) -> i64 {
        ((self.bugs.len() as f64 / self.r.WRATH_PART).ceil() as i64).clamp(1, self.r.WRATH_LEAST as i64)
    }

    /// Where an attack would go now, if it would catch enough.
    pub fn plan(&self, c: &Ctx, i: usize, a: &Ability) -> Option<Wrath> {
        if (self.tick as f64) < a.first * crate::rules::TICK_HZ as f64 {
            return None;
        }
        if a.spell == Spell::Lobs {
            return self.lobs(c, i, a);
        }
        let pos = self.all[i].pos;
        let reach = a.reach.unwrap_or(0.0);
        let (mut best, mut most) = (None, self.worth_it() - 1);
        for side in [self.ahead.x as f64, -self.ahead.x as f64] {
            let from = a.tip.map_or(pos, |t| pos + v2(t.0 * side, t.1));
            let mut foes = self.near(c, from, reach);
            if a.spell == Spell::Spiral {
                let n = foes.len() as i64;
                if n > most {
                    most = n;
                    best = Some(Wrath { from, side, ..Wrath::default() });
                }
                continue;
            }
            foes.retain(|&j| (self.shades[j].pos.x as f64 - from.x as f64) * side > 0.0);
            let by = ((foes.len() as f64 / self.r.WRATH_LOOKS).ceil() as usize).max(1);
            for k in (0..foes.len()).step_by(by) {
                let aim = lean(self.shades[foes[k]].pos - from, side).clamp(-self.r.WRATH_LEAN, self.r.WRATH_LEAN);
                let mut n = 0;
                for &j in &foes {
                    let b = &self.shades[j];
                    let off = b.pos - from;
                    n += if a.spell == Spell::Swathe {
                        (lean(off, side) - aim).abs() <= a.arc * PI / 360.0
                    } else {
                        off.dot(way(aim, side).orthogonal()).abs() <= a.radius + c.d.kinds[b.kind].r
                    } as i64;
                }
                if n > most {
                    most = n;
                    best = Some(Wrath { from, side, aim, ..Wrath::default() });
                }
            }
        }
        let mut z = best?;
        match a.spell {
            Spell::Fissure => self.row(c, a, z),
            Spell::Spiral => self.arms(c, a, z),
            _ => {
                z.reach = reach;
                z.arc = a.arc * PI / 180.0;
                z.to = z.from + way(z.aim - a.arc * PI / 360.0, z.side).mul(reach);
                z.time = a.lands.unwrap_or(0.0) + a.time;
                Some(z)
            }
        }
    }

    /// Spikes one after another, as far as the land is open.
    fn row(&self, c: &Ctx, a: &Ability, mut z: Wrath) -> Option<Wrath> {
        let way = way(z.aim, z.side);
        let gap = a.radius * self.r.WRATH_STEP;
        for i in 0..(a.reach.unwrap_or(0.0) / gap) as i64 + 1 {
            let at = z.from + way.mul(i as f64 * gap);
            if !c.land.open(at.floor()) {
                break;
            }
            z.spots.push(at);
            z.when.push(a.lands.unwrap_or(0.0) + i as f64 * gap / a.speed);
        }
        self.timed(z)
    }

    /// Arms that leave the middle one after another and go round until they are `reach` tiles out.
    fn arms(&self, c: &Ctx, a: &Ability, mut z: Wrath) -> Option<Wrath> {
        let whole = a.turns * TAU;
        let inner = self.r.WRATH_INNER;
        let mut turn = 0.0;
        while turn <= whole {
            let r = inner + (a.reach.unwrap_or(0.0) - inner) * turn / whole;
            for i in 0..a.n {
                let at = z.from + way(turn + i as f64 * TAU / a.n as f64, z.side).mul(r);
                if c.land.open(at.floor()) {
                    z.spots.push(at);
                    z.when.push(a.lands.unwrap_or(0.0) + a.time * turn / whole);
                }
            }
            turn += a.radius * self.r.WRATH_TURN / r;
        }
        self.timed(z)
    }

    /// One lump on the thickest crowd, the next on the thickest of those whom none will hit, and so on.
    fn lobs(&self, c: &Ctx, i: usize, a: &Ability) -> Option<Wrath> {
        let pos = self.all[i].pos;
        let mut left = self.near(c, pos, a.reach.unwrap_or(0.0));
        let hit = |j: usize, mid: V2| self.shades[j].pos.distance_to(mid) <= a.radius + c.d.kinds[self.shades[j].kind].r;
        let mut z = Wrath::default();
        let mut least = self.worth_it() as usize;
        for k in 0..a.n {
            let (mut best, mut at) = (0, ZERO);
            let by = ((left.len() as f64 / self.r.WRATH_LOOKS).ceil() as usize).max(1);
            for m in (0..left.len()).step_by(by) {
                let mid = self.shades[left[m]].pos;
                let n = left.iter().filter(|&&j| hit(j, mid)).count();
                if n > best {
                    best = n;
                    at = mid;
                }
            }
            if best < least {
                break;
            }
            least = 1;
            z.spots.push(at);
            z.when.push(a.lands.unwrap_or(0.0) + k as f64 * self.r.WRATH_GAP + a.fuse);
            left.retain(|&j| !hit(j, at));
        }
        z.side = if z.spots.first()?.x < pos.x { -1.0 } else { 1.0 };
        z.from = a.tip.map_or(pos, |t| pos + v2(t.0 * z.side, t.1));
        z.fuse = a.fuse;
        self.timed(z)
    }

    fn timed(&self, mut z: Wrath) -> Option<Wrath> {
        z.time = z.when.last()? + self.r.WRATH_AFTER;
        Some(z)
    }

    pub fn rage(&mut self, c: &mut Ctx, i: usize, a: &Ability, power: f64, mut z: Zone) {
        let Some(mut w) = self.plan(c, i, a) else { return };
        w.lands = a.lands.unwrap_or(0.0);
        z.does = Does::Wrath;
        (z.pos, z.from, z.to) = (w.from, w.from, w.to);
        (z.dmg, z.stun) = (a.dmg * power, a.stun);
        (z.t, z.time) = (w.time, w.time);
        z.wrath = Some(Box::new(w));
        self.add_zone(z);
        self.all[i].busy_to = self.tick + self.r.WRATH_HELD as i64;
    }

    /// As it goes on: `zone` of the script.
    pub fn rages(&mut self, c: &mut Ctx, z: &mut Zone) {
        let mut w = z.wrath.take().unwrap();
        self.rages_on(c, z, &mut w);
        z.wrath = Some(w);
    }

    fn rages_on(&mut self, c: &mut Ctx, z: &mut Zone, w: &mut Wrath) {
        let gone = z.time - z.t;
        let beam = w.spots.is_empty();
        if gone < w.lands || beam {
            // It is off when he falls or is stopped before it has begun, and a beam at any time.
            let Some(i) = self.unit(z.owner).filter(|&i| self.all[i].hp > 0.0 && !self.held(c, i)) else {
                z.t = 0.0;
                return;
            };
            let u = &mut self.all[i];
            u.busy_to = self.tick + self.r.WRATH_HELD as i64;
            u.aim = way(w.aim, w.side).angle();
            if beam && gone >= w.lands {
                self.burn(c, i, z, w, gone);
            }
            return;
        }
        while w.done < w.when.len() && w.when[w.done] <= gone {
            let at = w.spots[w.done];
            for j in self.near(c, at, z.radius) {
                if w.fuse > 0.0 || !w.been.contains(&j) {
                    self.smite(c, z, w, j);
                }
            }
            tell!(self, "erupt", "kind" => Val::Word(z.name.clone()), "pos" => Val::At(at), "n" => Val::Id(w.done as i64));
            w.done += 1;
        }
    }

    /// The beam is where it is for this tick, and hurts everybody it gets to once.
    fn burn(&mut self, c: &mut Ctx, i: usize, z: &mut Zone, w: &mut Wrath, gone: f64) {
        let k = minf(1.0, (gone - w.lands) / (z.time - w.lands));
        let way = way(w.aim + w.arc * (k - 0.5), w.side);
        z.to = z.from + way.mul(w.reach);
        let u = &mut self.all[i];
        u.aim = way.angle();
        u.firing = true;
        for j in self.near(c, z.from + way.mul(w.reach / 2.0), w.reach / 2.0 + z.radius) {
            let b = &self.shades[j];
            if !w.been.contains(&j) && closest_on(b.pos, z.from, z.to).distance_to(b.pos) <= z.radius + c.d.kinds[b.kind].r {
                self.smite(c, z, w, j);
            }
        }
    }

    fn smite(&mut self, c: &mut Ctx, z: &Zone, w: &mut Wrath, j: usize) {
        w.been.push(j);
        self.strike(c, j, z.dmg);
        self.afflict(c.d, j, None, z.stun);
    }
}
