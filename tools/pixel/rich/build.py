"""Draws the rich style into art/rich/. Run: python -I tools/pixel/rich/build.py [module ...]

Modules build alone and write only their own files: humans machines structures beasts plants
icons, and `common` for the shared effect sheets. With none named, all of them.
A module has build() adding kinds to core.PACK, and may have build_fx() making effect sheets.
"""
import importlib, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import core, fx

MODULES = ["common", "humans", "machines", "structures", "beasts", "plants", "icons",
           "humans_new", "humans_air", "beasts_new", "beasts_air", "plants_new", "plants_air", "icons_new",
           "zombies_big", "zombies_new", "zombies_run", "zombie_hulk", "zombie_crawler", "zombie_brute", "zombie_small", "orcs", "ice", "dragons", "wrath",
           "humans_more", "humans_heroes", "beasts_more", "beasts_heroes", "beast_titan", "beast_dragon", "beast_rhino", "unit_ambulance", "unit_bomber", "unit_rover", "unit_battle_bus", "unit_thunderer", "unit_seed_gate", "unit_bear", "humans_late", "humans_fort", "beasts_late", "beasts_brood", "beasts_wild", "plants_late", "plants_bond", "plants_more", "plants_grown", "icons_more", "plants_heroes", "specials", "specials_more", "commands", "missions", "missions_more", "annexes", "town_marshal", "town_shepherd", "town_fence", "town_stoker", "town_architect", "town_gardener",
           "army_marshal", "army_shepherd", "army_fence", "army_stoker", "army_architect", "army_gardener", "army_homes", "portraits"]

if __name__ == "__main__":
    for name in sys.argv[1:] or MODULES:
        if not os.path.exists(os.path.join(os.path.dirname(os.path.abspath(__file__)), name + ".py")) and name != "common":
            continue
        m = fx if name == "common" else importlib.import_module(name)
        if hasattr(m, "build"):
            m.build()
            core.PACK.save(name)
        if hasattr(m, "build_fx"):
            m.build_fx()
            fx.save(name)
