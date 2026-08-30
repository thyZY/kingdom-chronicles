"""Fit a candidate PNG inside the V2.1 fixed transparent canvas."""

from __future__ import annotations

import argparse
from pathlib import Path

from PIL import Image


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("source", type=Path)
    parser.add_argument("destination", type=Path)
    parser.add_argument("--fill", type=float, default=0.90)
    parser.add_argument("--canvas-size", type=int, default=1254)
    args = parser.parse_args()

    with Image.open(args.source) as source:
        rgba = source.convert("RGBA")
        scale = min(1.0, max(0.1, args.fill))
        target = args.canvas_size
        fit = min(target / rgba.width, target / rgba.height) * scale
        resized = rgba.resize((max(1, round(rgba.width * fit)), max(1, round(rgba.height * fit))), Image.Resampling.LANCZOS)
        canvas = Image.new("RGBA", (target, target), (0, 0, 0, 0))
        canvas.alpha_composite(resized, ((canvas.width - resized.width) // 2, (canvas.height - resized.height) // 2))
        args.destination.parent.mkdir(parents=True, exist_ok=True)
        canvas.save(args.destination, format="PNG", optimize=True)


if __name__ == "__main__":
    main()
