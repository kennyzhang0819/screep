//! Holds a fight against what tools/rust/trace.gd wrote down of it in the game: everything about every body after every tick.
use crate::clash::Clash;
use crate::data::{Data, Town};
use crate::side::Order;
use serde_json::Value;

/// What is written down of a body, in this order, a 64-bit float each.
pub const FIELDS: [&str; 20] = ["id", "x", "y", "hp", "bark", "cd", "wind", "aim", "face", "target", "walking", "push", "still", "stuck", "order", "at.x", "at.y", "lock", "slow", "slow_t"];
/// And of a side before its bodies.
pub const HEAD: [&str; 4] = ["bodies", "shots", "marching", "rng"];

/// How many numbers were the same, or where the first is that is not.
pub fn compare(d: &Data, job: &Value, bytes: &[u8]) -> Result<usize, String> {
    let seed = job["seed"].as_f64().unwrap_or(1.0) as i64 as u64;
    let mut c = Clash::open(d, &Town::read(d, &job["a"])?, &Town::read(d, &job["b"])?, seed);
    let mut file = bytes.chunks_exact(8).map(|b| f64::from_le_bytes(b.try_into().unwrap()));
    let mut same = 0;
    while !c.decided {
        c.step(d);
        for (seat, s) in c.sides.iter().enumerate() {
            let other = &c.sides[1 - seat];
            let mut check = |what: &str, who: i64, ours: f64| match file.next() {
                None => Err(format!("tick {}: the game's fight was over", c.tick)),
                Some(v) if v.to_bits() == ours.to_bits() || v == ours => {
                    same += 1;
                    Ok(())
                }
                Some(v) => Err(format!("tick {} side {seat} body {who}: {what} is {v:?} in the game and {ours:?} here", c.tick)),
            };
            for (what, v) in HEAD.iter().zip([s.units.len() as f64, s.shots.len() as f64, s.marching as u8 as f64, (s.rng.state >> 32) as f64]) {
                check(what, -1, v)?;
            }
            for &i in &s.units {
                let u = &s.all[i];
                let b = &other.shades[i];
                let of = [
                    u.id as f64,
                    u.pos.x as f64,
                    u.pos.y as f64,
                    u.hp,
                    u.bark,
                    u.cd,
                    u.wind,
                    u.aim,
                    u.face,
                    crate::side::Side::id_of(1 - seat, u.target) as f64,
                    u.walking as u8 as f64,
                    u.push,
                    u.still,
                    u.stuck,
                    (u.order == Order::March) as u8 as f64,
                    u.order_at.x as f64,
                    u.order_at.y as f64,
                    u.lock,
                    b.slow,
                    b.slow_t,
                ];
                for (what, v) in FIELDS.iter().zip(of) {
                    check(what, u.id, v)?;
                }
            }
        }
    }
    let decided = file.next().ok_or("the game's fight went on")?;
    if decided != 1e9 + c.result as f64 || file.next().is_some() {
        return Err(format!("over at tick {} here with {}, not so in the game", c.tick, c.result));
    }
    Ok(same)
}
