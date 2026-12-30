# Sounds of the interface

Two, and a duller one for what is not possible. A first set, a tune for everything that happens, was made and thrown out: too cute, and not real enough. So whatever is more than a click or some air waits for recorded sounds (below). No fights, no music yet.

| Sound | When | Called from |
|---|---|---|
| click | a button, a card, a tab, a switch, the way back; a slider as it is let go, so that one hears what one set | `Sound.tap`, by the action; `settings_menu.gd` for the slider; `rounds_view.gd` for Ready, Reroll and pause, which have keys |
| dull | whatever is not possible, in place of the click | `refuse` in `mission_hud.gd` |
| whoosh | a page goes, the pause menu or the settings come or go, the camera leaves for the fight | `swap.gd`, the setters of `menu` and `open`, `_go` in `rounds_view.gd` |

```
python3 tools/sound/interface.py               # makes art/sound/ again; fails if one is off
python3 tools/sound/interface.py listen look   # and build/sounds.wav, with the times in build/sounds.txt, and spectrograms in build/sounds.png
godot --headless --path . -s tests/sound_check.gd
```

## How they are made

Worked out in `tools/sound/interface.py` with numpy, without tones. A click is a burst of noise of a millisecond through a small body that fades within a few waves, and a softer one as the key comes back. A whoosh is noise through a wide band that opens and closes, swells slowly and falls faster. Change a function and run the script, never the files.

- **Equally loud:** the loudest 0.1 s of each is at -26 LKFS, weighed as ITU-R BS.1770 does, with peaks of at most -4 dBFS. How loud each is in the game is the first number in `view/sound.gd`.
- **Checked by the script:** that, silent ends, no direct current, at most 5% above 6 kHz, at most 35% within a sixth of an octave (more is a tone), and what packing costs.
- **Packed as QOA** (`tools/sound/qoa.py`), 44.1 kHz mono: 8 files, 20 KB. Godot plays that as it is.

## In the game

`view/sound.gd` is the one place: `Sound.play(name)`, on the Interface bus, with players that are there from the start. Its table says for each how loud it is, how many play at once, how far apart they are, how much the pitch differs from one time to the next, and how many takes there are. `view/app.gd` opens it. Without that, and headless, `play` does nothing. The sim knows nothing of it.

A press sounds where the click is taken, not where the button is drawn: a quick tap may begin and end between two frames. Every action clicks by itself but those in `NO_BUTTON`.

In a browser Godot hands the sounds over as samples, since one thread cannot mix without gaps. So they have no bus effects. Measured in Chromium, a sound starts 1 to 7 ms after the press, plus what the browser takes (10 ms and the sound card). On a computer it is `audio/driver/output_latency` in `project.godot`, 10 ms instead of Godot's 15.

## What waits for recorded sounds

All in `view/rounds_view.gd`, each a `Sound.play("name")` at the place that is named:

| Moment | Where the call goes | Seconds, about |
|---|---|---|
| a unit is taken | the end of `_left_down`, if `carry` has no `tap` | 0.1 |
| it is put on a plot, bought or moved; back where it was | `place` in `_tell_of_run`; `_put_down`, where nothing merged; the end of `_sent` | 0.2 |
| two change places | `_put_down`, if `moved` has two | 0.3 |
| copper goes, copper comes | after `run.buy`, unless it was free; after `run.sell` | 0.2, 0.4 |
| Reroll | `act` | 0.4 |
| Freeze, Unfreeze | after `run.freeze` | 0.5 |
| one more in a house, a new level, the highest | `part` and `merge` in `_tell_of_run`; the level is `e.level` | 0.3, 0.8, 1.2 |
| fed; trained or grown | `eat` and `grow` in `_tell_of_run` (`eat` brings a `grow` along) | 0.4 |
| a shop tier opens | `_tell_of_run`, if `run.tier` is higher than the last time | 0.9 |
| Ready | `_go` | 0.6 |
| a round won, lost, drawn | `_process`, where `phase` becomes `result` | 1 |
| the run won, over | `_next`, where `phase` becomes `end` | 1.5 to 2 |

**To bring one:** a WAV of 16 or 24 bits, mono if possible, 44.1 kHz, dry and cut close at the start, with a licence that allows it, which is noted here. `python3 tools/sound/interface.py bring door.wav place` cuts, levels and packs it as `art/sound/place.qoa`; more takes are `place_2`, `place_3`. It needs a line in the table of `view/sound.gd` and its call; the test names whichever is missing. For `click` and `whoosh`, also take the function out of the script, or its next run writes over the file.
