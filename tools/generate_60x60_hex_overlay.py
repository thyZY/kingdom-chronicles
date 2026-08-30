"""
Generate a rectangular offset hex grid overlay on the reference image.

Uses odd-r offset coordinates for a pointy-top hex grid,
creating a visually rectangular coverage area.

Outputs:
  reports/map_rect_hex_overlay.png    - overlay image
  reports/map_rect_hex_centers.csv    - hex center coordinates and colors
  reports/map_rect_hex_overlay_summary.md - summary report
"""

import csv
import math
import os
from PIL import Image, ImageDraw, ImageFont

SRC_IMAGE = "assets/art_reference/易制地图输出_202607091208.png"
OUT_OVERLAY = "reports/map_rect_hex_overlay.png"
OUT_CSV = "reports/map_rect_hex_centers.csv"
OUT_SUMMARY = "reports/map_rect_hex_overlay_summary.md"

SQRT3 = math.sqrt(3)
SCALE = 8  # scale factor for the tiny source image (222x219)


def offset_to_axial(col, row):
    """Convert odd-r offset coordinates to axial (q, r)."""
    r = row
    q = col - (row - (row % 2)) // 2
    return q, r


def axial_to_offset(q, r):
    """Convert axial to odd-r offset coordinates."""
    row = r
    col = q + (r - (r % 2)) // 2
    return col, row


def offset_center(col, row, hex_size):
    """Return pixel center (x, y) for odd-r offset hex."""
    x = hex_size * SQRT3 * (col + 0.5 * (row % 2))
    y = hex_size * 1.5 * row
    return x, y


def hex_corners(cx, cy, size):
    """Return 6 corner points for a pointy-top hex centered at (cx, cy)."""
    points = []
    for i in range(6):
        angle_deg = 60.0 * i - 30.0
        angle_rad = math.radians(angle_deg)
        px = cx + size * math.cos(angle_rad)
        py = cy + size * math.sin(angle_rad)
        points.append((px, py))
    return points


def evaluate_grid(cols, rows, hex_size):
    """Return (total_cells, grid_width, grid_height, coverage_ratio)."""
    total = cols * rows
    # Grid dimensions for odd-r pointy-top
    gw = hex_size * SQRT3 * (cols + 0.5)  # extra 0.5 for odd row shift
    gh = hex_size * 1.5 * rows + hex_size * 0.5  # extra for pointy top/bottom
    return total, gw, gh


def main():
    os.makedirs("reports", exist_ok=True)

    # Load source image
    src = Image.open(SRC_IMAGE)
    src_w, src_h = src.size
    print(f"Source image: {src_w}x{src_h}")

    img_w = src_w * SCALE
    img_h = src_h * SCALE
    img = src.resize((img_w, img_h), Image.NEAREST)
    print(f"Scaled image: {img_w}x{img_h}")

    # ---- Auto-select best grid dimensions ----
    target_min = 2500
    target_max = 3600
    best = None
    best_score = -1.0

    for cols in range(40, 71):
        for rows in range(40, 71):
            total, gw, gh = evaluate_grid(cols, rows, 1.0)  # relative size
            if total < target_min or total > target_max:
                continue
            # hex_size is limited by both width and height
            hs_by_w = img_w / (SQRT3 * (cols + 0.5))
            hs_by_h = img_h / (1.5 * rows + 0.5)
            hs = min(hs_by_w, hs_by_h)
            # Score: prefer larger hex_size and higher coverage
            coverage = min(img_w / (hs * SQRT3 * (cols + 0.5)),
                           img_h / (hs * 1.5 * rows + hs * 0.5))
            coverage = min(coverage, 1.0)
            # Score formula: hex_size * coverage
            score = hs * coverage
            if score > best_score:
                best_score = score
                best = (cols, rows, total, hs, coverage)

    if best is None:
        print("ERROR: No valid grid configuration found!")
        return

    cols, rows, total_cells, hex_size, coverage = best
    print(f"Selected: cols={cols}, rows={rows}, total={total_cells}")
    print(f"  hex_size={hex_size:.2f}, coverage={coverage:.2%}")
    print(f"  score={best_score:.2f}")

    # ---- Generate hex centers ----
    centers = {}
    for col in range(cols):
        for row in range(rows):
            cx, cy = offset_center(col, row, hex_size)
            centers[(col, row)] = (cx, cy)

    # Find bounding box and center
    all_x = [cx for (cx, cy) in centers.values()]
    all_y = [cy for (cx, cy) in centers.values()]
    grid_min_x, grid_max_x = min(all_x), max(all_x)
    grid_min_y, grid_max_y = min(all_y), max(all_y)
    grid_w = grid_max_x - grid_min_x
    grid_h = grid_max_y - grid_min_y

    offset_x = (img_w - grid_w) / 2.0 - grid_min_x
    offset_y = (img_h - grid_h) / 2.0 - grid_min_y

    for key in centers:
        cx, cy = centers[key]
        centers[key] = (cx + offset_x, cy + offset_y)

    print(f"Grid offset: ({offset_x:.0f}, {offset_y:.0f}), size: {grid_w:.0f}x{grid_h:.0f}")

    # ---- Draw overlay ----
    overlay = img.convert("RGBA")
    hex_layer = Image.new("RGBA", overlay.size, (0, 0, 0, 0))
    draw = ImageDraw.Draw(hex_layer)

    font_small = None
    try:
        font_small = ImageFont.truetype("arial.ttf", 9)
    except (OSError, IOError):
        font_small = ImageFont.load_default()

    line_color = (0, 0, 0, 100)
    grid_color = (0, 0, 0, 200)
    coord_color = (255, 255, 255, 220)

    for col in range(cols):
        for row in range(rows):
            cx, cy = centers.get((col, row), (0, 0))
            corners = hex_corners(cx, cy, hex_size)

            is_grid = (col % 10 == 0 and row % 10 == 0)
            color = grid_color if is_grid else line_color
            width = 4 if is_grid else 2

            for i in range(6):
                x1, y1 = corners[i]
                x2, y2 = corners[(i + 1) % 6]
                draw.line([(x1, y1), (x2, y2)], fill=color, width=width)

            # Label every 10th
            if col % 10 == 0 and row % 10 == 0:
                label = f"{col},{row}"
                bbox = draw.textbbox((0, 0), label, font=font_small) if font_small else (0, 0, 25, 9)
                tw = bbox[2] - bbox[0]
                th = bbox[3] - bbox[1]
                lx = cx - tw // 2
                ly = cy - th // 2
                draw.rectangle([lx - 1, ly - 1, lx + tw + 1, ly + th + 1],
                               fill=(0, 0, 0, 160))
                draw.text((lx, ly), label, fill=coord_color, font=font_small)

    result = Image.alpha_composite(overlay, hex_layer)
    result = result.convert("RGB")
    result.save(OUT_OVERLAY)
    print(f"Overlay saved: {OUT_OVERLAY}")

    # ---- Write CSV ----
    with open(OUT_CSV, "w", newline="", encoding="utf-8") as f:
        writer = csv.writer(f)
        writer.writerow(["col", "row", "axial_q", "axial_r",
                         "center_x", "center_y",
                         "inside_image",
                         "sample_r", "sample_g", "sample_b", "sample_hex"])

        for col in range(cols):
            for row in range(rows):
                cx, cy = centers.get((col, row), (0, 0))
                aq, ar = offset_to_axial(col, row)
                # Source image coordinate for sampling
                src_x = int(cx / SCALE)
                src_y = int(cy / SCALE)
                inside = 1 if (0 <= src_x < src_w and 0 <= src_y < src_h) else 0
                src_x = max(0, min(src_x, src_w - 1))
                src_y = max(0, min(src_y, src_h - 1))
                pixel = src.getpixel((src_x, src_y))
                rv, gv, bv = pixel[:3]
                hex_color = f"#{rv:02X}{gv:02X}{bv:02X}"
                writer.writerow([col, row, aq, ar,
                                 int(cx), int(cy), inside,
                                 rv, gv, bv, hex_color])

    print(f"CSV saved: {OUT_CSV}")

    # ---- Write Summary ----
    with open(OUT_SUMMARY, "w", encoding="utf-8") as f:
        f.write(f"""# 矩形六边形网格覆盖摘要

## 参考图片
- 路径: `{SRC_IMAGE}`
- 原始尺寸: {src_w}×{src_h}px
- 放大倍数: {SCALE}×
- 放大后尺寸: {img_w}×{img_h}px

## 网格参数
- **坐标系**: odd-r offset (col, row)
- **六边形朝向**: pointy-top
- **行数 (rows)**: {rows}
- **列数 (cols)**: {cols}
- **总格子数**: {total_cells}
- **六边形半径 (hex_size)**: {hex_size:.2f}px（放大后坐标）
- **水平偏移模式**: 奇数行右移半格 (odd-r)
- **轴向 q/r 范围**: q ≈ {cols//2} 列, r = {rows} 行

## 网格覆盖
- 放大后网格尺寸: {grid_w:.0f}×{grid_h:.0f}px
- 图片尺寸: {img_w}×{img_h}px
- 覆盖率: {coverage:.1%}

## 城市单格抽象约束
- 原图中面积较大的城市图案，在最终地图抽象中 **每个城市只占 1 个六边形格**。
- 周围灰色的城区建筑群仅作为参考背景，不应解释为多格 city terrain。
- 城市格的基础地形可能是 plain、hill 等，逻辑上通过 `"terrain": "city"` 标记单格。

## 后续生成地图 JSON 的步骤
1. 本 overlay 使用 offset (col, row) 坐标。
2. 实际地图 JSON 需要使用 axial (q, r) 坐标。
3. 转换公式（odd-r → axial）:
   - `q = col - (row - row%2) // 2`
   - `r = row`
4. 地形分类通过中心点采样颜色或人工判读确定。
5. 每个 tile 在 JSON 中表示为: `{{"q": q, "r": r, "terrain": "terrain_id"}}`
""")
    print(f"Summary saved: {OUT_SUMMARY}")
    print("Done.")


if __name__ == "__main__":
    main()
