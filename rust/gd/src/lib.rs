//! The fight in Rust as a Godot extension: a RustClash steps it and writes what changed into the dictionaries that the view reads
//! (tools/rust/clash_rust.gd).
use godot::prelude::*;
use screep_sim::data::Town;
use screep_sim::body::{Does, Flies, Val};
use screep_sim::side::{first_id, Side};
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
        Data::files().iter().map(GString::from).collect()
    }

    /// Every number of the rules it has read, once it is open: [script, constant, value].
    #[func]
    fn numbers(&self) -> VarArray {
        self.data.as_ref().map_or(VarArray::new(), |d| d.rules.numbers().into_iter().map(|(file, name, v)| varray![file, name, v].to_variant()).collect())
    }

    /// `texts` is path -> text, a town is JSON. Gives why it cannot be fought here, or nothing.
    #[func]
    fn open(&mut self, texts: VarDictionary, left: GString, right: GString, game_seed: i64) -> GString {
        let texts: HashMap<String, String> = texts.iter_shared().map(|(k, v)| (k.to_string(), v.to_string())).collect();
        let mut begin = || -> Result<(), String> {
            let data = Data::read(&texts)?;
            let town = |t: &GString| Town::read(&data, &screep_sim::godot::json(&t.to_string())?);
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
    fn stopped(&self) -> i64 {
        self.clash.as_ref().map_or(0, |c| c.stopped)
    }

    /// What a side is besides its bodies: [marching, routed, the state of its random numbers, whom it saw fall].
    #[func]
    fn standing(&self, seat: i64) -> VarArray {
        self.side(seat).map_or(VarArray::new(), |s| varray![s.marching, s.routed.1, s.rng.state as i64, s.kills])
    }

    /// Who is there, as [id, kind, rank], in order.
    #[func]
    fn units(&self, seat: i64) -> VarArray {
        let (Some(s), Some(d)) = (self.side(seat), &self.data) else { return VarArray::new() };
        s.units.iter().map(|&i| varray![s.all[i].id, d.kinds[s.all[i].kind].name.as_str(), s.all[i].rank].to_variant()).collect()
    }

    /// The ids of those who fight for the other side for now.
    #[func]
    fn taken(&self, seat: i64) -> PackedInt64Array {
        self.side(seat).map_or(PackedInt64Array::new(), |s| s.taken.iter().map(|&i| s.all[i].id).collect())
    }

    /// The ids of those of the other side that this one sees, in order.
    #[func]
    fn bugs(&self, seat: i64) -> PackedInt64Array {
        self.side(seat).map_or(PackedInt64Array::new(), |s| s.bugs.iter().map(|&j| s.foe_id(j)).collect())
    }

    /// The ids of those of the other side that this one has ever seen and who are not gone.
    #[func]
    fn known(&self, seat: i64) -> PackedInt64Array {
        self.side(seat).map_or(PackedInt64Array::new(), |s| (0..s.shades.len()).filter(|&j| s.shades[j].exists).map(|j| s.foe_id(j)).collect())
    }

    /// Writes how the units of a side are now into their dictionaries, those who fell in this tick included.
    #[func]
    fn write(&self, seat: i64, units: VarArray) {
        let Some(s) = self.side(seat) else { return };
        for u in units.iter_shared() {
            let mut out: VarDictionary = u.to();
            let id: i64 = out.at("id").to();
            let Some(u) = s.all.get((id - first_id(s.seat)) as usize) else { continue };
            for (k, v) in [("pos", u.pos), ("was", u.was), ("last", u.last), ("trod", u.trod), ("mark", u.mark)] {
                out.set(k, vec(v));
            }
            for (k, v) in [
                ("hp", u.hp),
                ("max_hp", u.max_hp),
                ("bark", u.bark),
                ("max_bark", u.max_bark),
                ("bark_t", u.bark_t),
                ("cd", u.cd),
                ("ab", u.ab),
                ("energy", u.energy),
                ("wind", u.wind),
                ("aim", u.aim),
                ("face", u.face),
                ("push", u.push),
                ("still", u.still),
                ("stuck", u.stuck),
                ("lock", u.lock),
                ("heat", u.heat),
                ("shift", u.shift),
                ("stim", u.stim),
                ("dash", u.dash),
                ("dash_cd", u.dash_cd),
                ("out", u.out),
                ("ward", u.ward),
                ("ward_t", u.ward_t),
                ("ward_cd", u.ward_cd),
                ("lay_cd", u.lay_cd),
                ("veil", u.veil),
                ("aura_dmg", u.aura_dmg),
                ("aura_rate", u.aura_rate),
                ("aura_armor", u.aura_armor),
                ("aura_charge", u.aura_charge),
                ("aura_speed", u.aura_speed),
                ("aura_heal", u.aura_heal),
            ] {
                out.set(k, v);
            }
            for (k, v) in [("walking", u.walking), ("firing", u.firing), ("air", u.air), ("moded", u.moded), ("mode_to", u.mode_to)] {
                out.set(k, v);
            }
            for (k, v) in [("target", u.target), ("locked", u.locked), ("beam", u.beam), ("heal_by", u.heal_by), ("heal_tick", u.heal_tick), ("mend_by", u.mend_by), ("mend_until", u.mend_until)] {
                out.set(k, v);
            }
            // The scripts have these only once there is something to say.
            for (k, v) in [("expires", u.expires), ("aligned", u.aligned)] {
                if let Some(v) = v {
                    out.set(k, v);
                }
            }
            for (k, yes, v) in [("sore", u.sore >= 0, u.sore), ("sown", u.sown >= 0, u.sown), ("holding", u.holding >= 0 || out.contains_key("holding"), u.holding)] {
                if yes {
                    out.set(k, v);
                }
            }
            for (k, yes, v) in [("busy_to", u.busy_to >= 0, u.busy_to), ("copied_to", u.copied_to >= 0, u.copied_to)] {
                if yes {
                    out.set(k, v);
                }
            }
            if u.seen > 0.0 || out.contains_key("seen") {
                out.set("seen", u.seen);
            }
            if let Some(more) = u.sham {
                out.set("sham", more);
            }
            if !u.waits.is_empty() {
                out.set("waits", &u.waits.iter().map(|t| t.to_variant()).collect::<VarArray>());
            }
            for (k, v) in [("cloaked", u.cloaked), ("relit", u.relit), ("raised", u.raised), ("gone", u.gone)] {
                if v || out.contains_key(k) {
                    out.set(k, v);
                }
            }
            if s.who.dig_in.is_some() {
                out.set("firm", u.firm);
            }
            if let Some(drones) = &u.drones {
                let list: VarArray = drones.iter().map(|e| vdict! {"pos" => vec(e.pos), "target" => e.target, "cd" => e.cd, "aim" => e.aim, "life" => e.life}.to_variant()).collect();
                out.set("drones", &list);
            }
            let mut order: VarDictionary = out.at("order").to();
            order.set("type", u.order.name());
            order.set("at", vec(u.order_at));
            order.set("target", u.order_target);
        }
    }

    /// Writes how this side has the other's bodies, and what it has laid on them, into their stand-ins.
    #[func]
    fn write_shades(&self, seat: i64, shades: VarDictionary) {
        let Some(s) = self.side(seat) else { return };
        for (id, b) in shades.iter_shared() {
            let id: i64 = id.to();
            let mut b: VarDictionary = b.to();
            let Some(x) = s.shades.get((id - first_id(1 - s.seat)) as usize) else { continue };
            for (k, v) in [("pos", x.pos), ("was", x.was), ("seen_at", x.seen_at)] {
                b.set(k, vec(v));
            }
            for (k, v) in [("hp", x.hp), ("aim", x.aim), ("stun", x.stun), ("slow", x.slow), ("slow_t", x.slow_t)] {
                b.set(k, v);
            }
            b.set("target", x.target);
            b.set("biting", x.biting);
            for (k, v) in [("lift", x.lift), ("pin", x.pin), ("stasis", x.stasis), ("expose_t", x.expose_t), ("jam", x.jam), ("blind", x.blind), ("rend_t", x.rend_t), ("spotted", x.spotted), ("fetched", x.fetched)] {
                if let Some(v) = v {
                    b.set(k, v);
                }
            }
            if x.expose_t.is_some() {
                b.set("expose", x.expose);
            }
            if x.rend_t.is_some() {
                b.set("rend", x.rend);
            }
            if x.blind.is_some() {
                b.set("blind_to", x.blind_to);
            }
        }
    }

    /// The guns and stones of a side, worded as the scripts do.
    #[func]
    fn turrets(&self, seat: i64) -> VarArray {
        let (Some(s), Some(d)) = (self.side(seat), &self.data) else { return VarArray::new() };
        s.turrets
            .iter()
            .map(|&i| {
                let t = &s.all[i];
                let mut out = vdict! {
                    "id" => t.id, "kind" => d.kinds[t.kind].name.as_str(), "pos" => vec(t.pos), "hp" => t.hp, "max_hp" => t.max_hp, "cd" => t.cd, "life" => t.life, "aim" => t.aim, "firing" => false,
                };
                if t.owner >= 0 {
                    for (k, v) in [("max_life", t.max_life.to_variant()), ("owner", t.owner.to_variant()), ("power", t.power.to_variant()), ("beam", Vector2::ZERO.to_variant()), ("room", 0.to_variant()), ("plinth", false.to_variant())] {
                        out.set(k, &v);
                    }
                } else {
                    out.set("maker", d.kinds[t.maker].name.as_str());
                }
                if t.sore >= 0 {
                    out.set("sore", t.sore);
                }
                out.to_variant()
            })
            .collect()
    }

    /// The zones of a side, each with a `serial` of its own.
    #[func]
    fn zones(&self, seat: i64) -> VarArray {
        let Some(s) = self.side(seat) else { return VarArray::new() };
        s.zones
            .iter()
            .map(|z| {
                let mut out = vdict! {"serial" => z.serial, "kind" => z.name.as_str(), "pos" => vec(z.pos), "radius" => z.radius, "t" => z.t};
                let mut put = |k: &str, v: Variant| {
                    out.set(k, &v);
                };
                if z.owner >= 0 {
                    put("owner", z.owner.to_variant());
                }
                match z.does {
                    Does::Burn | Does::Blast => {
                        put("dps", z.dps.to_variant());
                        put("dmg", z.dmg.to_variant());
                        put("stun", z.stun.to_variant());
                        put("low", z.low.to_variant());
                        put("fuse", z.time.to_variant());
                    }
                    Does::Storm | Does::Fungus => {
                        put("dps", z.dps.to_variant());
                        put("slow", z.slow.to_variant());
                    }
                    Does::Ball => {
                        put("to", vec(z.to).to_variant());
                        put("speed", z.speed.to_variant());
                        put("dmg", z.dmg.to_variant());
                        put("stun", 0.0.to_variant());
                        put("low", z.low.to_variant());
                    }
                    Does::Trap => {
                        put("time", z.time.to_variant());
                        put("arm", z.arm.to_variant());
                        put("armed", z.armed.to_variant());
                    }
                    Does::Warp => put("slow", z.slow.to_variant()),
                    Does::Yamato => {
                        put("target", z.target.to_variant());
                        put("from", vec(z.from).to_variant());
                        put("dmg", z.dmg.to_variant());
                        put("charge", z.time.to_variant());
                        put("energy", z.energy.to_variant());
                    }
                    Does::Leash | Does::Deadeye | Does::Blackout | Does::Corrode | Does::Haze | Does::Cling => {
                        put("time", z.time.to_variant());
                        if !matches!(z.does, Does::Haze | Does::Cling) {
                            put("from", vec(z.from).to_variant());
                        }
                        if z.target >= 0 {
                            put("target", z.target.to_variant());
                        }
                        if z.does == Does::Deadeye {
                            put("energy", z.energy.to_variant());
                        }
                    }
                }
                out.to_variant()
            })
            .collect()
    }

    #[func]
    fn husks(&self, seat: i64) -> VarArray {
        let (Some(s), Some(d)) = (self.side(seat), &self.data) else { return VarArray::new() };
        let time = s.who.husks.as_ref().map_or(0.0, |e| e.time);
        s.husks.iter().map(|h| vdict! {"kind" => d.kinds[h.kind].name.as_str(), "pos" => vec(h.pos), "face" => h.face, "rank" => h.rank, "t" => h.t, "time" => time}.to_variant()).collect()
    }

    #[func]
    fn shots(&self, seat: i64) -> VarArray {
        let (Some(s), Some(d)) = (self.side(seat), &self.data) else { return VarArray::new() };
        s.shots
            .iter()
            .map(|x| {
                let mut out = vdict! {
                    "kind" => d.kinds[x.kind].name.as_str(), "pos" => vec(x.pos), "from" => vec(x.from), "to" => vec(x.to), "target" => x.target,
                    "dmg" => x.dmg, "t" => x.t, "flight" => x.flight, "bounce" => x.bounce, "splash" => x.splash, "lob" => x.lob,
                };
                if x.by >= 0 {
                    out.set("by", x.by);
                }
                if x.hop {
                    out.set("hop", true);
                }
                if x.sham {
                    out.set("sham", true);
                }
                match x.flies {
                    Flies::Toss(push) => out.set("toss", &vdict! {"push" => push}),
                    Flies::Yamato => out.set("yamato", true),
                    Flies::Plain => {}
                }
                out.to_variant()
            })
            .collect()
    }

    /// What happened to a side in the last tick, worded as the scripts do.
    #[func]
    fn events(&self, seat: i64) -> VarArray {
        let (Some(s), Some(d)) = (self.side(seat), &self.data) else { return VarArray::new() };
        s.events
            .iter()
            .map(|e| {
                let mut out = vdict! {"type" => e.what};
                for (k, v) in &e.with {
                    let v = match v {
                        Val::Id(v) => v.to_variant(),
                        Val::Num(v) => v.to_variant(),
                        Val::At(v) => vec(*v).to_variant(),
                        Val::Kind(v) => d.kinds[*v].name.to_variant(),
                        Val::Word(v) => v.to_variant(),
                        Val::Flag(v) => v.to_variant(),
                    };
                    out.set(*k, &v);
                }
                out.to_variant()
            })
            .collect()
    }
}

impl RustClash {
    fn side(&self, seat: i64) -> Option<&Side> {
        self.clash.as_ref()?.sides.get(seat as usize)
    }
}
