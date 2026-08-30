"""Remove edge-connected light checkerboard pixels from a generated candidate."""

from __future__ import annotations

import argparse
from collections import deque
from pathlib import Path

from PIL import Image


def near_checker(pixel: tuple[int, int, int, int]) -> bool:
    r, g, b, a = pixel
    return a > 0 and max(r, g, b) - min(r, g, b) <= 8 and min(r, g, b) >= 210


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("source", type=Path)
    parser.add_argument("destination", type=Path)
    args = parser.parse_args()
    with Image.open(args.source) as image:
        rgba = image.convert("RGBA")
        pixels = rgba.load()
        bbox = rgba.getchannel("A").getbbox()
        if bbox is None:
            rgba.save(args.destination, format="PNG", optimize=True)
            return
        x0, y0, x1, y1 = bbox
        queue: deque[tuple[int, int]] = deque()
        seen: set[tuple[int, int]] = set()
        for x in range(x0, x1):
            for y in (y0, y1 - 1):
                if near_checker(pixels[x, y]):
                    queue.append((x, y)); seen.add((x, y))
        for y in range(y0, y1):
            for x in (x0, x1 - 1):
                if near_checker(pixels[x, y]):
                    queue.append((x, y)); seen.add((x, y))
        while queue:
            x, y = queue.popleft()
            r, g, b, _ = pixels[x, y]
            pixels[x, y] = (r, g, b, 0)
            for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
                if x0 <= nx < x1 and y0 <= ny < y1 and (nx, ny) not in seen and near_checker(pixels[nx, ny]):
                    seen.add((nx, ny)); queue.append((nx, ny))
        args.destination.parent.mkdir(parents=True, exist_ok=True)
        rgba.save(args.destination, format="PNG", optimize=True)
    print(f"removed_checker_pixels={len(seen)}")


if __name__ == "__main__":
    main()
