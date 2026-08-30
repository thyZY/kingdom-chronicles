from pathlib import Path
from PIL import Image, ImageDraw


ROOT = Path(__file__).resolve().parents[1]
REFERENCE_CANDIDATES = [
    ROOT / "assets/buildings/provincial_market/provincial_market_idle_00_master.png",
    ROOT / "assets/buildings/provincial_market/master/provincial_market_idle_00_master.png",
]
REFERENCE_CANDIDATES.extend(
    sorted((ROOT / "assets/buildings").glob("provincial_*/master/*_idle_00_master.png"))
)


def reference_geometry():
    for path in REFERENCE_CANDIDATES:
        if not path.exists():
            continue
        with Image.open(path) as source:
            rgba = source.convert("RGBA")
            bbox = rgba.getbbox()
            if bbox:
                return rgba.size, bbox, path
    return (1024, 1024), (90, 110, 934, 914), None


SIZE, BBOX, REFERENCE = reference_geometry()
SCALE = 2
W, H = SIZE[0] * SCALE, SIZE[1] * SCALE
BX = tuple(value * SCALE for value in BBOX)


def pt(x, y):
    left, top, right, bottom = BX
    return (int(left + x * (right - left)), int(top + y * (bottom - top)))


def polygon(draw, coords, fill, outline=None, width=1):
    points = [pt(x, y) for x, y in coords]
    draw.polygon(points, fill=fill)
    if outline:
        draw.line(points + [points[0]], fill=outline, width=width * SCALE, joint="curve")


def line(draw, coords, fill, width):
    draw.line([pt(x, y) for x, y in coords], fill=fill, width=width * SCALE, joint="curve")


def ellipse(draw, box, fill, outline=None, width=1):
    draw.ellipse((*pt(box[0], box[1]), *pt(box[2], box[3])), fill=fill, outline=outline, width=width * SCALE)


def base_image():
    image = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image, "RGBA")
    ellipse(draw, (0.12, 0.67, 0.88, 0.93), (26, 20, 13, 58))
    polygon(draw, [(0.12, 0.58), (0.48, 0.36), (0.90, 0.57), (0.55, 0.82)], (92, 75, 52, 255), (48, 38, 26, 255), 3)
    polygon(draw, [(0.15, 0.57), (0.48, 0.39), (0.86, 0.58), (0.55, 0.78)], (127, 105, 70, 255))
    return image, draw


def fence(draw, broken=False):
    posts = [(0.18, 0.57), (0.28, 0.51), (0.40, 0.45), (0.55, 0.49), (0.70, 0.55), (0.82, 0.61)]
    for index, (x, y) in enumerate(posts):
        if broken and index in (2, 4):
            line(draw, [(x, y + 0.06), (x + 0.04, y + 0.13)], (78, 45, 25, 255), 9)
        else:
            line(draw, [(x, y + 0.05), (x, y - 0.08)], (105, 63, 31, 255), 10)
    line(draw, [(0.18, 0.55), (0.40, 0.43)], (128, 76, 36, 255), 7)
    line(draw, [(0.55, 0.47), (0.82, 0.59)], (128, 76, 36, 255), 7)


def draw_barracks(plundered=False):
    image, draw = base_image()
    fence(draw, plundered)
    roof = (87, 45, 34, 255) if plundered else (169, 68, 43, 255)
    canvas = (91, 78, 66, 255) if plundered else (213, 187, 134, 255)
    polygon(draw, [(0.31, 0.57), (0.43, 0.39), (0.56, 0.57)], canvas, (67, 44, 28, 255), 3)
    polygon(draw, [(0.31, 0.57), (0.43, 0.39), (0.43, 0.65)], roof, (67, 44, 28, 255), 3)
    polygon(draw, [(0.56, 0.57), (0.43, 0.39), (0.43, 0.65)], (137, 52, 38, 255) if not plundered else (70, 42, 36, 255), (67, 44, 28, 255), 3)
    line(draw, [(0.64, 0.58), (0.72, 0.43)], (76, 64, 49, 255), 7)
    line(draw, [(0.69, 0.56), (0.62, 0.44)], (76, 64, 49, 255), 7)
    line(draw, [(0.60, 0.48), (0.72, 0.52)], (76, 64, 49, 255), 5)
    if plundered:
        polygon(draw, [(0.37, 0.46), (0.43, 0.39), (0.46, 0.51), (0.42, 0.54)], (35, 27, 25, 240))
        line(draw, [(0.23, 0.73), (0.36, 0.67), (0.44, 0.73)], (57, 35, 24, 255), 10)
        smoke(draw, 0.47, 0.34)
    return image


def draw_stable(plundered=False):
    image, draw = base_image()
    fence(draw, plundered)
    wall = (92, 69, 50, 255) if plundered else (160, 111, 62, 255)
    roof = (59, 48, 42, 255) if plundered else (86, 73, 55, 255)
    polygon(draw, [(0.30, 0.61), (0.30, 0.43), (0.62, 0.52), (0.62, 0.69)], wall, (58, 40, 27, 255), 3)
    polygon(draw, [(0.26, 0.43), (0.45, 0.31), (0.67, 0.48), (0.61, 0.54), (0.30, 0.45)], roof, (48, 38, 30, 255), 3)
    for x in (0.36, 0.48, 0.59):
        line(draw, [(x, 0.48), (x, 0.66)], (70, 46, 27, 255), 7)
    polygon(draw, [(0.66, 0.63), (0.76, 0.58), (0.82, 0.63), (0.72, 0.69)], (184, 143, 61, 255), (100, 70, 29, 255), 2)
    line(draw, [(0.68, 0.61), (0.78, 0.66)], (221, 185, 83, 255), 4)
    if plundered:
        polygon(draw, [(0.39, 0.34), (0.49, 0.33), (0.45, 0.46), (0.35, 0.43)], (31, 27, 25, 245))
        line(draw, [(0.60, 0.51), (0.70, 0.73)], (63, 39, 23, 255), 9)
        smoke(draw, 0.50, 0.29)
    return image


def draw_workshop(plundered=False):
    image, draw = base_image()
    wall = (91, 70, 54, 255) if plundered else (157, 111, 72, 255)
    roof = (63, 54, 49, 255) if plundered else (118, 73, 51, 255)
    polygon(draw, [(0.30, 0.61), (0.31, 0.42), (0.61, 0.50), (0.62, 0.69)], wall, (58, 39, 28, 255), 3)
    polygon(draw, [(0.27, 0.42), (0.44, 0.29), (0.67, 0.47), (0.61, 0.53), (0.31, 0.44)], roof, (54, 38, 29, 255), 3)
    polygon(draw, [(0.52, 0.36), (0.58, 0.34), (0.59, 0.52), (0.53, 0.50)], (92, 75, 67, 255), (44, 36, 33, 255), 2)
    polygon(draw, [(0.66, 0.62), (0.77, 0.58), (0.82, 0.62), (0.71, 0.67)], (77, 78, 78, 255), (35, 35, 35, 255), 3)
    line(draw, [(0.72, 0.58), (0.72, 0.70)], (66, 48, 34, 255), 7)
    ellipse(draw, (0.18, 0.57, 0.31, 0.70), (116, 73, 38, 255), (59, 40, 27, 255), 5)
    ellipse(draw, (0.21, 0.60, 0.28, 0.67), (0, 0, 0, 0), (59, 40, 27, 255), 4)
    if plundered:
        polygon(draw, [(0.40, 0.32), (0.49, 0.33), (0.44, 0.47), (0.35, 0.43)], (32, 27, 25, 245))
        line(draw, [(0.20, 0.70), (0.36, 0.65)], (63, 40, 24, 255), 9)
        smoke(draw, 0.57, 0.30)
    else:
        smoke(draw, 0.57, 0.29, light=True)
    return image


def smoke(draw, x, y, light=False):
    color = (80, 80, 78, 80) if light else (39, 36, 35, 150)
    ellipse(draw, (x - 0.03, y - 0.03, x + 0.04, y + 0.04), color)
    ellipse(draw, (x, y - 0.09, x + 0.08, y), color)
    ellipse(draw, (x + 0.04, y - 0.16, x + 0.13, y - 0.06), color)


def save_asset(asset_id, factory):
    target_dir = ROOT / "assets/buildings" / asset_id
    target_dir.mkdir(parents=True, exist_ok=True)
    for state, plundered in (("idle", False), ("plundered", True)):
        image = factory(plundered)
        image = image.resize(SIZE, Image.Resampling.LANCZOS)
        path = target_dir / f"{asset_id}_{state}_00_master.png"
        image.save(path, format="PNG")
        print(f"created {path.relative_to(ROOT)} size={image.size} mode={image.mode}")


def main():
    print(f"reference={REFERENCE.relative_to(ROOT) if REFERENCE else 'fallback'} size={SIZE} bbox={BBOX}")
    save_asset("provincial_barracks", draw_barracks)
    save_asset("provincial_stable", draw_stable)
    save_asset("provincial_workshop", draw_workshop)


if __name__ == "__main__":
    main()
