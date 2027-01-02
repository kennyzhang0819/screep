# Motion, look and fonts of the HUD

What the HUD looks and feels like, after osu!lazer's menus: its ideas and timings, none of its assets. All in `view/`; the sim knows nothing of it.

## Rules

- **Hit areas stay still.** A click goes by the resting rectangle in `_hits`; what is drawn may rise, swell or fly in. Units that hop or try a plot do so only while they are drawn (`_drawing`).
- **Nobody waits.** A new screen takes clicks from its first frame, with the old one still sliding off over it. Ready, buying and rerolling take effect at once.
- **Quick:** 200 to 450 ms, fast first and slow at the end. What is pointed at springs past its place once.
- **At rest nothing is scaled,** or letters and pixel art would blur: boxes grow by their edges, contents swing only while the spring moves.
- **Interface motion** (Settings, Video): Reduced has short fades only. Multiply distances by `Motion.amount()`.

## Parts

- `view/motion.gd`: a spring for every key, solved exactly for the time that passed, so it is the same at any frame rate. `to(key, target, feel)`, `kick`, `put`, `speed`; `since(key, state)` and `lasting(key)` for how long ago something changed or came up; `pop`, `out`, `grow`, `hop` as easings. Each screen calls `Motion.frame(delta)`.
- `view/ui.gd`: `box` is the one shape all is made of, in whole UI pixels: an ink outline with stepped corners, a light and a dark edge, a hard shadow. `slab` is only its fill and `rim` only its outline. `button` and `press` move by themselves, by whole pixels, `card` is a card to pick, `drawer` what comes in from the right. `push`, `shift`, `swell`, `fade` move what is drawn until `pop`.
- `view/swap.gd`: the old screen slides off with a slanted, stepped blade at the seam, to the left when one goes on and to the right when one goes back. After a fight a picture of the screen does, for the land is another one.
- `view/rounds_hud.gd`: `fly` sends the two units for a new level from the plot that earned them to their frame beside the shop, with a trail of gold; they can be taken before they land. The one that is not bought falls out of the frame and fades.
- `view/rounds_view.gd`: `_seen` moves the land for the eye only (the canvas transform), `_drop` and `_hopping` the units of a house.

`tools/motion_shot.gd` films the title, the pages, the shop, a merge, the arrow, the menu and a fight frame by frame. `tests/motion_check.gd` holds the springs at 30 and 144 frames a second, that hit areas do not move, that clicks count during a swap, and that no text is cut off or lies over another in any font.

## Touch and the arrow

**One interface for mouse and finger.** Godot sends mouse events for all the first finger does (`device` is `DEVICE_ID_EMULATION`), and before the touch event itself. So screens act on mouse events alone, or a tap would count twice, and ask `view/hand.gd` what is different about a finger:

- **A browser sends a finger that moves twice**, first as a plain mouse (device 32) and then as a touch. `Hand` takes both for the finger while it is down; as a mouse, a drag up or down on the shop lifted the unit in place of scrolling. `slide` in `tests/touch_check.gd` sends both.
- Every screen hands its events to `Hand.take` first. True means a second finger is down or the system took the first away: let go of everything, do nothing, and zoom by `Hand.pinch` if there is one.
- A finger that is up is nowhere: `_mouse` goes to `Hand.AWAY`, so nothing stays lit.
- Tooltips wait for a long press (`Hand.tells`), which is no drag. The squares in the box of a unit are buttons: a tap opens one and it stays. A tap on what does nothing but tell (a hero, the box) shows it until the next touch.
- It may slip by `SLACK` and still tap, and miss a plot by `NEAR`.
- In a fight one finger moves the view and a double tap goes closer and back; two fingers do both, while building too.

**The shop scrolls** (`view/rounds_hud.gd`, "scrolling the shop"). A slot is as high as five fill the list with, however many there are; the head, Reroll and Ready stay. Where all fit there is no bar and no arrow.

- The wheel goes by a slot a notch, two fingers on a pad or a screen freely, and neither zooms the land while over the shop. One finger that goes up or down takes the list along, one that goes sideways lifts the unit. With a mouse there is the bar, and a drag on a slot always lifts.
- It glides without a bounce and comes to rest where it begins or ends with a whole slot. Two buttons beside its top, for a slot a press and more while they are held, are there only while there is more that way; the bar and a slot cut off at the edge say so too.
- **Here clicks go by what is seen, not by where it will be:** `slot_rect` moves with the list (`_shown`), and only what is inside `list_rect` can be pressed or pointed at. The panel is drawn over the rest.
- The list goes to a unit that flies in, to one picked by its key and to one that was cut off when it was clicked; back to the top with a reroll and a new round. What is bought leaves no hole, so the keys 1 to 9 count what is there.

**What each needs without a mouse**

| With a mouse or keys | With one finger |
|---|---|
| right click, freezes | Freeze, beside the shop, where Sell is for a unit of the land |
| pointing at something | a long press |
| Shift+click, buys and merges, or puts it at the front | a tap on the unit, one on the plot |
| a box round units, Ctrl or Shift+click | not needed: it only selects to read; a double tap takes all of a kind |
| wheel over the shop, its bar | a finger up or down on it |
| wheel, middle button | double tap and drag, or two fingers |
| Space | the pause button |
| admin panel | none |

**The arrow** (`view/arrow.gd`), after the one of Slay the Spire 2: chevrons along a curve, bigger towards a head. It only points: the tip is on the pointer or the target in the same frame, with no spring, pulse or swing in the tip, the bend or the head, and the outline of a plot that takes the unit stands still too. The pieces flow, and a new colour runs from the head to the tail. It is aimed anew in every frame; `let_go` runs it into what took the unit, or back home. All pieces are one texture in white and ink, made at the start, tinted and drawn in one call. With Interface motion on Reduced it just stands there.

| Grey | Green | Blue | Gold | Bright gold | Pink | Ice | Copper | Dull red |
|---|---|---|---|---|---|---|---|---|
| nothing | a free plot | two change places | a merge | a new level | whoever is there eats it | Freeze | Sell | not possible |

What is dragged **stays where it is**, and only the arrow moves, as in Slay the Spire. Going with the pointer, as in Super Auto Pets, was tried: it covers the very plot one is judging, stands double beside its own slot, and under a finger neither can be seen. Over a plot it fits on, the unit hops there to try it, and whoever it would change places with tries the other; with a finger they are held up over the fingertip (`RAISED`). What it merges with stays to be seen, with the label as it would be.

**Phones** (`view/fit.gd`): a screen less than `PHONE` points high has the low layout, `Ui.low`. There 44 points are about 58 HUD units (`Ui.thick()`, the least height of what is pressed) and letters are bigger, so there are only 480 to 540 units from top to bottom. It is the same layout, closer together; where a number differs it asks `Ui.low`. Windows of a computer never have it. `Ui.point` is how many units a point is. All in the box of a unit has the height of `Ui.BODY` there: its squares are as big as a thumb, the tags under them may take two lines and the statuses are beside the name (`_draw_short` in `view/card.gd`). The slots of the shop are at least 44 points high there, five of them fill the list, and more are scrolled to.

What is under a notch or a home bar is left free: every screen's `screen` is the safe part, and what fills the screen uses `Ui.whole(screen)`. The margins come from the system, in a browser from the page (`view/web.gd`, [web.md](web.md)); a test sets `Fit.given`.

`tests/touch_check.gd` (`-- part=shop`, `scroll`, `sizes`, `arrow`) does everything by touch events alone, on a big screen and a phone, and measures every button on three phones. `tests/motion_check.gd -- part=fonts phone=667x375` looks for text that is cut off there. To see one: `tools/rounds_shot.gd -- out.png build win=1334x750 phone=667x375`, and `notch=47,0,47,21`; `tools/motion_shot.gd` takes the same and has the scenes `arrow` and `taps`, and `stills` for a picture of every page.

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
