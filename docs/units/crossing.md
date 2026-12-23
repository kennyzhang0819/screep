# Crossing rooms (design, not built)

Ground units are bound to the room they dropped in; flyers already go anywhere. Each pack gets its own way across the chain, modelled on its StarCraft faction, so moving an army between rooms is a pack identity rather than a free order.

| Pack | Faction | Way across | What it costs | When it's used |
|---|---|---|---|---|
| Humans | Terran | **Airlift**: a flying transport loads ground units and carries them to another room | the transport is a unit you roll or buy; it holds a set number of slots and flies at its own speed | prep (reposition), mid-wave (bail out a collapsing room) |
| Beasts | Zerg | **Creep and tunnels**: some beasts spread creep through their room; a beast standing on creep burrows and resurfaces on creep in another room | creep must be grown in both rooms first; the trip takes a few seconds underground | plan creep in prep, then shuffle beasts between creeped rooms freely |
| Plants | Protoss | **Root network**: a Heartwood (pylon) roots its room; a plant in a rooted room withers and **regrows** in another rooted room; a few plants also have a short **seed hop** (blink) | a Heartwood in both rooms; the plant is gone while it regrows (warp-in time) and arrives weak | build the network in prep; regrow reinforcements mid-wave |

## Humans: Airlift (Terran drop ships)

- Built since as the Hauler (6 slots) and Ambulance, Gazer and Seed Gate (4 each), all for light ground troops of their own pack only.
- Orders: right-click a ground unit of yours with the hauler selected to load it (or select ground units and right-click the hauler); right-click a spot in any room to fly there; **Unload** (E) drops everyone around it. Units inside can't be hurt and don't fight.
- Paths: a faster, lighter carrier; a heavier one that also heals what it carries.
- Hero version later (a gunship that also carries 2).

## Beasts: Creep and tunnels (Zerg creep / nydus)

- **Creep** is a ground layer per tile. A creep beast (working name **Brood Nest**, from the catalog) spreads it outward from where it stands, a tile every second or so, to a radius; a nurse bee can drop a creep tumor once in prep.
- On creep, beasts move 30% faster and regenerate a little more; other packs get nothing from it.
- **Tunnel** (a command every beast has while on creep): pick a creeped tile in another room; the beast burrows (can't be hit), travels for `distance / tunnel speed` seconds, and surfaces there. Big beasts are slower underground.
- Zombies don't clear creep; creep stays for the run, so it's a long-term investment.

## Plants: Root network (Protoss warp / pylon / blink)

- Plants are the third pack: rooted, patient and regrowing. Their **bark** is a shield on top of HP that regrows after a few seconds without being hit (Protoss shields).
- **Heartwood** 🌳 (the pylon): a plant structure-unit that roots in place. A room with a Heartwood is **rooted**.
- **Regrow** (a command any plant has in a rooted room): pick another rooted room; the plant withers away here and sprouts there over ~4 s (like a warp-in), arriving with half its bark. A plant can't regrow again for a while.
- **Seed hop** (Q, on a few plants such as a dandelion skirmisher): a short blink inside its room or through one hall into the next room, a few seconds' cooldown.
- Plants also bring the long-run growth gimmick if we want it later: a plant that survives a round grows a little.

## Plants roster sketch

The catalog's Protoss-like rows (zealot, stalker, sentry, immortal, archon, templar, carrier and so on, about 65 rows) move to `plants` and get plant names and art: e.g. zealot → **Thornblade** (a walking briar with blade leaves), stalker → **Bramble Stalker** (seed hop), sentry → **Bulb Warden** (a shield dome of leaves), immortal → **Ironbark** (big bark, takes less from big hits), templar → **Sporecaller** (spore storm), archon → **Elder Bloom** (a merged giant flower), carrier → **Pollen Mother** (a flyer launching seed drones), Heartwood (pylon).
