#!/usr/bin/env python3
"""Fights for holding rust/ against the game (docs/rust.md): random towns of the units and commanders that are ported, from one house
to a full yard. jobs.py HOW_MANY SEED > jobs.jsonl; the ported houses are read from standard input, one to a line. With `shop` behind
the seed: players of the lab with random plans, who go shopping, and towns they lay out."""
import json, os, random, re, sys

DATA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "data", "rounds")
PACKS, HOUSES, COMMANDERS = (json.load(open(os.path.join(DATA, n + ".json"), encoding="utf-8")) for n in ("packs", "houses", "commanders"))
ZOMBIES = json.load(open(os.path.join(DATA, "zombies.json"), encoding="utf-8"))["houses"]  # enemies, whom nobody has: those Night Agent steals are houses of their own

RULES = {k: int(v) for k, v in re.findall(r"^const (\w+) := (\d+)\b", open(os.path.join(DATA, "..", "..", "sim", "rounds_defs.gd"), encoding="utf-8").read(), re.M)}
VERSION, CELLS = RULES["VERSION"], RULES["COLS"] * RULES["ROWS"]
WHO = {w: COMMANDERS.get(w, {}).get("plots", CELLS) for w in ("lab_plain", *COMMANDERS)}

# Rules that only show where two of a kind meet: two slows, two stuns, two auras on one body. Random towns seldom have them.
TOGETHER = [("sapper", "canopy_ark"), ("raider", "prowler", "warden", "flamer"), ("rover", "harpooner", "thunderer", "ambulance"), ("archer", "warden", "medic", "prowler"), ("thunderer", "ambulance", "rigger", "prowler", "flamer"),
            ("thunderer", "elder_bloom", "mammoth", "rhino", "thornblade", "snapvine"), ("nest", "nurse", "bear", "wolf"), ("bulb", "bramble", "ironbark"),
            ("watchpod", "gazer", "blightwing"), ("sporecaller", "flamer", "sporecap", "dew_lens"), ("mosquito", "medic", "ambulance", "nurse"), ("kite_bloom", "snapvine", "mosquito", "raider"),
            ("marksman", "nightthorn", "chopper", "croc", "snapmine", "canopy_ark"), ("hacker", "bulb", "seed_gate", "nest", "moth"), ("pollen_mother", "medic", "watchpod", "gazer"),
            ("howitzer", "bomber", "skyhawk", "snapper"),
            ("thunderer", "thornblade"), ("elder_bloom", "thornblade", "rhino"), ("snapvine", "thornblade", "elder_bloom"),
            ("canopy_ark", "chopper", "bat", "kite_bloom", "skyhawk"), ("nest", "conscript", "wolf", "archer", "sporecaller"), ("elder_bloom", "ironbark", "bramble", "storm_lotus"), ("mammoth", "wolf", "guard", "rhino"),
            ("sporecap", "marksman", "sporecaller", "bulb"), ("mosquito", "hacker", "snapvine", "bat"), ("sporecap", "bear", "pollen_mother", "bomber"), ("mosquito", "marksman", "cruiser", "dew_lens"),
            ("sporecaller", "hacker", "ironbark", "howitzer"), ("bulb", "sporecap", "rhino", "rover"), ("snapvine", "nightthorn", "marksman", "sporecap"), ("sporecap", "mosquito", "seed_gate", "elder_bloom"),
            ("titan", "wolf", "puffer", "bear", "bat"), ("titan", "rhino", "nurse"), ("titan", "gazer", "mosquito"), ("pack_alpha", "rhino", "bat", "nest", "hound"), ("dart_wasp", "eagle", "gobbler", "plague_grub", "bear"),
            ("dragon", "whip_worm", "longneck", "plague_grub"), ("gobbler", "snapper", "whip_worm", "croc"), ("dart_wasp", "wolf"), ("eagle", "gobbler", "hound", "wolf"),
            ("grave_bloom", "thornblade", "twinbud", "glass_bud"), ("elder_bloom", "glass_bud", "thornblade", "gourd_roller"), ("blight_lord", "thornblade", "seed_gate"), ("blight_lord", "nightshade", "grave_bloom", "heartwood"),
            ("ember_poppy", "longthorn", "ironthorn", "sun_reed"), ("ember_poppy", "glass_bud", "kite_bloom", "bulb"), ("hush_moss", "ironthorn", "ember_poppy"), ("heartwood", "glass_bud", "gourd_roller", "longthorn"), ("gourd_roller", "hush_moss", "root_smith", "twinbud"),
            ("welder", "chemist", "flamer", "war_engine"), ("mechanic", "bombardier", "tinkerer", "hacker"), ("battle_bus", "herald", "conscript", "guard"), ("chemist", "buggy", "howitzer", "chopper"),
            ("welder", "mechanic", "bombardier", "war_engine", "tinkerer"), ("battle_bus", "hacker", "warden"), ("chemist", "bombardier", "battle_bus", "spotter"), ("war_engine", "thunderer", "chemist"),
            ("brood_hive", "nurse", "brood_egg"), ("brood_hive", "brood_hive", "wolf", "mosquito"), ("arbalest", "barricader", "drop_beacon", "herald"), ("drop_beacon", "war_engine", "welder", "medic"), ("barricader", "ambulance", "herald", "mechanic"), ("barricader", "herald", "bombardier", "warden"), ("everoak", "drowsebell", "thornblade"), ("drowsebell", "everoak", "sun_reed", "nightshade"),
            ("brood_egg", "wolf", "brood_egg"), ("brood_egg", "titan"), ("flesh_tailor", "wolf", "bear"), ("flesh_tailor", "puffer", "rhino", "pack_alpha"), ("devourer", "bear", "flesh_tailor"), ("devourer", "wolf", "bat"),
            ("carrion_rat", "blowfly", "wolf", "puffer"), ("carrion_rat", "mind_leech", "clutch_spider"), ("pangolin", "antlion", "bear"), ("pangolin", "wolf", "locust"), ("antlion", "whip_worm", "toad", "puffer"),
            ("mind_leech", "blowfly", "sporecap"), ("clutch_spider", "nurse", "blowfly", "carrion_rat"), ("locust", "longneck", "nurse", "gazer"),
            ("dragon", "pangolin", "devourer", "brood_egg"), ("guard_tower", "walking_keep", "minelayer", "rigger"), ("walker", "rover", "rigger", "howitzer"), ("prowler", "saboteur", "harpooner", "medic"),
            ("harpooner", "minelayer", "chemist"), ("saboteur", "harpooner", "guard"), ("sergeant", "guard", "prowler", "archer"), ("walking_keep", "guard_tower", "spotter", "medic"),
            ("nightthorn", "nightshade", "burstpod", "tangle_lily"), ("glaive_fern", "bindweed", "snaptrap", "blight_lord", "ember_poppy"), ("sporecaller", "bindweed", "nightshade"), ("bindweed", "dewcup", "grove_mother", "ironthorn"), ("tangle_lily", "burstpod", "glaive_fern", "storm_lotus"), ("sunbloom", "glaive_fern", "bindweed", "glass_bud"), ("sapling", "snaptrap", "dewcup"), ("grove_mother", "dew_lens", "heartwood"), ("bindweed", "tangle_lily", "thornblade")]
# Units of several packs: only Night Agent can have them in one town.
STOLEN = [("arbalest", "everoak", "drowsebell", "brood_hive"), ("drop_beacon", "nurse", "brood_egg", "barricader", "ambulance"), ("battle_bus", "ember_poppy", "elder_bloom", "hush_moss"), ("battle_bus", "blight_lord", "flesh_tailor", "conscript"), ("grave_bloom", "devourer", "thornblade", "battle_bus"),
          ("blight_lord", "flesh_tailor", "wolf", "thornblade"), ("brood_egg", "glass_bud", "war_engine", "hacker", "twinbud"), ("chemist", "dew_lens", "sun_reed", "ironthorn"),
          ("stolen_grunt", "stolen_spear", "stolen_boar", "stolen_shaman", "stolen_drum"), ("stolen_zombie", "stolen_bloater", "stolen_ghoul", "stolen_hurler", "flesh_tailor"), ("stolen_drake", "stolen_wyvern", "stolen_horn", "stolen_brute", "medic")]
# Who stuns, throws, drags, lifts or silences others, which a boss does not feel.
STOPPERS = re.search(r"const STOPPERS := \[(.*?)\]", open(os.path.join(DATA, "..", "..", "tests", "zombies_check.gd"), encoding="utf-8").read())[1].replace('"', "").split(", ")
GAINS = {k: h for p in PACKS.values() for k, h in p["houses"].items()}  # what the packs say of a house, for good and all


def grown(rng, house):
    """The same house, with some health and damage that it has gained for good."""
    of = GAINS.get(house["kind"], {})
    if rng.random() < (0.3 if of.get("grows") or of.get("feeds") or of.get("learns") else 0.7):
        return house
    ranked = any(house["kind"] in p["houses"] and p.get("ranks") for p in PACKS.values())
    some = lambda: rng.choice((0, 15, 30, 45)) if ranked else min(of.get("most", 100), rng.choice((0, 10, 20, 50, 60, 100, 180, 300)))
    hp = some()
    turns = of.get("turns")
    return dict(house, grown=hp, honed=rng.choice((hp, some())), **({"makes": turns["into"]} if turns and hp >= turns["at"] else {}))


# Every commander with the pack of his entry, which a town of old does not name, and with any.
PAIRS = [(w, "") for w in WHO] + [(w, p) for w in COMMANDERS for p in PACKS]


def shop(pair):
    who, pack = pair
    his = COMMANDERS.get(who, {})
    pack = pack or his.get("pack")
    return PACKS[pack]["houses"] if pack else [k for k, h in HOUSES.items() if "tier" in h]


def shop_of(pair, kinds):
    """Those of `kinds` that this commander can have with his pack (docs/rounds.md); anybody he can, if there are none."""
    return [k for k in kinds if k in shop(pair)] or [k for k in shop(pair) if k in KNOWN]


def one_for(rng, kinds):
    """A commander and a pack that have most of these. Those with a pack come oftener than there are of them: they have rules of their own."""
    most = max(sum(k in shop(w) for k in kinds) for w in PAIRS)
    some = [w for w in PAIRS if sum(k in shop(w) for k in kinds) == most] if len(kinds) < 8 else PAIRS
    plain = [w for w in some if w[0] not in COMMANDERS]
    return rng.choice(plain if plain and rng.random() < 0.3 else some)


KNOWN = []


def named(pair):
    return {"who": pair[0], **({"pack": pair[1]} if pair[1] else {})}


def town(rng, pair, kinds, n, levels, i):
    who = pair[0]
    kinds = who == "night_agent" and rng.random() < 0.7 and [k for k in kinds if k in HOUSES] or shop_of(pair, kinds)
    plots = rng.sample(range(WHO[who]), min(n, WHO[who]))
    return {"v": VERSION, "id": "rust-%d" % i, "run": 0, **named(pair), "round": rng.randint(1, 14), "wins": 0, "losses": 0, "hero": False, **({"tier": rng.randint(1, 5)} if rng.random() < 0.7 else {}),
            "houses": [grown(rng, {"plot": p, "kind": k, "makes": k, "level": l, "parts": rng.choice(((), (1, 1, 2), (1, 1, 2, 3), (1,))[l] if who != "duplicator" else (1, 2) if l == 2 else (1,))})
                       for p in plots for k in [rng.choice(kinds)] for l in [rng.choice(levels)]]}


def bannered(rng, town):
    """The same as groups with banners (sim/banners.gd): wherever one likes, in ranks, of up to four copies, and told how many lines they are in."""
    for h in town["houses"]:
        h["at"] = [round(rng.uniform(3, 20), 2), round(rng.uniform(3, 24), 2)]
        if "n" not in h:
            h.update({"level": 1, "parts": rng.randint(1, 4), "lines": rng.randint(0, 2)})
        if rng.random() < 0.6:  # a loose crowd, as its units stand once they have pushed each other aside, or as an enemy is drawn up
            h["spots"] = [[round(h["at"][0] + rng.gauss(0, 1.5), 2), round(h["at"][1] + rng.gauss(0, 1.5), 2)] for _ in range(rng.randint(1, 30))]
        if rng.random() < 0.4:
            h["bulk"] = round(rng.uniform(0.6, 1.6), 3)
    return town


_ZOMBIE_UNITS = json.load(open(os.path.join(DATA, "..", "squad", "packs", "zombies.json"), encoding="utf-8"))["units"]
GIANTS = [k for k, u in _ZOMBIE_UNITS.items() if u.get("passive", {}).get("stride")]


def horde(rng, kinds, n, i, boss=False):
    """An army of a run against zombies, which says how many stand on a plot (sim/zombies.gd)."""
    some = [k for k in kinds if k in ZOMBIES] + rng.sample(kinds, 2)
    led = rng.choice([k for k in some if ZOMBIES.get(k, {}).get("boss")] or some) if boss else None
    if boss and rng.random() < 0.5:  # only giants, who hold up him who leads and each other
        some = [k for k in some if k in GIANTS] or some
    return {"v": VERSION, "id": "rust-%d" % i, "run": 0, "who": "zombies", "round": rng.randint(1, 10), "wins": 0, "losses": 0, "hero": False, "tier": 5,
            "houses": [{"plot": p, "kind": k, "makes": k, "level": rng.choice((1, 1, 2, 3)), "n": rng.choice((1, 2, 3, 5, 8, 20))} for p in rng.sample(range(CELLS - bool(led)), n) for k in [rng.choice(some)]]
            + ([{"plot": CELLS - 1, "kind": led, "makes": led, "level": 1, "n": 1}] if led else [])}


def plan(rng, pair, kinds):
    some = lambda part: rng.sample(kinds, rng.randint(0, int(len(kinds) * part)))
    worth = lambda: {k: rng.choice((round(rng.uniform(0.2, 3), 3), rng.uniform(0.2, 3), 1, 0)) for k in some(1)}
    return {**named(pair), "worth": worth(), "later": [{"from": rng.randint(1, 12), "worth": worth()} for _ in range(rng.randint(0, 2))], "path": {}, "scouts": rng.randint(0, 8),
            "rolls": rng.randint(0, 6), "bar": round(rng.uniform(0, 2), 2), **({"wait": round(rng.uniform(0, 3), 2)} if rng.random() < 0.5 else {}), "pair": rng.choice((0.0, -0.45, 2.0, round(rng.uniform(-0.3, 1.5), 2))), "kin": rng.choice((0.0, 2.0, round(rng.uniform(0, 1), 2))),
            "saves": rng.randint(1, 9), "order": rng.choice((0.0, 5.0, round(rng.uniform(0, 3), 2))), "column": {k: rng.randint(0, 2) for k in some(0.3)}}


def shopping(rng, kinds, i):
    who = PAIRS[i % len(PAIRS)]
    if i % 5 == 4:
        # As few of a kind as a player who merges all he can would leave: one that is about to merge is put on the other.
        return {"do": "settle", "key": str(i), "town": town(rng, who, kinds, rng.randint(1, 12), [1, 1, 2, 3], i), "plan": plan(rng, rng.choice(PAIRS), kinds) if i % 2 else {"worth": {}, "order": 1.0, "column": {}}}
    foes = [town(rng, rng.choice((("lab_plain", ""), ("duplicator", ""), ("marshal", "plants"), ("stoker", "humans"))), kinds, rng.randint(1, 6), [1], n) for n in range(rng.randint(1, 4))]
    foes = [rng.choice((f, horde(rng, kinds, rng.randint(1, 6), n), {})) for n, f in enumerate(foes)]  # one he has beaten, or an army, or a fight he has not won
    return dict({"do": "run", "key": str(i), "plan": plan(rng, who, kinds), "seed": rng.randint(0, 2 ** 40), "rounds": sorted(rng.sample(range(1, 16), rng.randint(1, 6)))}, **({"foes": foes} if rng.random() < 0.7 else {}), **({"fate": rng.choice((-1, 1))} if rng.random() < 0.5 else {}))


def main():
    kinds, rng = sys.stdin.read().split(), random.Random(int(sys.argv[2]))
    KNOWN.extend(kinds)
    if "shop" in sys.argv:
        for i in range(int(sys.argv[1])):
            print(json.dumps(shopping(rng, kinds, i)))
        return
    pile = []
    for i in range(int(sys.argv[1])):
        n = rng.choice([1, 2, 3, 4, 5, 6, 8, CELLS] if i % 4 else [1, 2, 3])
        levels = rng.choice([[1], [1], [1, 1, 2], [1, 2, 3]] if n < 8 else [[1], [1], [1, 1, 1, 2]])
        if len(pile) < 3:
            pile += rng.sample(kinds, len(kinds))
        few = [pile.pop() for _ in range(rng.randint(1, 3))] if rng.random() < 0.7 else kinds
        theirs = kinds
        if i % 8 == 5:  # some who cannot be hit: these fights go to the clock, or to a clearing away
            few, theirs = [[k for k in kinds if k in some] or kinds for some in (("guard", "wolf", "bear", "buggy", "sapper"), ("bat", "storm_lotus", "guard"))]
        elif i % 8 in (1, 3, 6):
            few = [k for k in rng.choice(TOGETHER) if k in kinds] or kinds
            theirs = [k for k in rng.choice(TOGETHER) if k in kinds] or kinds
            n = rng.choice((4, 6, 9))
            if rng.random() < 0.4:  # tough ones, who live to feel the second of two
                n, levels = rng.choice((3, 4)), [3]
        if i % 16 == 7:  # more than a town may send
            few, theirs, n, levels = kinds, kinds, CELLS, [1, 2, 2, 3]
        if i % 12 == 2:  # against a boss, whom nothing stops
            few = rng.sample([k for k in STOPPERS if k in kinds] or kinds, 3)
        whos = [one_for(rng, few), one_for(rng, theirs)]
        if i % 16 == 3:
            few, whos[0] = [k for k in rng.choice(STOLEN) if k in kinds], ("night_agent", rng.choice(("", *PACKS)))
        if i % 32 == 3:
            theirs, whos[1] = [k for k in rng.choice(STOLEN) if k in kinds], ("night_agent", rng.choice(("", *PACKS)))
        a = town(rng, whos[0], few, n, levels, i)
        b = town(rng, whos[1], theirs, max(1, n + rng.randint(-1, 1)), levels, i) if i % 6 != 2 else horde(rng, kinds, min(n, 8), i, i % 12 == 2)
        if i % 3 == 1 or i % 12 == 8 or i % 24 == 14:
            a, b = bannered(rng, a), bannered(rng, b)
        print(json.dumps({"do": "fight", "key": str(i), "seed": rng.randint(1, 10 ** 6), "a": a, "b": b}))


main()
