from collections import deque
from pathlib import Path
import shutil

from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter


ROOT = Path(__file__).resolve().parents[1]
ASSETS = {
    "provincial_barracks": ROOT / "assets/buildings/provincial_barracks",
    "provincial_stable": ROOT / "assets/buildings/provincial_stable",
    "provincial_workshop": ROOT / "assets/buildings/provincial_workshop",
}


def master_path(asset_id: str, state: str) -> Path:
    return ASSETS[asset_id] / f"{asset_id}_{state}_00_master.png"


def backup_path(path: Path, suffix: str) -> Path:
    return path.with_name(f"{path.stem}.{suffix}.png")


def ensure_backup(path: Path, suffix: str) -> Path:
    backup = backup_path(path, suffix)
    if not backup.exists():
        shutil.copy2(path, backup)
    return backup


def polygon_points(size: tuple[int, int], values: list[tuple[float, float]]):
    width, height = size
    return [(round(x * width), round(y * height)) for x, y in values]


def add_damage(idle: Image.Image, asset_id: str) -> Image.Image:
    source = idle.convert("RGBA")
    alpha = source.getchannel("A")
    damaged = ImageEnhance.Brightness(source).enhance(0.78)
    damaged = ImageEnhance.Color(damaged).enhance(0.78)
    damaged.putalpha(alpha)

    holes = Image.new("L", damaged.size, 0)
    hole_draw = ImageDraw.Draw(holes)

    damage_shapes = {
        "provincial_barracks": [
            [(0.48, 0.39), (0.53, 0.42), (0.51, 0.48), (0.46, 0.45)],
            [(0.69, 0.50), (0.74, 0.53), (0.72, 0.59), (0.67, 0.56)],
        ],
        "provincial_stable": [
            [(0.39, 0.30), (0.47, 0.31), (0.45, 0.38), (0.37, 0.36)],
            [(0.70, 0.55), (0.75, 0.58), (0.72, 0.64), (0.68, 0.61)],
        ],
        "provincial_workshop": [
            [(0.42, 0.30), (0.49, 0.33), (0.46, 0.40), (0.39, 0.37)],
            [(0.62, 0.49), (0.67, 0.53), (0.64, 0.59), (0.59, 0.56)],
        ],
    }
    shapes = damage_shapes[asset_id]
    hole_draw.polygon(polygon_points(damaged.size, shapes[0]), fill=145)
    hole_draw.polygon(polygon_points(damaged.size, shapes[1]), fill=80)

    scorch = Image.new("L", damaged.size, 0)
    scorch_draw = ImageDraw.Draw(scorch)
    for shape in shapes:
        scorch_draw.polygon(polygon_points(damaged.size, shape), fill=135)
    scorch = scorch.filter(ImageFilter.GaussianBlur(max(3, damaged.size[0] // 120)))
    scorch = ImageChops.multiply(scorch, alpha)
    char_layer = Image.new("RGBA", damaged.size, (28, 22, 20, 0))
    char_layer.putalpha(scorch)
    damaged = Image.alpha_composite(damaged, char_layer)
    damaged.putalpha(ImageChops.subtract(damaged.getchannel("A"), holes))

    return damaged


def prepare_idle_art(asset_id: str) -> None:
    idle_path = master_path(asset_id, "idle")
    plundered_path = master_path(asset_id, "plundered")
    idle_backup = ensure_backup(idle_path, "before_art_fix")
    ensure_backup(plundered_path, "before_art_fix")
    with Image.open(idle_backup) as source:
        idle = source.convert("RGBA")
    if asset_id == "provincial_barracks":
        idle = idle.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    idle.save(idle_path, format="PNG")


def is_connected_background(pixel: tuple[int, int, int, int]) -> bool:
    red, green, blue, alpha = pixel
    if alpha == 0:
        return False
    return min(red, green, blue) > 200 and max(red, green, blue) - min(red, green, blue) < 35


def connected_background_mask(image: Image.Image) -> tuple[bytearray, int]:
    width, height = image.size
    pixels = image.load()
    mask = bytearray(width * height)
    queue: deque[tuple[int, int]] = deque()

    for x in range(width):
        queue.append((x, 0))
        queue.append((x, height - 1))
    for y in range(1, height - 1):
        queue.append((0, y))
        queue.append((width - 1, y))

    removed = 0
    while queue:
        x, y = queue.popleft()
        index = y * width + x
        if mask[index] or not is_connected_background(pixels[x, y]):
            continue
        mask[index] = 1
        removed += 1
        if x > 0:
            queue.append((x - 1, y))
        if x + 1 < width:
            queue.append((x + 1, y))
        if y > 0:
            queue.append((x, y - 1))
        if y + 1 < height:
            queue.append((x, y + 1))
    return mask, removed


def make_transparent(path: Path) -> dict:
    ensure_backup(path, "before_transparent")
    with Image.open(path) as source:
        original_mode = source.mode
        image = source.convert("RGBA")

    width, height = image.size
    pixels = image.load()
    mask, removed = connected_background_mask(image)
    for y in range(height):
        for x in range(width):
            if mask[y * width + x]:
                red, green, blue, _ = pixels[x, y]
                pixels[x, y] = (red, green, blue, 0)

    for y in range(1, height - 1):
        for x in range(1, width - 1):
            index = y * width + x
            if mask[index]:
                continue
            red, green, blue, alpha = pixels[x, y]
            if alpha == 0 or min(red, green, blue) <= 190 or max(red, green, blue) - min(red, green, blue) >= 45:
                continue
            if any(mask[(y + dy) * width + (x + dx)] for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1))):
                pixels[x, y] = (red, green, blue, min(alpha, 128))

    image.save(path, format="PNG")
    alpha = image.getchannel("A")
    corners = [alpha.getpixel((0, 0)), alpha.getpixel((width - 1, 0)), alpha.getpixel((0, height - 1)), alpha.getpixel((width - 1, height - 1))]
    alpha_min, alpha_max = alpha.getextrema()
    return {
        "path": path.relative_to(ROOT),
        "original_mode": original_mode,
        "output_mode": image.mode,
        "alpha_min": alpha_min,
        "alpha_max": alpha_max,
        "corners": corners,
        "removed": removed,
    }


def main() -> None:
    for asset_id in ASSETS:
        prepare_idle_art(asset_id)
        idle_path = master_path(asset_id, "idle")
        idle_result = make_transparent(idle_path)
        with Image.open(idle_path) as source:
            add_damage(source.convert("RGBA"), asset_id).save(master_path(asset_id, "plundered"), format="PNG")
        results = [idle_result, make_transparent(master_path(asset_id, "plundered"))]
        for result in results:
            print(
                "{path} original={original_mode} output={output_mode} alpha={alpha_min}..{alpha_max} "
                "corners={corners} removed={removed}".format(**result)
            )


if __name__ == "__main__":
    main()
