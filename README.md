# Screep

A pixel art strategy game with two modes:

- **A match (Play):** pick one of six commanders and fight another one over a straight strip of land. Build miners, pumps and houses behind your line, get paid on every payday, and hold the middle for more; every house sends the troops you chose for it on a clock, and they march, fight and cast by themselves. Bring down the other base. A simple scripted commander plays the other side for now. See [docs/missions/design.md](docs/missions/design.md).
- **Squad run:** a roguelike against hordes of zombies. Fill rooms with a random army and hold them against six rounds of waves, spending chips on rolls, heroes and upgrades. See [docs/squad.md](docs/squad.md).

How the art is drawn is in [docs/rich-style.md](docs/rich-style.md).

## Run it yourself

Needs [Godot 4.8](https://godotengine.org/download).

```
godot --path .                                            # play
godot --path . -e                                         # open the Godot editor
godot --headless --path . -s tests/squad_check.gd         # rules and controls check, squad run
godot --headless --path . -s tests/mission_check.gd       # the same for matches
godot --path . -s tools/squad_shot.gd -- out.png title    # save a screenshot
python -I tools/pixel/roster.py                           # redraw the unit art (pip install pillow)
```
