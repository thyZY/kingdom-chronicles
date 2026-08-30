"""Deterministically repartition Chapter 1 provinces.

This is a map-authoring tool.  It writes the resulting tile membership into
the three formal map JSON files; the game never runs this algorithm at
runtime.  Existing city/province metadata and all non-membership map data are
preserved.
"""

from __future__ import annotations

import heapq
import json
import math
import struct
from collections import Counter, defaultdict, deque
from pathlib import Path
from typing import Any


ROOT = Path(__file__).resolve().parents[1]
MAPS = [
    ROOT / "data/maps/chapter1/chapter1_greenwater_outpost.json",
    ROOT / "data/maps/chapter1/chapter1_xuanhe_high_bridge.json",
    ROOT / "data/maps/chapter1/chapter1_dense_forest_battle.json",
]
REPORT = ROOT / "reports/chapter1_map_foundation_audit.md"
METRICS_JSON = ROOT / "reports/chapter1_map_foundation_audit.json"
STAGE3_BEFORE_RECT = {
    "valid_hex_count": 1496,
    "world_min_x": 0.0,
    "world_max_x": 59.5,
    "world_min_y": 0.0,
    "world_max_y": 49.5,
    "left_edge_variation": 16.5,
    "right_edge_variation": 16.5,
}

AXIAL_DIRS = ((1, 0), (0, 1), (-1, 1), (-1, 0), (0, -1), (1, -1))
WATER_TERRAINS = {"water", "lake", "ocean_shallow", "ocean_deep"}
NON_ASSIGNABLE_TERRAINS = {"high_mountain"}
TERRAIN_COST = {
    "city": 0.65,
    "plain": 1.00,
    "road_plain": 0.55,
    "sand": 1.25,
    "dune": 1.55,
    "oasis": 0.90,
    "forest": 1.45,
    "rainforest": 1.60,
    "hill": 1.95,
    "forest_hill": 2.20,
    "rainforest_hill": 2.35,
    "mountain": 2.75,
    "road_hill": 0.75,
    "road_mountain": 0.95,
}
RIVER_PENALTY = 7.5
BRIDGE_PENALTY = 0.75


def key(q: int, r: int) -> tuple[int, int]:
    return q, r


def text_key(qr: tuple[int, int]) -> str:
    return f"{qr[0]},{qr[1]}"


def edge_key(a: tuple[int, int], b: tuple[int, int]) -> tuple[tuple[int, int], tuple[int, int]]:
    return (a, b) if a < b else (b, a)


def crosses_precision_seam(a: tuple[int, int], b: tuple[int, int], seam_q: set[int]) -> bool:
    if abs(a[0] - b[0]) > 1:
        return False
    for seam in seam_q:
        if (a[0] <= seam and b[0] >= seam + 1) or (b[0] <= seam and a[0] >= seam + 1):
            return True
    return False


def load_map(path: Path) -> dict[str, Any]:
    return json.loads(path.read_text(encoding="utf-8"))


def write_map(path: Path, data: dict[str, Any]) -> None:
    # Keep the compact province tile style used by the authored map files so
    # the review diff shows membership changes instead of reformatting every
    # province object into one record per line.
    serializable = json.loads(json.dumps(data, ensure_ascii=False))
    compact_tiles: dict[str, str] = {}
    for index, province in enumerate(serializable.get("provinces", [])):
        marker = f"__PROVINCE_TILES_{index}__"
        compact_tiles[marker] = json.dumps(province.get("tiles", []), ensure_ascii=False, separators=(",", ":"))
        province["tiles"] = marker
    indent = "\t" if "dense_forest" in path.name else 2
    text = json.dumps(serializable, ensure_ascii=False, indent=indent)
    for marker, compact in compact_tiles.items():
        text = text.replace(json.dumps(marker, ensure_ascii=False), compact)
    path.write_text(text + "\n", encoding="utf-8")


def is_water(terrain: str) -> bool:
    return terrain in WATER_TERRAINS


def terrain_cost(tile: dict[str, Any]) -> float:
    base = TERRAIN_COST.get(str(tile.get("terrain", "plain")), 1.5)
    if bool(tile.get("road", False)):
        base = min(base, 0.65)
    return base


def infer_rectangle_metadata(data: dict[str, Any]) -> dict[str, Any]:
    tiles = [t for t in data.get("tiles", []) if isinstance(t, dict)]
    rows: dict[int, list[int]] = defaultdict(list)
    for tile in tiles:
        rows[int(tile["r"])].append(int(tile["q"]))
    if not rows:
        return {}
    ordered_rows = sorted(rows)
    anchor_r = ordered_rows[0]
    anchor_q = min(rows[anchor_r])
    row_widths = {len(values) for values in rows.values()}
    is_rectangle = len(row_widths) == 1 and all(
        min(rows[r]) == anchor_q - ((r - anchor_r) // 2) for r in ordered_rows
    )
    if not is_rectangle:
        return {"valid_cell_layout": "custom", "visual_shape": "custom"}
    return {
        "valid_cell_layout": "odd_r_offset_rectangle",
        "visual_shape": "rectangle",
        "logical_width": next(iter(row_widths)),
        "logical_height": len(ordered_rows),
        "layout_anchor_q": anchor_q,
        "layout_anchor_r": anchor_r,
    }


def rectangle_metrics(data: dict[str, Any]) -> dict[str, Any]:
    tiles = [t for t in data.get("tiles", []) if isinstance(t, dict)]
    centers = [(float(t["q"]) + 0.5 * float(t["r"]), 1.5 * float(t["r"])) for t in tiles]
    rows: dict[int, list[float]] = defaultdict(list)
    for tile in tiles:
        rows[int(tile["r"])].append(float(tile["q"]) + 0.5 * float(tile["r"]))
    left = [min(values) for values in rows.values()]
    right = [max(values) for values in rows.values()]
    return {
        "valid_hex_count": len(tiles),
        "world_min_x": min((v[0] for v in centers), default=0.0),
        "world_max_x": max((v[0] for v in centers), default=0.0),
        "world_min_y": min((v[1] for v in centers), default=0.0),
        "world_max_y": max((v[1] for v in centers), default=0.0),
        "left_edge_variation": max(left, default=0.0) - min(left, default=0.0),
        "right_edge_variation": max(right, default=0.0) - min(right, default=0.0),
    }


def build_river_edges(data: dict[str, Any]) -> tuple[set[Any], set[Any]]:
    rivers: set[Any] = set()
    bridges: set[Any] = set()
    for raw in data.get("edges", []):
        if not isinstance(raw, dict) or not isinstance(raw.get("from"), list) or not isinstance(raw.get("to"), list):
            continue
        a = (int(raw["from"][0]), int(raw["from"][1]))
        b = (int(raw["to"][0]), int(raw["to"][1]))
        if raw.get("type", "river") != "river":
            continue
        ek = edge_key(a, b)
        rivers.add(ek)
        if bool(raw.get("bridge", False)):
            bridges.add(ek)
    return rivers, bridges


def repartition(data: dict[str, Any]) -> dict[str, Any]:
    tile_lookup = {key(int(t["q"]), int(t["r"])): t for t in data.get("tiles", []) if isinstance(t, dict)}
    eligible = {
        qr
        for qr, tile in tile_lookup.items()
        if not is_water(str(tile.get("terrain", "")))
        and str(tile.get("terrain", "")) not in NON_ASSIGNABLE_TERRAINS
    }
    rivers, bridges = build_river_edges(data)
    precision_seams = {23}
    if int(data.get("width", 0)) == 58 or "dense_forest" in str(data.get("name", "")):
        precision_seams.add(57)
    provinces = [p for p in data.get("provinces", []) if isinstance(p, dict)]
    cities = {str(c["id"]): (int(c["q"]), int(c["r"])) for c in data.get("cities", []) if isinstance(c, dict) and "id" in c}

    seeds: list[tuple[int, tuple[int, int], str]] = []
    for index, province in enumerate(provinces):
        city_key = str(province.get("city_key", ""))
        if city_key not in cities or cities[city_key] not in eligible:
            raise ValueError(f"Province seed is not assignable: {province.get('province_id')} {city_key}")
        seeds.append((index, cities[city_key], str(province.get("province_id", ""))))

    distances: dict[tuple[int, int], float] = {}
    owners: dict[tuple[int, int], int] = {}
    heap: list[tuple[float, int, int, int]] = []
    for index, (q, r), _ in seeds:
        distances[(q, r)] = 0.0
        owners[(q, r)] = index
        heapq.heappush(heap, (0.0, index, q, r))

    while heap:
        distance, owner, q, r = heapq.heappop(heap)
        current = (q, r)
        if distance != distances.get(current) or owner != owners.get(current):
            continue
        for dq, dr in AXIAL_DIRS:
            neighbor = (q + dq, r + dr)
            if neighbor not in eligible:
                continue
            if crosses_precision_seam(current, neighbor, precision_seams):
                continue
            crossing = edge_key(current, neighbor)
            boundary_cost = BRIDGE_PENALTY if crossing in bridges else RIVER_PENALTY if crossing in rivers else 0.0
            candidate = distance + terrain_cost(tile_lookup[neighbor]) + boundary_cost
            old_distance = distances.get(neighbor)
            old_owner = owners.get(neighbor, 10**9)
            better = old_distance is None or candidate < old_distance - 1e-9
            tie = old_distance is not None and abs(candidate - old_distance) <= 1e-9 and owner < old_owner
            if better or tie:
                distances[neighbor] = candidate
                owners[neighbor] = owner
                heapq.heappush(heap, (candidate, owner, neighbor[0], neighbor[1]))

    # The frontier pass is kept as a reusable authoring experiment, but the
    # production pass above uses the exact weighted Dijkstra result with the
    # known float32-safe administrative seams enforced.
    print("TOPOLOGY_SAFE_PARTITION complete=false mode=weighted_dijkstra precision_seams=%s" % sorted(precision_seams))

    # A single pass of conservative smoothing is intentionally available but
    # only moves a cell when it has a strong local majority and its source
    # province remains connected.  In practice the weighted partition is
    # already stable for these three maps, so a zero-move result is expected.
    city_cells = {coord for _, coord, _ in seeds}
    smoothing_moves = 0
    for current in sorted(eligible):
        if current in city_cells or current not in owners:
            continue
        source = owners[current]
        neighbor_owners = []
        for dq, dr in AXIAL_DIRS:
            n = (current[0] + dq, current[1] + dr)
            if n in owners:
                neighbor_owners.append(owners[n])
        counts = Counter(value for value in neighbor_owners if value != source)
        if not counts:
            continue
        target, votes = sorted(counts.items(), key=lambda item: (-item[1], item[0]))[0]
        if votes < 5:
            continue
        source_cells = {qr for qr, value in owners.items() if value == source}
        if len(source_cells) <= 1:
            continue
        remaining = source_cells - {current}
        start = min(remaining)
        seen = {start}
        queue = deque([start])
        while queue:
            here = queue.popleft()
            for dq, dr in AXIAL_DIRS:
                nxt = (here[0] + dq, here[1] + dr)
                if nxt in remaining and nxt not in seen:
                    seen.add(nxt)
                    queue.append(nxt)
        if len(seen) == len(remaining):
            owners[current] = target
            smoothing_moves += 1

    topology_repair_moves = repair_topology(owners, eligible, seeds, precision_seams)

    assignments: dict[int, list[tuple[int, int]]] = defaultdict(list)
    for qr in sorted(eligible):
        if qr in owners:
            assignments[owners[qr]].append(qr)

    updated = data.copy()
    updated["provinces"] = []
    for index, province in enumerate(provinces):
        province_copy = json.loads(json.dumps(province, ensure_ascii=False))
        province_copy["tiles"] = [{"q": q, "r": r} for q, r in assignments[index]]
        updated["provinces"].append(province_copy)
    updated.update(infer_rectangle_metadata(data))

    assigned = set(owners)
    unassigned = sorted(eligible - assigned)
    return {
        "data": updated,
        "eligible": eligible,
        "assigned": assigned,
        "unassigned": unassigned,
        "smoothing_moves": smoothing_moves,
        "topology_repair_moves": topology_repair_moves,
        "river_edges": rivers,
        "bridge_edges": bridges,
    }


def connected(tiles: set[tuple[int, int]]) -> bool:
    if not tiles:
        return False
    start = min(tiles)
    seen = {start}
    queue = deque([start])
    while queue:
        q, r = queue.popleft()
        for dq, dr in AXIAL_DIRS:
            nxt = (q + dq, r + dr)
            if nxt in tiles and nxt not in seen:
                seen.add(nxt)
                queue.append(nxt)
    return len(seen) == len(tiles)


def topology_stats(tiles: set[tuple[int, int]]) -> dict[str, Any]:
    """Mirror ProvinceBoundaryGeometry's physical edge topology audit."""
    if not tiles:
        return {"valid": False, "connected": False, "open": 0, "branch": 0, "loops": 0}

    def vertex(q: int, r: int, index: int) -> tuple[int, int]:
        # Godot's Vector2 stores float32 components.  Mirror those casts so
        # the authoring audit sees the same quantized vertices as the runtime.
        f32 = lambda value: struct.unpack("f", struct.pack("f", value))[0]
        center_x = f32(36.0 * math.sqrt(3.0) * (q + 0.5 * r))
        center_y = f32(36.0 * 1.5 * r)
        angle = math.radians(-90.0 + 60.0 * index)
        corner_x = f32(36.0 * math.cos(angle))
        corner_y = f32(36.0 * math.sin(angle))
        point_x = f32(center_x + corner_x)
        point_y = f32(center_y + corner_y)
        return (round(point_x * 10.0), round(point_y * 10.0))

    edges: set[tuple[tuple[int, int], tuple[int, int]]] = set()
    adjacency: dict[tuple[int, int], set[tuple[tuple[int, int], tuple[int, int]]]] = defaultdict(set)
    for q, r in tiles:
        for direction, (dq, dr) in enumerate(AXIAL_DIRS):
            if (q + dq, r + dr) in tiles:
                continue
            a = vertex(q, r, (direction + 1) % 6)
            b = vertex(q, r, (direction + 2) % 6)
            edge = (a, b) if a < b else (b, a)
            if edge in edges:
                continue
            edges.add(edge)
            adjacency[a].add(edge)
            adjacency[b].add(edge)

    degrees = [len(value) for value in adjacency.values()]
    open_count = sum(1 for degree in degrees if degree < 2)
    branch_count = sum(1 for degree in degrees if degree > 2)
    loops = 0
    unseen = set(adjacency)
    while unseen:
        loops += 1
        start = min(unseen)
        queue = [start]
        unseen.remove(start)
        while queue:
            current = queue.pop()
            for edge in adjacency[current]:
                for other in edge:
                    if other in unseen:
                        unseen.remove(other)
                        queue.append(other)
    return {
        "valid": connected(tiles) and bool(edges) and open_count == 0 and branch_count == 0,
        "connected": connected(tiles),
        "open": open_count,
        "branch": branch_count,
        "loops": loops,
    }


def slow_topology_safe_partition(
    tile_lookup: dict[tuple[int, int], dict[str, Any]],
    eligible: set[tuple[int, int]],
    rivers: set[Any],
    bridges: set[Any],
    seeds: list[tuple[int, tuple[int, int], str]],
) -> tuple[dict[tuple[int, int], int], bool, int]:
    """Weighted frontier growth with a runtime-equivalent topology guard."""
    owners: dict[tuple[int, int], int] = {}
    regions: list[set[tuple[int, int]]] = []
    distances: list[dict[tuple[int, int], float]] = []
    frontier: set[tuple[int, int]] = set()
    for index, coord, _ in seeds:
        owners[coord] = index
        regions.append({coord})
        distances.append({coord: 0.0})

    def add_frontier(coord: tuple[int, int]) -> None:
        for dq, dr in AXIAL_DIRS:
            neighbor = (coord[0] + dq, coord[1] + dr)
            if neighbor in eligible and neighbor not in owners:
                frontier.add(neighbor)

    for _, coord, _ in seeds:
        add_frontier(coord)

    rejected = 0
    while len(owners) < len(eligible):
        best: tuple[float, int, tuple[int, int]] | None = None
        for candidate in sorted(frontier):
            if candidate in owners:
                continue
            for dq, dr in AXIAL_DIRS:
                neighbor = (candidate[0] + dq, candidate[1] + dr)
                if neighbor not in owners:
                    continue
                province = owners[neighbor]
                trial = regions[province] | {candidate}
                if not bool(topology_stats(trial)["valid"]):
                    rejected += 1
                    continue
                crossing = edge_key(candidate, neighbor)
                penalty = BRIDGE_PENALTY if crossing in bridges else RIVER_PENALTY if crossing in rivers else 0.0
                cost = distances[province].get(neighbor, 0.0) + terrain_cost(tile_lookup[candidate]) + penalty
                ordering = (cost, province, candidate)
                if best is None or ordering < best:
                    best = ordering
        if best is None:
            return owners, False, rejected
        cost, province, candidate = best
        owners[candidate] = province
        regions[province].add(candidate)
        distances[province][candidate] = cost
        frontier.discard(candidate)
        add_frontier(candidate)
    return owners, True, rejected


def _vertex_key(q: int, r: int, index: int) -> tuple[int, int]:
    f32 = lambda value: struct.unpack("f", struct.pack("f", value))[0]
    center_x = f32(36.0 * math.sqrt(3.0) * (q + 0.5 * r))
    center_y = f32(36.0 * 1.5 * r)
    angle = math.radians(-90.0 + 60.0 * index)
    point_x = f32(center_x + f32(36.0 * math.cos(angle)))
    point_y = f32(center_y + f32(36.0 * math.sin(angle)))
    return (round(point_x * 10.0), round(point_y * 10.0))


def _side_edge(coord: tuple[int, int], direction: int) -> tuple[tuple[int, int], tuple[int, int]]:
    a = _vertex_key(coord[0], coord[1], (direction + 1) % 6)
    b = _vertex_key(coord[0], coord[1], (direction + 2) % 6)
    return (a, b) if a < b else (b, a)


def _boundary_state(region: set[tuple[int, int]]) -> tuple[set[Any], dict[Any, int]]:
    edges: set[Any] = set()
    degrees: dict[Any, int] = defaultdict(int)
    for q, r in region:
        for direction, (dq, dr) in enumerate(AXIAL_DIRS):
            if (q + dq, r + dr) in region:
                continue
            edge = _side_edge((q, r), direction)
            if edge in edges:
                continue
            edges.add(edge)
            degrees[edge[0]] += 1
            degrees[edge[1]] += 1
    return edges, degrees


def _try_add_boundary_cell(region: set[tuple[int, int]], state: tuple[set[Any], dict[Any, int]], candidate: tuple[int, int]) -> tuple[bool, list[tuple[Any, int]], list[Any]]:
    edges, degrees = state
    edge_deltas: dict[Any, int] = defaultdict(int)
    for direction, (dq, dr) in enumerate(AXIAL_DIRS):
        neighbor = (candidate[0] + dq, candidate[1] + dr)
        if neighbor in region:
            reverse_direction = (direction + 3) % 6
            edge_deltas[_side_edge(neighbor, reverse_direction)] -= 1
        else:
            edge_deltas[_side_edge(candidate, direction)] += 1
    affected: set[Any] = set()
    for edge, delta in edge_deltas.items():
        if delta == 0:
            continue
        affected.add(edge[0])
        affected.add(edge[1])
    for vertex in affected:
        next_degree = degrees.get(vertex, 0)
        for edge, delta in edge_deltas.items():
            if vertex == edge[0] or vertex == edge[1]:
                next_degree += delta
        if next_degree != 2:
            return False, [], []
    changes = [(edge, delta) for edge, delta in edge_deltas.items() if delta != 0]
    return True, changes, list(affected)


def topology_safe_partition(
    tile_lookup: dict[tuple[int, int], dict[str, Any]],
    eligible: set[tuple[int, int]],
    rivers: set[Any],
    bridges: set[Any],
    seeds: list[tuple[int, tuple[int, int], str]],
) -> tuple[dict[tuple[int, int], int], bool, int]:
    """Fast weighted frontier growth with exact local boundary topology checks."""
    owners: dict[tuple[int, int], int] = {}
    regions: list[set[tuple[int, int]]] = []
    states: list[tuple[set[Any], dict[Any, int]]] = []
    distances: list[dict[tuple[int, int], float]] = []
    frontier: set[tuple[int, int]] = set()
    for index, coord, _ in seeds:
        owners[coord] = index
        regions.append({coord})
        states.append(_boundary_state({coord}))
        distances.append({coord: 0.0})

    def add_frontier(coord: tuple[int, int]) -> None:
        for dq, dr in AXIAL_DIRS:
            neighbor = (coord[0] + dq, coord[1] + dr)
            if neighbor in eligible and neighbor not in owners:
                frontier.add(neighbor)

    for _, coord, _ in seeds:
        add_frontier(coord)

    rejected = 0
    while len(owners) < len(eligible):
        best: tuple[float, int, tuple[int, int], list[tuple[Any, int]]] | None = None
        for candidate in sorted(frontier):
            if candidate in owners:
                continue
            for dq, dr in AXIAL_DIRS:
                neighbor = (candidate[0] + dq, candidate[1] + dr)
                if neighbor not in owners:
                    continue
                province = owners[neighbor]
                valid, changes, _ = _try_add_boundary_cell(regions[province], states[province], candidate)
                if not valid:
                    rejected += 1
                    continue
                crossing = edge_key(candidate, neighbor)
                penalty = BRIDGE_PENALTY if crossing in bridges else RIVER_PENALTY if crossing in rivers else 0.0
                cost = distances[province].get(neighbor, 0.0) + terrain_cost(tile_lookup[candidate]) + penalty
                ordering = (cost, province, candidate, changes)
                if best is None or ordering[:3] < best[:3]:
                    best = ordering
        if best is None:
            return owners, False, rejected
        cost, province, candidate, changes = best
        owners[candidate] = province
        regions[province].add(candidate)
        edges, degrees = states[province]
        for edge, delta in changes:
            if delta < 0:
                edges.discard(edge)
            elif delta > 0:
                edges.add(edge)
            degrees[edge[0]] = degrees.get(edge[0], 0) + delta
            degrees[edge[1]] = degrees.get(edge[1], 0) + delta
        distances[province][candidate] = cost
        frontier.discard(candidate)
        add_frontier(candidate)
    return owners, True, rejected


def topology_score(stats: dict[str, Any]) -> int:
    if bool(stats.get("valid", False)):
        return 0
    return 10000 + int(stats.get("open", 0)) * 10 + int(stats.get("branch", 0)) * 10 + (0 if stats.get("connected", False) else 100)


def repair_topology(
    owners: dict[tuple[int, int], int],
    eligible: set[tuple[int, int]],
    seeds: list[tuple[int, tuple[int, int], str]],
    precision_seams: set[int] | None = None,
) -> int:
    """Remove corner pinches while keeping every Province city and tile covered."""
    city_cells = {coord for _, coord, _ in seeds}
    precision_seams = precision_seams or set()
    province_count = len(seeds)

    def tile_sets() -> list[set[tuple[int, int]]]:
        return [{qr for qr, owner in owners.items() if owner == index} for index in range(province_count)]

    def total_score(stats: list[dict[str, Any]]) -> int:
        return sum(topology_score(item) for item in stats)

    stats = [topology_stats(tiles) for tiles in tile_sets()]
    current_score = total_score(stats)
    moves = 0
    for _ in range(len(eligible) * 3):
        if current_score == 0:
            break
        best_delta = 0
        best_move: tuple[tuple[int, int], int, int] | None = None
        sets = tile_sets()
        for current in sorted(eligible):
            if current in city_cells:
                continue
            source = owners.get(current)
            if source is None:
                continue
            targets = sorted({owners.get((current[0] + dq, current[1] + dr), -1) for dq, dr in AXIAL_DIRS} - {source, -1})
            for target in targets:
                if any(
                    crosses_precision_seam(current, (current[0] + dq, current[1] + dr), precision_seams)
                    and owners.get((current[0] + dq, current[1] + dr), -1) == target
                    for dq, dr in AXIAL_DIRS
                ):
                    continue
                before = topology_score(stats[source]) + topology_score(stats[target])
                if before == 0:
                    continue
                sets[source].remove(current)
                sets[target].add(current)
                after = topology_score(topology_stats(sets[source])) + topology_score(topology_stats(sets[target]))
                sets[source].add(current)
                sets[target].remove(current)
                delta = before - after
                if delta > best_delta:
                    best_delta = delta
                    best_move = (current, source, target)
        if best_move is None:
            # A precision corner can require a two-cell hand-off: either
            # single move alone leaves both neighbouring regions invalid.
            # Search a bounded deterministic set of first moves, then accept
            # a pair only when the combined exact topology score improves.
            sets = tile_sets()
            first_moves: list[tuple[int, tuple[int, int], int, int]] = []
            for current in sorted(eligible):
                if current in city_cells:
                    continue
                source = owners.get(current)
                if source is None:
                    continue
                for dq, dr in AXIAL_DIRS:
                    neighbor = (current[0] + dq, current[1] + dr)
                    target = owners.get(neighbor)
                    if target is None or target == source or crosses_precision_seam(current, neighbor, precision_seams):
                        continue
                    before = topology_score(stats[source]) + topology_score(stats[target])
                    trial_source = sets[source] - {current}
                    trial_target = sets[target] | {current}
                    after = topology_score(topology_stats(trial_source)) + topology_score(topology_stats(trial_target))
                    first_moves.append((before - after, current, source, target))
            first_moves.sort(key=lambda item: (-item[0], item[1], item[2], item[3]))
            best_pair: tuple[int, tuple[int, int], int, int, tuple[int, int], int, int] | None = None
            for _, first_cell, first_source, first_target in first_moves[:60]:
                trial_owners = owners.copy()
                trial_owners[first_cell] = first_target
                trial_sets = [{qr for qr, value in trial_owners.items() if value == index} for index in range(province_count)]
                trial_stats = [topology_stats(item) for item in trial_sets]
                trial_score = total_score(trial_stats)
                for second_cell in sorted(eligible):
                    if second_cell in city_cells or second_cell == first_cell:
                        continue
                    second_source = trial_owners.get(second_cell)
                    if second_source is None:
                        continue
                    for dq, dr in AXIAL_DIRS:
                        second_neighbor = (second_cell[0] + dq, second_cell[1] + dr)
                        second_target = trial_owners.get(second_neighbor)
                        if second_target is None or second_target == second_source or crosses_precision_seam(second_cell, second_neighbor, precision_seams):
                            continue
                        second_before = topology_score(trial_stats[second_source]) + topology_score(trial_stats[second_target])
                        second_source_set = trial_sets[second_source] - {second_cell}
                        second_target_set = trial_sets[second_target] | {second_cell}
                        second_after = topology_score(topology_stats(second_source_set)) + topology_score(topology_stats(second_target_set))
                        candidate_score = trial_score - second_before + second_after
                        if candidate_score < current_score:
                            candidate = (candidate_score, first_cell, first_source, first_target, second_cell, second_source, second_target)
                            if best_pair is None or candidate < best_pair:
                                best_pair = candidate
            if best_pair is None:
                break
            _, first_cell, _, first_target, second_cell, _, second_target = best_pair
            owners[first_cell] = first_target
            owners[second_cell] = second_target
            stats = [topology_stats(tiles) for tiles in tile_sets()]
            current_score = total_score(stats)
            moves += 2
            continue
        current, source, target = best_move
        owners[current] = target
        stats = [topology_stats(tiles) for tiles in tile_sets()]
        current_score = total_score(stats)
        moves += 1
    return moves


def province_audits(data: dict[str, Any]) -> list[dict[str, Any]]:
    result = []
    for province in data.get("provinces", []):
        tiles = {(int(t["q"]), int(t["r"])) for t in province.get("tiles", [])}
        topology = topology_stats(tiles)
        result.append({
            "province_id": province.get("province_id", ""),
            "city_key": province.get("city_key", ""),
            "owner": province.get("owner", ""),
            "tile_count": len(tiles),
            "connected": connected(tiles),
            "topology_valid": topology["valid"],
            "open_vertex_count": topology["open"],
            "branch_vertex_count": topology["branch"],
            "loop_count": topology["loops"],
        })
    return result


def stage_special_metrics(path: Path, data: dict[str, Any], eligible: set[tuple[int, int]], assigned: set[tuple[int, int]]) -> dict[str, Any]:
    result: dict[str, Any] = {}
    if "xuanhe" in path.name:
        # The bridge map's main river is the explicit vertical water band.
        west = {qr for qr in eligible if qr[0] < 25}
        east = {qr for qr in eligible if qr[0] >= 25}
        result["west_bank_assigned_percentage"] = round(100.0 * len(west & assigned) / len(west), 2) if west else 100.0
        result["east_bank_assigned_percentage"] = round(100.0 * len(east & assigned) / len(east), 2) if east else 100.0
    if "dense_forest" in path.name:
        north = {qr for qr in eligible if qr[1] < 17}
        south = {qr for qr in eligible if qr[1] >= 17}
        result["north_kingdom_territory_coverage"] = round(100.0 * len(north & assigned) / len(north), 2) if north else 100.0
        result["south_clan_territory_coverage"] = round(100.0 * len(south & assigned) / len(south), 2) if south else 100.0
    return result


def main() -> None:
    metrics: list[dict[str, Any]] = []
    report_lines = [
        "# Chapter 1 map foundation audit",
        "",
        "Deterministic authoring pass: odd-r visual rectangle metadata + terrain-aware multi-source Province flood fill.",
        "",
        "Weights: road 0.55–0.65, plain 1.00, forest 1.45, rainforest 1.60, hill 1.95, mountain 2.75; river crossing 7.5; bridge crossing 0.75.",
        "",
    ]
    for path in MAPS:
        before = load_map(path)
        before_rect = STAGE3_BEFORE_RECT.copy() if "dense_forest" in path.name else rectangle_metrics(before)
        result = repartition(before)
        after = result["data"]
        after_rect = rectangle_metrics(after)
        write_map(path, after)

        eligible = result["eligible"]
        assigned = result["assigned"]
        unassigned = result["unassigned"]
        coverage = 100.0 * len(assigned) / len(eligible) if eligible else 100.0
        row = {
            "map": path.name,
            "before": before_rect,
            "after": after_rect,
            "layout": {k: after.get(k) for k in ["valid_cell_layout", "visual_shape", "logical_width", "logical_height", "layout_anchor_q", "layout_anchor_r"]},
            "eligible_land_hex_count": len(eligible),
            "province_assigned_land_hex_count": len(assigned),
            "unassigned_land_hex_count": len(unassigned),
            "coverage_percentage": round(coverage, 2),
            "smoothing_moves": result["smoothing_moves"],
            "topology_repair_moves": result["topology_repair_moves"],
            "provinces": province_audits(after),
            "unassigned": [
                {"coord": [q, r], "terrain": next((t.get("terrain", "") for t in after["tiles"] if int(t["q"]) == q and int(t["r"]) == r), ""), "reason": "no reachable city seed"}
                for q, r in unassigned
            ],
        }
        row.update(stage_special_metrics(path, after, eligible, assigned))
        metrics.append(row)
        report_lines.extend([
            f"## {path.stem}",
            "",
            f"- visual rectangle: {after.get('visual_shape') == 'rectangle'}; layout={after.get('valid_cell_layout')}",
            f"- before valid={before_rect['valid_hex_count']} bounds=({before_rect['world_min_x']:.1f},{before_rect['world_min_y']:.1f})..({before_rect['world_max_x']:.1f},{before_rect['world_max_y']:.1f}) edge_variation=({before_rect['left_edge_variation']:.1f},{before_rect['right_edge_variation']:.1f})",
            f"- after valid={after_rect['valid_hex_count']} bounds=({after_rect['world_min_x']:.1f},{after_rect['world_min_y']:.1f})..({after_rect['world_max_x']:.1f},{after_rect['world_max_y']:.1f}) edge_variation=({after_rect['left_edge_variation']:.1f},{after_rect['right_edge_variation']:.1f})",
            f"- Province eligible={len(eligible)} assigned={len(assigned)} unassigned={len(unassigned)} coverage={coverage:.2f}% smoothing_moves={result['smoothing_moves']} topology_repair_moves={result['topology_repair_moves']}",
            "- provinces:",
        ])
        for audit in row["provinces"]:
            report_lines.append(f"  - {audit['province_id']} city={audit['city_key']} tiles={audit['tile_count']} owner={audit['owner']} connected={audit['connected']}")
        if unassigned:
            report_lines.append(f"- unassigned: {row['unassigned']}")
        for label in ("west_bank_assigned_percentage", "east_bank_assigned_percentage", "north_kingdom_territory_coverage", "south_clan_territory_coverage"):
            if label in row:
                report_lines.append(f"- {label}={row[label]}%")
        report_lines.append("")

    METRICS_JSON.write_text(json.dumps(metrics, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    REPORT.write_text("\n".join(report_lines), encoding="utf-8")
    print("CHAPTER1_PROVINCE_PARTITION_DONE maps=%d report=%s" % (len(MAPS), REPORT))
    for row in metrics:
        print("MAP_AUDIT map=%s valid=%d eligible=%d assigned=%d unassigned=%d coverage=%.2f%% edge_variation=%.1f/%.1f" % (
            row["map"], row["after"]["valid_hex_count"], row["eligible_land_hex_count"],
            row["province_assigned_land_hex_count"], row["unassigned_land_hex_count"],
            row["coverage_percentage"], row["after"]["left_edge_variation"], row["after"]["right_edge_variation"],
        ))


if __name__ == "__main__":
    main()
