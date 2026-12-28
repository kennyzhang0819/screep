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
    "rounds_defs" MERGE = 3.0;
    "rounds_defs" DEEP = 2.2;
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
    "squad_defs" CHARGE_TIME = 0.7;
    "squad_defs" CHARGE_STAY = 1.2;
    "squad_defs" PICK = 1.5;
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
    "squad" OWN_BURN = 0.5;
    "squad" TURRET_SNAP = 1.6;
    "squad" TURRET_R = 0.45;
    "squad" STONE_R = 0.32;
    "mission_defs" SPOTTED = 2.5;
    "mission_auto" BEHIND = 2.5;
    "mission_auto" PACK_UP = 2.5;
    "mission_auto" HOP_AT = 0.5;
    "mission_auto" LEAST = 3.0;
    "kit_humans" VOLLEY_GAP = 0.09;
    "kit_humans" TOSS_SPEED = 8.0;
    "kit_humans" YAMATO_SPEED = 24.0;
    "kit_humans" YAMATO_SEEK = 3.0;
    "kit_beasts" LOOK = 3.0;
    "kit_beasts" WAIT = 1.0;
    "kit_beasts" WANDER = 10.0;
    "kit_beasts" HEALTHY = 0.6;
    "kit_plants" TRIP = 0.2;
    "kit_plants" PERCH = 1.0;
    "mission" LOOKS = 8.0;
    "mission" NEAR_ENOUGH = 0.36;
    "mission" STRETCH = 16.0;
    "mission" IDS = 1000000.0;
    "mission_auto" THINK = 10.0;
}

pub const WINDUP_MELEE: f64 = 0.12;
pub const WINDUP_RANGED: f64 = 0.1;
pub const GATHER_APART: f64 = 1.3;
pub const ROLL_JAM: f64 = 0.5;
pub const REST_LOW: f64 = 0.35;
pub const REST_HIGH: f64 = 0.9;
pub const WINDUP_LOB: f64 = 0.2;
pub const ENERGY_MAX: f64 = 100.0;
pub const ENERGY_START: f64 = 75.0;
pub const ENERGY_REGEN: f64 = 4.0;
pub const AUTO_CROWD: usize = 3;
pub const AUTO_HURT: f64 = 0.7;
pub const GUN_HP: f64 = 200.0;
pub const GUN_DMG: f64 = 13.0;
pub const GUN_RATE: f64 = 2.5;
pub const GUN_RANGE: f64 = 6.0;
pub const BOUNCE_RANGE: f64 = 3.0;
pub const BOUNCE_KEEP: f64 = 0.6;

/// Those that are entries of a dictionary there.
pub const MORE: &[(&str, &str, f64)] = &[
    ("squad_defs", "WINDUP.melee", WINDUP_MELEE),
    ("squad_defs", "WINDUP.ranged", WINDUP_RANGED),
    ("mission_auto", "APART", GATHER_APART),
    ("kit_beasts", "JAM", ROLL_JAM),
    ("squad_defs", "WINDUP.lob", WINDUP_LOB),
    ("mission_auto", "REST.low", REST_LOW),
    ("mission_auto", "REST.high", REST_HIGH),
    ("squad_defs", "ENERGY.max", ENERGY_MAX),
    ("squad_defs", "ENERGY.start", ENERGY_START),
    ("squad_defs", "ENERGY.regen", ENERGY_REGEN),
    ("squad_defs", "AUTO.crowd", AUTO_CROWD as f64),
    ("squad_defs", "AUTO.hurt", AUTO_HURT),
    ("squad_defs", "TURRETS.autogun.hp", GUN_HP),
    ("squad_defs", "TURRETS.autogun.dmg", GUN_DMG),
    ("squad_defs", "TURRETS.autogun.rate", GUN_RATE),
    ("squad_defs", "TURRETS.autogun.range", GUN_RANGE),
    ("squad_defs", "BOUNCE.range", BOUNCE_RANGE),
    ("squad_defs", "BOUNCE.keep", BOUNCE_KEEP),
    ("squad_defs", "TICK_HZ", TICK_HZ as f64),
];
