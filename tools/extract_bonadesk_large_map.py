"""
Extract Bonadesk large-map terrain JSON from the manually painted hex map.

The script samples the known hex centers, classifies terrain colors against
data/terrains.json, keeps only the largest connected component to exclude the
legend area, shifts axial coordinates to non-negative q/r, and writes a JSON
map plus a preview and report.
"""

from __future__ import annotations

import csv
import json
import math
import statistics
import sys
from collections import Counter, deque
from pathlib import Path

from PIL import Image, ImageDraw


ROOT = Path(__file__).resolve().parents[1]

TERRAIN_LAYER = ROOT / "assets/art_reference/manual_map/terrain_layer.png"
MARKED_LAYER = ROOT / "assets/art_reference/manual_map/marked_layer.png"
OVERLAY_IMAGE = ROOT / "assets/art_reference/manual_map/map_rect_hex_overlay.png"
CSV_PATH = ROOT / "reports/map_rect_hex_centers.csv"
TERRAINS_JSON = ROOT / "data/terrains.json"
TEMPLATE_MAP = ROOT / "data/maps/test_map_01.json"

OUT_MAP = ROOT / "data/maps/test_map_bonadesk_large_01.json"
OUT_PREVIEW = ROOT / "reports/test_map_bonadesk_large_01_preview.png"
OUT_REPORT = ROOT / "reports/test_map_bonadesk_large_01_report.md"

ALLOWED_TERRAIN_IDS = [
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
    "high_mountain",
    "lake",
    "ocean_shallow",
    "ocean_deep",
]

FORBIDDEN_TERRAIN_IDS = {"city", "water", "road_plain", "road_hill", "road_mountain"}
LAND_TERRAIN_IDS = {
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
    "high_mountain",
}

BACKGROUND_RGB_SUM_MAX = 90
WHITE_TEXT_MIN = 235
MAX_COLOR_DISTANCE = 160.0
SAMPLE_RADIUS = 5


def rel(path: Path) -> str:
    return path.relative_to(ROOT).as_posix()


def require_inputs() -> None:
    missing = [
        path
        for path in [
            TERRAIN_LAYER,
            MARKED_LAYER,
            OVERLAY_IMAGE,
            CSV_PATH,
            TERRAINS_JSON,
            TEMPLATE_MAP,
        ]
        if not path.exists()
    ]
    if missing:
        for path in missing:
            print(f"ERROR: missing input file: {rel(path)}")
        raise SystemExit(1)


def load_json(path: Path):
    with path.open("r", encoding="utf-8") as f:
        return json.load(f)


def parse_hex_color(value: str) -> tuple[int, int, int]:
    value = value.strip()
    if not value.startswith("#") or len(value) != 7:
        raise ValueError(f"Invalid color value: {value}")
    return tuple(int(value[i : i + 2], 16) for i in (1, 3, 5))


def load_palette(terrains: dict) -> list[tuple[str, tuple[int, int, int]]]:
    palette = []
    for terrain_id in ALLOWED_TERRAIN_IDS:
        if terrain_id not in terrains:
            raise SystemExit(f"ERROR: terrain_id missing from terrains.json: {terrain_id}")
        palette.append((terrain_id, parse_hex_color(terrains[terrain_id]["color"])))
    return palette


def read_centers() -> list[dict]:
    with CSV_PATH.open("r", encoding="utf-8", newline="") as f:
        rows = list(csv.DictReader(f))

    entries = []
    for row in rows:
        col = int(row["col"])
        row_i = int(row["row"])
        if "q" in row and row["q"] != "":
            q_raw = int(row["q"])
        elif "axial_q" in row and row["axial_q"] != "":
            q_raw = int(row["axial_q"])
        elif "q_raw" in row and row["q_raw"] != "":
            q_raw = int(row["q_raw"])
        else:
            q_raw = col - (row_i - (row_i % 2)) // 2

        if "r" in row and row["r"] != "":
            r_raw = int(row["r"])
        elif "axial_r" in row and row["axial_r"] != "":
            r_raw = int(row["axial_r"])
        elif "r_raw" in row and row["r_raw"] != "":
            r_raw = int(row["r_raw"])
        else:
            r_raw = row_i

        entries.append(
            {
                "col": col,
                "row": row_i,
                "q_raw": q_raw,
                "r_raw": r_raw,
                "center_x": float(row["center_x"]),
                "center_y": float(row["center_y"]),
            }
        )
    return entries


def is_ignored_pixel(pixel: tuple[int, int, int, int]) -> bool:
    r, g, b, a = pixel
    if a < 128:
        return True
    if r + g + b <= BACKGROUND_RGB_SUM_MAX:
        return True
    if r >= WHITE_TEXT_MIN and g >= WHITE_TEXT_MIN and b >= WHITE_TEXT_MIN:
        return True
    return False


def median_sample(
    image: Image.Image,
    x: int,
    y: int,
    radius: int = SAMPLE_RADIUS,
) -> tuple[int, int, int] | None:
    w, h = image.size
    colors = []
    px = image.load()
    for dy in range(-radius, radius + 1):
        for dx in range(-radius, radius + 1):
            if dx * dx + dy * dy > radius * radius:
                continue
            sx = x + dx
            sy = y + dy
            if sx < 0 or sy < 0 or sx >= w or sy >= h:
                continue
            pixel = px[sx, sy]
            if is_ignored_pixel(pixel):
                continue
            colors.append(pixel[:3])

    if not colors:
        return None

    return tuple(int(statistics.median([c[channel] for c in colors])) for channel in range(3))


def nearest_terrain(
    color: tuple[int, int, int],
    palette: list[tuple[str, tuple[int, int, int]]],
) -> tuple[str, float]:
    best_id = ""
    best_distance = float("inf")
    for terrain_id, terrain_color in palette:
        distance = math.sqrt(sum((color[i] - terrain_color[i]) ** 2 for i in range(3)))
        if distance < best_distance:
            best_id = terrain_id
            best_distance = distance
    return best_id, best_distance


def odd_r_neighbors(col: int, row: int) -> list[tuple[int, int]]:
    common = [(col - 1, row), (col + 1, row), (col, row - 1), (col, row + 1)]
    if row % 2 == 0:
        return common + [(col + 1, row - 1), (col + 1, row + 1)]
    return common + [(col - 1, row - 1), (col - 1, row + 1)]


def largest_component(classified_by_offset: dict[tuple[int, int], dict]) -> set[tuple[int, int]]:
    seen: set[tuple[int, int]] = set()
    components: list[set[tuple[int, int]]] = []

    for start in classified_by_offset:
        if start in seen:
            continue
        current: set[tuple[int, int]] = set()
        queue = deque([start])
        seen.add(start)
        while queue:
            cell = queue.popleft()
            current.add(cell)
            for neighbor in odd_r_neighbors(cell[0], cell[1]):
                if neighbor in classified_by_offset and neighbor not in seen:
                    seen.add(neighbor)
                    queue.append(neighbor)
        components.append(current)

    if not components:
        return set()
    return max(components, key=len)


def axial_neighbors(q: int, r: int) -> list[tuple[int, int]]:
    return [
        (q + 1, r),
        (q - 1, r),
        (q, r + 1),
        (q, r - 1),
        (q + 1, r - 1),
        (q - 1, r + 1),
    ]


def build_preview(
    tiles: list[dict],
    entries_by_shifted_qr: dict[tuple[int, int], dict],
    terrain_size: tuple[int, int],
    overlay_size: tuple[int, int],
    palette: list[tuple[str, tuple[int, int, int]]],
) -> None:
    terrain_w, terrain_h = terrain_size
    overlay_w, overlay_h = overlay_size
    preview_w = 1600
    preview_h = max(1, round(preview_w * terrain_h / terrain_w))
    preview = Image.new("RGB", (preview_w, preview_h), (18, 18, 18))
    draw = ImageDraw.Draw(preview)
    color_by_id = dict(palette)

    scale_x = terrain_w / overlay_w
    scale_y = terrain_h / overlay_h
    preview_scale = preview_w / terrain_w
    hex_radius = max(4, int(21.5 * scale_x * preview_scale * 0.92))

    for tile in sorted(tiles, key=lambda t: (t["r"], t["q"])):
        entry = entries_by_shifted_qr[(tile["q"], tile["r"])]
        cx = entry["center_x"] * scale_x * preview_scale
        cy = entry["center_y"] * scale_y * preview_scale
        points = []
        for i in range(6):
            angle = math.radians(60 * i - 30)
            points.append((cx + hex_radius * math.cos(angle), cy + hex_radius * math.sin(angle)))
        draw.polygon(points, fill=color_by_id[tile["terrain"]], outline=(0, 0, 0))

    OUT_PREVIEW.parent.mkdir(parents=True, exist_ok=True)
    preview.save(OUT_PREVIEW)


def warning_checks(tiles: list[dict]) -> list[str]:
    terrain_by_qr = {(tile["q"], tile["r"]): tile["terrain"] for tile in tiles}
    warnings = []
    ocean_deep_land_edges = 0
    lake_deep_edges = 0

    for (q, r), terrain in terrain_by_qr.items():
        for neighbor in axial_neighbors(q, r):
            neighbor_terrain = terrain_by_qr.get(neighbor)
            if neighbor_terrain is None:
                continue
            if terrain == "ocean_deep" and neighbor_terrain in LAND_TERRAIN_IDS:
                ocean_deep_land_edges += 1
            if terrain == "lake" and neighbor_terrain == "ocean_deep":
                lake_deep_edges += 1

    if ocean_deep_land_edges:
        warnings.append(
            f"ocean_deep is adjacent to land on {ocean_deep_land_edges} directed edges."
        )
    if lake_deep_edges:
        warnings.append(f"lake is adjacent to ocean_deep on {lake_deep_edges} directed edges.")
    return warnings


def validate_map(map_data: dict, terrains: dict) -> list[str]:
    errors = []
    tiles = map_data.get("tiles", [])
    if len(tiles) <= 1000:
        errors.append(f"tiles count must be > 1000, got {len(tiles)}")

    seen = set()
    for tile in tiles:
        q = tile.get("q")
        r = tile.get("r")
        terrain = tile.get("terrain")
        if not isinstance(q, int) or not isinstance(r, int):
            errors.append(f"non-integer q/r in tile: {tile}")
            continue
        if q < 0 or r < 0:
            errors.append(f"negative q/r: {q},{r}")
        if (q, r) in seen:
            errors.append(f"duplicate q/r: {q},{r}")
        seen.add((q, r))
        if terrain not in terrains:
            errors.append(f"unknown terrain: {terrain} at {q},{r}")
        if terrain in FORBIDDEN_TERRAIN_IDS or str(terrain).startswith("road_"):
            errors.append(f"forbidden terrain: {terrain} at {q},{r}")

    return errors


def write_report(stats: dict) -> None:
    warnings = stats["warnings"]
    warning_lines = "\n".join(f"- {warning}" for warning in warnings) if warnings else "- None"
    terrain_lines = "\n".join(
        f"| {terrain_id} | {count} |"
        for terrain_id, count in sorted(stats["terrain_counts"].items())
    )

    report = f"""# test_map_bonadesk_large_01 generation report

## Inputs
- terrain_layer.png size: {stats["terrain_size"][0]} x {stats["terrain_size"][1]}
- marked_layer.png size: {stats["marked_size"][0]} x {stats["marked_size"][1]}
- overlay size: {stats["overlay_size"][0]} x {stats["overlay_size"][1]}
- centers CSV rows: {stats["csv_rows"]}
- scale_x / scale_y used: {stats["scale_x"]:.6f} / {stats["scale_y"]:.6f}

## Results
- valid tiles: {stats["tile_count"]}
- excluded legend/background/outside tiles: {stats["excluded_count"]}
- skipped background samples: {stats["skipped_background"]}
- skipped color mismatch samples: {stats["skipped_color_mismatch"]}
- skipped non-main connected component samples: {stats["skipped_components"]}
- q range: {stats["q_range"][0]} to {stats["q_range"][1]}
- r range: {stats["r_range"][0]} to {stats["r_range"][1]}
- duplicate q/r: {stats["has_duplicates"]}
- negative q/r: {stats["has_negative"]}
- illegal terrain: {stats["has_illegal_terrain"]}
- JSON generated: {stats["json_generated"]}
- preview generated: {stats["preview_generated"]}

## Terrain Counts
| terrain_id | count |
|---|---:|
{terrain_lines}

## Warnings
{warning_lines}

## Next Step
- Review the preview image, then add cities, units, roads, rivers, and provinces from marked_layer.png in a later pass.
"""
    OUT_REPORT.parent.mkdir(parents=True, exist_ok=True)
    OUT_REPORT.write_text(report, encoding="utf-8")


def main() -> int:
    print("=== Bonadesk large map extraction ===")
    require_inputs()

    terrain_img = Image.open(TERRAIN_LAYER).convert("RGBA")
    marked_img = Image.open(MARKED_LAYER).convert("RGBA")
    overlay_img = Image.open(OVERLAY_IMAGE)
    terrain_size = terrain_img.size
    marked_size = marked_img.size
    overlay_size = overlay_img.size
    scale_x = terrain_size[0] / overlay_size[0]
    scale_y = terrain_size[1] / overlay_size[1]

    print(f"terrain_layer: {terrain_size[0]}x{terrain_size[1]}")
    print(f"marked_layer:  {marked_size[0]}x{marked_size[1]}")
    print(f"overlay:       {overlay_size[0]}x{overlay_size[1]}")
    print(f"scale:         {scale_x:.6f}, {scale_y:.6f}")

    terrains = load_json(TERRAINS_JSON)
    _template = load_json(TEMPLATE_MAP)
    palette = load_palette(terrains)
    entries = read_centers()
    print(f"CSV entries:   {len(entries)}")

    classified_by_offset: dict[tuple[int, int], dict] = {}
    skipped_background = 0
    skipped_color_mismatch = 0

    for entry in entries:
        sample_x = int(round(entry["center_x"] * scale_x))
        sample_y = int(round(entry["center_y"] * scale_y))
        if sample_x < 0 or sample_y < 0 or sample_x >= terrain_size[0] or sample_y >= terrain_size[1]:
            skipped_background += 1
            continue

        sample = median_sample(terrain_img, sample_x, sample_y)
        if sample is None:
            skipped_background += 1
            continue

        terrain_id, distance = nearest_terrain(sample, palette)
        if distance > MAX_COLOR_DISTANCE:
            skipped_color_mismatch += 1
            continue

        classified_by_offset[(entry["col"], entry["row"])] = {
            **entry,
            "sample_x": sample_x,
            "sample_y": sample_y,
            "sample_color": sample,
            "terrain": terrain_id,
            "color_distance": distance,
        }

    main_component = largest_component(classified_by_offset)
    if not main_component:
        print("ERROR: no valid connected map component found")
        return 1

    skipped_components = len(classified_by_offset) - len(main_component)
    main_entries = [classified_by_offset[key] for key in main_component]
    min_q_raw = min(entry["q_raw"] for entry in main_entries)
    min_r_raw = min(entry["r_raw"] for entry in main_entries)
    q_shift = -min_q_raw if min_q_raw < 0 else 0
    r_shift = -min_r_raw if min_r_raw < 0 else 0

    tiles = []
    entries_by_shifted_qr = {}
    for entry in main_entries:
        q = entry["q_raw"] + q_shift
        r = entry["r_raw"] + r_shift
        tile = {"q": q, "r": r, "terrain": entry["terrain"]}
        tiles.append(tile)
        entries_by_shifted_qr[(q, r)] = entry

    tiles.sort(key=lambda t: (t["q"], t["r"]))
    q_values = [tile["q"] for tile in tiles]
    r_values = [tile["r"] for tile in tiles]
    terrain_counts = Counter(tile["terrain"] for tile in tiles)

    map_data = {
        "name": "test_map_bonadesk_large_01",
        "layout": "pointy_top",
        "coordinate_system": "axial",
        "width": max(q_values) - min(q_values) + 1,
        "height": max(r_values) - min(r_values) + 1,
        "tiles": tiles,
        "edges": [],
        "cities": [],
        "initial_units": [],
        "provinces": [],
    }

    errors = validate_map(map_data, terrains)
    warnings = warning_checks(tiles)

    print(f"classified samples: {len(classified_by_offset)}")
    print(f"main component:     {len(main_component)}")
    print(f"q/r shift:          {q_shift}, {r_shift}")
    print(f"tiles:              {len(tiles)}")
    print(f"q range:            {min(q_values)}..{max(q_values)}")
    print(f"r range:            {min(r_values)}..{max(r_values)}")
    print(f"terrain counts:     {dict(sorted(terrain_counts.items()))}")

    if errors:
        print("ERROR: validation failed")
        for error in errors:
            print(f"- {error}")
        return 1

    OUT_MAP.parent.mkdir(parents=True, exist_ok=True)
    with OUT_MAP.open("w", encoding="utf-8") as f:
        json.dump(map_data, f, indent=2, ensure_ascii=False)
        f.write("\n")

    build_preview(tiles, entries_by_shifted_qr, terrain_size, overlay_size, palette)

    qr_counts = Counter((tile["q"], tile["r"]) for tile in tiles)
    stats = {
        "terrain_size": terrain_size,
        "marked_size": marked_size,
        "overlay_size": overlay_size,
        "csv_rows": len(entries),
        "scale_x": scale_x,
        "scale_y": scale_y,
        "tile_count": len(tiles),
        "excluded_count": len(entries) - len(tiles),
        "skipped_background": skipped_background,
        "skipped_color_mismatch": skipped_color_mismatch,
        "skipped_components": skipped_components,
        "terrain_counts": terrain_counts,
        "q_range": (min(q_values), max(q_values)),
        "r_range": (min(r_values), max(r_values)),
        "has_duplicates": any(count > 1 for count in qr_counts.values()),
        "has_negative": any(tile["q"] < 0 or tile["r"] < 0 for tile in tiles),
        "has_illegal_terrain": any(
            tile["terrain"] in FORBIDDEN_TERRAIN_IDS or tile["terrain"].startswith("road_")
            for tile in tiles
        ),
        "json_generated": OUT_MAP.exists(),
        "preview_generated": OUT_PREVIEW.exists(),
        "warnings": warnings,
    }
    write_report(stats)

    for warning in warnings:
        print(f"WARNING: {warning}")

    print(f"wrote {rel(OUT_MAP)}")
    print(f"wrote {rel(OUT_PREVIEW)}")
    print(f"wrote {rel(OUT_REPORT)}")
    print("=== DONE ===")
    return 0


if __name__ == "__main__":
    sys.exit(main())
