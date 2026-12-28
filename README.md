# Screep

A pixel art strategy game played against other people's towns, with nobody needing to be online. Pick a commander, roll houses from the shop of the pack they play, place and merge them, and lock your town in. It fights a town somebody saved at the same round for a minute: every house sends its troops on a clock, and they march, fight and cast by themselves. Ten wins end a run well, five losses end it. There is no server yet, so opponents are towns made by scripted players and your own earlier ones. See [docs/rounds.md](docs/rounds.md).

How the art is drawn is in [docs/rich-style.md](docs/rich-style.md).

## Run it yourself

Needs [Godot 4.8](https://godotengine.org/download).

```
godot --path .                                            # play
godot --path . -e                                         # open the Godot editor
godot --headless --path . -s tests/rounds_check.gd        # rules and screens of a run
godot --headless --path . -s tests/mission_check.gd       # the fight under it
godot --headless --path . -s tests/squad_check.gd         # every unit, the board and the settings
godot --path . -s tools/rounds_shot.gd -- out.png build   # save a screenshot
python -I tools/pixel/roster.py                           # redraw the unit art (pip install pillow)
```
