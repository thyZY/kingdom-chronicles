"""Repair one JSON tail comma, then add/update one test province."""

from __future__ import annotations

import copy
import json
from collections import Counter
from pathlib import Path
from typing import Any


ROOT = Path(__file__).resolve().parents[1]
MAP_PATH = ROOT / "data/maps/test_map_bonadesk_large_01.json"
REPORT_PATH = ROOT / "reports/add_bonadesk_province_buildings_report.md"

PROVINCE_ID = "province_bonadesk_core"
PROVINCE_NAME = "\u5510\u7eb3\u5fb7\u65af\u514b\u884c\u7701"
BLOCKED_TERRAINS = {"lake", "ocean_shallow", "ocean_deep", "high_mountain"}

BUILDING_SPECS = [
    ("iron_mine", 28, 35),
    ("academy", 32, 33),
    ("farm", 27, 37),
    ("farm", 28, 37),
    ("farm", 27, 38),
    ("farm", 30, 30),
    ("farm", 29, 30),
    ("farm", 30, 29),
    ("farm", 12, 43),
    ("farm", 11, 44),
    ("saltpeter_mine", 25, 35),
    ("pasture", 28, 33),
    ("market", 30, 31),
    ("market", 11, 43),
    ("crystal_mine", 10, 41),
]


def rel(path: Path) -> str:
    return path.relative_to(ROOT).as_posix()


def load_json(path: Path) -> dict[str, Any]:
    with path.open("r", encoding="utf-8") as f:
        return json.load(f)


def write_json(path: Path, data: dict[str, Any]) -> None:
    with path.open("w", encoding="utf-8") as f:
        json.dump(data, f, ensure_ascii=False, indent=2)
        f.write("\n")


def hex_distance(a: tuple[int, int], b: tuple[int, int]) -> int:
    aq, ar = a
    bq, br = b
    return int((abs(aq - bq) + abs((aq + ar) - (bq + br)) + abs(ar - br)) / 2)


def radius_tiles(center: tuple[int, int], radius: int) -> set[tuple[int, int]]:
    q0, r0 = center
    result: set[tuple[int, int]] = set()
    for dq in range(-radius, radius + 1):
        for dr in range(-radius, radius + 1):
            qr = (q0 + dq, r0 + dr)
            if hex_distance(center, qr) <= radius:
                result.add(qr)
    return result


def building_object(building_type: str, q: int, r: int) -> dict[str, Any]:
    return {
        "building_type": building_type,
        "tile_key": f"{q},{r}",
        "q": q,
        "r": r,
        "level": 1,
        "pillaged": False,
    }


def terrain_stats(map_data: dict[str, Any]) -> dict[str, int]:
    return dict(Counter(str(tile.get("terrain", "")) for tile in map_data.get("tiles", [])))


def road_count(map_data: dict[str, Any]) -> int:
    return sum(1 for tile in map_data.get("tiles", []) if tile.get("road") is True)


def remove_edges_tail_comma() -> bool:
    text = MAP_PATH.read_text(encoding="utf-8")
    cities_index = text.find('"cities"')
    if cities_index < 0:
        return False
    close_index = text.rfind("]", 0, cities_index)
    if close_index < 0:
        return False
    comma_index = text.rfind(",", 0, close_index)
    if comma_index < 0:
        return False
    if text[comma_index + 1 : close_index].strip() != "":
        return False
    previous_index = comma_index - 1
    while previous_index >= 0 and text[previous_index].isspace():
        previous_index -= 1
    if previous_index < 0 or text[previous_index] != "}":
        return False
    MAP_PATH.write_text(text[:comma_index] + text[comma_index + 1 :], encoding="utf-8")
    return True


def stop_report(message: str, tail_comma_fixed: bool) -> None:
    REPORT_PATH.write_text(
        "\n".join(
            [
                "# Bonadesk Province Buildings Report",
                "",
                f"- edges_tail_comma_fixed: {str(tail_comma_fixed).lower()}",
                "- fallback_used: no",
                "- stopped: yes",
                f"- reason: {message}",
                "- modified_gdscript: no",
            ]
        )
        + "\n",
        encoding="utf-8",
    )


def write_report(
    province_action: str,
    tail_comma_fixed: bool,
    province_tile_count: int,
    building_count: int,
    building_rows: list[dict[str, Any]],
    skipped: list[dict[str, Any]],
    duplicates: list[dict[str, Any]],
    warnings: list[str],
    before_stats: dict[str, Any],
    after_stats: dict[str, Any],
) -> None:
    lines = [
        "# Bonadesk Province Buildings Report",
        "",
        f"- edges_tail_comma_fixed: {str(tail_comma_fixed).lower()}",
        "- fallback_used: no",
        f"- province_id: `{PROVINCE_ID}`",
        f"- province_action: {province_action}",
        f"- province_tiles: {province_tile_count}",
        f"- buildings_written: {building_count}",
        f"- skipped_coordinates: {len(skipped)}",
        f"- duplicate_buildings: {len(duplicates)}",
        f"- terrain_stats_unchanged: {str(before_stats['terrain'] == after_stats['terrain']).lower()}",
        f"- road_count_unchanged: {str(before_stats['roads'] == after_stats['roads']).lower()}",
        f"- edges_count_unchanged: {str(before_stats['edges'] == after_stats['edges']).lower()}",
        f"- cities_count_unchanged: {str(before_stats['cities'] == after_stats['cities']).lower()}",
        "- modified_gdscript: no",
        "",
        "## Buildings",
        "",
        "| type | q | r | terrain | exists | blocked | written | duplicate |",
        "| --- | ---: | ---: | --- | --- | --- | --- | --- |",
    ]
    for row in building_rows:
        lines.append(
            f"| {row['building_type']} | {row['q']} | {row['r']} | {row['terrain']} | "
            f"{str(row['exists']).lower()} | {str(row['blocked']).lower()} | "
            f"{str(row['written']).lower()} | {str(row['duplicate']).lower()} |"
        )

    lines += ["", "## Skipped", ""]
    if skipped:
        lines.extend(f"- {row['building_type']} at ({row['q']},{row['r']}): tile missing" for row in skipped)
    else:
        lines.append("- none")

    lines += ["", "## Duplicates", ""]
    if duplicates:
        lines.extend(f"- {row['building_type']} at ({row['q']},{row['r']}): duplicate tile building skipped" for row in duplicates)
    else:
        lines.append("- none")

    lines += ["", "## Warnings", ""]
    if warnings:
        lines.extend(f"- {warning}" for warning in warnings)
    else:
        lines.append("- none")

    REPORT_PATH.write_text("\n".join(lines) + "\n", encoding="utf-8")


def main() -> int:
    tail_comma_fixed = remove_edges_tail_comma()

    try:
        map_data = load_json(MAP_PATH)
    except json.JSONDecodeError as exc:
        stop_report(f"json.load failed after tail comma repair: {exc}", tail_comma_fixed)
        print(f"ERROR: json.load failed after tail comma repair: {exc}")
        return 1

    before_stats = {
        "terrain": terrain_stats(map_data),
        "roads": road_count(map_data),
        "edges": len(map_data.get("edges", [])),
        "cities": len(map_data.get("cities", [])),
    }
    original_guard = {
        "tiles": copy.deepcopy(map_data.get("tiles", [])),
        "edges": copy.deepcopy(map_data.get("edges", [])),
        "cities": copy.deepcopy(map_data.get("cities", [])),
        "initial_units": copy.deepcopy(map_data.get("initial_units", [])),
        "width": map_data.get("width"),
        "height": map_data.get("height"),
        "name": map_data.get("name"),
        "layout": map_data.get("layout"),
        "coordinate_system": map_data.get("coordinate_system"),
    }

    cities = map_data.get("cities", [])
    bonadesk = next((city for city in cities if city.get("id") == "bonadesk"), None)
    if bonadesk is None:
        stop_report("city id `bonadesk` was not found", tail_comma_fixed)
        print("ERROR: city id bonadesk was not found")
        return 1

    tile_lookup = {(int(tile["q"]), int(tile["r"])): tile for tile in map_data.get("tiles", [])}
    valid_land = {
        qr
        for qr, tile in tile_lookup.items()
        if str(tile.get("terrain", "")) not in BLOCKED_TERRAINS
    }

    building_rows: list[dict[str, Any]] = []
    buildings_by_tile: dict[tuple[int, int], dict[str, Any]] = {}
    duplicates: list[dict[str, Any]] = []
    skipped: list[dict[str, Any]] = []
    warnings: list[str] = []

    for building_type, q, r in BUILDING_SPECS:
        qr = (q, r)
        terrain = str(tile_lookup.get(qr, {}).get("terrain", ""))
        exists = qr in tile_lookup
        blocked = terrain in BLOCKED_TERRAINS
        row = {
            "building_type": building_type,
            "q": q,
            "r": r,
            "terrain": terrain if exists else "",
            "exists": exists,
            "blocked": blocked,
            "written": False,
            "duplicate": False,
        }
        if not exists:
            skipped.append(row)
            building_rows.append(row)
            continue
        if blocked:
            warnings.append(f"{building_type} at ({q},{r}) is on blocked terrain `{terrain}`")
        if qr in buildings_by_tile:
            row["duplicate"] = True
            duplicates.append(row)
            building_rows.append(row)
            continue
        buildings_by_tile[qr] = building_object(building_type, q, r)
        row["written"] = True
        building_rows.append(row)

    seed_points = {(int(bonadesk["q"]), int(bonadesk["r"]))}
    seed_points.update(buildings_by_tile.keys())
    province_tile_qrs: set[tuple[int, int]] = set()
    for point in seed_points:
        for qr in radius_tiles(point, 2):
            if qr in valid_land:
                province_tile_qrs.add(qr)

    province = {
        "province_id": PROVINCE_ID,
        "name": PROVINCE_NAME,
        "city_key": "bonadesk",
        "owner": "kingdom",
        "tiles": [{"q": q, "r": r} for q, r in sorted(province_tile_qrs, key=lambda item: (item[1], item[0]))],
        "building_capacity": 20,
        "town_capacity": 0,
        "buildings": [buildings_by_tile[qr] for qr in sorted(buildings_by_tile, key=lambda item: (item[1], item[0]))],
        "towns": [],
        "status": "normal",
    }

    provinces = list(map_data.get("provinces", []))
    province_action = "added"
    for index, existing in enumerate(provinces):
        if existing.get("province_id") == PROVINCE_ID:
            provinces[index] = province
            province_action = "updated"
            break
    else:
        provinces.append(province)
    map_data["provinces"] = provinces

    guard_after = {
        "tiles": map_data.get("tiles", []),
        "edges": map_data.get("edges", []),
        "cities": map_data.get("cities", []),
        "initial_units": map_data.get("initial_units", []),
        "width": map_data.get("width"),
        "height": map_data.get("height"),
        "name": map_data.get("name"),
        "layout": map_data.get("layout"),
        "coordinate_system": map_data.get("coordinate_system"),
    }
    if guard_after != original_guard:
        stop_report("guard failed: non-province map data changed", tail_comma_fixed)
        print("ERROR: guard failed: non-province map data changed")
        return 1

    after_stats = {
        "terrain": terrain_stats(map_data),
        "roads": road_count(map_data),
        "edges": len(map_data.get("edges", [])),
        "cities": len(map_data.get("cities", [])),
    }

    write_json(MAP_PATH, map_data)
    write_report(
        province_action,
        tail_comma_fixed,
        len(province["tiles"]),
        len(province["buildings"]),
        building_rows,
        skipped,
        duplicates,
        warnings,
        before_stats,
        after_stats,
    )

    print(f"edges_tail_comma_fixed={tail_comma_fixed}")
    print("fallback_used=no")
    print(f"province_id={PROVINCE_ID}")
    print(f"province_tiles={len(province['tiles'])}")
    print(f"buildings={len(province['buildings'])}")
    print(f"terrain_stats_unchanged={before_stats['terrain'] == after_stats['terrain']}")
    print(f"road_count_unchanged={before_stats['roads'] == after_stats['roads']}")
    print(f"edges_count_unchanged={before_stats['edges'] == after_stats['edges']}")
    print(f"cities_count_unchanged={before_stats['cities'] == after_stats['cities']}")
    print(f"report={rel(REPORT_PATH)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
