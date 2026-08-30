import copy
import json
from collections import Counter
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
MAP_PATH = ROOT / "data" / "maps" / "test_map_bonadesk_large_01.json"
UNITS_PATH = ROOT / "data" / "units.json"
REPORT_PATH = ROOT / "reports" / "add_large_map_units_report.md"

BLOCKED_TERRAINS = {"lake", "ocean_shallow", "ocean_deep", "high_mountain"}
ENGINEER_CHARGE_FIELD = "road_build_charges_remaining"

UNIT_ID_MAP = {
    "engineer": "engineer",
    "conscript_militia": "kingdom_militia",
    "apprentice_archer": "novice_archer",
    "provincial_cavalry": "provincial_cavalry",
    "clan_warrior": "clan_warrior",
    "zuri_blowgunner": "clan_archer",
    "barbarian_rider": "clan_raider",
}

REQUESTED_UNITS = [
    ("kingdom", "engineer", [(27, 34)]),
    ("kingdom", "conscript_militia", [
        (31, 33), (31, 37), (33, 37), (33, 38), (24, 29),
        (23, 31), (22, 34), (21, 35), (21, 36), (19, 38),
    ]),
    ("kingdom", "apprentice_archer", [
        (34, 36), (34, 37), (34, 38), (25, 29), (24, 30),
        (23, 34), (22, 35), (22, 36),
    ]),
    ("kingdom", "provincial_cavalry", [
        (30, 33), (35, 37), (28, 36), (28, 38), (29, 37),
        (30, 37), (25, 31), (26, 28), (24, 33), (20, 38),
        (21, 38), (22, 38), (21, 39), (22, 39),
    ]),
    ("clan", "clan_warrior", [
        (10, 43), (19, 35), (19, 34), (20, 33), (17, 40),
        (19, 32), (19, 31),
    ]),
    ("clan", "zuri_blowgunner", [
        (9, 43), (18, 35), (17, 36), (18, 31), (18, 33), (18, 32),
    ]),
    ("clan", "barbarian_rider", [
        (9, 44), (10, 42), (30, 40), (30, 41), (29, 41),
        (28, 41), (27, 41), (27, 42), (28, 42), (17, 37),
        (17, 38), (19, 33),
    ]),
]


def load_json(path):
    with path.open("r", encoding="utf-8") as f:
        return json.load(f)


def dump_json(path, data):
    with path.open("w", encoding="utf-8") as f:
        json.dump(data, f, ensure_ascii=False, indent=2)
        f.write("\n")


def unit_faction(unit_defs, unit_id):
    return unit_defs[unit_id].get("faction", "")


def entry_faction(unit_defs, entry):
    unit_id = entry.get("unit_id")
    if unit_id not in unit_defs:
        return ""
    return unit_faction(unit_defs, unit_id)


def only_pagel_owner_changed(cities_before, cities_after):
    if len(cities_before) != len(cities_after):
        return False
    for before, after in zip(cities_before, cities_after):
        reduced_before = dict(before)
        reduced_after = dict(after)
        if before.get("id") == "pagel_town":
            reduced_before["owner"] = "clan"
        if reduced_before != reduced_after:
            return False
    return True


def write_report(
    pagel_before,
    pagel_after,
    added_entries,
    skipped,
    unchanged_checks,
):
    by_faction = Counter(item["faction"] for item in added_entries)
    by_unit = Counter(item["unit_id"] for item in added_entries)

    lines = [
        "# Add Large Map Units Report",
        "",
        f"- pagel_town owner before: `{pagel_before}`",
        f"- pagel_town owner after: `{pagel_after}`",
        f"- added units total: {len(added_entries)}",
        f"- engineer charge field: `{ENGINEER_CHARGE_FIELD}`",
        "",
        "## Added By Faction",
    ]
    if by_faction:
        for faction, count in sorted(by_faction.items()):
            lines.append(f"- `{faction}`: {count}")
    else:
        lines.append("- none")

    lines.extend(["", "## Added By Unit Type"])
    if by_unit:
        for unit_id, count in sorted(by_unit.items()):
            lines.append(f"- `{unit_id}`: {count}")
    else:
        lines.append("- none")

    lines.extend(["", "## Unit Id Mapping"])
    for requested, actual in sorted(UNIT_ID_MAP.items()):
        lines.append(f"- `{requested}` -> `{actual}`")

    lines.extend(["", "## Skipped Units"])
    if skipped:
        for item in skipped:
            lines.append(
                "- "
                f"`{item['requested_type']}` as `{item['unit_id']}` "
                f"at ({item['q']}, {item['r']}): {item['reason']}"
            )
    else:
        lines.append("- none")

    lines.extend(["", "## Change Guards"])
    for label, unchanged in unchanged_checks:
        value = "yes" if unchanged else "no"
        lines.append(f"- {label}: {value}")
    lines.append("- modified GDScript: no")
    lines.append("")

    REPORT_PATH.parent.mkdir(parents=True, exist_ok=True)
    REPORT_PATH.write_text("\n".join(lines), encoding="utf-8")


def main():
    data = load_json(MAP_PATH)
    unit_defs = load_json(UNITS_PATH)

    missing_ids = sorted({actual for actual in UNIT_ID_MAP.values() if actual not in unit_defs})
    if missing_ids:
        raise SystemExit(f"Missing unit ids in data/units.json: {missing_ids}")

    required_factions = {"kingdom", "clan"}
    available_factions = {unit.get("faction") for unit in unit_defs.values()}
    if not required_factions.issubset(available_factions):
        raise SystemExit(f"Missing required factions: {sorted(required_factions - available_factions)}")

    tiles_before = copy.deepcopy(data.get("tiles", []))
    edges_before = copy.deepcopy(data.get("edges", []))
    provinces_before = copy.deepcopy(data.get("provinces", []))
    cities_before = copy.deepcopy(data.get("cities", []))

    tile_lookup = {}
    for tile in data.get("tiles", []):
        tile_lookup[(tile.get("q"), tile.get("r"))] = tile

    pagel_city = None
    for city in data.get("cities", []):
        if city.get("id") == "pagel_town":
            pagel_city = city
            break
    if pagel_city is None:
        raise SystemExit("pagel_town not found in cities[]")

    pagel_before = pagel_city.get("owner")
    pagel_city["owner"] = "clan"
    pagel_after = pagel_city.get("owner")

    initial_units = data.setdefault("initial_units", [])
    occupied = {}
    for unit in initial_units:
        key = (unit.get("q"), unit.get("r"))
        occupied.setdefault(key, []).append(unit)

    skipped = []
    added_entries = []

    for requested_faction, requested_type, coords in REQUESTED_UNITS:
        unit_id = UNIT_ID_MAP[requested_type]
        actual_faction = unit_faction(unit_defs, unit_id)
        if actual_faction != requested_faction:
            raise SystemExit(
                f"Faction mismatch for {unit_id}: expected {requested_faction}, got {actual_faction}"
            )

        for q, r in coords:
            tile = tile_lookup.get((q, r))
            skip_item = {
                "requested_type": requested_type,
                "unit_id": unit_id,
                "q": q,
                "r": r,
                "reason": "",
            }

            if tile is None:
                skip_item["reason"] = "tile not found"
                skipped.append(skip_item)
                continue

            terrain = tile.get("terrain")
            if terrain in BLOCKED_TERRAINS:
                skip_item["reason"] = f"blocked terrain `{terrain}`"
                skipped.append(skip_item)
                continue

            existing_here = occupied.get((q, r), [])
            duplicate = any(
                existing.get("unit_id") == unit_id
                and entry_faction(unit_defs, existing) == requested_faction
                for existing in existing_here
            )
            if duplicate:
                skip_item["reason"] = "same faction and unit already exists"
                skipped.append(skip_item)
                continue

            if existing_here:
                occupants = [existing.get("unit_id", "<unknown>") for existing in existing_here]
                skip_item["reason"] = f"occupied by {occupants}"
                skipped.append(skip_item)
                continue

            new_unit = {"unit_id": unit_id, "q": q, "r": r}
            if unit_id == "engineer":
                new_unit[ENGINEER_CHARGE_FIELD] = 6
            initial_units.append(new_unit)
            occupied.setdefault((q, r), []).append(new_unit)
            added_entries.append({
                "unit_id": unit_id,
                "faction": requested_faction,
                "q": q,
                "r": r,
            })

    unchanged_checks = [
        ("modified tiles", data.get("tiles", []) != tiles_before),
        ("modified terrain", any(
            before.get("terrain") != after.get("terrain")
            for before, after in zip(tiles_before, data.get("tiles", []))
        ) or len(data.get("tiles", [])) != len(tiles_before)),
        ("modified road", any(
            before.get("road") != after.get("road")
            for before, after in zip(tiles_before, data.get("tiles", []))
        ) or len(data.get("tiles", [])) != len(tiles_before)),
        ("modified edges", data.get("edges", []) != edges_before),
        ("modified provinces", data.get("provinces", []) != provinces_before),
        ("only pagel_town owner changed in cities", only_pagel_owner_changed(cities_before, data.get("cities", []))),
    ]

    guard_failures = [
        label for label, value in unchanged_checks
        if label.startswith("modified") and value
    ]
    if guard_failures:
        raise SystemExit(f"Unexpected guarded changes: {guard_failures}")
    if not unchanged_checks[-1][1]:
        raise SystemExit("Unexpected city changes detected")

    dump_json(MAP_PATH, data)

    report_checks = [
        ("modified tiles", False),
        ("modified terrain", False),
        ("modified road", False),
        ("modified edges", False),
        ("modified provinces", False),
        ("only pagel_town owner changed in cities", True),
    ]
    write_report(
        pagel_before,
        pagel_after,
        added_entries,
        skipped,
        report_checks,
    )

    print(f"pagel_town owner: {pagel_before} -> {pagel_after}")
    print(f"added units: {len(added_entries)}")
    print(f"skipped units: {len(skipped)}")
    print(f"report: {REPORT_PATH}")


if __name__ == "__main__":
    main()
