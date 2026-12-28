//! Numbers of the rules that are constants in GDScript. tests/rust_check.gd compares every one with its original.

pub const TICK_HZ: i64 = 30;
pub const DT: f64 = 1.0 / TICK_HZ as f64;

macro_rules! numbers {
    ($($file:literal $name:ident = $value:expr;)*) => {
        $(pub const $name: f64 = $value;)*
        /// Every number with the script it comes from.
        pub const ALL: &[(&str, &str, f64)] = &[$(($file, stringify!($name), $value)),*];
    };
}

numbers! {
    "rounds_defs" FIGHT = 60.0;
    "rounds_defs" CLEARING = 45.0;
    "rounds_defs" COLS = 4.0;
    "rounds_defs" ROWS = 4.0;
    "rounds_defs" LEVELS = 3.0;
    "rounds_defs" LEVEL_UNITS = 2.0;
    "rounds_defs" LEVEL_MULT = 1.6;
    "rounds_defs" PLOT = 4.0;
    "rounds_defs" EDGE = 8.0;
    "rounds_defs" MIDDLE = 9.5;
    "rounds_defs" SCAN = 5.0;
    "rounds_defs" DUG = 6.0;
    "rounds_defs" VERSION = 10.0;
    "clash_side" APART = 1.3;
    "squad_defs" ALLY_POWER = 1.3;
    "squad_defs" TURN = 17.4;
    "squad_defs" SETTLE = 1.0;
    "squad_defs" SEPARATE = 0.5;
    "squad_defs" PUSH_SPEED = 1.0;
    "squad_defs" WALL_R = 0.48;
    "squad_defs" GIVE_UP = 0.6;
    "squad_defs" JAM = 4.0;
    "squad_defs" BARK_RATE = 0.1;
    "squad_defs" BARK_DELAY = 3.0;
    "squad" SLOP = 0.04;
    "squad" STRIDE = 0.2;
    "squad" ROUND_STEPS = 120.0;
    "squad" HUG = 0.03;
    "squad" SOLID_SLOP = 0.06;
    "squad" ASIDE = 0.25;
    "squad" SHOT_SPEED = 14.0;
    "mission" LOOKS = 8.0;
    "mission" NEAR_ENOUGH = 0.36;
    "mission" STRETCH = 16.0;
    "mission" IDS = 1000000.0;
    "mission_auto" THINK = 10.0;
}

pub const WINDUP_MELEE: f64 = 0.12;
pub const WINDUP_RANGED: f64 = 0.1;
pub const BOUNCE_RANGE: f64 = 3.0;
pub const BOUNCE_KEEP: f64 = 0.6;

/// Those that are entries of a dictionary there.
pub const MORE: &[(&str, &str, f64)] = &[
    ("squad_defs", "WINDUP.melee", WINDUP_MELEE),
    ("squad_defs", "WINDUP.ranged", WINDUP_RANGED),
    ("squad_defs", "BOUNCE.range", BOUNCE_RANGE),
    ("squad_defs", "BOUNCE.keep", BOUNCE_KEEP),
    ("squad_defs", "TICK_HZ", TICK_HZ as f64),
];
