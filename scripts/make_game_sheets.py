"""Writes spreadsheets/GameData.xlsx: what every weapon, item and crest does.

    python scripts/make_game_sheets.py

Numbers are read from src/ReplicatedStorage/Shared/Config, so run it again after a balance change. The plain-words
columns ("How it hits") are written by hand in HOW below: add a line there for a new weapon.
Needs openpyxl (pip install openpyxl).
"""

import re
from pathlib import Path

from openpyxl import Workbook
from openpyxl.styles import Alignment, Font, PatternFill
from openpyxl.utils import get_column_letter

ROOT = Path(__file__).resolve().parent.parent
CFG = ROOT / "src/ReplicatedStorage/Shared/Config"

HOW = {
    "Whip": "Auto. Needs an enemy in reach; swings a wind lash across the arc in front, hurts all of it and pushes non-bosses back.",
    "Katana": "Auto. Needs an enemy in reach; cuts every enemy in an arc toward the nearest one, left and right in turn.",
    "Lightning": "Auto. Strikes random enemies within range; at level 1 hits one enemy only, each level widens the strike circle, every second level adds a strike.",
    "Pistol": "Auto. Shoots the nearest enemy; the shot also hurts enemies within Splash of it.",
    "KunaiFan": "Auto. Throws a fan of kunai at once, spread 14 degrees apart, the way the player faces; each one hits its whole lane (no carry).",
    "BlastTag": "Auto. Puts a talisman where the nearest enemy stands; it blasts a circle after Delay seconds.",
    "Blue": "Auto. A pulse around the player: hits everything in the circle and pushes it back, Rounds times, RoundGap apart. Bosses are hurt, not pushed.",
    "Red": "Auto. Fires a bolt (even with no enemy) at the nearest enemy within 45 degrees either side of the way the player faces, else straight ahead; hits everything in the lane, carries non-bosses to its end and blasts a circle (Splash) there.",
    "Purple": "Auto. Evolved weapon, no levels. Charges 1.5 s, then blasts a huge circle around the player for heavy damage.",
    "Cannon": "Auto. Evolved weapon, no levels. Needs an enemy in reach; shoots a volley of big bullets side by side at the nearest one, each hitting its whole lane. Clone Scroll adds a bullet a level (Count 1 + up to 3).",
    "DragonSlash": "Auto. Evolved weapon, no levels. Needs an enemy in reach; cuts the whole circle around the player with purple wind, hurts all of it and pushes non-bosses out.",
    "Seal": "Auto. Lays a talisman circle under the player that burns what stands in it for Duration seconds.",
    "GaleRing": "Auto. Throws a ring at the nearest enemy that flies out, turns and comes back, cutting both ways.",
    "EmberSteps": "Auto. Leaves a fire patch every Spacing studs walked; all patches burn together each Cooldown (overlap does not add up).",
    "ArcaneMissiles": "Auto. Needs an enemy in reach; fires Targets missiles at that many different enemies, nearest first. Clone Scroll adds missiles.",
    "FrostNova": "Auto. Needs an enemy in the circle; hurts everything within Radius of the player and slows it by Slow for SlowSeconds. Bosses are hurt, not slowed.",
    "VoidOrb": "Auto. Needs an enemy in reach; drops an orb on the nearest one that pulls everything within Radius toward it every Tick for Duration seconds, then bursts for BlastMult times Damage. Bosses are hurt, not pulled.",
    "MeteorStaff": "Auto. Needs an enemy in reach; marks the thickest crowd (best of Dense random enemies) and blasts a circle there after Delay seconds.",
    "SpiritOwl": "Auto. Needs an enemy in reach; each owl (Owls, more at levels 3 and 5) dives at one of the farthest enemies in Range and hurts it and those within Splash. Clone Scroll adds none.",
    "PrismBeam": "Auto. Needs an enemy in reach; a beam points the way the player faces for Duration seconds, turning toward a new facing at Turn radians a second, hitting its lane every Tick. Clone Scroll adds beams, Spread degrees apart.",
}
STAT_WORDS = {
    "damage": "damage", "cooldown": "weapon cooldown", "speed": "move speed", "xp": "XP", "gold": "Gold",
    "size": "attack size", "armor": "damage taken", "pickup": "pickup range", "luck": "chest luck",
    "ward": "ward level", "chill": "slow chance", "revive": "revive level", "duration": "effect duration",
    "leech": "heal-on-kill level", "dodge": "dodge level",
}


def strip_comment(v):
    if v.startswith('"'):
        return v[: v.index('"', 1) + 1]
    return v.split("--")[0].strip().rstrip(",").strip()


def fields(text):
    """Top-level `Key = value` lines (one tab of indent) of a Luau table file."""
    out = {}
    for m in re.finditer(r"^\t(\w+) = (.+)$", text, re.M):
        out[m.group(1)] = strip_comment(m.group(2))
    return out


def num(v):
    try:
        return float(v)
    except (TypeError, ValueError):
        return None


def clean(v):
    return v.strip('"') if isinstance(v, str) else v


def per_level(raw):
    return {k: float(x) for k, x in re.findall(r"(\w+) = (-?[\d.]+)", raw or "")}


def pct(x):
    return f"{x * 100:+g}%"


def unlocked(name):
    block = re.search(r"Config\.Unlocked = \{(.*?)\n\}", (CFG / "init.luau").read_text(encoding="utf-8"), re.S).group(1)
    return re.findall(r'"(\w+)"', re.search(rf"{name} = \{{(.*?)\}}", block, re.S).group(1))


def sheet(wb, title, header, rows, widths):
    ws = wb.create_sheet(title)
    ws.append(header)
    for r in rows:
        ws.append(r)
    for c in ws[1]:
        c.font = Font(bold=True, color="FFFFFF")
        c.fill = PatternFill("solid", fgColor="1F3A5F")
        c.alignment = Alignment(vertical="center", wrap_text=True)
    for row in ws.iter_rows(min_row=2):
        for c in row:
            c.alignment = Alignment(vertical="top", wrap_text=True)
    for i, w in enumerate(widths, 1):
        ws.column_dimensions[get_column_letter(i)].width = w
    ws.freeze_panes = "C2"
    ws.auto_filter.ref = ws.dimensions
    return ws


def weapons():
    free = unlocked("Weapons")
    missions = fields_missions()
    max_level = int(re.search(r"MaxLevel = (\d+)", (CFG / "init.luau").read_text(encoding="utf-8")).group(1))
    std = {"Name", "Title", "Description", "Damage", "Cooldown", "Range", "PerLevel", "MaxLevel", "Icon"}
    rows = []
    for f in sorted((CFG / "Weapons").glob("*.luau")):
        wid = f.stem
        d = fields(f.read_text(encoding="utf-8"))
        pl = per_level(d.get("PerLevel"))
        top = int(num(d.get("MaxLevel")) or max_level)
        dmg, cd = num(d.get("Damage")), num(d.get("Cooldown"))
        other = ", ".join(f"{k} {clean(v)}" for k, v in d.items() if k not in std and num(v) is not None)
        if wid in free:
            unlock = "Unlocked from the start"
        elif wid == "Purple":
            unlock = "Evolution: Blue + Red, both at top level, from a boss chest"
        elif wid == "DragonSlash":
            unlock = "Evolution: Whip at top level + Vitality, from a boss chest"
        elif wid == "Cannon":
            unlock = "Evolution: Pistol at top level + Clone Scroll, from a boss chest"
        elif wid in missions:
            unlock = f"Mission {missions[wid]} (locked for now)"
        else:
            unlock = "Locked"
        rows.append([
            wid, clean(d.get("Title") or d["Name"]), clean(d["Description"]), HOW.get(wid, ""),
            dmg, cd, num(d.get("Range")), other,
            ", ".join(f"{k} {v:+g}" for k, v in pl.items() if v), top,
            dmg + pl.get("Damage", 0) * (top - 1) if dmg is not None else None,
            round(max(cd + pl.get("Cooldown", 0) * (top - 1), 0.05), 2) if cd is not None else None,
            unlock,
        ])
    return rows


def fields_missions():
    text = (CFG / "Missions.luau").read_text(encoding="utf-8")
    return {w: m for m, w in re.findall(r'\t(\w+) = \{[^}]*Weapon = "(\w+)"', text)}


def items():
    free = unlocked("Items")
    text = (CFG / "Items.luau").read_text(encoding="utf-8")
    goals = dict(re.findall(r"\t(\w+) = \{ Stat = (\"\w+\", Value = \d+) \}", (CFG / "ItemUnlocks.luau").read_text(encoding="utf-8")))
    rows = []
    for m in re.finditer(r"^\t(\w+) = \{\n(.*?)^\t\},", text, re.M | re.S):
        iid, body = m.group(1), m.group(2)
        d = {k: strip_comment(v) for k, v in re.findall(r"^\t\t(\w+) = (.+)$", body, re.M)}
        per = num(d["PerLevel"])
        text_pl = clean(d["PerLevelText"]) if "PerLevelText" in d else f"{pct(per)} {clean(d['Info'])}"
        if iid in free:
            unlock = "Unlocked from the start"
        elif iid in goals:
            unlock = "Goal across runs: " + goals[iid].replace('"', "").replace(", Value = ", " ")
        else:
            unlock = "Locked"
        rows.append([iid, clean(d.get("Title") or d["Name"]), clean(d["Description"]), clean(d["Stat"]), text_pl,
                     int(num(d.get("MaxLevel")) or 5), unlock])
    return rows


def crests():
    text = re.sub(r"--\[\[.*?\]\]", "", (CFG / "Crests.luau").read_text(encoding="utf-8"), flags=re.S)
    rows = []
    for m in re.finditer(r"^\t(\w+) = \{.*?\n(.*?)^\t\},", text, re.M | re.S):
        cid, body = m.group(1), m.group(2)
        d = {k: strip_comment(v) for k, v in re.findall(r"^\t\t(\w+) = (.+)$", body, re.M)}
        bonus = re.search(r"Bonus = \{(.*?)\}", body)
        lines = [f"{pct(float(v))} {STAT_WORDS.get(k, k)}" for k, v in re.findall(r"(\w+) = (-?[\d.]+)", bonus.group(1))] if bonus else []
        its = re.search(r"Items = \{(.*?)\}", body)
        held = ", ".join(f"{k} Lv{v}" for k, v in re.findall(r"(\w+) = (\d+)", its.group(1))) if its else "none"
        rows.append([cid, clean(d["Name"]), "Free, owned by every player" if "Free" in d else f"{clean(d['Price'])} Gold a copy, once its weapon is unlocked",
                     clean(d["Weapon"]), held, ", ".join(lines) or "none"])
    return rows


def crest_tiers():
    """One row per tier from Config.CrestTiers: the bonus multiplier and what merging into it costs."""
    text = (CFG / "init.luau").read_text(encoding="utf-8")
    block = re.search(r"Config\.CrestTiers = \{(.*?)^\}", text, re.M | re.S).group(1)
    order = re.findall(r'"(\w+)"', re.search(r"Order = \{(.*?)\}", block).group(1))
    mult = dict(re.findall(r"(\w+) = ([\d.]+)", re.search(r"Mult = \{(.*?)\}", block).group(1)))
    cost = re.search(r"MergeCost = (\d+)", block).group(1)
    return [[tier, f"x{mult[tier]}", "starting tier" if i == 0 else f"{cost} {order[i - 1]} copies of the same crest"]
            for i, tier in enumerate(order)]


def crest_box():
    """Config/CrestBox.luau and Config/CrestLuck.luau: each chest's odds (and at full luck) and price, and the luck sources."""
    box = (CFG / "CrestBox.luau").read_text(encoding="utf-8")
    luck = (CFG / "CrestLuck.luau").read_text(encoding="utf-8")
    order = re.findall(r'"(\w+)"', re.search(r"Order = \{(.*?)\}", (CFG / "init.luau").read_text(encoding="utf-8")).group(1))
    counts = [int(c) for c in re.findall(r"\d+", re.search(r"Counts = \{(.*?)\}", box).group(1))]
    rows = []
    for name, body in re.findall(r"^\t\t(\w+) = \{\n(.*?)^\t\t\},", box, re.M | re.S):
        odds = {k: float(v) for k, v in re.findall(r"(\w+) = ([\d.]+)", re.search(r"Odds = \{(.*?)\}", body).group(1))}
        total = sum(odds.values())
        running, full = 0.0, {}
        for tier in order:  # the same rule as Shared/CrestBox.odds at luck 1: the higher of two draws
            share = odds[tier] / total
            full[tier] = ((running + share) ** 2 - running ** 2) * 100
            running += share
        rows += [[f"{name} odds: {tier}", f"{odds[tier]:g}%", f"{full[tier]:.2f}% at full luck"] for tier in order]
        price = int(re.search(r"Price = (\d+)", body).group(1))
        rows.append([f"{name} price", f"{price} Gold a chest", ", ".join(f"x{c} costs {price * c}" for c in counts)])
    notes = {"Maps": "maps unlocked beyond the always-open ones", "Items": "items unlocked beyond the starting ones",
             "Weapons": "weapons unlocked beyond the starting ones"}
    for name, body in re.findall(r"^\t\t(\w+) = \{ (.*?) \},", luck, re.M):
        step, mx = re.search(r"Step = ([\d.]+)", body).group(1), re.search(r"Max = (\d+)", body).group(1)
        rows.append([f"Luck: {name}", f"+{float(step) * 100:g}% a step, {mx} steps", notes.get(name, "")])
    rows.append(["Luck cap", f"{float(re.search(r'Cap = ([\d.]+)', luck).group(1)) * 100:g}%", "luck is never bought"])
    return rows


wb = Workbook()
wb.remove(wb.active)
sheet(wb, "Weapons",
      ["Id", "Name", "What it does", "How it hits", "Damage Lv1", "Cooldown Lv1 (s)", "Range (studs)", "Other numbers (Lv1)",
       "Per level", "Max level", "Damage at max", "Cooldown at max (s)", "How to unlock"],
      weapons(), [12, 14, 42, 55, 10, 11, 10, 34, 34, 9, 11, 12, 34])
sheet(wb, "Items", ["Id", "Name", "What it does", "Stat", "Per level", "Max level", "How to unlock"],
      items(), [12, 14, 46, 11, 38, 9, 34])
sheet(wb, "Crests", ["Id", "Name", "Price", "Starting weapon", "Starting items", "Stat bonus (Basic tier)"],
      crests(), [10, 14, 40, 14, 16, 26])
sheet(wb, "Crest tiers", ["Tier", "Bonus multiplier", "How to get it by merging"],
      crest_tiers(), [10, 16, 46])
sheet(wb, "Crest box", ["Part", "Value", "Notes"], crest_box(), [18, 30, 44])
out = ROOT / "spreadsheets"
out.mkdir(exist_ok=True)
wb.save(out / "GameData.xlsx")
print("saved", out / "GameData.xlsx")
