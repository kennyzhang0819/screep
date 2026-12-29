//! sim/clash.gd: two towns fight it out.
use crate::data::{Data, Town};
use crate::godot::Hash;
use crate::land::Land;
use crate::rules as R;
use crate::side::{Ctx, Side};
use crate::v2::signf;

pub struct Clash {
    pub sides: [Side; 2],
    pub land: Land,
    pub tick: i64,
    pub decided: bool,
    pub stopped: i64, // ticks the clock stood still, or was put back by
    cleared: i64,     // those of them that went by while a side was cleared away
    pub result: i32, // for the left side: 1 won, -1 lost, 0 a draw
}

/// Who has the larger part of his army left, or of all else, if neither has any of it.
fn ahead(a: &Side, b: &Side) -> i32 {
    let by = a.army_share() - b.army_share();
    signf(if by != 0.0 { by } else { a.share() - b.share() })
}

impl Clash {
    pub fn open(d: &Data, left: &Town, right: &Town, game_seed: u64) -> Clash {
        let mut c = Clash { sides: [Side::new(d, 0, game_seed, left.who.clone()), Side::new(d, 1, game_seed, right.who.clone())], land: Land::new(d), tick: 0, stopped: 0, cleared: 0, decided: false, result: 0 };
        c.sides[0].settle_in(d, &c.land, left, right);
        c.sides[1].settle_in(d, &c.land, right, left);
        c.watch(d);
        c
    }

    fn watch(&mut self, d: &Data) {
        let [a, b] = &mut self.sides;
        a.watch(d, b);
        b.watch(d, a);
    }

    /// Does something for each side with the other at hand, the one whose turn it is first.
    fn each(&mut self, mut does: impl FnMut(&mut Side, &mut Side, &mut Land)) {
        let [a, b] = &mut self.sides;
        if self.tick % 2 == 0 {
            does(a, b, &mut self.land);
            does(b, a, &mut self.land);
        } else {
            does(b, a, &mut self.land);
            does(a, b, &mut self.land);
        }
    }

    pub fn left(&self) -> f64 {
        (self.land.r.FIGHT - (self.tick - self.stopped) as f64 / R::TICK_HZ as f64).max(0.0)
    }

    pub fn step(&mut self, d: &Data) {
        if self.decided {
            return;
        }
        self.tick += 1;
        self.each(|s, other, land| s.open_tick(d, land, other));
        self.watch(d);
        self.each(|s, other, land| {
            s.shake_off(other);
            let c = &mut Ctx { d, land, other };
            s.throw_back(c);
            s.fill_buckets(c.land);
            s.wear_off();
            s.act_by_themselves(c);
            s.passives(c);
            s.knacks(c);
            s.move_units(c);
            s.pass_on(c);
        });
        self.watch(d);
        self.each(|s, _, land| {
            s.collide(d, land);
            s.keep_in_rooms(d, land);
            s.solid(d, land);
        });
        self.watch(d);
        self.each(|s, other, land| {
            let c = &mut Ctx { d, land, other };
            s.fill_buckets(c.land);
            s.update_turrets(c);
            s.update_shots(c);
            s.update_zones(c);
            s.pass_on(c);
        });
        self.each(|s, _, land| s.reap(d, land));
        self.each(|s, other, _| s.forget(other));
        self.judge(d);
    }

    fn judge(&mut self, d: &Data) {
        let [a, b] = &mut self.sides;
        a.call_beast(d, &self.land);
        b.call_beast(d, &self.land);
        if a.routed(d) != b.routed(d) && (self.cleared as f64) < self.land.r.CLEARING * R::TICK_HZ as f64 {
            self.cleared += 1;
            self.stopped += 1;
        }
        for i in 0..2 {
            let s = &self.sides[i];
            if s.called == self.tick {
                let time = s.who.pack.mega.as_ref().unwrap().time;
                self.stopped += (((time - self.left()) * R::TICK_HZ as f64).round() as i64).max(0);
            }
        }
        let out = self.left() <= 0.0;
        let [a, b] = &mut self.sides;
        let (x, y) = (a.stands(), b.stands());
        self.result = if !x || !y {
            x as i32 - y as i32
        } else if out {
            ahead(a, b)
        } else if self.tick % R::TICK_HZ == 0 && !a.can_harm(d, b) && !b.can_harm(d, a) {
            if !a.asleep.is_empty() || !b.asleep.is_empty() {
                a.rouse_all(d, &self.land, b);
                b.rouse_all(d, &self.land, a);
                return;
            }
            ahead(a, b)
        } else {
            return;
        };
        self.decided = true;
    }

    /// print_of of sim/duel.gd: all that decides how the fight goes on, as one number.
    pub fn print_of(&self) -> i64 {
        let mut h = Hash::new();
        h.int(self.tick);
        for s in &self.sides {
            h.int(0); // copper
            h.int(1); // tier
            h.int(s.rng.state as i64);
            for &i in s.units.iter().chain(&s.turrets) {
                let u = &s.all[i];
                h.int(u.id);
                h.vector(u.pos);
                h.float(u.hp);
            }
        }
        h.done()
    }

    pub fn astray(&self) -> Option<&str> {
        self.sides.iter().find_map(|s| s.astray.as_deref())
    }
}
