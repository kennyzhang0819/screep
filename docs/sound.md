# Sounds of the interface

Short, soft and a little bonky, after osu!lazer and Super Auto Pets. Fights are silent, and there is no music yet.

```
python3 tools/sound/interface.py               # makes art/sound/ again, about ten seconds; fails if one is off
python3 tools/sound/interface.py listen look   # and build/sounds.wav, all in a row, with the times in build/sounds.txt, and spectrograms in build/sounds.png
godot --headless --path . -s tests/sound_check.gd
```

## How they are made

Every sound is a function in `tools/sound/interface.py` that works it out with numpy: mallets, wooden bars, small bells, drops and whooshes. There are no samples, so nothing has a licence. All that has a pitch is in C, so whatever sounds together fits. Change a function and run the script, never the files.

- **Equally loud:** the loudest 0.1 s of each is at -20 LKFS, weighed as ITU-R BS.1770 does. Peaks are at most -4 dBFS. How loud each is in the game is the first number in `view/sound.gd`.
- **Checked by the script:** loudness, peaks, silent ends, no direct current, at most 5% above 6 kHz, and what packing them costs.
- **Packed as QOA** (`tools/sound/qoa.py`), 44.1 kHz mono: 35 files, 277 KB. Godot plays that as it is.

## In the game

`view/sound.gd` is the one place: `Sound.play(name)`, on the Interface bus, with twelve players that are there from the start. Its table says for each how loud it is, how many play at once, how far apart they are, how much the pitch differs from one time to the next, and how many takes there are. `view/app.gd` opens it. Without that, and headless, `play` does nothing. The sim knows nothing of it.

| Sound | When | Called from |
|---|---|---|
| hover | a mouse comes over what can be pressed, never a finger | `Ui.over` |
| press, pick, back | a button, a card, a way back | `Sound.tap`, by the action (`TAPS`) |
| slide | one page goes and another is there | `swap.gd` |
| menu_in, menu_out | the pause menu and the settings | the setters of `menu` and `open` |
| step, switch | a slider, higher as it goes up; any other setting, pause, and the heart of the favorite | `settings_menu.gd`, `rounds_view.gd`, `Sound.tap` |
| lift | a unit is taken or selected, in the shop or on a plot | `rounds_view.gd`, as all below |
| place, swap | on a free plot, or back home; two change places | |
| buy, sell | copper goes, copper comes; a free unit has no buy | |
| reroll, freeze, thaw | | |
| refuse | whatever is not possible | `refuse` in `mission_hud.gd` |
| merge | one more in a house, higher with every one | `_sound_of` |
| level, level_top | a new level, and the highest | `_sound_of` |
| eat, gain | fed; trained, or grown with a new round | `_sound_of` |
| tier | a shop tier opens | `_tell_of_run` |
| ready, round_won, round_lost, round_draw, run_won, run_over | | |

A press sounds where the click is taken, not where the button is drawn: a quick tap may begin and end between two frames.

A new sound needs a function in the script, a line in the table and a call. The test names whichever is missing.

## In a browser

Godot hands the sounds to the browser as samples there, since one thread cannot mix without gaps. So they have no bus effects. A browser is silent until the first press and would then play at once what was asked for before, so `hover` waits for the first other sound.

Measured in Chromium, from the press to the start of the sound: 1 to 7 ms, and then what the browser itself takes (10 ms and the sound card). On a computer it is `audio/driver/output_latency` in `project.godot`, 10 ms instead of Godot's 15.
