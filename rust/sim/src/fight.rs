//! tools/lab/fight.gd: one fight of the balance lab, and what there is to know about how it went, in the same words.
use crate::clash::Clash;
use crate::data::{Data, Town};
use crate::godot::Hash;
use crate::rules as R;
use crate::side::Side;
use crate::v2::snapped;
use serde_json::{json, Map, Value};

const LOOK: i64 = 2 * R::TICK_HZ; // ticks from one look to the next

/// The answer to a job of the lab: {do: "fight", a, b, seed, key}, or one of player.rs. An error says why it cannot be played here.
pub fn answer(d: &Data, job: &Value) -> Result<Value, String> {
    match job["do"].as_str() {
        Some("fight") => {}
        Some("run") => return crate::player::run(d, job),
        Some("settle") => return crate::player::settle(d, job),
        _ => return Err(format!("nobody here knows how to {}", job["do"])),
    }
    play(d, &Town::read(d, &job["a"])?, &Town::read(d, &job["b"])?, seed_of(job)?)
}

pub fn seed_of(job: &Value) -> Result<u64, String> {
    // Beyond these a number in JSON is no longer the one that was meant.
    Ok(job["seed"].as_f64().filter(|s| s.abs() <= 9007199254740992.0).ok_or("a fight without a seed")? as i64 as u64)
}

pub fn play(d: &Data, left: &Town, right: &Town, seed: u64) -> Result<Value, String> {
    let mut c = Clash::open(d, left, right, seed);
    let mut came = [vec![], vec![]]; // whoever was ever there at the end of a tick, by place
    let mut looks = vec![];
    let mut prints = 0;
    let hash = |prints: i64, print: i64| {
        let mut h = Hash::new();
        h.int(prints);
        h.int(print);
        h.done()
    };
    while !c.decided {
        c.step(d);
        for (s, came) in c.sides.iter().zip(&mut came) {
            came.resize(s.all.len(), false);
            for &i in &s.units {
                came[i] |= s.all[i].expires.is_none();
            }
        }
        if c.tick % LOOK == 0 && !c.decided {
            looks.push(look(&c));
            prints = hash(prints, c.print_of());
        }
    }
    if let Some(why) = c.astray() {
        return Err(why.into());
    }
    looks.push(look(&c));
    Ok(json!({"r": c.result, "t": tidy(c.tick as f64 / R::TICK_HZ as f64, 0.1, 1), "looks": looks, "came": came.map(|all| all.into_iter().filter(|x| *x).count()),
        "left": c.sides.each_ref().map(|s| kinds(d, s)), "mega": c.sides.each_ref().map(|s| s.beast.is_some()), "print": hash(prints, c.print_of())}))
}

/// Rounded, without the last bits that JSON.stringify leaves out.
fn tidy(v: f64, step: f64, digits: usize) -> f64 {
    format!("{:.digits$}", snapped(v, step)).parse().unwrap()
}

fn kinds(d: &Data, s: &Side) -> Value {
    let mut out = Map::new();
    for &i in s.units.iter().filter(|&&i| s.all[i].hp > 0.0 && s.all[i].expires.is_none()) {
        let n = out.entry(d.kinds[s.all[i].kind].name.clone()).or_insert(json!(0));
        *n = json!(n.as_i64().unwrap() + 1);
    }
    Value::Object(out)
}

fn look(c: &Clash) -> Value {
    let part = |s: &Side| tidy(s.share(), 0.0001, 4);
    let n = |s: &Side| if s.stands() { s.units.iter().filter(|&&i| s.all[i].hp > 0.0 && s.all[i].expires.is_none()).count().max(1) } else { 0 };
    json!([part(&c.sides[0]), n(&c.sides[0]), part(&c.sides[1]), n(&c.sides[1])])
}
