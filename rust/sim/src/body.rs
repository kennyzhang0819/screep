//! What there is on the land: bodies, the other side's as one has them, shots and zones.
use crate::data::{Gun, Kind};
use crate::v2::V2;

/// Nobody, as an id.
pub const NONE: i64 = -1;

#[derive(Clone, Copy, PartialEq, Debug)]
pub enum Order {
    Stop,
    March, // attack_move
    Move,
    Hold,
    Attack,
}

impl Order {
    /// Its name in the scripts.
    pub fn name(self) -> &'static str {
        match self {
            Order::Stop => "stop",
            Order::March => "attack_move",
            Order::Move => "move",
            Order::Hold => "hold",
            Order::Attack => "attack",
        }
    }
}

#[derive(Clone, Debug)]
pub struct Path {
    pub pts: Vec<V2>,
    pub i: usize,
    pub until: i64,
    pub to: V2,      // where he meant to go
    pub hunts: bool, // or to whoever he can hit
}

#[derive(Clone, Debug)]
pub struct Trail {
    pub to: V2,
    pub pts: Vec<V2>,
    pub i: usize,
    pub seen: i64,
}

#[derive(Clone, Debug)]
pub struct Drone {
    pub pos: V2,
    pub target: i64,
    pub cd: f64,
    pub aim: f64,
    pub life: f64,
}

/// A unit of ours, or a gun or a stone one of them has set down. Its place in `Side::all` never changes, and gives its id.
#[derive(Clone, Debug)]
pub struct Body {
    pub id: i64,
    pub kind: usize,
    pub unit: bool,  // has a rank, as the scripts say
    pub there: bool, // in _ids
    pub rank: i64,
    pub plot: i64,
    pub pos: V2,
    pub was: V2,
    pub last: V2,
    pub trod: V2,
    pub mark: V2,
    pub hp: f64,
    pub max_hp: f64,
    pub cd: f64,
    pub ab: f64,
    pub energy: f64,
    pub aim: f64,
    pub face: f64,
    pub firing: bool,
    pub walking: bool,
    pub air: bool,
    pub target: i64,
    pub stuck: f64,
    pub still: f64,
    pub push: f64,
    pub wind: f64,
    pub bark: f64,
    pub max_bark: f64,
    pub bark_t: f64,
    pub lock: f64,
    pub locked: i64,
    pub order: Order,
    pub order_at: V2,
    pub order_target: i64,
    pub queue: Vec<V2>, // where it goes on to after that, as orders to march
    pub sore: i64,  // the tick it was last hurt, -1 for never
    pub power: f64, // rank_power
    pub bulk: f64,  // of it: how many of its house it stands for
    pub more: Option<f64>, // boon.dmg
    pub quick: Option<f64>, // boon.rate
    pub grown: crate::data::Gain,
    pub links: Vec<i64>, // others of its kind that quicken it
    pub linked: f64,
    pub ember: i64, // whom it has marked: -1 nobody, -2 it never looked
    pub court: i64,
    pub fed: i64, // the tick it last took a life at, -1 for never
    pub lives: i64,
    pub taunt_cd: f64,
    pub moded: bool,
    pub mode_to: bool,
    pub shift: f64,
    pub aura_dmg: f64,
    pub aura_rate: f64,
    pub aura_armor: f64,
    pub aura_cut: f64,
    pub aura_charge: f64,
    pub aura_speed: f64,
    pub aura_heal: f64,
    pub stim: f64,
    pub dash: f64,
    pub dash_cd: f64,
    pub out: f64,
    pub ward: f64,
    pub ward_t: f64,
    pub ward_cd: f64,
    pub lay_cd: f64,
    pub veil: f64,
    pub heat: f64,
    pub beam: i64,
    pub heal_by: i64,
    pub heal_tick: i64,
    pub mend_by: i64,
    pub mend_until: i64,
    pub expires: Option<f64>,
    pub sown: i64,
    pub raised: bool,
    pub relit: bool,
    pub limb: Option<(usize, V2)>, // whose part it is, and where on him
    pub gone: bool,
    pub idle: f64,
    pub holding: i64,
    pub hold_t: f64,
    pub aligned: Option<f64>,
    pub cloaked: bool,
    pub rest: f64,
    pub rest_hp: Option<f64>,
    pub toss_cd: f64,
    pub roll_wait: f64,
    pub jam: f64,
    pub rolled: Option<V2>,
    pub sip: f64,
    pub firm: f64,
    pub behind: f64,
    pub waits: Vec<f64>, // cooldowns of its abilities but the first
    pub busy_to: i64,    // the tick until which a cast keeps it
    pub urge: i64,       // looks at which it had something to cast at, but nothing worth it
    pub sham: Option<f64>, // a mirage, and how much harder it is hit
    pub seen: Option<f64>, // seconds in which it cannot hide
    pub copied_to: i64,
    pub warm: f64, // seconds an egg has lain in the fight
    pub reel: Option<crate::fort::Reel>, // the cable he flies along
    pub reeled: bool, // his order is to hang on to it
    pub venom: f64, // stacks of poison
    pub wild: f64, // seconds a War Cry lasts
    pub curse: i64, // how many of those who curse it has killed
    pub frost: f64, // stacks
    pub renewed: bool, // it has filled the shields of all of its side
    pub ablaze: f64, // seconds it burns for still
    pub frost_at: i64, // the tick from which the next can come
    pub raged: f64, // how much harder he hits for what he has lost
    pub stood: i64, // the last tick nothing hurts one who has fallen
    pub reaped: i64, // how many poisoned it is quicker for
    pub knot: crate::bonds::Tie, // who is hurt with it
    pub dew_cd: f64,
    pub lit: bool, // it hits harder for its shield
    pub jolt_at: i64, // the tick from which it can shock again
    pub ate: i64, // of the dead, as often as it gained by it
    pub holds: Option<usize>, // who is in it, of those of its kind (egg_of)
    pub risen: i64, // steps it has got stronger in this fight
    pub rise_t: i64, // ticks since the last
    pub rise_hp: f64,
    pub lay_t: Option<f64>, // seconds since it laid the last
    pub laid: i64,
    pub call_t: Option<f64>, // seconds since it called something down
    pub fed_by: i64, // the repair post that heals it, and when
    pub fed_tick: i64,
    pub served: i64, // the tick until which a repair post is at work
    pub scraps: i64,
    pub sewn: i64,
    pub size: f64,
    pub tough: f64, // boon.hp
    pub eaten: bool,
    pub murk: f64, // the share of a hit that a dark cloud keeps from it
    pub murk_until: i64,
    pub drain: f64, // energy a second that what it holds takes
    pub drones: Option<Vec<Drone>>,
    pub drone_t: f64,
    pub life: f64,  // of a gun or a stone
    pub max_life: f64,
    pub owner: i64, // whose gun it is
    pub maker: usize, // the kind that set it down
    pub haste: f64,   // of a gun
    pub hasty: i64,   // the last tick somebody drove it on
    pub cargo: Vec<usize>, // who rides in it, by their places in Side::all
    pub rides: i64,   // the bus it rides in
    pub best: f64,
    pub since: f64,
    pub left: f64,
    pub returning: bool,
    pub path: Option<Path>, // round those who stand in his way
    pub trail: Option<Trail>,
    pub tries: i64, // ways looked for in vain
    pub slips: i64, // the tick until which it slips through between its own
    pub shut: i64, // the tick until which it looks for no other way
}

impl Body {
    /// Standing idle at `at`: _rest, as a new order.
    pub fn stand(&mut self, at: V2) {
        self.command(Order::Stop, at, NONE);
    }

    pub fn command(&mut self, order: Order, at: V2, target: i64) {
        self.order = order;
        self.order_at = at;
        self.order_target = target;
        self.reeled = false;
    }

    /// _next_order.
    pub fn rest(&mut self) {
        self.stuck = 0.0;
        self.best = f64::INFINITY;
        self.since = 0.0;
        if self.queue.is_empty() {
            self.stand(self.pos);
        } else {
            let at = self.queue.remove(0);
            self.command(Order::March, at, NONE);
        }
    }
}

/// One of the other side's bodies as this side has it, and what this side has done to it.
#[derive(Clone, Debug, Default)]
pub struct Shade {
    pub exists: bool,
    pub known: bool, // in _ids: not gone
    pub dim: bool, // has stealth, and we do not detect it
    pub kind: usize,
    pub pos: V2,
    pub seen_at: V2,
    pub was: V2,
    pub hp: f64,
    pub max_hp: f64,
    pub aim: f64,
    pub target: i64,
    pub biting: bool,
    pub stun: f64,
    pub slow: f64,
    pub slow_t: f64,
    pub lift: Option<f64>,
    pub pin: Option<f64>,
    pub stasis: Option<f64>,
    pub expose: f64,
    pub expose_t: Option<f64>,
    pub sear: f64,
    pub sear_t: f64,
    pub jam: Option<f64>,
    pub blind: Option<f64>,
    pub blind_to: f64,
    pub rend: f64,
    pub rend_t: Option<f64>,
    pub spotted: Option<f64>,
    pub fetched: Option<f64>,
    pub fear: Option<f64>,
    pub taunt: i64,
    pub taunt_t: f64,
    pub fused: bool, // a bomb sticks to it
    pub hauled: i64, // the last tick somebody dragged it
    pub hush: i64, // the tick until which it cannot attack
    pub doze: Option<f64>, // seconds it sleeps, unless it is hit
}

impl Shade {
    pub fn lifted(&self) -> bool {
        self.lift.unwrap_or(0.0) > 0.0
    }
    pub fn jammed(&self) -> bool {
        self.jam.unwrap_or(0.0) > 0.0
    }
    pub fn dozes(&self) -> bool {
        self.doze.unwrap_or(0.0) > 0.0
    }
    /// Whether whoever is under it can neither act nor cast.
    pub fn helpless(&self) -> bool {
        self.exists && (self.stun > 0.0 || self.lifted() || self.jammed() || self.dozes())
    }
    pub fn pinned(&self) -> bool {
        self.pin.unwrap_or(0.0) > 0.0
    }
}

#[derive(Clone, Copy, PartialEq, Debug)]
pub enum Flies {
    Plain,
    Toss(f64), // how far it throws
    Yamato,
}

#[derive(Clone, Debug)]
pub struct Shot {
    pub kind: usize,
    /// The stats it was fired with, if they matter where it lands.
    pub edge: Option<usize>,
    pub flies: Flies,
    pub lob: bool,
    pub splash: f64,
    pub pos: V2,
    pub from: V2,
    pub to: V2,
    pub target: i64,
    pub by: i64,
    pub dmg: f64,
    pub t: f64,
    pub flight: f64,
    pub bounce: i64,
    pub hop: bool,
    pub sham: bool,
    pub venom: f64,
    pub been: Vec<i64>,
}

#[derive(Clone, Copy, PartialEq, Debug)]
pub enum Does {
    Burn, // napalm
    Storm,
    Fungus,
    Ball, // nova_ball
    Trap, // stasis
    Warp, // timewarp
    Yamato,
    Leash,
    Deadeye,
    Blackout,
    Corrode,
    Haze,
    Cling,
    Murk,
    Hush,
    Gourd,
    Oil,
    Shell, // an egg opens
    Clutch, // one is laid
    Pod, // a building comes down
    Blast, // goes off when its time is up
    Mine,
    Fuse, // a bomb on an enemy
}

#[derive(Clone, Debug)]
pub struct Zone {
    pub does: Does,
    pub name: String,
    pub serial: i64, // no two of a side have the same
    pub pos: V2,
    pub from: V2,
    pub to: V2,
    pub radius: f64,
    pub dmg: f64,
    pub venom: f64,
    pub dps: f64,
    pub edge: (f64, (f64, f64)), // damage and bonus, for D.edge
    pub t: f64,
    pub time: f64,
    pub stun: f64,
    pub slow: f64,
    pub speed: f64,
    pub arm: f64,
    pub armed: bool,
    pub low: bool,
    pub spell: bool, // from an ability: all of it counts
    pub owner: i64,
    pub target: i64,
    pub energy: f64,
    pub armor: f64,
    pub lasts: f64,
    pub least: f64,
    pub far: f64,
    pub way: f64,
    pub gone: f64,
    pub fly: f64, // seconds a jug of oil is still in the air
    pub span: f64, // and was in all
    pub burn: f64,
    pub wade: f64,
    pub free: bool, // a leash that nobody holds
    pub lit: bool,
    pub body: usize, // whose own body waits over there
    pub gun: Option<Gun>, // what comes down
}

impl Zone {
    pub fn new(does: Does, name: &str, pos: V2, radius: f64, t: f64) -> Zone {
        Zone {
            does,
            name: name.into(),
            serial: 0,
            pos,
            from: pos,
            to: pos,
            radius,
            dmg: 0.0,
            venom: 0.0,
            dps: 0.0,
            edge: (0.0, (0.0, 0.0)),
            t,
            time: t,
            stun: 0.0,
            slow: 0.0,
            speed: 0.0,
            arm: 0.0,
            armed: false,
            low: false,
            spell: false,
            owner: NONE,
            target: NONE,
            energy: 0.0,
            armor: 0.0,
            lasts: 0.0,
            least: 0.0,
            far: 0.0,
            way: 0.0,
            gone: 0.0,
            fly: 0.0,
            span: 0.0,
            burn: 0.0,
            wade: 0.0,
            free: false,
            lit: false,
            body: 0,
            gun: None,
        }
    }
}

/// A shell of the Stoker's, about to get up again.
#[derive(Clone, Debug)]
pub struct Husk {
    pub kind: usize,
    pub pos: V2,
    pub face: f64,
    pub rank: i64,
    pub bulk: f64,
    pub grown: crate::data::Gain,
    pub t: f64,
    pub time: f64,
    pub wave: bool,
    pub hp: Option<f64>,
    pub twin: Option<usize>, // who has to live for him to get up
    pub life: Option<f64>, // seconds he is there for then
}

/// One who slept, on his way up.
#[derive(Clone, Debug)]
pub struct Riser {
    pub body: usize,
    pub pos: V2,
    pub t: f64,
}

#[derive(Clone, Debug)]
pub enum Val {
    Id(i64),
    Num(f64),
    At(V2),
    Kind(usize),
    Word(String),
    Flag(bool),
    Places(Vec<V2>),
    Ids(Vec<i64>),
}

/// What happened, for whoever draws it, worded as the scripts do.
#[derive(Clone, Debug)]
pub struct Event {
    pub what: &'static str,
    pub with: Vec<(&'static str, Val)>,
}

/// D.stats(u.kind, u.moded) as a place in the kinds.
pub fn stats_of(kinds: &[Kind], u: &Body) -> usize {
    if u.sham.is_some() {
        kinds[u.kind].sham
    } else if u.moded {
        kinds[u.kind].mode.as_ref().map_or(u.kind, |m| m.kind)
    } else {
        u.kind
    }
}
