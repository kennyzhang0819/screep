# Zombies for later

Designs that were drawn and not used, for campaigns with more zombies. Their scripts are in `tools/pixel/rich/later/`; `build.py` does not know them and the game does not show them. `python -I tools/pixel/rich/later/stills.py` draws the pictures here anew.

Before one comes to life it gets the face of the family and the small mouth ([rich-style.md](rich-style.md), Faces), nothing built on its back unless that is what it is, and clips.

| | What it is | What it could do | There is |
|---|---|---|---|
| ![Legion](images/later/legion.png) **Legion**, `legion.py` | hundreds of the dead climbing over each other into one figure, a raised arm whose fingers are bodies | the arm comes down like a wave; bodies drop off and walk | a still |
| ![Pale King](images/later/pale_king.png) **Pale King**, `pale_king.py` | tall, starved, crowned, a violet light in an open cage of ribs | rakes the ground with one endless arm; zombies crawl out from under his shroud | a still |
| ![Churchyard](images/later/churchyard.png) **Churchyard**, `churchyard.py` | a hill of graves on legs, a lit crypt in its flank, headstones for teeth | lunges with its jaws; the dead climb out of its mouth | idle, walk, wind-up, blow, rest and call (`frames()`) |
| ![Hulk with railings](images/later/hulk_railings.png) **Hulk with railings**, `hulk_railings.py` | a Hulk with a churchyard's railings run through him and a gravestone for a fist | punches, blocks with the stone | a still, made of the Hulk's parts |
| **Leech**, `leech()` in `zombie_act3.py`, on [the sheet of the third act](images/act3-enemies.png) | a starved crawler whose tongue ends in a sucker | fastens on one unit and drinks | idle and walk |
| **Hexer, Rotter, Hurler, Shrieker, Doorman, Grave, Totem**, `zombie_act3.py`, on the same sheet | the small ones once meant for the third act | curses by a doll, spits bile, throws Zombies, screams, holds a door before it, lets Zombies climb out, shields | every clip (`CLIPS`, `build()`); add the script to `MODULES` and `PACKS` and they are in the game |
| **The Sundered, Butcher and Widow, the Choir, the Weaver, Shrouded, Legion**, `act3_bosses.py`, on [their sheet](images/act3-bosses.png) | bosses once meant for the third act; the owner did not like them | a pair, one of parts, one of three forms, two of each | stills |
