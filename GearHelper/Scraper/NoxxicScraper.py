"""
Met à jour les poids "NOX" de Gear/GH_Template.lua depuis les chaînes Pawn de noxxic.com.

    python3 NoxxicScraper.py

Une spé dont la page est illisible garde ses anciens poids et est signalée à la fin.
"""

import html
import pathlib
import re
import time
import urllib.request

BASE_URL = "https://www.noxxic.com/wow/guide"
TEMPLATE = pathlib.Path(__file__).resolve().parent.parent / "Gear" / "GH_Template.lua"

# Clé Pawn -> stat du jeu. Le DPS d'arme n'est pas pondéré par GearHelper.
STATS = {
    "Intellect": "ITEM_MOD_INTELLECT_SHORT",
    "Strength": "ITEM_MOD_STRENGTH_SHORT",
    "Agility": "ITEM_MOD_AGILITY_SHORT",
    "Stamina": "ITEM_MOD_STAMINA_SHORT",
    "HasteRating": "ITEM_MOD_HASTE_RATING_SHORT",
    "CritRating": "ITEM_MOD_CRIT_RATING_SHORT",
    "MasteryRating": "ITEM_MOD_MASTERY_RATING_SHORT",
    "Versatility": "ITEM_MOD_VERSATILITY",
}

linksDic = {}

class WoWClassSpec:
    def __init__(self, class_name: str, spec_name: str, spec_id: int):
        self.class_name = class_name
        self.spec_name = spec_name
        self.spec_id = spec_id

def get_classes():
    global linksDic
    
    # TODO: get classes from wowwiki to have it always up to date

    # Dictionary of (ClassName, SpecName) with SpecID as key
    linksDic = {
        250: WoWClassSpec("Death-Knight", "Blood", 250),
        251: WoWClassSpec("Death-Knight", "Frost", 251),
        252: WoWClassSpec("Death-Knight", "Unholy", 252),
        
        577: WoWClassSpec("Demon-Hunter", "Havoc", 577),
        581: WoWClassSpec("Demon-Hunter", "Vengeance", 581),
        1480: WoWClassSpec("Demon-Hunter", "Devourer", 1480),
        
        102: WoWClassSpec("Druid", "Balance", 102),
        103: WoWClassSpec("Druid", "Feral", 103),
        104: WoWClassSpec("Druid", "Guardian", 104),
        105: WoWClassSpec("Druid", "Restoration", 105),

        1473: WoWClassSpec("Evoker", "Augmentation", 1473),
        1467: WoWClassSpec("Evoker", "Devastation", 1467),
        1468: WoWClassSpec("Evoker", "Preservation", 1468),
        
        253: WoWClassSpec("Hunter", "Beast Mastery", 253),
        254: WoWClassSpec("Hunter", "Marksmanship", 254),
        255: WoWClassSpec("Hunter", "Survival", 255),

        62: WoWClassSpec("Mage", "Arcane", 62),
        63: WoWClassSpec("Mage", "Fire", 63),
        64: WoWClassSpec("Mage", "Frost", 64),
        
        268: WoWClassSpec("Monk", "Brewmaster", 268),
        270: WoWClassSpec("Monk", "Mistweaver", 270),
        269: WoWClassSpec("Monk", "Windwalker", 269),

        65: WoWClassSpec("Paladin", "Holy", 65),
        66: WoWClassSpec("Paladin", "Protection", 66),
        70: WoWClassSpec("Paladin", "Retribution", 70),

        256: WoWClassSpec("Priest", "Discipline", 256),
        257: WoWClassSpec("Priest", "Holy", 257),
        258: WoWClassSpec("Priest", "Shadow", 258),

        259: WoWClassSpec("Rogue", "Assassination", 259),
        260: WoWClassSpec("Rogue", "Outlaw", 260),
        261: WoWClassSpec("Rogue", "Subtlety", 261),

        262: WoWClassSpec("Shaman", "Elemental", 262),
        263: WoWClassSpec("Shaman", "Enhancement", 263),
        264: WoWClassSpec("Shaman", "Restoration", 264),

        265: WoWClassSpec("Warlock", "Affliction", 265),
        266: WoWClassSpec("Warlock", "Demonology", 266),
        267: WoWClassSpec("Warlock", "Destruction", 267),

        71: WoWClassSpec("Warrior", "Arms", 71),
        72: WoWClassSpec("Warrior", "Fury", 72),
        73: WoWClassSpec("Warrior", "Protection", 73),
    }


def fetch(spec) -> tuple:
    """Retourne (poids, patch) pour une spé, ou lève une erreur."""
    slug = f"{spec.spec_name}-{spec.class_name}".replace(" ", "-").lower()
    request = urllib.request.Request(
        f"{BASE_URL}/{slug}/stat-priority/", headers={"User-Agent": "Mozilla/5.0"}
    )
    with urllib.request.urlopen(request, timeout=30) as response:
        page = html.unescape(response.read().decode("utf-8"))

    pawn = re.search(r'Pawn: v1: "[^"]*":([^)<]*)\)', page)
    if not pawn:
        raise ValueError("chaîne Pawn introuvable")

    fields = dict(part.strip().split("=", 1) for part in pawn.group(1).split(",") if "=" in part)
    expected = (spec.class_name + spec.spec_name).replace("-", "").replace(" ", "").lower()
    found = (fields.get("Class", "") + fields.get("Spec", "")).replace(" ", "").lower()
    if found != expected:
        raise ValueError(f"page d'une autre spé : {found}")

    # float() garantit qu'on n'écrit que des nombres dans le fichier Lua
    weights = {STATS[key]: float(value) for key, value in fields.items() if key in STATS}
    if len(weights) < 5:
        raise ValueError(f"seulement {len(weights)} stats")

    patch = re.search(r"Patch (\d+\.\d+\.\d+)", page)
    return weights, patch.group(1) if patch else "?"


def replace_block(lua: str, spec_id: int, weights: dict) -> str:
    lines = ",\n".join(
        f"            [{stat}] = {value:.2f}"
        for stat, value in sorted(weights.items(), key=lambda item: -item[1])
    )
    pattern = rf'(\[{spec_id}\] = \{{\s*\["NOX"\] = \{{\n)[^}}]*?(\n\s*\}})'
    lua, count = re.subn(pattern, lambda m: m.group(1) + lines + m.group(2), lua)
    if count != 1:
        raise ValueError(f"bloc [{spec_id}] introuvable dans {TEMPLATE.name}")
    return lua


if __name__ == "__main__":
    get_classes()
    lua = TEMPLATE.read_text()
    failed, patches = [], {}

    for spec_id, spec in linksDic.items():
        name = f"{spec.spec_name} {spec.class_name}"
        try:
            weights, patch = fetch(spec)
            lua = replace_block(lua, spec_id, weights)
            patches.setdefault(patch, []).append(name)
        except Exception as error:
            failed.append(f"{name} : {error}")
        time.sleep(1)

    TEMPLATE.write_text(lua)
    for patch, names in patches.items():
        print(f"Patch {patch} : {len(names)} spés")
    print(f"Échecs : {len(failed)}", *failed, sep="\n  ")
