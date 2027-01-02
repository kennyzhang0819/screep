//! sim/kit_bosses.gd: bodies that hang together of parts, twins who get each other up again, those who leave another form of themselves, and the dead
//! who get up once.
use crate::body::*;
use crate::data::{power, Data};
use crate::land::Land;
use crate::side::*;
use crate::v2::*;

impl Side {
    /// open: puts everybody's parts on him, as the army is set up.
    pub fn put_on(&mut self, d: &Data, land: &Land) {
        for i in self.units.clone() {
            for n in 0..d.kinds[self.all[i].kind].parts.len() {
                let (part, at) = &d.kinds[self.all[i].kind].parts[n];
                let at = v2(at.x as f64 * self.ahead.x as f64, at.y as f64);
                let u = &self.all[i];
                let (pos, bulk, grown, rank) = (u.pos, u.bulk, u.grown, u.rank);
                let j = self.add_like(d, land, (bulk, grown), part.kind, pos, rank);
                let x = &mut self.all[j];
                x.limb = Some((i, at));
                x.pos = pos + at;
                x.was = x.pos;
                x.last = x.pos;
            }
        }
    }

    /// Once everybody has moved, parts are where their body is.
    pub fn hang_on(&mut self) {
        for n in 0..self.units.len() {
            let j = self.units[n];
            if let Some((i, at)) = self.all[j].limb {
                if self.all[i].there {
                    self.all[j].pos = self.all[i].pos + at;
                    self.all[j].last = self.all[j].pos;
                }
            }
        }
    }

    /// Whether nothing can be done to him, for a part of him lives.
    pub fn sealed(&self, d: &Data, i: usize) -> bool {
        self.all[i].unit && !d.kinds[self.all[i].kind].parts.is_empty() && self.units.iter().any(|&j| self.all[j].hp > 0.0 && self.all[j].limb.is_some_and(|l| l.0 == i))
    }

    fn lives(&self, kind: usize) -> bool {
        self.units.iter().any(|&j| self.all[j].kind == kind && self.all[j].hp > 0.0)
    }

    /// fell: what is to come of him.
    pub fn pass(&mut self, d: &Data, land: &Land, i: usize) {
        let u = &self.all[i];
        let k = &d.kinds[u.kind];
        if u.expires.is_some() || u.eaten {
            return;
        }
        let husk = |kind: usize, time: f64, hp: f64, twin: Option<usize>| Husk {
            kind,
            pos: land.room_point(u.pos),
            face: u.face,
            rank: u.rank,
            bulk: u.bulk,
            grown: Default::default(),
            t: time,
            time,
            wave: false,
            hp: Some(hp),
            twin,
        };
        let left = match (&k.twin, &k.next) {
            (Some(t), _) if self.lives(t.kind) => husk(u.kind, t.every, t.life, Some(t.kind)),
            (_, Some(n)) => husk(n.kind, n.every, 1.0, None),
            _ => match k.returns {
                Some((time, hp)) if !u.relit => husk(u.kind, time, hp, None),
                _ => return,
            },
        };
        self.husks.push(left);
    }

    /// Whether a husk stays down for good, as nobody is left to get him up.
    pub fn cold(&self, h: &Husk) -> bool {
        h.twin.is_some_and(|t| !self.lives(t))
    }

    /// The health of all forms still to come, of who stands and of what lies there.
    pub fn coming(&self, d: &Data) -> f64 {
        let whole = |kind: usize, rank: i64, bulk: f64| {
            let k = &d.kinds[kind];
            even(k.hp * (power(&self.r, d.house(&k.name), rank) * bulk), self.r.EVEN)
        };
        let later = |kind: usize, rank: i64, bulk: f64| {
            let (mut out, mut at) = (0.0, kind);
            while let Some(n) = &d.kinds[at].next {
                out += whole(n.kind, rank, bulk);
                at = n.kind;
            }
            out
        };
        let mut out = 0.0;
        for &i in &self.units {
            let u = &self.all[i];
            if u.hp > 0.0 && u.expires.is_none() {
                out += later(u.kind, u.rank, u.bulk);
            }
        }
        for h in &self.husks {
            if h.hp.is_some() && h.twin.is_none() {
                out += whole(h.kind, h.rank, h.bulk) + later(h.kind, h.rank, h.bulk);
            }
        }
        out
    }
}
