"""
Audit water terrain adjacency and river edges in test_map_01.json.

Checks:
1. No legacy "water" terrain tiles remain.
2. ocean_deep not adjacent to non-water (land) tiles.
3. ocean_deep not adjacent to lake.
4. ocean_deep has at least one ocean_shallow neighbor.
5. lake not adjacent to ocean_shallow.
6. lake not adjacent to ocean_deep.
7. No river edges touch any water/lake/ocean tile.
"""

import json
import sys

MAP_PATH = "data/maps/test_map_01.json"

# Axial neighbors for pointy-top hex grid
NEIGHBORS = [(1, 0), (-1, 0), (0, 1), (0, -1), (1, -1), (-1, 1)]

WATER_TERRAINS = {"water", "lake", "ocean_shallow", "ocean_deep"}


def load_map(path):
    with open(path, "r", encoding="utf-8") as f:
        return json.load(f)


def get_tile_map(map_data):
    tile_map = {}
    for tile in map_data["tiles"]:
        q = tile["q"]
        r = tile["r"]
        tile_map[(q, r)] = tile.get("terrain", "")
    return tile_map


def get_neighbors(q, r):
    return [(q + dq, r + dr) for dq, dr in NEIGHBORS]


def is_water(terrain):
    return terrain in WATER_TERRAINS


def main():
    map_data = load_map(MAP_PATH)
    tile_map = get_tile_map(map_data)

    errors = []
    warnings = []

    counts = {"water": 0, "lake": 0, "ocean_shallow": 0, "ocean_deep": 0}
    lake_tiles = []
    ocean_shallow_tiles = []
    ocean_deep_tiles = []
    legacy_water_tiles = []

    for (q, r), terrain in tile_map.items():
        t = terrain.lower()
        if t in counts:
            counts[t] += 1
        if t == "lake":
            lake_tiles.append((q, r))
        elif t == "ocean_shallow":
            ocean_shallow_tiles.append((q, r))
        elif t == "ocean_deep":
            ocean_deep_tiles.append((q, r))
        elif t == "water":
            legacy_water_tiles.append((q, r))

    # --- Check 1: legacy water ---
    if legacy_water_tiles:
        errors.append(f"Legacy 'water' tiles remain: {legacy_water_tiles}")

    # --- Check 2-4: ocean_deep ---
    for q, r in ocean_deep_tiles:
        has_ocean_shallow_neighbor = False
        for nq, nr in get_neighbors(q, r):
            nterrain = tile_map.get((nq, nr), "out_of_bounds")
            if nterrain == "out_of_bounds":
                continue
            if nterrain == "ocean_shallow":
                has_ocean_shallow_neighbor = True
            elif nterrain == "lake":
                errors.append(f"ocean_deep ({q},{r}) adjacent to lake ({nq},{nr})")
            elif not is_water(nterrain):
                errors.append(
                    f"ocean_deep ({q},{r}) adjacent to land ({nq},{nr}): {nterrain}"
                )
        if not has_ocean_shallow_neighbor:
            errors.append(f"ocean_deep ({q},{r}) has no ocean_shallow neighbor")

    # --- Check 5-6: lake ---
    for q, r in lake_tiles:
        for nq, nr in get_neighbors(q, r):
            nterrain = tile_map.get((nq, nr), "out_of_bounds")
            if nterrain == "ocean_shallow":
                warnings.append(f"lake ({q},{r}) adjacent to ocean_shallow ({nq},{nr})")
            if nterrain == "ocean_deep":
                errors.append(f"lake ({q},{r}) adjacent to ocean_deep ({nq},{nr})")

    # --- Check 7: river edges touching water ---
    edges = map_data.get("edges", [])
    river_violations = []
    for edge in edges:
        if edge.get("type") != "river":
            continue
        fq, fr = edge["from"]
        tq, tr = edge["to"]
        f_terrain = tile_map.get((fq, fr), "")
        t_terrain = tile_map.get((tq, tr), "")
        if is_water(f_terrain) or is_water(t_terrain):
            river_violations.append(
                {
                    "from": (fq, fr),
                    "to": (tq, tr),
                    "from_terrain": f_terrain,
                    "to_terrain": t_terrain,
                }
            )

    if river_violations:
        for v in river_violations:
            errors.append(
                f"River edge on water tile: {v['from']}({v['from_terrain']}) -> "
                f"{v['to']}({v['to_terrain']})"
            )

    # --- Summary ---
    print(f"Map: {MAP_PATH}")
    print(f"  legacy 'water': {counts['water']}")
    print(f"  lake: {counts['lake']} -> {lake_tiles}")
    print(f"  ocean_shallow: {counts['ocean_shallow']} -> {ocean_shallow_tiles}")
    print(f"  ocean_deep: {counts['ocean_deep']} -> {ocean_deep_tiles}")

    total_river = sum(1 for e in edges if e.get("type") == "river")
    print(f"  river edges total: {total_river}")
    print(f"  river violations: {len(river_violations)}")

    if errors:
        print(f"\nERRORS ({len(errors)}):")
        for e in errors:
            print(f"  [ERROR] {e}")
    else:
        print(f"\nAll checks PASSED.")

    if warnings:
        print(f"\nWARNINGS ({len(warnings)}):")
        for w in warnings:
            print(f"  [WARN] {w}")

    if errors:
        sys.exit(1)


if __name__ == "__main__":
    main()
