# Screep

A squad defense roguelike in pixel art. Draft a room, fill it with a random army, and hold the chain against waves of zombies walking for your hive. Command the squad like an RTS, spend chips on heroes, troops and upgrades, and add another room after every round.

The rules, controls and how to add units and rooms are in [docs/squad.md](docs/squad.md); how the art is drawn is in [docs/pixel-art.md](docs/pixel-art.md).

## Run it yourself

Needs [Godot 4.8](https://godotengine.org/download).

```
godot --path .                                            # play
godot --path . -e                                         # open the Godot editor
godot --headless --path . -s tests/squad_check.gd         # rules and controls check
godot --path . -s tools/squad_shot.gd -- out.png title    # save a screenshot
python -I tools/pixel/roster.py                           # redraw the unit art (pip install pillow)
```
