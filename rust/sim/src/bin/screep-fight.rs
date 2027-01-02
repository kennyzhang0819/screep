//! Plays fights without Godot.
//!   screep-fight GAME fights JOBS OUT [threads]    answers the fights in JOBS, a JSON to a line, as tools/lab/worker.gd does
//!   screep-fight GAME idle JOBS OUT                who stood about in them (tools/lab/idle.py)
//!   screep-fight GAME compare JOBS FOLDER          holds them against the traces FOLDER/<line>.bin (tools/rust/trace.gd)
//!   screep-fight GAME ported                       the houses whose units are ported
//!   screep-fight GAME scripts                      one word for the scripts of a fight, but for the numbers read from them
//!   screep-fight GAME shop                         one word for the script of the shop, if it can be played
//!   screep-fight GAME numbers                      the numbers of the rules that are read from the scripts
//!   screep-fight port                              which port this was built from
use screep_sim::{data::Town, fight, godot, idle, trace, Data};
use serde_json::{json, Value};
use std::io::Write;
use std::sync::atomic::{AtomicUsize, Ordering};
use std::time::Instant;

fn jobs(path: &str) -> Result<Vec<Value>, String> {
    let text = std::fs::read_to_string(path).map_err(|e| format!("{path}: {e}"))?;
    text.lines().filter(|l| !l.is_empty()).map(|l| godot::json(l).map_err(|e| format!("{path}: {e}"))).collect()
}

/// Does `work` for every job on so many threads, and gives the answers in order.
fn spread<T: Send>(n: usize, threads: usize, work: impl Fn(usize) -> T + Sync) -> Vec<T> {
    let next = AtomicUsize::new(0);
    let mut out: Vec<(usize, T)> = std::thread::scope(|s| {
        let crew: Vec<_> = (0..threads)
            .map(|_| {
                s.spawn(|| {
                    let mut got = vec![];
                    loop {
                        let i = next.fetch_add(1, Ordering::Relaxed);
                        if i >= n {
                            return got;
                        }
                        got.push((i, work(i)));
                    }
                })
            })
            .collect();
        crew.into_iter().flat_map(|w| w.join().unwrap()).collect()
    });
    out.sort_by_key(|x| x.0);
    out.into_iter().map(|x| x.1).collect()
}

fn run(args: &[String]) -> Result<bool, String> {
    let usage = "screep-fight GAME fights JOBS OUT [threads] | compare JOBS FOLDER | ported";
    let arg = |i: usize| args.get(i).map(String::as_str).ok_or(usage);
    if arg(0)? == "port" {
        println!("{}", screep_sim::port());
        return Ok(true);
    }
    if arg(1)? == "scripts" {
        println!("{}", screep_sim::rules::scripts(arg(0)?)?);
        return Ok(true);
    }
    let data = Data::open(arg(0)?)?;
    let cores = std::thread::available_parallelism().map_or(1, |n| n.get());
    match arg(1)? {
        "shop" => {
            data.shop_ready()?;
            println!("{}", screep_sim::rules::shop_script(arg(0)?)?);
        }
        "numbers" => println!("{}", json!(data.rules.numbers())),
        "ported" => println!("{}", data.ported().join("\n")),
        "fights" => {
            let jobs = jobs(arg(2)?)?;
            let threads = args.get(4).map_or(Ok(cores), |n| n.parse().map_err(|_| usage))?.max(1);
            let began = Instant::now();
            let rows = spread(jobs.len(), threads, |i| {
                let began = Instant::now();
                let mut row = fight::answer(&data, &jobs[i]).unwrap_or_else(|why| json!({"error": why}));
                row["key"] = jobs[i]["key"].clone();
                row["ms"] = json!(began.elapsed().as_secs_f64() * 1000.0);
                row
            });
            let took = began.elapsed().as_secs_f64();
            let mut f = std::io::BufWriter::new(std::fs::File::create(arg(3)?).map_err(|e| e.to_string())?);
            for r in &rows {
                writeln!(f, "{r}").map_err(|e| e.to_string())?;
            }
            f.flush().map_err(|e| e.to_string())?;
            let bad = rows.iter().filter(|r| r.get("error").is_some()).count();
            println!("{} fights in {took:.3} s on {threads} threads, {bad} refused", rows.len() - bad);
        }
        "idle" => {
            // Who stood about in the fights of JOBS: tools/lab/idle.py.
            let jobs = jobs(arg(2)?)?;
            let rows = spread(jobs.len(), cores, |i| {
                let one = || -> Result<Value, String> { Ok(idle::watch(&data, &Town::read(&data, &jobs[i]["a"])?, &Town::read(&data, &jobs[i]["b"])?, fight::seed_of(&jobs[i])?)) };
                let mut row = one().unwrap_or_else(|why| json!({"error": why}));
                row["key"] = jobs[i]["key"].clone();
                row
            });
            let mut f = std::io::BufWriter::new(std::fs::File::create(arg(3)?).map_err(|e| e.to_string())?);
            for r in &rows {
                writeln!(f, "{r}").map_err(|e| e.to_string())?;
            }
            f.flush().map_err(|e| e.to_string())?;
        }
        "compare" => {
            let jobs = jobs(arg(2)?)?;
            let folder = arg(3)?;
            let got = spread(jobs.len(), cores, |i| {
                let bytes = std::fs::read(format!("{folder}/{i}.bin")).map_err(|e| e.to_string())?;
                trace::compare(&data, &jobs[i], &bytes)
            });
            let bad: Vec<_> = got.iter().enumerate().filter_map(|(i, r)| r.as_ref().err().map(|e| (i, e))).collect();
            for (i, why) in &bad {
                println!("fight {i}: {why}");
            }
            println!("{} of {} fights the same, {} numbers", got.len() - bad.len(), got.len(), got.iter().flatten().sum::<usize>());
            return Ok(bad.is_empty() && !got.is_empty());
        }
        _ => return Err(usage.into()),
    }
    Ok(true)
}

fn main() {
    let args: Vec<String> = std::env::args().skip(1).collect();
    match run(&args) {
        Ok(true) => {}
        Ok(false) => std::process::exit(1),
        Err(why) => {
            eprintln!("{why}");
            std::process::exit(2);
        }
    }
}
