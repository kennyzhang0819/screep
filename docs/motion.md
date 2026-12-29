# Motion, flat look and fonts of the HUD

What the HUD looks and feels like, after osu!lazer's menus: its ideas and timings, none of its assets. All in `view/`; the sim knows nothing of it.

## Rules

- **Hit areas stay still.** A click goes by the resting rectangle in `_hits`; what is drawn may lean, swell or fly in. Units that hop or trail the pointer do so only while they are drawn (`_drawing`).
- **Nobody waits.** A new screen takes clicks from its first frame, with the old one still sliding off over it. Ready, buying and rerolling take effect at once.
- **Quick:** 200 to 450 ms, fast first and slow at the end. What is pointed at springs past its place once.
- **At rest nothing is scaled,** or letters and pixel art would blur: boxes grow by their edges, contents swing only while the spring moves.
- **Interface motion** (Settings, Video): Reduced has short fades only. Multiply distances by `Motion.amount()`.

## Parts

- `view/motion.gd`: a spring for every key, solved exactly for the time that passed, so it is the same at any frame rate. `to(key, target, feel)`, `kick`, `put`, `speed`; `since(key, state)` and `lasting(key)` for how long ago something changed or came up; `pop`, `out`, `grow`, `hop` as easings. Each screen calls `Motion.frame(delta)`.
- `view/ui.gd`: `slab` is the one flat shape (a `StyleBoxFlat`: round corners, a rim, a lean). What can be pressed leans by `LEAN`; panels and slots do not. `button` and `press` move by themselves, `card` is a card to pick, `bands` the slanted bands that drift through what is loud, `drawer` what comes in from the right. `push`, `shift`, `swell`, `fade` move what is drawn until `pop`.
- `view/swap.gd`: the old screen slides off with a blade of three bands at the seam, to the left when one goes on and to the right when one goes back. After a fight a picture of the screen does, for the land is another one.
- `view/rounds_hud.gd`: `fly` sends a free unit from the plot that earned it to its slot in the shop, with a trail of gold; it can be taken before it lands.
- `view/rounds_view.gd`: `_seen` moves the land for the eye only (the canvas transform), `_drop` and `_hopping` the units of a house.

`tools/motion_shot.gd` films the title, the pages, the shop, a merge, the menu and a fight frame by frame. `tests/motion_check.gd` holds the springs at 30 and 144 frames a second, that hit areas do not move, that clicks count during a swap, and that no text is cut off or lies over another in any font.

## Fonts

Titles (`Ui.HEAD` and bigger) and numbers ("225/225", "Lv. 2": `Ui.is_number`) are always in the bitmap font, buttons and everything else in the one picked in Settings, Video, Font; `view/fonts.gd` has the list. Measure with `Ui.text_w` and `Ui.prose_w`, never by counting letters.

| Font | What it is like | Source | Licence |
|---|---|---|---|
| Baloo | round and friendly, still clear when small | npm `@fontsource/baloo-2` 6.0.1 | OFL 1.1 |
| Outfit | round geometry, calm | npm `@fontsource/outfit` 6.0.0 | OFL 1.1 |
| Kanit | broad and sporty | npm `@fontsource/kanit` 6.0.1 | OFL 1.1 |
| Barlow | condensed | npm `@fontsource/barlow-condensed` 6.0.1 | OFL 1.1 |
| Chakra | cut corners, nearest to the pixels | npm `@fontsource/chakra-petch` 6.0.1 | OFL 1.1 |
| Pixel (default) | the bitmap font of `view/font.gd`; sentences in the system font | our own | |

The files in `art/fonts/` are the latin subsets in weights 500 (sentences) and 600 (labels), turned from WOFF2 into TTF with fonttools and otherwise untouched, each with its licence beside it. The folder is under a `.gdignore` and read as bytes: pack it when exporting.
