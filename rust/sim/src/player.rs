//! tools/lab/player.gd: a player of the lab, who builds by a plan.
use crate::data::Data;
use crate::shop::{column_of, Built, Run};
use serde_json::{json, Map, Number, Value};

const STEPS: usize = 120;

/// A plan, with everything by the place of a house in the pool.
struct Plan {
    who: String,
    pack: String, // nothing for the one of his entry
    worth: Vec<f64>,
    column: Vec<Option<i64>>,
    scouts: i64,
    rolls: i64,
    bar: f64,
    wait: f64,
    pair: f64,
    swap: f64,
    kin: f64,
    saves: i64,
    order: f64,
    later: Vec<(i64, Vec<f64>)>,
}

#[derive(Default)]
struct Spent {
    rolls: i64,
    rerolls: i64,
    sold: i64,
}

impl Plan {
    /// With `builds` off it only has to say what laying out a town takes.
    fn read(d: &Data, v: &Value, builds: bool) -> Result<Plan, String> {
        let num = |k: &str| v[k].as_f64().or((!builds && k != "order").then_some(0.0)).ok_or_else(|| format!("a plan without {k}"));
        let by = |k: &str| v[k].as_object().ok_or_else(|| format!("a plan without {k}"));
        let (worth, column) = (by("worth")?, by("column")?);
        let worths = |of: &Map<String, Value>| d.pool.iter().map(|h| of.get(&h.name).map_or(Some(1.0), Value::as_f64).ok_or("a worth that is no number")).collect::<Result<Vec<f64>, _>>();
        let mut later = vec![];
        for change in v.get("later").and_then(Value::as_array).unwrap_or(&vec![]) {
            let from = change["from"].as_f64().ok_or("a later worth without a round")? as i64;
            later.push((from, worths(change["worth"].as_object().ok_or("a change of mind without a worth")?)?));
        }
        Ok(Plan {
            who: v["who"].as_str().unwrap_or("").into(),
            pack: v["pack"].as_str().unwrap_or("").into(),
            worth: worths(worth)?,
            column: d.pool.iter().map(|h| column.get(&h.name).and_then(Value::as_f64).map(|c| c as i64)).collect(),
            scouts: num("scouts")? as i64,
            rolls: num("rolls")? as i64,
            bar: num("bar")?,
            wait: v["wait"].as_f64().map_or_else(|| num("bar"), Ok)?,
            pair: num("pair")?,
            swap: v["swap"].as_f64().unwrap_or(0.0),
            kin: num("kin")?,
            saves: num("saves")? as i64,
            order: num("order")?,
            later,
        })
    }

    /// _wants: what a copper of a house is worth to him now.
    fn wants(&self, run: &Run, house: usize) -> f64 {
        let d = run.d;
        if d.pool[house].scout && run.rises() && run.scouts < self.scouts {
            return 99.0;
        }
        let same = run.begun(house);
        let kin = run.houses.iter().filter(|h| d.pool[h.house].pack == d.pool[house].pack).count();
        self.worth[house] * (1.0 + self.pair * same as f64).max(0.05) * (1.0 + self.kin * kin as f64 / (run.houses.len() as f64).max(1.0))
    }

    /// _worst: the plot a full yard does best without, if what is there is worth less than what one gets of `house`.
    fn worst(&self, run: &Run, house: usize) -> Option<usize> {
        let price = run.d.shop.price as f64;
        let (mut worst, mut least) = (None, self.worth[house] * price * run.heap(house) as f64);
        for h in &run.houses {
            let w = self.worth[h.house] * price * run.copies(h) as f64 * h.grown.worth() * 1.15;
            if w < least {
                least = w;
                worst = Some(h.plot);
            }
        }
        worst
    }

    /// _held: what the house on a plot is worth to him.
    fn held(&self, run: &Run, h: &Built) -> f64 {
        self.worth[h.house] * run.copies(h) as f64 * h.grown.worth()
    }

    /// _eater: the plot of who gains most by eating a kind, and how much.
    fn eater(&self, run: &Run, house: usize) -> Option<(usize, f64)> {
        let (mut best, mut most) = (None, 0.0);
        for h in &run.houses {
            if run.eats(h.plot, house) {
                let w = self.held(run, h) * run.meal(h.plot, house) as f64 / (100.0 + h.grown.hp as f64);
                if w > most {
                    most = w;
                    best = Some((h.plot, w));
                }
            }
        }
        best
    }

    fn lesson(&self, run: &Run, plot: usize) -> f64 {
        run.lesson(plot, |h| self.held(run, h))
    }

    /// _school: the free plot where a kind teaches most.
    fn school(&self, run: &Run) -> Option<usize> {
        let (mut best, mut most) = (None, -1.0);
        for plot in (0..run.plots).filter(|&p| run.at(p).is_none()) {
            let w = self.lesson(run, plot);
            if w >= most {
                most = w;
                best = Some(plot);
            }
        }
        best
    }

    fn teaches(&self, run: &Run, house: usize) -> f64 {
        if !run.who.pack.trains.contains(&house) {
            return 0.0;
        }
        run.takers(house).first().copied().or_else(|| self.school(run)).map_or(0.0, |p| self.lesson(run, p))
    }

    /// Buys what is in slot `i`: onto the furthest merged of its kind, else where it teaches most or suits.
    fn put(&self, run: &mut Run, i: usize, house: usize) {
        let new = || if run.who.pack.trains.contains(&house) { self.school(run) } else { run.suits(house) };
        let plot = run.takers(house).first().copied().or_else(new);
        if plot.is_some_and(|p| run.buy(i, p)) {
            for house in 0..run.d.pool.len() {
                let mut same = run.takers(house);
                while same.len() > 1 && run.shift(same[1], same[0]) {
                    same = run.takers(house);
                }
            }
        }
    }

    fn build(&self, run: &mut Run, spent: &mut Spent) {
        let mut rolled = 0;
        for _ in 0..STEPS {
            let purse = run.copper - if run.round >= self.saves { run.who.hoard } else { 0 };
            let (mut best, mut most) = (None, 0.0);
            let mut meal = None; // the plot of who is to eat it
            for i in 0..run.slots() {
                let Some(s) = run.slot(i).filter(|s| s.price <= purse.max(0)) else { continue };
                let cheap = if s.price > 0 { run.d.shop.price as f64 / s.price as f64 } else { 3.0 };
                let mut w = (self.wants(run, s.house) + self.teaches(run, s.house)) * cheap;
                let Some(full) = run.no_room(i) else { continue };
                let goes = if full { self.worst(run, s.house) } else { None };
                if let Some(plot) = goes {
                    w -= self.swap * self.held(run, run.at(plot).unwrap());
                }
                if w > most && (!full || goes.is_some()) {
                    most = w;
                    best = Some((i, s.house));
                    meal = None;
                }
                if let Some((plot, more)) = self.eater(run, s.house) {
                    w = more * cheap;
                    if w > most {
                        most = w;
                        best = Some((i, s.house));
                        meal = Some(plot);
                    }
                }
            }
            let cost = run.reroll_cost();
            let can_roll = (rolled < self.rolls || best.is_none()) && cost + run.d.shop.price <= purse || cost == 0 && rolled < 15;
            if let Some((i, house)) = best.filter(|_| most >= if cost == 0 { self.wait } else { self.bar } || !can_roll && most > 0.0) {
                if let Some(plot) = meal {
                    run.buy(i, plot);
                    continue;
                }
                if run.no_room(i) == Some(true) {
                    let plot = self.worst(run, house).unwrap();
                    spent.sold += run.at(plot).unwrap().paid - run.worth(plot);
                    run.sell(plot);
                }
                self.put(run, i, house);
            } else if can_roll {
                spent.rolls += cost;
                spent.rerolls += 1;
                rolled += 1;
                run.reroll();
            } else {
                return;
            }
        }
    }

    /// _keep: freezes what a new level has offered, if he would buy it, had he the copper left.
    fn keep(&self, run: &mut Run) {
        for i in run.first_gift()..run.slots() {
            let Some(s) = run.slot(i).filter(|s| !s.frozen) else { continue };
            let room = !run.full() || !run.takers(s.house).is_empty() || self.worst(run, s.house).is_some();
            if room && self.wants(run, s.house) + self.teaches(run, s.house) >= self.bar {
                run.freeze(i);
            }
        }
    }

    /// Moves the houses about, two at a time, as long as it gets better.
    fn arrange(&self, run: &mut Run) {
        let d = run.d;
        let (n, rows, cols) = (run.plots, d.rules.ROWS as usize, d.rules.COLS as usize);
        let mut yard = Yard { worth: vec![0.0; n], want: vec![0; n], pack: vec![-1; n] };
        for h in &run.houses {
            let house = &d.pool[h.house];
            yard.worth[h.plot] = (self.worth[h.house] * d.shop.price as f64 * run.copies(h) as f64) as f32;
            yard.want[h.plot] = self.column[h.house].unwrap_or_else(|| column_of(d, None, d.kind(d.grow.makes(&house.name, h.grown.hp)).unwrap_or(house.kind)));
            yard.pack[h.plot] = house.pack as i32;
        }
        let beside = |i: usize| -> Vec<usize> {
            let i = i as i64;
            let (r, all) = (rows as i64, (rows * cols) as i64);
            [i - 1, i + 1, i - r, i + r].into_iter().filter(|&j| j >= 0 && j < all && (j / r == i / r || j % r == i % r) && j < n as i64).map(|j| j as usize).collect()
        };
        let by: Vec<Vec<usize>> = (0..n).map(beside).collect();
        let line = run.who.line.unwrap_or(0.0);
        let minds = self.order * 0.1;
        for _ in 0..6 {
            let mut better = false;
            for i in 0..n {
                for j in i + 1..n {
                    let alike = run.at(i).copied().is_some_and(|h| run.merges(h.house, h.level, j));
                    if yard.pack[i] < 0 && yard.pack[j] < 0 || alike {
                        continue;
                    }
                    let was = yard.around(i, j, &by, minds, rows) + yard.lines(line, rows, cols);
                    yard.swap(i, j);
                    if yard.around(i, j, &by, minds, rows) + yard.lines(line, rows, cols) > was + 0.0001 {
                        if run.at(i).is_some() {
                            run.shift(i, j);
                        } else {
                            run.shift(j, i);
                        }
                        better = true;
                    } else {
                        yard.swap(i, j);
                    }
                }
            }
            if !better {
                return;
            }
        }
    }
}

/// The plots as he judges them: 32 bits for the worth, as a packed array has.
struct Yard {
    worth: Vec<f32>,
    want: Vec<i64>,
    pack: Vec<i32>, // -1 where nothing stands
}

impl Yard {
    fn swap(&mut self, i: usize, j: usize) {
        self.worth.swap(i, j);
        self.want.swap(i, j);
        self.pack.swap(i, j);
    }

    /// What changes when two plots change places: how both and those beside them stand.
    fn around(&self, i: usize, j: usize, by: &[Vec<usize>], minds: f64, rows: usize) -> f64 {
        let mut seen = vec![i, j];
        for &k in by[i].iter().chain(&by[j]) {
            if !seen.contains(&k) {
                seen.push(k);
            }
        }
        // A neighbour of its faction adds nothing in these rules.
        seen.iter().filter(|&&k| self.pack[k] >= 0).fold(0.0, |sum, &k| sum + self.worth[k] as f64 * (0.0 - minds * ((k / rows) as i64 - self.want[k]).abs() as f64))
    }

    /// What full lines add, for a commander who asks for them.
    fn lines(&self, line: f64, rows: usize, cols: usize) -> f64 {
        if line == 0.0 {
            return 0.0;
        }
        let wide = self.pack.len() / rows;
        let row: Vec<bool> = (0..rows).map(|r| wide == cols && (0..wide).all(|c| self.pack[c * rows + r] >= 0)).collect();
        let col: Vec<bool> = (0..wide).map(|c| (0..rows).all(|r| self.pack[c * rows + r] >= 0)).collect();
        (0..self.pack.len()).filter(|&k| self.pack[k] >= 0).fold(0.0, |sum, k| sum + self.worth[k] as f64 * line * (row[k % rows] as i64 + col[k / rows] as i64) as f64)
    }
}

/// {do: "run", plan, seed, rounds, foes}: the town at each of some rounds, with where the copper went. `foes` are those beaten, one for each round and
/// nobody for a fight that was not won.
pub fn run(d: &Data, job: &Value) -> Result<Value, String> {
    d.shop_ready()?;
    let mut plan = Plan::read(d, &job["plan"], true)?;
    let mut run = Run::start(d, &plan.who, &plan.pack, crate::fight::seed_of(job)? as i64)?;
    let rounds: Vec<i64> = job["rounds"].as_array().ok_or("a run without rounds")?.iter().map(|r| r.as_f64().map(|r| r as i64).ok_or("a round that is no number")).collect::<Result<_, _>>()?;
    let foes = job.get("foes").and_then(Value::as_array).map_or(&[][..], |f| f).iter().map(|t| beaten(d, t)).collect::<Result<Vec<_>, _>>()?;
    let mut spent = Spent::default();
    let mut out = vec![];
    for n in 1..=*rounds.iter().max().ok_or("a run without rounds")? {
        for (_, worth) in plan.later.iter().filter(|(from, _)| *from == n) {
            plan.worth = worth.clone();
        }
        plan.build(&mut run, &mut spent);
        plan.keep(&mut run);
        if rounds.contains(&n) {
            plan.arrange(&mut run);
            out.push(json!({"round": n, "town": run.town(), "left": run.copper, "spent": {"rolls": spent.rolls, "rerolls": spent.rerolls, "sold": spent.sold},
                "paid": run.houses.iter().map(|h| h.paid).sum::<i64>()}));
        }
        let kept = run.likely(job["fate"].as_f64().unwrap_or(0.0) as i64);
        run.next(if foes.is_empty() { &[] } else { &foes[(n - 1) as usize % foes.len()] }, &kept)?;
    }
    Ok(json!({"towns": out}))
}

/// {do: "settle", town, plan}: a town with its houses put where such a player would have them.
pub fn settle(d: &Data, job: &Value) -> Result<Value, String> {
    d.shop_ready()?;
    let plan = Plan::read(d, &job["plan"], false)?;
    let town = job["town"].as_object().ok_or("no town")?;
    let mut run = Run::start(d, job["town"]["who"].as_str().unwrap_or(""), job["town"]["pack"].as_str().unwrap_or(""), 1)?;
    crate::data::Town::read(d, &job["town"])?;
    for h in job["town"]["houses"].as_array().unwrap() {
        let num = |k: &str, other: f64| h.get(k).and_then(Value::as_f64).unwrap_or(other) as i64;
        let house = d.house_index(h["kind"].as_str().unwrap_or(""))?;
        run.houses.push(crate::shop::Built { plot: num("plot", 0.0) as usize, house, level: num("level", 1.0), parts: num("parts", 1.0), paid: 0, grown: crate::data::Gain { hp: num("grown", 0.0), dmg: num("honed", 0.0) } });
    }
    plan.arrange(&mut run);
    // Whatever Godot reads from JSON has a point when it is written again, and the lab goes by how an answer is written.
    let mut out: Map<String, Value> = town.iter().map(|(k, v)| (k.clone(), pointed(v))).collect();
    out.insert("houses".into(), run.yard());
    Ok(json!({"town": out}))
}

/// The houses of a town or an army, as it was met.
fn beaten(d: &Data, town: &Value) -> Result<Vec<usize>, String> {
    town["houses"].as_array().map_or(&[][..], |h| h).iter().map(|h| d.house_index(h["kind"].as_str().unwrap_or(""))).collect()
}

fn pointed(v: &Value) -> Value {
    match v.as_f64() {
        Some(n) if v.is_number() => Number::from_f64(n).map_or(Value::Null, Value::Number),
        _ => v.clone(),
    }
}
