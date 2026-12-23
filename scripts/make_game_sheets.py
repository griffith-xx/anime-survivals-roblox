"""Writes spreadsheets/GameData.xlsx: what every weapon, item and crest does.

    python scripts/make_game_sheets.py

Numbers are read from src/ReplicatedStorage/Shared/Config. Run it only when the owner asks for an update, not after
every balance change. The plain-words
columns ("How it hits") are written by hand in HOW below: add a line there for a new weapon.
Needs openpyxl (pip install openpyxl).
"""

import math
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
    "MoonReaper": "Auto. Evolved weapon, no levels. A scythe that cuts a far wider and longer arc than the Katana on every cooldown, with or without an enemy in reach.",
    "ChainStorm": "Auto. Evolved weapon, no levels. Needs an enemy in reach; strikes Targets random enemies, and each bolt jumps on to the nearest enemy not yet hit (within Splash studs) up to Jumps times. Clone Scroll adds bolts.",
    "ShadowDance": "Auto. Evolved weapon, no levels. Throws Count kunai at random that bounce Bounces times in a circle of Range, cutting what they cross; every Cooldown, and WalkCooldown of it while walking. Clone Scroll adds kunai.",
    "Sanctuary": "Auto. Evolved weapon, no levels. A circle round the player all the time: hits everything in it every Cooldown and pushes non-bosses back; the holder takes less damage (Armor).",
    "ChainTalisman": "Auto. Evolved weapon, no levels. Needs an enemy in reach; a star of five talismans on the thickest crowd freezes it (not bosses) and blasts the circle once after Delay seconds.",
    "Seal": "Auto. Lays a talisman circle under the player that burns what stands in it for Duration seconds.",
    "GaleRing": "Auto. Needs an enemy in reach; throws one ring at the nearest enemy. It slows to a stop Range out, turns, and swings to and fro through where it was thrown, stopping Range out on either side, Turns times; then it flies off Back studs. It cuts every enemy once each pass. Levels add Range and a turn at levels 3 and 5; Clone Scroll does nothing for it.",
    "FireSteps": "Auto. Leaves a fire patch every Spacing studs walked; all patches burn together each Cooldown (overlap does not add up).",
    "ArcaneMissiles": "Auto. Needs an enemy in reach; fires Targets missiles at that many different enemies, nearest first. Clone Scroll adds missiles.",
    "FrostNova": "Auto. Needs an enemy in the circle; hurts everything within Radius of the player and freezes it for SlowSeconds (no walking, contact damage or shots). Then the ice shatters: everything within ShardRadius of each frozen enemy still alive takes Shatter times Damage, once. Bosses are hurt, not frozen.",
    "VoidOrb": "Auto. Needs an enemy in reach; drops an orb on the nearest one that sucks everything within Radius into its middle (Pull studs a second, swirling Spin studs a second, held to 1 - HoldSlow of their walking speed) for Duration seconds, hurting it every Tick, then bursts for BlastMult times Damage. Bosses are hurt, not pulled.",
    "MeteorStaff": "Auto. Needs an enemy in reach; marks the thickest crowd (best of Dense random enemies) and blasts a circle there after Delay seconds. Drops Count meteors, each on another crowd when it can, Stagger seconds apart; a second at level 5, Clone Scroll adds one a level.",
    "SpiritOwl": "Auto. Needs an enemy in reach; each owl (Owls, more at levels 3 and 5) dives at one of the farthest enemies in Range and hurts it and those within Splash. Clone Scroll adds none.",
    "PrismBeam": "Auto. Needs an enemy in reach; a beam hits the lane to the nearest enemy, then breaks there into Count rays at the enemies nearest to it, each a lane of Split studs doing SplitShare of the damage. One more ray at levels 3 and 5; Clone Scroll adds rays.",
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
        elif wid == "MoonReaper":
            unlock = "Evolution: Katana at top level + Might, from a boss chest"
        elif wid == "ChainStorm":
            unlock = "Evolution: Lightning at top level + Haste, from a boss chest"
        elif wid == "ShadowDance":
            unlock = "Evolution: Kunai Fan at top level + Swift, from a boss chest"
        elif wid == "Sanctuary":
            unlock = "Evolution: Seal at top level + Guard, from a boss chest"
        elif wid == "ChainTalisman":
            unlock = "Evolution: Blast Tag at top level + Magnet, from a boss chest"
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
        needs = re.findall(r'"(\w+)"', d.get("Weapons", d["Weapon"]))
        get = "Free, owned by every player" if "Free" in d else f"Crest boxes, once unlocked: {', '.join(needs)} (never sold)"
        rows.append([cid, clean(d["Name"]), get,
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


MINUTES = [0, 2, 5, 10, 15, 20, 25]
KINDS = [("Chaser", 1), ("Shooter", 3), ("Miniboss", 6)]  # name, index in Config.Enemy.Hp and ContactDps


def lua_num(expr):
    """A number or a `1 / 600` style value."""
    a, _, b = expr.partition("/")
    return float(a) / float(b) if b else float(a)


def block(name):
    """The body of `Config.<name> = { ... }` in Config/init.luau."""
    text = (CFG / "init.luau").read_text(encoding="utf-8")
    return re.search(rf"^Config\.{name} = \{{\n(.*?)^\}}", text, re.M | re.S).group(1)


def cfg_value(name, key):
    return lua_num(strip_comment(re.search(rf"^\t{key} = (.+)$", block(name), re.M).group(1)))


def cfg_list(name, key):
    return [float(x) for x in re.search(rf"^\t{key} = \{{(.*?)\}}", block(name), re.M).group(1).split(",")]


def hp_mult(t):
    """Enemy Hp multiplier after t seconds of run time: the same formula as Shared/Timeline.at."""
    return 1 + t * cfg_value("Timeline", "HpPerSecond") + (t * cfg_value("Timeline", "HpSquare")) ** 2


def damage_mult(t):
    return 1 + t * cfg_value("Timeline", "DamagePerSecond")


def maps():
    """(id, Power) of every map, easiest first."""
    out = [(f.stem, num(fields(f.read_text(encoding="utf-8")).get("Power"))) for f in (CFG / "Maps").glob("*.luau")]
    return sorted(out, key=lambda m: m[1])


def balance_enemies():
    """Enemy Hp and contact damage per second at each minute, per map (Shared/Difficulty: Hp gets HpShare of the Power bonus)."""
    hp, dps, share = cfg_list("Enemy", "Hp"), cfg_list("Enemy", "ContactDps"), cfg_value("Enemy", "HpShare")
    rows = []
    for map_id, power in maps():
        bonus = 1 + (power - 1) * share
        for name, kind in KINDS:
            rows.append([map_id, name]
                        + [round(hp[kind - 1] * hp_mult(m * 60) * bonus, 1) for m in MINUTES]
                        + [round(dps[kind - 1] * damage_mult(m * 60) * power, 2) for m in MINUTES])
    grave = cfg_value("Party", "GraveHp")  # PartyService: grown by run time only, not by the map's Power
    rows.append(["Any map", "Grave (revive)"] + [round(grave * hp_mult(m * 60), 1) for m in MINUTES] + [0] * len(MINUTES))
    return rows


def hits_per_use(wid, d, pl, level):
    """Hits one enemy standing in the area takes from one use, in units of Damage."""
    def v(k):
        return (num(d.get(k)) or 0) + pl.get(k, 0) * (level - 1)
    if wid == "Blue":
        return v("Rounds")  # every round hits the whole circle
    if wid == "Seal":
        return v("Duration") / v("Tick")  # a hit every Tick while it lasts
    if wid == "VoidOrb":
        return v("Duration") / v("Tick") + v("BlastMult")  # its pulls, then the burst of BlastMult times Damage
    if wid == "FrostNova":
        return 1 + v("Shatter")  # the nova, then the shatter of Shatter times Damage
    if wid == "GaleRing":
        return math.floor(v("Turns")) + 1  # once out, once after each turn
    # One strike, lane, bullet, swing or blast hits one enemy once. Kunai lanes that overlap near the player are ignored.
    return 1


CROWD_RADIUS = 40  # the crowd estimate: PeakCount enemies spread evenly within this many studs of the player
GALE_WIDTH = 4  # studs: Gale/Wind Ring has no Width in Config; about the ring's size


def enemies_per_use(wid, d, pl, level):
    """Estimated enemies one use hits, in a crowd of PeakCount enemies spread evenly within CROWD_RADIUS studs. A rough
    guide only: it ignores Reach, Clone Scroll and how enemies really bunch up."""
    peak = cfg_value("Timeline", "PeakCount")
    density = peak / (math.pi * CROWD_RADIUS ** 2)

    def v(k):
        return (num(d.get(k)) or 0) + pl.get(k, 0) * (level - 1)

    def circle(r):
        return math.pi * min(r, CROWD_RADIUS) ** 2 * density

    def lane(count, width):
        return count * min(v("Range"), CROWD_RADIUS) * width * density

    if wid in ("Blue", "FrostNova", "DragonSlash", "Purple", "Seal", "BlastTag", "MeteorStaff", "VoidOrb", "FireSteps", "Sanctuary", "ChainTalisman"):
        n = circle(v("Radius"))  # a circle round the player or on a spot
        if wid == "MeteorStaff":
            n *= math.floor(v("Count"))  # each meteor on another crowd
    elif wid in ("Whip", "Katana", "MoonReaper"):
        n = v("Arc") / 360 * circle(v("Range"))  # a wedge in front
    elif wid in ("KunaiFan", "Cannon", "ShadowDance"):
        n = lane(math.floor(v("Count")) or 1, v("Width"))  # every lane pierces
    elif wid == "PrismBeam":
        # the beam's lane, then its rays (each hits at SplitShare of Damage, counted here as that share of an enemy)
        rays = math.floor(v("Count")) * min(v("Split"), CROWD_RADIUS) * v("Width") * density * v("SplitShare")
        n = lane(1, v("Width")) + rays
    elif wid == "Red":
        n = lane(1, v("Width")) + circle(v("Splash"))  # the lane, then the blast where it ends
    elif wid == "GaleRing":
        n = lane(1, GALE_WIDTH)  # one ring along one line
    elif wid == "ChainStorm":
        n = math.floor(v("Targets")) * (1 + v("Jumps"))  # every bolt and each enemy it jumps on to
    elif wid == "ArcaneMissiles":
        n = math.floor(v("Targets"))  # one enemy each
    elif wid in ("Lightning", "Pistol", "SpiritOwl"):
        shots = math.floor(v("Owls") if wid == "SpiritOwl" else v("Targets"))
        n = shots * (1 + circle(v("Splash")))  # each strike, shot or dive, and the circle round it
    else:
        n = 1
    return min(max(n, 1), peak)


def weapon_levels():
    """(id, level, damage per hit, cooldown, hits per use) for every weapon and level, with no item, upgrade or crest."""
    max_level = int(re.search(r"MaxLevel = (\d+)", (CFG / "init.luau").read_text(encoding="utf-8")).group(1))
    out = []
    for f in sorted((CFG / "Weapons").glob("*.luau")):
        d = fields(f.read_text(encoding="utf-8"))
        pl = per_level(d.get("PerLevel"))
        top = int(num(d.get("MaxLevel")) or max_level)
        for level in range(1, top + 1):
            dmg = num(d["Damage"]) + pl.get("Damage", 0) * (level - 1)
            cd = max(num(d["Cooldown"]) + pl.get("Cooldown", 0) * (level - 1), 0.05)
            out.append((f.stem, level, top, dmg, round(cd, 2), hits_per_use(f.stem, d, pl, level),
                        enemies_per_use(f.stem, d, pl, level)))
    return out


def balance_weapons():
    return [[wid, level, dmg, cd, round(hits, 2), round(dmg * hits / cd, 1), round(crowd, 1),
             round(dmg * hits / cd * crowd, 1)]
            for wid, level, _, dmg, cd, hits, crowd in weapon_levels()]


def balance_hits():
    """Hits a Forest chaser takes to die, for each weapon at level 1 and at its top level."""
    chaser = cfg_list("Enemy", "Hp")[0]
    rows = []
    for wid, level, top, dmg, _, _, _ in weapon_levels():
        if level in (1, top):
            rows.append([wid, level] + [math.ceil(chaser * hp_mult(m * 60) / dmg) for m in MINUTES])
    return rows


wb = Workbook()
wb.remove(wb.active)
sheet(wb, "Weapons",
      ["Id", "Name", "What it does", "How it hits", "Damage Lv1", "Cooldown Lv1 (s)", "Range (studs)", "Other numbers (Lv1)",
       "Per level", "Max level", "Damage at max", "Cooldown at max (s)", "How to unlock"],
      weapons(), [12, 14, 42, 55, 10, 11, 10, 34, 34, 9, 11, 12, 34])
sheet(wb, "Items", ["Id", "Name", "What it does", "Stat", "Per level", "Max level", "How to unlock"],
      items(), [12, 14, 46, 11, 38, 9, 34])
sheet(wb, "Crests", ["Id", "Name", "How to get", "Starting weapon", "Starting items", "Stat bonus (Basic tier)"],
      crests(), [10, 14, 40, 14, 16, 26])
sheet(wb, "Crest tiers", ["Tier", "Bonus multiplier", "How to get it by merging"],
      crest_tiers(), [10, 16, 46])
sheet(wb, "Crest box", ["Part", "Value", "Notes"], crest_box(), [18, 30, 44])
sheet(wb, "Balance enemies",
      ["Map", "Enemy"] + [f"Hp {m}:00" for m in MINUTES] + [f"Contact dps {m}:00" for m in MINUTES],
      balance_enemies(), [10, 14] + [10] * (2 * len(MINUTES)))
sheet(wb, "Balance weapons",
      ["Weapon", "Level", "Damage per hit", "Cooldown (s)", "Hits on one enemy per use", "Damage per second on one enemy",
       f"Enemies hit per use (estimate: {cfg_value('Timeline', 'PeakCount'):g} enemies within {CROWD_RADIUS} studs)",
       "Damage per second on a crowd (estimate)"],
      balance_weapons(), [16, 7, 12, 12, 14, 16, 18, 16])
sheet(wb, "Balance hits", ["Weapon", "Level"] + [f"Hits to kill a Forest chaser at {m}:00" for m in MINUTES],
      balance_hits(), [16, 7] + [12] * len(MINUTES))
out = ROOT / "spreadsheets"
out.mkdir(exist_ok=True)
wb.save(out / "GameData.xlsx")
print("saved", out / "GameData.xlsx")
