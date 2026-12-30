//! sim/kit_camps.gd: the one rule each faction of enemies has.
use crate::body::*;
use crate::data::{Data, Kind};
use crate::rules::{DT, TICK_HZ};
use crate::side::*;
use crate::v2::*;

#[derive(Clone, Debug, Default)]
pub struct Camp {
    pub cry: Option<Cry>,
    pub infect: Option<Infect>,
    pub bubble: Option<f64>, // seconds until it is back
    pub ignite: Option<Ignite>,
    pub frost: Option<Frost>,
    pub curse: Option<(f64, i64)>, // less, most
}

#[derive(Clone, Debug)]
pub struct Ignite {
    pub time: f64,
    pub dps: f64,
    pub jump: f64,
}

#[derive(Clone, Debug)]
pub struct Frost {
    pub gap: f64,
    pub most: f64,
    pub less: f64,
    pub time: f64,
    pub rest: f64,
    pub cure: f64,
}

#[derive(Clone, Debug)]
pub struct Cry {
    pub first: f64,
    pub every: f64,
    pub time: f64,
    pub rate: f64,
    pub speed: f64,
    pub by: usize,
    pub sooner: f64,
}

#[derive(Clone, Debug)]
pub struct Infect {
    pub kind: usize,
    pub time: f64,
    pub life: f64,
}

/// soft: whether a fallen one can be infected.
pub fn soft(k: &Kind) -> bool {
    k.light && !k.building
}

impl Side {
    /// Once a tick, after the auras and before anybody moves.
    pub fn camp_work(&mut self, c: &mut Ctx) {
        self.cry_out();
        self.infect(c);
        self.blow_bubbles(c);
        self.smoulder(c);
    }

    fn blow_bubbles(&mut self, c: &Ctx) {
        if self.camp.bubble.is_none() {
            return;
        }
        for &i in &self.units {
            let u = &mut self.all[i];
            if !u.film {
                u.pop -= DT;
                u.film = u.pop <= 0.0;
            }
        }
        for n in 0..self.units.len() {
            let i = self.units[n];
            let u = &mut self.all[i];
            let at = c.d.kinds[u.kind].renews;
            if at > 0.0 && u.hp > 0.0 && u.hp <= u.max_hp * at && !u.renewed {
                u.renewed = true;
                let (id, pos) = (u.id, u.pos);
                for &j in &self.units {
                    self.all[j].film = true;
                }
                tell!(self, "renew", "id" => Val::Id(id), "pos" => Val::At(pos));
            }
        }
    }

    /// Whether a bubble takes a whole hit on one of theirs, and bursts.
    pub fn bursts(&mut self, c: &mut Ctx, j: usize, over: f64) -> bool {
        let Some(every) = c.other.camp.bubble else { return false };
        let x = &mut c.other.all[j];
        if over < 1.0 || !x.film || self.shades[j].hp <= 0.0 || x.hp <= 0.0 {
            return false;
        }
        x.film = false;
        x.pop = every;
        tell!(self, "pop", "bug" => Val::Id(self.foe_id(j)), "pos" => Val::At(self.shades[j].pos));
        true
    }

    /// burn: what fire does to ours who are alight, and whom they pass it on to.
    fn smoulder(&mut self, c: &mut Ctx) {
        let Some(e) = self.against.ignite.clone() else { return };
        for n in 0..self.dead.len() {
            let (at, .., lit) = self.dead[n];
            if !lit {
                continue;
            }
            let mut next: Option<(f64, usize)> = None;
            for &i in &self.units {
                let u = &self.all[i];
                let far = u.pos.distance_to(at);
                if u.hp > 0.0 && u.alight <= 0.0 && far <= e.jump && next.map_or(true, |b| far < b.0) {
                    next = Some((far, i));
                }
            }
            if let Some((_, i)) = next {
                let u = &mut self.all[i];
                u.alight = e.time;
                let (id, to) = (u.id, u.pos);
                tell!(self, "kindle", "id" => Val::Id(id), "pos" => Val::At(at), "to" => Val::At(to));
            }
        }
        for n in 0..self.units.len() {
            let i = self.units[n];
            if self.all[i].alight > 0.0 && self.all[i].hp > 0.0 {
                self.hurt_own_by(c.d, i, e.dps * DT, 0.0, true, false);
                let u = &mut self.all[i];
                if u.hp > 0.0 {
                    u.alight = maxf(0.0, u.alight - DT);
                }
            }
        }
    }

    /// One of theirs has been hit by `by`, NONE for nobody's own blow.
    pub fn struck(&mut self, c: &mut Ctx, j: usize, by: i64) {
        let x = &mut c.other.all[j];
        if !x.unit {
            return;
        }
        if x.hp > 0.0 {
            if let Some(e) = &self.camp.ignite {
                x.alight = e.time;
            }
            let Some(e) = &self.camp.frost else { return };
            if self.tick < x.frost_at {
                return;
            }
            x.frost_at = self.tick + (e.gap * TICK_HZ as f64) as i64;
            x.frost += 1.0;
            if x.frost >= e.most {
                x.frost = 0.0;
                x.frost_at = self.tick + (e.rest * TICK_HZ as f64) as i64;
                let time = e.time;
                let b = &mut self.shades[j];
                b.stun = maxf(b.stun, time);
                let (kind, pos) = (b.kind, b.pos);
                tell!(self, "freeze", "bug" => Val::Id(self.foe_id(j)), "kind" => Val::Kind(kind), "pos" => Val::At(pos), "time" => Val::Num(time));
            }
            return;
        }
        if by == NONE || x.expires.is_some() {
            return;
        }
        let Some((_, most)) = c.other.camp.curse else { return };
        if let Some(i) = self.unit(by).filter(|&i| self.all[i].hp > 0.0) {
            let u = &mut self.all[i];
            u.curse = most.min(u.curse + 1);
            let (id, to) = (u.id, u.pos);
            let b = &self.shades[j];
            let (kind, pos) = (b.kind, b.pos);
            tell!(self, "curse", "id" => Val::Id(id), "kind" => Val::Kind(kind), "pos" => Val::At(pos), "to" => Val::At(to));
        }
    }

    /// dulled: what the other side's rule leaves of its damage, and of its attack speed.
    pub fn dulled(&self, i: usize, x: f64) -> f64 {
        match self.against.curse {
            Some((less, _)) if self.all[i].curse > 0 => x * (1.0 - less * self.all[i].curse as f64),
            _ => x,
        }
    }

    pub fn numbed(&self, i: usize, x: f64) -> f64 {
        match &self.against.frost {
            Some(e) if self.all[i].frost > 0.0 => x * (1.0 - e.less * self.all[i].frost),
            _ => x,
        }
    }

    pub fn thaw(&mut self, i: usize, healed: f64) {
        if let Some(e) = &self.against.frost {
            let u = &mut self.all[i];
            if u.frost > 0.0 {
                u.frost = maxf(0.0, u.frost - healed * e.cure);
            }
        }
    }

    fn cry_out(&mut self) {
        let Some(c) = &self.camp.cry else { return };
        for &i in &self.units {
            let u = &mut self.all[i];
            if u.wild > 0.0 {
                u.wild = maxf(0.0, u.wild - DT);
            }
        }
        if self.marching {
            return;
        }
        let by = self.units.iter().filter(|&&i| self.all[i].kind == c.by && self.all[i].hp > 0.0).count();
        self.cry_in -= DT * (1.0 + c.sooner * by as f64);
        if self.cry_in > 0.0 {
            return;
        }
        self.cry_in += c.every;
        let time = c.time;
        let mut ids = vec![];
        for &i in &self.units {
            let u = &mut self.all[i];
            if u.hp > 0.0 {
                u.wild = time;
                ids.push(u.id);
            }
        }
        tell!(self, "cry", "ids" => Val::Ids(ids));
    }

    fn infect(&mut self, c: &Ctx) {
        let Some(e) = &self.camp.infect else { return };
        let face = self.ahead.angle();
        for &(at, army, _, soft, _) in &c.other.dead {
            if army && soft {
                self.husks.push(Husk { kind: e.kind, pos: c.land.room_point(at), face, rank: 1, bulk: 1.0, grown: Default::default(), t: e.time, time: e.time, wave: false, hp: Some(1.0), twin: None, life: Some(e.life) });
            }
        }
    }

    /// How much faster it attacks and goes while it is wild, as factors.
    pub fn frenzy(&self, i: usize) -> (f64, f64) {
        match &self.camp.cry {
            Some(c) if self.all[i].wild > 0.0 => (1.0 + c.rate, 1.0 + c.speed),
            _ => (1.0, 1.0),
        }
    }
}

/// `foes.camp` of a town.
pub fn read(d: &Data, foes: Option<&serde_json::Value>) -> Result<Camp, String> {
    let mut out = Camp::default();
    let Some(all) = foes.and_then(|f| f.get("camp")).and_then(|c| c.as_object()) else { return Ok(out) };
    for (what, v) in all {
        let num = |k: &str| v[k].as_f64().ok_or_else(|| format!("camp.{what}.{k} is no number"));
        let kind = |k: &str| d.kind(v[k].as_str().ok_or_else(|| format!("camp.{what}.{k} is nobody"))?);
        match what.as_str() {
            "cry" => out.cry = Some(Cry { first: num("first")?, every: num("every")?, time: num("time")?, rate: num("rate")?, speed: num("speed")?, by: kind("by")?, sooner: num("sooner")? }),
            "infect" => out.infect = Some(Infect { kind: kind("kind")?, time: num("time")?, life: num("life")? }),
            "bubble" => out.bubble = Some(num("every")?),
            "ignite" => out.ignite = Some(Ignite { time: num("time")?, dps: num("dps")?, jump: num("jump")? }),
            "frost" => out.frost = Some(Frost { gap: num("gap")?, most: num("most")?, less: num("less")?, time: num("time")?, rest: num("rest")?, cure: num("cure")? }),
            "curse" => out.curse = Some((num("less")?, num("most")? as i64)),
            _ => return Err(format!("the camp's {what} is not ported yet")),
        }
    }
    Ok(out)
}
