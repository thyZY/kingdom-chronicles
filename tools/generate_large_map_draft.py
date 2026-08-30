"""
Generate a large draft map JSON from manual hex map images.

Inputs:
  assets/art_reference/manual_map/terrain_layer.png  - colored terrain hexes
  assets/art_reference/manual_map/marked_layer.png   - cities, units, province borders
  reports/map_rect_hex_centers.csv                   - hex center coordinates
  data/terrains.json                                  - terrain color definitions
  data/maps/test_map_01.json                          - template map structure

Output:
  data/maps/test_map_bonadesk_large_01.draft.json
  reports/test_map_bonadesk_large_01_preview.png
  reports/test_map_bonadesk_large_01_report.md
  reports/test_map_bonadesk_large_01_city_unit_table.csv
  reports/test_map_bonadesk_large_01_terrain_counts.csv
"""

import csv
import json
import math
import os
import sys

from PIL import Image, ImageDraw, ImageFont

# ---- Paths ----
TERRAIN_LAYER = "assets/art_reference/manual_map/terrain_layer.png"
MARKED_LAYER = "assets/art_reference/manual_map/marked_layer.png"
CSV_PATH = "reports/map_rect_hex_centers.csv"
TERRAINS_JSON = "data/terrains.json"
TEMPLATE_MAP = "data/maps/test_map_01.json"
OUT_MAP = "data/maps/test_map_bonadesk_large_01.draft.json"
OUT_PREVIEW = "reports/test_map_bonadesk_large_01_preview.png"
OUT_REPORT = "reports/test_map_bonadesk_large_01_report.md"
OUT_CITY_UNIT = "reports/test_map_bonadesk_large_01_city_unit_table.csv"
OUT_TERRAIN_COUNTS = "reports/test_map_bonadesk_large_01_terrain_counts.csv"
OUT_PROVINCE_DEBUG = "reports/province_boundary_debug.png"

# ---- Load input images ----
terrain_img = Image.open(TERRAIN_LAYER).convert("RGBA")
marked_img = Image.open(MARKED_LAYER).convert("RGBA")
tl_w, tl_h = terrain_img.size
ml_w, ml_h = marked_img.size

print(f"terrain_layer: {tl_w}x{tl_h}")
print(f"marked_layer: {ml_w}x{ml_h}")

# ---- Load terrain config ----
with open(TERRAINS_JSON, "r", encoding="utf-8") as f:
    terrain_config = json.load(f)

# ---- Load CSV hex centers ----
hex_entries = []
with open(CSV_PATH, "r", encoding="utf-8") as f:
    reader = csv.DictReader(f)
    for row in reader:
        hex_entries.append(
            {
                "col": int(row["col"]),
                "row": int(row["row"]),
                "q": int(row["axial_q"]),
                "r": int(row["axial_r"]),
                "ox": int(row["center_x"]),
                "oy": int(row["center_y"]),
            }
        )

print(f"Total CSV entries: {len(hex_entries)}")

# ---- Scale overlay coords to terrain/marked layer coords ----
# The CSV centers are in overlay image space (from the 8x scaled ref image).
# We need to map them to the terrain_layer and marked_layer images.
# Use proportional scaling based on image width.
overlay_w, overlay_h = 1776, 1752


def scale_to_terrain(x, y):
    sx = int(x * tl_w / overlay_w)
    sy = int(y * tl_h / overlay_h)
    return sx, sy


def scale_to_marked(x, y):
    sx = int(x * ml_w / overlay_w)
    sy = int(y * ml_h / overlay_h)
    return sx, sy


# ---- Color distance ----
def color_distance(c1, c2):
    return sum((a - b) ** 2 for a, b in zip(c1[:3], c2[:3])) ** 0.5


# ---- Build terrain color palette from terrains.json ----
TERRAIN_IDS = [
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

terrain_palette = []
for tid in TERRAIN_IDS:
    if tid in terrain_config:
        color_hex = terrain_config[tid].get("color", "#000000")
        r = int(color_hex[1:3], 16)
        g = int(color_hex[3:5], 16)
        b = int(color_hex[5:7], 16)
        terrain_palette.append((tid, (r, g, b)))
        print(f"  Palette: {tid} = #{r:02X}{g:02X}{b:02X}")

# ---- Step 1: Determine active map region (exclude legend + bg) ----
# The terrain_layer has a legend area in the top-left corner.
# Create a mask: non-background pixels.
# A pixel is "background" if it's nearly black (R+G+B < 30) or transparent.

bg_threshold = 60  # sum of RGB
mask = Image.new("L", terrain_img.size, 0)
for y in range(terrain_img.height):
    for x in range(terrain_img.width):
        r, g, b, a = terrain_img.getpixel((x, y))
        if a < 128:
            continue  # transparent = background
        if r + g + b < bg_threshold:
            continue  # near-black = grid lines or background
        mask.putpixel((x, y), 255)

# Find connected components > 5000 pixels (the main map)
from PIL import ImageFilter

# Simple flood-fill from center: start from near image center
cx = terrain_img.width // 2
cy = terrain_img.height // 2
visited = set()
stack = [(cx, cy)]
main_mask = Image.new("L", terrain_img.size, 0)
while stack and len(visited) < 500000:
    x, y = stack.pop()
    if (x, y) in visited:
        continue
    if x < 0 or y < 0 or x >= terrain_img.width or y >= terrain_img.height:
        continue
    if mask.getpixel((x, y)) == 0:
        continue
    visited.add((x, y))
    main_mask.putpixel((x, y), 255)
    for dx, dy in [(1, 0), (-1, 0), (0, 1), (0, -1)]:
        stack.append((x + dx, y + dy))

print(f"Main map mask: {len(visited)} pixels")

# ---- Step 2: Classify each hex ----
HEX_SIZE = 21.50  # from the overlay generator

tiles = []
skipped_legend = 0
skipped_bg = 0
tile_terrain_counts = {}

for entry in hex_entries:
    ox, oy = entry["ox"], entry["oy"]
    tx, ty = scale_to_terrain(ox, oy)
    q, r = entry["q"], entry["r"]

    # Check if this hex center falls on the main map
    if tx < 0 or ty < 0 or tx >= tl_w or ty >= tl_h:
        skipped_bg += 1
        continue
    if main_mask.getpixel((tx, ty)) == 0:
        skipped_bg += 1
        continue

    # Sample pixels around the hex center (ignore black grid lines)
    sample_radius = max(2, int(HEX_SIZE * tl_w / overlay_w * 0.3))
    colors = []
    for dy in range(-sample_radius, sample_radius + 1):
        for dx in range(-sample_radius, sample_radius + 1):
            sx = tx + dx
            sy = ty + dy
            if 0 <= sx < tl_w and 0 <= sy < tl_h:
                r, g, b, a = terrain_img.getpixel((sx, sy))
                if a < 128:
                    continue
                if r + g + b < bg_threshold:
                    continue
                colors.append((r, g, b))

    if not colors:
        # fallback: use the single center pixel
        r, g, b, a = terrain_img.getpixel((tx, ty))
        if a >= 128 and r + g + b >= bg_threshold:
            avg_color = (r, g, b)
        else:
            skipped_bg += 1
            continue
    else:
        avg_r = sum(c[0] for c in colors) // len(colors)
        avg_g = sum(c[1] for c in colors) // len(colors)
        avg_b = sum(c[2] for c in colors) // len(colors)
        avg_color = (avg_r, avg_g, avg_b)

    # Match to closest terrain palette
    best_dist = float("inf")
    best_id = "plain"
    for tid, tcol in terrain_palette:
        d = color_distance(avg_color, tcol)
        if d < best_dist:
            best_dist = d
            best_id = tid

    # Skip if the color is too far from any palette entry (likely legend)
    if best_dist > 120:
        skipped_legend += 1
        continue

    tiles.append({"q": q, "r": r, "terrain": best_id})
    tile_terrain_counts[best_id] = tile_terrain_counts.get(best_id, 0) + 1

print(f"Tiles generated: {len(tiles)}")
print(f"Skipped (background): {skipped_bg}")
print(f"Skipped (legend/unmatched): {skipped_legend}")
print(f"Terrain counts: {tile_terrain_counts}")

# ---- Step 3: Detect cities from marked_layer ----
# Cities are marked with distinctive colors on the marked_layer.
# Look for red/magenta markers (city labels) and large gray areas (city graphics).
# Strategy: find high-saturation red pixels near hex centers, then snap to nearest hex.

tile_lookup = {(t["q"], t["r"]): t for t in tiles}


def marked_sample(ox, oy):
    mx, my = scale_to_marked(ox, oy)
    if 0 <= mx < ml_w and 0 <= my < ml_h:
        return marked_img.getpixel((mx, my))
    return (0, 0, 0, 0)


def find_nearest_tile(q, r, max_dist=3):
    """Find the nearest valid tile if the exact q,r doesn't exist."""
    if (q, r) in tile_lookup:
        return q, r
    for d in range(1, max_dist + 1):
        for dq in range(-d, d + 1):
            for dr in range(-d, d + 1):
                if abs(dq) + abs(dr) <= d:
                    if (q + dq, r + dr) in tile_lookup:
                        return q + dq, r + dr
    return None


# City detection: scan hex centers for red/city markers
# Red pixels have R > 150, G < 100, B < 100
potential_cities = []
for entry in hex_entries:
    ox, oy = entry["ox"], entry["oy"]
    mx, my = scale_to_marked(ox, oy)
    if mx < 0 or my < 0 or mx >= ml_w or my >= ml_h:
        continue
    r, g, b, a = marked_img.getpixel((mx, my))
    if a < 128:
        continue
    # Check for red city markers
    if r > 150 and g < 100 and b < 100 and r > g + 40:
        q, r = entry["q"], entry["q"]
        nt = find_nearest_tile(q, r)
        if nt:
            potential_cities.append((nt[0], nt[1], (r, g, b)))

# Also scan for large gray city regions
# Gray pixels where R, G, B are all in ~100-200 range and close to each other
gray_city_regions = []
for entry in hex_entries:
    ox, oy = entry["ox"], entry["oy"]
    mx, my = scale_to_marked(ox, oy)
    if mx < 0 or my < 0 or mx >= ml_w or my >= ml_h:
        continue
    r, g, b, a = marked_img.getpixel((mx, my))
    if a < 128:
        continue
    # Gray: R, G, B all > 100 and all < 250, color diff < 40
    if 100 < r < 250 and 100 < g < 250 and 100 < b < 250:
        diff = max(abs(r - g), abs(g - b), abs(b - r))
        if diff < 40:
            q, r = entry["q"], entry["r"]
            nt = find_nearest_tile(q, r)
            if nt:
                gray_city_regions.append(nt)


# Deduplicate gray city regions (cluster nearby hexes)
def cluster_hexes(hex_list, max_dist=3):
    if not hex_list:
        return []
    clusters = []
    used = set()
    for h in hex_list:
        if h in used:
            continue
        cluster = [h]
        used.add(h)
        for h2 in hex_list:
            if h2 in used:
                continue
            # Check distance
            dq = abs(h[0] - h2[0])
            dr = abs(h[1] - h2[1])
            if dq + dr <= max_dist:
                cluster.append(h2)
                used.add(h2)
        clusters.append(cluster)
    return clusters


city_clusters = cluster_hexes(gray_city_regions, 4)
print(f"Gray city region clusters: {len(city_clusters)}")

# ---- Create cities ----
# Define known cities and try to match to clusters or markers
cities = []


# City 1: Bonadesk (唐纳德斯克) - capital - find nearest cluster near center-left area
def find_city_tile(name, approx_q, approx_r, tile_lookup, max_dist=10):
    """Find the best tile for a city."""
    for d in range(max_dist + 1):
        for dq in range(-d, d + 1):
            for dr in range(-d, d + 1):
                if abs(dq) + abs(dr) <= d:
                    q = approx_q + dq
                    r = approx_r + dr
                    if (q, r) in tile_lookup:
                        # Prefer non-water, non-mountain tiles
                        terrain = tile_lookup[(q, r)]["terrain"]
                        if terrain in (
                            "lake",
                            "ocean_shallow",
                            "ocean_deep",
                            "high_mountain",
                        ):
                            continue
                        return q, r
    return None


city_specs = [
    {
        "id": "bonadesk",
        "name": "唐纳德斯克",
        "approx_q": 23,
        "approx_r": 22,
        "owner": "kingdom",
        "is_capital": True,
        "city_type": "kingdom_capital",
        "max_city_level": 6,
        "city_level": 4,
        "defense_level": 4,
        "defense_hp": 240,
        "defense_max_hp": 240,
    },
    {
        "id": "pagel_town",
        "name": "帕格尔镇",
        "approx_q": 35,
        "approx_r": 35,
        "owner": "kingdom",
        "is_capital": False,
        "city_type": "kingdom_outpost",
        "max_city_level": 3,
        "city_level": 2,
        "defense_level": 2,
        "defense_hp": 110,
        "defense_max_hp": 110,
    },
    {
        "id": "heartbreak_fort",
        "name": "伤心堡",
        "approx_q": 10,
        "approx_r": 33,
        "owner": "clan",
        "is_capital": False,
        "city_type": "neutral_town",
        "max_city_level": 4,
        "city_level": 3,
        "defense_level": 3,
        "defense_hp": 160,
        "defense_max_hp": 160,
    },
]

for spec in city_specs:
    pos = find_city_tile(spec["name"], spec["approx_q"], spec["approx_r"], tile_lookup)
    if pos:
        q, r = pos
        base_terrain = tile_lookup[(q, r)]["terrain"]
        # Change tile terrain to city
        tile_lookup[(q, r)]["terrain"] = "city"
        city_entry = {
            "id": spec["id"],
            "name": spec["name"],
            "q": q,
            "r": r,
            "owner": spec["owner"],
            "base_terrain": base_terrain,
            "is_capital": spec["is_capital"],
            "city_type": spec["city_type"],
            "max_city_level": spec["max_city_level"],
            "city_level": spec["city_level"],
            "defense_level": spec["defense_level"],
            "defense_hp": spec["defense_hp"],
            "defense_max_hp": spec["defense_max_hp"],
            "is_besieged": False,
            "income": {"gold": 30, "iron": 0, "horse": 0, "crystal": 0},
            "buildings": {
                "market": 0,
                "housing": 0,
                "blacksmith": 0,
                "stable": 0,
                "magic_academy": 0,
            },
        }
        cities.append(city_entry)
        print(
            f"City placed: {spec['name']} at ({q}, {r}), base terrain: {base_terrain}"
        )

# ---- Step 4: Detect units from marked_layer ----
# Blue = kingdom, Red = clan
# Small circles = infantry, other markers = ranged/cavalry/engineer
# Simplification: mark all blue as kingdom_militia, all red as clan_warrior

units = []
unit_terrains_blocked = {"lake", "ocean_shallow", "ocean_deep", "high_mountain", "city"}

for entry in hex_entries:
    ox, oy = entry["ox"], entry["oy"]
    mx, my = scale_to_marked(ox, oy)
    if mx < 0 or my < 0 or mx >= ml_w or my >= ml_h:
        continue
    r, g, b, a = marked_img.getpixel((mx, my))
    if a < 128:
        continue

    q, r = entry["q"], entry["r"]
    if (q, r) not in tile_lookup:
        continue
    terrain = tile_lookup[(q, r)]["terrain"]
    if terrain in unit_terrains_blocked:
        continue

    unit_id = None
    # Blue (kingdom): B > 150, R < 100, G < 120
    if b > 150 and r < 120 and g < 130 and b > r + 30:
        unit_id = "kingdom_militia"
        # Check for archer markers (green tint or specific shape)
        # Simplified: all blue = militia for now
    # Red (clan): R > 150, G < 100, B < 100
    elif r > 150 and g < 110 and b < 110 and r > g + 30:
        unit_id = "clan_warrior"

    if unit_id:
        # Avoid duplicate units on same tile
        already = any(u["q"] == q and u["r"] == r for u in units)
        if not already:
            units.append({"unit_id": unit_id, "q": q, "r": r})

print(f"Units detected: {len(units)}")

# ---- Step 5: Provinces (simple placeholder) ----
# Since province boundary extraction from the marked_layer is complex,
# create empty provinces for each city

provinces = []
for city in cities:
    province_id = f"province_{city['id']}"
    prov = {
        "province_id": province_id,
        "name": city["name"] + "行省",
        "city_key": city["id"],
        "owner": city["owner"],
        "tiles": [{"q": city["q"], "r": city["r"]}],
        "building_capacity": 2,
        "town_capacity": 0,
        "buildings": [],
        "towns": [],
        "status": "normal",
    }
    provinces.append(prov)

# ---- Step 6: Build the final JSON ----
# Find bounds
all_q = [t["q"] for t in tiles]
all_r = [t["r"] for t in tiles]
min_q, max_q = min(all_q), max(all_q)
min_r, max_r = min(all_r), max(all_r)
width = max_q - min_q + 1
height = max_r - min_r + 1

map_data = {
    "name": "test_map_bonadesk_large_01",
    "layout": "pointy_top",
    "coordinate_system": "axial",
    "width": width,
    "height": height,
    "tiles": sorted(tiles, key=lambda t: (t["q"], t["r"])),
    "edges": [],
    "cities": cities,
    "initial_units": units,
    "provinces": provinces,
}

with open(OUT_MAP, "w", encoding="utf-8") as f:
    json.dump(map_data, f, indent=2, ensure_ascii=False)
print(f"Map JSON saved: {OUT_MAP}")
print(f"  Width: {width}, Height: {height}")

# ---- Step 7: Generate preview ----
preview_w = 1200
preview_h = int(preview_w * tl_h / tl_w)
preview = Image.new("RGB", (preview_w, preview_h), (30, 30, 30))
draw = ImageDraw.Draw(preview)

# Build tile lookup with terrain colors
tile_colors = {}
for tid, tcol in terrain_palette:
    tile_colors[tid] = tcol

# City tile color
city_color = (200, 80, 80)

# Draw hexes (simplified: draw small circles at scaled positions)
sc = preview_w / tl_w  # scale from terrain_layer to preview
hex_size_px = max(2, int(3 * sc))

for entry in hex_entries:
    ox, oy = entry["ox"], entry["oy"]
    tx, ty = scale_to_terrain(ox, oy)
    cq, cr = entry["q"], entry["r"]
    px = int(tx * sc)
    py = int(ty * sc)

    if (cq, cr) in tile_lookup:
        terrain = tile_lookup[(cq, cr)]["terrain"]
        color = tile_colors.get(terrain, (100, 100, 100))
        if terrain == "city":
            color = city_color
        draw.regular_polygon(
            (px, py, hex_size_px * 2), 6, 0, fill=color, outline=(200, 200, 200, 128)
        )

# Draw city labels
font_small = None
try:
    font_small = ImageFont.truetype("arial.ttf", 10)
except:
    font_small = ImageFont.load_default()

for city in cities:
    cq, cr = city["q"], city["r"]
    for entry in hex_entries:
        if entry["q"] == cq and entry["r"] == cr:
            ox, oy = entry["ox"], entry["oy"]
            tx, ty = scale_to_terrain(ox, oy)
            px = int(tx * sc)
            py = int(ty * sc)
            # Gold outline for city
            draw.regular_polygon(
                (px, py, hex_size_px * 2 + 2), 6, 0, outline=(255, 215, 0)
            )
            # Label
            label = city["name"][:4]
            draw.text((px - 10, py - 12), label, fill=(255, 255, 200), font=font_small)

# Draw unit dots
for unit in units:
    for entry in hex_entries:
        if entry["q"] == unit["q"] and entry["r"] == unit["r"]:
            ox, oy = entry["ox"], entry["oy"]
            tx, ty = scale_to_terrain(ox, oy)
            px = int(tx * sc)
            py = int(ty * sc)
            is_kingdom = "kingdom" in unit["unit_id"]
            color = (50, 100, 255) if is_kingdom else (255, 80, 80)
            draw.ellipse([px - 4, py - 4, px + 4, py + 4], fill=color)

preview.save(OUT_PREVIEW)
print(f"Preview saved: {OUT_PREVIEW}")

# ---- Step 8: Write reports ----

# Terrain counts CSV
with open(OUT_TERRAIN_COUNTS, "w", newline="", encoding="utf-8") as f:
    writer = csv.writer(f)
    writer.writerow(["terrain_id", "count"])
    for tid in sorted(tile_terrain_counts.keys()):
        writer.writerow([tid, tile_terrain_counts[tid]])
print(f"Terrain counts saved: {OUT_TERRAIN_COUNTS}")

# City/Unit table CSV
with open(OUT_CITY_UNIT, "w", newline="", encoding="utf-8") as f:
    writer = csv.writer(f)
    writer.writerow(["type", "name/id", "q", "r"])
    for city in cities:
        writer.writerow(["city", city["name"], city["q"], city["r"]])
    for unit in units:
        writer.writerow(["unit", unit["unit_id"], unit["q"], unit["r"]])
print(f"City/Unit table saved: {OUT_CITY_UNIT}")

# Markdown report
with open(OUT_REPORT, "w", encoding="utf-8") as f:
    f.write(f"""# 大地图生成报告：test_map_bonadesk_large_01

## 输入文件
- terrain_layer.png: {tl_w}x{tl_h}
- marked_layer.png: {ml_w}x{ml_h}
- CSV 中心点: {len(hex_entries)} 个

## 生成结果
- **有效 tile 数**: {len(tiles)}
- **被排除（背景/格线）**: {skipped_bg}
- **被排除（图例/颜色不匹配）**: {skipped_legend}
- **地图 JSON**: {OUT_MAP}

## 地形统计
| terrain_id | 数量 |
|-----------|------|
""")
    for tid in sorted(tile_terrain_counts.keys()):
        f.write(f"| {tid} | {tile_terrain_counts[tid]} |\n")

    f.write(f"""
## 城市
| 名称 | q | r | 阵营 | 类型 |
|------|---|---|------|------|
""")
    for city in cities:
        f.write(
            f"| {city['name']} | {city['q']} | {city['r']} | {city['owner']} | {city['city_type']} |\n"
        )

    f.write(f"""
## 初始单位
- 总数: {len(units)}
- 王国方: {sum(1 for u in units if "kingdom" in u["unit_id"])}
- 氏族方: {sum(1 for u in units if "clan" in u["unit_id"])}

## 行省
- 数量: {len(provinces)}
- 由于自动提取行省边界困难，当前 provinces 仅包含城市基础格。
- 后续需人工在 marked_layer.png 基础上圈定行省 boundary。

## 道路与河流
- 本轮未生成道路和河流。
- marked_layer.png 中如有标注，后续人工添加。

## 需人工确认
1. 城市坐标是否准确。
2. 伤心堡阵营按图标判断应为 clan，但 marked_layer 中可能有文字标注需确认。
3. 初始单位类型和分布是否正确。
4. 行省边界需要人工绘制。
5. 河流与道路需要人工标注。
6. 部分地形颜色匹配可能不准确，特别是接近色（如 forest vs rainforest）。
""")

print(f"Report saved: {OUT_REPORT}")
print("Done.")
