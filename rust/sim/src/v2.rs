//! Godot's Vector2: 32-bit parts, while every other number of a script has 64. Which sums are done in which width decides the
//! last bits, so whoever ports a line of GDScript goes by these.
use std::ops::{Add, AddAssign, Neg, Sub, SubAssign};

#[derive(Clone, Copy, PartialEq, Debug, Default)]
pub struct V2 {
    pub x: f32,
    pub y: f32,
}

#[derive(Clone, Copy, PartialEq, Eq, Debug, Default)]
pub struct Cell {
    pub x: i32,
    pub y: i32,
}

pub const ZERO: V2 = V2 { x: 0.0, y: 0.0 };
pub const ONE: V2 = V2 { x: 1.0, y: 1.0 };

/// Vector2(x, y) of two script numbers.
pub fn v2(x: f64, y: f64) -> V2 {
    V2 { x: x as f32, y: y as f32 }
}

pub fn cell(x: i32, y: i32) -> Cell {
    Cell { x, y }
}

impl Cell {
    pub fn corner(self) -> V2 {
        V2 { x: self.x as f32, y: self.y as f32 }
    }
    pub fn middle(self) -> V2 {
        self.corner() + V2 { x: 0.5, y: 0.5 }
    }
}

impl Add for V2 {
    type Output = V2;
    #[inline]
    fn add(self, o: V2) -> V2 {
        V2 { x: self.x + o.x, y: self.y + o.y }
    }
}
impl Sub for V2 {
    type Output = V2;
    #[inline]
    fn sub(self, o: V2) -> V2 {
        V2 { x: self.x - o.x, y: self.y - o.y }
    }
}
impl Neg for V2 {
    type Output = V2;
    #[inline]
    fn neg(self) -> V2 {
        V2 { x: -self.x, y: -self.y }
    }
}
impl AddAssign for V2 {
    #[inline]
    fn add_assign(&mut self, o: V2) {
        *self = *self + o;
    }
}
impl SubAssign for V2 {
    #[inline]
    fn sub_assign(&mut self, o: V2) {
        *self = *self - o;
    }
}

impl V2 {
    /// `v * number`: the number is narrowed first.
    #[inline]
    pub fn mul(self, k: f64) -> V2 {
        let k = k as f32;
        V2 { x: self.x * k, y: self.y * k }
    }
    #[inline]
    pub fn div(self, k: f64) -> V2 {
        let k = k as f32;
        V2 { x: self.x / k, y: self.y / k }
    }
    #[inline]
    pub fn length_squared(self) -> f64 {
        (self.x * self.x + self.y * self.y) as f64
    }
    #[inline]
    pub fn length(self) -> f64 {
        (self.x * self.x + self.y * self.y).sqrt() as f64
    }
    #[inline]
    pub fn distance_squared_to(self, o: V2) -> f64 {
        (self - o).length_squared()
    }
    #[inline]
    pub fn distance_to(self, o: V2) -> f64 {
        (self - o).length()
    }
    #[inline]
    pub fn dot(self, o: V2) -> f64 {
        (self.x * o.x + self.y * o.y) as f64
    }
    #[inline]
    pub fn normalized(self) -> V2 {
        let l = self.x * self.x + self.y * self.y;
        if l == 0.0 {
            return ZERO;
        }
        let l = l.sqrt();
        V2 { x: self.x / l, y: self.y / l }
    }
    #[inline]
    pub fn limit_length(self, most: f64) -> V2 {
        let most = most as f32;
        let l = (self.x * self.x + self.y * self.y).sqrt();
        if l > 0.0 && most < l {
            V2 { x: self.x / l * most, y: self.y / l * most }
        } else {
            self
        }
    }
    #[inline]
    pub fn lerp(self, to: V2, k: f64) -> V2 {
        let k = k as f32;
        V2 { x: self.x + (to.x - self.x) * k, y: self.y + (to.y - self.y) * k }
    }
    #[inline]
    pub fn clamp(self, lo: V2, hi: V2) -> V2 {
        fn c(v: f32, lo: f32, hi: f32) -> f32 {
            if v < lo {
                lo
            } else if v > hi {
                hi
            } else {
                v
            }
        }
        V2 { x: c(self.x, lo.x, hi.x), y: c(self.y, lo.y, hi.y) }
    }
    #[inline]
    pub fn min(self, o: V2) -> V2 {
        V2 { x: if self.x < o.x { self.x } else { o.x }, y: if self.y < o.y { self.y } else { o.y } }
    }
    #[inline]
    pub fn max(self, o: V2) -> V2 {
        V2 { x: if self.x > o.x { self.x } else { o.x }, y: if self.y > o.y { self.y } else { o.y } }
    }
    pub fn move_toward(self, to: V2, by: f64) -> V2 {
        let by = by as f32;
        let d = to - self;
        let len = (d.x * d.x + d.y * d.y).sqrt();
        if len <= by || len < 0.00001 {
            to
        } else {
            V2 { x: self.x + d.x / len * by, y: self.y + d.y / len * by }
        }
    }
    #[inline]
    pub fn orthogonal(self) -> V2 {
        V2 { x: self.y, y: -self.x }
    }
    #[inline]
    pub fn angle(self) -> f64 {
        (trig().angle)(self) as f64
    }
    #[inline]
    pub fn from_angle(a: f64) -> V2 {
        (trig().from_angle)(a as f32)
    }
    #[inline]
    pub fn rotated(self, by: f64) -> V2 {
        let V2 { x: c, y: s } = V2::from_angle(by);
        V2 { x: self.x * c - self.y * s, y: self.x * s + self.y * c }
    }
    /// Vector2i(v.floor())
    #[inline]
    pub fn floor(self) -> Cell {
        Cell { x: self.x.floor() as i32, y: self.y.floor() as i32 }
    }
}

/// Where sines and angles come from: this system's own library, or whoever has loaded the port and wants the very same as he has.
pub struct Trig {
    pub angle: fn(V2) -> f32,
    pub from_angle: fn(f32) -> V2,
    pub asin: fn(f64) -> f64,
}

static LENT: std::sync::OnceLock<Trig> = std::sync::OnceLock::new();
static OWN: Trig = Trig { angle: |v| v.y.atan2(v.x), from_angle: |a| V2 { x: a.cos(), y: a.sin() }, asin: f64::asin };

#[inline]
fn trig() -> &'static Trig {
    LENT.get().unwrap_or(&OWN)
}

pub fn asin(x: f64) -> f64 {
    (trig().asin)(x)
}

pub fn lend(t: Trig) {
    let _ = LENT.set(t);
}

/// Geometry2D.get_closest_point_to_segment
pub fn closest_on(p: V2, a: V2, b: V2) -> V2 {
    let q = p - a;
    let n = b - a;
    let l2 = n.x * n.x + n.y * n.y;
    if l2 < 1e-20 {
        return a;
    }
    let d = (n.x * q.x + n.y * q.y) / l2;
    if d <= 0.0 {
        a
    } else if d >= 1.0 {
        b
    } else {
        V2 { x: a.x + n.x * d, y: a.y + n.y * d }
    }
}

pub fn minf(a: f64, b: f64) -> f64 {
    if a < b {
        a
    } else {
        b
    }
}

pub fn maxf(a: f64, b: f64) -> f64 {
    if a > b {
        a
    } else {
        b
    }
}

pub fn rotate_toward(from: f64, to: f64, by: f64) -> f64 {
    use std::f64::consts::PI;
    let d = angle_difference(from, to);
    let most = d.abs();
    let step = if by < most - PI {
        most - PI
    } else if by > most {
        most
    } else {
        by
    };
    from + step * if d >= 0.0 { 1.0 } else { -1.0 }
}

/// Math.angle_difference
pub fn angle_difference(from: f64, to: f64) -> f64 {
    use std::f64::consts::TAU;
    let d = (to - from) % TAU;
    (2.0 * d) % TAU - d
}

pub fn snapped(v: f64, step: f64) -> f64 {
    (v / step + 0.5).floor() * step
}

pub fn signf(v: f64) -> i32 {
    (v > 0.0) as i32 - (v < 0.0) as i32
}
