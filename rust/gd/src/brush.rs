//! Lines, triangles and ellipses of whole art pixels: `line`, `poly`, `arc` and what `_stamp` does with an ellipse in view/pix.gd, for any script
//! that draws them. See docs/performance.md.
use crate::paint::{at, edge, fill, of, oval_rows, snap, v2, Brush, T};
use godot::classes::RenderingServer;
use godot::prelude::*;
use screep_sim::v2::V2;
use std::collections::{HashMap, HashSet};

#[derive(GodotClass)]
#[class(init, base=RefCounted)]
pub struct RustBrush {
    ovals: HashMap<(i32, i32, bool), Vec<Rect2>>,
}

fn brush(ci: Rid, step: f64) -> Brush {
    Brush { rs: RenderingServer::singleton(), ci, step, white: None }
}

#[godot_api]
impl RustBrush {
    #[func]
    fn line(&self, ci: Rid, a: Vector2, b: Vector2, col: Color, w: i64, step: f64) {
        brush(ci, step).line(of(a), of(b), col, w as i32);
    }

    /// An ellipse of `n` art pixels with its corner at `from`, each as big as `unit`.
    #[func]
    fn oval(&mut self, ci: Rid, n: Vector2i, hollow: bool, from: Vector2, unit: Vector2, col: Color) {
        let n = (n.x, n.y);
        let mut b = brush(ci, 1.0);
        for r in self.ovals.entry((n.0, n.1, hollow)).or_insert_with(|| if hollow { edge(&oval_rows(n)) } else { fill(&oval_rows(n)) }) {
            b.rect(Rect2::new(from + r.position * unit, r.size * unit), col);
        }
    }

    /// Pix.arc
    #[func]
    fn arc(&self, ci: Rid, c: Vector2, r: f64, a0: f64, sweep: f64, col: Color, n: i64, step: f64) {
        let mut b = brush(ci, step);
        let c = snap(of(c), step);
        let mut seen = HashSet::new();
        let steps = ((sweep.abs() * r / T * 1.5).ceil() as i64).max(4);
        for i in 0..=steps {
            let p = V2::from_angle(a0 + sweep * i as f64 / steps as f64).mul(r).div(T) - V2 { x: 1.0, y: 1.0 }.mul(n as f64).div(2.0);
            let p = V2 { x: p.x.round(), y: p.y.round() };
            if seen.insert((p.x as i64, p.y as i64)) {
                b.rect(Rect2::new(at(c + p.mul(T)), at(v2(n as f64, n as f64).mul(T))), col);
            }
        }
    }

    /// Pix.poly
    #[func]
    fn poly(&self, ci: Rid, pts: PackedVector2Array, col: Color, step: f64) {
        let pts: Vec<V2> = pts.as_slice().iter().map(|&p| of(p)).collect();
        if pts.len() < 3 {
            return;
        }
        let o = snap(pts[0], step);
        let own: Vec<V2> = pts.iter().map(|&p| (p - o).div(T)).collect();
        let highs = pts.iter().map(|p| (p.y - o.y) as f64 / T);
        let (lo, hi) = highs.fold((f64::INFINITY, f64::NEG_INFINITY), |(lo, hi), y| (lo.min(y), hi.max(y)));
        if hi - lo > 2000.0 {
            return;
        }
        let mut rows: Vec<[i32; 3]> = vec![];
        for y in lo.floor() as i32..hi.ceil() as i32 {
            let yc = y as f64 + 0.5;
            let (mut x0, mut x1) = (f64::INFINITY, f64::NEG_INFINITY);
            for (i, a) in own.iter().enumerate() {
                let b = own[(i + 1) % own.len()];
                let (ax, ay, bx, by) = (a.x as f64, a.y as f64, b.x as f64, b.y as f64);
                if ay <= yc && by > yc || by <= yc && ay > yc {
                    let x = ax + (yc - ay) / (by - ay) * (bx - ax);
                    x0 = x0.min(x);
                    x1 = x1.max(x);
                }
            }
            if x0 < x1 {
                let s0 = x0.round() as i32;
                rows.push([y, s0, (x1.round() as i32).max(s0 + 1)]);
            }
        }
        let mut b = brush(ci, step);
        for r in fill(&rows) {
            b.rect(Rect2::new(at(o + of(r.position).mul(T)), at(of(r.size).mul(T))), col);
        }
    }
}
