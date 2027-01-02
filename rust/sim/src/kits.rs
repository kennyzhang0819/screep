//! Traits and abilities, shots, zones and guns: what sim/squad.gd does with them, and sim/kit_humans.gd, kit_beasts.gd and
//! kit_plants.gd for those of one pack. The kits are asked in that order.
use crate::body::*;
use crate::data::{edge, Ability, Data, Gun, Kind, Role, Spell};
use crate::rules::{self as R, DT};
use crate::side::*;
use crate::v2::*;
use crate::walk::danger;

impl Side {
    // --- once a tick for everybody ---

    pub fn passives(&mut self, c: &mut Ctx) {
        let d = c.d;
        for &i in &self.units {
            let u = &mut self.all[i];
            (u.aura_dmg, u.aura_rate, u.aura_armor, u.aura_cut, u.aura_charge, u.aura_speed, u.aura_heal) = (0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0);
        }
        self.root = self.units.iter().copied().find(|&i| self.stats(d, i).feed.is_some());
        let mut hatched = vec![];
        let mut places: Vec<V2> = vec![]; // where the units are, once someone with an aura asks
        for n in 0..self.units.len() {
            let i = self.units[n];
            let k = self.stats(d, i);
            let fed = maxf(if self.root.is_some() { self.fed(d, i) } else { 0.0 }, if self.grove.1 >= self.tick - 1 { self.grove.0 } else { 0.0 });
            let u = &mut self.all[i];
            if u.max_bark > 0.0 {
                u.bark_t += DT;
                if u.bark < u.max_bark {
                    let rate = if u.bark_t >= self.r.BARK_DELAY { self.r.BARK_RATE } else { fed };
                    u.bark = minf(u.max_bark, u.bark + u.max_bark * rate * DT);
                }
            }
            if let Some(t) = &mut u.seen {
                *t -= DT;
            }
            for t in [&mut u.stim, &mut u.dash, &mut u.dash_cd, &mut u.out, &mut u.ward_t, &mut u.ward_cd, &mut u.veil] {
                *t -= DT;
            }
            self.tick_humans(c, i, k);
            self.tick_beasts(c, i, k);
            self.tick_plants(c, i, k);
            if let Some(more) = k.battery {
                for &t in &self.turrets {
                    let t = &mut self.all[t];
                    if t.owner != NONE {
                        t.haste = if t.hasty == self.tick { maxf(more, t.haste) } else { more };
                        t.hasty = self.tick;
                    }
                }
            }
            if self.all[i].reel.is_some() {
                self.haul(c, i, k);
            }
            if let Some(range) = k.dive {
                self.dive(c, i, range);
            }
            self.tick_plants_more(c, i, k);
            if let Some(time) = k.egg.filter(|_| self.all[i].hp > 0.0) {
                self.brood(i, time);
            }
            self.tick_late(c, i, k);
            self.tick_wild(c, i, k);
            self.tick_fort(i, k, d);
            self.tick_bonds(i, k);
            self.tick_venom(c, i, k);
            self.tick_blood(d, i, k);
            let u = &mut self.all[i];
            if let Some(t) = &mut u.expires {
                *t -= DT;
                if *t <= 0.0 {
                    self.finish(d, i);
                    continue;
                }
            }
            let off = self.shut_off(c, i);
            let u = &mut self.all[i];
            if u.lay_cd > 0.0 {
                u.lay_cd -= DT;
            } else if !self.bugs.is_empty() && !off {
                if let Some(y) = &k.spawn {
                    u.lay_cd = y.every;
                    hatched.push(i);
                } else if k.mine.is_some() {
                    self.lay_mine(c, i, k);
                }
            }
            let u = &self.all[i];
            let (id, pos) = (u.id, u.pos);
            if let Some((radius, more)) = k.sight {
                if (self.tick + id) % 3 == 0 {
                    for j in self.near(c, pos, radius) {
                        self.expose(j, more, 0.2);
                    }
                }
            }
            if places.is_empty() && (k.aura.is_some() || k.den.is_some()) {
                places = self.units.iter().map(|&v| self.all[v].pos).collect();
            }
            if let Some(a) = &k.aura {
                let grows = self.who.pack.lifts.contains(&self.all[i].kind);
                let feeds = self.who.pack.feasts.contains(&self.all[i].kind);
                let span = (a.radius + 0.5).powf(2.0);
                for m in 0..places.len() {
                    let v = &mut self.all[self.units[m]];
                    if places[m].distance_squared_to(pos) > span || v.pos.distance_to(pos) > a.radius {
                        continue;
                    }
                    if a.whom.as_ref().is_some_and(|w| v.id == id || !if grows { d.grow.kin.contains(&v.kind) } else if feeds { d.grow.fed.contains(&v.kind) } else { d.kinds[v.kind].is_one(w) }) {
                        continue;
                    }
                    v.aura_dmg = maxf(v.aura_dmg, a.dmg);
                    v.aura_rate = maxf(v.aura_rate, a.rate);
                    v.aura_armor = maxf(v.aura_armor, a.armor);
                    v.aura_cut = maxf(v.aura_cut, a.cut);
                    if v.id != id {
                        v.aura_charge = maxf(v.aura_charge, a.charge);
                    }
                }
            }
            if let Some(den) = &k.den {
                let here = !self.all[i].air || c.land.open(pos.floor());
                let span = (den.radius + 0.5).powf(2.0);
                for m in 0..places.len() {
                    let v = &mut self.all[self.units[m]];
                    if places[m].distance_squared_to(pos) > span || !here || v.air || d.kinds[v.kind].pack != k.pack || v.pos.distance_to(pos) > den.radius {
                        continue;
                    }
                    v.aura_speed = maxf(v.aura_speed, den.speed);
                    v.aura_heal = maxf(v.aura_heal, den.heal);
                }
            }
            let u = &mut self.all[i];
            if let Some(regen) = k.regen {
                let cap = u.max_hp * k.regen_cap;
                if u.hp < cap {
                    u.hp = minf(cap, u.hp + regen * DT);
                }
            }
            if let Some((radius, time, every)) = k.taunt {
                let u = &mut self.all[i];
                u.taunt_cd -= DT;
                if u.taunt_cd <= 0.0 {
                    let hit = self.near(c, pos, radius);
                    self.all[i].taunt_cd = if hit.is_empty() { 0.25 } else { every };
                    for j in hit {
                        (self.shades[j].taunt, self.shades[j].taunt_t) = (id, time);
                    }
                }
            }
            for (which, a) in k.abilities.iter().enumerate() {
                if a.auto && (self.tick + id) % 5 == 0 && self.can_use(d, i, which) && !self.held(c, i) {
                    let go = if a.spell == Spell::Mend {
                        self.units.iter().any(|&v| self.all[v].hp < self.all[v].max_hp * self.r.AUTO_HURT && self.can_mend(d, i, v, a.radius))
                    } else {
                        self.near(c, pos, a.radius).len() >= self.r.AUTO_CROWD as usize && self.all[i].hp > a.cost * 3.0
                    };
                    if go {
                        self.use_ability(c, i, pos, which, None);
                    }
                }
            }
        }
        for &i in &self.units {
            let u = &mut self.all[i];
            if u.aura_heal > 0.0 && u.hp < u.max_hp {
                u.hp = minf(u.max_hp, u.hp + u.max_hp * u.aura_heal * DT);
            }
        }
        // Hatching waits for the end, so the list is not changed while it is walked.
        for i in hatched {
            let y = self.stats(d, i).spawn.as_ref().unwrap();
            for _ in 0..y.n {
                let (at, rank) = (self.all[i].pos, self.all[i].rank);
                let j = self.add_like(d, c.land, (self.all[i].bulk, self.all[i].grown), y.kind, at, rank);
                let to = self.theirs(c);
                self.all[j].expires = Some(y.life);
                self.all[j].command(Order::March, to, NONE);
            }
            let u = &self.all[i];
            tell!(self, "hatch", "id" => Val::Id(u.id), "kind" => Val::Kind(u.kind), "pos" => Val::At(u.pos));
        }
    }

    fn tick_humans(&mut self, c: &mut Ctx, i: usize, k: &Kind) {
        let u = &mut self.all[i];
        if u.cloaked {
            u.energy -= (k.spell(Spell::Cloak).map_or(0.0, |a| a.drain) + self.r.ENERGY_REGEN) * DT;
            if u.energy <= 0.0 {
                u.energy = 0.0;
                self.uncloak(i);
            } else {
                u.veil = maxf(u.veil, 0.1);
            }
        }
        let u = &mut self.all[i];
        if k.pack != "humans" {
            return;
        }
        if let Some((hp, after)) = k.rest_regen {
            if u.hp < u.rest_hp.unwrap_or(u.hp) {
                u.rest = 0.0;
            }
            u.rest += DT;
            if u.rest >= after && u.hp < u.max_hp {
                u.hp = minf(u.max_hp, u.hp + hp * DT);
            }
            u.rest_hp = Some(u.hp);
        }
        if let Some(p) = &k.toss {
            u.toss_cd -= DT;
            if u.toss_cd <= 0.0 && !self.bugs.is_empty() && u.order != Order::Move && (self.tick + u.id) % 3 == 0 {
                // Lobs a charge at the nearest.
                let (id, kind, pos) = (u.id, u.kind, u.pos);
                let (mut foe, mut bd) = (None, INF);
                for j in self.within(c, Some(k), pos, p.range + k.r) {
                    let far = self.shades[j].pos.distance_to(pos);
                    if far < bd && !self.shades[j].lifted() {
                        bd = far;
                        foe = Some(j);
                    }
                }
                let Some(j) = foe else { return };
                self.all[i].toss_cd = p.every;
                if let Some(n) = p.pays {
                    self.bleed(c, i, n * self.all[i].power);
                }
                let to = self.shades[j].pos;
                let dmg = p.dmg * self.dmg_of(i, k) / k.dmg;
                self.shots.push(Shot { flies: Flies::Toss(p.push), lob: true, splash: p.radius, ..loose(kind, pos, to, NONE, NONE, dmg, maxf(0.3, bd / self.r.TOSS_SPEED)) });
                tell!(self, "toss", "id" => Val::Id(id), "kind" => Val::Kind(kind), "pos" => Val::At(pos), "to" => Val::At(to));
            }
        }
    }

    fn uncloak(&mut self, i: usize) {
        let u = &mut self.all[i];
        u.cloaked = false;
        let (id, kind, pos) = (u.id, u.kind, u.pos);
        tell!(self, "uncloak", "id" => Val::Id(id), "kind" => Val::Kind(kind), "pos" => Val::At(pos));
    }

    fn tick_beasts(&mut self, c: &mut Ctx, i: usize, k: &Kind) {
        if self.all[i].hp <= 0.0 {
            return;
        }
        if k.burst && k.charge.is_some() {
            self.roll(c, i, k);
        }
        if k.mingle && (self.tick + self.all[i].id) % self.r.WANDER as i64 == 0 {
            self.wander(c, i);
        }
        if let Some((dmg, rate, range)) = k.sting {
            // A healer with nobody hurt in reach stings the nearest.
            let u = &self.all[i];
            if u.cd <= 0.0 && u.order != Order::Move {
                let (pos, (mut foe, mut bd)) = (u.pos, (None, INF));
                self.each_near(c.d, c.land, pos, range + k.r, |j, b| {
                    let far = b.pos.distance_to(pos);
                    if far < bd {
                        bd = far;
                        foe = Some(j);
                    }
                });
                let hurt = self.units.iter().any(|&v| self.all[v].hp < self.all[v].max_hp * 0.999 && self.all[v].pos.distance_to(pos) <= k.range);
                if let (Some(j), false) = (foe, hurt) {
                    let to = self.shades[j].pos;
                    let target = self.foe_id(j);
                    let u = &mut self.all[i];
                    u.cd = 1.0 / (rate * (1.0 + 0.0 + u.aura_rate));
                    u.aim = (to - pos).angle();
                    let hit = dmg * u.power * (1.0 + 0.0 + u.aura_dmg) * self.r.ALLY_POWER;
                    let (id, kind, aim) = (u.id, u.kind, u.aim);
                    self.shots.push(loose(kind, pos, to, target, id, hit, maxf(0.2, pos.distance_to(to) / self.r.SHOT_SPEED)));
                    tell!(self, "shoot", "id" => Val::Id(id), "kind" => Val::Kind(kind), "pos" => Val::At(pos), "dir" => Val::Num(aim));
                }
            }
        }
        if let Some(e) = &k.consume {
            // Low on energy in a fight, it drinks from the healthiest ally in reach, which always lives.
            let u = &mut self.all[i];
            u.sip -= DT;
            if u.sip > 0.0 || u.energy >= e.below {
                return;
            }
            let pos = u.pos;
            let mut best: Option<usize> = None;
            for &v in &self.units {
                let x = &self.all[v];
                if v == i || x.expires.is_some() || x.hp < x.max_hp * self.r.HEALTHY || x.hp < e.hp * self.r.SPARE || x.pos.distance_to(pos) > e.reach {
                    continue;
                }
                if best.is_none_or(|b| x.hp > self.all[b].hp) {
                    best = Some(v);
                }
            }
            let Some(v) = best else { return };
            self.all[v].hp -= e.hp;
            let to = self.all[v].pos;
            let u = &mut self.all[i];
            u.sip = e.every;
            u.energy = minf(self.r.ENERGY_MAX, u.energy + e.energy);
            let (id, kind) = (u.id, u.kind);
            tell!(self, "consume", "id" => Val::Id(id), "kind" => Val::Kind(kind), "pos" => Val::At(pos), "to" => Val::At(to));
        }
    }

    /// A Dart Wasp: off at the nearest flyer or armored one that needs one more.
    fn dive(&mut self, c: &Ctx, i: usize, range: f64) {
        let tick = self.tick;
        let u = &mut self.all[i];
        if u.hp <= 0.0 {
            return;
        }
        u.dash_cd = 1.0;
        if u.order == Order::Attack {
            u.dash = 0.1;
            return;
        }
        if u.order == Order::Move || (tick + u.id) % self.r.WASP_LOOK as i64 != 0 {
            return;
        }
        let Some(j) = self.worthy(c, i, range) else { return };
        let (to, target) = (self.shades[j].pos, self.foe_id(j));
        let u = &mut self.all[i];
        u.queue.insert(0, u.order_at);
        u.command(Order::Attack, to, target);
        u.dash = 0.1;
        let (id, kind, pos) = (u.id, u.kind, u.pos);
        tell!(self, "dive", "id" => Val::Id(id), "kind" => Val::Kind(kind), "pos" => Val::At(pos), "to" => Val::At(to));
    }

    /// An egg lies still until it is time.
    fn brood(&mut self, i: usize, time: f64) {
        self.sit(i);
        let warmth = self.warmth();
        let u = &mut self.all[i];
        if u.warm < time {
            u.warm += DT * (1.0 + warmth);
            if u.warm >= time {
                let mut z = Zone::new(Does::Shell, "eggshell", u.pos, 0.5, 1.4);
                z.owner = u.id;
                self.add_zone(z);
            }
        }
    }

    /// hatch_out: as many beasts as a house of them sends come out of an egg, any that this commander can have by now.
    fn hatch_out(&mut self, c: &Ctx, i: usize) {
        let d = c.d;
        self.units.retain(|&v| v != i);
        self.all[i].there = false;
        let pack = self.who.pack.clone();
        let egg = &d.kinds[self.all[i].kind];
        let (name, kind, n) = match self.all[i].holds {
            Some(h) => {
                let (name, n) = &egg.egg_of[h];
                (name, d.kind(name).unwrap(), *n)
            }
            None => {
                let fits = |h: &&(usize, i64)| {
                    let house = &d.pool[h.0];
                    h.1 <= self.tier && !house.scout && d.kinds[house.kind].egg.is_none() && d.kinds[house.kind].crew.is_none() && d.kinds[house.kind].wakes.is_none()
                };
                let pool: Vec<usize> = pack.houses.iter().filter(fits).map(|h| h.0).collect();
                if pool.is_empty() {
                    return;
                }
                let house = &d.pool[pool[self.rng.randi_range(0, pool.len() as i64 - 1) as usize]];
                (&house.name, house.kind, egg.egg_of.iter().find(|o| o.0 == house.name).map_or(d.house(&house.name).unwrap().units, |o| o.1))
            }
        };
        let u = self.all[i].clone();
        let of = d.house(name);
        let tough = u.max_hp / even((d.kinds[u.kind].hp * (u.power * (1.0 + 0.0)) + u.tough) * (1.0 + crate::data::lush(u.grown.hp)), self.r.EVEN);
        let bulk = u.bulk * of.map_or(1.0, |of| pack.might.get(name).copied().unwrap_or(of.might) / of.might);
        if u.expires.is_none() {
            self.whole -= u.max_hp;
        }
        for _ in 0..n {
            let j = self.add_like(d, c.land, (bulk, u.grown), kind, u.pos, u.rank);
            let step = self.r.EVEN;
            let y = &mut self.all[j];
            y.max_hp = even(y.max_hp * tough, step);
            y.hp = y.max_hp;
            y.gone = true;
            if u.expires.is_none() {
                self.whole += y.max_hp;
            }
            (y.plot, y.behind, y.expires, y.sown) = (u.plot, u.behind, u.expires, u.sown);
            if u.more.is_some() || u.quick.is_some() || u.tough != 0.0 {
                (y.more, y.quick, y.tough) = (u.more, u.quick, u.tough);
            }
        }
        if u.expires.is_none() {
            self.began += n - 1;
        }
        tell!(self, "hatch", "id" => Val::Id(u.id), "kind" => Val::Kind(u.kind), "pos" => Val::At(u.pos), "born" => Val::Kind(kind));
    }

    /// The nearest one in reach that suits it and that those already on their way will not finish.
    fn worthy(&self, c: &Ctx, i: usize, span: f64) -> Option<usize> {
        let d = c.d;
        let suits = |j: usize| !d.kinds[self.shades[j].kind].light || d.kinds[self.shades[j].kind].air;
        let mut able = self.near(c, self.all[i].pos, span);
        if self.bugs.iter().any(|&j| suits(j)) {
            able.retain(|&j| suits(j));
        }
        if able.is_empty() {
            return None;
        }
        let mut doom: Vec<(i64, f64)> = vec![];
        for &v in &self.units {
            let u = &self.all[v];
            let k = &d.kinds[u.kind];
            if u.order == Order::Attack && k.dive.is_some() {
                // What one of them takes off.
                let hit = self.find(u.order_target).map_or(0.0, |j| self.dmg_of(v, self.stats(d, v)) * k.edge(d.kinds[self.shades[j].kind].light) - 0.0);
                match doom.iter_mut().find(|e| e.0 == u.order_target) {
                    Some(e) => e.1 += hit,
                    None => doom.push((u.order_target, 0.0 + hit)),
                }
            }
        }
        let (pos, mut best, mut bd) = (self.all[i].pos, None, INF);
        for j in able {
            let b = &self.shades[j];
            let far = b.pos.distance_squared_to(pos);
            if far < bd && b.hp > doom.iter().find(|e| e.0 == self.foe_id(j)).map_or(0.0, |e| e.1) {
                bd = far;
                best = Some(j);
            }
        }
        best
    }

    /// Rolls at the nearest it can touch.
    fn roll(&mut self, c: &mut Ctx, i: usize, k: &Kind) {
        let tick = self.tick;
        let u = &mut self.all[i];
        u.dash_cd = 1.0;
        u.roll_wait -= DT;
        if u.roll_wait > 0.0 || u.order == Order::Move {
            return;
        }
        let mut going = u.order == Order::Attack;
        if (tick + u.id) % self.r.LOOK as i64 == 0 {
            let Some(j) = self.in_way(c, i, k, k.charge.as_ref().unwrap().range) else {
                if going {
                    let u = &mut self.all[i];
                    u.stand(u.pos);
                }
                return;
            };
            let (to, target) = (self.shades[j].pos, self.foe_id(j));
            let u = &mut self.all[i];
            if !going {
                u.jam = 0.0;
                let (id, kind, pos) = (u.id, u.kind, u.pos);
                tell!(self, "charge", "id" => Val::Id(id), "kind" => Val::Kind(kind), "pos" => Val::At(pos), "to" => Val::At(to));
                going = true;
            }
            self.all[i].command(Order::Attack, to, target);
        }
        if !going {
            return;
        }
        let u = &mut self.all[i];
        u.dash = 0.1;
        let at = u.rolled.unwrap_or(u.pos);
        u.jam = if at.distance_to(u.pos) < k.speed * DT * 0.3 { u.jam + DT } else { 0.0 };
        u.rolled = Some(u.pos);
        if u.jam > self.r.ROLL_JAM {
            u.jam = 0.0;
            let pos = u.pos;
            if !self.near(c, pos, k.death.as_ref().map_or(0.0, |e| e.radius) * 0.8).is_empty() {
                self.finish(c.d, i);
                return;
            }
            let u = &mut self.all[i];
            u.stand(pos);
            u.dash = 0.0;
            u.roll_wait = self.r.WAIT;
        }
    }

    /// The one nearest to touching `u`, of those it can touch from inside its area.
    fn in_way(&self, c: &Ctx, i: usize, k: &Kind, span: f64) -> Option<usize> {
        let pos = self.all[i].pos;
        let (mut best, mut bd) = (None, INF);
        self.each_near(c.d, c.land, pos, span + k.r, |j, b| {
            let e = &c.d.kinds[b.kind];
            let gap = b.pos.distance_to(pos) - e.r;
            if gap >= bd || b.lifted() || !k.can_hit(e.air) {
                return;
            }
            if !c.land.open(b.pos.floor()) && c.land.room_point(b.pos).distance_to(b.pos) > (k.r + e.r + k.range) * 0.9 {
                return;
            }
            bd = gap;
            best = Some(j);
        });
        best
    }

    /// A changeling keeps to the middle of the enemies, or waits where they come in.
    fn wander(&mut self, c: &Ctx, i: usize) {
        let here: Vec<V2> = self.bugs.iter().map(|&j| &self.shades[j]).filter(|b| b.hp > 0.0 && c.land.open(b.pos.floor())).map(|b| b.pos).collect();
        let mut mid = ZERO;
        for &p in &here {
            mid += p.div(here.len() as f64);
        }
        let mut goal = self.theirs(c) + (-self.ahead).mul(0.5);
        let mut bd = INF;
        for &p in &here {
            let far = p.distance_squared_to(mid);
            if far < bd {
                bd = far;
                goal = p;
            }
        }
        let u = &mut self.all[i];
        u.command(Order::Move, goal, NONE);
        u.best = INF;
        u.since = 0.0;
        u.stuck = 0.0;
    }

    fn tick_plants(&mut self, c: &mut Ctx, i: usize, k: &Kind) {
        let u = &mut self.all[i];
        if u.holding != NONE {
            // The lift is topped up a moment at a time, so the one it holds drops by itself if the kite dies.
            u.hold_t -= DT;
            u.energy = maxf(0.0, u.energy - u.drain * DT);
            let u = &self.all[i];
            let b = self.find(u.holding);
            let over = b.is_none_or(|j| self.shades[j].hp <= 0.0) || u.hold_t <= 0.0 || u.energy <= 0.0 || !matches!(u.order, Order::Stop | Order::Hold);
            let u = &mut self.all[i];
            if over {
                u.holding = NONE;
            }
            if let Some(j) = b {
                self.shades[j].lift = Some(if over { 0.0 } else { 0.1 });
                if !over {
                    u.aim = (self.shades[j].pos - u.pos).angle();
                }
            }
        }
        let u = &mut self.all[i];
        if let Some(t) = &mut u.aligned {
            if *t > 0.0 {
                *t = maxf(0.0, *t - DT);
            }
        }
        if k.stride && !u.walking && !c.land.open(u.pos.floor()) {
            // Long legs stopped over rock walk on to the nearest floor.
            if !(matches!(u.order, Order::Move | Order::March) && u.order_target < 0 && c.land.open(u.order_at.floor())) {
                let to = c.land.room_point(u.pos);
                u.command(Order::Move, to, NONE);
                u.best = INF;
                u.since = 0.0;
            }
        }
        if let Some(radius) = k.canopy {
            let (id, pos) = (self.all[i].id, self.all[i].pos);
            for &v in &self.units {
                let v = &mut self.all[v];
                if v.id != id && v.pos.distance_to(pos) <= radius && c.d.kinds[v.kind].canopy.is_none() {
                    v.veil = maxf(v.veil, 0.2);
                }
            }
        }
        if k.drones.is_some() {
            self.fly_drones(c, i, k);
        }
    }

    /// Whom a carrier's drones go for: whom they are at already, unless he is gone, or out of reach while another is in it, or
    /// somebody more dangerous has come in reach.
    fn drone_prey(&self, c: &Ctx, i: usize, k: &Kind) -> Option<usize> {
        if self.shut_off(c, i) {
            return None;
        }
        let p = k.drones.as_ref().unwrap();
        let u = &self.all[i];
        let own = c.d.kinds[u.kind].r;
        let mut now = self.find(u.target);
        let mut gap = INF;
        if let Some(j) = now.filter(|&j| self.shades[j].hp > 0.0) {
            gap = self.shades[j].pos.distance_to(u.pos) - own - c.d.kinds[self.shades[j].kind].r;
        }
        if gap > p.leash {
            now = None;
        }
        if (self.tick + u.id) % if now.is_none() { 3 } else { 8 } != 0 {
            return now;
        }
        let mut best = now.filter(|_| gap <= p.reach);
        let mut rank = best.map_or(-1, |j| danger(c, &self.shades[j], j, u.air));
        let mut least = INF;
        self.each_near(c.d, c.land, u.pos, p.reach + own, |j, b| {
            let x = danger(c, b, j, u.air);
            let far = b.pos.distance_squared_to(u.pos);
            if x > rank || x == rank && least < INF && (far < least || far == least && best.is_some_and(|b| j < b)) {
                rank = x;
                least = far;
                best = Some(j);
            }
        });
        best.or(now)
    }

    /// The drones of a carrier: it launches them all at one enemy, and they stay with him until he is dead or too far.
    fn fly_drones(&mut self, c: &mut Ctx, i: usize, k: &Kind) {
        let p = k.drones.as_ref().unwrap();
        let u = &mut self.all[i];
        let new = |life: f64| Drone { pos: u.pos, target: NONE, cd: 0.0, aim: 0.0, life };
        if u.drones.is_none() {
            u.drones = Some((0..p.n).map(|j| new(p.life * (0.5 + 0.5 * (j + 1) as f64 / p.n as f64))).collect());
            u.drone_t = p.rebuild;
        }
        if u.drones.as_ref().unwrap().len() < p.n {
            u.drone_t -= DT;
            if u.drone_t <= 0.0 {
                u.drone_t = p.rebuild;
                let one = Drone { pos: u.pos, target: NONE, cd: 0.0, aim: 0.0, life: p.life };
                u.drones.as_mut().unwrap().push(one);
            }
        }
        let mut drones = self.all[i].drones.take().unwrap();
        let u = &self.all[i];
        let (id, kind, pos) = (u.id, u.kind, u.pos);
        let prey = self.drone_prey(c, i, k);
        let target = prey.map_or(NONE, |j| self.foe_id(j));
        drones.iter_mut().for_each(|e| e.target = target);
        let u = &mut self.all[i];
        u.target = target;
        if let Some(j) = prey {
            u.aim = (self.shades[j].pos - pos).angle();
        }
        let u = &self.all[i];
        let power = u.power * (1.0 + 0.0 + u.aura_dmg) * self.r.ALLY_POWER;
        let rate = p.rate * (1.0 + 0.0 + u.aura_rate);
        for (n, e) in drones.iter_mut().enumerate() {
            e.cd -= DT;
            let out = V2::from_angle(n as f64 * std::f64::consts::TAU / p.n as f64 + self.tick as f64 * 0.01);
            let b = self.find(e.target);
            let goal = match b {
                None => pos + out.mul(c.d.kinds[kind].r + 0.4),
                Some(j) => self.shades[j].pos + out.mul(self.r.PERCH),
            };
            if e.pos.distance_to(goal) > 0.05 {
                e.aim = (goal - e.pos).angle();
            }
            e.pos = e.pos.move_toward(goal, p.speed * DT);
            let Some(j) = b else { continue };
            let to = self.shades[j].pos;
            e.life -= DT;
            e.aim = (to - e.pos).angle();
            let gap = e.pos.distance_to(to);
            if e.cd <= 0.0 && gap <= self.r.PERCH + 1.0 {
                e.cd = 1.0 / rate;
                self.shots.push(loose(kind, e.pos, to, e.target, NONE, p.dmg * power, maxf(0.1, gap / self.r.DRONE_SPEED)));
                tell!(self, "shoot", "id" => Val::Id(id), "kind" => Val::Kind(kind), "pos" => Val::At(e.pos), "dir" => Val::Num(e.aim), "drone" => Val::Flag(true));
            }
        }
        drones.retain(|e| e.life > 0.0);
        self.all[i].drones = Some(drones);
    }

    /// Knacks.tick: the Marshal's dig in, the Stoker's shells get up.
    pub fn knacks(&mut self, c: &Ctx) {
        if self.who.dig_in.is_some() {
            for &i in &self.units {
                let u = &mut self.all[i];
                u.firm = if u.walking { 0.0 } else { u.firm + DT };
            }
        }
        self.feeders.clear();
        if self.root.is_some() {
            for n in 0..self.units.len() {
                if self.stats(c.d, self.units[n]).feed.is_some() {
                    self.feeders.push(self.all[self.units[n]].pos);
                }
            }
        }
        let mut up = vec![];
        if self.husks.iter().any(|h| h.twin.is_some()) {
            let mut all = std::mem::take(&mut self.husks);
            all.retain(|h| !self.cold(h));
            self.husks = all;
        }
        self.husks.retain_mut(|h| {
            h.t -= DT;
            if h.t <= 0.0 {
                up.push(h.clone());
            }
            h.t > 0.0
        });
        for h in up {
            let i = self.add_like(c.d, c.land, (h.bulk, h.grown), h.kind, h.pos, h.rank);
            let part = self.who.husks.as_ref().map_or(1.0, |e| e.hp);
            let u = &mut self.all[i];
            u.face = h.face;
            let (id, pos) = (u.id, u.pos);
            if h.wave {
                u.hp = even(u.max_hp * self.who.brood.unwrap().1, self.r.EVEN);
                u.gone = true;
                self.began += 1;
                self.whole += u.hp;
                tell!(self, "hatch", "id" => Val::Id(id), "kind" => Val::Kind(h.kind), "pos" => Val::At(pos));
                continue;
            }
            u.relit = true;
            u.hp = h.hp.map_or(u.max_hp * part, |p| even(u.max_hp * p, self.r.EVEN));
            tell!(self, "relit", "id" => Val::Id(id), "kind" => Val::Kind(h.kind), "pos" => Val::At(pos));
        }
    }

    // --- blows ---

    /// What the kits do with a blow before anybody else; true when that was all.
    pub fn kit_attack(&mut self, c: &mut Ctx, i: usize, k: &Kind, f: usize, dmg: f64) -> bool {
        let d = c.d;
        if k.spell(Spell::Yamato).is_some() && self.charging(i) {
            return true;
        }
        let u = &self.all[i];
        let (id, kind, pos, aim) = (u.id, u.kind, u.pos, u.aim);
        if k.salvo > 0 {
            let side = V2::from_angle(aim).orthogonal().mul(0.18);
            for n in 0..k.salvo {
                self.fire(d, i, f, dmg);
                let s = self.shots.last_mut().unwrap();
                s.from += side.mul(n as f64 - (k.salvo - 1) as f64 / 2.0);
                s.pos = s.from;
                s.flight += n as f64 * self.r.VOLLEY_GAP;
            }
            tell!(self, "shoot", "id" => Val::Id(id), "kind" => Val::Kind(kind), "pos" => Val::At(pos), "dir" => Val::Num(aim));
            return true;
        }
        if k.corrupt.is_some() && d.kinds[self.shades[f].kind].light {
            // A corrupter goes for the heavy ones in its reach before the nearest.
            let (mut best, mut bd) = (None, INF);
            self.each_near(d, c.land, pos, self.reach(c, i, k) + k.r, |j, b| {
                let far = b.pos.distance_to(pos);
                if !d.kinds[b.kind].light && far < bd {
                    bd = far;
                    best = Some(j);
                }
            });
            if let Some(j) = best {
                let target = self.foe_id(j);
                let u = &mut self.all[i];
                u.target = target;
                u.aim = (self.shades[j].pos - pos).angle();
                let aim = u.aim;
                self.fire(d, i, j, dmg);
                tell!(self, "shoot", "id" => Val::Id(id), "kind" => Val::Kind(kind), "pos" => Val::At(pos), "dir" => Val::Num(aim));
                return true;
            }
        }
        if k.dmg <= 0.0 {
            return true;
        }
        if let Some((half, width)) = k.sweep {
            // Burns a row across the line of fire.
            let way = V2::from_angle(aim);
            let side = way.orthogonal();
            let at = self.shades[f].pos;
            for j in self.within(c, Some(k), at, half + width) {
                let b = &self.shades[j];
                let e = &d.kinds[b.kind];
                let off = b.pos - at;
                if off.dot(side).abs() <= half + e.r && off.dot(way).abs() <= width / 2.0 + e.r {
                    self.hurt(c, j, dmg * k.edge(e.light), 1.0);
                }
            }
            tell!(self, "sweep", "id" => Val::Id(id), "kind" => Val::Kind(kind), "pos" => Val::At(pos), "a" => Val::At(at - side.mul(half)), "b" => Val::At(at + side.mul(half)));
            return true;
        }
        if k.double {
            self.fire(d, i, f, dmg);
            self.fire(d, i, f, dmg);
            self.shots.last_mut().unwrap().flight += 0.1;
            tell!(self, "shoot", "id" => Val::Id(id), "kind" => Val::Kind(kind), "pos" => Val::At(pos), "dir" => Val::Num(aim));
            return true;
        }
        if k.line.is_some() && k.fire && k.dmg > 0.0 {
            let end = pos + V2::from_angle(aim).mul(self.reach(c, i, k) + k.r);
            self.light(|z| closest_on(z.pos, pos, end).distance_to(z.pos) <= z.radius);
        }
        let (foe, at) = (self.foe_id(f), self.shades[f].pos);
        if let Some(arc) = k.lash {
            // Everything on the ground before it, out to the end of its lash.
            let span = self.reach(c, i, k) + k.r;
            let half = arc * (std::f64::consts::PI / 180.0) / 2.0;
            for j in self.within(c, Some(k), pos, span) {
                let b = &self.shades[j];
                let e = &d.kinds[b.kind];
                let off = b.pos - pos;
                if !b.lifted() && angle_difference(aim, off.angle()).abs() <= half + asin(minf(1.0, e.r / maxf(0.01, off.length()))) {
                    self.hurt(c, j, dmg * k.edge(e.light), 1.0);
                }
            }
            tell!(self, "strike", "id" => Val::Id(id), "target" => Val::Id(foe), "kind" => Val::Kind(kind), "pos" => Val::At(at), "dir" => Val::Num(aim), "reach" => Val::Num(span), "half" => Val::Num(half));
            return true;
        }
        if k.dive.is_some() {
            self.hurt(c, f, dmg * k.edge(d.kinds[self.shades[f].kind].light), 1.0);
            let at = self.shades[f].pos;
            tell!(self, "spent", "id" => Val::Id(id), "kind" => Val::Kind(kind), "pos" => Val::At(at), "from" => Val::At(pos), "dir" => Val::Num(aim));
            self.all[i].raised = true;
            self.finish(d, i);
            return true;
        }
        if let Some((radius, speed)) = k.gourd {
            self.roll_gourd(c, i, k, f, dmg, radius, speed);
            return true;
        }
        false
    }

    /// Whom of theirs a swallow aimed at `at` takes: the nearest that will go down.
    fn morsel(&self, c: &Ctx, i: usize, a: &Ability, at: V2) -> Option<usize> {
        let (mut best, mut bd) = (None, INF);
        for j in self.near(c, at, self.r.PICK) {
            let far = self.shades[j].pos.distance_to(at);
            if far < bd && self.edible(c, i, a, j) {
                bd = far;
                best = Some(j);
            }
        }
        best
    }

    pub fn edible(&self, c: &Ctx, i: usize, a: &Ability, j: usize) -> bool {
        let (b, k) = (&self.shades[j], &c.d.kinds[self.shades[j].kind]);
        c.other.all[j].unit && b.hp > 0.0 && !k.unbowed && (k.light || b.hp <= b.max_hp * a.giant) && b.pos.distance_to(self.all[i].pos) <= a.reach.unwrap_or(0.0) + k.r
    }

    /// The ally a needle aimed at `at` goes for.
    fn patient(&self, c: &Ctx, i: usize, a: &Ability, at: V2) -> Option<usize> {
        let (mut best, mut bd) = (None, self.r.PICK);
        for &v in &self.units {
            let far = self.all[v].pos.distance_to(at) - self.stats(c.d, v).r;
            if far < bd && self.sewable(i, a, v) {
                bd = far;
                best = Some(v);
            }
        }
        best
    }

    pub fn sewable(&self, i: usize, a: &Ability, v: usize) -> bool {
        let x = &self.all[v];
        v != i && x.hp > 0.0 && x.expires.is_none() && x.sewn < a.max && x.pos.distance_to(self.all[i].pos) <= a.reach.unwrap_or(0.0)
    }

    fn charging(&self, i: usize) -> bool {
        self.zones.iter().any(|z| z.does == Does::Yamato && z.owner == self.all[i].id)
    }

    /// The one with the most health left within `r` of `at`, or with `closest` the one nearest it.
    fn toughest(&self, c: &Ctx, at: V2, r: f64, closest: bool) -> Option<usize> {
        let (mut best, mut top) = (None, -INF);
        self.each_near(c.d, c.land, at, r, |j, b| {
            let score = if closest { c.d.kinds[b.kind].r - b.pos.distance_to(at) } else { b.hp };
            if score > top {
                top = score;
                best = Some(j);
            }
        });
        best
    }

    // --- abilities ---

    pub fn can_use(&self, d: &Data, i: usize, which: usize) -> bool {
        let u = &self.all[i];
        let wait = if which == 0 { u.ab } else { u.waits.get(which - 1).copied().unwrap_or(0.0) };
        self.stats(d, i).abilities.get(which).is_some_and(|a| (a.rank == 0 || !self.who.pack.ranks || a.rank <= self.vet(i)) && (a.spell == Spell::Cloak && u.cloaked || wait <= 0.0 && u.shift <= 0.0 && u.energy >= a.energy && !self.busy(i)))
    }

    /// Takes what a cast costs.
    fn pay(&mut self, i: usize, k: &Kind, which: usize) {
        let a = &k.abilities[which];
        let u = &mut self.all[i];
        let cd = a.cd * (1.0 - 0.0);
        if which == 0 {
            u.ab = cd;
        } else {
            u.waits.resize(k.abilities.len() - 1, 0.0);
            u.waits[which - 1] = cd;
        }
        u.energy -= a.energy;
    }

    /// The cell a gun aimed at `at` goes on: that very one, or the nearest free one within TURRET_SNAP.
    pub fn build_spot(&self, c: &Ctx, at: V2) -> Option<Cell> {
        let free = |q: Cell| c.land.open(q) && self.bugs.iter().map(|&j| self.shades[j].pos).chain(self.turrets.iter().map(|&t| self.all[t].pos)).all(|p| p.distance_to(q.middle()) >= 0.7);
        let q = at.floor();
        if free(q) {
            return Some(q);
        }
        let (mut best, mut bd) = (None, self.r.TURRET_SNAP);
        for dy in -2..3 {
            for dx in -2..3 {
                let n = cell(q.x + dx, q.y + dy);
                let far = n.middle().distance_to(at);
                if far < bd && free(n) {
                    bd = far;
                    best = Some(n);
                }
            }
        }
        best
    }

    /// _use: false when it is refused, and then nothing is paid. `aimed` is the one body it is for, theirs, or ours for a mirage.
    pub fn use_ability(&mut self, c: &mut Ctx, i: usize, at: V2, which: usize, aimed: Option<usize>) -> bool {
        let d = c.d;
        let k = self.stats(d, i);
        let a = &k.abilities[which];
        // cast: whoever acted before in this tick may have changed that. A mirage is of one of ours.
        if a.spell != Spell::Mirage && aimed.is_some_and(|j| !self.can_take(c, i, a, j)) {
            return false;
        }
        let (id, kind, pos) = (self.all[i].id, self.all[i].kind, self.all[i].pos);
        let mut at = at;
        if a.aim {
            let span = if a.spell == Spell::Build { INF } else { a.reach.or(a.range).unwrap_or(6.0) };
            if pos.distance_to(at) > span {
                at = pos + (at - pos).normalized().mul(span);
            }
        } else {
            at = pos;
        }
        if a.spell == Spell::Hop {
            if !self.all[i].air && !c.land.open(at.floor()) {
                at = c.land.room_point(at);
            }
            if pos.distance_to(at) < 0.3 {
                return false;
            }
            self.pay(i, k, which);
            tell!(self, "cast", "id" => Val::Id(id), "kind" => Val::Kind(kind), "ability" => Val::Word(a.name.clone()), "pos" => Val::At(at), "from" => Val::At(pos));
            let u = &mut self.all[i];
            u.pos = at;
            u.last = at;
            u.queue.clear();
            u.stand(at);
            u.wind = 0.0;
            return true;
        }
        if a.spell == Spell::Cloak && self.all[i].cloaked {
            self.uncloak(i);
            return true;
        }
        // Whom it takes, where it takes one.
        let mut mark = aimed;
        match a.spell {
            Spell::Build if self.turrets.iter().filter(|&&t| self.all[t].owner == id).count() as i64 >= a.max => return false,
            Spell::Build if self.routed.1 && self.husks.is_empty() => return false,
            Spell::Yamato => {
                mark = self.toughest(c, at, self.r.PICK, true);
                if self.charging(i) || mark.is_none() {
                    return false;
                }
            }
            Spell::Lift => {
                let (mut best, mut bd) = (None, INF);
                self.each_near(d, c.land, at, self.r.PICK, |j, b| {
                    let far = b.pos.distance_to(at) - d.kinds[b.kind].r;
                    if far < bd && !b.lifted() && !d.kinds[b.kind].unbowed {
                        bd = far;
                        best = Some(j);
                    }
                });
                mark = best;
                if self.all[i].holding != NONE || mark.is_none() {
                    return false;
                }
            }
            Spell::Devour => {
                mark = self.morsel(c, i, a, at);
                if mark.is_none() {
                    return false;
                }
            }
            Spell::Sew => {
                mark = self.patient(c, i, a, at);
                if self.all[i].scraps <= 0 || mark.is_none() {
                    return false;
                }
            }
            Spell::Harpoon if !self.can_hook(c, i, at) => return false,
            Spell::FuseBomb => {
                mark = self.unfused(c, at);
                if mark.is_none() {
                    return false;
                }
            }
            Spell::Stasis | Spell::Oil if !c.land.open(at.floor()) => return false,
            s if crate::wrath::wrathful(s) && self.plan(c, i, a).is_none() => return false,
            _ => {}
        }
        if a.spell == Spell::Build {
            let Some(q) = self.build_spot(c, at) else { return false };
            at = q.middle();
        }
        if a.pays.is_some_and(|n| !self.affords(i, n)) {
            return false;
        }
        self.pay(i, k, which);
        if let Some(n) = a.pays {
            self.bleed(c, i, n * self.all[i].power);
        }
        let u = &self.all[i];
        let power = u.power * (1.0 + 0.0);
        let rank = u.rank;
        tell!(self, "cast", "id" => Val::Id(id), "kind" => Val::Kind(kind), "ability" => Val::Word(a.name.clone()), "pos" => Val::At(at), "from" => Val::At(pos));
        if let Some(t) = a.lands.filter(|_| self.record) {
            self.events.last_mut().unwrap().with.push(("lands", Val::Num(t)));
        }
        let mut z = Zone::new(Does::Blast, &a.name, at, a.radius, a.time);
        z.owner = id;
        match a.spell {
            Spell::Barrage | Spell::Nuke | Spell::Meteor => {
                z.dmg = a.dmg * power;
                z.t = a.fuse;
                z.time = a.fuse;
                z.stun = a.stun;
                z.spell = true;
                self.add_zone(z);
            }
            Spell::Harpoon => self.hook(c, i, a, at, power),
            Spell::FuseBomb => self.stick(i, a, mark.unwrap(), power, z),
            Spell::Storm | Spell::Fungus => {
                z.does = if a.spell == Spell::Storm { Does::Storm } else { Does::Fungus };
                z.dps = a.dmg * power / a.time;
                z.slow = a.slow;
                if a.spell == Spell::Storm {
                    z.venom = a.venom * power / a.time;
                }
                self.add_zone(z);
            }
            Spell::Stim => {
                let u = &mut self.all[i];
                u.stim = a.time;
                self.bleed(c, i, a.cost);
            }
            Spell::Mend => {
                let until = self.tick + (maxf(a.cd, a.energy / self.r.ENERGY_REGEN) * R::TICK_HZ as f64) as i64;
                for n in 0..self.units.len() {
                    let v = self.units[n];
                    if self.all[v].hp < self.all[v].max_hp && self.can_mend(d, i, v, a.radius) {
                        let more = a.heal * self.all[i].power;
                        let x = &mut self.all[v];
                        x.hp = minf(x.max_hp, x.hp + more);
                        crate::venom::cure(x, more, self.r.VENOM_CURE);
                        x.mend_by = id;
                        x.mend_until = until;
                    }
                }
            }
            Spell::Nova | Spell::Quake if a.lands.is_some() => {
                (z.pos, z.dmg, z.stun, z.low, z.spell) = (pos, a.dmg * power, a.stun, a.low, true);
                (z.t, z.time) = (a.lands.unwrap(), a.lands.unwrap());
                self.add_zone(z);
            }
            Spell::Nova | Spell::Quake => {
                let mut list = self.near(c, pos, a.radius);
                if a.low {
                    list = self.low(c, list);
                }
                for j in list {
                    self.afflict(d, j, None, a.stun);
                    self.strike(c, j, a.dmg * power);
                }
            }
            Spell::Build => {
                let gun = d.gun(a.gun.unwrap());
                let t = self.add_turret(d, gun, at, self.r.toughness(a.gun.unwrap()) * power, a.life);
                let t = &mut self.all[t];
                t.there = true;
                t.owner = id;
                t.power = power;
                let t = t.id;
                tell!(self, "place", "id" => Val::Id(t), "kind" => Val::Kind(gun), "pos" => Val::At(at));
                self.keep_structures(d);
            }
            Spell::Rampart => {
                // Across the way they come.
                let mut sum = ZERO;
                self.each_near(d, c.land, at, 6.0, |_, b| sum += at - b.pos);
                let mut along = if sum.length() > 0.5 { sum.normalized() } else { -self.ahead };
                if along == ZERO {
                    along = V2 { x: 1.0, y: 0.0 };
                }
                let across = along.orthogonal();
                let n = (a.len / 0.6) as i64;
                let stone = d.kind("stone").unwrap();
                for m in 0..=n {
                    let p = at + across.mul(m as f64 - n as f64 / 2.0).mul(0.6);
                    if c.land.open(p.floor()) {
                        let t = self.add_turret(d, stone, p, a.hp / (n + 1) as f64, a.time);
                        self.all[t].maker = kind;
                    }
                }
            }
            Spell::Cloak => {
                let u = &mut self.all[i];
                u.cloaked = true;
                u.veil = maxf(u.veil, 0.1);
            }
            Spell::Yamato => {
                let j = mark.unwrap();
                self.all[i].queue.clear();
                self.all[i].stand(pos);
                z.does = Does::Yamato;
                z.target = self.foe_id(j);
                z.from = pos;
                z.pos = self.shades[j].pos;
                z.radius = 0.5;
                z.dmg = a.dmg * power;
                z.t = a.charge;
                z.time = a.charge;
                z.energy = a.energy;
                self.add_zone(z);
            }
            Spell::Changeling => {
                let y = a.young.as_ref().unwrap();
                let j = self.add_unit(d, c.land, y.kind, c.land.room_point(pos), rank, 1.0);
                self.all[j].expires = Some(y.life);
                let to = self.all[j].pos;
                tell!(self, "hatch", "id" => Val::Id(id), "kind" => Val::Kind(kind), "pos" => Val::At(to));
                self.wander(c, j);
            }
            Spell::Abduct => {
                let j = mark.unwrap();
                if self.steady(d, j) {
                    return true;
                }
                let dir = (self.shades[j].pos - pos).normalized();
                self.shades[j].pin = Some(0.0);
                self.shades[j].fetched = Some(self.r.FETCHED);
                self.shades[j].stun = maxf(self.shades[j].stun, a.stun);
                let wide = d.kinds[self.shades[j].kind].r;
                self.fling(c, j, pos + dir.mul(k.r + wide));
            }
            Spell::NovaBall => {
                z.does = Does::Ball;
                z.pos = pos;
                z.from = pos;
                z.to = at;
                z.speed = a.speed;
                z.dmg = a.dmg * power;
                z.venom = a.venom * power;
                z.t = pos.distance_to(at) / a.speed + 1.0;
                z.low = a.low;
                z.spell = true;
                self.add_zone(z);
            }
            Spell::Lift => {
                let j = mark.unwrap();
                let held = self.foe_id(j);
                let u = &mut self.all[i];
                u.holding = held;
                u.hold_t = a.time;
                u.drain = a.drain;
                u.queue.clear();
                u.stand(pos);
                self.shades[j].lift = Some(0.1);
                self.shades[j].biting = false;
            }
            Spell::Align => self.all[i].aligned = Some(a.time),
            Spell::Stasis => {
                let own: Vec<usize> = (0..self.zones.len()).filter(|&n| self.zones[n].does == Does::Trap && self.zones[n].owner == id).collect();
                if own.len() as i64 >= a.max {
                    self.zones.remove(own[0]);
                }
                z.does = Does::Trap;
                z.t = 1e6;
                z.arm = a.arm;
                self.add_zone(z);
            }
            Spell::Oil => {
                let own: Vec<usize> = (0..self.zones.len()).filter(|&n| self.zones[n].does == Does::Oil && self.zones[n].owner == id).collect();
                if own.len() as i64 >= a.max {
                    self.zones.remove(own[0]);
                }
                z.does = Does::Oil;
                z.from = pos;
                z.fly = self.r.THROW + maxf(0.1, pos.distance_to(at) / 14.0);
                z.span = z.fly;
                z.slow = a.slow;
                z.dps = a.dps * power;
                z.burn = a.burn;
                self.add_zone(z);
            }
            Spell::Timewarp => {
                z.does = Does::Warp;
                z.slow = a.slow;
                self.add_zone(z);
            }
            Spell::Fear => {
                for j in self.near(c, pos, a.radius) {
                    if self.steady(d, j) {
                        continue;
                    }
                    let b = &mut self.shades[j];
                    b.fear = Some(a.time);
                    b.target = NONE;
                    b.taunt_t = 0.0;
                }
            }
            Spell::Devour => {
                // Gone, body and all: it neither bursts nor gets up again.
                let j = mark.unwrap();
                self.shades[j].hp = 0.0;
                c.other.all[j].hp = -INF;
                c.other.all[j].eaten = true;
                let (at, bug) = (self.shades[j].pos, self.shades[j].kind);
                let u = &mut self.all[i];
                tell!(self, "swallow", "id" => Val::Id(id), "kind" => Val::Kind(kind), "pos" => Val::At(at), "to" => Val::At(pos), "bug" => Val::Kind(bug), "look" => Val::Id(0));
                u.hp = minf(u.max_hp, u.hp + a.heal * u.power);
            }
            Spell::Sew => {
                let v = mark.unwrap();
                let n = self.all[i].scraps.min(a.max - self.all[v].sewn);
                self.all[i].scraps -= n;
                let x = &mut self.all[v];
                let had = x.sewn;
                x.sewn = had + n;
                x.tough += a.hp * n as f64;
                x.more = Some(x.more.unwrap_or(0.0) + a.dmg * n as f64);
                x.max_hp += a.hp * n as f64;
                x.hp += a.hp * n as f64;
                x.size = x.size * (1.0 + a.size * x.sewn as f64) / (1.0 + a.size * had as f64);
                let (to, target) = (x.pos, x.id);
                tell!(self, "sew", "id" => Val::Id(id), "kind" => Val::Kind(kind), "pos" => Val::At(pos), "to" => Val::At(to), "target" => Val::Id(target), "n" => Val::Id(n));
            }
            Spell::Murk => {
                z.does = Does::Murk;
                z.owner = NONE;
                z.armor = a.cut;
                self.add_zone(z);
            }
            Spell::Hush => {
                z.does = Does::Hush;
                self.add_zone(z);
            }
            Spell::Hop | Spell::Shade => {}
            s if crate::wrath::wrathful(s) => self.rage(c, i, a, power, z),
            _ => self.cast_of_casters(c, i, a, at, z, mark),
        }
        true
    }

    // --- guns, shots, zones ---

    pub fn update_turrets(&mut self, c: &mut Ctx) {
        for n in 0..self.turrets.len() {
            let i = self.turrets[n];
            let t = &mut self.all[i];
            t.life -= DT / (1.0 + if self.upkeep.1 >= self.tick - 1 { self.upkeep.0 .1 } else { 0.0 });
            if t.life <= 0.0 {
                t.hp = 0.0;
                continue;
            }
            t.firing = false;
            let Some(gun) = c.d.kinds[t.kind].gun else { continue };
            if gun == Gun::Repair {
                self.simmer(i);
                continue;
            }
            if gun == Gun::Barricade {
                t.cd -= DT;
                if t.cd <= 0.0 {
                    t.cd = 1.0 / self.r.BARRICADE_RATE;
                    let (id, pos) = (t.id, t.pos);
                    for j in self.near(c, pos, self.r.BARRICADE_RANGE) {
                        (self.shades[j].taunt, self.shades[j].taunt_t) = (id, self.r.BARRICADE_HOLD);
                    }
                }
                continue;
            }
            if t.hasty >= 0 && t.hasty < self.tick {
                t.haste = 0.0;
            }
            t.cd -= DT * (1.0 + 0.0 + t.haste);
            let pos = t.pos;
            let (mut foe, mut bd) = (None, INF);
            let mut foes = self.near(c, pos, self.r.range(gun));
            if c.d.kinds[self.all[i].kind].ground_only {
                foes = self.low(c, foes);
            }
            let core = self.spot(c.land, c.d.core.0, c.d.core.1);
            for &j in &foes {
                let b = &self.shades[j];
                let far = b.pos.distance_to(pos);
                if gun == Gun::Mortar && far < self.r.MORTAR_MIN {
                    continue;
                }
                let score = match gun {
                    Gun::Lightning => -b.hp,
                    Gun::Mortar => b.pos.distance_to(core),
                    _ => far,
                };
                if score < bd {
                    bd = score;
                    foe = Some(j);
                }
            }
            let Some(j) = foe else { continue };
            let to = self.shades[j].pos;
            let target = self.foe_id(j);
            let t = &mut self.all[i];
            t.aim = (to - pos).angle();
            let (id, kind, aim, haste) = (t.id, t.kind, t.aim, t.haste);
            let power = (1.0 + 0.0) * self.r.ALLY_POWER * t.power * (1.0 + 0.0);
            if gun == Gun::Flame {
                t.firing = true;
                for j in foes {
                    if angle_difference(aim, (self.shades[j].pos - pos).angle()).abs() < self.r.FLAME_CONE {
                        self.hurt(c, j, self.r.FLAME_DPS * power * (1.0 + haste) * DT, DT);
                    }
                }
            } else if t.cd > 0.0 {
                continue;
            } else if gun == Gun::Mortar {
                t.cd = 1.0 / self.r.MORTAR_RATE;
                self.shots.push(Shot { edge: Some(kind), splash: self.r.MORTAR_SPLASH, lob: true, ..loose(kind, pos, to, NONE, NONE, self.r.MORTAR_DMG * power, self.r.MORTAR_FLIGHT) });
                tell!(self, "shoot", "id" => Val::Id(id), "kind" => Val::Kind(kind), "pos" => Val::At(pos), "dir" => Val::Num(aim));
            } else if gun == Gun::Rocket {
                t.cd = 1.0 / self.r.ROCKET_RATE;
                self.shots.push(Shot { splash: self.r.ROCKET_SPLASH, ..loose(kind, pos, to, target, NONE, self.r.ROCKET_DMG * power, maxf(0.05, pos.distance_to(to) / self.r.SHOT_SPEED)) });
                tell!(self, "shoot", "id" => Val::Id(id), "kind" => Val::Kind(kind), "pos" => Val::At(pos), "dir" => Val::Num(aim));
            } else if gun == Gun::Lightning {
                t.cd = 1.0 / self.r.LIGHTNING_RATE;
                self.hurt(c, j, self.r.LIGHTNING_DMG * power, 1.0);
                tell!(self, "zap", "id" => Val::Id(id), "pos" => Val::At(pos), "to" => Val::At(to));
            } else {
                t.cd = 1.0 / self.r.GUN_RATE;
                self.shots.push(loose(kind, pos, to, target, NONE, self.r.GUN_DMG * power, maxf(0.05, pos.distance_to(to) / self.r.SHOT_SPEED)));
                tell!(self, "shoot", "id" => Val::Id(id), "kind" => Val::Kind(kind), "pos" => Val::At(pos), "dir" => Val::Num(aim));
            }
        }
    }

    pub fn update_shots(&mut self, c: &mut Ctx) {
        let d = c.d;
        let mut hops = vec![];
        let mut shots = std::mem::take(&mut self.shots);
        shots.retain_mut(|s| {
            s.t += DT;
            let target = self.find(s.target);
            if let Some(j) = target {
                s.to = self.shades[j].pos;
            }
            let part = minf(1.0, s.t / s.flight);
            s.pos = s.from.lerp(s.to, part);
            if part < 1.0 {
                return true;
            }
            let k = s.edge.map(|e| &d.kinds[e]);
            let (kind, to) = (s.kind, s.to);
            self.author = s.by;
            if s.sham {
                tell!(self, "hit", "kind" => Val::Kind(kind), "pos" => Val::At(to), "dir" => Val::Num((to - s.from).angle()));
                return false;
            }
            match s.flies {
                Flies::Toss(push) => {
                    let out = (to - s.from).normalized().mul(s.splash);
                    for j in self.within(c, Some(&d.kinds[kind]), to, s.splash) {
                        self.strike(c, j, s.dmg);
                        let b = &self.shades[j];
                        if b.hp > 0.0 && !b.lifted() {
                            let far = push * if d.kinds[b.kind].light { 1.0 } else { 0.5 };
                            let there = b.pos + (b.pos - to + out).normalized().mul(far);
                            self.fling(c, j, there);
                        }
                    }
                    tell!(self, "boom", "pos" => Val::At(to), "radius" => Val::Num(s.splash), "kind" => Val::Kind(kind));
                    s.splash = 0.0;
                }
                Flies::Yamato => {
                    if target.is_none() {
                        if let Some(j) = self.toughest(c, to, self.r.YAMATO_SEEK, false) {
                            self.strike(c, j, s.dmg);
                        }
                    }
                    tell!(self, "boom", "pos" => Val::At(to), "radius" => Val::Num(1.2), "kind" => Val::Word("yamato".into()));
                }
                Flies::Plain => {}
            }
            if let (Some((more, time)), Some(j)) = (k.and_then(|k| k.corrupt), target) {
                self.expose(j, more, time);
            }
            if k.is_some_and(|k| k.sow.is_some()) {
                self.sow(c, s, target);
            }
            if matches!(s.flies, Flies::Toss(_)) || d.kinds[kind].fire {
                let r = s.splash;
                self.light(|z| z.pos.distance_to(to) <= z.radius + r);
            }
            let hit = |j: usize, side: &Side| s.dmg * k.map_or(1.0, |k| k.edge(d.kinds[side.shades[j].kind].light));
            let chill = k.and_then(|k| k.chill);
            let stun = k.map_or(0.0, |k| k.stun);
            let spell = s.flies == Flies::Yamato || k.is_some_and(|k| k.spell);
            if s.splash > 0.0 {
                for j in self.within(c, k, to, s.splash) {
                    let dmg = hit(j, self);
                    self.hurt_by(c, j, dmg, 1.0, spell);
                    self.afflict(c.d, j, chill, stun);
                    self.poison(c, j, s.venom);
                }
                tell!(self, "boom", "pos" => Val::At(to), "radius" => Val::Num(s.splash), "kind" => Val::Kind(kind));
            } else if let Some(j) = target {
                let dmg = hit(j, self) * if spell { 1.0 } else { self.stopped(c, j, s.from) };
                self.hurt_by(c, j, dmg, 1.0, spell);
                self.afflict(c.d, j, chill, stun);
                self.poison(c, j, s.venom);
                tell!(self, "hit", "kind" => Val::Kind(kind), "pos" => Val::At(to), "dir" => Val::Num((to - s.from).angle()));
            }
            if s.bounce > 0 {
                let (mut next, mut bd) = (None, INF);
                for j in self.within(c, k, to, self.r.BOUNCE_RANGE) {
                    let far = self.shades[j].pos.distance_to(to);
                    if far < bd && self.shades[j].hp > 0.0 && !s.been.contains(&self.foe_id(j)) {
                        bd = far;
                        next = Some(j);
                    }
                }
                if let Some(j) = next {
                    let mut h = s.clone();
                    h.from = to;
                    h.pos = to;
                    h.to = self.shades[j].pos;
                    h.target = self.foe_id(j);
                    h.dmg = s.dmg * self.r.BOUNCE_KEEP;
                    h.t = 0.0;
                    h.flight = maxf(0.1, bd / self.r.SHOT_SPEED);
                    h.bounce -= 1;
                    h.been.push(h.target);
                    h.hop = true;
                    hops.push(h);
                }
            }
            false
        });
        self.author = NONE;
        shots.append(&mut hops);
        self.shots = shots;
    }

    /// The shot is a live larva: it lands just short of its target and fights on, up to so many for each parent.
    fn sow(&mut self, c: &Ctx, s: &Shot, target: Option<usize>) {
        let d = c.d;
        let y = d.kinds[s.edge.unwrap()].sow.as_ref().unwrap();
        if self.units.iter().filter(|&&v| self.all[v].sown == s.by && self.all[v].hp > 0.0).count() as i64 >= y.n {
            return;
        }
        let back = (s.from - s.to).normalized();
        let mut at = s.to;
        if let Some(j) = target {
            at += back.mul(d.kinds[self.shades[j].kind].r + d.kinds[y.kind].r);
        }
        if !c.land.open(at.floor()) {
            at = s.to;
        }
        if !c.land.open(at.floor()) {
            return;
        }
        let like = self.unit(s.by).map_or((1.0, Default::default()), |i| (self.all[i].bulk, self.all[i].grown));
        let i = self.add_like(d, c.land, like, y.kind, at, 1);
        let u = &mut self.all[i];
        (u.pos, u.last, u.was) = (at, at, at);
        u.sown = s.by;
        u.expires = Some(y.life);
        u.stand(at);
        tell!(self, "hatch", "id" => Val::Id(s.by), "kind" => Val::Kind(s.kind), "pos" => Val::At(at));
    }

    /// _storms: whom zones of one sort lie over, and which of them hurts him.
    fn storms(&self, c: &Ctx, what: Does) -> Vec<(usize, usize)> {
        let mut wet: Vec<(usize, usize)> = vec![];
        for (n, z) in self.zones.iter().enumerate() {
            if z.does == what {
                for j in self.near(c, z.pos, z.radius) {
                    match wet.iter_mut().find(|w| w.0 == j) {
                        None => wet.push((j, n)),
                        Some(w) if self.zones[w.1].dps < z.dps => w.1 = n,
                        _ => {}
                    }
                }
            }
        }
        wet
    }

    pub fn update_zones(&mut self, c: &mut Ctx) {
        // Storms do not add up: which one hurts each body this tick is the worst of those over it.
        let wet = self.storms(c, Does::Storm);
        let clung = self.storms(c, Does::Cling);
        let mut zones = std::mem::take(&mut self.zones);
        let mut next = 0;
        loop {
            // Whatever falls on the way leaves its own, and that counts this tick as well.
            zones.append(&mut self.zones);
            if next >= zones.len() {
                break;
            }
            let n = next;
            next += 1;
            zones[n].t -= DT;
            if zones[n].does == Does::Oil {
                let mut z = zones[n].clone();
                self.pool(c, &mut z, &zones);
                zones[n] = z;
                continue;
            }
            if zones[n].does == Does::Fuse {
                let mut z = zones[n].clone();
                if self.fuse(c, &mut z) {
                    for o in zones.iter_mut().filter(|o| o.does == Does::Oil && !o.lit && o.fly <= 0.0 && o.pos.distance_to(z.pos) <= o.radius + z.radius) {
                        self.ignite(o);
                    }
                }
                zones[n] = z;
                continue;
            }
            let z = &mut zones[n];
            match z.does {
                Does::Mine => self.mine(c, z),
                Does::Fuse => {}
                Does::Yamato => self.charge_up(c, z),
                Does::Fungus => {
                    for j in self.near(c, z.pos, z.radius) {
                        if !self.steady(c.d, j) {
                            let b = &mut self.shades[j];
                            b.pin = Some(maxf(b.pin.unwrap_or(0.0), 0.1));
                        }
                        self.hurt_by(c, j, z.dps * DT, DT, true);
                    }
                }
                Does::Ball => {
                    let next = z.pos.move_toward(z.to, z.speed * DT);
                    let open = c.land.open(next.floor());
                    if open {
                        z.pos = next;
                    }
                    if !open || z.pos == z.to || z.t <= 0.0 {
                        self.blow(c, z);
                        z.t = 0.0;
                    }
                }
                Does::Trap => {
                    z.arm -= DT;
                    z.armed = z.arm <= 0.0;
                    if z.armed && self.near(c, z.pos, self.r.TRIP).iter().any(|&j| !self.shades[j].lifted() && !self.steady(c.d, j)) {
                        for j in self.near(c, z.pos, z.radius) {
                            if self.steady(c.d, j) {
                                continue;
                            }
                            let b = &mut self.shades[j];
                            b.stasis = Some(maxf(b.stasis.unwrap_or(0.0), z.time));
                            b.stun = maxf(b.stun, z.time);
                            b.biting = false;
                        }
                        tell!(self, "boom", "pos" => Val::At(z.pos), "radius" => Val::Num(z.radius), "kind" => Val::Word("stasis".into()));
                        z.t = 0.0;
                    }
                }
                Does::Warp => {
                    for j in self.near(c, z.pos, z.radius) {
                        self.afflict(c.d, j, Some((z.slow, 0.2)), 0.0);
                    }
                }
                Does::Burn => {
                    for j in self.caught(c, z) {
                        self.hurt_by(c, j, z.dps * DT, DT, z.spell);
                    }
                }
                Does::Storm => {
                    for j in self.near(c, z.pos, z.radius) {
                        if wet.contains(&(j, n)) {
                            self.hurt_by(c, j, z.dps * DT, DT, true);
                            self.poison(c, j, z.venom * DT);
                        }
                        if z.slow > 0.0 {
                            self.afflict(c.d, j, Some((z.slow, 0.5)), 0.0);
                        }
                    }
                }
                Does::Cling => {
                    if let Some(j) = self.find(z.target) {
                        z.pos = self.shades[j].pos;
                    }
                    for j in self.near(c, z.pos, z.radius) {
                        if c.d.kinds[self.shades[j].kind].air && clung.iter().find(|w| w.0 == j).is_none_or(|w| w.1 == n) {
                            self.hurt_by(c, j, z.dps * DT, DT, true);
                        }
                    }
                }
                Does::Shell => {
                    if z.owner != NONE {
                        match self.unit(z.owner).filter(|&i| self.all[i].hp > 0.0) {
                            Some(i) => self.hatch_out(c, i),
                            None => z.t = 0.0,
                        }
                        z.owner = NONE;
                    }
                }
                Does::Clutch => {
                    self.drop_egg(c, z);
                    z.t = 0.0;
                }
                Does::Pod => {
                    if z.t <= 0.0 && !self.set_down(c, z) {
                        z.t = self.r.POD_AGAIN;
                    }
                }
                Does::Murk => {
                    if self.tick % 3 == 0 || z.t >= z.time - DT * 1.5 {
                        for n in 0..self.units.len() {
                            let u = &mut self.all[self.units[n]];
                            if u.pos.distance_to(z.pos) <= z.radius {
                                u.murk = if u.murk_until >= self.tick { maxf(z.armor, u.murk) } else { z.armor };
                                u.murk_until = self.tick + 3;
                            }
                        }
                    }
                }
                Does::Hush => {
                    if self.tick % 3 == 0 {
                        let list = self.near(c, z.pos, z.radius);
                        for j in self.low(c, list) {
                            if !self.steady(c.d, j) {
                                self.shades[j].hush = self.tick + 4;
                            }
                        }
                    }
                }
                Does::Gourd => self.gourd_goes(c, z),
                Does::Wrath => self.rages(c, z),
                Does::Oil => {}
                Does::Leash | Does::Deadeye | Does::Blackout | Does::Corrode | Does::Haze => self.zone_of_casters(c, z),
                Does::Blast => {
                    if z.t <= 0.0 {
                        self.blow(c, z);
                    }
                }
            }
        }
        zones.retain(|z| z.t > 0.0);
        self.zones = zones;
    }

    // --- oil (kit_humans_heroes.gd) ---

    /// A pool slows whoever wades in it, and once lit burns them as well.
    fn pool(&mut self, c: &mut Ctx, z: &mut Zone, all: &[Zone]) {
        if z.fly > 0.0 {
            z.fly -= DT;
            z.t += DT;
            return;
        }
        let wading = self.low(c, self.near(c, z.pos, z.radius));
        if z.lit {
            for &j in &wading {
                self.hurt_by(c, j, z.dps * DT, DT, true);
            }
        }
        if (self.tick + z.pos.x as i64) % self.r.OIL_LOOK as i64 != 0 {
            if !z.lit && blasted(z, all) {
                self.ignite(z);
            }
            return;
        }
        for &j in &wading {
            self.afflict(c.d, j, Some((z.slow, 0.2)), 0.0);
        }
        if z.lit {
            return;
        }
        if blasted(z, all) || self.flamed(c, z) {
            self.ignite(z);
            return;
        }
        if !wading.is_empty() || z.wade > 0.0 {
            z.wade += self.r.OIL_LOOK * DT;
        }
    }

    fn ignite(&mut self, z: &mut Zone) {
        z.lit = true;
        z.t = z.burn;
        tell!(self, "ignite", "pos" => Val::At(z.pos), "radius" => Val::Num(z.radius));
    }

    /// Lights the pools that something hot touches.
    fn light(&mut self, hot: impl Fn(&Zone) -> bool) {
        for n in 0..self.zones.len() {
            if self.zones[n].does == Does::Oil && !self.zones[n].lit && self.zones[n].fly <= 0.0 && hot(&self.zones[n]) {
                let mut z = self.zones[n].clone();
                self.ignite(&mut z);
                self.zones[n] = z;
            }
        }
    }

    /// Whether a flame, a fire gun or a burning ray is on the pool.
    fn flamed(&self, c: &Ctx, z: &Zone) -> bool {
        let on = |at: V2, aim: f64, reach: f64| closest_on(z.pos, at, at + V2::from_angle(aim).mul(reach)).distance_to(z.pos) <= z.radius;
        let under = |id: i64| self.find(id).is_some_and(|j| self.shades[j].pos.distance_to(z.pos) <= z.radius);
        self.units.iter().any(|&i| {
            let u = &self.all[i];
            let k = self.stats(c.d, i);
            c.d.kinds[u.kind].fire
                && if u.firing {
                    k.role == Role::Cone && on(u.pos, u.aim, k.range + k.r) || k.role == Role::Beam && under(u.beam)
                } else {
                    k.sweep.is_some() && u.cd > 0.0 && under(u.target)
                }
        }) || self.turrets.iter().any(|&i| {
            let t = &self.all[i];
            c.d.kinds[t.kind].gun == Some(Gun::Flame) && t.firing && on(t.pos, t.aim, self.r.FLAME_RANGE)
        })
    }

    pub fn blow(&mut self, c: &mut Ctx, z: &Zone) {
        for j in self.caught(c, z) {
            let light = c.d.kinds[self.shades[j].kind].light;
            self.hurt_by(c, j, z.dmg * edge(z.edge.0, z.edge.1, light), 1.0, z.spell);
            self.afflict(c.d, j, None, z.stun);
            self.poison(c, j, z.venom);
        }
        tell!(self, "boom", "pos" => Val::At(z.pos), "radius" => Val::Num(z.radius), "kind" => Val::Word(z.name.clone()));
    }

    /// The cruiser's great shot, as it gathers.
    fn charge_up(&mut self, c: &mut Ctx, z: &mut Zone) {
        let Some(i) = self.unit(z.owner).filter(|&i| self.all[i].hp > 0.0) else {
            z.t = 0.0;
            return;
        };
        let j = match self.find(z.target).filter(|&j| self.shades[j].hp > 0.0) {
            Some(j) => j,
            None => {
                let Some(j) = self.toughest(c, z.pos, self.r.YAMATO_SEEK, false) else {
                    let u = &mut self.all[i];
                    u.energy = minf(self.r.ENERGY_MAX, u.energy + z.energy);
                    z.t = 0.0;
                    return;
                };
                z.target = self.foe_id(j);
                j
            }
        };
        let to = self.shades[j].pos;
        let u = &mut self.all[i];
        z.from = u.pos;
        z.pos = to;
        u.aim = (to - u.pos).angle();
        u.face = u.aim;
        if z.t <= 0.0 {
            let (id, kind, pos) = (u.id, u.kind, u.pos);
            self.shots.push(Shot { flies: Flies::Yamato, ..loose(kind, pos, to, z.target, NONE, z.dmg, maxf(0.12, pos.distance_to(to) / self.r.YAMATO_SPEED)) });
            tell!(self, "yamato", "id" => Val::Id(id), "kind" => Val::Kind(kind), "pos" => Val::At(pos), "to" => Val::At(to));
        }
    }
}

/// Whether burning ground, burning oil or a blast about to go off touches the pool.
fn blasted(z: &Zone, all: &[Zone]) -> bool {
    let soon = DT * 1.5;
    all.iter().any(|o| {
        let hot = o.does == Does::Burn || o.does == Does::Blast && ["meteor", "barrage", "nuke", "charge"].contains(&o.name.as_str()) && o.t <= soon || o.does == Does::Oil && o.lit;
        hot && o.t > -soon && o.pos.distance_to(z.pos) <= o.radius + z.radius
    })
}

/// A shot whose damage is all that matters where it lands.
pub fn loose(kind: usize, pos: V2, to: V2, target: i64, by: i64, dmg: f64, flight: f64) -> Shot {
    Shot { kind, edge: None, flies: Flies::Plain, lob: false, splash: 0.0, pos, from: pos, to, target, by, dmg, t: 0.0, flight, bounce: 0, hop: false, sham: false, venom: 0.0, been: vec![] }
}
