"""Rebuild Bonadesk large-map roads and rivers with shared-edge river preview."""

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
BACKUP_PATH = ROOT / "data/maps/test_map_bonadesk_large_01.before_edge_snap_roads_rivers.json"
CENTERS_CSV = ROOT / "reports/map_rect_hex_centers.csv"
TERRAINS_JSON = ROOT / "data/terrains.json"
PREVIEW_PATH = ROOT / "reports/test_map_bonadesk_large_01_roads_rivers_edge_preview.png"
REPORT_PATH = ROOT / "reports/test_map_bonadesk_large_01_roads_rivers_edge_report.md"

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
    "city": 1.0,
    "oasis": 1.0,
    "sand": 2.0,
    "dune": 2.0,
    "forest": 3.0,
    "rainforest": 3.0,
    "hill": 3.0,
    "forest_hill": 4.0,
    "rainforest_hill": 4.0,
    "mountain": 5.0,
}
DIRECTIONS = [(1, 0), (-1, 0), (0, 1), (0, -1), (1, -1), (-1, 1)]

MANUAL_ROAD_TARGETS = {
    "bonadesk_to_east_main_road": (57, 23),
    "bonadesk_to_north_main_road": (52, 1),
    "pagel_town_to_southwest_coast": (5, 52),
}

MANUAL_RIVER_WAYPOINTS = [
    [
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


def parse_color(value: str) -> tuple[int, int, int]:
    value = value.strip()
    if value.startswith("#") and len(value) == 7:
        return tuple(int(value[i : i + 2], 16) for i in (1, 3, 5))
    return (150, 150, 150)


def load_terrain_colors() -> dict[str, tuple[int, int, int]]:
    terrains = load_json(TERRAINS_JSON)
    return {terrain_id: parse_color(str(info.get("color", "#999999"))) for terrain_id, info in terrains.items()}


def read_center_mapping(valid_qrs: set[tuple[int, int]]) -> dict[tuple[int, int], tuple[float, float]]:
    rows = []
    with CENTERS_CSV.open("r", encoding="utf-8", newline="") as f:
        for row in csv.DictReader(f):
            raw_q = row.get("q") or row.get("axial_q") or row.get("q_raw")
            raw_r = row.get("r") or row.get("axial_r") or row.get("r_raw")
            rows.append(
                {
                    "q_raw": int(raw_q),
                    "r_raw": int(raw_r),
                    "center_x": float(row["center_x"]),
                    "center_y": float(row["center_y"]),
                }
            )
    q_shift = max(0, -min(row["q_raw"] for row in rows))
    r_shift = max(0, -min(row["r_raw"] for row in rows))
    centers = {}
    for row in rows:
        qr = (row["q_raw"] + q_shift, row["r_raw"] + r_shift)
        if qr in valid_qrs:
            centers[qr] = (row["center_x"], row["center_y"])
    return centers


def estimate_hex_size(centers: dict[tuple[int, int], tuple[float, float]]) -> float:
    samples = []
    for qr, center in centers.items():
        for nxt in neighbors(qr):
            if nxt not in centers:
                continue
            dx = centers[nxt][0] - center[0]
            dy = centers[nxt][1] - center[1]
            dist = math.hypot(dx, dy)
            if dist > 1.0:
                samples.append(dist / math.sqrt(3.0))
    if not samples:
        return 18.5
    samples.sort()
    return samples[len(samples) // 2]


def neighbors(qr: tuple[int, int]) -> list[tuple[int, int]]:
    q, r = qr
    return [(q + dq, r + dr) for dq, dr in DIRECTIONS]


def hex_distance(a: tuple[int, int], b: tuple[int, int]) -> int:
    aq, ar = a
    bq, br = b
    return int((abs(aq - bq) + abs((aq + ar) - (bq + br)) + abs(ar - br)) / 2)


def nearest_buildable(target: tuple[int, int], terrain: dict[tuple[int, int], str]) -> tuple[int, int]:
    if terrain.get(target) in ROAD_ALLOWED:
        return target
    seen = {target}
    queue = [target]
    while queue:
        current = queue.pop(0)
        for nxt in neighbors(current):
            if nxt in seen:
                continue
            seen.add(nxt)
            if terrain.get(nxt) in ROAD_ALLOWED:
                return nxt
            queue.append(nxt)
    raise RuntimeError(f"No buildable tile near {target}")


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
            new_cost = cost_so_far[current] + ROAD_COST.get(terrain_id, 3.0)
            if nxt not in cost_so_far or new_cost < cost_so_far[nxt]:
                cost_so_far[nxt] = new_cost
                heapq.heappush(frontier, (new_cost + hex_distance(nxt, goal) * 1.1, nxt))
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
    river_paths: list[list[tuple[int, int]]],
    terrain: dict[tuple[int, int], str],
    city_qrs: set[tuple[int, int]],
    road_tiles: set[tuple[int, int]],
) -> tuple[list[dict[str, Any]], list[str]]:
    edges = []
    seen = set()
    notes = []
    for path_index, path in enumerate(river_paths, 1):
        for a, b in zip(path, path[1:]):
            if b not in neighbors(a):
                notes.append(f"river_{path_index}: skipped non-adjacent waypoint {a}->{b}")
                continue
            if a in city_qrs or b in city_qrs:
                notes.append(f"river_{path_index}: skipped city-core edge {a}->{b}")
                continue
            if terrain.get(a) in WATER or terrain.get(b) in WATER:
                notes.append(f"river_{path_index}: skipped water-touching edge {a}->{b}")
                continue
            key = edge_key(a, b)
            if key in seen:
                continue
            seen.add(key)
            bridge = a in road_tiles and b in road_tiles
            edges.append({"from": [a[0], a[1]], "to": [b[0], b[1]], "type": "river", "bridge": bridge})
    return edges, notes


def hex_corners(center: tuple[float, float], size: float) -> list[tuple[float, float]]:
    cx, cy = center
    return [
        (cx + size * math.cos(math.radians(60 * i - 30)), cy + size * math.sin(math.radians(60 * i - 30)))
        for i in range(6)
    ]


def shared_edge_segment(
    a: tuple[int, int],
    b: tuple[int, int],
    centers: dict[tuple[int, int], tuple[float, float]],
    size: float,
) -> tuple[tuple[float, float], tuple[float, float]]:
    corners_a = hex_corners(centers[a], size)
    corners_b = hex_corners(centers[b], size)
    pairs = []
    for ca in corners_a:
        for cb in corners_b:
            pairs.append((math.hypot(ca[0] - cb[0], ca[1] - cb[1]), ca, cb))
    pairs.sort(key=lambda item: item[0])
    p1 = ((pairs[0][1][0] + pairs[0][2][0]) * 0.5, (pairs[0][1][1] + pairs[0][2][1]) * 0.5)
    p2 = ((pairs[1][1][0] + pairs[1][2][0]) * 0.5, (pairs[1][1][1] + pairs[1][2][1]) * 0.5)
    return p1, p2


def build_preview(
    data: dict[str, Any],
    centers: dict[tuple[int, int], tuple[float, float]],
    hex_size: float,
    colors: dict[str, tuple[int, int, int]],
) -> None:
    xs = [xy[0] for xy in centers.values()]
    ys = [xy[1] for xy in centers.values()]
    pad = 40
    min_x, max_x = min(xs), max(xs)
    min_y, max_y = min(ys), max(ys)
    img = Image.new("RGB", (int(max_x - min_x + pad * 2), int(max_y - min_y + pad * 2)), (18, 22, 20))
    draw = ImageDraw.Draw(img)

    def screen(point: tuple[float, float]) -> tuple[float, float]:
        return point[0] - min_x + pad, point[1] - min_y + pad

    for tile in data["tiles"]:
        qr = (int(tile["q"]), int(tile["r"]))
        if qr not in centers:
            continue
        poly = [screen(pt) for pt in hex_corners(centers[qr], hex_size)]
        draw.polygon(poly, fill=colors.get(tile["terrain"], (145, 145, 145)), outline=(24, 39, 26))

    for tile in data["tiles"]:
        if tile.get("road") is not True:
            continue
        qr = (int(tile["q"]), int(tile["r"]))
        if qr in centers:
            cx, cy = screen(centers[qr])
            draw.ellipse((cx - 3, cy - 3, cx + 3, cy + 3), fill=(122, 78, 45))

    for edge in data.get("edges", []):
        if edge.get("type") != "river":
            continue
        a = tuple(edge["from"])
        b = tuple(edge["to"])
        if a not in centers or b not in centers:
            continue
        p1, p2 = shared_edge_segment(a, b, centers, hex_size)
        sp1 = screen(p1)
        sp2 = screen(p2)
        draw.line((sp1[0], sp1[1], sp2[0], sp2[1]), fill=(20, 95, 230), width=5)
        draw.line((sp1[0], sp1[1], sp2[0], sp2[1]), fill=(110, 190, 255), width=2)
        if edge.get("bridge"):
            mx = (sp1[0] + sp2[0]) * 0.5
            my = (sp1[1] + sp2[1]) * 0.5
            draw.rectangle((mx - 3, my - 3, mx + 3, my + 3), fill=(245, 220, 145))

    font = ImageFont.load_default()
    for city in data.get("cities", []):
        qr = (int(city["q"]), int(city["r"]))
        if qr not in centers:
            continue
        cx, cy = screen(centers[qr])
        draw.ellipse((cx - 7, cy - 7, cx + 7, cy + 7), fill=(230, 46, 38), outline=(255, 245, 190), width=2)
        draw.text((cx + 8, cy - 7), str(city["id"]), fill=(255, 255, 255), font=font)
    img.save(PREVIEW_PATH)


def validate(
    data: dict[str, Any],
    old_tile_count: int,
    terrain: dict[tuple[int, int], str],
    old_city_ids: list[str],
) -> list[str]:
    errors = []
    qrs = [(int(tile["q"]), int(tile["r"])) for tile in data["tiles"]]
    tile_set = set(qrs)
    if len(qrs) != old_tile_count:
        errors.append(f"tile count changed: {old_tile_count}->{len(qrs)}")
    if len(qrs) != len(tile_set):
        errors.append("duplicate tile q/r found")
    if [str(city["id"]) for city in data.get("cities", [])] != old_city_ids:
        errors.append("city ids changed")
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
            errors.append(f"river edge missing tile {a}->{b}")
        if b not in neighbors(a):
            errors.append(f"river edge is not adjacent {a}->{b}")
        if terrain.get(a) in WATER or terrain.get(b) in WATER:
            errors.append(f"river edge touches water {a}->{b}")
        key = edge_key(a, b)
        if key in seen_edges:
            errors.append(f"duplicate river edge {a}->{b}")
        seen_edges.add(key)
    return errors


def write_report(
    old_road_count: int,
    old_river_count: int,
    other_edge_count: int,
    road_paths: dict[str, list[tuple[int, int]]],
    river_edges: list[dict[str, Any]],
    river_notes: list[str],
    errors: list[str],
    hex_size: float,
) -> None:
    bridge_count = sum(1 for edge in river_edges if edge.get("bridge") is True)
    road_count = len({qr for path in road_paths.values() for qr in path})
    lines = [
        "# Bonadesk Roads/Rivers Edge Snap Fix",
        "",
        f"- backup: `{rel(BACKUP_PATH)}`",
        f"- preview: `{rel(PREVIEW_PATH)}`",
        f"- estimated_hex_size: {hex_size:.3f}",
        f"- removed old road tiles: {old_road_count}",
        f"- removed old river edges: {old_river_count}",
        f"- preserved non-river edges: {other_edge_count}",
        f"- new road tiles: {road_count}",
        f"- new river edges: {len(river_edges)}",
        f"- bridge=true edges: {bridge_count}",
        f"- used shared-edge snapping: yes",
        f"- used manual waypoint fallback: yes",
        f"- low-confidence river areas: none written; manual main channel only",
        f"- validation errors: {len(errors)}",
        "",
        "## Road Paths",
        "",
        "| path | from | to | length |",
        "| --- | --- | --- | ---: |",
    ]
    for name, path in road_paths.items():
        lines.append(f"| {name} | {path[0]} | {path[-1]} | {len(path)} |")
    lines += [
        "",
        "## River Paths",
        "",
        "| path | from | to | edge_count |",
        "| --- | --- | --- | ---: |",
    ]
    if river_edges:
        lines.append(
            f"| main_manual_edge_snapped | {tuple(river_edges[0]['from'])} | {tuple(river_edges[-1]['to'])} | {len(river_edges)} |"
        )
    lines += [
        "",
        "## Manual Confirmation",
        "",
        "- Confirm east and north road control points against the hand-marked layer.",
        "- Confirm the main river edge sequence follows the intended bank side near the central lake.",
        "- Confirm bridge locations where roads and the river both use adjacent tiles.",
    ]
    if river_notes:
        lines += ["", "## River Notes", ""]
        lines.extend(f"- {note}" for note in river_notes)
    if errors:
        lines += ["", "## Validation Errors", ""]
        lines.extend(f"- {error}" for error in errors)
    REPORT_PATH.write_text("\n".join(lines) + "\n", encoding="utf-8")


def main() -> int:
    backup = backup_map()
    data = load_json(backup)
    old_tile_count = len(data["tiles"])
    old_city_ids = [str(city["id"]) for city in data.get("cities", [])]
    old_road_count = sum(1 for tile in data["tiles"] if tile.get("road") is True)
    old_river_count = sum(1 for edge in data.get("edges", []) if edge.get("type") == "river")
    non_river_edges = [edge for edge in data.get("edges", []) if edge.get("type") != "river"]
    non_river_edge_count = len(non_river_edges)

    for tile in data["tiles"]:
        tile.pop("road", None)
    data["edges"] = list(non_river_edges)

    tile_lookup = {(int(tile["q"]), int(tile["r"])): tile for tile in data["tiles"]}
    terrain = {(int(tile["q"]), int(tile["r"])): str(tile["terrain"]) for tile in data["tiles"]}
    city_by_id = {str(city["id"]): (int(city["q"]), int(city["r"])) for city in data.get("cities", [])}
    city_qrs = set(city_by_id.values())

    road_targets: dict[str, tuple[tuple[int, int], tuple[int, int]]] = {}
    if "bonadesk" in city_by_id and "pagel_town" in city_by_id:
        road_targets["bonadesk_to_pagel_town"] = (city_by_id["bonadesk"], city_by_id["pagel_town"])
    if "bonadesk" in city_by_id and "heartbreak_fort" in city_by_id:
        road_targets["bonadesk_to_heartbreak_fort"] = (city_by_id["bonadesk"], city_by_id["heartbreak_fort"])
    if "bonadesk" in city_by_id:
        for name, target in MANUAL_ROAD_TARGETS.items():
            start = city_by_id["pagel_town"] if name.startswith("pagel_town") and "pagel_town" in city_by_id else city_by_id["bonadesk"]
            road_targets[name] = (start, nearest_buildable(target, terrain))

    road_paths = {name: astar(start, goal, terrain) for name, (start, goal) in road_targets.items()}
    road_tiles = {qr for path in road_paths.values() for qr in path}
    for qr in road_tiles:
        tile_lookup[qr]["road"] = True

    river_edges, river_notes = build_river_edges(MANUAL_RIVER_WAYPOINTS, terrain, city_qrs, road_tiles)
    data["edges"].extend(river_edges)

    valid_qrs = set(tile_lookup.keys())
    centers = read_center_mapping(valid_qrs)
    hex_size = estimate_hex_size(centers)
    colors = load_terrain_colors()
    build_preview(data, centers, hex_size, colors)

    errors = validate(data, old_tile_count, terrain, old_city_ids)
    if errors:
        write_report(old_road_count, old_river_count, non_river_edge_count, road_paths, river_edges, river_notes, errors, hex_size)
        print("ERROR: validation failed")
        for error in errors:
            print(f"- {error}")
        return 1

    write_json(MAP_PATH, data)
    write_report(old_road_count, old_river_count, non_river_edge_count, road_paths, river_edges, river_notes, errors, hex_size)

    print(f"backup={rel(backup)}")
    print(f"removed_road_tiles={old_road_count}")
    print(f"removed_river_edges={old_river_count}")
    print(f"new_road_tiles={len(road_tiles)}")
    print(f"new_river_edges={len(river_edges)}")
    print(f"bridges={sum(1 for edge in river_edges if edge.get('bridge') is True)}")
    print(f"preview={rel(PREVIEW_PATH)}")
    print(f"report={rel(REPORT_PATH)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
