# Roster design: one niche per tower, one question per enemy

A proposal. Built so far: laser ramp, needle sniper, volley knockback. The arc and pulse reworks only matter against armoured and capped enemies, so they ship with those in step 2. Mechanics are inspired by Minimalist TD (MTD) code in `../mtd-study`; names, art and numbers are our own.

**Rule.** Every enemy asks the player one question. Every tower answers exactly one of those questions better than any other tower. If two towers answer the same question, one gets reworked or cut.

## The questions

| # | Question | Enemy that asks it | Answered by |
|---|---|---|---|
| 1 | Can you kill a crowd? | swarm | cannon |
| 2 | Can you kill one huge thing? | boss | laser |
| 3 | Can you hit it at all? | phantom | seer (new) |
| 4 | Can you get past armour? | shellback | arc |
| 5 | Can you deal with a hit cap? | jelly | pulse |
| 6 | Can you catch something fast? | hopper | freezer |
| 7 | Can you kill the healer first? | bee | needle |
| 8 | Can you hold the line at a choke? | (crowds and runners) | volley, snare (new) |
| 9 | Can you afford it? | (every wave) | mint, vault (new) |
| 10 | Can you make your towers better? | (late waves) | beacon (new) |

## Towers

### Existing, kept as they are
- **blaster** (Primary): cheap, accurate, fires often. The early-game workhorse that is never the best answer to anything, but never useless.
- **cannon** (Heavy): lobbed splash shell for crowds. Answers 1.
- **freezer** (Magic): slow aura. Answers 6.
- **mint** (Support): steady income. Answers 9.

### Existing, reworked so they stop overlapping
- **needle** (Primary), the *sniper*: longest range in the game. Targets the most dangerous enemy in reach (healers, then highest hp) instead of the first. Shots skip phantom form only if revealed. Answers 7. *Today it's just a faster blaster.*
- **volley** (Primary), the *shotgun*: short range, the fan of bolts **knocks enemies back** along the path. Answers 8: it buys time at a corner. *Today it overlaps with the blaster.* (MTD's spray towers and wind towers.)
- **laser** (Heavy), the *boss melter*: damage **ramps up the longer it holds one target** (x1 to x4 over 3 s), and resets when it switches. Bad against crowds, the best against one big enemy. Answers 2. (MTD's hero tower ramps the same way.)
- **pulse** (Magic), the *grinder*: ticks damage on everything close by. Tick damage ignores per-hit caps. Answers 5. *Today it overlaps with the cannon on crowds; the cap enemy gives it its own job.*
- **arc** (Magic), the *armour breaker*: one huge strike that chains. A strike also **strips armour** from everything it touches for 5 s. Answers 4. (MTD's zap trap.)

### New
- **seer** 🔮 (Magic): no damage. Reveals phantoms in range so every tower can hit them, and marks revealed enemies to take +15% damage. Answers 3. (MTD's witch tower.)
- **snare** 🪤 (Heavy): the only tower that goes **on the path**. It bites whatever walks over it, then has to reset; it breaks after N bites, and you rebuy it. Answers 8 for leaks. (MTD's booby trap.)
- **vault** 🏦 (Support): banks interest: +5% of your unspent coins each wave, capped. Rewards saving, where mint rewards building early. Answers 9 in a different way. *The vault prop would need a new emoji.*
- **beacon** 🗼 (Support): no attack. Towers next to it fire 25% faster. Placing it is a puzzle about clustering. Answers 10. (MTD's coffee and damage amplifier.)

Not proposed, because they would overlap: a mortar or meteor tower (overlaps cannon and needle), a damage-over-time burn tower (overlaps pulse), walls (our enemies don't attack towers).

## Enemies

All bugs, top-down emoji like now. Each new one is a rule added to the sim, not just bigger numbers.

| Enemy | Emoji | Rule | Hard for | Easy for | From MTD |
|---|---|---|---|---|---|
| basic | 🐞 | none | | | square |
| fast | 🪳 | quick, low hp | cannon | freezer | diamond |
| tank | 🪲 | lots of hp | blaster | laser | hexagon |
| boss | 🦂 | huge hp, costs 5 lives | everything | laser | boss shapes |
| **swarm** | 🦟 | tiny, comes in packs of 20+ | single-target towers | cannon, pulse | small shapes |
| **shellback** | 🐌 | flat armour: each hit loses N damage | blaster, volley, pulse | cannon, arc (strips armour) | elliptic |
| **jelly** | 🪼 | each hit capped at N damage | cannon, arc, laser | pulse ticks, blaster | droplet |
| **phantom** | 🪰 | can't be targeted until a seer reveals it | everything without a seer | seer, then anything | cloud |
| **hopper** | 🦗 | every few seconds it leaps a tile forward | slow single shots | freezer (frozen hoppers can't leap) | pointer |
| **bee** | 🐝 | heals nearby enemies every 2 s | slow killers | needle (targets it first) | moon |
| **brood** | 🕷️ | splits into 4 small spiders when it dies | single-target towers | cannon | quadrangle/triangle |
| **queen** (boss) | 🐜 | sheds an ant every time it's hit | fast-firing towers | laser, arc | star boss |

Both of the last two punish a different kind of tower, so waves can mix them to force a balanced build.

## Build order (suggested)

1. **Reworks first**: laser ramp, needle targeting, volley knockback, arc armour strip. They give the existing nine towers clear jobs and need only the existing enemies to test.
2. **Enemies with simple rules**: swarm, shellback, jelly, brood. With these, every existing tower has a wave where it shines.
3. **New towers**: snare (path placement), seer with phantom (they come as a pair), beacon, vault.
4. **The rest**: hopper, bee, queen.

Each step comes with a wave mix in `switchback.json` that needs the new answer, a check in `tests/check.gd` for each new rule, and a bot that still wins (or a note saying it no longer does).
