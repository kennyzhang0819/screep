//! The fight of a round in Rust, the same to the bit as sim/clash.gd (docs/rust.md).
pub mod auto;
pub mod blood;
pub mod body;
pub mod bonds;
pub mod bosses;
pub mod clash;
pub mod data;
pub mod fight;
pub mod fort;
pub mod godot;
pub mod casters;
pub mod idle;
pub mod kits;
pub mod land;
pub mod late;
pub mod paths;
pub mod plants;
pub mod player;
mod ranks;
pub mod rules;
pub mod shop;
pub mod side;
pub mod trace;
pub mod v2;
pub mod walk;
pub mod venom;
pub mod wild;
pub mod wrath;

/// The sources of the port, for a word that says which one a program was built from.
const SOURCES: &[&str] = &[
    include_str!("../Cargo.toml"),
    include_str!("../../Cargo.toml"),
    include_str!("../../Cargo.lock"),
    include_str!("auto.rs"),
    include_str!("blood.rs"),
    include_str!("body.rs"),
    include_str!("bonds.rs"),
    include_str!("casters.rs"),
    include_str!("clash.rs"),
    include_str!("data.rs"),
    include_str!("fight.rs"),
    include_str!("fort.rs"),
    include_str!("godot.rs"),
    include_str!("kits.rs"),
    include_str!("land.rs"),
    include_str!("late.rs"),
    include_str!("paths.rs"),
    include_str!("plants.rs"),
    include_str!("player.rs"),
    include_str!("ranks.rs"),
    include_str!("rules.rs"),
    include_str!("shop.rs"),
    include_str!("side.rs"),
    include_str!("trace.rs"),
    include_str!("v2.rs"),
    include_str!("walk.rs"),
    include_str!("venom.rs"),
    include_str!("wild.rs"),
    include_str!("wrath.rs"),
];

pub fn port() -> String {
    let all = SOURCES.iter().flat_map(|s| s.bytes()).filter(|b| *b != b'\r');
    format!("{:016x}", all.fold(0xcbf29ce484222325u64, |h, b| (h ^ b as u64).wrapping_mul(0x100000001b3)))
}

pub use clash::Clash;
pub use data::Data;
