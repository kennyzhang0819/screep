# Screep

Screep is my personal reimagination of the classic iOS tower defense game: The Creeps!. Screep is an anagram of the name. Nightmares crawl out of the closet every night and march toward a sleeping kid's bed; you stop them with towers built from toys. What made the original great was the clutter: every room is full of junk you have to clear to make room and money, so the order you clean up in matters as much as where you build. I wanted more of it on a modern engine, with my own rooms, toys and monsters, plus an editor so anyone can build a room.

## Features

In order of building:

- A playable first room, "Lights Out": 6 toy towers, 7 nightmares, 15 waves, clutter to clear for money and floor space.
- A full campaign of new rooms designed by me.
- A room editor for anyone to build any level.
- Community rooms, shared and voted on.

See [docs/scope.md](docs/scope.md) for the plan.

![Lights Out](docs/images/lights-out.png)

## Run it yourself

Needs [Godot 4.8](https://godotengine.org/download) (`winget install GodotEngine.GodotEngine`).

```
godot --path .                            # play
godot --path . -e                         # open the editor
godot --headless --path . -s tests/check.gd        # balance + rules check, plays the room headlessly
godot --headless --path . -s tests/input_check.gd  # taps through the real scene
python art/make_art.py                             # redraw sprites (pip install skia-python)
```
