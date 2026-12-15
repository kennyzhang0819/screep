# Scope

## Pitch

A kid's bedroom, after lights out. Nightmares crawl out of the closet (later: under the bed, the vent, the toy chest) and walk a fixed path to the bed. If enough reach it, the kid wakes up and you lose. You defend with toys.

The hook, kept from the genre classic: **clutter**. Most of the floor starts covered in junk (laundry, block piles, books, boxes). You can't build on clutter. Towers can shoot it, and each piece drops money when it breaks. Every room is a puzzle of *what to clear first* so you can afford and place the towers the next wave needs.

Same idea, our own content: new name, rooms, toys, monsters, art and sound.

## Core loop

1. Room loads: path, clutter, starting money, wave list visible ahead of time.
2. Place towers on clear tiles; set a tower to target clutter or monsters.
3. Start the next wave when ready (early start = bonus money). Fast-forward ×2/×3.
4. Monsters that reach the bed cost lives (big ones cost more).
5. Clear all waves → 1–3 stars by lives left. Unlocks the next room.

## Content for v0.1 (one playable room)

**Towers** (3 upgrade levels each, sell for 70%):

| Toy | Role |
|---|---|
| Slingshot | cheap single-target, fast |
| Marble Mortar | slow splash, good on clutter piles |
| Bubble Wand | slows, no damage |
| Nightlight | aura; reveals and burns shadow monsters |
| Wind-up Robot | short range, high damage, blocks briefly |
| Piggy Bank | no attack, pays money each wave |

**Monsters:**

| Monster | Trait |
|---|---|
| Crawler | baseline |
| Skitter | fast, fragile |
| Shellback | armored; splash and robot do full damage |
| Shade | invisible unless in nightlight |
| Splitter | splits into two crawlers |
| Moth | flies straight over the path |
| Boogeyman (boss) | slow, huge HP, costs 5 lives |

**Room:** 1 room, 15 waves, ~40 clutter pieces in 4 sizes.

**UI:** build radial on tile tap, upgrade/sell panel, wave preview, speed toggle, pause, win/lose screens.

## Milestones

| | Goal | Done when |
|---|---|---|
| v0.1 | First room playable | Can win/lose room 1 on desktop and phone; `check` beats it with a scripted build |
| v0.2 | Campaign | 10 rooms, stars, save progress (localStorage), endless mode |
| v0.3 | Editor | Paint path/clutter/spawns, edit waves, playtest, export/import JSON (like oxare's editor) |
| v1.0 | Community | Share rooms by link, browse and vote (Supabase), sound and music pass |

## Tech

- **TypeScript + Vite + PixiJS 8** (2D WebGL). Same toolchain as oxare, swapping Three.js for Pixi since the game is flat top-down.
- **Sim/view split.** `sim.ts` is pure, deterministic, fixed 60 Hz tick. The view interpolates. This makes fast-forward trivial, enables replays, and lets `scripts/check.ts` play every level headlessly in Node.
- **Grid:** tile grid for building and clutter; monsters follow a spline through path waypoints.
- **Data-driven:** towers, monsters, waves, rooms as typed data; the editor writes the same JSON.
- **Art:** procedural vector shapes first (fast to iterate, crisp on any screen); swap in drawn sprites later if wanted.
- **Input:** pointer events, works the same for mouse and touch; landscape-first, playable portrait.
- **Hosting:** static build (GitHub Pages or Vercel).

## Not in scope (for now)

Multiplayer, monetization, native app builds, a story.

## Open questions

- Fixed path only, or rooms where towers can block and reroute (mazing)?
- Should towers be able to auto-target clutter, or is clearing always a manual click?
- Portrait-first for phones?
