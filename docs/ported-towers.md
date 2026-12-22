# Ported towers

> Written for the classic tower defense mode, which has been removed. Kept for reference; the files it names are gone.

Four towers whose mechanics and numbers come from another tower defense game's data, studied by decompiling it. Names, icons and colours are our own; only the mechanics and stat ratios carry over.

## Scaling

Their basic arrow tower (10 damage, 1 shot/s, 5.5 range) is mapped onto our level 1 blaster (18 damage, 2.5 shots/s, 2.3 tiles):

| | Factor |
|---|---|
| damage | ×1.8 |
| fire rate | ×2.5 (times ÷2.5) |
| range | ×0.418 |
| money | ×0.6 (a common tower costs 60, their arrow tower 100) |

Our levels 1/2/3 are their base tower and its first two upgrades. Prices are our own, set per tower in `sim/defs.gd`, not theirs.

## Towers

| Tower | Source | Group | Behaviour |
|---|---|---|---|
| volley | multi-arrow tower | primary | Fan of straight bolts aimed with lead. Each bolt stops at the first enemy (or the prop it was aimed at). 3 bolts 10° apart, then 4 bolts 8° apart with more range (fire rate trimmed to keep the damage per second), then 5 bolts 6° apart. Every bolt that lands shoves its enemy back along the path (0.15 / 0.18 / 0.22 tiles); bosses don't budge. |
| needle | crossbow | primary | Very fast, long-range straight bolts. Level 2 fires twin needles 3° apart (half damage each), level 3 doubles the fire rate and each needle pierces one extra enemy. Our sniper: range 4.0 / 4.4 / 4.8, the longest in the game, and it shoots the toughest enemy in reach instead of the front one. |
| arc | zap trap | magic | Hits the highest-hp enemy in range against a 2880 budget. That enemy is charged its hp clamped to 45..1080; the rest chains to enemies within 2.3 tiles of it, nearest first, each charged hp clamped to 36..180. Then it recharges. |
| mint | gold mine | support | No attack. Pays 12 coins every 12 s, then 18 every 12 s, then 18 every 7.2 s. Pays between waves too. |

## Our own choices (not from the source)

- **arc recharge 16 / 12 / 8 s.** Theirs is a single-use trap (it destroys itself on firing, and the card comes back after 40 s). Ours never dies, so the 40 s card cooldown ÷2.5 became the level 1 recharge, and higher levels recharge faster. Their merged form (a repeating tesla) works differently and was not used.
- **mint pays anywhere.** Theirs only produces on gold tiles.
- **Bolts ignore props** unless the tower was aiming at that prop.
- **Arc never targets props.**
