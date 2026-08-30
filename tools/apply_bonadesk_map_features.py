"""Add city, road, and river features to the Bonadesk large map."""

from __future__ import annotations

import csv
import heapq
import json
import math
import shutil
from collections import Counter
from pathlib import Path
from typing import Any

from PIL import Image, ImageDraw, ImageFont


ROOT = Path(__file__).resolve().parents[1]
MAP_PATH = ROOT / "data/maps/test_map_bonadesk_large_01.json"
BACKUP_PATH = ROOT / "data/maps/test_map_bonadesk_large_01.before_features.json"
CSV_PATH = ROOT / "reports/map_rect_hex_centers.csv"
PREVIEW_PATH = ROOT / "reports/test_map_bonadesk_large_01_features_preview.png"
REPORT_PATH = ROOT / "reports/test_map_bonadesk_large_01_features_report.md"
TABLE_PATH = ROOT / "reports/test_map_bonadesk_large_01_city_road_river_table.csv"

WATER = {"lake", "ocean_shallow", "ocean_deep"}
BLOCKED = WATER | {"high_mountain"}
ROAD_ALLOWED = {
    "plain",
    "sand",
    "dune",
    "oasis",
    "forest",
    "rainforest",
    "hill",
    "forest_hill",
    "rainforest_hill",
    "mountain",
    "city",
}
ROAD_COST = {
    "plain": 1.0,
    "city": 0.8,
    "sand": 1.2,
    "oasis": 1.0,
    "dune": 1.5,
    "forest": 2.1,
    "rainforest": 2.4,
    "hill": 2.0,
    "forest_hill": 3.0,
    "rainforest_hill": 3.4,
    "mountain": 4.2,
}
DIRECTIONS = [(1, 0), (1, -1), (0, -1), (-1, 0), (-1, 1), (0, 1)]
TERRAIN_COLORS = {
    "plain": (141, 205, 94),
    "sand": (218, 190, 111),
    "dune": (194, 160, 86),
    "oasis": (83, 181, 117),
    "forest": (59, 137, 68),
    "rainforest": (20, 117, 86),
    "hill": (111, 138, 77),
    "forest_hill": (70, 112, 72),
    "rainforest_hill": (30, 92, 72),
    "mountain": (148, 151, 153),
    "high_mountain": (91, 95, 101),
    "lake": (90, 167, 230),
    "ocean_shallow": (77, 158, 220),
    "ocean_deep": (31, 86, 155),
    "city": (215, 89, 71),
}

CITY_SPECS = [
    {
        "id": "bonadesk",
        "name": "\u5510\u7eb3\u5fb7\u65af\u514b",
        "qr": (32, 35),
        "owner": "kingdom",
        "is_capital": True,
        "city_type": "kingdom_capital",
        "max_city_level": 6,
        "city_level": 4,
        "defense_level": 4,
        "defense_hp": 240,
        "gold": 30,
        "buildings": {"market": 0, "housing": 0, "blacksmith": 0, "stable": 0, "magic_academy": 0},
    },
    {
        "id": "pagel_town",
        "name": "\u5e15\u683c\u5c14\u9547",
        "qr": (13, 46),
        "owner": "kingdom",
        "is_capital": False,
        "city_type": "neutral_town",
        "max_city_level": 3,
        "city_level": 2,
        "defense_level": 2,
        "defense_hp": 110,
        "gold": 15,
        "buildings": {"market": 0, "housing": 0, "blacksmith": 0, "stable": 0, "magic_academy": 0, "wall": 1},
    },
    {
        "id": "heartbreak_fort",
        "name": "\u4f24\u5fc3\u5821",
        "qr": (48, 19),
        "owner": "neutral",
        "is_capital": False,
        "city_type": "neutral_town",
        "max_city_level": 4,
        "city_level": 3,
        "defense_level": 3,
        "defense_hp": 160,
        "gold": 20,
        "buildings": {"market": 0, "housing": 0, "blacksmith": 0, "stable": 0, "magic_academy": 0, "wall": 1},
    },
]
UNCERTAIN_CITIES = [
    ("early_land_hall_candidate", "\u524d\u8fdb\u5385", "approx q/r near 18,33; needs owner/type confirmation"),
    ("duobu_fort_candidate", "\u591a\u54fa\u5821", "approx east side; nearest annotated core was outside current valid tile lookup"),
    ("bridge_town_candidate", "\u6865\u6811\u9547", "approx q/r near 52,1; top-edge placement needs confirmation"),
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


def backup_map() -> Path:
    if BACKUP_PATH.exists():
        return BACKUP_PATH
    shutil.copy2(MAP_PATH, BACKUP_PATH)
    return BACKUP_PATH


def read_center_mapping() -> dict[tuple[int, int], dict[str, Any]]:
    with CSV_PATH.open("r", encoding="utf-8", newline="") as f:
        rows = list(csv.DictReader(f))
    parsed = []
    for row in rows:
        raw_q = row.get("q") or row.get("axial_q") or row.get("q_raw")
        raw_r = row.get("r") or row.get("axial_r") or row.get("r_raw")
        parsed.append(
            {
                "q_raw": int(raw_q),
                "r_raw": int(raw_r),
                "center_x": float(row["center_x"]),
                "center_y": float(row["center_y"]),
            }
        )
    q_shift = max(0, -min(row["q_raw"] for row in parsed))
    r_shift = max(0, -min(row["r_raw"] for row in parsed))
    return {(row["q_raw"] + q_shift, row["r_raw"] + r_shift): row for row in parsed}


def neighbors(qr: tuple[int, int]) -> list[tuple[int, int]]:
    q, r = qr
    return [(q + dq, r + dr) for dq, dr in DIRECTIONS]


def distance(a: tuple[int, int], b: tuple[int, int]) -> int:
    aq, ar = a
    bq, br = b
    return int((abs(aq - bq) + abs((aq + ar) - (bq + br)) + abs(ar - br)) / 2)


def nearest_buildable(start: tuple[int, int], terrain: dict[tuple[int, int], str]) -> tuple[int, int]:
    if terrain.get(start) and terrain[start] not in BLOCKED:
        return start
    seen = {start}
    queue = [start]
    while queue:
        current = queue.pop(0)
        for nxt in neighbors(current):
            if nxt in seen:
                continue
            seen.add(nxt)
            if terrain.get(nxt) and terrain[nxt] not in BLOCKED:
                return nxt
            queue.append(nxt)
    raise RuntimeError(f"No buildable tile near {start}")


def make_city(spec: dict[str, Any], qr: tuple[int, int], terrain: dict[tuple[int, int], str]) -> dict[str, Any]:
    q, r = qr
    return {
        "id": spec["id"],
        "name": spec["name"],
        "q": q,
        "r": r,
        "owner": spec["owner"],
        "base_terrain": terrain[qr],
        "is_capital": spec["is_capital"],
        "city_type": spec["city_type"],
        "max_city_level": spec["max_city_level"],
        "city_level": spec["city_level"],
        "defense_level": spec["defense_level"],
        "defense_hp": spec["defense_hp"],
        "defense_max_hp": spec["defense_hp"],
        "is_besieged": False,
        "income": {"gold": spec["gold"], "iron": 0, "horse": 0, "crystal": 0, "science": 0, "saltpeter": 0},
        "buildings": spec["buildings"],
    }


def astar(start: tuple[int, int], goal: tuple[int, int], terrain: dict[tuple[int, int], str]) -> list[tuple[int, int]]:
    frontier = [(0.0, start)]
    came_from: dict[tuple[int, int], tuple[int, int] | None] = {start: None}
    cost_so_far = {start: 0.0}
    while frontier:
        _, current = heapq.heappop(frontier)
        if current == goal:
            break
        for nxt in neighbors(current):
            terrain_id = terrain.get(nxt)
            if terrain_id not in ROAD_ALLOWED:
                continue
            new_cost = cost_so_far[current] + ROAD_COST.get(terrain_id, 2.5)
            if nxt not in cost_so_far or new_cost < cost_so_far[nxt]:
                cost_so_far[nxt] = new_cost
                heapq.heappush(frontier, (new_cost + distance(nxt, goal) * 1.05, nxt))
                came_from[nxt] = current
    if goal not in came_from:
        raise RuntimeError(f"No road path from {start} to {goal}")
    path = [goal]
    current = goal
    while came_from[current] is not None:
        current = came_from[current]  # type: ignore[assignment]
        path.append(current)
    return list(reversed(path))


def edge_key(a: tuple[int, int], b: tuple[int, int]) -> tuple[tuple[int, int], tuple[int, int]]:
    return (a, b) if a <= b else (b, a)


def build_river_edges(
    waypoints: list[tuple[int, int]], terrain: dict[tuple[int, int], str], roads: set[tuple[int, int]]
) -> list[dict[str, Any]]:
    edges = []
    seen = set()
    for a, b in zip(waypoints, waypoints[1:]):
        if b not in neighbors(a):
            raise RuntimeError(f"River waypoint is not adjacent: {a}->{b}")
        if terrain.get(a) in WATER or terrain.get(b) in WATER:
            continue
        key = edge_key(a, b)
        if key in seen:
            continue
        seen.add(key)
        edges.append({"from": [a[0], a[1]], "to": [b[0], b[1]], "type": "river", "bridge": a in roads or b in roads})
    return edges


def validate(data: dict[str, Any], terrain: dict[tuple[int, int], str], original_tile_count: int) -> list[str]:
    errors = []
    qrs = [(int(tile["q"]), int(tile["r"])) for tile in data["tiles"]]
    tile_set = set(qrs)
    if len(qrs) != len(tile_set):
        errors.append("duplicate tile q/r found")
    if len(qrs) != original_tile_count:
        errors.append(f"tile count changed from {original_tile_count} to {len(qrs)}")
    for city in data.get("cities", []):
        qr = (int(city["q"]), int(city["r"]))
        if qr not in tile_set:
            errors.append(f"city {city['id']} missing tile {qr}")
        if terrain.get(qr) in BLOCKED:
            errors.append(f"city {city['id']} on blocked terrain {terrain.get(qr)}")
    for tile in data["tiles"]:
        qr = (int(tile["q"]), int(tile["r"]))
        if tile.get("road") is True and terrain[qr] in BLOCKED:
            errors.append(f"road on blocked terrain {qr} {terrain[qr]}")
    seen_edges = set()
    for edge in data.get("edges", []):
        if edge.get("type") != "river":
            continue
        a = tuple(edge["from"])
        b = tuple(edge["to"])
        if a not in tile_set or b not in tile_set:
            errors.append(f"river edge has missing tile {a}->{b}")
        if b not in neighbors(a):
            errors.append(f"river edge is not adjacent {a}->{b}")
        if terrain.get(a) in WATER or terrain.get(b) in WATER:
            errors.append(f"river edge touches water {a}->{b}")
        key = edge_key(a, b)
        if key in seen_edges:
            errors.append(f"duplicate river edge {a}->{b}")
        seen_edges.add(key)
    return errors


def axial_to_pixel(q: int, r: int, size: float) -> tuple[float, float]:
    return size * math.sqrt(3.0) * (q + r / 2.0), size * 1.5 * r


def draw_preview(data: dict[str, Any], cities: list[dict[str, Any]]) -> None:
    size = 9.0
    centers = {(int(t["q"]), int(t["r"])): axial_to_pixel(int(t["q"]), int(t["r"]), size) for t in data["tiles"]}
    xs = [p[0] for p in centers.values()]
    ys = [p[1] for p in centers.values()]
    pad = 30
    min_x, max_x = min(xs), max(xs)
    min_y, max_y = min(ys), max(ys)
    img = Image.new("RGB", (int(max_x - min_x + pad * 2), int(max_y - min_y + pad * 2)), (20, 24, 22))
    draw = ImageDraw.Draw(img)

    def screen(qr: tuple[int, int]) -> tuple[float, float]:
        x, y = centers[qr]
        return x - min_x + pad, y - min_y + pad

    def hex_poly(cx: float, cy: float) -> list[tuple[float, float]]:
        return [
            (cx + size * math.cos(math.radians(60 * i - 30)), cy + size * math.sin(math.radians(60 * i - 30)))
            for i in range(6)
        ]

    for tile in data["tiles"]:
        qr = (int(tile["q"]), int(tile["r"]))
        cx, cy = screen(qr)
        draw.polygon(hex_poly(cx, cy), fill=TERRAIN_COLORS.get(tile["terrain"], (160, 160, 160)), outline=(32, 45, 32))
    for tile in data["tiles"]:
        if tile.get("road") is True:
            cx, cy = screen((int(tile["q"]), int(tile["r"])))
            draw.ellipse((cx - 2, cy - 2, cx + 2, cy + 2), fill=(116, 82, 55))
    for edge in data.get("edges", []):
        if edge.get("type") != "river":
            continue
        ax, ay = screen(tuple(edge["from"]))
        bx, by = screen(tuple(edge["to"]))
        draw.line((ax, ay, bx, by), fill=(40, 115, 215), width=3)
        if edge.get("bridge"):
            mx, my = (ax + bx) * 0.5, (ay + by) * 0.5
            draw.rectangle((mx - 2, my - 2, mx + 2, my + 2), fill=(245, 220, 145))
    font = ImageFont.load_default()
    for city in cities:
        cx, cy = screen((int(city["q"]), int(city["r"])))
        draw.ellipse((cx - 6, cy - 6, cx + 6, cy + 6), fill=(230, 48, 40), outline=(255, 245, 180), width=2)
        draw.text((cx + 7, cy - 7), city["id"], fill=(255, 255, 255), font=font)
    img.save(PREVIEW_PATH)


def write_table(data: dict[str, Any], cities: list[dict[str, Any]], river_edges: list[dict[str, Any]]) -> None:
    terrain = {(int(t["q"]), int(t["r"])): t["terrain"] for t in data["tiles"]}
    road_tiles = sorted((int(t["q"]), int(t["r"])) for t in data["tiles"] if t.get("road") is True)
    with TABLE_PATH.open("w", encoding="utf-8", newline="") as f:
        writer = csv.writer(f)
        writer.writerow(["kind", "id", "name", "q", "r", "from_q", "from_r", "to_q", "to_r", "extra"])
        for city in cities:
            writer.writerow(["city", city["id"], city["name"], city["q"], city["r"], "", "", "", "", city["base_terrain"]])
        for q, r in road_tiles:
            writer.writerow(["road", "", "", q, r, "", "", "", "", terrain[(q, r)]])
        for edge in river_edges:
            writer.writerow([
                "river",
                "",
                "",
                "",
                "",
                edge["from"][0],
                edge["from"][1],
                edge["to"][0],
                edge["to"][1],
                f"bridge={edge.get('bridge') is True}",
            ])


def write_report(
    data: dict[str, Any],
    cities: list[dict[str, Any]],
    road_paths: dict[str, list[tuple[int, int]]],
    river_edges: list[dict[str, Any]],
    errors: list[str],
    backup: Path,
) -> None:
    terrain = {(int(t["q"]), int(t["r"])): t["terrain"] for t in data["tiles"]}
    road_tiles = {(int(t["q"]), int(t["r"])) for t in data["tiles"] if t.get("road") is True}
    illegal_roads = [qr for qr in road_tiles if terrain[qr] in BLOCKED]
    non_adjacent = [edge for edge in river_edges if tuple(edge["to"]) not in neighbors(tuple(edge["from"]))]
    water_edges = [edge for edge in river_edges if terrain.get(tuple(edge["from"])) in WATER or terrain.get(tuple(edge["to"])) in WATER]
    duplicate = len(data["tiles"]) != len({(t["q"], t["r"]) for t in data["tiles"]})
    bridges = sum(1 for edge in river_edges if edge.get("bridge") is True)
    terrain_counts = Counter(t["terrain"] for t in data["tiles"])

    lines = [
        "# Bonadesk Large Map Feature Pass",
        "",
        f"- backup: `{rel(backup)}`",
        f"- map: `{rel(MAP_PATH)}`",
        f"- preview: `{rel(PREVIEW_PATH)}`",
        f"- table: `{rel(TABLE_PATH)}`",
        "",
        "## Cities",
        "",
        "| id | name | q | r | owner | base_terrain | city_level | defense_level |",
        "| --- | --- | ---: | ---: | --- | --- | ---: | ---: |",
    ]
    for city in cities:
        lines.append(
            f"| {city['id']} | {city['name']} | {city['q']} | {city['r']} | {city['owner']} | "
            f"{city['base_terrain']} | {city['city_level']} | {city['defense_level']} |"
        )
    lines += [
        "",
        "## Roads",
        "",
        f"- road tile count: {len(road_tiles)}",
        f"- illegal road terrain count: {len(illegal_roads)}",
        "- connections:",
    ]
    for name, path in road_paths.items():
        lines.append(f"  - {name}: {len(path)} tiles, {path[0]} -> {path[-1]}")
    lines += [
        "",
        "## Rivers",
        "",
        f"- river edge count: {len(river_edges)}",
        f"- bridge=true count: {bridges}",
        f"- non-adjacent river edges: {len(non_adjacent)}",
        f"- river edges touching water: {len(water_edges)}",
        "",
        "## JSON Validation",
        "",
        f"- tiles: {len(data['tiles'])}",
        f"- cities: {len(data.get('cities', []))}",
        f"- edges: {len(data.get('edges', []))}",
        f"- duplicate q/r: {'yes' if duplicate else 'no'}",
        f"- validation errors: {len(errors)}",
        f"- terrain counts: {dict(sorted(terrain_counts.items()))}",
        "",
        "## Needs Manual Confirmation",
        "",
        "| candidate | label | note |",
        "| --- | --- | --- |",
    ]
    for candidate, label, note in UNCERTAIN_CITIES:
        lines.append(f"| {candidate} | {label} | {note} |")
    lines += [
        "",
        "## Notes",
        "",
        "- Initial units were not added.",
        "- Province borders and province buildings were not added.",
        "- Roads are first-pass A* routes over legal land terrain.",
        "- Rivers are first-pass adjacent hex edges and avoid water-touching edges.",
    ]
    if errors:
        lines += ["", "## Validation Errors", ""]
        lines.extend(f"- {error}" for error in errors)
    REPORT_PATH.write_text("\n".join(lines) + "\n", encoding="utf-8")


def main() -> int:
    backup = backup_map()
    data = load_json(backup)
    original_tile_count = len(data["tiles"])
    _center_mapping = read_center_mapping()

    tile_lookup = {(int(tile["q"]), int(tile["r"])): tile for tile in data["tiles"]}
    terrain = {qr: str(tile["terrain"]) for qr, tile in tile_lookup.items()}

    cities = []
    for spec in CITY_SPECS:
        qr = nearest_buildable(spec["qr"], terrain)
        city = make_city(spec, qr, terrain)
        cities.append(city)
        tile_lookup[qr]["terrain"] = "city"
        terrain[qr] = "city"

    data["cities"] = cities
    data["initial_units"] = []

    road_targets = {
        "bonadesk_to_pagel_town": ((cities[0]["q"], cities[0]["r"]), (cities[1]["q"], cities[1]["r"])),
        "bonadesk_to_heartbreak_fort": ((cities[0]["q"], cities[0]["r"]), (cities[2]["q"], cities[2]["r"])),
        "bonadesk_to_east_pass": ((cities[0]["q"], cities[0]["r"]), nearest_buildable((60, 23), terrain)),
        "bonadesk_to_northeast_pass": ((cities[0]["q"], cities[0]["r"]), nearest_buildable((52, 1), terrain)),
    }
    road_paths = {}
    road_tiles = set()
    for name, (start, goal) in road_targets.items():
        path = astar(start, goal, terrain)
        road_paths[name] = path
        road_tiles.update(path)
    for qr in road_tiles:
        tile_lookup[qr]["road"] = True

    river_waypoints = [
        (52, 4),
        (51, 5),
        (50, 6),
        (49, 7),
        (49, 8),
        (48, 9),
        (47, 10),
        (47, 11),
        (46, 12),
        (45, 13),
        (45, 14),
        (44, 15),
        (43, 16),
        (43, 17),
        (42, 18),
        (41, 19),
        (41, 20),
        (40, 21),
        (39, 22),
        (39, 23),
        (38, 24),
        (37, 25),
        (37, 26),
        (36, 27),
        (35, 28),
        (35, 29),
        (34, 30),
        (33, 31),
        (32, 32),
        (31, 33),
        (31, 34),
        (30, 35),
        (29, 36),
        (28, 37),
        (28, 38),
        (27, 39),
        (26, 40),
        (26, 41),
        (25, 42),
        (24, 43),
    ]
    river_edges = build_river_edges(river_waypoints, terrain, road_tiles)
    data["edges"] = river_edges
    data["provinces"] = data.get("provinces", [])

    errors = validate(data, terrain, original_tile_count)
    if errors:
        for error in errors:
            print(f"ERROR: {error}")
        return 1

    write_json(MAP_PATH, data)
    draw_preview(data, cities)
    write_table(data, cities, river_edges)
    write_report(data, cities, road_paths, river_edges, errors, backup)

    print(f"backup={rel(backup)}")
    print(f"cities={len(cities)}")
    print(f"road_tiles={len(road_tiles)}")
    print(f"river_edges={len(river_edges)}")
    print(f"bridges={sum(1 for edge in river_edges if edge.get('bridge') is True)}")
    print(f"preview={rel(PREVIEW_PATH)}")
    print(f"report={rel(REPORT_PATH)}")
    print(f"table={rel(TABLE_PATH)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
