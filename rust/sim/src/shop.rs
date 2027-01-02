//! sim/rounds.gd: the build phase of a run. The order of the houses, and of every draw, is as it is there: both decide ties.
use crate::data::{Data, Gain, Kind, Role, Who};
use crate::godot::Rng;
use serde_json::{json, Value};

/// What is on offer in a slot.
#[derive(Clone, Copy, Debug)]
pub struct Offer {
    pub house: usize, // in Data::pool
    pub price: i64,
    pub echo: bool, // the last one bought, once more
    pub frozen: bool,
}

#[derive(Clone, Copy, Debug)]
pub struct Built {
    pub plot: usize,
    pub house: usize,
    pub level: i64,
    pub parts: i64,
    pub paid: i64,
    pub grown: Gain,
}

pub struct Run<'a> {
    pub d: &'a Data,
    pub who: &'a Who,
    name: String,
    pub plots: usize,
    pub round: i64,
    pub copper: i64,
    pub tier: i64,
    grown: i64,
    pub scouts: i64, // bought so far
    shop: Vec<Option<Offer>>,
    gifts: Vec<Offer>,
    /// In the order they were put there, as a dictionary keeps them.
    pub houses: Vec<Built>,
    rolled: i64,
    copied: bool,
    last: Option<usize>,
    seed: i64,
    rng: Rng,
}

/// R.column_of: where units of a kind do most.
pub fn column_of(d: &Data, who: Option<&Who>, kind: usize) -> i64 {
    let (cols, rows) = (d.rules.COLS as i64, d.rules.ROWS as i64);
    let mut s: &Kind = &d.kinds[kind];
    if let Some(m) = s.mode.as_ref().filter(|m| !s.armed() && s.role != Role::Heal && d.kinds[m.kind].armed()) {
        s = &d.kinds[m.kind];
    }
    let mut col = cols - 2;
    if s.drones.is_some() || s.lays.is_some() || s.calls.is_some() {
        col = 0;
    } else if s.crew.is_some() {
        // with the guns, as those who ride in it are
    } else if s.sight.is_none() && !s.armed() {
        col = 1;
    } else if s.sight.is_none() && s.range <= if s.air { 2.0 } else { 3.0 } {
        col = cols - 1;
    } else if s.armed() && s.range >= 7.0 {
        col = 0;
    }
    col = (col - (cols - who.map_or(cols * rows, |w| w.plots as i64) / rows)).max(0);
    if who.is_some_and(|w| w.digs.is_some()) {
        col.max(1)
    } else {
        col
    }
}

impl<'a> Run<'a> {
    pub fn start(d: &'a Data, name: &str, pack: &str, seed: i64) -> Result<Run<'a>, String> {
        let who = d.who(name, pack)?;
        let mut run = Run {
            d,
            who,
            name: name.into(),
            plots: who.plots,
            round: 1,
            copper: 0,
            tier: 1,
            grown: 0,
            scouts: 0,
            shop: vec![],
            gifts: vec![],
            houses: vec![],
            rolled: 0,
            copied: false,
            last: None,
            seed,
            rng: Rng::new(seed as u64),
        };
        run.open();
        Ok(run)
    }

    fn open(&mut self) {
        self.copper = self.d.shop.income + self.who.income;
        self.rolled = 0;
        self.copied = false;
        self.stock();
    }

    // --- the shop ---

    fn draw(&mut self, fits: impl Fn(i64) -> bool, price: i64) -> Offer {
        let pool: Vec<usize> = self.who.pack.houses.iter().filter(|h| fits(h.1)).map(|h| h.0).collect();
        Offer { house: pool[self.rng.randi_range(0, pool.len() as i64 - 1) as usize], price, echo: false, frozen: false }
    }

    /// _offer_next: one unit for one that has reached a new level.
    fn offer_next(&mut self, house: usize) {
        let (up, from) = (self.d.rules.GIFT as i64, self.d.rules.GIFT_FROM as i64);
        let of = if from == 1 { (self.tier + up).min(self.d.rules.GIFT_LAST as i64).max(self.tier).min(self.d.shop.tiers) } else { (self.who.pack.tier(house).unwrap_or(self.d.tiers[house]) + up).min(self.tier) };
        let gift = self.draw(|t| t == of, self.who.level_price.unwrap_or(self.d.shop.price));
        self.gifts.push(gift);
    }

    /// Keeps a gift into the next rounds.
    pub fn freeze(&mut self, i: usize) {
        self.gifts[i - self.shop.len()].frozen = true;
    }

    fn stock(&mut self) {
        let (slots, tier, price) = (self.d.shop.slots, self.tier, self.d.shop.price);
        self.shop.resize(slots.max(self.shop.len()), None);
        for i in 0..slots {
            self.shop[i] = Some(self.draw(|t| t <= tier, price));
        }
        self.repeat();
    }

    fn repeat(&mut self) {
        if let (Some(price), Some(house), false) = (self.who.repeats, self.last, self.copied) {
            *self.shop.last_mut().unwrap() = Some(Offer { house, price, echo: true, frozen: false });
        }
    }

    pub fn slots(&self) -> usize {
        self.shop.len() + self.gifts.len()
    }

    /// _heap: how many of a kind one can have by taking it, all that are free or one.
    pub fn heap(&self, house: usize) -> usize {
        self.gifts.iter().filter(|g| g.house == house && g.price == 0).count().max(1)
    }

    /// The slot after the shop's.
    pub fn first_gift(&self) -> usize {
        self.shop.len()
    }

    pub fn slot(&self, i: usize) -> Option<Offer> {
        if i < self.shop.len() {
            self.shop[i]
        } else {
            self.gifts.get(i - self.shop.len()).copied()
        }
    }

    pub fn reroll_cost(&self) -> i64 {
        if self.rolled < self.who.free_rolls {
            0
        } else {
            self.d.shop.reroll
        }
    }

    pub fn reroll(&mut self) {
        if self.copper >= self.reroll_cost() {
            self.copper -= self.reroll_cost();
            self.rolled += 1;
            self.stock();
        }
    }

    /// Whether the tiers still rise.
    pub fn rises(&self) -> bool {
        self.tier < self.d.shop.tiers
    }

    /// What the next tier takes.
    fn step(&self) -> i64 {
        let (s, t) = (&self.d.shop, self.tier as usize);
        (s.opens[t - 1] - if t > 1 { s.opens[t - 2] } else { 1 }) * s.each
    }

    fn grow(&mut self, by: i64) {
        self.grown += by;
        while self.rises() && self.grown >= self.step() {
            self.grown -= self.step();
            self.tier += 1;
        }
        if !self.rises() {
            self.grown = 0;
        }
    }

    // --- houses ---

    pub fn at(&self, plot: usize) -> Option<&Built> {
        self.houses.iter().find(|h| h.plot == plot)
    }

    fn place(&self, plot: usize) -> Option<usize> {
        self.houses.iter().position(|h| h.plot == plot)
    }

    /// houses[plot] = h: in its place if that plot had one, else as the last.
    fn put(&mut self, plot: usize, h: Built) {
        let h = Built { plot, ..h };
        match self.place(plot) {
            Some(i) => self.houses[i] = h,
            None => self.houses.push(h),
        }
    }

    pub fn full(&self) -> bool {
        self.houses.len() >= self.plots
    }

    pub fn copies(&self, h: &Built) -> i64 {
        self.who.copies(h.level, h.parts)
    }

    /// The plots of a kind with a house that takes one more, the furthest merged first.
    pub fn takers(&self, house: usize) -> Vec<usize> {
        let mut out: Vec<&Built> = self.houses.iter().filter(|h| h.house == house && h.level < self.d.rules.LEVELS as i64).collect();
        out.sort_by_key(|h| (-self.copies(h), h.plot));
        out.iter().map(|h| h.plot).collect()
    }

    /// The parts of the first of them, 0 for none.
    pub fn begun(&self, house: usize) -> i64 {
        self.takers(house).first().map_or(0, |&p| self.at(p).unwrap().parts)
    }

    /// bar_buy without a plot: whether what is in a slot can go nowhere for want of room. None if it cannot be bought at all.
    pub fn no_room(&self, i: usize) -> Option<bool> {
        let s = self.slot(i).filter(|s| self.copper >= s.price)?;
        Some(self.full() && self.takers(s.house).is_empty())
    }

    pub fn buy(&mut self, i: usize, plot: usize) -> bool {
        let Some(s) = self.slot(i).filter(|s| self.copper >= s.price) else { return false };
        if plot >= self.plots || self.at(plot).is_some() && !self.merges(s.house, 1, plot) && !self.eats(plot, s.house) {
            return false;
        }
        self.copper -= s.price;
        if i < self.shop.len() {
            self.shop[i] = None;
        } else {
            self.gifts.remove(i - self.shop.len());
        }
        self.last = Some(s.house);
        if self.d.pool[s.house].scout {
            self.scouts += 1;
            self.grow(self.d.shop.scout);
        }
        self.copied |= s.echo;
        self.repeat();
        if self.eats(plot, s.house) {
            let more = self.meal(plot, s.house);
            self.gain(plot, more, more);
            return true;
        }
        if self.at(plot).is_some() {
            self.fuse(plot, 1, s.price, Gain::default(), 1);
        } else {
            self.put(plot, Built { plot, house: s.house, level: 1, parts: 1, paid: s.price, grown: Gain::default() });
        }
        self.train(plot);
        true
    }

    /// The free plot for a kind: in position if there is one, else as near to it as can be.
    pub fn suits(&self, house: usize) -> Option<usize> {
        let rows = self.d.rules.ROWS as usize;
        let want = column_of(self.d, Some(self.who), self.d.pool[house].kind);
        let (mut best, mut least) = (None, 99.0);
        for i in (0..self.plots).filter(|&i| self.at(i).is_none()) {
            let far = ((i / rows) as i64 - want).abs() as f64 + ((i % rows) as f64 - (rows - 1) as f64 / 2.0).abs() * 0.1;
            if far < least {
                least = far;
                best = Some(i);
            }
        }
        best
    }

    pub fn merges(&self, house: usize, level: i64, plot: usize) -> bool {
        self.at(plot).is_some_and(|h| h.house == house && h.level.max(level) < self.d.rules.LEVELS as i64)
    }

    fn fuse(&mut self, plot: usize, copies: i64, paid: i64, grown: Gain, had: i64) {
        let i = self.place(plot).unwrap();
        let now = self.who.stage(self.copies(&self.houses[i]) + copies, self.d.rules.LEVELS as i64);
        let h = &mut self.houses[i];
        let most = had.max(h.level);
        h.grown = Gain { hp: h.grown.hp.max(grown.hp), dmg: h.grown.dmg.max(grown.dmg) };
        (h.level, h.parts) = now;
        h.paid += paid;
        if h.level > most {
            let house = h.house;
            self.offer_next(house);
        }
    }

    pub fn shift(&mut self, from: usize, to: usize) -> bool {
        let Some(i) = self.place(from) else { return false };
        if to >= self.plots || from == to {
            return false;
        }
        let h = self.houses[i];
        if self.merges(h.house, h.level, to) {
            let levels = self.d.rules.LEVELS as i64;
            let has = self.copies(&h);
            let n = has.min(self.who.copies(levels, 1) - self.copies(self.at(to).unwrap()));
            let paid = h.paid * n / has;
            if n == has {
                self.houses.remove(i);
            } else {
                let left = &mut self.houses[i];
                (left.level, left.parts) = self.who.stage(has - n, levels);
                left.paid -= paid;
            }
            self.fuse(to, n, paid, h.grown, h.level);
            return true;
        }
        self.houses.remove(i);
        if let Some(o) = self.at(to).copied() {
            self.put(from, o);
        }
        self.put(to, h);
        true
    }

    pub fn worth(&self, plot: usize) -> i64 {
        self.at(plot).map_or(0, |h| h.paid / 2)
    }

    pub fn sell(&mut self, plot: usize) {
        if let Some(i) = self.place(plot) {
            self.copper += self.worth(plot);
            self.houses.remove(i);
        }
    }

    // --- what a house gains for good ---

    /// R.beside: the plots next to one, that have a house.
    pub fn beside(&self, plot: usize) -> Vec<usize> {
        let (rows, all) = (self.d.rules.ROWS as i64, (self.d.rules.ROWS * self.d.rules.COLS) as i64);
        let i = plot as i64;
        [i - 1, i + 1, i - rows, i + rows].into_iter().filter(|&j| j >= 0 && j < all && (j / rows == i / rows || j % rows == i % rows)).map(|j| j as usize).filter(|&j| self.at(j).is_some()).collect()
    }

    fn most_gain(&self, house: usize) -> i64 {
        self.d.grow.most(&self.d.pool[house].name, self.d.rules.FULL)
    }

    pub fn eats(&self, plot: usize, house: usize) -> bool {
        self.at(plot).is_some_and(|h| h.house != house && self.who.pack.feeds.contains_key(&h.house) && h.grown.hp.min(h.grown.dmg) < self.most_gain(h.house))
    }

    /// What the house on a plot gains by eating one of a kind, in percent.
    pub fn meal(&self, plot: usize, house: usize) -> i64 {
        self.who.pack.feeds[&self.at(plot).unwrap().house] * self.who.pack.food.get(&house).copied().unwrap_or(1)
    }

    /// Whoever drills promotes some of those beside it each round.
    fn drill(&mut self) {
        let mut at: Vec<(usize, i64)> = self.houses.iter().map(|h| (h.plot, self.who.pack.drills.get(&h.house).copied().unwrap_or(0) * h.level)).filter(|g| g.1 > 0).collect();
        at.sort();
        for (plot, n) in at {
            let mut some: Vec<usize> = self.beside(plot).into_iter().filter(|&p| self.promotion(p) > 0).collect();
            some.sort_by_key(|&p| self.at(p).map(|h| (h.grown.hp, -h.level, p)));
            for p in some.into_iter().take(n as usize) {
                self.promote(p);
            }
        }
    }

    /// Percent the house on a plot gains with a promotion, 0 if there is none to be had.
    pub fn promotion(&self, plot: usize) -> i64 {
        let pack = &self.who.pack;
        let Some(h) = self.at(plot).filter(|h| pack.ranks && pack.tier(h.house).is_some()) else { return 0 };
        (self.d.rules.RANK as i64 * pack.learns.get(&h.house).copied().unwrap_or(1)).min(self.most_gain(h.house) - h.grown.hp)
    }

    fn promote(&mut self, plot: usize) {
        let by = self.promotion(plot);
        if by > 0 {
            self.gain(plot, by, by);
        }
    }

    /// Whom the lab's player takes a fight nobody has played to have made better.
    pub fn likely(&self, fate: i64) -> Vec<usize> {
        let mut at: Vec<(i64, usize)> = self.houses.iter().map(|h| (-h.level, h.plot)).collect();
        at.sort();
        at.truncate(if fate > 0 || fate == 0 && self.round % 2 == 0 { at.len().div_ceil(2) } else { 1 });
        at.into_iter().map(|h| h.1).collect()
    }

    /// What those beside a plot gain if a kind that trains is placed there, as the lab's player sees it: `held` is what a house is worth to him.
    pub fn lesson(&self, plot: usize, held: impl Fn(&Built) -> f64) -> f64 {
        let mut sum = 0.0;
        for p in self.beside(plot) {
            let by = self.promotion(p);
            if by > 0 {
                let h = self.at(p).unwrap();
                sum += held(h) * by as f64 / (100.0 + h.grown.hp as f64);
            }
        }
        sum
    }

    fn gain(&mut self, plot: usize, hp: i64, dmg: i64) {
        let i = self.place(plot).unwrap();
        let most = self.d.grow.most(&self.d.pool[self.houses[i].house].name, self.d.rules.FULL);
        let g = &mut self.houses[i].grown;
        *g = Gain { hp: most.min(g.hp + hp), dmg: most.min(g.dmg + dmg) };
    }

    fn train(&mut self, plot: usize) {
        let pack = &self.who.pack;
        let h = *self.at(plot).unwrap();
        if pack.trains.contains(&h.house) {
            for p in self.beside(plot) {
                self.promote(p);
            }
        } else if pack.joins.contains(&h.house) && h.grown.hp == 0 && self.beside(plot).iter().any(|&p| self.at(p).unwrap().grown.hp >= self.d.rules.RANK as i64) {
            self.promote(plot);
        }
    }

    // --- a round ---

    pub fn yard(&self) -> Value {
        let mut at: Vec<&Built> = self.houses.iter().collect();
        at.sort_by_key(|h| h.plot);
        at.iter()
            .map(|h| {
                let kind = &self.d.pool[h.house].name;
                let mut out = json!({"plot": h.plot, "kind": kind, "makes": self.d.grow.makes(kind, h.grown.hp), "level": h.level, "parts": h.parts});
                for (key, gained) in [("grown", h.grown.hp), ("honed", h.grown.dmg)] {
                    if gained > 0 {
                        out[key] = gained.into();
                    }
                }
                out
            })
            .collect()
    }

    pub fn town(&self) -> Value {
        json!({"v": crate::rules::VERSION as i64, "id": format!("{}-{}", self.seed, self.round), "run": self.seed, "who": self.name, "pack": self.who.pack.name, "round": self.round, "wins": 0, "losses": 0, "tier": self.tier,
            "hero": false, "houses": self.yard()})
    }

    /// `beaten` is who stood in the army of the last fight, if it was won.
    fn steal(&mut self, beaten: &[usize]) {
        if self.who.steals == 0 {
            return;
        }
        let had = |h: usize| match self.takers(h).first() {
            Some(&p) => self.copies(self.at(p).unwrap()),
            None => -(self.houses.iter().any(|b| b.house == h) as i64),
        };
        let has: Vec<(usize, i64)> = self.d.spoils(beaten).into_iter().map(|h| (h, had(h))).collect();
        let Some(most) = has.iter().map(|h| h.1).max() else { return };
        let some: Vec<usize> = has.iter().filter(|h| h.1 == most).map(|h| h.0).collect();
        let house = some[self.rng.randi_range(0, some.len() as i64 - 1) as usize];
        for _ in 0..self.who.steals {
            self.gifts.push(Offer { house, price: 0, echo: false, frozen: false });
        }
    }

    /// settle(): the fight is over, and the next round opens. `beaten` are the houses of whom he has won against, if he has.
    pub fn next(&mut self, beaten: &[usize], kept: &[usize]) -> Result<(), String> {
        self.gifts.retain(|g| g.frozen); // nobody freezes anything else here
        for &p in kept {
            self.promote(p);
        }
        self.round += 1;
        self.grow(self.d.shop.each);
        self.steal(beaten);
        self.ripen();
        self.drill();
        self.open();
        Ok(())
    }

    /// Everybody who grows gains by the round he was kept, and whom a Root Smith tends twice as much.
    fn ripen(&mut self) {
        let care = self.tended();
        let mut at: Vec<(usize, i64)> = self.houses.iter().map(|h| (h.plot, self.grows(h))).filter(|g| g.1 > 0).collect();
        at.sort();
        for (plot, by) in at {
            let by = by * (1 + care.contains(&plot) as i64);
            self.gain(plot, by, by);
        }
    }

    fn grows(&self, h: &Built) -> i64 {
        self.who.pack.grows.get(&h.house).copied().unwrap_or(0)
    }

    /// The plots whose plants grow twice as this round ends.
    fn tended(&self) -> Vec<usize> {
        let nurtures = |h: &&Built| self.d.kind(self.d.grow.makes(&self.d.pool[h.house].name, h.grown.hp)).is_ok_and(|k| self.d.kinds[k].nurtures);
        let hands: i64 = self.houses.iter().filter(nurtures).map(|h| self.copies(h)).sum();
        let young = |h: &&Built| self.grows(h) > 0 && h.grown.hp + self.grows(h) < self.d.grow.most(&self.d.pool[h.house].name, self.d.rules.FULL);
        let mut at: Vec<&Built> = self.houses.iter().filter(young).collect();
        at.sort_by_key(|h| (-h.level, -h.parts, -h.grown.hp, h.plot));
        at.iter().take(hands as usize).map(|h| h.plot).collect()
    }
}
