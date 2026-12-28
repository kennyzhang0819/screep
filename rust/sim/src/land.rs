//! The ground of the arena, and how bodies find their way over it: `_find_walls`, `_clear_line`, `_slide` and `trail` of
//! sim/squad.gd and sim/mission.gd. Nothing is built in a fight, so what they know of buildings is left out.
use crate::data::Data;
use crate::godot::Maze;
use crate::rules::Rules;
use crate::v2::*;

pub const NEIGHBOURS: [(i32, i32); 8] = [(1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (1, -1), (-1, 1), (-1, -1)];

pub struct Land {
    pub r: Rules,
    pub w: i32,
    pub h: i32,
    pub ground: Vec<bool>,
    pub tight: Vec<bool>,
    rough: Vec<i32>,
    shut: Vec<Vec<V2>>, // cell -> the corners of the closed cells round it
    pub maze: Maze,
    leads_out: Vec<bool>, // whether one can walk from a cell to the middle one
}

impl Land {
    pub fn new(data: &Data) -> Land {
        let (w, h) = data.size;
        let ground = data.ground.clone();
        let open = |x: i32, y: i32| x >= 0 && y >= 0 && x < w && y < h && ground[(x + y * w) as usize];
        let (mut tight, mut shut) = (vec![], vec![]);
        for y in 0..h {
            for x in 0..w {
                tight.push((-1..=1).any(|dy| (-1..=1).any(|dx| !open(x + dx, y + dy))));
                shut.push(NEIGHBOURS.iter().filter(|d| !open(x + d.0, y + d.1)).map(|d| cell(x + d.0, y + d.1).corner()).collect());
            }
        }
        let wide = (w + 1) as usize;
        let mut rough = vec![0; wide * (h + 1) as usize];
        for y in 0..h as usize {
            for x in 0..w as usize {
                rough[x + 1 + (y + 1) * wide] = tight[x + y * w as usize] as i32 + rough[x + (y + 1) * wide] + rough[x + 1 + y * wide] - rough[x + y * wide];
            }
        }
        let maze = Maze::new(w, h, ground.iter().map(|g| !g).collect());
        // Ways round corners need both cells beside them open, so what is joined at all is joined along the sides.
        let mut leads_out = vec![false; ground.len()];
        let mut todo = vec![];
        if open(w / 2, h / 2) {
            leads_out[(w / 2 + h / 2 * w) as usize] = true;
            todo.push((w / 2, h / 2));
        }
        while let Some((x, y)) = todo.pop() {
            for (dx, dy) in &NEIGHBOURS[..4] {
                let (x, y) = (x + dx, y + dy);
                if open(x, y) && !leads_out[(x + y * w) as usize] {
                    leads_out[(x + y * w) as usize] = true;
                    todo.push((x, y));
                }
            }
        }
        Land { r: data.rules, w, h, ground, tight, rough, shut, maze, leads_out }
    }

    #[inline]
    pub fn inside(&self, c: Cell) -> bool {
        c.x >= 0 && c.y >= 0 && c.x < self.w && c.y < self.h
    }
    #[inline]
    pub fn index(&self, c: Cell) -> usize {
        (c.x + c.y * self.w) as usize
    }
    /// Whether one can stand there. All of the floor is one room.
    #[inline]
    pub fn open(&self, c: Cell) -> bool {
        self.inside(c) && self.ground[self.index(c)]
    }

    pub fn leads_out(&self, c: Cell) -> bool {
        self.inside(c) && self.leads_out[self.index(c)]
    }

    /// The middle of the open cell nearest to `p` that leads out.
    pub fn way_out(&self, p: V2) -> V2 {
        around().iter().map(|&d| (p + d).floor()).find(|&c| self.leads_out(c)).map_or_else(|| self.room_point(p), Cell::middle)
    }

    /// The open cell nearest `p`, within 12 of it.
    pub fn free_cell(&self, p: V2) -> Cell {
        let c = p.floor();
        let c = cell(c.x.clamp(0, self.w - 1), c.y.clamp(0, self.h - 1));
        if self.open(c) {
            return c;
        }
        for r in 1..13i32 {
            let (mut best, mut bd) = (None, f64::INFINITY);
            for y in -r..=r {
                for x in -r..=r {
                    let q = cell(c.x + x, c.y + y);
                    if x.abs().max(y.abs()) != r || !self.open(q) {
                        continue;
                    }
                    let d = q.middle().distance_squared_to(p);
                    if d < bd {
                        bd = d;
                        best = Some(q);
                    }
                }
            }
            if let Some(q) = best {
                return q;
            }
        }
        c
    }

    pub fn room_point(&self, p: V2) -> V2 {
        if self.open(p.floor()) {
            p
        } else {
            self.free_cell(p).middle()
        }
    }

    /// The closest point to `p` inside the land's box.
    pub fn clamp_to_room(&self, p: V2, margin: f64) -> V2 {
        if self.open(p.floor()) {
            return p;
        }
        let m = v2(margin, margin);
        p.clamp(ZERO + m, cell(self.w, self.h).corner() - m)
    }

    fn no_rock(&self, a: V2, b: V2) -> bool {
        let lo = a.min(b).floor();
        let hi = a.max(b).floor();
        let (x0, y0, x1, y1) = (lo.x, lo.y, hi.x + 1, hi.y + 1);
        if x0 < 0 || y0 < 0 || x1 > self.w || y1 > self.h {
            return false;
        }
        let at = |x: i32, y: i32| self.rough[(x + y * (self.w + 1)) as usize];
        at(x1, y1) - at(x0, y1) - at(x1, y0) + at(x0, y0) == 0
    }

    /// Whether a body of radius `r` can walk straight from `a` to `b`.
    pub fn clear_line(&self, a: V2, b: V2, r: f64) -> bool {
        if self.no_rock(a, b) {
            return true;
        }
        let n = (a.distance_to(b) / 0.4) as i64 + 1;
        let side = (b - a).normalized().orthogonal().mul(r);
        let at = |i: i64| a.lerp(b, i as f64 / n as f64);
        let mut i = 0;
        while i <= n {
            let end = (i + self.r.STRETCH as i64).min(n);
            if i < end && self.no_rock(at(i), at(end)) {
                i = end + 1;
                continue;
            }
            for j in i..=end {
                let p = at(j);
                let c = p.floor();
                if !self.open(c) || r > 0.0 && self.tight[self.index(c)] && !(self.open((p + side).floor()) && self.open((p - side).floor())) {
                    return false;
                }
            }
            i = end + 1;
        }
        true
    }

    /// The corners on the way from `from` to `to` for a body of radius `r`, the goal last.
    pub fn trail(&mut self, from: V2, to: V2, r: f64) -> Vec<V2> {
        if self.clear_line(from, to, r) {
            return vec![to];
        }
        let goal = self.free_cell(to);
        let start = self.free_cell(from);
        let cells = self.maze.path(start, goal);
        let step = |a: Cell, b: Cell| (b.x - a.x, b.y - a.y);
        let turns: Vec<V2> = (0..cells.len()).filter(|&i| i == 0 || i == cells.len() - 1 || step(cells[i - 1], cells[i]) != step(cells[i], cells[i + 1])).map(|i| cells[i].middle()).collect();
        let mut out = vec![];
        let mut at = from;
        for i in 1..turns.len() {
            if !self.clear_line(at, turns[i], r) {
                out.push(turns[i - 1]);
                at = turns[i - 1];
            }
        }
        if let Some(&last) = turns.last() {
            out.push(if self.open(to.floor()) && cells[cells.len() - 1] == goal { to } else { last });
        }
        if out.is_empty() {
            out.push(to);
        }
        out
    }

    /// The corners of the closed cells round `c`.
    pub fn shut_by(&self, c: Cell) -> &[V2] {
        if self.inside(c) {
            &self.shut[self.index(c)]
        } else {
            &[]
        }
    }

    /// How far `p` is from the nearest closed cell, up to `most`.
    pub fn clearance(&self, p: V2, most: f64) -> f64 {
        self.shut_by(p.floor()).iter().fold(most, |out, &lo| minf(out, p.distance_to(p.clamp(lo, lo + ONE))))
    }

    /// Where a body of radius `r` ends up stepping from `from` to `to`.
    pub fn slide(&self, from: V2, to: V2, r: f64) -> V2 {
        let c = to.floor();
        if self.inside(c) && !self.tight[self.index(c)] {
            return to;
        }
        let a = from.floor();
        if !self.open(a) {
            return to;
        }
        let shut = self.shut_by(a);
        let mut keep = minf(r, self.r.WALL_R);
        for &lo in shut {
            keep = minf(keep, from.distance_to(from.clamp(lo, lo + ONE)));
        }
        let mut p = to;
        for _ in 0..2 {
            for &lo in shut {
                let away = p - p.clamp(lo, lo + ONE);
                let len = away.length();
                if len < 0.0001 {
                    return from;
                }
                if len < keep {
                    p += away.div(len).mul(keep - len);
                }
            }
        }
        if self.open(p.floor()) {
            p
        } else {
            from
        }
    }

    /// Where a body whose edge is over rock is eased to, at most `most` away.
    pub fn ease_off(&self, at: V2, r: f64, most: f64) -> V2 {
        let c = at.floor();
        if !self.inside(c) || !self.tight[self.index(c)] {
            return at;
        }
        if !self.open(c) {
            let mut best: Option<V2> = None;
            for d in NEIGHBOURS {
                let q = cell(c.x + d.0, c.y + d.1);
                if self.open(q) {
                    let lo = q.corner() + ONE.mul(0.02);
                    let p = at.clamp(lo, lo + ONE.mul(0.96));
                    if best.is_none_or(|b| p.distance_to(at) < b.distance_to(at)) {
                        best = Some(p);
                    }
                }
            }
            return best.unwrap_or(at);
        }
        let (mut lo_push, mut hi_push) = (ZERO, ZERO);
        for &lo in self.shut_by(c) {
            let away = at - at.clamp(lo, lo + ONE);
            let len = away.length();
            if len < r - self.r.SLOP && len > 0.0001 {
                let push = away.div(len).mul(r - self.r.SLOP - len);
                lo_push = lo_push.min(push);
                hi_push = hi_push.max(push);
            }
        }
        let step = (lo_push + hi_push).mul(self.r.SEPARATE);
        if step.length_squared() > 1e-8 {
            self.slide(at, at + step.limit_length(most), r)
        } else {
            at
        }
    }
}

/// Works.around(32.0): every whole step within it, the shortest first.
pub fn around() -> &'static [V2] {
    static ALL: std::sync::OnceLock<Vec<V2>> = std::sync::OnceLock::new();
    ALL.get_or_init(|| {
        let mut out: Vec<V2> = (-32..=32).flat_map(|y| (-32..=32).map(move |x| cell(x, y).corner())).filter(|d| d.length() <= 32.0).collect();
        crate::godot::sort_custom(&mut out, &|a, b| a.length_squared() < b.length_squared());
        out
    })
}
