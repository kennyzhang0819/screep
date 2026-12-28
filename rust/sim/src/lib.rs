//! The fight of a round in Rust, the same to the bit as sim/clash.gd (docs/rust.md).
pub mod auto;
pub mod body;
pub mod clash;
pub mod data;
pub mod fight;
pub mod godot;
pub mod kits;
pub mod land;
pub mod rules;
pub mod side;
pub mod trace;
pub mod v2;
pub mod walk;

pub use clash::Clash;
pub use data::Data;
