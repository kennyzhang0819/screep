//! Holds a fight against what tools/rust/trace.gd wrote down of it in the game: everything about everything after every tick.
use crate::body::Order;
use crate::clash::Clash;
use crate::data::{Data, Town};
use crate::side::Side;
use crate::v2::maxf;
use serde_json::Value;

/// What is written down of a side, in order, a 64-bit float each: first of all this, then its bodies, its guns and stones, its shots,
/// zones and shells, each by its own fields.
const HEAD: &str = "taken units turrets shots zones husks marching rng rng.low asleep rising lost woken points all_points beast called whole";
const BODY: &str = "id kind x y last.x last.y hp max_hp bark cd ab energy wind aim face firing target walking air push still stuck order at.x at.y order.target lock beam heat shift moded stim dash veil ward ward_t \
    lay_cd aura_dmg aura_rate aura_armor aura_cut aura_speed aura_heal expires holding left stun slow slow_t lift pin stasis expose expose_t sear sore bulk murk murk_until fear queue warm scraps sewn size max_bark bark_t locked was.x was.y waits.1 waits.2 busy urge sham seen copied jam blind rend rend_t spotted fetched grown boon.dmg boon.rate taunt_cd ember lives court taunt_t hush risen boon.hp lay_t call_t holds doze";
const RIDER: &str = "id kind x y hp max_hp cd energy wind aim face target aura_dmg aura_rate";
const TURRET: &str = "id kind x y hp aim cd life firing haste";
const SHOT: &str = "kind x y from.x from.y to.x to.y target dmg t flight splash bounce";
const ZONE: &str = "x y radius t fly lit wade";
const HUSK: &str = "x y face t bulk";
const RISER: &str = "x y t";

fn numbers(d: &Data, s: &Side, other: &Side, out: &mut Vec<(&'static str, i64, f64)>) {
    let mut put = |names: &'static str, who: i64, of: &[f64]| {
        let names: Vec<&str> = names.split_whitespace().collect();
        assert_eq!(names.len(), of.len());
        out.extend(names.into_iter().zip(of).map(|(n, v)| (n, who, *v)));
    };
    let on = |b: bool| b as u8 as f64;
    // A kind goes by the sum of its letters, which is the same on both sides.
    let kind = |k: usize| d.kinds[k].name.bytes().fold(0, |sum: i64, b| (sum * 31 + b as i64) % 1_000_003) as f64;
    put(HEAD, -1, &[s.taken.len() as f64, s.units.len() as f64, s.turrets.len() as f64, s.shots.len() as f64, s.zones.len() as f64, s.husks.len() as f64, on(s.marching), (s.rng.state >> 32) as f64, (s.rng.state & 0xffffffff) as f64, s.asleep.len() as f64, s.rising.len() as f64, s.lost as f64, s.woken as f64, s.points as f64, s.all_points as f64, s.beast.map_or(-1.0, |i| s.all[i].id as f64), s.called as f64, s.whole]);
    for &i in &s.units {
        let u = &s.all[i];
        let none = Default::default();
        let b = other.shades.get(i).unwrap_or(&none);
        let order = match u.order {
            Order::Stop => 0.0,
            Order::March => 1.0,
            Order::Move => 2.0,
            Order::Hold => 3.0,
            Order::Attack => 4.0,
        };
        put(
            BODY,
            u.id,
            &[
                u.id as f64, kind(u.kind), u.pos.x as f64, u.pos.y as f64, u.last.x as f64, u.last.y as f64, u.hp, u.max_hp, u.bark, u.cd, u.ab, u.energy, u.wind, u.aim, u.face, on(u.firing), u.target as f64,
                on(u.walking), on(u.air), u.push, u.still, u.stuck, order, u.order_at.x as f64, u.order_at.y as f64, u.order_target as f64, u.lock, u.beam as f64, u.heat, u.shift, on(u.moded), u.stim, u.dash, u.veil, u.ward, u.ward_t,
                u.lay_cd, u.aura_dmg, u.aura_rate, u.aura_armor, u.aura_cut, u.aura_speed, u.aura_heal, u.expires.unwrap_or(-1.0), u.holding as f64, u.left.min(1e9), b.stun, b.slow, b.slow_t, b.lift.unwrap_or(0.0), b.pin.unwrap_or(0.0),
                b.stasis.unwrap_or(0.0), b.expose, b.expose_t.unwrap_or(0.0), b.sear, u.sore as f64, u.bulk, u.murk, u.murk_until as f64, b.fear.unwrap_or(0.0), u.queue.len() as f64, u.warm, u.scraps as f64, u.sewn as f64, u.size, u.max_bark, u.bark_t, u.locked as f64, u.was.x as f64, u.was.y as f64,
                u.waits.first().copied().unwrap_or(0.0), u.waits.get(1).copied().unwrap_or(0.0), u.busy_to as f64, u.urge as f64, u.sham.unwrap_or(0.0), maxf(0.0, u.seen.unwrap_or(0.0)), u.copied_to as f64,
                b.jam.unwrap_or(0.0), b.blind.unwrap_or(0.0), b.rend, b.rend_t.unwrap_or(0.0), b.spotted.unwrap_or(0.0), b.fetched.unwrap_or(0.0),
                u.grown as f64, u.more.unwrap_or(0.0), u.quick.unwrap_or(0.0), u.taunt_cd, u.ember.max(-1) as f64, u.lives as f64, u.court as f64, maxf(0.0, b.taunt_t), b.hush as f64,
                u.risen as f64, u.tough, u.lay_t.unwrap_or(0.0), u.call_t.unwrap_or(0.0), u.holds.map_or(-1.0, |h| h as f64), b.doze.unwrap_or(0.0),
            ],
        );
    }
    for &i in s.units.iter().flat_map(|&i| &s.all[i].cargo) {
        let p = &s.all[i];
        put(RIDER, p.id, &[p.id as f64, kind(p.kind), p.pos.x as f64, p.pos.y as f64, p.hp, p.max_hp, p.cd, p.energy, p.wind, p.aim, p.face, p.target as f64, p.aura_dmg, p.aura_rate]);
    }
    for &i in &s.turrets {
        let t = &s.all[i];
        put(TURRET, t.id, &[t.id as f64, kind(t.kind), t.pos.x as f64, t.pos.y as f64, t.hp, t.aim, t.cd, t.life, on(t.firing), t.haste]);
    }
    for (n, x) in s.shots.iter().enumerate() {
        put(SHOT, n as i64, &[kind(x.kind), x.pos.x as f64, x.pos.y as f64, x.from.x as f64, x.from.y as f64, x.to.x as f64, x.to.y as f64, x.target as f64, x.dmg, x.t, x.flight, x.splash, x.bounce as f64]);
    }
    for (n, z) in s.zones.iter().enumerate() {
        put(ZONE, n as i64, &[z.pos.x as f64, z.pos.y as f64, z.radius, z.t, z.fly, on(z.lit), z.wade]);
    }
    for (n, h) in s.husks.iter().enumerate() {
        put(HUSK, n as i64, &[h.pos.x as f64, h.pos.y as f64, h.face, h.t, h.bulk]);
    }
    for (n, r) in s.rising.iter().enumerate() {
        put(RISER, n as i64, &[r.pos.x as f64, r.pos.y as f64, r.t]);
    }
}

/// How many numbers were the same, or where the first is that is not.
pub fn compare(d: &Data, job: &Value, bytes: &[u8]) -> Result<usize, String> {
    let seed = crate::fight::seed_of(job)?;
    let mut c = Clash::open(d, &Town::read(d, &job["a"])?, &Town::read(d, &job["b"])?, seed);
    let mut file = bytes.chunks_exact(8).map(|b| f64::from_le_bytes(b.try_into().unwrap()));
    let (mut same, mut ours) = (0, vec![]);
    while !c.decided {
        c.step(d);
        for (seat, s) in c.sides.iter().enumerate() {
            ours.clear();
            numbers(d, s, &c.sides[1 - seat], &mut ours);
            for &(what, who, v) in &ours {
                match file.next() {
                    None => return Err(format!("tick {}: the game's fight was over", c.tick)),
                    Some(g) if g.to_bits() == v.to_bits() || g == v => same += 1,
                    Some(g) => {
                        let u = s.all.iter().find(|u| u.id == who).map_or("", |u| &d.kinds[u.kind].name);
                        return Err(format!("tick {} side {seat} {who} {u}: {what} is {g:?} in the game and {v:?} here", c.tick));
                    }
                }
            }
        }
    }
    if let Some(why) = c.astray() {
        return Err(why.into());
    }
    let decided = file.next().ok_or("the game's fight went on")?;
    if decided != 1e9 + c.result as f64 || file.next().is_some() {
        return Err(format!("over at tick {} here with {}, not so in the game", c.tick, c.result));
    }
    Ok(same)
}
