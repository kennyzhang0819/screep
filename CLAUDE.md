# Screep

Top-down 2D tower defense (bedroom, toy towers, nightmares from the closet). TypeScript + Vite + PixiJS. No engine, no image assets to start: levels and unit stats are JSON/TS data, art is procedural vector graphics.

- Original take, not a copy: no names, characters, art, sounds or level layouts from The Creeps!. Same genre and core idea only.
- `npm run check` on every change: typecheck plus a headless run of every level in `src/levels/`.
- `src/sim.ts` is the whole game state and a fixed 60 Hz tick. It must stay free of `pixi.js` and DOM so `scripts/check.ts` can run it in Node, and deterministic (seeded RNG, no `Math.random`, no wall-clock time).
- Rendering (`src/view.ts`) only reads sim state; input turns into sim commands (`build`, `upgrade`, `sell`, `target`). Never mutate sim state from the view.
- Towers, enemies and waves are data in `src/data/`; add a new kind there first.
- Feel/balance tunables live in `src/tuning.ts`. The user judges feel by playing; do not change the numbers without being asked.
- Screens must feel like a game, not a web page (no scroll, selection, context menu, drag, zoom). See `src/style.css` and `src/main.ts`.
- Comments: only where a dev would otherwise break something; one short plain line. Explanations go in docs/.
