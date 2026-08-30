"""Apply a trusted transparent silhouette to a generated candidate PNG."""

from __future__ import annotations

import argparse
from pathlib import Path

from PIL import Image


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("source", type=Path)
    parser.add_argument("alpha_reference", type=Path)
    parser.add_argument("destination", type=Path)
    args = parser.parse_args()

    with Image.open(args.source) as source, Image.open(args.alpha_reference) as reference:
        rgba = source.convert("RGBA")
        ref = reference.convert("RGBA")
        if rgba.size != ref.size:
            raise SystemExit(f"size mismatch: source={rgba.size}, reference={ref.size}")
        rgba.putalpha(ref.getchannel("A"))
        args.destination.parent.mkdir(parents=True, exist_ok=True)
        rgba.save(args.destination, format="PNG", optimize=True)
    print(f"applied_alpha_reference={args.alpha_reference}")


if __name__ == "__main__":
    main()
