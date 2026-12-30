//! sim/kit_camps.gd: the one rule each faction of enemies has.
use crate::body::*;
use crate::data::{Data, Kind};
use crate::rules::DT;
use crate::side::*;
use crate::v2::*;

#[derive(Clone, Debug, Default)]
pub struct Camp {
    pub cry: Option<Cry>,
    pub infect: Option<Infect>,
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
    pub fn camp_work(&mut self, c: &Ctx) {
        self.cry_out();
        self.infect(c);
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
        for &(at, army, _, soft) in &c.other.dead {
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
            _ => return Err(format!("the camp's {what} is not ported yet")),
        }
    }
    Ok(out)
}
