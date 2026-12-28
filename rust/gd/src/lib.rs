//! The fight in Rust as a Godot extension: a RustClash steps it and writes what changed into the dictionaries that the view reads
//! (tools/rust/clash_rust.gd).
use godot::prelude::*;
use screep_sim::data::Town;
use screep_sim::rules;
use screep_sim::side::{Event, Order, Side};
use screep_sim::v2::V2;
use screep_sim::{Clash, Data};
use std::collections::HashMap;

struct Screep;

#[gdextension]
unsafe impl ExtensionLibrary for Screep {}

fn vec(v: V2) -> Vector2 {
    Vector2::new(v.x, v.y)
}

#[derive(GodotClass)]
#[class(init, base=RefCounted)]
struct RustClash {
    data: Option<Data>,
    clash: Option<Clash>,
}

#[godot_api]
impl RustClash {
    /// The paths of the files it reads besides the packs.
    #[func]
    fn files() -> PackedStringArray {
        Data::FILES.iter().map(|p| GString::from(*p)).collect()
    }

    /// Every number of the rules it has of its own: [script, constant, value].
    #[func]
    fn numbers() -> VarArray {
        rules::ALL.iter().chain(rules::MORE).map(|(file, name, v)| varray![*file, *name, *v].to_variant()).collect()
    }

    /// `texts` is path -> text, a town is JSON. Gives why it cannot be fought here, or nothing.
    #[func]
    fn open(&mut self, texts: VarDictionary, left: GString, right: GString, game_seed: i64) -> GString {
        let texts: HashMap<String, String> = texts.iter_shared().map(|(k, v)| (k.to_string(), v.to_string())).collect();
        let mut begin = || -> Result<(), String> {
            let data = Data::read(&texts)?;
            let town = |t: &GString| Town::read(&data, &serde_json::from_str(&t.to_string()).map_err(|e| e.to_string())?);
            let mut clash = Clash::open(&data, &town(&left)?, &town(&right)?, game_seed as u64);
            clash.sides.iter_mut().for_each(|s| s.record = true);
            self.clash = Some(clash);
            self.data = Some(data);
            Ok(())
        };
        GString::from(&begin().err().unwrap_or_default())
    }

    /// One tick. Gives why the fight is no result, or nothing.
    #[func]
    fn step(&mut self) -> GString {
        let (Some(c), Some(d)) = (&mut self.clash, &self.data) else { return "not open".into() };
        for s in &mut c.sides {
            s.events.clear();
        }
        c.step(d);
        c.astray().unwrap_or("").into()
    }

    #[func]
    fn decided(&self) -> bool {
        self.clash.as_ref().is_some_and(|c| c.decided)
    }

    #[func]
    fn result(&self) -> i64 {
        self.clash.as_ref().map_or(0, |c| c.result as i64)
    }

    #[func]
    fn print_of(&self) -> i64 {
        self.clash.as_ref().map_or(0, |c| c.print_of())
    }

    #[func]
    fn marching(&self, seat: i64) -> bool {
        self.side(seat).is_some_and(|s| s.marching)
    }

    /// Writes how the bodies of a side are now into their dictionaries, those who fell in this tick included.
    #[func]
    fn write(&self, seat: i64, units: VarArray) {
        let Some(s) = self.side(seat) else { return };
        let first = Side::id_of(seat as usize, 0);
        for u in units.iter_shared() {
            let mut out: VarDictionary = u.to();
            let id: i64 = out.at("id").to();
            let Some(u) = s.all.get((id - first) as usize) else { continue };
            let target = |i: i32| Side::id_of(1 - seat as usize, i);
            out.set("pos", vec(u.pos));
            out.set("was", vec(u.was));
            out.set("last", vec(u.last));
            for (k, v) in [("hp", u.hp), ("bark", u.bark), ("bark_t", u.bark_t), ("cd", u.cd), ("wind", u.wind), ("aim", u.aim), ("face", u.face), ("push", u.push), ("still", u.still), ("stuck", u.stuck), ("lock", u.lock)] {
                out.set(k, v);
            }
            out.set("walking", u.walking);
            out.set("target", target(u.target));
            out.set("locked", target(u.locked));
            if u.sore >= 0 {
                out.set("sore", u.sore);
            }
            let mut order: VarDictionary = out.at("order").to();
            order.set("type", if u.order == Order::March { "attack_move" } else { "stop" });
            order.set("at", vec(u.order_at));
        }
    }

    /// What this side has laid on the other's bodies.
    #[func]
    fn write_shades(&self, seat: i64, shades: VarDictionary) {
        let Some(s) = self.side(seat) else { return };
        let first = Side::id_of(1 - seat as usize, 0);
        for (id, b) in shades.iter_shared() {
            let id: i64 = id.to();
            let mut b: VarDictionary = b.to();
            if let Some(x) = s.shades.get((id - first) as usize) {
                b.set("slow", x.slow);
                b.set("slow_t", x.slow_t);
            }
        }
    }

    #[func]
    fn shots(&self, seat: i64) -> VarArray {
        let (Some(s), Some(d)) = (self.side(seat), &self.data) else { return VarArray::new() };
        s.shots
            .iter()
            .map(|x| {
                let mut out = vdict! {
                    "kind" => d.kinds[x.kind].name.as_str(), "pos" => vec(x.pos), "from" => vec(x.from), "to" => vec(x.to), "target" => Side::id_of(1 - seat as usize, x.target),
                    "by" => x.by, "dmg" => x.dmg, "t" => x.t, "flight" => x.flight, "bounce" => x.bounce, "splash" => 0.0, "lob" => false,
                };
                if x.hop {
                    out.set("hop", true);
                }
                out.to_variant()
            })
            .collect()
    }

    /// What happened to a side in the last tick, worded as sim/squad.gd does.
    #[func]
    fn events(&self, seat: i64) -> VarArray {
        let (Some(s), Some(d)) = (self.side(seat), &self.data) else { return VarArray::new() };
        let name = |k: usize| d.kinds[k].name.as_str();
        s.events
            .iter()
            .map(|e| {
                match *e {
                    Event::Strike { id, target, kind, pos, dir } => vdict! {"type" => "strike", "id" => id, "target" => target, "kind" => name(kind), "pos" => vec(pos), "dir" => dir},
                    Event::Shoot { id, kind, pos, dir } => vdict! {"type" => "shoot", "id" => id, "kind" => name(kind), "pos" => vec(pos), "dir" => dir},
                    Event::Line { id, kind, pos, to, dir, width } => vdict! {"type" => "line", "id" => id, "kind" => name(kind), "pos" => vec(pos), "to" => vec(to), "dir" => dir, "width" => width},
                    Event::Hit { kind, pos, dir } => vdict! {"type" => "hit", "kind" => name(kind), "pos" => vec(pos), "dir" => dir},
                    Event::Down { id, kind, pos } => vdict! {"type" => "down", "id" => id, "kind" => name(kind), "pos" => vec(pos)},
                }
                .to_variant()
            })
            .collect()
    }
}

impl RustClash {
    fn side(&self, seat: i64) -> Option<&Side> {
        self.clash.as_ref()?.sides.get(seat as usize)
    }
}
