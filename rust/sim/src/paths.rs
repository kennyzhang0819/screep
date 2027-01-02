//! sim/clash_paths.gd: the way round those who stand, to the nearest free place from which one can hit somebody.
use crate::body::*;
use crate::data::Role;
use crate::rules as R;
use crate::side::*;
use crate::v2::*;

const STEPS: [(i32, i32, i32); 8] = [(1, 0, 5), (-1, 0, 5), (0, 1, 5), (0, -1, 5), (1, 1, 7), (1, -1, 7), (-1, 1, 7), (-1, -1, 7)];

/// What is known of the land in cells of half a tile, kept for a few ticks. Infinite where nobody has looked.
#[derive(Default)]
pub struct Ways {
    made: i64,
    gaps: [Vec<f64>; 4],  // to the nearest who stands: for walkers, for who strides, for who flies, and of theirs for walkers
    foes: [Vec<f64>; 8],  // to the nearest foe of those one can hit, -1 where nobody has looked
    list: [Vec<(V2, f64)>; 8], // who they are
    taken: [Vec<(i64, V2, f64)>; 3], // the places others are on their way to: whose, where and how wide
    seen: Vec<i64>,       // the search a cell was last reached in, and
    cost: Vec<i32>,       // how far it was, and
    from: Vec<i32>,       // from where
    search: i64,
}

/// Where somebody wants to be.
#[derive(Clone, Copy)]
pub enum Goal {
    Foes(usize), // near any foe of this class
    At(V2),
}

pub fn middle(x: i32, y: i32) -> V2 {
    v2((x as f64 + 0.5) / 2.0, (y as f64 + 0.5) / 2.0)
}

impl Side {
    fn fresh(&mut self, c: &Ctx) {
        let n = (c.land.w * c.land.h * 4) as usize;
        if self.ways.seen.len() != n {
            self.ways = Ways { made: -1000, seen: vec![0; n], cost: vec![0; n], from: vec![0; n], ..Ways::default() };
        }
        if self.tick - self.ways.made >= self.r.WAY_KEEPS as i64 {
            self.ways.made = self.tick;
            self.ways.gaps.iter_mut().for_each(Vec::clear);
            self.ways.foes.iter_mut().for_each(Vec::clear);
            self.ways.taken.iter_mut().for_each(Vec::clear);
            for &j in &self.units {
                let x = &self.all[j];
                if let Some(w) = x.path.as_ref().filter(|w| w.hunts) {
                    let taken = (x.id, w.pts[w.pts.len() - 1], c.d.kinds[x.kind].r);
                    let layer = self.layer(c, j);
                    self.ways.taken[layer].push(taken);
                }
            }
        }
    }

    fn layer(&self, c: &Ctx, i: usize) -> usize {
        if self.all[i].air { 2 } else if self.stats(c.d, i).stride { 1 } else { 0 }
    }

    /// Marks round everybody who stands how much room there is.
    fn mark_gaps(&mut self, c: &Ctx, layer: usize) {
        if !self.ways.gaps[layer].is_empty() {
            return;
        }
        let (w, h) = (c.land.w * 2, c.land.h * 2);
        let mut gaps = vec![INF; (w * h) as usize];
        let wide = self.r.WAY_WIDE;
        let stamp = |gaps: &mut Vec<f64>, at: V2, r: f64| {
            let far = r + wide;
            let lo = (at - v2(far, far)).mul(2.0).floor();
            let hi = (at + v2(far, far)).mul(2.0).floor();
            for y in lo.y.max(0)..=hi.y.min(h - 1) {
                for x in lo.x.max(0)..=hi.x.min(w - 1) {
                    let gap = middle(x, y).distance_to(at) - r;
                    let k = (x + y * w) as usize;
                    if gap < gaps[k] {
                        gaps[k] = gap;
                    }
                }
            }
        };
        for &j in &self.units {
            let x = &self.all[j];
            if x.push <= 0.0 && !x.walking && !self.untouched(c.d, j) && self.layer(c, j) == layer {
                stamp(&mut gaps, x.pos, c.d.kinds[x.kind].r);
            }
        }
        if layer == 0 {
            for &j in &self.turrets {
                stamp(&mut gaps, self.all[j].pos, c.d.kinds[self.all[j].kind].r);
            }
        }
        self.ways.gaps[layer] = gaps;
        if layer == 0 {
            let mut gaps = vec![INF; (w * h) as usize];
            for &j in &self.bugs {
                let b = &self.shades[j];
                let k = &c.d.kinds[b.kind];
                if b.biting && !k.air && !b.lifted() {
                    stamp(&mut gaps, b.pos, k.r);
                }
            }
            self.ways.gaps[3] = gaps;
        }
    }

    /// Which foes one can hit, as a number.
    pub fn class(&self, c: &mut Ctx, i: usize) -> usize {
        let k = self.stats(c.d, i);
        k.can_hit(false) as usize + 2 * (k.can_hit(true) || k.armed() && c.other.routed(c.d)) as usize + 4 * (k.role == Role::Melee) as usize
    }

    /// How far a cell is from the nearest foe of a class.
    fn to_foe(&mut self, c: &Ctx, class: usize, x: i32, y: i32) -> f64 {
        let w = c.land.w * 2;
        if self.ways.foes[class].is_empty() {
            self.ways.foes[class] = vec![-1.0; (w * c.land.h * 2) as usize];
            self.ways.list[class] = self.bugs.iter().map(|&j| &self.shades[j]).filter(|b| class & if c.d.kinds[b.kind].air { 2 } else { 1 } != 0 && !(class >= 4 && b.lifted())).map(|b| (b.pos, c.d.kinds[b.kind].r)).collect();
        }
        let k = (x + y * w) as usize;
        if self.ways.foes[class][k] < 0.0 {
            let at = middle(x, y);
            let mut least = 1e6;
            for &(p, r) in &self.ways.list[class] {
                let gap = p.distance_to(at) - r;
                if gap < least {
                    least = gap;
                }
            }
            self.ways.foes[class][k] = maxf(0.0, least);
        }
        self.ways.foes[class][k]
    }

    fn left_from(&mut self, c: &Ctx, goal: Goal, x: i32, y: i32) -> f64 {
        match goal {
            Goal::Foes(class) => self.to_foe(c, class, x, y),
            Goal::At(to) => middle(x, y).distance_to(to),
        }
    }

    /// Whether somebody stands in the next few tiles of the straight way to `to`, before one is where one wants to be.
    fn shut_ahead(&mut self, c: &Ctx, i: usize, to: V2, goal: Goal, near: f64) -> bool {
        let layer = self.layer(c, i);
        self.fresh(c);
        self.mark_gaps(c, layer);
        let (w, h) = (c.land.w * 2, c.land.h * 2);
        let me = self.all[i].pos;
        let need = c.d.kinds[self.all[i].kind].r - self.r.WAY_TIGHT;
        let far = minf(me.distance_to(to), self.r.WAY_SEES);
        let way = (to - me).normalized();
        for n in 1..=(far * 2.0) as i64 {
            let p = (me + way.mul(n as f64 * 0.5)).mul(2.0).floor();
            if p.x < 0 || p.y < 0 || p.x >= w || p.y >= h {
                return false;
            }
            let k = (p.x + p.y * w) as usize;
            if self.ways.gaps[layer][k] < need || layer == 0 && self.ways.gaps[3][k] < need {
                return self.left_from(c, goal, p.x, p.y) > near;
            }
        }
        false
    }

    /// The corners of the shortest way to where one wants to be (`near` from the goal), or as close as one gets, and whether it goes all the way.
    fn search(&mut self, c: &Ctx, i: usize, goal: Goal, near: f64, slips: bool) -> (Vec<V2>, bool, i32) {
        let layer = self.layer(c, i);
        self.fresh(c);
        self.mark_gaps(c, layer);
        let (w, h) = (c.land.w * 2, c.land.h * 2);
        let r = c.d.kinds[self.all[i].kind].r;
        let need = r - self.r.WAY_TIGHT;
        let body = minf(r, self.r.WALL_R) - 0.03;
        let at = self.all[i].pos.mul(2.0).floor();
        let (sx, sy) = (at.x.clamp(0, w - 1), at.y.clamp(0, h - 1));
        self.ways.search += 1;
        let mark = self.ways.search;
        let start = (sx + sy * w) as usize;
        self.ways.seen[start] = mark;
        self.ways.cost[start] = 0;
        self.ways.from[start] = -1;
        let left = |s: &mut Side, x: i32, y: i32| (maxf(0.0, s.left_from(c, goal, x, y) - near) * 9.0) as i32;
        let first = left(self, sx, sy);
        if first > 1000 {
            return (vec![], false, 0); // nobody is left whom it can hit
        }
        let mut rows: Vec<Vec<i32>> = vec![vec![]; first as usize + 1];
        rows[first as usize].push(start as i32);
        let (mut best, mut least) = (start as i32, first);
        let (mut f, mut n, mut looked) = (0, 0, 0);
        let mut found = false;
        'all: while f < rows.len() {
            if n >= rows[f].len() {
                f += 1;
                n = 0;
                continue;
            }
            let k = rows[f][n];
            n += 1;
            let (x, y) = (k % w, k / w);
            let was = self.ways.cost[k as usize];
            let free = k as usize == start || self.ways.gaps[layer][k as usize] >= need;
            let mut to_go = if free { left(self, x, y) } else { left(self, x, y).max(1) };
            if to_go == 0 && !slips && matches!(goal, Goal::Foes(_)) {
                let (at, id) = (middle(x, y), self.all[i].id);
                if self.ways.taken[layer].iter().any(|t| t.0 != id && t.1.distance_to(at) < t.2 + r - self.r.WAY_SHARE) {
                    to_go = 1;
                }
            }
            if was + to_go < f as i32 && free {
                continue; // it has been reached by a shorter way since
            }
            if free && to_go < least {
                least = to_go;
                best = k;
                if to_go == 0 {
                    found = true;
                    break 'all;
                }
            }
            looked += 1;
            if looked > self.r.WAY_MOST as i64 {
                break;
            }
            for (dx, dy, step) in STEPS {
                let (nx, ny) = (x + dx, y + dy);
                if nx < 0 || ny < 0 || nx >= w || ny >= h {
                    continue;
                }
                let j = (nx + ny * w) as usize;
                let tight = self.ways.gaps[layer][j] < need;
                let cost = was + if tight { step * self.r.WAY_CRAMPED as i32 } else { step };
                if self.ways.seen[j] == mark && self.ways.cost[j] <= cost || tight && !slips || layer == 0 && self.ways.gaps[3][j] < need {
                    continue;
                }
                let p = middle(nx, ny);
                if layer == 0 && (!c.land.open(p.floor()) || c.land.clearance(p, body) < body) || layer == 1 && !c.land.open(p.floor()) {
                    continue;
                }
                self.ways.seen[j] = mark;
                self.ways.cost[j] = cost;
                self.ways.from[j] = k;
                let all = (cost + left(self, nx, ny)) as usize;
                if all >= rows.len() {
                    rows.resize(all + 1, vec![]);
                }
                rows[all].push(j as i32);
            }
        }
        let cost = self.ways.cost[best as usize];
        let mut pts = vec![];
        let mut k = best;
        let mut last = 0;
        while k != start as i32 {
            let from = self.ways.from[k as usize];
            if k - from != last {
                pts.push(middle(k % w, k / w)); // only where it bends
                last = k - from;
            }
            k = from;
        }
        pts.reverse();
        (pts, found, cost)
    }

    /// Whether the way one is on is still free, and still leads to somebody.
    fn still_open(&mut self, c: &mut Ctx, i: usize) -> bool {
        let layer = self.layer(c, i);
        self.fresh(c);
        self.mark_gaps(c, layer);
        let w = c.land.w * 2;
        let need = c.d.kinds[self.all[i].kind].r - self.r.WAY_TIGHT;
        let way = self.all[i].path.as_ref().unwrap();
        let hunts = way.hunts;
        let pts: Vec<Cell> = way.pts[way.i..].iter().map(|p| p.mul(2.0).floor()).collect();
        let slips = self.all[i].slips > self.tick;
        if pts.iter().any(|p| (!slips && self.ways.gaps[layer][(p.x + p.y * w) as usize] < need) || layer == 0 && self.ways.gaps[3][(p.x + p.y * w) as usize] < need) {
            return false;
        }
        let k = self.stats(c.d, i);
        if !hunts {
            return true;
        }
        let last = pts[pts.len() - 1];
        let class = self.class(c, i);
        self.to_foe(c, class, last.x, last.y) <= self.reach(c, i, k) + k.r + 0.5
    }

    /// Whether his own are in his way: then he takes whomever he can get at, and leans over them.
    pub fn held_up(&self, i: usize) -> bool {
        let u = &self.all[i];
        u.path.is_some() || u.shut > self.tick
    }

    pub fn lean(&self, k: &crate::data::Kind) -> f64 {
        match k.role {
            Role::Cone => 0.0,
            Role::Melee => self.r.CRANE,
            _ => self.r.LEAN,
        }
    }

    /// Where one who walks heads: `aim`, or the next corner of the way round those who stand in front of him.
    pub fn round_them(&mut self, c: &mut Ctx, i: usize, aim: V2, to: V2, speed: f64) -> V2 {
        let tick = self.tick;
        let u = &mut self.all[i];
        u.still = if u.pos.distance_to(u.trod) < speed * R::DT * 0.3 { u.still + R::DT } else { 0.0 };
        u.trod = u.pos;
        if c.other.shades.get(i).is_some_and(|b| b.exists && b.fear.unwrap_or(0.0) > 0.0) {
            return aim; // whoever runs looks for nobody
        }
        let k = self.stats(c.d, i);
        let hunts = !self.marching && k.armed() && self.all[i].order != Order::Move && k.dive.is_none() && k.circle.is_none() && k.role != Role::Heal;
        let u = &mut self.all[i];
        if u.path.as_ref().is_some_and(|w| w.hunts != hunts || !hunts && w.to.distance_to(to) > 1.5) {
            u.path = None;
            u.slips = 0;
        }
        let looks = (tick + u.id) % self.r.WAY_LOOKS as i64 == 0;
        let mut again = false;
        if let Some(w) = &mut u.path {
            while w.i < w.pts.len() && u.pos.distance_to(w.pts[w.i]) < 0.35 {
                w.i += 1;
            }
            u.best = INF;
            u.since = 0.0;
            if w.i < w.pts.len() && tick < w.until && u.still < 0.3 {
                let next = w.pts[w.i];
                if !looks || self.still_open(c, i) {
                    return next;
                }
                again = true;
            }
            let u = &mut self.all[i];
            u.path = None;
            if u.slips > tick {
                u.slips = 0;
            } else if u.still >= 0.3 {
                u.tries += 1; // it does not fit through
            }
        }
        let u = &self.all[i];
        if !again && (tick < u.shut || u.still < 0.2 && !looks) {
            return aim;
        }
        let still = u.still;
        let (goal, near) = if hunts { (Goal::Foes(self.class(c, i)), self.reach(c, i, k) + k.r - 0.1) } else { (Goal::At(to), 0.7) };
        if still < 0.2 && (self.marching || !self.shut_ahead(c, i, aim, goal, near)) {
            return aim;
        }
        let slips = self.all[i].tries >= self.r.WAY_PATIENCE as i64;
        let (pts, mut found, cost) = self.search(c, i, goal, near, slips);
        let at = self.all[i].pos.mul(2.0).floor();
        let straight = maxf(0.0, self.left_from(c, goal, at.x.clamp(0, c.land.w * 2 - 1), at.y.clamp(0, c.land.h * 2 - 1)) - near);
        let far = cost as f64 * 0.1 > straight + self.r.WAY_DETOUR;
        found = found && (slips || !far);
        let u = &mut self.all[i];
        u.still = 0.0;
        if !found {
            u.shut = tick + self.r.WAY_WAITS as i64;
            u.tries += 1;
        }
        if far && !found || pts.is_empty() {
            return aim;
        }
        let first = pts[0];
        // Twice as long as it takes, and a second.
        let until = tick + (cost as f64 * 0.1 / maxf(speed, 0.1) * 60.0) as i64 + 30;
        if slips && found {
            u.slips = until;
            u.tries = 0;
        }
        let last = pts[pts.len() - 1];
        u.path = Some(Path { pts, i: 0, until, to, hunts });
        if hunts {
            let taken = (u.id, last, c.d.kinds[u.kind].r);
            let layer = self.layer(c, i);
            self.ways.taken[layer].push(taken);
        }
        first
    }

    /// Whether there is a free place for him anywhere from which he can hit somebody, and a way to it. For idle.rs.
    pub fn room(&self, d: &crate::data::Data, land: &crate::land::Land, i: usize, routed: bool) -> bool {
        let layer = if self.all[i].air { 2 } else if self.stats(d, i).stride { 1 } else { 0 };
        let (w, h) = (land.w * 2, land.h * 2);
        let k = self.stats(d, i);
        let r = d.kinds[self.all[i].kind].r;
        let body = minf(r, self.r.WALL_R) - 0.03;
        let mut posts: Vec<(V2, f64)> = vec![];
        for &j in &self.units {
            let x = &self.all[j];
            let its = if x.air { 2 } else if self.stats(d, j).stride { 1 } else { 0 };
            if j != i && x.push <= 0.0 && !x.walking && !self.untouched(d, j) && its == layer {
                posts.push((x.pos, d.kinds[x.kind].r));
            }
        }
        if layer == 0 {
            posts.extend(self.turrets.iter().map(|&j| (self.all[j].pos, d.kinds[self.all[j].kind].r)));
            posts.extend(self.bugs.iter().map(|&j| &self.shades[j]).filter(|b| b.biting && !d.kinds[b.kind].air && !b.lifted()).map(|b| (b.pos, d.kinds[b.kind].r)));
        }
        let foes: Vec<(V2, f64)> = self.bugs.iter().map(|&j| &self.shades[j]).filter(|b| b.hp > 0.0 && (k.can_hit(d.kinds[b.kind].air) || routed) && !(b.lifted() && k.role == Role::Melee)).map(|b| (b.pos, d.kinds[b.kind].r + k.r + k.range)).collect();
        let at = self.all[i].pos.mul(2.0).floor();
        let mut seen = vec![false; (w * h) as usize];
        let mut list = vec![(at.x.clamp(0, w - 1), at.y.clamp(0, h - 1))];
        seen[(list[0].0 + list[0].1 * w) as usize] = true;
        while let Some((x, y)) = list.pop() {
            let p = middle(x, y);
            if foes.iter().any(|f| p.distance_to(f.0) <= f.1) {
                return true;
            }
            for (dx, dy, _) in STEPS {
                let (nx, ny) = (x + dx, y + dy);
                if nx < 0 || ny < 0 || nx >= w || ny >= h || std::mem::replace(&mut seen[(nx + ny * w) as usize], true) {
                    continue;
                }
                let p = middle(nx, ny);
                if posts.iter().all(|q| p.distance_to(q.0) - q.1 >= r - self.r.WAY_TIGHT) && (layer == 2 || land.open(p.floor()) && (layer == 1 || land.clearance(p, body) >= body)) {
                    list.push((nx, ny));
                }
            }
        }
        false
    }
}

