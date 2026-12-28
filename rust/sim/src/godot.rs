//! What the rules use of the engine: its random numbers, its hash() and its AStarGrid2D, as Godot 4.8 has them (MIT licence,
//! Copyright (c) 2014-present Godot Engine contributors; the random numbers are PCG32 by M.E. O'Neill, Apache 2.0).
use crate::v2::{cell, Cell, V2};

/// String.to_float: the engine reads decimals in its own way, which is a bit off for long ones.
pub fn to_float(t: &str) -> f64 {
    let t = t.trim_start();
    let (sign, t) = match t.as_bytes().first() {
        Some(b'-') => (-1.0, &t[1..]),
        Some(b'+') => (1.0, &t[1..]),
        _ => (1.0, t),
    };
    let end = t.find(|c: char| !c.is_ascii_digit() && c != '.').unwrap_or(t.len());
    let (body, rest) = t.split_at(end);
    let digits: Vec<u8> = body.bytes().filter(u8::is_ascii_digit).map(|b| b - b'0').collect();
    let point = body.find('.').unwrap_or(digits.len()) as i32;
    let kept = digits.len().min(18);
    if kept == 0 {
        return 0.0;
    }
    let whole = |d: &[u8]| d.iter().fold(0i32, |n, &d| 10 * n + d as i32) as f64;
    let first = kept.saturating_sub(9);
    let fraction = 1.0e9 * whole(&digits[..first]) + whole(&digits[first..kept]);
    let exp = rest.strip_prefix(['e', 'E']).and_then(|e| e.parse::<i32>().ok()).unwrap_or(0) + point - kept as i32;
    let (mut by, mut left, mut ten) = (1.0, exp.unsigned_abs().min(511), 10.0f64);
    while left != 0 {
        if left & 1 == 1 {
            by *= ten;
        }
        ten *= ten;
        left >>= 1;
    }
    sign * if exp < 0 { fraction / by } else { fraction * by }
}

/// JSON.parse_string
pub fn json(text: &str) -> Result<serde_json::Value, String> {
    use serde_json::{Number, Value};
    fn read(v: &mut Value) {
        match v {
            Value::Number(n) => {
                if let Some(now) = Number::from_f64(to_float(&n.to_string())) {
                    *n = now;
                }
            }
            Value::Array(l) => l.iter_mut().for_each(read),
            Value::Object(d) => d.values_mut().for_each(read),
            _ => {}
        }
    }
    let mut v = serde_json::from_str(text).map_err(|e| e.to_string())?;
    read(&mut v);
    Ok(v)
}

pub struct Rng {
    pub state: u64,
    inc: u64,
}

impl Rng {
    pub fn new(seed: u64) -> Rng {
        let mut r = Rng { state: 0, inc: (1442695040888963407u64 << 1) | 1 };
        r.next();
        r.state = r.state.wrapping_add(seed);
        r.next();
        r
    }
    pub fn next(&mut self) -> u32 {
        let old = self.state;
        self.state = old.wrapping_mul(6364136223846793005).wrapping_add(self.inc | 1);
        ((((old >> 18) ^ old) >> 27) as u32).rotate_right((old >> 59) as u32)
    }
    pub fn randf(&mut self) -> f32 {
        let zeros = self.next();
        if zeros == 0 {
            return 0.0;
        }
        (self.next() | 0x80000001) as f32 * 2f32.powi(-32 - zeros.leading_zeros() as i32)
    }
    /// Both ends included. Nothing is drawn where there is nothing to choose.
    pub fn randi_range(&mut self, from: i64, to: i64) -> i64 {
        if from == to {
            return from;
        }
        let (lo, hi) = (from.min(to), from.max(to));
        let bound = (hi - lo + 1) as u32;
        let least = bound.wrapping_neg() % bound;
        loop {
            let r = self.next();
            if r >= least {
                return lo + (r % bound) as i64;
            }
        }
    }
    pub fn randf_range(&mut self, from: f32, to: f32) -> f32 {
        self.randf() * (to - from) + from
    }
}

fn murmur(v: u32, h: u32) -> u32 {
    let v = v.wrapping_mul(0xcc9e2d51).rotate_left(15).wrapping_mul(0x1b873593);
    (h ^ v).rotate_left(13).wrapping_mul(5).wrapping_add(0xe6546b64)
}

fn mix(mut h: u32) -> u32 {
    h ^= h >> 16;
    h = h.wrapping_mul(0x85ebca6b);
    h ^= h >> 13;
    h = h.wrapping_mul(0xc2b2ae35);
    h ^ (h >> 16)
}

const SEED: u32 = 0x7F07C65;
const ARRAY: u32 = 28; // Variant::ARRAY

/// hash() of an Array, element by element.
pub struct Hash(u32);

impl Hash {
    #[allow(clippy::new_without_default)]
    pub fn new() -> Hash {
        Hash(murmur(ARRAY, SEED))
    }
    pub fn int(&mut self, v: i64) {
        let mut v = v as u64;
        v = (!v).wrapping_add(v << 18);
        v ^= v >> 31;
        v = v.wrapping_mul(21);
        v ^= v >> 11;
        v = v.wrapping_add(v << 6);
        v ^= v >> 22;
        self.0 = murmur(v as u32, self.0);
    }
    pub fn float(&mut self, v: f64) {
        let b = if v == 0.0 { 0 } else { v.to_bits() };
        self.0 = murmur(murmur((b >> 32) as u32, murmur(b as u32, SEED)), self.0);
    }
    pub fn vector(&mut self, v: V2) {
        let bits = |f: f32| if f == 0.0 { 0 } else { f.to_bits() };
        self.0 = murmur(mix(murmur(bits(v.y), murmur(bits(v.x), SEED))), self.0);
    }
    pub fn done(self) -> i64 {
        mix(self.0) as i64
    }
}

/// Array.sort_custom: introsort, which leaves equals in an order of its own.
pub fn sort_custom<T: Copy>(list: &mut [T], less: &impl Fn(&T, &T) -> bool) {
    fn rough<T: Copy>(v: &mut [T], mut last: usize, first: usize, mut depth: usize, less: &impl Fn(&T, &T) -> bool) {
        while last - first > 16 {
            assert!(depth > 0, "a list that would need a heap sort"); // none of ours is so far from sorted
            depth -= 1;
            let (a, b, c) = (first, first + (last - first) / 2, last - 1);
            let mut pivot = if less(&v[a], &v[b]) {
                if less(&v[b], &v[c]) {
                    b
                } else if less(&v[a], &v[c]) {
                    c
                } else {
                    a
                }
            } else if less(&v[a], &v[c]) {
                a
            } else if less(&v[b], &v[c]) {
                c
            } else {
                b
            };
            let (mut lo, mut hi) = (first, last);
            let start = pivot; // the scans stop at the place it had, wherever it goes
            let cut = loop {
                while lo != start && less(&v[lo], &v[pivot]) {
                    lo += 1;
                }
                hi -= 1;
                while hi != start && less(&v[pivot], &v[hi]) {
                    hi -= 1;
                }
                if lo >= hi {
                    break lo;
                }
                if pivot == lo {
                    pivot = hi;
                } else if pivot == hi {
                    pivot = lo;
                }
                v.swap(lo, hi);
                lo += 1;
            };
            rough(v, last, cut, depth, less);
            last = cut;
        }
    }
    if list.is_empty() {
        return;
    }
    rough(list, list.len(), 0, 2 * list.len().ilog2() as usize, less);
    // What is left is nearly in order, and an insertion sort leaves equals as they are.
    for i in 1..list.len() {
        let v = list[i];
        let mut j = i;
        while j > 0 && less(&v, &list[j - 1]) {
            list[j] = list[j - 1];
            j -= 1;
        }
        list[j] = v;
    }
}

#[derive(Clone, Copy)]
struct Point {
    from: u32,
    g: f32,
    f: f32,
    abs_g: f32,
    abs_f: f32,
    open: u32,
    closed: u32,
}

/// AStarGrid2D with octile distances and diagonals only where nothing is beside them.
pub struct Maze {
    wide: i32,
    high: i32,
    solid: Vec<bool>,
    points: Vec<Point>,
    pass: u32,
}

impl Maze {
    pub fn new(wide: i32, high: i32, solid: Vec<bool>) -> Maze {
        let none = Point { from: 0, g: 0.0, f: 0.0, abs_g: 0.0, abs_f: 0.0, open: 0, closed: 0 };
        Maze { wide, high, points: vec![none; solid.len()], solid, pass: 0 }
    }

    fn cost(&self, a: usize, b: usize) -> f32 {
        let w = self.wide as usize;
        let dx = (a % w).abs_diff(b % w) as f32;
        let dy = (a / w).abs_diff(b / w) as f32;
        let f = (std::f64::consts::SQRT_2 - 1.0) as f32;
        if dx < dy {
            f * dx + dy
        } else {
            f * dy + dx
        }
    }

    fn worse(&self, a: u32, b: u32) -> bool {
        let (a, b) = (&self.points[a as usize], &self.points[b as usize]);
        if a.f > b.f {
            true
        } else if a.f < b.f {
            false
        } else {
            a.g < b.g
        }
    }

    fn push_heap(&self, heap: &mut [u32], mut hole: usize, top: usize, v: u32) {
        while hole > top && self.worse(heap[(hole - 1) / 2], v) {
            heap[hole] = heap[(hole - 1) / 2];
            hole = (hole - 1) / 2;
        }
        heap[hole] = v;
    }

    fn pop_heap(&self, heap: &mut Vec<u32>) {
        let len = heap.len() - 1;
        let v = heap[len];
        heap[len] = heap[0];
        let mut hole = 0;
        let mut child = 2;
        while child < len {
            if self.worse(heap[child], heap[child - 1]) {
                child -= 1;
            }
            heap[hole] = heap[child];
            hole = child;
            child = 2 * (child + 1);
        }
        if child == len {
            heap[hole] = heap[child - 1];
            hole = child - 1;
        }
        self.push_heap(heap, hole, 0, v);
        heap.pop();
    }

    /// get_id_path(from, to, true)
    pub fn path(&mut self, from: Cell, to: Cell) -> Vec<Cell> {
        let w = self.wide as usize;
        let at = |c: Cell| c.x as usize + c.y as usize * w;
        let (begin, mut end) = (at(from), at(to));
        self.pass += 1;
        let pass = self.pass;
        if self.solid[begin] {
            return Vec::new();
        }
        if begin != end {
            let mut nearest: Option<usize> = None;
            let start = self.cost(begin, end);
            let p = &mut self.points[begin];
            (p.g, p.f, p.abs_g, p.abs_f) = (0.0, start, 0.0, start);
            let mut heap = vec![begin as u32];
            let mut found = false;
            while let Some(&p) = heap.first() {
                let p = p as usize;
                let me = self.points[p];
                if nearest.is_none_or(|n| {
                    let n = &self.points[n];
                    n.abs_f > me.abs_f || n.abs_f >= me.abs_f && n.abs_g > me.abs_g
                }) {
                    nearest = Some(p);
                }
                if p == end {
                    found = true;
                    break;
                }
                self.pop_heap(&mut heap);
                self.points[p].closed = pass;
                let (x, y) = ((p % w) as i32, (p / w) as i32);
                let open = |dx: i32, dy: i32| {
                    let (x, y) = (x + dx, y + dy);
                    (x >= 0 && y >= 0 && x < self.wide && y < self.high && !self.solid[x as usize + y as usize * w]).then(|| x as usize + y as usize * w)
                };
                let (top, right, bottom, left) = (open(0, -1), open(1, 0), open(0, 1), open(-1, 0));
                let near = [
                    top,
                    right,
                    bottom,
                    left,
                    left.and(top).and(open(-1, -1)),
                    top.and(right).and(open(1, -1)),
                    right.and(bottom).and(open(1, 1)),
                    bottom.and(left).and(open(-1, 1)),
                ];
                for e in near.into_iter().flatten() {
                    if self.points[e].closed == pass {
                        continue;
                    }
                    let g = self.points[p].g + self.cost(p, e);
                    let new = self.points[e].open != pass;
                    if new {
                        self.points[e].open = pass;
                        heap.push(e as u32);
                    } else if g >= self.points[e].g {
                        continue;
                    }
                    let f = g + self.cost(e, end);
                    let q = &mut self.points[e];
                    q.from = p as u32;
                    (q.g, q.f, q.abs_g, q.abs_f) = (g, f, g, f - g);
                    let hole = if new { heap.len() - 1 } else { heap.iter().position(|&x| x == e as u32).unwrap() };
                    self.push_heap(&mut heap, hole, 0, e as u32);
                }
            }
            if !found {
                end = nearest.unwrap();
            }
        }
        let mut out = vec![];
        let mut p = end;
        loop {
            out.push(cell((p % w) as i32, (p / w) as i32));
            if p == begin {
                break;
            }
            p = self.points[p].from as usize;
        }
        out.reverse();
        out
    }
}

#[cfg(test)]
mod tests {
    use super::to_float;

    #[test]
    fn decimals() {
        for t in ["0", "1.5", "-0.25", "560", "0.67", "1e3", "2.5e-3", "17.4", "1000000"] {
            assert_eq!(to_float(t), t.parse::<f64>().unwrap(), "{t}");
        }
        assert_eq!(to_float("0.9799999999999999"), 0.98);
        assert_eq!(to_float("118.99999999999999"), 119.0);
        assert_eq!(to_float("1.9500000000000002"), 1.95);
    }
}
