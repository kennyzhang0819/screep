# Screep

A pixel art RTS against hordes of zombies, with two modes:

- **Missions:** pick one of three commanders and build a town: rows of miners, houses that decide who comes when you roll, and great halls that lift whatever stands in their range. Take the Lantern down its rails to the Wound the dead climb out of. It rolls by day; by night they come for its light. About 20 minutes. See [docs/missions/design.md](docs/missions/design.md).
- **Squad run:** a roguelike. Fill rooms with a random army and hold them against six rounds of waves, spending chips on rolls, heroes and upgrades. See [docs/squad.md](docs/squad.md).

How the art is drawn is in [docs/rich-style.md](docs/rich-style.md).

## Run it yourself

Needs [Godot 4.8](https://godotengine.org/download).

```
godot --path .                                            # play
godot --path . -e                                         # open the Godot editor
godot --headless --path . -s tests/squad_check.gd         # rules and controls check, squad run
godot --headless --path . -s tests/mission_check.gd       # the same for missions
godot --path . -s tools/squad_shot.gd -- out.png title    # save a screenshot
python -I tools/pixel/roster.py                           # redraw the unit art (pip install pillow)
```
