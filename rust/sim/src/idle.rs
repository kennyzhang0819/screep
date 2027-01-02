//! Who stands about in a fight though there is somebody he could hit (docs/rounds.md, "Nobody stands about"). It only looks on.
use crate::body::*;
use crate::clash::Clash;
use crate::data::{Data, Town};
use crate::rules as R;
use crate::side::{Side, INF};
use crate::v2::*;
use serde_json::{json, Value};

/// Ticks without a blow, a cast or a step nearer from which on somebody stands about.
pub const LONG: i64 = 2 * R::TICK_HZ;
/// And as long as he walks: going round a front takes its time.
pub const WALK: i64 = 5 * R::TICK_HZ;
const NEARER: f64 = 0.3; // tiles that count as a step nearer

#[derive(Clone)]
struct Eye {
    since: i64, // the last tick he did something
    at: V2,     // where he was then
    cd: f64,
    way: f64, // tiles gone since
    was: V2,
    gap: f64,   // to the nearest he can hit, then
    worst: f64, // and the farthest he was from anybody since
    energy: f64,
    told: Option<Value>,
}

/// Every time somebody did nothing for LONG: who, when, how long, and what it looked like.
pub fn watch(d: &Data, left: &Town, right: &Town, seed: u64) -> Value {
    let mut c = Clash::open(d, left, right, seed);
    let mut eyes: [Vec<Option<Eye>>; 2] = [vec![], vec![]];
    let mut out = vec![];
    let mut alive = 0i64; // ticks of all armed units while there is somebody to hit
    while !c.decided {
        c.step(d);
        let marching = [c.sides[0].marching, c.sides[1].marching];
        for seat in 0..2 {
            let routed = c.sides[1 - seat].routed(d);
            let (me, other) = (&c.sides[seat], &c.sides[1 - seat]);
            let eyes = &mut eyes[seat];
            eyes.resize(me.all.len(), None);
            for i in 0..me.all.len() {
                let u = &me.all[i];
                let here = u.unit && u.hp > 0.0 && me.units.contains(&i) && u.sham.is_none() && u.limb.is_none();
                let k = me.stats(d, i);
                let base = &d.kinds[u.kind];
                let job = !k.armed() || k.speed <= 0.0 || base.speed <= 0.0 || k.dive.is_some() || k.circle.is_some();
                let near = if here && !job && !marching[seat] { nearest(d, me, i, routed) } else { None };
                let Some((foe, to, gap)) = near else {
                    if let Some(e) = eyes[i].take() {
                        out.extend(close(d, me, i, seat, &e, c.tick));
                    }
                    continue;
                };
                alive += 1;
                let e = eyes[i].get_or_insert_with(|| Eye { since: c.tick, at: u.pos, cd: u.cd, way: 0.0, was: u.pos, gap, worst: gap, energy: u.energy, told: None });
                let held = other.shades.get(i).is_some_and(|b| b.exists && (b.helpless() || b.fear.unwrap_or(0.0) > 0.0 || b.pinned() || b.hush >= c.tick));
                let aim = (u.target != NONE).then(|| me.find(u.target)).flatten().map(|j| (me.shades[j].pos, d.kinds[me.shades[j].kind].r));
                let struck = u.firing || u.cd > e.cd || u.wind > 0.0;
                let nearer = |to: V2| u.pos.distance_to(to) < e.at.distance_to(to) - NEARER;
                // One whose blow has still to come, in reach of somebody, fights.
                let fights = struck || u.cd > 0.0 && aim.is_some() && !u.walking;
                let busy = held || me.busy(i) || u.shift > 0.0 || u.moded && me.rooted(d, i) || u.holding != NONE || u.reel.is_some() || u.rolled.is_some();
                let cast = u.energy < e.energy - 1.0;
                e.energy = u.energy;
                let goes = nearer(to) || aim.is_some_and(|(at, _)| nearer(at));
                e.cd = u.cd;
                e.way += u.pos.distance_to(e.was);
                e.was = u.pos;
                if fights || busy || goes || cast {
                    let old = e.clone();
                    *e = Eye { since: c.tick, at: u.pos, way: 0.0, gap, worst: gap, told: None, ..e.clone() };
                    out.extend(close(d, me, i, seat, &old, c.tick));
                    continue;
                }
                e.worst = maxf(e.worst, gap);
                let long = c.tick - e.since;
                if e.told.is_none() && long >= LONG && (u.pos.distance_to(e.at) < 0.5 || long >= WALK || e.worst - e.gap > 3.0) {
                    // What he is up to, as it strikes one that he does nothing.
                    let touching = |v: &Body| v.pos.distance_to(u.pos) < base.r + d.kinds[v.kind].r + 0.15;
                    let shut = me.units.iter().filter(|&&v| v != i && !me.all[v].air && !u.air && touching(&me.all[v])).count();
                    let stand = me.units.iter().filter(|&&v| v != i && !me.all[v].air && !u.air && touching(&me.all[v]) && me.all[v].push <= 0.0).count();
                    e.told = Some(json!({"order": u.order.name(), "to": [u.order_at.x, u.order_at.y], "at": [u.pos.x, u.pos.y], "walking": u.walking, "target": aim.is_some(), "aim": aim.map(|(at, r)| at.distance_to(u.pos) - k.r - r),
                        "gap": gap, "foe": d.kinds[me.shades[foe].kind].name, "range": k.range, "min": k.min, "room": me.room(d, &c.land, i, routed), "shut": shut, "stand": stand, "path": u.path.is_some(), "since": u.since, "best": u.best.min(999.0), "push": u.push}));
                }
            }
        }
    }
    for seat in 0..2 {
        for i in 0..eyes[seat].len() {
            if let Some(e) = eyes[seat][i].take() {
                out.extend(close(d, &c.sides[seat], i, seat, &e, c.tick));
            }
        }
    }
    json!({"idle": out, "ticks": c.tick, "alive": alive, "r": c.result})
}

fn close(d: &Data, me: &Side, i: usize, seat: usize, e: &Eye, tick: i64) -> Option<Value> {
    let told = e.told.clone()?;
    let u = &me.all[i];
    Some(json!({"kind": d.kinds[u.kind].name, "side": seat, "id": u.id, "from": e.since, "long": tick - e.since, "moved": u.pos.distance_to(e.at), "way": e.way, "away": e.worst - e.gap, "x": (u.pos.x as f64 - e.at.x as f64) * me.ahead.x as f64, "how": told}))
}

/// The nearest of theirs whom one can hit: his place, where he is, and how far it is to him.
fn nearest(d: &Data, me: &Side, i: usize, routed: bool) -> Option<(usize, V2, f64)> {
    let u = &me.all[i];
    let k = me.stats(d, i);
    let mut best = None;
    let mut least = INF;
    for &j in &me.bugs {
        let b = &me.shades[j];
        let air = d.kinds[b.kind].air;
        if b.hp <= 0.0 || !b.known || !(k.can_hit(air) || air && routed) || b.lifted() && k.role == crate::data::Role::Melee {
            continue;
        }
        let gap = b.pos.distance_to(u.pos) - k.r - d.kinds[b.kind].r;
        if gap < least {
            least = gap;
            best = Some((j, b.pos, gap));
        }
    }
    best
}
